`timescale 1ns/1ps
// Self-checking unit bench for m_qspi_target_engine with the real show-ahead TX FIFO.
//   TC_TGT_TX_ORDER    head word plus four tail words over frame A, then frame B must start from
//                      the next queued word, modes 0..3 (BUG-005, BUG-006, BUG-018).
//   TC_TGT_FALSE_TXERR frames that end exactly on a word boundary with an empty queue must not
//                      report a TX underflow; a real underflow inside a frame still must (BUG-018).
//   TC_TGT_PARTIAL     rx_partial only for a frame with a partial word, unaffected by an SCLK
//                      edge after CS rises (BUG-019).
//   TC_TGT_EVENTS      frame events only while the APB-side target role is enabled (BUG-027);
//                      an illegal word length reports frame_cfg_err, no frame_done and no
//                      tx_err (BUG-030).
// Define OLD_RTL to build against the pre-fix port list (fail-before runs), NO_SCAN for an engine
// without the scan ports of BUG-043, NO_CS_APB for an engine that synchronizes CS itself; the run
// script detects the last two.
module tb_qspi_tgt_engine_bugs;
  logic clk_apb = 1'b0;
  always #5 clk_apb = ~clk_apb;
  logic rst_n = 1'b1;

  logic sclk, cs_n, cpol, cpha;
  // Clock selection as m_qspi_tgt_fifo_clock does (DEC-018): sample rises when CPOL == CPHA.
  wire clk_sample = (cpol == cpha) ? sclk : ~sclk;
  wire clk_shift  = (cpol != cpha) ? sclk : ~sclk;

  logic head_valid, head_token; logic [31:0] head_data; wire head_pop;
  logic wr_en; logic [31:0] wr_data; wire full;
  wire [31:0] tx_data; wire tx_empty, tx_pop;
  wire [3:0] io_o, io_oe; wire frame_done, frame_cfg_err, tx_err_tgl, rx_err_tgl, rx_partial;
  wire [31:0] rx_data; wire rx_push;
  logic target_apb, word_ok;
  logic [5:0] word_bits = 6'd8;
  logic mosi;

  m_qspi_async_fifo #(.PARA_FIFO_DEPTH(32'd16), .PARA_FIFO_DATA_W(32'd32)) u_tx_fifo (
    .i_clk_wr(clk_apb), .i_rst_n_wr(rst_n), .i_wr_en(wr_en), .i_wr_data(wr_data),
    .o_full(full),
`ifndef OLD_RTL
    .o_wr_thr(), .o_rd_full(),
`endif
    .i_clk_rd(clk_shift), .i_rst_n_rd(rst_n), .i_rd_en(tx_pop), .o_rd_data(tx_data),
    .o_empty(tx_empty));

  // CS in the APB domain, from one library synchronizer as in the top level.
  wire cs_active_apb;
  VLSIT_CELL_SYNC_2FF_RN u_cs_sync (.CK(clk_apb), .RN(rst_n), .D(~cs_n), .Q(cs_active_apb));

  m_qspi_target_engine dut (
    .i_clk_apb(clk_apb), .i_rst_n_apb(rst_n),
    .i_clk_tgt_sample(clk_sample), .i_clk_tgt_shift(clk_shift), .i_rst_n_tgt(rst_n),
    .i_target_en(1'b1), .i_spi_cs_tgt_n(cs_n), .i_cpha_cfg(cpha), .i_lsb_first_cfg(1'b0),
    .i_word_bits_cfg(word_bits),
`ifndef OLD_RTL
    .i_target_apb(target_apb), .i_word_bits_ok_apb(word_ok), .o_frame_cfg_err(frame_cfg_err),
