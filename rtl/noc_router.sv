// ---------------------------------------------------------------------------
// noc_router : 5-port input-buffered router, dimension-ordered XY routing,
// one round-robin arbiter per output, single-flit packets.
//
// Four pipeline stages per hop:
//   1. buffer write   flit and its computed output port enter the input FIFO
//   2. buffer read    FIFO head is registered
//   3. arbitration    registered grant per output
//   4. switch         granted flit moves to the output register
//
// Flow control: out_ready is the early ready of the receiving sync_fifo. A
// grant is issued only while it is high; the flit then always moves on, so
// the switch and the output registers never stall.
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
module noc_router
  import ccnoc_pkg::*;
#(
  parameter int MESH_X     = 2,
  parameter int X_POS      = 0,
  parameter int Y_POS      = 0,
  parameter int FIFO_DEPTH = 8,
  parameter int W          = FLIT_W   // flit width
)(
  input  logic                           clk,
  input  logic                           rst_n,
  input  logic [N_PORTS-1:0]             in_valid,
  output logic [N_PORTS-1:0]             in_ready,
  input  logic [N_PORTS-1:0][W-1:0] in_flit,
  output logic [N_PORTS-1:0]             out_valid,
  input  logic [N_PORTS-1:0]             out_ready,
  output logic [N_PORTS-1:0][W-1:0] out_flit
);
  logic [N_PORTS-1:0]              q_valid;
  logic [N_PORTS-1:0][W-1:0]  q_flit;
  logic [N_PORTS-1:0]              h_valid;   // registered FIFO heads
  logic [N_PORTS-1:0][W-1:0]  h_flit;
  logic [N_PORTS-1:0][N_PORTS-1:0] h_route;   // h_route[in][out], one-hot
  logic [N_PORTS-1:0][N_PORTS-1:0] grant;     // grant[out][in], registered
  logic [N_PORTS-1:0][N_PORTS-1:0] grant_nxt; // its value in the next cycle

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
      logic              load;    // head register is empty or leaving
      wire               pop_nxt = grant_nxt[0][i] | grant_nxt[1][i] | grant_nxt[2][i] |
                                   grant_nxt[3][i] | grant_nxt[4][i];
      logic              hv;
      logic [W-1:0]  hf;
      logic [N_PORTS-1:0] hr;

      logic [N_PORTS-1:0] q_route;

      sync_fifo #(.WIDTH(N_PORTS+W), .DEPTH(FIFO_DEPTH)) u_fifo (
        .clk      (clk),
        .rst_n    (rst_n),
        .wr_valid (in_valid[i]),
        .wr_ready (in_ready[i]),
        .wr_data  ({route_xy(in_flit[i][W-1 -: ID_W]), in_flit[i]}),
        .rd_valid (q_valid[i]),
        .rd_ready (load),
        .rd_data  ({q_route, q_flit[i]})
      );

      always_ff @(posedge clk or negedge rst_n)
        if (!rst_n) begin
          hv   <= 1'b0;
          load <= 1'b1;
        end else begin
          if (load) hv <= q_valid[i];
          // decided a cycle ahead because it enables a whole flit register
          load <= pop_nxt || !(load ? q_valid[i] : hv);
        end

      always_ff @(posedge clk)
        if (load) begin
          hf <= q_flit[i];
          hr <= q_route;
        end

      assign h_valid[i] = hv;
      assign h_flit[i]  = hf;
      assign h_route[i] = hr;
    end

    for (o = 0; o < N_PORTS; o++) begin : g_out
      logic [N_PORTS-1:0] req_o;
      logic [W-1:0]  mux_o;

      for (i = 0; i < N_PORTS; i++) begin : g_req
        assign req_o[i] = h_valid[i] & h_route[i][o];
      end

      rr_arbiter #(.N(N_PORTS)) u_arb (
        .clk    (clk),
        .rst_n  (rst_n),
        .req    (req_o),
        .enable (out_ready[o]),
        .grant_nxt (grant_nxt[o]),
        .grant  (grant[o])
      );

      assign mux_o = ({W{grant[o][0]}} & h_flit[0]) |
                     ({W{grant[o][1]}} & h_flit[1]) |
                     ({W{grant[o][2]}} & h_flit[2]) |
                     ({W{grant[o][3]}} & h_flit[3]) |
                     ({W{grant[o][4]}} & h_flit[4]);

      logic         ov;
      logic [W-1:0] od;
      always_ff @(posedge clk or negedge rst_n)
        if (!rst_n) ov <= 1'b0;
        else        ov <= |grant[o];
      always_ff @(posedge clk) od <= mux_o;
      assign out_valid[o] = ov;
      assign out_flit[o]  = od;
    end
  endgenerate
endmodule
