// ---------------------------------------------------------------------------
// sync_fifo : show-ahead FIFO with an early, registered ready.
//
// wr_ready falls while DEPTH-5 or more words are stored, so words already on
// their way through a sender's pipeline registers still fit. A sender may
// therefore write up to three cycles after seeing wr_ready high; every word
// with wr_valid set is stored. DEPTH must be a power of two, at least 8.
//
// At least one slot always stays free, so the memory is written every cycle
// at the free slot and needs no write enable. Only the pointer decides
// whether the word counts.
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
module sync_fifo #(
  parameter int WIDTH = 8,
  parameter int DEPTH = 8
)(
  input  logic             clk,
  input  logic             rst_n,
  input  logic             wr_valid,
  output logic             wr_ready,
  input  logic [WIDTH-1:0] wr_data,
  output logic             rd_valid,
  input  logic             rd_ready,
  output logic [WIDTH-1:0] rd_data
);
  localparam int AW = $clog2(DEPTH);

  logic [WIDTH-1:0] mem [0:DEPTH-1];
  logic [AW-1:0]    wptr, rptr;
  wire  [AW-1:0]    count = wptr - rptr;

  assign rd_valid = (wptr != rptr);
  assign rd_data  = mem[rptr];

  always_ff @(posedge clk) mem[wptr] <= wr_data;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      wptr     <= '0;
      rptr     <= '0;
      wr_ready <= 1'b0;
    end else begin
      wr_ready <= (count <= AW'(DEPTH-5));
      if (wr_valid)             wptr <= wptr + 1'b1;
      if (rd_valid && rd_ready) rptr <= rptr + 1'b1;
    end
  end

`ifndef SYNTHESIS
  // The early ready must make an overflow impossible
  always @(posedge clk) if (rst_n && wr_valid && count == AW'(DEPTH-1)) begin
    $display("ERROR %0t %m: FIFO overflow", $time);
    $fatal(1);
  end
`endif
endmodule