`else
    .o_busy(),
`endif
`ifndef NO_CS_APB
    .i_cs_active_apb(cs_active_apb),
`endif
`ifndef NO_SCAN
    .i_scan_mode(1'b0), .i_rst_n_scan(1'b0),
`endif
    .i_head_valid(head_valid), .i_head_data(head_data), .i_head_token(head_token), .o_head_pop(head_pop),
    .i_tx_data(tx_data), .i_tx_empty(tx_empty), .o_tx_pop(tx_pop),
    .i_rx_full(1'b0), .o_rx_data(rx_data), .o_rx_push(rx_push),
`ifndef OLD_RTL
    .i_spi_io0_i(mosi),
`else
    .i_spi_io_i({3'b000, mosi}),
`endif
    .o_spi_io_o(io_o), .o_spi_io_oe(io_oe),
    .o_frame_done(frame_done), .o_tx_err_tgl(tx_err_tgl), .o_rx_full_err_tgl(rx_err_tgl),
    .o_rx_partial_err(rx_partial));
`ifdef OLD_RTL
  assign frame_cfg_err = 1'b0;
`endif

  always @(posedge clk_sample) if (head_pop) head_valid <= 1'b0;

  // APB-domain event counters.
  integer n_done, n_partial, n_cfg_err;
  always @(posedge clk_apb) begin
    if (frame_done) n_done++;
    if (rx_partial) n_partial++;
    if (frame_cfg_err) n_cfg_err++;
  end

  integer errors;
  string  tc;

  task automatic apb_push(input logic [31:0] w);
    @(negedge clk_apb); wr_en = 1'b1; wr_data = w;
    @(negedge clk_apb); wr_en = 1'b0;
  endtask

  // External SPI controller: one CS frame of nbits, MISO sampled on the sample edge, MOSI = 1.
  // extra_edge adds one SCLK pulse after CS has risen (a glitch the target must ignore).
  task automatic frame_bits(input integer nbits, input bit extra_edge, output logic [7:0] got []);
    integer i; logic [7:0] byte_v;
    got = new[(nbits + 7) / 8];
    byte_v = 8'h00;
    sclk = cpol; #40; cs_n = 1'b0; #40;
    for (i = 0; i < nbits; i++) begin
      if (cpha) begin
        sclk = ~sclk; #20;                              // leading edge = shift
        byte_v[7 - (i % 8)] = io_o[1]; sclk = ~sclk; #20; // trailing edge = sample
      end else begin
        byte_v[7 - (i % 8)] = io_o[1]; sclk = ~sclk; #20; // leading edge = sample
        sclk = ~sclk; #20;                              // trailing edge = shift
      end
      if ((i % 8) == 7 || i == nbits - 1) got[i / 8] = byte_v;
    end
    #40; cs_n = 1'b1;
    if (extra_edge) begin #1; sclk = ~sclk; #2; sclk = ~sclk; end
    #300;
  endtask

  task automatic frame(input integer nbytes, output logic [7:0] got []);
    frame_bits(nbytes * 8, 1'b0, got);
  endtask

  task automatic check_frame(input logic [7:0] got [], input logic [7:0] exp [], input string what);
    integer i;
    for (i = 0; i < exp.size(); i++)
      if (got[i] !== exp[i]) begin
        errors++; $display("  CHECK FAIL: %s byte %0d = %h, expected %h", what, i, got[i], exp[i]);
      end
  endtask

  task automatic expect_eq(input integer act, input integer exp_v, input string what);
    if (act != exp_v) begin
      errors++; $display("  CHECK FAIL: %s = %0d, expected %0d", what, act, exp_v);
    end
  endtask

  task automatic reset_mode(input integer m);
    rst_n = 1'b0; head_valid = 1'b0; head_token = 1'b0; #50;
    cpol = m[1]; cpha = m[0]; sclk = m[1]; #20; rst_n = 1'b1; #100;
  endtask

  integer m;
  logic [7:0] got [], exp [];
  logic tgl0;
  initial begin
    errors = 0; wr_en = 1'b0; wr_data = 32'h0; head_valid = 1'b0; head_token = 1'b0;
    head_data = 32'h0; cs_n = 1'b1; cpol = 1'b0; cpha = 1'b0; sclk = 1'b0; mosi = 1'b1;
    target_apb = 1'b1; word_ok = 1'b1; n_done = 0; n_partial = 0; n_cfg_err = 0;
    if (!$value$plusargs("TC=%s", tc)) tc = "TC_TGT_TX_ORDER";
    #5; rst_n = 1'b0; #45; rst_n = 1'b1; #50;
    case (tc)
      "TC_TGT_TX_ORDER": begin
        for (m = 0; m < 4; m++) begin
          reset_mode(m);
          // Frame A: head H, tail T0..T3, five words exactly.
          head_data = 32'h0000_00C0 + m; head_token = ~head_token; head_valid = 1'b1;
          apb_push(32'h10 + m * 16); apb_push(32'h11 + m * 16); apb_push(32'h12 + m * 16);
          apb_push(32'h13 + m * 16); apb_push(32'h14 + m * 16); apb_push(32'h15 + m * 16);
          #200;
          frame(5, got);
          exp = new[5]; exp[0] = 8'hC0 + m;
          exp[1] = 8'h10 + m * 16; exp[2] = 8'h11 + m * 16; exp[3] = 8'h12 + m * 16; exp[4] = 8'h13 + m * 16;
          $display("  [mode%0d frame A] %h %h %h %h %h", m, got[0], got[1], got[2], got[3], got[4]);
          check_frame(got, exp, $sformatf("mode%0d frame A", m));
          // Frame B: no new head; the two remaining tail words come next, then ones (underflow).
          tgl0 = tx_err_tgl;
          frame(3, got);
          exp = new[3]; exp[0] = 8'h14 + m * 16; exp[1] = 8'h15 + m * 16; exp[2] = 8'hFF;
          $display("  [mode%0d frame B] %h %h %h", m, got[0], got[1], got[2]);
          check_frame(got, exp, $sformatf("mode%0d frame B", m));
          if (tx_err_tgl == tgl0) begin
            errors++; $display("  CHECK FAIL: mode%0d frame B: real underflow on word 3 not reported", m);
          end
        end
      end
      "TC_TGT_FALSE_TXERR": begin
        for (m = 0; m < 4; m++) begin
          reset_mode(m);
          // One head word exactly, nothing else queued: no underflow inside the frame.
          head_data = 32'h5A; head_token = ~head_token; head_valid = 1'b1; #200;
          tgl0 = tx_err_tgl;
          frame(1, got);
          $display("  [mode%0d 1 word, empty after] %h tx_err=%0d", m, got[0], tx_err_tgl != tgl0);
          if (got[0] !== 8'h5A) begin errors++; $display("  CHECK FAIL: mode%0d byte = %h", m, got[0]); end
          expect_eq(tx_err_tgl != tgl0, 0, $sformatf("mode%0d false tx_err at word-boundary frame end", m));
          // Head plus one tail word: still no underflow; the next frame then underflows at once.
          head_data = 32'h66; head_token = ~head_token; head_valid = 1'b1;
          apb_push(32'h77); #200;
          tgl0 = tx_err_tgl;
          frame(2, got);
          if (got[0] !== 8'h66 || got[1] !== 8'h77) begin
            errors++; $display("  CHECK FAIL: mode%0d 2-word frame = %h %h", m, got[0], got[1]);
          end
          expect_eq(tx_err_tgl != tgl0, 0, $sformatf("mode%0d false tx_err after 2 words", m));
          tgl0 = tx_err_tgl;
          frame(1, got);
          expect_eq(tx_err_tgl != tgl0, 1, $sformatf("mode%0d underflow of an empty frame", m));
        end
      end
      "TC_TGT_PARTIAL": begin
        for (m = 0; m < 4; m++) begin
          reset_mode(m);
          n_partial = 0; n_done = 0;
          frame_bits(12, 1'b0, got);
          expect_eq(n_partial, 1, $sformatf("mode%0d partial after 12 bits", m));
          frame_bits(16, 1'b0, got);
          expect_eq(n_partial, 1, $sformatf("mode%0d partial after 16 bits", m));
          // A glitch edge after CS rise must not turn a complete frame into a partial one.
          frame_bits(16, 1'b1, got);
          frame_bits(8, 1'b0, got);
          expect_eq(n_partial, 1, $sformatf("mode%0d partial after glitch edge", m));
          expect_eq(n_done, 4, $sformatf("mode%0d frame_done count", m));
          $display("  [mode%0d] partial=%0d done=%0d", m, n_partial, n_done);
        end
      end
      "TC_TGT_EVENTS": begin
        reset_mode(0);
        n_done = 0; n_partial = 0; n_cfg_err = 0;
        // Controller role: CS activity on the pins must not raise target frame events.
        target_apb = 1'b0;
        frame_bits(12, 1'b0, got);
        expect_eq(n_done, 0, "frame_done while not target");
        expect_eq(n_partial, 0, "rx_partial while not target");
        target_apb = 1'b1;
        // Illegal word length: frame_cfg_err only, no frame_done and no tx_err.
        word_ok = 1'b0; word_bits = 6'd2; tgl0 = tx_err_tgl;
        frame(1, got);
        $display("  [illegal word] done=%0d cfg_err=%0d tx_err=%0d", n_done, n_cfg_err, tx_err_tgl != tgl0);
        expect_eq(n_done, 0, "frame_done with illegal word length");
        expect_eq(n_cfg_err, 1, "frame_cfg_err with illegal word length");
        word_ok = 1'b1; word_bits = 6'd8;
        frame(1, got);
        expect_eq(n_done, 1, "frame_done after legal word length");
      end
      default: begin errors++; $display("unknown testcase %s", tc); end
    endcase
    if (errors == 0) $display("TEST %s PASS", tc);
    else             $display("TEST %s FAIL (%0d errors)", tc, errors);
    $finish;
  end
endmodule
