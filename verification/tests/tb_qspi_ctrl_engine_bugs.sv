`timescale 1ns/1ps
// Self-checking unit bench for m_qspi_controller_engine (BUG-001..BUG-004).
// Select one testcase with +TC=<name>; the bench prints "TEST <name> PASS" or "TEST <name> FAIL".
//   TC_INVALID_CMD   BUG-001  invalid command after a valid one: no CS, one fl_err, no done
//   TC_CMD_ONLY      BUG-002  WREN and erase (byte_count 0): one done, programmed CS hold
//   TC_WRITE_MODES   BUG-003  writes in modes 0..3 and 1-1-4: serial stream equals the FIFO bytes
//   TC_TX_UNDERFLOW  BUG-004  write longer than the FIFO data: tx_err, no done; exact 8-byte write
module tb_qspi_ctrl_engine_bugs;
  logic clk = 1'b0, rst_n = 1'b0;
  always #5 clk = ~clk;

  logic cmd_valid; wire cmd_ready;
  logic [2:0] fmt; logic cpol, cpha, lsb; logic [15:0] div;
  logic [7:0] cs_setup, cs_hold, cs_high; logic [3:0] cs_sel;
  logic [7:0] opc; logic [31:0] addr; logic [1:0] abytes; logic [7:0] mval; logic [4:0] mcnt;
  logic [7:0] dummy; logic rd; logic [15:0] bcnt;
  logic [31:0] txmem [0:15]; integer txrd, txwr;
  wire tx_empty = (txrd == txwr);
  wire [31:0] tx_data = txmem[txrd[3:0]];
  wire tx_pop; logic rx_full; wire [31:0] rx_data; wire rx_push;
  logic [3:0] io_i; wire sclk; wire [0:0] cs_n; wire [3:0] io_o, io_oe;
  wire busy, done, fl_err, tx_err, rx_err;

  m_qspi_controller_engine #(.PARA_NUM_CS(32'd1)) dut (
    .i_clk_serial(clk), .i_rst_n_serial(rst_n), .i_en(1'b1), .i_target_role(1'b0),
    .i_cmd_valid(cmd_valid), .o_cmd_ready(cmd_ready), .i_cmd_format(fmt), .i_cpol(cpol),
    .i_cpha(cpha), .i_lsb_first(lsb), .i_clk_divisor(div), .i_cs_setup(cs_setup),
    .i_cs_hold(cs_hold), .i_cs_high(cs_high), .i_cs_sel(cs_sel), .i_cmd_opcode(opc),
    .i_cmd_addr(addr), .i_cmd_addr_bytes(abytes), .i_cmd_mode_value(mval),
    .i_cmd_mode_count(mcnt), .i_cmd_dummy_cycles(dummy), .i_cmd_rd(rd),
    .i_cmd_byte_count(bcnt), .i_tx_data(tx_data), .i_tx_empty(tx_empty), .o_tx_pop(tx_pop),
    .i_rx_full(rx_full), .o_rx_data(rx_data), .o_rx_push(rx_push), .i_spi_io_i(io_i),
    .o_clk_spi_ctrl(sclk), .o_spi_cs_ctrl_n(cs_n), .o_spi_io_o(io_o), .o_spi_io_oe(io_oe),
    .o_busy(busy), .o_done(done), .o_fl_err(fl_err), .o_tx_err(tx_err), .o_rx_err(rx_err));

  always @(posedge clk) if (tx_pop) txrd <= txrd + 1;

  // ---- Monitor: bits seen by a flash on its sample edge, CS timing, event counts ----
  bit   bits [$];
  logic p_sclk, p_cs; logic [3:0] p_io, p_oe;
  logic m_cpol, m_cpha;
  integer n_done, n_fl, n_tx, n_rx, n_pop, n_cs_fall, last_edge_cyc, cs_rise_gap, cyc;
  always @(posedge clk) begin
    #1;
    cyc = cyc + 1;
    if (p_cs === 1'b1 && cs_n[0] === 1'b0) n_cs_fall = n_cs_fall + 1;
    if (p_cs === 1'b0 && cs_n[0] === 1'b1) cs_rise_gap = cyc - last_edge_cyc;
    if (p_sclk !== sclk && cs_n[0] === 1'b0) begin
      last_edge_cyc = cyc;
      if ((sclk == 1'b1) == (m_cpol == m_cpha)) begin
        // Sample edge: the flash latches the value driven before this edge.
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
    p_sclk = sclk; p_cs = cs_n[0]; p_io = io_o; p_oe = io_oe;
  end

  integer errors;
  string  tc;

  task automatic clear_mon();
    bits.delete(); n_done = 0; n_fl = 0; n_tx = 0; n_rx = 0; n_pop = 0; n_cs_fall = 0;
    cs_rise_gap = -1; last_edge_cyc = 0;
  endtask

  task automatic dflt();
    fmt = 3'd0; cpol = 1'b0; cpha = 1'b0; lsb = 1'b0; div = 16'd0;
    cs_setup = 8'd1; cs_hold = 8'd1; cs_high = 8'd1; cs_sel = 4'd0;
    opc = 8'h9F; addr = 32'h0; abytes = 2'd0; mval = 8'h00; mcnt = 5'd0; dummy = 8'd0;
    rd = 1'b0; bcnt = 16'd0; rx_full = 1'b0;
  endtask

  task automatic push_word(input logic [31:0] w);
    txmem[txwr[3:0]] = w; txwr = txwr + 1;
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
    while (t < 5000) begin
      @(posedge clk); t++;
      if (t > 3 && dut.reg_fsm_ctrl_current_state == 4'd0) t = 5000;
    end
    repeat (6) @(posedge clk);
    $display("  [%s] bits=%0d done=%0d fl=%0d tx=%0d rx=%0d pop=%0d csfall=%0d gap=%0d",
             name, bits.size(), n_done, n_fl, n_tx, n_rx, n_pop, n_cs_fall, cs_rise_gap);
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

  integer m, gap_ref;
  logic [7:0] exp [];
  initial begin
    cyc = 0; errors = 0; cmd_valid = 1'b0; txrd = 0; txwr = 0; io_i = 4'h0;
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
        // Reference gap: a 1-byte mode-1 write with cs_hold 5.
        dflt(); cpha = 1'b1; opc = 8'h02; bcnt = 16'd1; cs_hold = 8'd5; push_word(32'h0000_00A5);
        run("reference write");
        gap_ref = cs_rise_gap;
        check(n_done == 1, "reference write completes");
        for (m = 0; m < 2; m++) begin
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
      default: begin errors++; $display("unknown testcase %s", tc); end
    endcase

    if (errors == 0) $display("TEST %s PASS", tc);
    else             $display("TEST %s FAIL (%0d errors)", tc, errors);
    $finish;
  end

endmodule
