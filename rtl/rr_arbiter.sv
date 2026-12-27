// ---------------------------------------------------------------------------
// rr_arbiter : round-robin arbiter. The grant is held while the winner is
// stalled (accept low), so a valid flit never changes before it is taken.
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
module rr_arbiter #(
  parameter int N = 5
)(
  input  logic         clk,
  input  logic         rst_n,
  input  logic [N-1:0] req,
  input  logic         accept,   // downstream ready
  output logic [N-1:0] grant     // one-hot, zero when no request
);
  logic [N-1:0] mask;            // requesters still to be served this round
  logic         locked;
  logic [N-1:0] locked_grant;
  logic [N-1:0] masked, pick_m, pick_u, pick;

  assign masked = req & mask;
  assign pick_m = masked & (~masked + 1'b1);   // lowest set bit
  assign pick_u = req    & (~req    + 1'b1);
  assign pick   = (|masked) ? pick_m : pick_u;
  assign grant  = locked ? locked_grant : pick;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      mask         <= '1;
      locked       <= 1'b0;
      locked_grant <= '0;
    end else if (|grant) begin
      if (accept) begin
        locked <= 1'b0;
        mask   <= ~(grant | (grant - 1'b1));   // strictly above the winner
      end else begin
        locked       <= 1'b1;
        locked_grant <= grant;
      end
    end
  end
endmodule
