// ---------------------------------------------------------------------------
// l1_cache : private, direct-mapped, write-back, write-allocate MESI cache.
//
//  * One outstanding core request, plus a one-entry write-back buffer so a
//    miss does not wait for the victim's write-back to be acknowledged.
//  * Directory forwards (VN1) have priority over the core and are served in
//    every core-FSM state, from either the array or the write-back buffer.
//  * Responses (VN2) are always accepted; this is what keeps the protocol
//    free of message-dependent deadlock.
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
module l1_cache
  import ccnoc_pkg::*;
#(
  parameter int N_NODES = 4,
  parameter int NODE_ID = 0,
  parameter int SETS    = 16
)(
  input  logic              clk,
  input  logic              rst_n,
  // core side
  input  logic              creq_valid,
  output logic              creq_ready,
  input  logic [1:0]        creq_op,
  input  logic [ADDR_W-1:0] creq_addr,
  input  logic [WORD_W-1:0] creq_wdata,
  output logic              cresp_valid,
  output logic [WORD_W-1:0] cresp_rdata,
  // VN0 out
  output logic              req_valid,
  input  logic              req_ready,
  output logic [FLIT_W-1:0] req_flit,
  // VN1 in
  input  logic              fwd_valid,
  output logic              fwd_ready,
  input  logic [FLIT_W-1:0] fwd_flit,
  // VN2 out
  output logic              rspo_valid,
  input  logic              rspo_ready,
  output logic [FLIT_W-1:0] rspo_flit,
  // VN2 in (always accepted)
  input  logic              rspi_valid,
  input  logic [FLIT_W-1:0] rspi_flit,
  // one-cycle event pulses for performance counters
  output logic              ev_hit,
  output logic              ev_miss,
  output logic              ev_upgrade,
  output logic              ev_evict,
  output logic              ev_inv,
  output logic              ev_c2c
);
  localparam int IDX_W = $clog2(SETS);
  localparam int TAG_W = LADDR_W - IDX_W;
  localparam int HM_W  = $clog2(N_NODES);

  // Core pipeline
  //   load hit      LOOKUP -> EXEC
  //   store/AMO hit LOOKUP -> EXEC -> ALU -> MERGE -> COMMIT
  //   miss          LOOKUP -> EXEC -> [PUT] -> REQ -> WAIT -> [ALU -> MERGE] -> COMMIT
  localparam logic [3:0] C_IDLE   = 4'd0;
  localparam logic [3:0] C_LOOKUP = 4'd1;
  localparam logic [3:0] C_PUT    = 4'd2;
  localparam logic [3:0] C_REQ    = 4'd3;
  localparam logic [3:0] C_WAIT   = 4'd4;
  localparam logic [3:0] C_EXEC   = 4'd5;
  localparam logic [3:0] C_ALU    = 4'd6;
  localparam logic [3:0] C_COMMIT = 4'd7;
  localparam logic [3:0] C_RETRY  = 4'd8;
  localparam logic [3:0] C_MERGE  = 4'd9;

  // Forward pipeline: accept -> read arrays -> pick the data source -> send
  localparam logic [1:0] F_IDLE = 2'd0;
  localparam logic [1:0] F_READ = 2'd1;
  localparam logic [1:0] F_SEND = 2'd2;
  localparam logic [1:0] F_PICK = 2'd3;

  // ---- storage -----------------------------------------------------------
  logic [1:0]        state_q [0:SETS-1];
  logic [TAG_W-1:0]  tag_q   [0:SETS-1];
  logic [LINE_W-1:0] data_q  [0:SETS-1];

  // ---- latched core request ----------------------------------------------
  logic [3:0]         cst;
  logic [1:0]         op_q;
  logic [LADDR_W-1:0] la_q;
  logic [1:0]         word_q;
  logic [WORD_W-1:0]  wdata_q;

  // ---- write-back buffer --------------------------------------------------
  logic               wb_valid, wb_dirty;
  logic [LADDR_W-1:0] wb_laddr;
  logic [LINE_W-1:0]  wb_data;

  // ---- received fill -------------------------------------------------------
  logic               fill_valid;
  logic [1:0]         fill_state;
  logic [LINE_W-1:0]  fill_data;

  // Home node of the current request and of the line being evicted
  wire [ID_W-1:0] home_c  = {{(ID_W-HM_W){1'b0}}, la_q[HM_W-1:0]};
  wire [ID_W-1:0] home_wb = {{(ID_W-HM_W){1'b0}}, wb_laddr[HM_W-1:0]};

  // ---- core lookup, stage 1 (C_LOOKUP): read arrays, compare the tag ---------
  wire [IDX_W-1:0]  c_idx   = la_q[IDX_W-1:0];
  wire [TAG_W-1:0]  c_tag   = la_q[LADDR_W-1:IDX_W];
  wire              c_write = (op_q != OP_LOAD);

  // ---- stage 2 (C_EXEC): act on the registered lookup result ------------------
  logic [1:0]        c_state;
  logic [TAG_W-1:0]  c_vtag;
  logic [LINE_W-1:0] c_line;
  logic              c_match;
  wire               c_hit   = c_match && (!c_write || c_state != ST_S);
  wire               c_owned_victim = (c_state == ST_E || c_state == ST_M) && !c_match;

  // ---- forward pipeline --------------------------------------------------------
  // Forwards and array updates exclude each other: a forward is accepted only
  // while the core side is not between a lookup (or fill) and its commit, and
  // no lookup or fill starts while a forward is active. Neither side therefore
  // acts on stale array data. The core-side window is short and bounded, and a
  // lookup blocked by the write-back buffer passes through C_RETRY, where a
  // forward can enter, so neither side can starve the other.
  logic [1:0]        fst;
  flit_t             f;            // accepted forward
  logic              f_arr_hit, f_wb_hit;
  logic [LINE_W-1:0] f_line;
  logic              f_phase;      // FWD_GETS sends two messages
  wire [IDX_W-1:0]   f_idx = f.laddr[IDX_W-1:0];

  flit_t ri;
  assign ri = rspi_flit;

  wire   slot_free = rspo_ready;   // registered in the tile's output stage
  wire   f_busy    = (fst != F_IDLE);
  wire   f_send    = (fst == F_SEND) && slot_free;
  wire   f_last    = (f.mtype != MSG_FWD_GETS) || f_phase;
  assign fwd_ready = (fst == F_IDLE) &&
                     (cst == C_IDLE || cst == C_RETRY || cst == C_PUT || cst == C_REQ ||
                      (cst == C_WAIT && !fill_valid));

  // ---- execute an operation on a line ------------------------------------------
  // The word is selected in EXEC or WAIT, modified in ALU, put back
  // into the line in MERGE; the line is written in COMMIT.
  logic              s_fill;       // take the word from the fill, not the array
  logic              x_load;       // load the operand registers. Stays set one
                                   // cycle longer, which reloads the same values
  logic [3:0]        x_merge;      // word to replace, one-hot, set in MERGE
  logic              x_fill;       // this operation completes a miss
  logic [LINE_W-1:0] x_line;       // line being updated
  logic [WORD_W-1:0] x_old;        // word before the operation
  logic [WORD_W-1:0] x_new;        // word after the operation
  wire               do_commit = (cst == C_COMMIT) && (!x_fill || slot_free);
  wire [LINE_W-1:0]  s_line    = s_fill ? fill_data : c_line;
  wire [WORD_W-1:0]  s_word    = s_line[word_q*WORD_W +: WORD_W];

  assign creq_ready = (cst == C_IDLE);

  // ---- request channel -----------------------------------------------------------
  flit_t rq;
  always_comb begin
    rq = '0;
    rq.src = ID_W'(NODE_ID);
    rq.req = ID_W'(NODE_ID);
    rq.data = wb_data;               // only a PUTM uses it
    if (cst == C_PUT) begin
      rq.dst   = home_wb;
      rq.mtype = wb_dirty ? MSG_PUTM : MSG_PUTE;
      rq.laddr = wb_laddr;
    end else begin
      rq.dst   = home_c;
      rq.mtype = c_write ? MSG_GETM : MSG_GETS;
      rq.laddr = la_q;
    end
  end
  assign req_valid = (cst == C_PUT) || (cst == C_REQ);
  assign req_flit  = rq;

  // ---- response composer ------------------------------------------------------------
  flit_t ro_n;
  always_comb begin
    ro_n     = '0;
    ro_n.src = ID_W'(NODE_ID);
    ro_n.data = f_line;              // ignored in INV_ACK and UNBLOCK
    if (fst == F_SEND) begin
      ro_n.laddr = f.laddr;
      ro_n.req   = f.req;
      ro_n.dst   = f.src;
      case (f.mtype)
        MSG_FWD_GETM: begin
          ro_n.dst   = f.req;
          ro_n.mtype = MSG_DATA_M;
        end
        MSG_FWD_GETS: begin
          if (!f_phase) begin
            ro_n.dst   = f.req;
            ro_n.mtype = MSG_DATA_S;
          end else begin
            ro_n.mtype = MSG_WB_DATA;
          end
        end
        default: ro_n.mtype = MSG_INV_ACK;
      endcase
    end else begin
      ro_n.dst   = home_c;
      ro_n.req   = ID_W'(NODE_ID);
      ro_n.mtype = MSG_UNBLOCK;
      ro_n.laddr = la_q;
    end
  end
  assign rspo_valid = (fst == F_SEND) || (cst == C_COMMIT && x_fill);
  assign rspo_flit  = ro_n;

  // ---- sequential ---------------------------------------------------------------------
  integer s;
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      for (s = 0; s < SETS; s = s + 1) state_q[s] <= ST_I;
      cst         <= C_IDLE;
      op_q        <= OP_LOAD;
      la_q        <= '0;
      word_q      <= '0;
      wdata_q     <= '0;
      wb_valid    <= 1'b0;
      wb_dirty    <= 1'b0;
      wb_laddr    <= '0;
      fill_valid  <= 1'b0;
      fill_state  <= ST_I;
      x_fill      <= 1'b0;
      f_phase     <= 1'b0;
      fst         <= F_IDLE;
      cresp_valid <= 1'b0;
      {ev_hit, ev_miss, ev_upgrade, ev_evict, ev_inv, ev_c2c} <= '0;
    end else begin
      cresp_valid <= 1'b0;
      {ev_hit, ev_miss, ev_upgrade, ev_evict, ev_inv, ev_c2c} <= '0;

      // incoming responses, never back-pressured
      if (rspi_valid) begin
        case (ri.mtype)
          MSG_DATA_S: begin fill_valid <= 1'b1; fill_state <= ST_S; end
          MSG_DATA_E: begin fill_valid <= 1'b1; fill_state <= ST_E; end
          MSG_DATA_M: begin fill_valid <= 1'b1; fill_state <= ST_M; end
          MSG_WB_ACK: wb_valid <= 1'b0;
          default: ;
        endcase
      end

      // directory forwards
      case (fst)
        F_IDLE:  if (fwd_valid && fwd_ready) fst <= F_READ;
        F_READ:  fst <= F_PICK;
        F_PICK:  fst <= F_SEND;
        default: if (f_send && f_last) fst <= F_IDLE;
      endcase
      if (f_send) begin
        if (f.mtype == MSG_FWD_GETS) begin
          f_phase <= !f_phase;
`ifndef BUG_NO_DOWNGRADE                              // fault injection only
          if (f_phase && f_arr_hit) state_q[f_idx] <= ST_S;
`endif
          ev_c2c <= !f_phase;
        end else begin
`ifdef BUG_INV_IGNORED                                // fault injection only
          if (f_arr_hit && f.mtype != MSG_INV) state_q[f_idx] <= ST_I;
`else
          if (f_arr_hit) state_q[f_idx] <= ST_I;
`endif
          ev_inv <= (f.mtype == MSG_INV);
          ev_c2c <= (f.mtype == MSG_FWD_GETM);
        end
      end

      // core FSM
      case (cst)
        C_IDLE: if (creq_valid) begin
          op_q    <= creq_op;
          la_q    <= creq_addr[ADDR_W-1:OFF_W];
          word_q  <= creq_addr[3:2];
          wdata_q <= creq_wdata;
          cst     <= C_LOOKUP;
        end

        C_LOOKUP: if (!f_busy) cst <= C_EXEC;

        C_EXEC: begin
          if (c_hit) begin
            ev_hit <= 1'b1;
            x_fill <= 1'b0;
            if (c_write) begin
              cst <= C_ALU;
            end else begin
              cresp_valid <= 1'b1;
              cst         <= C_IDLE;
            end
          end else if (!wb_valid) begin
            ev_miss    <= !c_match;
            ev_upgrade <= c_match;
            if (c_owned_victim) begin
              wb_valid       <= 1'b1;
              wb_dirty       <= (c_state == ST_M);
              wb_laddr       <= {c_vtag, c_idx};
              state_q[c_idx] <= ST_I;
              ev_evict       <= 1'b1;
              cst            <= C_PUT;
            end else begin
              cst <= C_REQ;                          // S victims drop silently
            end
          end else begin
            cst <= C_RETRY;                          // write-back pending
          end
        end

        C_RETRY: cst <= C_LOOKUP;

        C_PUT: if (req_ready) cst <= C_REQ;

        C_REQ: if (req_ready) cst <= C_WAIT;

        C_WAIT: if (fill_valid && !f_busy) begin
          fill_valid <= 1'b0;
          x_fill     <= 1'b1;
          cst        <= c_write ? C_ALU : C_COMMIT;
        end

        C_ALU:   cst <= C_MERGE;
        C_MERGE: cst <= C_COMMIT;

        C_COMMIT: if (do_commit) begin
          state_q[c_idx] <= c_write ? ST_M : fill_state;   // includes silent E->M
          cresp_valid    <= 1'b1;
          cst            <= C_IDLE;
        end

        default: cst <= C_IDLE;
      endcase
    end
  end

  // data path registers without reset
  integer w;
  always_ff @(posedge clk) begin
    x_load  <= (cst == C_LOOKUP || cst == C_EXEC || cst == C_REQ || cst == C_WAIT);
    x_merge <= (cst == C_ALU) ? (4'b0001 << word_q) : 4'b0000;
    if (x_load) x_old <= s_word;
    for (w = 0; w < 4; w = w + 1)
      if (x_load)          x_line[w*WORD_W +: WORD_W] <= s_line[w*WORD_W +: WORD_W];
      else if (x_merge[w]) x_line[w*WORD_W +: WORD_W] <= x_new;
    cresp_rdata <= x_load ? s_word : x_old;   // meaningful with cresp_valid only
    x_new <= (op_q == OP_AMOADD) ? (x_old + wdata_q) : wdata_q;
    if (cst == C_COMMIT) begin       // harmless to repeat while waiting for the slot
      tag_q[c_idx]  <= c_tag;
      data_q[c_idx] <= x_line;
    end
    if (!fill_valid) fill_data <= ri.data;   // fill_valid marks the real one
    if (!wb_valid) wb_data <= c_line;        // wb_valid marks the real one
    s_fill <= (cst == C_REQ || cst == C_WAIT);

    if (cst == C_LOOKUP) begin
      c_state <= state_q[c_idx];
      c_vtag  <= tag_q[c_idx];
      c_line  <= data_q[c_idx];
      c_match <= (state_q[c_idx] != ST_I) && (tag_q[c_idx] == c_tag);
    end

    if (fst == F_IDLE) f <= fwd_flit;
    if (fst == F_READ) begin
      f_arr_hit <= (state_q[f_idx] != ST_I) && (tag_q[f_idx] == f.laddr[LADDR_W-1:IDX_W]);
      f_wb_hit  <= wb_valid && (wb_laddr == f.laddr);
      f_line    <= data_q[f_idx];
    end else if (fst == F_PICK && f_wb_hit) begin
      f_line    <= wb_data;
    end
  end

`ifndef SYNTHESIS
  // The directory must only ever forward a request to a cache that owns it
  always @(posedge clk) if (rst_n && f_send && f.mtype != MSG_INV) begin
    if (!f_arr_hit && !f_wb_hit) begin
      $display("ERROR %0t L1[%0d]: forward for line %h it does not hold", $time, NODE_ID, f.laddr);
      $fatal(1);
    end
  end
`endif
endmodule
