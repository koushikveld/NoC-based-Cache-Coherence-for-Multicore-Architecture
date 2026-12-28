// ---------------------------------------------------------------------------
// noc_cc_top : MESH_X x MESH_Y cache-coherent multicore memory system.
// Three separate meshes act as the three virtual networks
//   VN0 request  ->  VN1 forward  ->  VN2 response
// which breaks every message-dependency cycle.
// MESH_X*MESH_Y must be a power of two between 2 and 16.
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
module noc_cc_top
  import ccnoc_pkg::*;
#(
  parameter int MESH_X     = 2,
  parameter int MESH_Y     = 2,
  parameter int L1_SETS    = 16,
  parameter int FIFO_DEPTH = 8
)(
  input  logic                                 clk,
  input  logic                                 rst_n,
  output logic                                 init_done,
  input  logic [MESH_X*MESH_Y-1:0]             creq_valid,
  output logic [MESH_X*MESH_Y-1:0]             creq_ready,
  input  logic [MESH_X*MESH_Y-1:0][1:0]        creq_op,
  input  logic [MESH_X*MESH_Y-1:0][ADDR_W-1:0] creq_addr,
  input  logic [MESH_X*MESH_Y-1:0][WORD_W-1:0] creq_wdata,
  output logic [MESH_X*MESH_Y-1:0]             cresp_valid,
  output logic [MESH_X*MESH_Y-1:0][WORD_W-1:0] cresp_rdata,
  output logic [MESH_X*MESH_Y-1:0][5:0]        events
);
  localparam int N = MESH_X * MESH_Y;

  logic [N-1:0] node_init;
  assign init_done = &node_init;

  // o = node to network, i = network to node
  logic [N-1:0]             v0o, r0o, v0i, r0i;
  logic [N-1:0]             v1o, r1o, v1i, r1i;
  logic [N-1:0]             v2o, r2o, v2i, r2i;
  logic [N-1:0][FLIT_W-1:0] f0o, f0i, f1o, f1i, f2o, f2i;

  noc_mesh #(.MESH_X(MESH_X), .MESH_Y(MESH_Y), .FIFO_DEPTH(FIFO_DEPTH)) u_vn0_req (
    .clk(clk), .rst_n(rst_n),
    .inj_valid(v0o), .inj_ready(r0o), .inj_flit(f0o),
    .ej_valid(v0i), .ej_ready(r0i), .ej_flit(f0i));

  // Forwards never carry data, so this network is only CTRL_W bits wide
  logic [N-1:0][CTRL_W-1:0] c1o, c1i;
  noc_mesh #(.MESH_X(MESH_X), .MESH_Y(MESH_Y), .FIFO_DEPTH(FIFO_DEPTH), .W(CTRL_W)) u_vn1_fwd (
    .clk(clk), .rst_n(rst_n),
    .inj_valid(v1o), .inj_ready(r1o), .inj_flit(c1o),
    .ej_valid(v1i), .ej_ready(r1i), .ej_flit(c1i));

  noc_mesh #(.MESH_X(MESH_X), .MESH_Y(MESH_Y), .FIFO_DEPTH(FIFO_DEPTH), .EJ_FIFO(0)) u_vn2_rsp (
    .clk(clk), .rst_n(rst_n),
    .inj_valid(v2o), .inj_ready(r2o), .inj_flit(f2o),
    .ej_valid(v2i), .ej_ready(r2i), .ej_flit(f2i));

  genvar n;
  generate
    for (n = 0; n < N; n++) begin : g_node
      assign c1o[n] = f1o[n][FLIT_W-1 -: CTRL_W];
      assign f1i[n] = {c1i[n], {LINE_W{1'b0}}};
      cc_node #(.N_NODES(N), .NODE_ID(n), .L1_SETS(L1_SETS)) u_node (
        .clk(clk), .rst_n(rst_n), .init_done(node_init[n]),
        .creq_valid(creq_valid[n]), .creq_ready(creq_ready[n]),
        .creq_op(creq_op[n]), .creq_addr(creq_addr[n]), .creq_wdata(creq_wdata[n]),
        .cresp_valid(cresp_valid[n]), .cresp_rdata(cresp_rdata[n]),
        .vn0_o_valid(v0o[n]), .vn0_o_ready(r0o[n]), .vn0_o_flit(f0o[n]),
        .vn0_i_valid(v0i[n]), .vn0_i_ready(r0i[n]), .vn0_i_flit(f0i[n]),
        .vn1_o_valid(v1o[n]), .vn1_o_ready(r1o[n]), .vn1_o_flit(f1o[n]),
        .vn1_i_valid(v1i[n]), .vn1_i_ready(r1i[n]), .vn1_i_flit(f1i[n]),
        .vn2_o_valid(v2o[n]), .vn2_o_ready(r2o[n]), .vn2_o_flit(f2o[n]),
        .vn2_i_valid(v2i[n]), .vn2_i_ready(r2i[n]), .vn2_i_flit(f2i[n]),
        .events(events[n])
      );
    end
  endgenerate
endmodule
