// ---------------------------------------------------------------------------
// cc_node : one tile = L1 cache + home directory slice + VN2 inject/eject mux
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
module cc_node
  import ccnoc_pkg::*;
#(
  parameter int N_NODES = 4,
  parameter int NODE_ID = 0,
  parameter int L1_SETS = 16
)(
  input  logic              clk,
  input  logic              rst_n,
  output logic              init_done,
  // core
  input  logic              creq_valid,
  output logic              creq_ready,
  input  logic [1:0]        creq_op,
  input  logic [ADDR_W-1:0] creq_addr,
  input  logic [WORD_W-1:0] creq_wdata,
  output logic              cresp_valid,
  output logic [WORD_W-1:0] cresp_rdata,
  // VN0 request
  output logic              vn0_o_valid,
  input  logic              vn0_o_ready,
  output logic [FLIT_W-1:0] vn0_o_flit,
  input  logic              vn0_i_valid,
  output logic              vn0_i_ready,
  input  logic [FLIT_W-1:0] vn0_i_flit,
  // VN1 forward
  output logic              vn1_o_valid,
  input  logic              vn1_o_ready,
  output logic [FLIT_W-1:0] vn1_o_flit,
  input  logic              vn1_i_valid,
  output logic              vn1_i_ready,
  input  logic [FLIT_W-1:0] vn1_i_flit,
  // VN2 response
  output logic              vn2_o_valid,
  input  logic              vn2_o_ready,
  output logic [FLIT_W-1:0] vn2_o_flit,
  input  logic              vn2_i_valid,
  output logic              vn2_i_ready,
  input  logic [FLIT_W-1:0] vn2_i_flit,
  // {hit, miss, upgrade, evict, inv, c2c}
  output logic [5:0]        events
);
  logic              l1_rv, l1_rr, dir_rv, dir_rr;
  logic [FLIT_W-1:0] l1_rf, dir_rf;

  // ---- VN2 eject: steer by message type, never stall ----
  flit_t vi;
  assign vi = vn2_i_flit;
  wire to_dir = (vi.mtype == MSG_INV_ACK) || (vi.mtype == MSG_WB_DATA) ||
                (vi.mtype == MSG_UNBLOCK);
  assign vn2_i_ready = 1'b1;

  // ---- VN2 inject: the directory wins. It sends at most one response per
  //      transaction, so the L1 cannot starve. ----
  assign vn2_o_valid = dir_rv | l1_rv;
  assign vn2_o_flit  = dir_rv ? dir_rf : l1_rf;
  assign dir_rr      = vn2_o_ready;
  assign l1_rr       = vn2_o_ready && !dir_rv;

  l1_cache #(.N_NODES(N_NODES), .NODE_ID(NODE_ID), .SETS(L1_SETS)) u_l1 (
    .clk(clk), .rst_n(rst_n),
    .creq_valid(creq_valid), .creq_ready(creq_ready), .creq_op(creq_op),
    .creq_addr(creq_addr), .creq_wdata(creq_wdata),
    .cresp_valid(cresp_valid), .cresp_rdata(cresp_rdata),
    .req_valid(vn0_o_valid), .req_ready(vn0_o_ready), .req_flit(vn0_o_flit),
    .fwd_valid(vn1_i_valid), .fwd_ready(vn1_i_ready), .fwd_flit(vn1_i_flit),
    .rspo_valid(l1_rv), .rspo_ready(l1_rr), .rspo_flit(l1_rf),
    .rspi_valid(vn2_i_valid && !to_dir), .rspi_flit(vn2_i_flit),
    .ev_hit(events[5]), .ev_miss(events[4]), .ev_upgrade(events[3]),
    .ev_evict(events[2]), .ev_inv(events[1]), .ev_c2c(events[0])
  );

  directory #(.N_NODES(N_NODES), .NODE_ID(NODE_ID)) u_dir (
    .clk(clk), .rst_n(rst_n), .init_done(init_done),
    .req_valid(vn0_i_valid), .req_ready(vn0_i_ready), .req_flit(vn0_i_flit),
    .fwd_valid(vn1_o_valid), .fwd_ready(vn1_o_ready), .fwd_flit(vn1_o_flit),
    .rspo_valid(dir_rv), .rspo_ready(dir_rr), .rspo_flit(dir_rf),
    .rspi_valid(vn2_i_valid && to_dir), .rspi_flit(vn2_i_flit)
  );
endmodule
