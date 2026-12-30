`timescale 1ns/1ps
// Self-checking unit bench for m_qspi_controller_engine.
// Select one testcase with +TC=<name>; the bench prints "TEST <name> PASS" or "TEST <name> FAIL".
//   TC_INVALID_CMD    BUG-001  invalid command after a valid one: no CS, one fl_err, no done
//   TC_CMD_ONLY       BUG-002  WREN and erase (byte_count 0): one done, programmed CS hold
//   TC_WRITE_MODES    BUG-003  writes in modes 0..3 and 1-1-4: serial stream equals the FIFO bytes
//   TC_TX_UNDERFLOW   BUG-004  write longer than the FIFO data: tx_err, no done; exact 8-byte write
//   TC_PHASE_EDGE     BUG-009/BUG-021  IO/OE stable across every sample edge, SCLK idle at CS rise
//   TC_WORD_LEN       BUG-010  4/12/32-bit controller words, write and read, MSB and LSB first
//   TC_RX_OVERFLOW    BUG-011  overflow only on a due push; transfer stops after the unit
//   TC_UNDERFLOW_EDGE BUG-012  no partial byte on underflow; nothing clocked when DATA starts empty
//   TC_RX_STALL       BUG-020  XIP backpressure stalls SCLK instead of aborting
//   TC_CS_GLITCH      BUG-032  CS toggles exactly once per edge of a command; no pulse between phases
//   TC_IDLE_CPOL      BUG-023  SCLK at the command CPOL before CS falls; idle level from the CSR
//   TC_ILLEGAL_ENC    BUG-030  mode bits not filling a lane group and illegal word length rejected
// Define OLD_RTL to compile against the engine before BUG-006..BUG-031 (no new ports).
// Receive flag inside the engine; its name changed with the full-duplex commands.
`ifdef NO_PLAIN_SPI
  `define ENG_RD dut.reg_cmd_rd
`else
  `define ENG_RD dut.reg_rx_on
`endif
module tb_qspi_ctrl_engine_bugs;
  logic clk = 1'b0, rst_n = 1'b0;
  always #5 clk = ~clk;

  logic cmd_valid; wire cmd_ready;
  logic [2:0] fmt; logic cpol, cpha, lsb; logic [15:0] div;
  logic [7:0] cs_setup, cs_hold, cs_high; logic [3:0] cs_sel;
  logic [7:0] opc; logic [31:0] addr; logic [1:0] abytes; logic [7:0] mval; logic [4:0] mcnt;
  logic [7:0] dummy; logic rd; logic [15:0] bcnt; logic [5:0] wlen_m1; logic idle_cpol;
  logic [31:0] txmem [0:15]; integer txrd, txwr;
  wire tx_empty = (txrd == txwr);
  wire [31:0] tx_data = txmem[txrd[3:0]];
  wire tx_pop; logic rx_full, rx_stall; wire [31:0] rx_data; wire rx_push;
  logic [3:0] io_i; wire sclk; wire [0:0] cs_n; wire [3:0] io_o, io_oe;
  wire busy, done, fl_err, tx_err, rx_err;

  wire smp_clr, smp_en, smp_lsb; wire [2:0] smp_lanes; wire [31:0] rx_acc;

  m_qspi_controller_engine #(.PARA_NUM_CS(32'd1)) dut (
    .i_clk_serial(clk), .i_rst_n_serial(rst_n), .i_en(1'b1), .i_target_role(1'b0),
`ifndef OLD_RTL
    .i_idle_cpol(idle_cpol), .i_cmd_word_len_m1(wlen_m1),
`ifdef NO_RX_DELAY
    .i_rx_stall(rx_stall),
`else
    .i_rx_low({3{rx_stall}}), .i_rx_delay(4'd0),
`endif
    .i_rx_full(rx_full),
`else
    .i_rx_full(rx_full | rx_stall),
`endif
    .i_cmd_valid(cmd_valid), .o_cmd_ready(cmd_ready), .i_cmd_format(fmt), .i_cpol(cpol),
    .i_cpha(cpha), .i_lsb_first(lsb), .i_clk_divisor(div), .i_cs_setup(cs_setup),
    .i_cs_hold(cs_hold), .i_cs_high(cs_high), .i_cs_sel(cs_sel), .i_cmd_opcode(opc),
    .i_cmd_addr(addr), .i_cmd_addr_bytes(abytes), .i_cmd_mode_value(mval),
    .i_cmd_mode_count(mcnt), .i_cmd_dummy_cycles(dummy), .i_cmd_rd(rd),
