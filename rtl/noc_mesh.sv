// ---------------------------------------------------------------------------
// noc_mesh : MESH_X x MESH_Y mesh of routers (one virtual network).
// Node id = y * MESH_X + x ; y grows towards the south.
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
module noc_mesh
  import ccnoc_pkg::*;
#(
  parameter int MESH_X     = 2,
  parameter int MESH_Y     = 2,
  parameter int FIFO_DEPTH = 8,
  parameter bit EJ_FIFO    = 1,       // 0: receivers never stall, no eject FIFO
  parameter int W          = FLIT_W   // flit width
)(
  input  logic                                   clk,
  input  logic                                   rst_n,
  // injection
  input  logic [MESH_X*MESH_Y-1:0]               inj_valid,
  output logic [MESH_X*MESH_Y-1:0]               inj_ready,
  input  logic [MESH_X*MESH_Y-1:0][W-1:0]   inj_flit,
  // ejection
  output logic [MESH_X*MESH_Y-1:0]               ej_valid,
  input  logic [MESH_X*MESH_Y-1:0]               ej_ready,
  output logic [MESH_X*MESH_Y-1:0][W-1:0]   ej_flit
);
  localparam int N = MESH_X * MESH_Y;

  logic [N_PORTS-1:0]             iv [0:N-1];
  logic [N_PORTS-1:0]             ir [0:N-1];
  logic [N_PORTS-1:0][W-1:0] id [0:N-1];
  logic [N_PORTS-1:0]             ov [0:N-1];
  logic [N_PORTS-1:0]             orr[0:N-1];
  logic [N_PORTS-1:0][W-1:0] od [0:N-1];

  genvar x, y;
  generate
    for (y = 0; y < MESH_Y; y++) begin : g_y
      for (x = 0; x < MESH_X; x++) begin : g_x
        localparam int K = y*MESH_X + x;

        noc_router #(
          .MESH_X(MESH_X), .X_POS(x), .Y_POS(y), .FIFO_DEPTH(FIFO_DEPTH), .W(W)
        ) u_router (
          .clk       (clk),
          .rst_n     (rst_n),
          .in_valid  (iv[K]),
          .in_ready  (ir[K]),
          .in_flit   (id[K]),
          .out_valid (ov[K]),
          .out_ready (orr[K]),
          .out_flit  (od[K])
        );

        // local port
        logic         lv;            // injection register
        logic [W-1:0] ld;
        always_ff @(posedge clk or negedge rst_n)
          if (!rst_n) lv <= 1'b0;
          else        lv <= inj_valid[K] && ir[K][P_LOCAL];
        always_ff @(posedge clk) ld <= inj_flit[K];
        assign iv[K][P_LOCAL]  = lv;
        assign id[K][P_LOCAL]  = ld;
        assign inj_ready[K]    = ir[K][P_LOCAL];
        if (EJ_FIFO) begin : g_ej
          sync_fifo #(.WIDTH(W), .DEPTH(FIFO_DEPTH)) u_ej (
            .clk(clk), .rst_n(rst_n),
            .wr_valid(ov[K][P_LOCAL]), .wr_ready(orr[K][P_LOCAL]), .wr_data(od[K][P_LOCAL]),
            .rd_valid(ej_valid[K]), .rd_ready(ej_ready[K]), .rd_data(ej_flit[K]));
        end else begin : g_ej
          assign ej_valid[K]     = ov[K][P_LOCAL];
          assign ej_flit[K]      = od[K][P_LOCAL];
          assign orr[K][P_LOCAL] = 1'b1;
        end

        // north neighbour
        if (y > 0) begin : g_n
          assign iv[K][P_NORTH]  = ov[K-MESH_X][P_SOUTH];
          assign id[K][P_NORTH]  = od[K-MESH_X][P_SOUTH];
          assign orr[K][P_NORTH] = ir[K-MESH_X][P_SOUTH];
        end else begin : g_nt
          assign iv[K][P_NORTH]  = 1'b0;
          assign id[K][P_NORTH]  = '0;
          assign orr[K][P_NORTH] = 1'b0;
        end

        // south neighbour
        if (y < MESH_Y-1) begin : g_s
          assign iv[K][P_SOUTH]  = ov[K+MESH_X][P_NORTH];
          assign id[K][P_SOUTH]  = od[K+MESH_X][P_NORTH];
          assign orr[K][P_SOUTH] = ir[K+MESH_X][P_NORTH];
        end else begin : g_st
          assign iv[K][P_SOUTH]  = 1'b0;
          assign id[K][P_SOUTH]  = '0;
          assign orr[K][P_SOUTH] = 1'b0;
        end

        // east neighbour
        if (x < MESH_X-1) begin : g_e
          assign iv[K][P_EAST]  = ov[K+1][P_WEST];
          assign id[K][P_EAST]  = od[K+1][P_WEST];
          assign orr[K][P_EAST] = ir[K+1][P_WEST];
        end else begin : g_et
          assign iv[K][P_EAST]  = 1'b0;
          assign id[K][P_EAST]  = '0;
          assign orr[K][P_EAST] = 1'b0;
        end

        // west neighbour
        if (x > 0) begin : g_w
          assign iv[K][P_WEST]  = ov[K-1][P_EAST];
          assign id[K][P_WEST]  = od[K-1][P_EAST];
          assign orr[K][P_WEST] = ir[K-1][P_EAST];
        end else begin : g_wt
          assign iv[K][P_WEST]  = 1'b0;
          assign id[K][P_WEST]  = '0;
          assign orr[K][P_WEST] = 1'b0;
        end
      end
    end
  endgenerate
endmodule
