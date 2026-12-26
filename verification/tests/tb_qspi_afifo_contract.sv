`timescale 1ns/1ps
// Self-checking contract bench for m_qspi_async_fifo on the pinned shared AFIFO (BUG-037).
//   TC_AFIFO_CONTRACT  the FIFO semantics every QSPI consumer relies on, with two unrelated clocks:
//                      reset state; underflow pulse on a pop while empty; show-ahead read (the
//                      oldest entry is on o_rd_data while not empty, before any pop, PB-05);
//                      full and the overflow pulse at PARA_FIFO_DEPTH entries; the read-side
//                      o_rd_full threshold (BUG-022); order of 64 random entries with random
//                      push/pop gaps.
// A change of the 001_AsyncGrayFIFO pin in rtl/filelist.f needs this testcase and the full bug
// regression to pass.
module tb_qspi_afifo_contract #(parameter int DEPTH = 16);

  logic        clk_wr = 1'b0;
  logic        clk_rd = 1'b0;
  logic        rst_n  = 1'b0;
  logic        wr_en  = 1'b0;
  logic [31:0] wr_data = '0;
  logic        rd_en  = 1'b0;
  wire         full, overflow, wr_thr;
  wire  [31:0] rd_data;
  wire         empty, underflow, rd_full;

  always #5 clk_wr = ~clk_wr;
  always #3.5 clk_rd = ~clk_rd;

  m_qspi_async_fifo #(
    .PARA_FIFO_DEPTH  (DEPTH),
    .PARA_FIFO_DATA_W (32'd32)
  ) dut (
    .i_clk_wr    (clk_wr),
    .i_rst_n_wr  (rst_n),
    .i_wr_en     (wr_en),
    .i_wr_data   (wr_data),
    .o_full      (full),
    .o_wr_thr    (wr_thr),
    .i_clk_rd    (clk_rd),
    .i_rst_n_rd  (rst_n),
    .i_rd_en     (rd_en),
    .o_rd_data   (rd_data),
    .o_empty     (empty),
    .o_rd_full   (rd_full)
  );

  // The wrapper has no error outputs; the pulses are read at the shared FIFO.
  assign overflow  = dut.u_afifo_wr.o_overflow;
  assign underflow = dut.u_afifo_rd.o_underflow;

  integer errors = 0;
  integer n_ovf = 0, n_udf = 0, n_pop = 0;
  logic [31:0] exp_q[$];
  logic        check_pop = 1'b0;

  always @(posedge clk_wr) if (overflow) n_ovf++;
  always @(posedge clk_rd) if (underflow) n_udf++;

  // A pop takes the word shown on o_rd_data at the popping edge (show-ahead).
  always @(posedge clk_rd) if (check_pop && rd_en && !empty) begin
    logic [31:0] e;
    n_pop++;
    if (exp_q.size() == 0) begin
      errors++; $display("  CHECK FAIL: pop with no expected entry");
    end else begin
      e = exp_q.pop_front();
      if (rd_data !== e) begin
        errors++; $display("  CHECK FAIL: pop %0d read 0x%08h, expected 0x%08h", n_pop, rd_data, e);
      end
    end
  end

  task automatic expect_eq(input logic [31:0] got, input logic [31:0] exp, input string what);
    if (got !== exp) begin
      errors++; $display("  CHECK FAIL: %s = 0x%0h, expected 0x%0h", what, got, exp);
    end
  endtask

  task automatic push(input logic [31:0] d);
    @(negedge clk_wr); wr_en = 1'b1; wr_data = d;
    @(negedge clk_wr); wr_en = 1'b0;
  endtask

  task automatic pop_one();
    @(negedge clk_rd); rd_en = 1'b1;
    @(negedge clk_rd); rd_en = 1'b0;
  endtask

  task automatic settle();
    repeat (8) @(posedge clk_rd);
    repeat (8) @(posedge clk_wr);
  endtask

  initial begin
    string tc;
    if (!$value$plusargs("TC=%s", tc)) tc = "TC_AFIFO_CONTRACT";
    repeat (4) @(posedge clk_wr);
    rst_n = 1'b1;
    settle();

    // Reset state
    expect_eq(empty, 1, "empty after reset");
    expect_eq(full, 0, "full after reset");
    expect_eq(rd_full, 0, "rd_full after reset");

    // Underflow: a pop while empty pulses o_underflow and changes nothing else
    pop_one(); settle();
    if (n_udf == 0) begin errors++; $display("  CHECK FAIL: no underflow pulse on a pop while empty"); end
    expect_eq(empty, 1, "empty after underflow");

    // Show-ahead: the oldest word is visible before any pop and stays there
    push(32'hA5A5_0001); push(32'hA5A5_0002); settle();
    expect_eq(empty, 0, "empty with two entries");
    repeat (5) begin
      @(posedge clk_rd); expect_eq(rd_data, 32'hA5A5_0001, "show-ahead data before a pop");
    end
    exp_q.push_back(32'hA5A5_0001); exp_q.push_back(32'hA5A5_0002);
    check_pop = 1'b1;
    pop_one(); settle();
    expect_eq(rd_data, 32'hA5A5_0002, "show-ahead data after one pop");
    pop_one(); settle();
    expect_eq(empty, 1, "empty after two pops");

    // Full, overflow and the read-side full threshold
    for (int i = 0; i < DEPTH; i++) begin
      exp_q.push_back(32'hF000_0000 + i); push(32'hF000_0000 + i);
    end
    settle();
    expect_eq(full, 1, "full at DEPTH entries");
    expect_eq(rd_full, 1, "rd_full at DEPTH entries");
    push(32'hDEAD_BEEF); settle();
    if (n_ovf == 0) begin errors++; $display("  CHECK FAIL: no overflow pulse on a push while full"); end
    for (int i = 0; i < DEPTH; i++) pop_one();
    settle();
    expect_eq(empty, 1, "empty after draining");
    expect_eq(rd_full, 0, "rd_full after draining");

    // Order of 64 random entries with random push/pop gaps on both clocks
    fork
      begin
        for (int i = 0; i < 64; i++) begin
          logic [31:0] d;
          d = $urandom;
          @(negedge clk_wr);
          while (full) @(negedge clk_wr);
          exp_q.push_back(d); wr_en = 1'b1; wr_data = d;
          @(negedge clk_wr); wr_en = 1'b0;
          repeat ($urandom_range(0, 3)) @(negedge clk_wr);
        end
      end
      begin
        int got;
        got = 0;
        while (got < 64) begin
          @(negedge clk_rd);
          rd_en = !empty && ($urandom_range(0, 2) != 0);
          if (rd_en) got++;
        end
        @(negedge clk_rd); rd_en = 1'b0;
      end
    join
    settle();
    expect_eq(exp_q.size(), 0, "entries left unread");
    expect_eq(n_pop, 2 + DEPTH + 64, "number of checked pops");

    if (errors == 0) $display("TEST %s PASS", tc);
    else $display("TEST %s FAIL (%0d errors)", tc, errors);
    $finish;
  end

  initial begin
    #2_000_000;
    $display("TEST TC_AFIFO_CONTRACT FAIL (timeout)");
    $finish;
  end
endmodule
