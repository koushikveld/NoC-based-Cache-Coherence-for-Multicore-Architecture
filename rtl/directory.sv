// ---------------------------------------------------------------------------
// directory : home directory slice and its slice of shared memory.
//
//  * Full-map directory: state + sharer bit vector / owner per memory line.
//  * Blocking: one transaction at a time. A transaction closes only after the
//    requester's UNBLOCK (and the owner's WB_DATA for a downgrade), so a
//    forward can never overtake the data it refers to.
//  * VN2 input is always accepted.
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
module directory
  import ccnoc_pkg::*;
#(
  parameter int N_NODES = 4,
  parameter int NODE_ID = 0
)(
  input  logic              clk,
  input  logic              rst_n,
  output logic              init_done,
  // VN0 in
  input  logic              req_valid,
  output logic              req_ready,
  input  logic [FLIT_W-1:0] req_flit,
  // VN1 out
  output logic              fwd_valid,
  input  logic              fwd_ready,
  output logic [FLIT_W-1:0] fwd_flit,
  // VN2 out
  output logic              rspo_valid,
  input  logic              rspo_ready,
  output logic [FLIT_W-1:0] rspo_flit,
  // VN2 in (always accepted)
  input  logic              rspi_valid,
  input  logic [FLIT_W-1:0] rspi_flit
);
  localparam int HM_W  = $clog2(N_NODES);
  localparam int IDX_W = LADDR_W - HM_W;
  localparam int LINES = 1 << IDX_W;
  localparam int ENT_W = 2 + N_NODES + ID_W;

  localparam logic [3:0] D_INIT    = 4'd0;
  localparam logic [3:0] D_IDLE    = 4'd1;
  localparam logic [3:0] D_READ    = 4'd2;
  localparam logic [3:0] D_EXEC    = 4'd3;
  localparam logic [3:0] D_INV     = 4'd4;
  localparam logic [3:0] D_INVWAIT = 4'd5;
  localparam logic [3:0] D_FWD     = 4'd6;
  localparam logic [3:0] D_DATA    = 4'd7;
  localparam logic [3:0] D_WAIT    = 4'd8;
  localparam logic [3:0] D_WBACK   = 4'd9;
  localparam logic [3:0] D_LATCH   = 4'd10;

  // ---- storage: single write port, synchronous read (block-RAM friendly) ----
  logic [LINE_W-1:0] mem [0:LINES-1];
  logic [ENT_W-1:0]  dir [0:LINES-1];
  logic [LINE_W-1:0] mem_rd, mem_q;      // RAM output, then a second register
  logic [ENT_W-1:0]  dir_rd, dir_q;      // because block RAM is slow to read

  // Write port, registered. The next transaction reads the arrays at least
  // two cycles after the last write of this one, so it always sees it.
  logic              mem_we, dir_we, mem_we_q, dir_we_q;
  logic [IDX_W-1:0]  mem_wa, dir_wa, mem_wa_q, dir_wa_q;
  logic [LINE_W-1:0] mem_wd, mem_wd_q;
  logic [ENT_W-1:0]  dir_wd, dir_wd_q;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {mem_we_q, dir_we_q} <= 2'b00;
    else        {mem_we_q, dir_we_q} <= {mem_we, dir_we};
  always_ff @(posedge clk) begin
    mem_wa_q <= mem_wa;  mem_wd_q <= mem_wd;
    dir_wa_q <= dir_wa;  dir_wd_q <= dir_wd;
  end

  logic [3:0]         st;
  logic [IDX_W-1:0]   init_cnt;
  flit_t              rq;                 // latched request
  wire  [IDX_W-1:0]   idx = rq.laddr[LADDR_W-1:HM_W];

  always_ff @(posedge clk) begin
    if (mem_we_q) mem[mem_wa_q] <= mem_wd_q;
    mem_rd <= mem[idx];
    mem_q  <= mem_rd;
  end
  always_ff @(posedge clk) begin
    if (dir_we_q) dir[dir_wa_q] <= dir_wd_q;
    dir_rd <= dir[idx];
    dir_q  <= dir_rd;
  end

  // ---- decoded directory entry -----------------------------------------------
  wire [1:0]         e_state   = dir_q[ENT_W-1 -: 2];
  wire [N_NODES-1:0] e_sharers = dir_q[ID_W +: N_NODES];
  wire [ID_W-1:0]    e_owner   = dir_q[ID_W-1:0];

  logic [N_NODES-1:0] src_oh;
  always_comb begin
    src_oh = '0;
    src_oh[rq.src[HM_W-1:0]] = 1'b1;
  end

  logic [N_NODES-1:0] owner_oh;
  always_comb begin
    owner_oh = '0;
    owner_oh[e_owner[HM_W-1:0]] = 1'b1;
  end

  wire [N_NODES-1:0] after_put = e_sharers & ~src_oh;
  wire is_put   = (rq.mtype == MSG_PUTM) || (rq.mtype == MSG_PUTE);
