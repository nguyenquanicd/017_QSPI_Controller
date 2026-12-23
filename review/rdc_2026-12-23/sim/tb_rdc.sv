`timescale 1ns/1ps
// Reset-domain tests on the specification bench with three separate reset pins.
module tb_rdc #(parameter integer AW = 32, DW = 32, IDW = 1, MAXB = 16, NCS = 1, DEPTH = 16,
  parameter [31:0] XBASE = 32'h6000_0000, XSIZE = 32'h0002_0000);
`include "tb_qspi_env.svh"
  integer sc = 1, n = 100, it, i, k, o, w, m, bad, junk, ign, ok, oebad, got; reg [31:0] v; reg found;
  string who [0:3];
  realtime d0, d1, d2;
  task ctrl_ok;   // one indirect read and one XIP read against the flash image
    begin set_mode(0, 0); set_div(4); read_cmd(8'h03, 0, 3, 32'h1000 + 16 * it, 0, 8); finish_op(R_DONE, "indirect read");
      for (i = 0; i < 8; i = i + 1) `CHK(qb[i], refm[32'h1000 + 16 * it + i], "indirect byte");
      set_xip(1, 8'h0B, 0, 0, 8, 0, 0); xip_flash_read(80, 0); end
  endtask
  task tgt_ok(input [1:0] md);   // one 3-word frame with a head word and two FIFO words
    begin wait_idle; tgt_setup(md, 0, 8); wr(A_HEAD, 8'h5A); push(8'hC3); push(8'h96);
      for (i = 0; i < 3; i = i + 1) h_tx[i] = rnd32(0) & 255;
      #(4.0 * h_half); host_frame(24);
      for (i = 0; i < 3; i = i + 1) pop_chk(h_tx[i], "target RX word");
      `CHK(h_rx[0] & 255, 8'h5A, "target TX head"); `CHK(h_rx[1] & 255, 8'hC3, "target TX word 1"); `CHK(h_rx[2] & 255, 8'h96, "target TX word 2");
      rd(A_RAW, v); `CHK(v, R_DONE, "target IRQ_RAW"); wr(A_RAW, 15); to_ctrl; end
  endtask
  task asrt; begin   // all resets asserted with a random skew, then a common overlap
    d0 = rnd(0, 40); d1 = rnd(0, 40); d2 = rnd(0, 40);
    fork begin #(d0) r_apb = 0; end begin #(d1) r_axi = 0; end begin #(d2) r_ser = 0; end join
    #(rnd(1, 60)); end
  endtask
  initial begin
    who[0] = "APB"; who[1] = "AXI"; who[2] = "SERIAL"; who[3] = "no domain (control)";
    if (!$value$plusargs("SC=%d", sc)) sc = 1; if (!$value$plusargs("N=%d", n)) n = 100;
    if (!$value$plusargs("SEED=%d", seed)) seed = 1; seed0 = seed; if (!$value$plusargs("W=%d", w)) w = 0;
    #3; do_reset; bad = 0; junk = 0; ign = 0; ok = 0; oebad = 0; h_half = 6.0 * Tapb;
    if (sc == 1) begin        // six release orders, random assertion skew, traffic right after the first release
      for (it = 0; it < n; it = it + 1) begin
        o = it % 6; asrt; d0 = rnd(0, 400); d1 = d0 + rnd(0, 400);
        fork
          begin #((o == 0 || o == 1) ? 0 : (o == 2 || o == 4) ? d0 : d1) r_apb = 1; end
          begin #((o == 2 || o == 3) ? 0 : (o == 0 || o == 5) ? d0 : d1) r_axi = 1; end
          begin #((o == 4 || o == 5) ? 0 : (o == 1 || o == 3) ? d0 : d1) r_ser = 1; end
        join_none
        wait (r_apb); #(rnd(4, 6) * Tapb); @(posedge clk_apb);
        rd_chk(A_RAW, 0, "IRQ_RAW after reset"); rd_chk(A_CTRL, 32'h0, "CTRL after reset");
        wait (r_axi && r_ser); #(8.0 * (Taxi + Tser)); ctrl_ok; tgt_ok(it % 4); $display("  it %0d order %0d t %0t errors %0d", it, o, $time, errors);
      end
      $display("RESULT SC1 release orders: %0d resets, %0d checks, %0d errors", n, checks, errors);
    end
    if (sc == 2) begin        // one domain reset alone while idle, after traffic
      it = 0; ctrl_ok; tgt_ok(0); checks = 0;
      if (w == 0) begin r_apb = 0; #200; r_apb = 1; end
      if (w == 1) begin r_axi = 0; #200; r_axi = 1; end
      if (w == 2) begin r_ser = 0; #200; r_ser = 1; end
      #200; it = 1; ctrl_ok; $display("  controller and XIP after it: %0d errors", errors); tgt_ok(0);
      $display("RESULT SC2 %0s reset alone: finished, %0d checks, %0d errors", who[w], checks, errors);
    end
    if (sc == 3) begin        // serial reset released during an external frame, target enabled before
      for (it = 0; it < n; it = it + 1) begin
        m = it % 4; {r_apb, r_axi, r_ser} = 0; #100; r_apb = 1; r_axi = 1; #(8.0 * Tapb);
        tgt_setup(m, 0, 8); for (i = 0; i < 8; i = i + 1) h_tx[i] = rnd32(0) & 255;
        h_oe_bad = 0; k = rnd(1, 60);
        fork host_frame(64); begin #(6.0 * Tapb + h_half + 2.0 * h_half * k + rnd(0, 100)) r_ser = 1; end join
        #(20.0 * Tapb); got = 0; found = 0; rd(A_STS, v);
        while (!v[4]) begin rd(A_RXF, v); if (v !== h_tx[8 - 1] && v !== h_tx[0] && v !== h_tx[1] && v !== h_tx[2] && v !== h_tx[3] && v !== h_tx[4] && v !== h_tx[5] && v !== h_tx[6]) found = 1; got = got + 1; rd(A_STS, v); end
        rd(A_RAW, v); if (h_oe_bad > 0 && h_oe_bad < 64) oebad = oebad + 1;
        if (got == 0) ign = ign + 1; else if (found) junk = junk + 1; else ok = ok + 1;
        if (it < 4) $display("  mode %0d release at bit %0d: %0d RX words, wrong word %0d, IRQ_RAW %0h, bits without output enable %0d of 64", m, k, got, found, v, h_oe_bad);
        wr(A_RAW, 15); tgt_ok(m);   // next complete frame
      end
      $display("RESULT SC3 late serial reset: %0d frames, no RX word %0d, wrong RX words %0d, only aligned words %0d, IO1 enabled inside the frame %0d; next frame: %0d checks, %0d errors", n, ign, junk, ok, oebad, checks, errors);
    end
    if (sc == 4) begin        // all resets together during an external frame; target enabled again at once
      for (it = 0; it < n; it = it + 1) begin
        m = it % 4; tgt_setup(m, 0, 8); for (i = 0; i < 16; i = i + 1) h_tx[i] = rnd32(0) & 255; k = rnd(1, 40);
        fork host_frame(128);
          begin #(6.0 * Tapb + h_half + 2.0 * h_half * k + rnd(0, 100)) {r_apb, r_axi, r_ser} = 0; #(rnd(5, 100)) {r_apb, r_axi, r_ser} = 7;
            #(rnd(3, 5) * Tapb); wr(A_CTRL, {27'd0, 1'b0, m[0], m[1], 1'b1, 1'b0}); wr(A_CTRL, {27'd0, 1'b0, m[0], m[1], 1'b1, 1'b1}); end
        join
        #(20.0 * Tapb); rd(A_STS, v); if (!v[4]) begin junk = junk + 1; if (junk < 4) $display("  RX word after reset, mode %0d bit %0d", m, k); end
        wr(A_RAW, 15); tgt_ok(m);
      end
      $display("RESULT SC4 reset inside a frame: %0d frames, RX words from the cut frame %0d; next frame: %0d checks, %0d errors", n, junk, checks, errors);
    end
    if (sc == 5) begin        // no reset event: two CTRL writes, then start; serial clock period +TS
      if (!$value$plusargs("TS=%d", w)) w = 6; Tser = w; m_cpol = 1; m_cpha = 1; #500; describe(8'h06, 0, 0, 0, 0, 0); wr(A_LEN, 0); set_div(0);
      for (it = 0; it < n; it = it + 1) begin
        wr(A_CTRL, 32'h0); #(rnd(40, 60) * (Tapb + Tser)); if (!$test$plusargs("ONE")) wr(A_CTRL, 32'h0C); wr(A_CTRL, 32'h0D); wr(A_CMD, 32'h8000_0006);
        for (k = 0; k < 400; k = k + 1) begin rd(A_RAW, v); if (v != 0) k = 400; end
        if (v == R_DONE) ok = ok + 1; else if (v == R_FL) junk = junk + 1; else ign = ign + 1; wr(A_RAW, 15);
        #(40.0 * (Tapb + Tser)); end
      $display("RESULT SC5 CTRL write(s) then start, Tapb %0.1f Tser %0.1f: %0d starts, done %0d, flushed with fl_err %0d, other %0d", Tapb, Tser, n, ok, junk, ign);
    end
    if (sc == 6) begin        // command started while the serial reset is still asserted
      describe(8'h06, 0, 0, 0, 0, 0);
      for (it = 0; it < n; it = it + 1) begin
        {r_apb, r_axi, r_ser} = 0; #100; r_apb = 1; r_axi = 1; #(5.0 * Tapb); @(posedge clk_apb); set_mode(0, 0); set_div(1); wr(A_LEN, 0);
        fork begin #(rnd(0, 300)) r_ser = 1; end wr(A_CMD, 32'h8000_0006); join
        for (k = 0; k < 400; k = k + 1) begin rd(A_RAW, v); if (v != 0) k = 400; end
        if (v == R_DONE) ok = ok + 1; else if (v == R_FL) junk = junk + 1; else ign = ign + 1; end
      $display("RESULT SC6 start before the serial release: %0d starts, done %0d, flushed with fl_err %0d, other %0d", n, ok, junk, ign);
    end
    if (sc == 7) begin        // XIP configured while AXI is in reset; first read right after its release
      for (it = 0; it < n; it = it + 1) begin
        {r_apb, r_axi, r_ser} = 0; #100; r_apb = 1; r_ser = 1; #(5.0 * Tapb); @(posedge clk_apb); set_mode(0, 0); set_div(1);
        set_xip(1, 8'h0B, 0, 0, 8, 0, 0); r_axi = 1; #(rnd(4, 30) * Taxi); axi_rd(XBASE, 0, 2, 1, 0, 100, 0);
        if (rs[0] == 0) ok = ok + 1; else junk = junk + 1; axi_rd(XBASE, 0, 2, 1, 0, 100, 0); if (rs[0] != 0) ign = ign + 1; end
      $display("RESULT SC7 first XIP read 4 to 30 AXI cycles after the AXI release: %0d reads, OKAY %0d, SLVERR %0d; second read SLVERR %0d", n, ok, junk, ign);
    end
    $finish;
  end
  initial begin if ($test$plusargs("SHORT")) #300000; else #60000000; $display("RESULT SC%0d W%0d HANG or time limit at %0t, iteration %0d, errors %0d", sc, w, $time, it, errors); $finish; end
endmodule