`ifndef NO_PLAIN_SPI
    .i_cmd_no_opcode(1'b0), .i_cmd_duplex(1'b0),
`endif
`ifndef NO_DMA
    .i_cmd_sclk_wait(1'b0), .i_rx_wait_low(3'd0),
`endif
    .i_cmd_byte_count(bcnt), .i_tx_data(tx_data), .i_tx_empty(tx_empty), .o_tx_pop(tx_pop),
`ifndef NO_ASIL
    .i_tx_bad(1'b0),
`endif
    .o_rx_data(rx_data), .o_rx_push(rx_push),
`ifdef NO_SER_CORE
    .i_spi_io_i(io_i),
`else
    .i_abort(1'b0), .o_smp_clr(smp_clr), .o_smp_en(smp_en), .o_smp_lanes(smp_lanes),
    .o_smp_lsb_first(smp_lsb), .i_rx_acc(rx_acc),
`endif
    .o_clk_spi_ctrl(sclk), .o_spi_cs_ctrl_n(cs_n), .o_spi_io_o(io_o), .o_spi_io_oe(io_oe),
    .o_busy(busy), .o_done(done), .o_fl_err(fl_err), .o_tx_err(tx_err), .o_rx_err(rx_err));

`ifndef NO_SER_CORE
  // The receive sampler is a module of its own since the lockstep preparation of 2026-12-29.
  m_qspi_rx_sampler smp (.i_clk_serial(clk), .i_rst_n_serial(rst_n), .i_clr(smp_clr), .i_sample(smp_en),
    .i_lanes(smp_lanes), .i_lsb_first(smp_lsb), .i_spi_io_i(io_i), .o_rx_acc(rx_acc));
`endif

  always @(posedge clk) if (tx_pop) txrd <= txrd + 1;

  // ---- Read responder: one bit per DATA sample edge from rx_stream (IO1, or all lanes) ----
  bit   rx_stream [$];
  integer rx_k, n_dsamp;
  always @(posedge clk) begin
    if (dut.w_phase_sample && dut.reg_fsm_ctrl_current_state == 4'd6) begin
      n_dsamp <= n_dsamp + 1;
      if (`ENG_RD) rx_k <= rx_k + 1;
    end
  end
  always @* io_i = {2'b00, (rx_k < rx_stream.size()) ? rx_stream[rx_k] : 1'b0, 1'b0};

  // ---- Monitor: bits seen by a flash on its sample edge, CS timing, event counts ----
  bit   bits [$];
  logic [31:0] pushed [$];
  logic p_sclk, p_cs; logic [3:0] p_io, p_oe;
  logic m_cpol, m_cpha;
  integer n_done, n_fl, n_tx, n_rx, n_pop, n_cs_fall, last_edge_cyc, cs_rise_gap, cyc;
  integer n_hold_viol, n_rise_viol, n_fall_viol, n_edges;
  always @(posedge clk) begin
    #1;
    cyc = cyc + 1;
    if (p_cs === 1'b1 && cs_n[0] === 1'b0) begin
      n_cs_fall = n_cs_fall + 1;
      if (p_sclk !== m_cpol || sclk !== m_cpol) n_fall_viol = n_fall_viol + 1;
    end
    if (p_cs === 1'b0 && cs_n[0] === 1'b1) begin
      cs_rise_gap = cyc - last_edge_cyc;
      if (p_sclk !== m_cpol || sclk !== m_cpol) n_rise_viol = n_rise_viol + 1;
    end
    if (p_sclk !== sclk && cs_n[0] === 1'b0) begin
      last_edge_cyc = cyc;
      n_edges = n_edges + 1;
      if ((sclk == 1'b1) == (m_cpol == m_cpha)) begin
        // Sample edge: the flash latches the value driven before this edge; it must not move.
        if (((io_o & io_oe) !== (p_io & p_oe)) || (io_oe !== p_oe)) n_hold_viol = n_hold_viol + 1;
        case (p_oe)
          4'b0001: bits.push_back(p_io[0]);
          4'b0011: begin bits.push_back(p_io[1]); bits.push_back(p_io[0]); end
          4'b1111: begin bits.push_back(p_io[3]); bits.push_back(p_io[2]);
                         bits.push_back(p_io[1]); bits.push_back(p_io[0]); end
          default: ;
        endcase
      end
    end
    if (done)   n_done = n_done + 1;
    if (fl_err) n_fl = n_fl + 1;
    if (tx_err) n_tx = n_tx + 1;
    if (rx_err) n_rx = n_rx + 1;
    if (tx_pop) n_pop = n_pop + 1;
    if (rx_push) pushed.push_back(rx_data);
    p_sclk = sclk; p_cs = cs_n[0]; p_io = io_o; p_oe = io_oe;
  end

  // Every value change of CS: a clean command has one fall and one rise (BUG-032).
  integer n_cs_chg;
  always @(cs_n[0]) n_cs_chg = n_cs_chg + 1;

  integer errors;
  string  tc;

  task automatic clear_mon();
    bits.delete(); pushed.delete(); n_done = 0; n_fl = 0; n_tx = 0; n_rx = 0; n_pop = 0;
    n_cs_fall = 0; cs_rise_gap = -1; last_edge_cyc = 0; n_hold_viol = 0; n_rise_viol = 0;
    n_fall_viol = 0; n_edges = 0; rx_k = 0; n_dsamp = 0; n_cs_chg = 0;
  endtask

  task automatic dflt();
    fmt = 3'd0; cpol = 1'b0; cpha = 1'b0; lsb = 1'b0; div = 16'd0;
    cs_setup = 8'd1; cs_hold = 8'd1; cs_high = 8'd1; cs_sel = 4'd0;
    opc = 8'h9F; addr = 32'h0; abytes = 2'd0; mval = 8'h00; mcnt = 5'd0; dummy = 8'd0;
    rd = 1'b0; bcnt = 16'd0; rx_full = 1'b0; rx_stall = 1'b0; wlen_m1 = 6'd7;
    rx_stream.delete();
  endtask

  task automatic push_word(input logic [31:0] w);
    txmem[txwr[3:0]] = w; txwr = txwr + 1;
  endtask

  task automatic flush_tx();
    txrd = txwr;
  endtask

  // Issue one command and wait until the engine is idle again (or a timeout).
  task automatic run(input string name);
    integer t;
    clear_mon();
    m_cpol = cpol; m_cpha = cpha;
    @(negedge clk); cmd_valid = 1'b1;
    t = 0;
    while (!cmd_ready && t < 100) begin @(negedge clk); t++; end
    @(posedge clk); #2 cmd_valid = 1'b0;
    t = 0;
    while (t < 20000) begin
      @(posedge clk); t++;
      if (t > 3 && dut.reg_fsm_ctrl_current_state == 4'd0) t = 20000;
    end
    repeat (6) @(posedge clk);
    flush_tx();
    $display("  [%s] bits=%0d done=%0d fl=%0d tx=%0d rx=%0d pop=%0d push=%0d csfall=%0d gap=%0d hold=%0d rise=%0d fall=%0d",
             name, bits.size(), n_done, n_fl, n_tx, n_rx, n_pop, pushed.size(), n_cs_fall,
             cs_rise_gap, n_hold_viol, n_rise_viol, n_fall_viol);
  endtask

  task automatic check(input bit cond, input string what);
    if (!cond) begin errors++; $display("  CHECK FAIL: %s", what); end
  endtask

  // Compare the captured stream with an expected byte list (MSB first per byte).
  task automatic check_bytes(input logic [7:0] exp [], input string what);
    integer i, b; logic [7:0] got;
    if (bits.size() != exp.size() * 8) begin
      errors++;
      $display("  CHECK FAIL: %s: %0d bits, expected %0d", what, bits.size(), exp.size() * 8);
    end
    for (i = 0; i < exp.size() && (i * 8 + 7) < bits.size(); i++) begin
      for (b = 0; b < 8; b++) got[7 - b] = bits[i * 8 + b];
      if (got !== exp[i]) begin
        errors++;
        $display("  CHECK FAIL: %s: byte %0d = %h, expected %h", what, i, got, exp[i]);
      end
    end
  endtask

  // Check the bits after the 8 opcode bits against a list of words of n bits each.
  task automatic check_words(input logic [31:0] w [], input integer n, input bit lsbf, input string what);
    integer i, b; bit e; logic [31:0] wv;
    if (bits.size() != 8 + w.size() * n) begin
      errors++;
      $display("  CHECK FAIL: %s: %0d bits, expected %0d", what, bits.size(), 8 + w.size() * n);
    end else begin
      for (i = 0; i < w.size(); i++)
        for (b = 0; b < n; b++) begin
          wv = w[i];
          e = lsbf ? wv[b] : wv[n - 1 - b];
          if (bits[8 + i * n + b] !== e) begin
            errors++;
            $display("  CHECK FAIL: %s: word %0d bit %0d", what, i, b);
          end
        end
    end
  endtask

  task automatic load_rx_words(input logic [31:0] w [], input integer n, input bit lsbf);
    integer i, b; logic [31:0] wv;
    rx_stream.delete();
    for (i = 0; i < w.size(); i++) begin
      wv = w[i];
      for (b = 0; b < n; b++) rx_stream.push_back(lsbf ? wv[b] : wv[n - 1 - b]);
    end
  endtask

  integer m, f, gap_ref, edges0, t2;
  logic [7:0] exp [];
  logic [31:0] wl [];
  logic [31:0] wtmp;
  initial begin
    cyc = 0; errors = 0; cmd_valid = 1'b0; txrd = 0; txwr = 0; idle_cpol = 1'b0;
    m_cpol = 1'b0; m_cpha = 1'b0; dflt(); clear_mon();
    if (!$value$plusargs("TC=%s", tc)) tc = "TC_WRITE_MODES";
    repeat (3) @(posedge clk); rst_n = 1'b1; repeat (3) @(posedge clk);

    case (tc)
      "TC_INVALID_CMD": begin
        // A valid mode-1 write first, so the engine snapshot holds a real command.
        dflt(); cpha = 1'b1; opc = 8'h02; bcnt = 16'd1; push_word(32'h0000_00A5);
        run("valid write");
        check(n_done == 1, "valid write completes");
        dflt(); fmt = 3'd7; opc = 8'h11; bcnt = 16'd0;
        run("format 7");
        check(n_cs_fall == 0, "invalid format 7: CS stays high");
        check(n_fl == 1, "invalid format 7: exactly one fl_err");
        check(n_done == 0, "invalid format 7: no done");
        check(n_pop == 0, "invalid format 7: no TX pop");
        dflt(); cs_sel = 4'd1; opc = 8'h11; bcnt = 16'd0;
        run("cs_sel out of range");
        check(n_cs_fall == 0 && n_fl == 1 && n_done == 0, "invalid cs_sel rejected without CS");
        dflt(); abytes = 2'd3; opc = 8'h11; bcnt = 16'd0;
        run("addr_bytes 3");
        check(n_cs_fall == 0 && n_fl == 1 && n_done == 0, "invalid addr_bytes rejected without CS");
        dflt(); cpha = 1'b1; opc = 8'h02; bcnt = 16'd1; push_word(32'h0000_005A);
        run("valid write after rejects");
        check(n_done == 1 && n_fl == 0, "engine accepts a valid command after rejects");
      end
      "TC_CMD_ONLY": begin
        // Reference gap per mode: a 1-byte write with cs_hold 5 in the same mode.
        for (m = 0; m < 2; m++) begin
          dflt(); cpha = m[0]; opc = 8'h02; bcnt = 16'd1; cs_hold = 8'd5; push_word(32'h0000_00A5);
          run($sformatf("reference write mode%0d", m));
          gap_ref = cs_rise_gap;
          check(n_done == 1, "reference write completes");
          dflt(); cpha = m[0]; opc = 8'h06; bcnt = 16'd0; cs_hold = 8'd5;
          run($sformatf("WREN mode%0d", m));
          check(n_done == 1, $sformatf("WREN mode%0d: one done", m));
          check(n_fl == 0 && n_tx == 0, $sformatf("WREN mode%0d: no error", m));
          check(cs_rise_gap == gap_ref, $sformatf("WREN mode%0d: CS hold gap %0d, expected %0d", m, cs_rise_gap, gap_ref));
          exp = new[1]; exp[0] = 8'h06; check_bytes(exp, "WREN opcode");
        end
        dflt(); cpha = 1'b1; opc = 8'h20; abytes = 2'd1; addr = 32'h00AB_CDEF; bcnt = 16'd0; cs_hold = 8'd5;
        run("sector erase");
        check(n_done == 1, "erase: one done");
        check(cs_rise_gap == gap_ref, $sformatf("erase: CS hold gap %0d, expected %0d", cs_rise_gap, gap_ref));
        exp = new[4]; exp[0] = 8'h20; exp[1] = 8'hAB; exp[2] = 8'hCD; exp[3] = 8'hEF;
        check_bytes(exp, "erase opcode and address");
        dflt(); cpha = 1'b1; opc = 8'h02; bcnt = 16'd1; push_word(32'h0000_003C);
        run("write after command-only");
        check(n_done == 1, "engine still serves commands after command-only operations");
      end
      "TC_WRITE_MODES": begin
        for (m = 0; m < 4; m++) begin
          dflt(); cpol = m[1]; cpha = m[0]; opc = 8'hC2; bcnt = 16'd2; push_word(32'h0000_3CA5);
          run($sformatf("STD write mode%0d", m));
          exp = new[3]; exp[0] = 8'hC2; exp[1] = 8'hA5; exp[2] = 8'h3C;
          check_bytes(exp, $sformatf("STD write mode%0d", m));
          check(n_done == 1, $sformatf("STD write mode%0d done", m));
        end
        dflt(); fmt = 3'd3; opc = 8'h32; abytes = 2'd1; addr = 32'h0012_3456; bcnt = 16'd4;
        push_word(32'hDDCC_BBAA);
        run("1-1-4 write mode0");
        exp = new[8]; exp[0] = 8'h32; exp[1] = 8'h12; exp[2] = 8'h34; exp[3] = 8'h56;
        exp[4] = 8'hAA; exp[5] = 8'hBB; exp[6] = 8'hCC; exp[7] = 8'hDD;
        check_bytes(exp, "1-1-4 write mode0");
        dflt(); fmt = 3'd3; opc = 8'h32; abytes = 2'd1; addr = 32'h0012_3456; bcnt = 16'd4; dummy = 8'd2;
        push_word(32'hDDCC_BBAA);
        run("1-1-4 write mode0 with dummy");
        exp = new[8]; exp[0] = 8'h32; exp[1] = 8'h12; exp[2] = 8'h34; exp[3] = 8'h56;
        exp[4] = 8'hAA; exp[5] = 8'hBB; exp[6] = 8'hCC; exp[7] = 8'hDD;
        check_bytes(exp, "1-1-4 write mode0 with dummy");
      end
      "TC_TX_UNDERFLOW": begin
        for (m = 0; m < 2; m++) begin
          dflt(); cpha = m[0]; opc = 8'h02; bcnt = 16'd8;
          push_word(32'h0403_0201); push_word(32'h0807_0605);
          run($sformatf("8-byte write mode%0d", m));
          exp = new[9]; exp[0] = 8'h02;
          for (int k = 1; k < 9; k++) exp[k] = k[7:0];
          check_bytes(exp, $sformatf("8-byte write mode%0d", m));
          check(n_done == 1 && n_tx == 0, $sformatf("8-byte write mode%0d: done, no tx_err", m));
          dflt(); cpha = m[0]; opc = 8'h02; bcnt = 16'd5; push_word(32'h4433_2211);
          run($sformatf("5-byte write, 1 word, mode%0d", m));
          check(n_tx == 1, $sformatf("underflow mode%0d: one tx_err", m));
          check(n_done == 0, $sformatf("underflow mode%0d: no done", m));
        end
      end
      "TC_PHASE_EDGE": begin
        // Every format and mode with address, mode bits, dummy and data; write and read.
        for (f = 0; f < 6; f++)
          for (m = 0; m < 4; m++) begin
            dflt(); fmt = f[2:0]; cpol = m[1]; cpha = m[0]; opc = 8'h3B; abytes = 2'd1;
            addr = 32'h0055_AA33; div = 16'd1;
            mcnt = (f == 2) ? 5'd2 : ((f >= 4) ? 5'd4 : 5'd1); mval = 8'hA0;
            bcnt = 16'd4; push_word(32'h8421_C3A5);
            run($sformatf("write fmt%0d mode%0d", f, m));
            check(n_done == 1, $sformatf("write fmt%0d mode%0d done", f, m));
            check(n_hold_viol == 0, $sformatf("write fmt%0d mode%0d: IO/OE change at a sample edge (%0d)", f, m, n_hold_viol));
            check(n_rise_viol == 0, $sformatf("write fmt%0d mode%0d: SCLK not idle at CS rise", f, m));
            dflt(); fmt = f[2:0]; cpol = m[1]; cpha = m[0]; opc = 8'hEB; abytes = 2'd1;
            addr = 32'h0055_AA33; div = 16'd1; dummy = 8'd0; rd = 1'b1; bcnt = 16'd2;
            mcnt = (f == 2) ? 5'd2 : ((f >= 4) ? 5'd4 : 5'd1); mval = 8'h50;
            run($sformatf("read fmt%0d mode%0d", f, m));
            check(n_done == 1, $sformatf("read fmt%0d mode%0d done", f, m));
            check(n_hold_viol == 0, $sformatf("read fmt%0d mode%0d: IO/OE change at a sample edge (%0d)", f, m, n_hold_viol));
            check(n_rise_viol == 0, $sformatf("read fmt%0d mode%0d: SCLK not idle at CS rise", f, m));
          end
        // TX underflow abort in modes 1 and 3: SCLK idle before CS rises.
        for (m = 1; m < 4; m += 2) begin
          dflt(); cpol = m[1]; cpha = 1'b1; opc = 8'h02; bcnt = 16'd6; push_word(32'h4433_2211);
          run($sformatf("underflow abort mode%0d", m));
          check(n_tx == 1 && n_rise_viol == 0, $sformatf("underflow abort mode%0d: SCLK idle at CS rise", m));
        end
      end
      "TC_WORD_LEN": begin
        for (m = 0; m < 2; m++) begin
          // 12-bit words, write.
          dflt(); lsb = m[0]; cpha = 1'b1; opc = 8'h0A; wlen_m1 = 6'd11; bcnt = 16'd3;
          wl = new[3]; wl[0] = 32'hABC; wl[1] = 32'h123; wl[2] = 32'hF0F;
          push_word(wl[0]); push_word(wl[1]); push_word(wl[2]);
          run($sformatf("12-bit write lsb%0d", m));
          check(n_done == 1 && n_tx == 0, "12-bit write done");
          if (m == 0) check_words(wl, 12, 1'b0, "12-bit write MSB first");
          check(bits.size() == 8 + 36, $sformatf("12-bit write: %0d bits, expected 44", bits.size()));
          // 12-bit words, read: one right-aligned FIFO entry per word.
          dflt(); lsb = m[0]; opc = 8'h0B; wlen_m1 = 6'd11; bcnt = 16'd3; rd = 1'b1;
          load_rx_words(wl, 12, m[0]);
          run($sformatf("12-bit read lsb%0d", m));
          check(n_done == 1 && pushed.size() == 3, $sformatf("12-bit read: %0d pushes", pushed.size()));
          for (int k = 0; k < 3 && k < pushed.size(); k++)
            check(pushed[k] === wl[k], $sformatf("12-bit read word %0d = %h, expected %h", k, pushed[k], wl[k]));
        end
        dflt(); opc = 8'h0A; wlen_m1 = 6'd3; bcnt = 16'd2;
        wl = new[2]; wl[0] = 32'h9; wl[1] = 32'h6; push_word(wl[0]); push_word(wl[1]);
        run("4-bit write");
        check_words(wl, 4, 1'b0, "4-bit write");
        dflt(); opc = 8'h0A; wlen_m1 = 6'd31; bcnt = 16'd1;
        wl = new[1]; wl[0] = 32'h8000_0001; push_word(wl[0]);
        run("32-bit write");
        check_words(wl, 32, 1'b0, "32-bit write");
      end
      "TC_RX_OVERFLOW": begin
        for (m = 0; m < 2; m++) begin
          dflt(); cpha = m[0]; opc = 8'h03; rd = 1'b1; bcnt = 16'd8; rx_full = 1'b1;
          run($sformatf("8-byte read, RX full, mode%0d", m));
          check(n_rx == 1, $sformatf("mode%0d: exactly one rx_err (%0d)", m, n_rx));
          check(n_done == 0, $sformatf("mode%0d: no done", m));
          check(n_dsamp <= 32, $sformatf("mode%0d: transfer stops after the word (%0d data samples)", m, n_dsamp));
          // RX full only during the first byte of a 2-byte read: no push due, no error.
          dflt(); cpha = m[0]; opc = 8'h03; rd = 1'b1; bcnt = 16'd2; div = 16'd2; rx_full = 1'b1;
          fork
            run($sformatf("2-byte read, full during byte 1, mode%0d", m));
            begin for (int g = 0; g < 20000 && dut.reg_fsm_ctrl_current_state != 4'd6; g++) @(posedge clk);
                  for (int g = 0; g < 20000 && n_dsamp < 4; g++) @(posedge clk); rx_full = 1'b0; end
          join
          check(n_rx == 0 && n_done == 1 && pushed.size() == 1,
                $sformatf("mode%0d: no rx_err without a lost word (rx=%0d done=%0d)", m, n_rx, n_done));
        end
      end
      "TC_UNDERFLOW_EDGE": begin
        for (m = 0; m < 2; m++) begin
          dflt(); cpha = m[0]; opc = 8'h02; bcnt = 16'd5; push_word(32'h4433_2211);
          run($sformatf("5-byte write, 1 word, mode%0d", m));
          check(n_tx == 1, "one tx_err");
          check(bits.size() == 8 + 32, $sformatf("mode%0d: %0d bits on the line, expected 40", m, bits.size()));
          dflt(); cpha = m[0]; opc = 8'h02; bcnt = 16'd4;
          run($sformatf("4-byte write, FIFO empty, mode%0d", m));
          check(n_tx == 1 && n_done == 0, "empty at DATA entry: tx_err, no done");
          check(bits.size() == 8, $sformatf("mode%0d: %0d bits on the line, expected 8", m, bits.size()));
        end
      end
      "TC_RX_STALL": begin
        for (m = 0; m < 2; m++) begin
          dflt(); cpha = m[0]; opc = 8'h0B; rd = 1'b1; bcnt = 16'd12; div = 16'd2;
          wl = new[3]; wl[0] = 32'h4433_2211; wl[1] = 32'h8877_6655; wl[2] = 32'hCCBB_AA99;
          rx_stream.delete();
          for (int k = 0; k < 12; k++)
            begin wtmp = wl[k / 4];
              for (int b = 0; b < 8; b++) rx_stream.push_back(wtmp[(k % 4) * 8 + 7 - b]); end
          fork
            run($sformatf("12-byte read with stall, mode%0d", m));
            begin
              for (int g = 0; g < 20000 && dut.reg_fsm_ctrl_current_state != 4'd6; g++) @(posedge clk);
              for (int g = 0; g < 20000 && n_dsamp < 24; g++) @(posedge clk); rx_stall = 1'b1;
              for (int g = 0; g < 20000 && pushed.size() < 1; g++) @(posedge clk);
              repeat (12) @(posedge clk); edges0 = n_edges;
              repeat (200) @(posedge clk); t2 = n_edges - edges0; rx_stall = 1'b0;
            end
          join
          check(n_rx == 0 && n_done == 1, $sformatf("mode%0d: no rx_err, done", m));
          check(t2 == 0, $sformatf("mode%0d: %0d SCLK edges while stalled", m, t2));
          check(pushed.size() == 3, $sformatf("mode%0d: %0d words", m, pushed.size()));
          for (int k = 0; k < 3 && k < pushed.size(); k++)
            check(pushed[k] === wl[k], $sformatf("mode%0d word %0d = %h", m, k, pushed[k]));
        end
      end
      "TC_CS_GLITCH": begin
        // Phase sequences that change several state bits at once, every mode, zero delays.
        for (int m = 0; m < 4; m++) begin
          dflt(); cpol = m[1]; cpha = m[0]; opc = 8'h06; run($sformatf("mode%0d command only", m));
          check(n_cs_chg == 2, $sformatf("mode%0d command only: %0d CS changes", m, n_cs_chg));
          dflt(); cpol = m[1]; cpha = m[0]; opc = 8'h0B; abytes = 2'd1; dummy = 8'd8; rd = 1'b1;
          bcnt = 16'd2; rx_stream = '{1,0,1,0,1,0,1,0, 0,1,0,1,0,1,0,1};
          run($sformatf("mode%0d fast read", m));
          check(n_cs_chg == 2, $sformatf("mode%0d fast read: %0d CS changes", m, n_cs_chg));
        end
        dflt(); fmt = 3'd4; opc = 8'hEB; abytes = 2'd1; mcnt = 5'd8; mval = 8'hA5;
        dummy = 8'd4; rd = 1'b1; bcnt = 16'd1; run("1-4-4 opcode/addr/mode/dummy/data");
        check(n_cs_chg == 2, $sformatf("1-4-4 read: %0d CS changes", n_cs_chg));
        dflt(); cs_setup = 8'd0; cs_hold = 8'd0; cs_high = 8'd0; opc = 8'h02; abytes = 2'd1;
        bcnt = 16'd4; push_word(32'h44332211); run("write with zero CS delays");
        check(n_cs_chg == 2, $sformatf("zero delays: %0d CS changes", n_cs_chg));
        check(n_done == 1, "zero delays: done");
      end
      "TC_IDLE_CPOL": begin
        dflt(); cpol = 1'b0; opc = 8'h06; run("mode0 command");
        idle_cpol = 1'b1; repeat (4) @(posedge clk);
        check(sclk === 1'b1, "idle SCLK follows the CSR CPOL");
        dflt(); cpol = 1'b1; cpha = 1'b1; opc = 8'h06; run("mode3 command after mode0");
        check(n_fall_viol == 0, "mode3: SCLK at CPOL before and at CS fall");
        idle_cpol = 1'b0; repeat (4) @(posedge clk);
        dflt(); cpol = 1'b0; opc = 8'h06; run("mode0 command after mode3");
        check(n_fall_viol == 0, "mode0: SCLK at CPOL before and at CS fall");
        // The command CPOL differs from the idle level (CSR changed after the snapshot).
        dflt(); cpol = 1'b1; opc = 8'h06; run("mode2 command while idle level is 0");
        check(n_fall_viol == 0, "mode2: SCLK settles to CPOL before CS falls");
      end
      "TC_ILLEGAL_ENC": begin
        dflt(); fmt = 3'd2; opc = 8'hBB; abytes = 2'd1; mcnt = 5'd3; rd = 1'b1; bcnt = 16'd1;
        run("1-2-2 with 3 mode bits");
        check(n_fl == 1 && n_cs_fall == 0, "odd mode bits on two lanes rejected");
        dflt(); fmt = 3'd4; opc = 8'hEB; abytes = 2'd1; mcnt = 5'd2; rd = 1'b1; bcnt = 16'd1;
        run("1-4-4 with 2 mode bits");
        check(n_fl == 1 && n_cs_fall == 0, "2 mode bits on four lanes rejected");
        dflt(); opc = 8'h0A; wlen_m1 = 6'd2; bcnt = 16'd1; push_word(32'h5);
        run("word length 3");
        check(n_fl == 1 && n_cs_fall == 0, "word length below 4 rejected");
        dflt(); fmt = 3'd3; opc = 8'h32; wlen_m1 = 6'd11; bcnt = 16'd1; push_word(32'h5);
        run("12-bit words on 1-1-4");
        check(n_fl == 1 && n_cs_fall == 0, "word length != 8 on a multi-lane format rejected");
      end
      default: begin errors++; $display("unknown testcase %s", tc); end
    endcase

    if (errors == 0) $display("TEST %s PASS", tc);
    else             $display("TEST %s FAIL (%0d errors)", tc, errors);
    $finish;
  end

endmodule