`ifdef BUG_STALE_PUT                                  // fault injection only
  wire put_live = (e_state != DS_I);
`else
  wire put_live = (e_state == DS_EM) && (e_owner == rq.src);
`endif

  // ---- transaction bookkeeping --------------------------------------------------
  logic [N_NODES-1:0] inv_pend;           // invalidations still to send
  logic [ID_W:0]      ack_cnt;            // invalidations in flight
  logic               got_unblock, got_wb, need_wb;
  logic [3:0]         grant_q;            // DATA_S / DATA_E / DATA_M
  logic [3:0]         fwd_type_q;
  logic [ID_W-1:0]    owner_q;

  logic [ID_W-1:0] inv_dst;
  integer k;
  always_comb begin
    inv_dst = '0;
    for (k = N_NODES-1; k >= 0; k = k - 1)
      if (inv_pend[k]) inv_dst = ID_W'(k);
  end

  flit_t ri;
  assign ri = rspi_flit;
  wire rx_ack = rspi_valid && (ri.mtype == MSG_INV_ACK);
  wire rx_wb  = rspi_valid && (ri.mtype == MSG_WB_DATA);
  wire rx_ub  = rspi_valid && (ri.mtype == MSG_UNBLOCK);

  // ---- array write ports ------------------------------------------------------------
  always_comb begin
    mem_we = 1'b0; mem_wa = idx; mem_wd = ri.data;
    dir_we = 1'b0; dir_wa = idx; dir_wd = '0;
    if (st == D_INIT) begin
      mem_we = 1'b1; mem_wa = init_cnt; mem_wd = '0;
      dir_we = 1'b1; dir_wa = init_cnt; dir_wd = '0;
    end else if (st == D_EXEC) begin
      mem_wd = rq.data;
      if (is_put) begin
        mem_we = put_live && (rq.mtype == MSG_PUTM);
        if (put_live) begin
          dir_we = 1'b1;
          dir_wd = {DS_I, {N_NODES{1'b0}}, {ID_W{1'b0}}};
        end else if (e_state == DS_S) begin
          // Stale PUT: the line was downgraded while the PUT was in flight
          dir_we = 1'b1;
          dir_wd = {(|after_put) ? DS_S : DS_I, after_put, {ID_W{1'b0}}};
        end
      end else if (rq.mtype == MSG_GETM || e_state == DS_I) begin
        dir_we = 1'b1;
        dir_wd = {DS_EM, {N_NODES{1'b0}}, rq.src};
      end else if (e_state == DS_S) begin
        dir_we = 1'b1;
        dir_wd = {DS_S, e_sharers | src_oh, {ID_W{1'b0}}};
      end else begin
        dir_we = 1'b1;
        dir_wd = {DS_S, owner_oh | src_oh, {ID_W{1'b0}}};
      end
    end else if (rx_wb) begin
`ifndef BUG_WB_DATA_LOST                              // fault injection only
      mem_we = 1'b1;
