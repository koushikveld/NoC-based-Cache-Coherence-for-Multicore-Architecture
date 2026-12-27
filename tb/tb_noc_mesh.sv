// ---------------------------------------------------------------------------
// tb_noc_mesh : random all-to-all traffic with random ejection back-pressure.
// Checks: right destination, no loss, no duplication, in-order per
// source/destination pair, and valid flits held stable while stalled.
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_noc_mesh;
  import ccnoc_pkg::*;
  parameter int MESH_X = 4;
  parameter int MESH_Y = 4;
  parameter int N_PKT  = 500;     // packets per node
  localparam int N = MESH_X * MESH_Y;

  logic clk = 0, rst_n = 0;
  always #5 clk = ~clk;

  logic [N-1:0]             iv, ir, ev, er;
  logic [N-1:0][FLIT_W-1:0] idat, edat;

  noc_mesh #(.MESH_X(MESH_X), .MESH_Y(MESH_Y)) dut (
    .clk(clk), .rst_n(rst_n),
    .inj_valid(iv), .inj_ready(ir), .inj_flit(idat),
    .ej_valid(ev), .ej_ready(er), .ej_flit(edat));

  integer tx_seq [0:N*N-1];       // next sequence number per src*N+dst
  integer rx_seq [0:N*N-1];
  integer sent, rcvd, errors, cyc, lat_sum, lat_max;
  integer seed = 32'h1234;
  integer sent_n [0:N-1];
  integer a, d, l, p;
  flit_t  t, r;

  logic [N-1:0]             pv, pr;
  logic [N-1:0][FLIT_W-1:0] pd;

  initial begin
    iv = '0; er = '0; idat = '0; pv = '0; pr = '0; pd = '0;
    sent = 0; rcvd = 0; errors = 0; cyc = 0; lat_sum = 0; lat_max = 0;
    for (a = 0; a < N*N; a = a + 1) begin tx_seq[a] = 0; rx_seq[a] = 0; end
    for (a = 0; a < N; a = a + 1) sent_n[a] = 0;
    if ($test$plusargs("vcd")) begin
      $dumpfile("tb_noc_mesh.vcd");
      $dumpvars(0, tb_noc_mesh);
    end
    repeat (4) @(posedge clk);
    rst_n <= 1'b1;
  end

  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    for (a = 0; a < N; a = a + 1) begin
      // stability while stalled
      if (pv[a] && !pr[a] && (!ev[a] || edat[a] !== pd[a])) begin
        errors = errors + 1;
        $display("ERROR %0t node %0d: stalled flit changed", $time, a);
      end
      // receive
      if (ev[a] && er[a]) begin
        r = edat[a];
        p = r.src*N + r.dst;
        l = cyc - r.data[63:32];
        lat_sum = lat_sum + l;
        if (l > lat_max) lat_max = l;
        rcvd = rcvd + 1;
        if (r.dst != a || r.data[31:0] !== rx_seq[p]) begin
          errors = errors + 1;
          $display("ERROR %0t node %0d: got src=%0d dst=%0d seq=%0d expected seq=%0d",
                   $time, a, r.src, r.dst, r.data[31:0], rx_seq[p]);
        end
        rx_seq[p] = rx_seq[p] + 1;
      end
      // inject
      if (!iv[a] || ir[a]) begin
        iv[a] <= 1'b0;
        if (sent_n[a] < N_PKT && ($random(seed) & 3) != 0) begin
          d = $random(seed) & (N-1);
          t = '0;
          t.src = a; t.dst = d;
          t.data[31:0]  = tx_seq[a*N+d];
          t.data[63:32] = cyc;
          tx_seq[a*N+d] = tx_seq[a*N+d] + 1;
          sent_n[a] = sent_n[a] + 1;
          sent = sent + 1;
          iv[a]   <= 1'b1;
          idat[a] <= t;
        end
      end
      er[a] <= ($random(seed) & 3) != 0;
    end
    pv = ev; pr = er; pd = edat;

    if (rcvd == N*N_PKT || cyc > 100000) begin
      if (rcvd != N*N_PKT || sent != rcvd) errors = errors + 1;
      $display("MESH %0dx%0d: sent=%0d received=%0d cycles=%0d avg_latency=%0.2f max_latency=%0d errors=%0d",
               MESH_X, MESH_Y, sent, rcvd, cyc, (1.0*lat_sum)/rcvd, lat_max, errors);
      if (errors == 0) $display("TEST PASSED"); else $display("TEST FAILED");
      $finish;
    end
  end
endmodule
