// ---------------------------------------------------------------------------
// tb_noc_cc : self-checking system testbench
//
// Always-on checkers
//   * golden memory  : every load / atomic result is compared with a model
//                      updated in completion order
//   * SWMR invariant : a line in E or M anywhere has no other valid copy
//   * grant invariant: a directory grants M only when no other copy is left
//   * watchdog       : any core request pending too long is a deadlock
//
// Tests: directed MESI, latency table, atomic counter, spin lock,
//        producer/consumer, random stress, final read-back.
// Plusargs: +vcd  +directed  +ops=<n>  +seed=<n>
//
// Fault injection: compile with one of -DBUG_INV_IGNORED, -DBUG_NO_DOWNGRADE,
// -DBUG_NO_ACK_WAIT, -DBUG_WB_DATA_LOST, -DBUG_STALE_PUT. The checkers must
// then report errors; this proves the testbench can see real protocol bugs.
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_noc_cc;
  import ccnoc_pkg::*;
  parameter int MESH_X  = 2;
  parameter int MESH_Y  = 2;
  parameter int L1_SETS = 16;
  localparam int N       = MESH_X * MESH_Y;
  localparam int IDX_W   = $clog2(L1_SETS);
  localparam int TAG_W   = LADDR_W - IDX_W;
  localparam int N_WORDS = 1 << (ADDR_W-2);
  localparam int TIMEOUT = 20000;

  logic clk = 0, rst_n = 0;
  always #5 clk = ~clk;

  logic                     init_done;
  logic [N-1:0]             creq_valid, creq_ready, cresp_valid;
  logic [N-1:0][1:0]        creq_op;
  logic [N-1:0][ADDR_W-1:0] creq_addr;
  logic [N-1:0][WORD_W-1:0] creq_wdata, cresp_rdata;
  logic [N-1:0][5:0]        events;

  noc_cc_top #(.MESH_X(MESH_X), .MESH_Y(MESH_Y), .L1_SETS(L1_SETS)) dut (
    .clk(clk), .rst_n(rst_n), .init_done(init_done),
    .creq_valid(creq_valid), .creq_ready(creq_ready), .creq_op(creq_op),
    .creq_addr(creq_addr), .creq_wdata(creq_wdata),
    .cresp_valid(cresp_valid), .cresp_rdata(cresp_rdata), .events(events));

  integer errors = 0;
  integer checks = 0;
  integer cyc    = 0;
  always @(posedge clk) cyc <= cyc + 1;

  // =========================================================================
  // Core driver
  // =========================================================================
  task automatic do_op(input int c, input logic [1:0] op,
                       input logic [ADDR_W-1:0] addr, input logic [31:0] wd,
                       output logic [31:0] rd);
    creq_valid[c] <= 1'b1;
    creq_op[c]    <= op;
    creq_addr[c]  <= addr;
    creq_wdata[c] <= wd;
    @(posedge clk);
    while (!creq_ready[c]) @(posedge clk);
    creq_valid[c] <= 1'b0;
    @(posedge clk);
    while (!cresp_valid[c]) @(posedge clk);
    rd = cresp_rdata[c];
  endtask

  // =========================================================================
  // Golden-memory checker
  // =========================================================================
  logic [31:0]        golden  [0:N_WORDS-1];
  logic [N_WORDS-1:0] touched;
  logic [1:0]         p_op    [0:N-1];
  logic [ADDR_W-1:0]  p_addr  [0:N-1];
  logic [31:0]        p_wd    [0:N-1];
  integer             pend    [0:N-1];
  integer g, w;

  initial begin
    for (g = 0; g < N_WORDS; g = g + 1) golden[g] = 0;
    for (g = 0; g < N; g = g + 1) begin
      pend[g] = 0; p_op[g] = 0; p_addr[g] = 0; p_wd[g] = 0;
    end
    touched = '0;
  end

  always @(posedge clk) if (rst_n) begin
    for (g = 0; g < N; g = g + 1) begin
      if (cresp_valid[g]) begin
        w = p_addr[g] >> 2;
        pend[g] = 0;
        if (p_op[g] != OP_STORE) begin
          checks = checks + 1;
          if (cresp_rdata[g] !== golden[w]) begin
            errors = errors + 1;
            $display("ERROR %0t core %0d op %0d addr %h: got %h expected %h",
                     $time, g, p_op[g], p_addr[g], cresp_rdata[g], golden[w]);
          end
        end
        if (p_op[g] == OP_AMOADD)     golden[w] = golden[w] + p_wd[g];
        else if (p_op[g] != OP_LOAD)  golden[w] = p_wd[g];
        touched[w] = 1'b1;
      end
      if (pend[g] != 0) begin
        pend[g] = pend[g] + 1;
        if (pend[g] > TIMEOUT) begin
          $display("ERROR %0t DEADLOCK: core %0d op %0d addr %h", $time, g, p_op[g], p_addr[g]);
          $display("TEST FAILED");
          $finish;
        end
      end
      if (creq_valid[g] && creq_ready[g]) begin
        p_op[g] = creq_op[g]; p_addr[g] = creq_addr[g]; p_wd[g] = creq_wdata[g];
        pend[g] = 1;
      end
    end
  end

  // =========================================================================
  // SWMR checker and race coverage, using hierarchical taps
  // =========================================================================
  logic [1:0]       st_f [0:N*L1_SETS-1];   // index = core*L1_SETS + set
  logic [TAG_W-1:0] tg_f [0:N*L1_SETS-1];
  logic [N-1:0] cov_wbfwd, cov_stale, cov_invupg;
  logic [N-1:0]       gm_v;                     // directory is granting M
  logic [LADDR_W-1:0] gm_la  [0:N-1];
  logic [ID_W-1:0]    gm_src [0:N-1];
  genvar gn, gs;
  generate
    for (gn = 0; gn < N; gn++) begin : g_tap
      for (gs = 0; gs < L1_SETS; gs++) begin : g_set
        assign st_f[gn*L1_SETS+gs] = dut.g_node[gn].u_node.u_l1.state_q[gs];
        assign tg_f[gn*L1_SETS+gs] = dut.g_node[gn].u_node.u_l1.tag_q[gs];
      end
      assign gm_v[gn]   = dut.g_node[gn].u_node.u_dir.st == 4'd7 &&
                          dut.g_node[gn].u_node.u_dir.grant_q == MSG_DATA_M;
      assign gm_la[gn]  = dut.g_node[gn].u_node.u_dir.rq.laddr;
      assign gm_src[gn] = dut.g_node[gn].u_node.u_dir.rq.src;
      // forward answered from the write-back buffer
      assign cov_wbfwd[gn]  = dut.g_node[gn].u_node.u_l1.f_send &&
                              dut.g_node[gn].u_node.u_l1.f_last &&
                              dut.g_node[gn].u_node.u_l1.f.mtype != MSG_INV &&
                              dut.g_node[gn].u_node.u_l1.f_wb_hit;
      // PUT that lost its race at the directory
      assign cov_stale[gn]  = dut.g_node[gn].u_node.u_dir.st == 4'd3 &&
                              dut.g_node[gn].u_node.u_dir.is_put &&
                              !dut.g_node[gn].u_node.u_dir.put_live;
      // S copy invalidated while its own upgrade is outstanding
      assign cov_invupg[gn] = dut.g_node[gn].u_node.u_l1.f_send &&
                              dut.g_node[gn].u_node.u_l1.f.mtype == MSG_INV &&
                              (dut.g_node[gn].u_node.u_l1.cst == 4'd3 ||
                               dut.g_node[gn].u_node.u_l1.cst == 4'd4) &&
                              dut.g_node[gn].u_node.u_l1.f_arr_hit &&
                              dut.g_node[gn].u_node.u_l1.f.laddr ==
                              dut.g_node[gn].u_node.u_l1.la_q;
    end
  endgenerate

  // =========================================================================
  // Waveform helpers: text signals, shown as ASCII in GTKWave
  // =========================================================================
  localparam logic [ADDR_W-1:0] A = 16'h1000;     // line followed in the waves, home 0

  function automatic logic [63:0] msg_s(input logic v, input logic [3:0] m);
    if (!v) msg_s = "-";
    else case (m)
      MSG_GETS:     msg_s = "GETS";
      MSG_GETM:     msg_s = "GETM";
      MSG_PUTM:     msg_s = "PUTM";
      MSG_PUTE:     msg_s = "PUTE";
      MSG_INV:      msg_s = "INV";
      MSG_FWD_GETS: msg_s = "FWD_GETS";
      MSG_FWD_GETM: msg_s = "FWD_GETM";
      MSG_DATA_S:   msg_s = "DATA_S";
      MSG_DATA_E:   msg_s = "DATA_E";
      MSG_DATA_M:   msg_s = "DATA_M";
      MSG_WB_ACK:   msg_s = "WB_ACK";
      MSG_INV_ACK:  msg_s = "INV_ACK";
      MSG_WB_DATA:  msg_s = "WB_DATA";
      MSG_UNBLOCK:  msg_s = "UNBLOCK";
      default:      msg_s = "?";
    endcase
  endfunction

  localparam int SA = (A >> OFF_W) & (L1_SETS-1);
  generate
    for (gn = 0; gn < N; gn++) begin : g_mon
      wire              valid  = creq_valid[gn];
      wire              ready  = creq_ready[gn];
      wire [ADDR_W-1:0] addr   = creq_addr[gn];
      wire [WORD_W-1:0] wdata  = creq_wdata[gn];
      wire              rvalid = cresp_valid[gn];
      wire [WORD_W-1:0] rdata  = cresp_rdata[gn];
      wire [3:0] cst = dut.g_node[gn].u_node.u_l1.cst;
      wire [3:0] dst = dut.g_node[gn].u_node.u_dir.st;
      wire [1:0] sA  = (tg_f[gn*L1_SETS+SA] === (A >> (OFF_W+IDX_W))) ?
                       st_f[gn*L1_SETS+SA] : ST_I;
      wire [7:0]  mesi_A  = (sA == ST_M) ? "M" : (sA == ST_E) ? "E" : (sA == ST_S) ? "S" : "I";
      wire [63:0] op_name = (creq_op[gn] == OP_LOAD)   ? "LOAD" :
                            (creq_op[gn] == OP_STORE)  ? "STORE" :
                            (creq_op[gn] == OP_AMOADD) ? "AMOADD" : "AMOSWAP";
      wire [63:0] l1_fsm  = (cst == 0) ? "IDLE" : (cst == 1) ? "LOOKUP" : (cst == 2) ? "PUT" :
                            (cst == 3) ? "REQ"  : (cst == 4) ? "WAIT"   : (cst == 5) ? "EXEC" :
                            (cst == 6) ? "ALU"  : (cst == 7) ? "COMMIT" :
                            (cst == 9) ? "MERGE" : "RETRY";
      wire [63:0] dir_fsm = (dst == 0) ? "INIT" : (dst == 1) ? "IDLE" : (dst == 2) ? "READ" :
                            (dst == 3) ? "EXEC" : (dst == 4) ? "INV"  : (dst == 5) ? "INVWAIT" :
                            (dst == 6) ? "FWD"  : (dst == 7) ? "DATA" : (dst == 8) ? "WAIT" :
                            (dst == 9) ? "WBACK" : "LATCH";
      flit_t f0, f1, f2;
      assign f0 = dut.f0o[gn];
      assign f1 = dut.f1o[gn];
      assign f2 = dut.f2o[gn];
      wire [63:0] vn0_req = msg_s(dut.v0o[gn], f0.mtype);
      wire [63:0] vn1_fwd = msg_s(dut.v1o[gn], f1.mtype);
      wire [63:0] vn2_rsp = msg_s(dut.v2o[gn], f2.mtype);
    end
  endgenerate

  integer a, b, s, e;
  integer ev_cnt [0:5];
  integer n_wbfwd = 0, n_stale = 0, n_invupg = 0;
  initial for (e = 0; e < 6; e = e + 1) ev_cnt[e] = 0;

  always @(negedge clk) if (rst_n) begin
    for (s = 0; s < L1_SETS; s = s + 1)
      for (a = 0; a < N; a = a + 1)
        if (st_f[a*L1_SETS+s] >= ST_E)                                 // E or M
          for (b = 0; b < N; b = b + 1)
            if (b != a && st_f[b*L1_SETS+s] != ST_I && tg_f[a*L1_SETS+s] == tg_f[b*L1_SETS+s]) begin
              errors = errors + 1;
              $display("ERROR %0t SWMR: set %0d tag %h core %0d state %0d, core %0d state %0d",
                       $time, s, tg_f[a*L1_SETS+s], a, st_f[a*L1_SETS+s], b, st_f[b*L1_SETS+s]);
            end
    // Grant invariant: M is granted only after every other copy is gone
    for (a = 0; a < N; a = a + 1)
      if (gm_v[a])
        for (b = 0; b < N; b = b + 1) begin
          s = gm_la[a] & (L1_SETS-1);
          if (b != gm_src[a] && st_f[b*L1_SETS+s] != ST_I &&
              tg_f[b*L1_SETS+s] == (gm_la[a] >> IDX_W)) begin
            errors = errors + 1;
            $display("ERROR %0t GRANT: directory %0d grants M on line %h, core %0d still holds it",
                     $time, a, gm_la[a], b);
          end
        end
    for (a = 0; a < N; a = a + 1) begin
      for (e = 0; e < 6; e = e + 1) if ((events[a] >> e) & 1) ev_cnt[e] = ev_cnt[e] + 1;
      if (cov_wbfwd[a])  n_wbfwd  = n_wbfwd + 1;
      if (cov_stale[a])  n_stale  = n_stale + 1;
      if (cov_invupg[a]) n_invupg = n_invupg + 1;
    end
    if (errors > 20) begin
      $display("Too many errors, stopping");
      $display("TEST FAILED");
      $finish;
    end
  end

  // =========================================================================
  // Parallel per-core programs
  // =========================================================================
  localparam logic [ADDR_W-1:0] A_CTR  = 16'h0100;
  localparam logic [ADDR_W-1:0] A_LOCK = 16'h0210;
  localparam logic [ADDR_W-1:0] A_CRIT = 16'h0220;
  localparam logic [ADDR_W-1:0] A_FLAG = 16'h0330;
  localparam logic [ADDR_W-1:0] A_BUF  = 16'h0340;
  localparam int N_AMO = 50, N_LOCK = 15, N_MSG = 20;

  integer phase = 0;
  integer n_ops = 2000;
  integer base_seed = 1;
  logic [N-1:0] done;

  genvar gc;
  generate
    for (gc = 0; gc < N; gc++) begin : g_core
      integer i, j, seed, r;
      logic [31:0] rd;
      logic [ADDR_W-1:0] ad;

      initial begin
        done[gc] = 1'b0;

        // ---- phase 1: atomic counter
        wait (phase == 1);
        for (i = 0; i < N_AMO; i = i + 1) do_op(gc, OP_AMOADD, A_CTR, 1, rd);
        done[gc] = 1'b1;

        // ---- phase 2: test-and-set lock around a plain load + store
        wait (phase == 2);
        for (i = 0; i < N_LOCK; i = i + 1) begin
          rd = 1;
          while (rd != 0) begin
            do_op(gc, OP_AMOSWAP, A_LOCK, 1, rd);
            if (rd != 0) begin                       // spin on the local copy
              rd = 1;
              while (rd != 0) do_op(gc, OP_LOAD, A_LOCK, 0, rd);
              rd = 1;
            end
          end
          do_op(gc, OP_LOAD,  A_CRIT, 0, rd);
          do_op(gc, OP_STORE, A_CRIT, rd + 1, rd);
          do_op(gc, OP_STORE, A_LOCK, 0, rd);
        end
        done[gc] = 1'b1;

        // ---- phase 3: core 0 produces, all others consume.
        //      flag line and per-consumer acknowledge counter
        wait (phase == 3);
        for (i = 1; i <= N_MSG; i = i + 1) begin
          if (gc == 0) begin
            for (j = 0; j < 4; j = j + 1)
              do_op(gc, OP_STORE, A_BUF + j*4, i*100 + j, rd);
            do_op(gc, OP_STORE, A_FLAG, i, rd);
            rd = 0;
            while (rd != i*(N-1)) do_op(gc, OP_LOAD, A_FLAG + 16'h40, 0, rd);
          end else begin
            rd = 0;
            while (rd != i) do_op(gc, OP_LOAD, A_FLAG, 0, rd);
            for (j = 0; j < 4; j = j + 1) begin
              do_op(gc, OP_LOAD, A_BUF + j*4, 0, rd);
              if (rd !== i*100 + j) begin
                errors = errors + 1;
                $display("ERROR %0t consumer %0d msg %0d word %0d got %0d", $time, gc, i, j, rd);
              end
            end
            do_op(gc, OP_AMOADD, A_FLAG + 16'h40, 1, rd);
          end
        end
        done[gc] = 1'b1;

        // ---- phase 4: random stress
        wait (phase == 4);
        seed = base_seed * 7919 + gc * 104729 + 17;
        for (i = 0; i < n_ops; i = i + 1) begin
          r = $random(seed);
          if (r[3:0] == 4'd0)
            ad = {r[31:18], 2'b00};                          // anywhere
          else
            // 24 hot lines: 4 sets x 6 conflicting tags
            ad = (((r[13:8] % 6) << IDX_W | r[5:4]) << OFF_W) | (r[7:6] << 2);
          j = $random(seed);
          case (j[2:0])
            3'd0, 3'd1, 3'd2, 3'd3: do_op(gc, OP_LOAD, ad, 0, rd);
            3'd4, 3'd5:             do_op(gc, OP_STORE, ad, $random(seed), rd);
            3'd6:                   do_op(gc, OP_AMOADD, ad, 1 + gc, rd);
            default:                do_op(gc, OP_AMOSWAP, ad, $random(seed), rd);
          endcase
          if (j[7:4] == 0) repeat (j[11:8]) @(posedge clk);
        end
        done[gc] = 1'b1;
      end
    end
  endgenerate

  task automatic run_phase(input int p);
    int t0;
    done  = '0;
    t0    = cyc;
    phase = p;
    wait (&done);
    @(posedge clk);
    $display("    finished in %0d cycles", cyc - t0);
  endtask

  // =========================================================================
  // Directed helpers
  // =========================================================================
  task automatic expect_st(input int c, input logic [ADDR_W-1:0] addr,
                           input logic [1:0] exp, input string what);
    logic [1:0] got;
    int idx;
    repeat (2) @(negedge clk);
    idx = (addr >> OFF_W) & (L1_SETS-1);
    got = (tg_f[c*L1_SETS+idx] == (addr >> (OFF_W+IDX_W))) ? st_f[c*L1_SETS+idx] : ST_I;
    checks = checks + 1;
    if (got !== exp) begin
      errors = errors + 1;
      $display("ERROR %0t %s: core %0d addr %h state %0d expected %0d", $time, what, c, addr, got, exp);
    end
    @(posedge clk);
  endtask

  task automatic timed(input int c, input logic [1:0] op, input logic [ADDR_W-1:0] addr,
                       input string what);
    int t0;
    logic [31:0] rd;
    repeat (40) @(posedge clk);             // let the previous transaction close
    t0 = cyc;
    do_op(c, op, addr, 32'hAB, rd);
    $display("    %-44s %0d cycles", what, cyc - t0);
  endtask

  // =========================================================================
  // Main sequence
  // =========================================================================
  integer q, nread;
  logic [31:0] v;
  localparam logic [ADDR_W-1:0] CONF = L1_SETS << OFF_W;             // same set, next tag

  initial begin
    creq_valid = '0; creq_op = '0; creq_addr = '0; creq_wdata = '0;
    if ($value$plusargs("ops=%d", n_ops))      ;
    if ($value$plusargs("seed=%d", base_seed)) ;
    if ($test$plusargs("vcd")) begin
      $dumpfile("tb_noc_cc.vcd");
      $dumpvars(0, tb_noc_cc);
    end
    repeat (5) @(posedge clk);
    rst_n <= 1'b1;
    wait (init_done);
    repeat (2) @(posedge clk);
    $display("=== NoC cache coherence: %0dx%0d mesh, %0d L1 sets, seed %0d ===",
             MESH_X, MESH_Y, L1_SETS, base_seed);

    $display("[1] Directed MESI transitions");
    do_op(0, OP_LOAD, A, 0, v);
    expect_st(0, A, ST_E, "I->E on sole read");
    do_op(0, OP_STORE, A, 32'h1111, v);
    expect_st(0, A, ST_M, "E->M silent upgrade");
    do_op(1, OP_LOAD, A, 0, v);                       // dirty data forwarded
    expect_st(0, A, ST_S, "M->S on remote read");
    expect_st(1, A, ST_S, "I->S");
    do_op(N-1, OP_STORE, A+4, 32'h2222, v);
    expect_st(0, A, ST_I, "S->I on remote write");
    if (N > 2) expect_st(1, A, ST_I, "S->I on remote write");   // with 2 cores, core 1 is the writer
    expect_st(N-1, A, ST_M, "I->M");
    do_op(0, OP_AMOADD, A, 1, v);                     // M moves between caches
    expect_st(N-1, A, ST_I, "M->I on remote write");
    expect_st(0, A, ST_M, "I->M cache to cache");
    do_op(0, OP_LOAD, A+CONF, 0, v);                  // dirty eviction
    expect_st(0, A, ST_I, "M evicted");
    expect_st(0, A+CONF, ST_E, "replacement line");
    do_op(0, OP_LOAD, A+2*CONF, 0, v);                // clean E eviction
    do_op(1, OP_LOAD, A, 0, v);                       // memory has new data
    expect_st(1, A, ST_E, "E after write-back");
    do_op(0, OP_LOAD, A, 0, v);
    expect_st(1, A, ST_S, "E->S on remote read");
    do_op(1, OP_STORE, A, 32'h3333, v);               // S->M upgrade
    expect_st(1, A, ST_M, "S->M upgrade");
    expect_st(0, A, ST_I, "S->I on upgrade");
    $display("    errors so far: %0d", errors);

    $display("[2] Unloaded latency, request to response");
    timed(0, OP_LOAD,  16'h2000, "load miss, home = local tile");
    timed(0, OP_LOAD,  16'h2000, "load hit");
    timed(0, OP_LOAD,  16'h2010, "load miss, home 1 hop away");
    if (N > 2) timed(0, OP_LOAD,  16'h2000 + (N-1)*16, "load miss, home at opposite corner");
    timed(1, OP_STORE, 16'h2000, "store miss, line E in core 0 (3-hop c2c)");
    timed(0, OP_LOAD,  16'h2000, "load miss, line M in core 1 (3-hop c2c)");
    timed(0, OP_STORE, 16'h2000, "store upgrade, 1 other sharer");

    if (!$test$plusargs("directed")) begin           // +directed: short run for waveforms
    $display("[3] Atomic counter: %0d cores x %0d increments", N, N_AMO);
    run_phase(1);
    do_op(N-1, OP_LOAD, A_CTR, 0, v);
    if (v !== N*N_AMO) begin errors = errors + 1; $display("ERROR counter %0d", v); end
    else $display("    counter = %0d", v);

    $display("[4] Spin lock: %0d cores x %0d critical sections", N, N_LOCK);
    run_phase(2);
    do_op(0, OP_LOAD, A_CRIT, 0, v);
    if (v !== N*N_LOCK) begin errors = errors + 1; $display("ERROR critical count %0d", v); end
    else $display("    protected count = %0d", v);

    $display("[5] Producer / consumers: %0d messages", N_MSG);
    run_phase(3);

    $display("[6] Random stress: %0d cores x %0d operations", N, n_ops);
    run_phase(4);

    $display("[7] Read back every touched word");
    nread = 0;
    for (q = 0; q < N_WORDS; q = q + 1)
      if (touched[q]) begin
        do_op(q % N, OP_LOAD, q*4, 0, v);
        nread = nread + 1;
      end
    $display("    %0d words read", nread);
    end

    repeat (50) @(posedge clk);
    $display("--- Statistics ---");
    $display("    hits=%0d misses=%0d upgrades=%0d owned_evictions=%0d",
             ev_cnt[5], ev_cnt[4], ev_cnt[3], ev_cnt[2]);
    $display("    invalidations=%0d cache_to_cache=%0d", ev_cnt[1], ev_cnt[0]);
    $display("--- Race coverage ---");
    $display("    forward hit write-back buffer=%0d stale PUT at directory=%0d INV during upgrade=%0d",
             n_wbfwd, n_stale, n_invupg);
    $display("--- checks=%0d errors=%0d cycles=%0d", checks, errors, cyc);
    if (errors == 0) $display("TEST PASSED"); else $display("TEST FAILED");
    $finish;
  end
endmodule