`endif
    end
  end

  // ---- outputs ---------------------------------------------------------------------------
  flit_t fo, ro;
  always_comb begin
    fo       = '0;
    fo.src   = ID_W'(NODE_ID);
    fo.req   = rq.src;
    fo.laddr = rq.laddr;
    fo.dst   = (st == D_INV) ? inv_dst : owner_q;
    fo.mtype = (st == D_INV) ? MSG_INV : fwd_type_q;
  end
  assign fwd_valid = (st == D_INV && (|inv_pend)) || (st == D_FWD);
  assign fwd_flit  = fo;

  always_comb begin
    ro       = '0;
    ro.src   = ID_W'(NODE_ID);
    ro.dst   = rq.src;
    ro.req   = rq.src;
    ro.laddr = rq.laddr;
    ro.mtype = (st == D_WBACK) ? MSG_WB_ACK : grant_q;
    ro.data  = mem_q;                   // ignored in a WB_ACK
  end
  assign rspo_valid = (st == D_DATA) || (st == D_WBACK);
  assign rspo_flit  = ro;

  assign req_ready = (st == D_IDLE);
  assign init_done = (st != D_INIT);

  wire inv_sent = (st == D_INV) && (|inv_pend) && fwd_ready;

  // ---- FSM -----------------------------------------------------------------------------------
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      st          <= D_INIT;
      init_cnt    <= '0;
      rq          <= '0;
      inv_pend    <= '0;
      ack_cnt     <= '0;
      got_unblock <= 1'b0;
      got_wb      <= 1'b0;
      need_wb     <= 1'b0;
      grant_q     <= MSG_DATA_S;
      fwd_type_q  <= MSG_FWD_GETS;
      owner_q     <= '0;
    end else begin
      if (rx_ub) got_unblock <= 1'b1;
      if (rx_wb) got_wb      <= 1'b1;
      ack_cnt <= ack_cnt + {{ID_W{1'b0}}, inv_sent} - {{ID_W{1'b0}}, rx_ack};

      case (st)
        D_INIT: begin
          init_cnt <= init_cnt + 1'b1;
          if (&init_cnt) st <= D_IDLE;
        end

        D_IDLE: begin
          rq          <= req_flit;        // only used once req_valid moves the FSM
          got_unblock <= 1'b0;
          got_wb      <= 1'b0;
          need_wb     <= 1'b0;
          if (req_valid) st <= D_READ;
        end

        D_READ:  st <= D_LATCH;           // arrays being read
        D_LATCH: st <= D_EXEC;            // RAM output being registered

        D_EXEC: begin
          owner_q <= e_owner;
          if (is_put) begin
            st <= D_WBACK;
          end else if (e_state == DS_EM) begin
            fwd_type_q <= (rq.mtype == MSG_GETM) ? MSG_FWD_GETM : MSG_FWD_GETS;
            need_wb    <= (rq.mtype == MSG_GETS);
            st         <= D_FWD;
          end else if (rq.mtype == MSG_GETS) begin
            grant_q <= (e_state == DS_I) ? MSG_DATA_E : MSG_DATA_S;
            st      <= D_DATA;
          end else begin
            grant_q  <= MSG_DATA_M;
            inv_pend <= (e_state == DS_S) ? after_put : '0;
            st       <= (e_state == DS_S) ? D_INV : D_DATA;
          end
        end

        D_INV: begin
          if (inv_sent) inv_pend[inv_dst[HM_W-1:0]] <= 1'b0;
          if (!(|inv_pend)) st <= D_INVWAIT;
        end

`ifdef BUG_NO_ACK_WAIT                                // fault injection only
        D_INVWAIT: st <= D_DATA;
`else
        D_INVWAIT: if (ack_cnt == 0) st <= D_DATA;
`endif

        D_FWD:  if (fwd_ready)  st <= D_WAIT;

        D_DATA: if (rspo_ready) st <= D_WAIT;

        D_WAIT: if (got_unblock && (!need_wb || got_wb)) st <= D_IDLE;

        D_WBACK: if (rspo_ready) st <= D_IDLE;

        default: st <= D_IDLE;
      endcase
    end
  end

`ifndef SYNTHESIS
  always @(posedge clk) if (rst_n && st == D_EXEC && !is_put &&
                            e_state == DS_EM && e_owner == rq.src) begin
    $display("ERROR %0t DIR[%0d]: owner %0d re-requested line %h", $time, NODE_ID, rq.src, rq.laddr);
    $fatal(1);
  end
`endif
endmodule
