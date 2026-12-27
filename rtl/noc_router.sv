// ---------------------------------------------------------------------------
// noc_router : 5-port input-buffered router, dimension-ordered XY routing,
// one round-robin arbiter per output, single-flit packets, 1 cycle per hop.
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
module noc_router
  import ccnoc_pkg::*;
#(
  parameter int MESH_X     = 2,
  parameter int X_POS      = 0,
  parameter int Y_POS      = 0,
  parameter int FIFO_DEPTH = 4
)(
  input  logic                           clk,
  input  logic                           rst_n,
  input  logic [N_PORTS-1:0]             in_valid,
  output logic [N_PORTS-1:0]             in_ready,
  input  logic [N_PORTS-1:0][FLIT_W-1:0] in_flit,
  output logic [N_PORTS-1:0]             out_valid,
  input  logic [N_PORTS-1:0]             out_ready,
  output logic [N_PORTS-1:0][FLIT_W-1:0] out_flit
);
  logic [N_PORTS-1:0]              q_valid, q_ready;
  logic [N_PORTS-1:0][FLIT_W-1:0]  q_flit;
  logic [N_PORTS-1:0][N_PORTS-1:0] want;    // want[in][out]
  logic [N_PORTS-1:0][N_PORTS-1:0] grant;   // grant[out][in]

  // XY routing: correct X first, then Y. One-hot output select.
  function automatic logic [N_PORTS-1:0] route_xy(input logic [ID_W-1:0] dst);
    int dx, dy;
    dx = int'(dst) % MESH_X;
    dy = int'(dst) / MESH_X;
    route_xy = '0;
    if      (dx > X_POS) route_xy[P_EAST]  = 1'b1;
    else if (dx < X_POS) route_xy[P_WEST]  = 1'b1;
    else if (dy > Y_POS) route_xy[P_SOUTH] = 1'b1;
    else if (dy < Y_POS) route_xy[P_NORTH] = 1'b1;
    else                 route_xy[P_LOCAL] = 1'b1;
  endfunction

  genvar i, o;
  generate
    for (i = 0; i < N_PORTS; i++) begin : g_in
      sync_fifo #(.WIDTH(FLIT_W), .DEPTH(FIFO_DEPTH)) u_fifo (
        .clk      (clk),
        .rst_n    (rst_n),
        .wr_valid (in_valid[i]),
        .wr_ready (in_ready[i]),
        .wr_data  (in_flit[i]),
        .rd_valid (q_valid[i]),
        .rd_ready (q_ready[i]),
        .rd_data  (q_flit[i])
      );
      assign want[i] = q_valid[i] ? route_xy(q_flit[i][FLIT_W-1 -: ID_W]) : '0;
    end

    for (o = 0; o < N_PORTS; o++) begin : g_out
      logic [N_PORTS-1:0] req_o;
      logic [FLIT_W-1:0]  mux_o;

      for (i = 0; i < N_PORTS; i++) begin : g_req
        assign req_o[i] = want[i][o];
      end

      rr_arbiter #(.N(N_PORTS)) u_arb (
        .clk    (clk),
        .rst_n  (rst_n),
        .req    (req_o),
        .accept (out_ready[o]),
        .grant  (grant[o])
      );

      assign mux_o = ({FLIT_W{grant[o][0]}} & q_flit[0]) |
                     ({FLIT_W{grant[o][1]}} & q_flit[1]) |
                     ({FLIT_W{grant[o][2]}} & q_flit[2]) |
                     ({FLIT_W{grant[o][3]}} & q_flit[3]) |
                     ({FLIT_W{grant[o][4]}} & q_flit[4]);
      assign out_valid[o] = |grant[o];
      assign out_flit[o]  = mux_o;
    end

    // An input is popped when the output that granted it is ready
    for (i = 0; i < N_PORTS; i++) begin : g_pop
      assign q_ready[i] = (grant[0][i] & out_ready[0]) |
                          (grant[1][i] & out_ready[1]) |
                          (grant[2][i] & out_ready[2]) |
                          (grant[3][i] & out_ready[3]) |
                          (grant[4][i] & out_ready[4]);
    end
  endgenerate
endmodule
