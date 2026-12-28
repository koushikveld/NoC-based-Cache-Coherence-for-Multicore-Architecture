// ---------------------------------------------------------------------------
// rr_arbiter : round-robin arbiter with a registered one-hot grant.
//
// A grant lasts one cycle and is always used. Its requester is left out of
// the decision made in that cycle, because its request still describes the
// item that is leaving.
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
module rr_arbiter #(
  parameter int N = 5
)(
  input  logic         clk,
  input  logic         rst_n,
  input  logic [N-1:0] req,
  input  logic         enable,   // a new grant may be issued
  output logic [N-1:0] grant_nxt, // grant of the next cycle
  output logic [N-1:0] grant      // registered, one-hot or zero
);
  logic [N-1:0] mask;            // requesters still to be served this round
  logic [N-1:0] cand, masked, sel, pick, above;

  assign cand   = req & ~grant;
  assign masked = cand & mask;
  assign sel    = (|masked) ? masked : cand;

  assign grant_nxt = enable ? pick : '0;

  integer k;
  always_comb begin
    pick  = '0;
    above = '0;
    for (k = N-1; k >= 0; k = k - 1)
      if (sel[k]) begin
        pick    = '0;
        pick[k] = 1'b1;
      end
    for (k = 1; k < N; k = k + 1)
      above[k] = above[k-1] | pick[k-1];   // strictly above the winner
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      grant <= '0;
      mask  <= '1;
    end else begin
      grant <= grant_nxt;
      if (enable && (|cand)) mask <= above;
    end
  end
endmodule