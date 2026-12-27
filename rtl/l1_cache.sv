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

  localparam logic [2:0] C_IDLE   = 3'd0;
  localparam logic [2:0] C_LOOKUP = 3'd1;
  localparam logic [2:0] C_PUT    = 3'd2;
  localparam logic [2:0] C_REQ    = 3'd3;
  localparam logic [2:0] C_WAIT   = 3'd4;

  function automatic logic [ID_W-1:0] home_of(input logic [LADDR_W-1:0] la);
    home_of = '0;
    home_of[HM_W-1:0] = la[HM_W-1:0];
  endfunction

  // ---- storage -----------------------------------------------------------
  logic [1:0]        state_q [0:SETS-1];
  logic [TAG_W-1:0]  tag_q   [0:SETS-1];
  logic [LINE_W-1:0] data_q  [0:SETS-1];

  // ---- latched core request ----------------------------------------------
  logic [2:0]         cst;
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

  // ---- core lookup ----------------------------------------------------------
  wire [IDX_W-1:0]  c_idx   = la_q[IDX_W-1:0];
  wire [TAG_W-1:0]  c_tag   = la_q[LADDR_W-1:IDX_W];
  wire [1:0]        c_state = state_q[c_idx];
  wire [TAG_W-1:0]  c_vtag  = tag_q[c_idx];
  wire [LINE_W-1:0] c_line  = data_q[c_idx];
  wire              c_match = (c_state != ST_I) && (c_vtag == c_tag);
  wire              c_write = (op_q != OP_LOAD);
  wire              c_hit   = c_match && (!c_write || c_state != ST_S);
  wire              c_owned_victim = (c_state == ST_E || c_state == ST_M) && !c_match;

  // ---- forward lookup --------------------------------------------------------
  flit_t f;
  assign f = fwd_flit;
  wire [IDX_W-1:0]  f_idx     = f.laddr[IDX_W-1:0];
  wire              f_arr_hit = (state_q[f_idx] != ST_I) &&
                                (tag_q[f_idx] == f.laddr[LADDR_W-1:IDX_W]);
  wire              f_wb_hit  = wb_valid && (wb_laddr == f.laddr);
  wire [LINE_W-1:0] f_line    = f_arr_hit ? data_q[f_idx] : wb_data;
  logic             f_phase;    // FWD_GETS sends two messages

  flit_t ri;
  assign ri = rspi_flit;

  wire slot_free = !rspo_valid || rspo_ready;
  assign fwd_ready = fwd_valid && slot_free && (f.mtype != MSG_FWD_GETS || f_phase);

  // ---- execute an operation on a line ------------------------------------------
  wire               do_fill  = (cst == C_WAIT) && fill_valid && !fwd_valid && slot_free;
  wire               do_hit   = (cst == C_LOOKUP) && !fwd_valid && c_hit;
  wire [LINE_W-1:0]  x_line   = do_fill ? fill_data : c_line;
  wire [WORD_W-1:0]  x_old    = x_line[word_q*WORD_W +: WORD_W];
  wire [WORD_W-1:0]  x_new    = (op_q == OP_AMOADD) ? (x_old + wdata_q) : wdata_q;
  logic [LINE_W-1:0] x_merged;
  always_comb begin
    x_merged = x_line;
    if (c_write) x_merged[word_q*WORD_W +: WORD_W] = x_new;
  end

  assign creq_ready = (cst == C_IDLE);

  // ---- request channel -----------------------------------------------------------
  flit_t rq;
  always_comb begin
    rq = '0;
    rq.src = ID_W'(NODE_ID);
    rq.req = ID_W'(NODE_ID);
    if (cst == C_PUT) begin
      rq.dst   = home_of(wb_laddr);
      rq.mtype = wb_dirty ? MSG_PUTM : MSG_PUTE;
      rq.laddr = wb_laddr;
      rq.data  = wb_data;
    end else begin
      rq.dst   = home_of(la_q);
      rq.mtype = c_write ? MSG_GETM : MSG_GETS;
      rq.laddr = la_q;
    end
  end
  assign req_valid = (cst == C_PUT) || (cst == C_REQ);
  assign req_flit  = rq;

  // ---- response composer ------------------------------------------------------------
  flit_t ro_n;
  logic  ro_load;
  always_comb begin
    ro_n     = '0;
    ro_n.src = ID_W'(NODE_ID);
    ro_load  = 1'b0;
    if (fwd_valid) begin
      ro_load    = slot_free;
      ro_n.laddr = f.laddr;
      ro_n.req   = f.req;
      ro_n.dst   = f.src;
      case (f.mtype)
        MSG_FWD_GETM: begin
          ro_n.dst   = f.req;
          ro_n.mtype = MSG_DATA_M;
          ro_n.data  = f_line;
        end
        MSG_FWD_GETS: begin
          ro_n.data = f_line;
          if (!f_phase) begin
            ro_n.dst   = f.req;
            ro_n.mtype = MSG_DATA_S;
          end else begin
            ro_n.mtype = MSG_WB_DATA;
          end
        end
        default: ro_n.mtype = MSG_INV_ACK;
      endcase
    end else if (do_fill) begin
      ro_load    = 1'b1;
      ro_n.dst   = home_of(la_q);
      ro_n.req   = ID_W'(NODE_ID);
      ro_n.mtype = MSG_UNBLOCK;
      ro_n.laddr = la_q;
    end
  end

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
      f_phase     <= 1'b0;
      rspo_valid  <= 1'b0;
      rspo_flit   <= '0;
      cresp_valid <= 1'b0;
      cresp_rdata <= '0;
      {ev_hit, ev_miss, ev_upgrade, ev_evict, ev_inv, ev_c2c} <= '0;
    end else begin
      cresp_valid <= 1'b0;
      {ev_hit, ev_miss, ev_upgrade, ev_evict, ev_inv, ev_c2c} <= '0;

      // response output register
      if (ro_load) begin
        rspo_valid <= 1'b1;
        rspo_flit  <= ro_n;
      end else if (rspo_ready) begin
        rspo_valid <= 1'b0;
      end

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
      if (fwd_valid && slot_free) begin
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

        C_LOOKUP: if (!fwd_valid) begin
          if (c_hit) begin
            if (c_write) state_q[c_idx] <= ST_M;     // includes silent E->M
            cresp_valid <= 1'b1;
            cresp_rdata <= x_old;
            ev_hit      <= 1'b1;
            cst         <= C_IDLE;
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
          end
        end

        C_PUT: if (req_ready) cst <= C_REQ;

        C_REQ: if (req_ready) cst <= C_WAIT;

        C_WAIT: if (do_fill) begin
          state_q[c_idx] <= c_write ? ST_M : fill_state;
          fill_valid     <= 1'b0;
          cresp_valid    <= 1'b1;
          cresp_rdata    <= x_old;
          cst            <= C_IDLE;
        end

        default: cst <= C_IDLE;
      endcase
    end
  end

  // data path registers without reset
  always_ff @(posedge clk) begin
    if (do_fill) tag_q[c_idx] <= c_tag;
    if (do_fill || (do_hit && c_write)) data_q[c_idx] <= x_merged;
    if (rspi_valid && (ri.mtype == MSG_DATA_S || ri.mtype == MSG_DATA_E ||
                       ri.mtype == MSG_DATA_M)) fill_data <= ri.data;
    if (cst == C_LOOKUP && !fwd_valid && !c_hit && !wb_valid && c_owned_victim)
      wb_data <= c_line;
  end

`ifndef SYNTHESIS
  // The directory must only ever forward a request to a cache that owns it
  always @(posedge clk) if (rst_n && fwd_valid && f.mtype != MSG_INV) begin
    if (!f_arr_hit && !f_wb_hit) begin
      $display("ERROR %0t L1[%0d]: forward for line %h it does not hold", $time, NODE_ID, f.laddr);
      $fatal(1);
    end
  end
`endif
endmodule
