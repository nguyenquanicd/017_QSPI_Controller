// Safety tests TEST-021 and TEST-023 to TEST-032 of the design specification, section 15.2.
// TEST-022 is TEST-001 to TEST-020 with PARA_ASIL_TARGET 1 or 2, where any alarm is a failure.
// Faults are put into flops and nets of the DUT with force; no other test does this.
// SAFE is defined by run_req_tests.sh when PARA_ASIL_TARGET is not 0, SAFE2 when it is 2.
  localparam [15:0] A_SCAP = 16'h44, A_ALM = 16'h48, A_KEY = 16'h4C, A_SEL = 16'h50, A_INJS = 16'h54, A_WAXI = 16'h58, A_WAPB = 16'h5C;
  localparam integer B_TX = 0, B_RX = 1, B_XIP = 2, B_CMD = 3, B_REQ = 4, B_CFG = 5, B_CTL = 6, B_RSP = 7, B_DSER = 8, B_DAXI = 9, B_DAPB = 10,
    B_WAXI = 11, B_WAPB = 12, B_CSR = 13, B_BAXI = 14, B_BAPB = 15, B_CAP = 16, B_PAD = 17;
`ifdef SAFE2
  localparam [17:0] PRESENT = 18'h3FFFF;              // value 2: every checker
  localparam [31:0] SAFE_CAP = 32'h0FEF_0002;         // section 11.3, value 2
`else
  localparam [17:0] PRESENT = 18'h13BFF;              // value 1: no APB lockstep, bus codes and pad monitor
  localparam [31:0] SAFE_CAP = 32'h065F_0001;         // section 11.3, value 1
`endif

  // ---------------------------------------------------------------- TEST-021 safety parameter and registers
  task test_021;
    integer k; reg [31:0] x, y; begin
      if (ASIL == 0) begin
        for (k = 16'h44; k <= 16'h5C; k = k + 4) begin : no_safe
          integer q; reg [31:0] ref0 [0:15];
          for (q = 0; q < 16; q = q + 1) rd(q * 4, ref0[q]);
          for (q = 0; q < 34; q = q + 1) begin wr(k, (q < 32) ? 32'd1 << q : (q == 32) ? 32'hFFFF_FFFF : 32'hA55C); rd_chk(k, 0, "unmapped address without mechanisms"); end
          for (q = 0; q < 16; q = q + 1) rd_chk(q * 4, ref0[q], "register after writes to unmapped addresses");
        end
        `CHK({alarm_p, alarm_n}, 2'b01, "alarm pins"); `CHK({mon_apb, mon_axi, mon_ser}, 0, "reset monitor outputs without mechanisms");
      end else begin
        `CHK({alarm_p, alarm_n}, 2'b01, "alarm pins after reset");
        rst_n = 0; #(5.0 * (Tapb + Taxi + Tser)); `CHK({mon_apb, mon_axi, mon_ser}, 0, "reset monitor outputs in reset"); rst_n = 1; #(8.0 * (Tapb + Taxi + Tser));
        `CHK({mon_apb, mon_axi, mon_ser}, 7, "reset monitor outputs after reset");
        rd_chk(A_SCAP, SAFE_CAP, "qspi_safe_cap"); wr(A_SCAP, 0); rd_chk(A_SCAP, SAFE_CAP, "qspi_safe_cap is read-only");
        rd_chk(A_ALM, 0, "qspi_alm reset"); rd_chk(A_KEY, 0, "qspi_err_key reset"); rd_chk(A_SEL, 0, "qspi_err_inj reset"); rd_chk(A_INJS, 0, "qspi_err_inj_sts reset");
        rd_chk(A_WAXI, 32'h000F_4240, "qspi_wdt_axi reset"); rd_chk(A_WAPB, 32'h0007_A120, "qspi_wdt_apb reset");
        for (k = 0; k < 20; k = k + 1) begin
          x = rnd32(0) | 1; y = rnd32(0) | 1; wr(A_WAXI, x); wr(A_WAPB, y); rd_chk(A_WAXI, x & 32'hFF_FFFF, "qspi_wdt_axi"); rd_chk(A_WAPB, y & 32'hFF_FFFF, "qspi_wdt_apb");
          wr(A_KEY, x); rd_chk(A_KEY, x & 32'hFFFF, "qspi_err_key"); wr(A_ALM, y); rd_chk(A_ALM, 0, "qspi_alm cannot be set by software");
        end
        // A limit of 0 selects the default limit.
        wr(A_WAXI, 0); wr(A_WAPB, 0); #(20.0 * (Tapb + Taxi));
`ifdef SAFE
        `CHK(dut.gen_safe.u_wdt_axi.reg_limit, 24'h0F4240, "AXI limit used for 0"); `CHK(dut.gen_safe.u_wdt_apb.reg_limit, 24'h07A120, "APB limit used for 0");
`endif
      end
    end
  endtask

`ifdef SAFE
  `define G dut.gen_safe
`ifdef SAFE2
  `define D `G.gen_asil_d
  wire dif_apb = (|`D.u_dcls_apb.u_dcls_cmp.w_diff) & `D.u_dcls_apb.u_dcls_cmp.reg_run[1] & ~`G.w_inj_apb[2];
`else
  wire dif_apb = 1'b0;
`endif
  `define TXM dut.u_ctrl_tx_fifo.u_mem
  `define RXM dut.u_ctrl_rx_fifo.u_mem
  `define XPM dut.u_cdc.u_xip_rsp_fifo.u_mem
  `define ENG dut.u_serial_core.u_controller_engine
  `define ENC `G.u_dcls_serial.u_serial_core.u_controller_engine
  // ---------------------------------------------------------------- pad watch
  // From the first difference of a region (or the fail-stop level of another cause) to CS high and OE 0:
  // limit of section 18.2. After the limit CS stays high, OE stays 0 and SCLK does not move.
  realtime t_dif = 0, t_lvl = 0; reg dif_on = 0; integer n_rel = 0, n_late = 0; real lat_max = 0;
  wire dif_ser = (|`G.u_dcls_serial.u_dcls_cmp.w_diff) & `G.u_dcls_serial.u_dcls_cmp.reg_run[1] & ~`G.w_inj_serial[4];
  wire dif_axi = (|`G.u_dcls_axi.u_dcls_cmp.w_diff) & `G.u_dcls_axi.u_dcls_cmp.reg_run[1] & ~`G.w_inj_axi[2];
  wire pad_off = (&cs_n) & (io_oe == 4'd0);
  always @(posedge clk_ser) if (rst_n && dif_ser && !dif_on) begin dif_on = 1; t_dif = $realtime - 3.0 * Tser; end   // seen at the end of the 2-cycle delay
  always @(posedge clk_axi) if (rst_n && dif_axi && !dif_on) begin dif_on = 1; t_dif = $realtime - 3.0 * Taxi; end
  always @(posedge clk_apb) if (rst_n && dif_apb && !dif_on) begin dif_on = 1; t_dif = $realtime - 3.0 * Tapb; end
  always @(negedge rst_n) begin dif_on = 0; t_lvl = 0; end
  always @(posedge clk_ser) if (rst_n) begin
    if (dut.w_fail_serial === 1'b1 && t_lvl == 0) begin t_lvl = $realtime; if (dif_on && $realtime - t_dif > lat_max) lat_max = $realtime - t_dif; end
    if (dif_on && !pad_off && $realtime - t_dif > 12.0 * Tser + 6.0 * (Tapb + Taxi)) begin n_late = n_late + 1; if (n_late < 4) $display("  PAD FAIL %0t: pads not released in time after a lockstep difference", $time); end
    if (t_lvl != 0 && $realtime - t_lvl > 1.5 * Tser && !pad_off) begin n_rel = n_rel + 1; if (n_rel < 4) $display("  PAD FAIL %0t: pads driven in fail-stop", $time); end
  end
  always @(sclk) if (rst_n && t_lvl != 0 && cs_n !== {NCS{1'b1}}) begin n_rel = n_rel + 1; $display("  PAD FAIL %0t: SCLK edge with CS low in fail-stop", $time); end

  // ---------------------------------------------------------------- helpers
  // A bit flip in a flop: the new value stays until the design writes the flop again.
  reg [1023:0] seu_v;
  // Bit flip in flops, checked at once. $deposit also works on an enum; Icarus writes wrong bits with it above 32 bits, so wide
  // registers use force and release, after which a flop keeps the value until its next load.
  `define SEU(sig, msk) begin seu_v = sig; seu_v = seu_v ^ (msk); $deposit(sig, seu_v[$bits(sig)-1:0]); #0.01; if (sig !== seu_v[$bits(sig)-1:0] || $bits(sig) > 32) begin errors = errors + 1; $display("  CHECK FAIL %0d: bit flip not applied", $time); end end
  `define SEUW(sig, msk) begin seu_v = sig; seu_v = seu_v ^ (msk); force sig = seu_v[$bits(sig)-1:0]; #0.01; release sig; #0.01; if (sig !== seu_v[$bits(sig)-1:0]) begin errors = errors + 1; $display("  CHECK FAIL %0d: bit flip not applied", $time); end end
  function [1023:0] bitm(input integer b); bitm = 1024'd1 << b; endfunction
  function [31:0] word_at(input integer ad); word_at = {refm[ad + 3], refm[ad + 2], refm[ad + 1], refm[ad]}; endfunction
  integer n_pad = 0, n_axi = 0;                       // protocol rule violations before a fault
  task fresh; begin alarm_ok = 1; n_pad = sva23.n_err; n_axi = sva1.n_err; do_reset; #1; cur_wl = 8; set_mode(0, 0); set_div(1); set_cs(rnd(0, NCS - 1), 1, 1, 2);
    if (XSIZE != 0) set_xip(1, 8'h0B, 0, 0, 8, 0, 0); alarm_ok = 0; #(2.0 * Tapb); alarm_ok = 1; end endtask
  // Expected alarms: every bit of must, and no bit outside may. Both rails follow.
  task alarm_is(input [17:0] must, input [17:0] may, input fail, input string what); reg [31:0] v; begin
    #(16.0 * (Tapb + Taxi + Tser)); rd(A_ALM, v);
    `CHK(v[17:0] & must, must, {what, ": alarm bits"}); `CHK(v[17:0] & ~(must | may), 0, {what, ": other alarm bits"}); `CHK(v[31], fail, {what, ": fail_stop"});
    `CHK({alarm_p, alarm_n}, 2'b10, {what, ": alarm pins"});
  end endtask
  // A bit of again may be 1 after the clear: its error is still present and the set wins over the clear.
  task alarm_clear(input fail, input string what, input [17:0] again = 0); reg [31:0] v; begin
    wr(A_ALM, 32'h3FFFF); #(4.0 * Tapb); rd(A_ALM, v); `CHK(v & ~{14'd0, again}, {fail, 31'd0}, {what, ": status after clear"});
    if ((v & {14'd0, again}) == 0) `CHK({alarm_p, alarm_n}, fail ? 2'b10 : 2'b01, {what, ": pins after clear"});
  end endtask
  task xip_all(input [1:0] resp, input string what); integer q; if (XSIZE != 0) begin
    axi_rd(XBASE + 64, imin(4, MAXB) - 1, 2, 1, 0, 100, 0); for (q = 0; q < rn; q = q + 1) `CHK(rs[q], resp, what);
    if (resp == 0) for (q = 0; q < rn; q = q + 1) `CHK(rq[q][8 * ((4 * q) % BB) +: 32], word_at(64 + 4 * q), what);
  end endtask
  task ind_read(input [31:0] raw, input string what); begin
    cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); finish_op(raw, what); if (raw == R_DONE) pop_chk(word_at(256), what);
  end endtask
  // After a fatal alarm: pads released, XIP reads SLVERR, commands refused with fl_err, registers readable, until reset.
  // Fail-stop ends a command at any point, so the pad rules do not hold for that command.
  task stopped(input string what, input [17:0] again = 0); integer c0; begin sva23.n_err = n_pad;
    `CHK(&cs_n, 1, {what, ": chip select in fail-stop"}); `CHK(io_oe, 0, {what, ": drivers in fail-stop"}); `CHK({dma_tx_req, dma_rx_req}, 0, {what, ": DMA requests in fail-stop"});
    wait_idle; wr(A_RAW, 15); c0 = n_cs; xip_all(2, {what, ": XIP read in fail-stop"}); cmd(8'h0B, 0, 1, 3, 0, 8, 4); finish_op(R_FL, {what, ": command in fail-stop"});
    `CHK(n_cs - c0, 0, {what, ": chip selects in fail-stop"}); alarm_clear(1, what, again); fresh; xip_all(0, {what, ": XIP read after reset"}); ind_read(R_DONE, {what, ": command after reset"});
  end endtask

  // ---------------------------------------------------------------- TEST-023 FIFO word faults
  // Kinds: 0 one data bit, 1 two bits, 2 a code bit, 3 two words swapped, 4 a word repeated, 5 a word lost.
  reg [63:0] m0, m1; string fn;
  task fkind(input integer kind); begin case (kind) 0: fn = "one bit"; 1: fn = "two bits"; 2: fn = "code bit"; 3: fn = "swapped words"; 4: fn = "repeated word"; default: fn = "lost word"; endcase end endtask
  task test_023;
    integer it, b, bad, q, w; reg [31:0] v; begin
      for (it = 0; it < 24; it = it + 1) begin
        // Transmit FIFO: the wrong word is not sent, the command ends with tx_err, also when SCLK may wait.
        fresh; fkind(it % 6); w = (it / 6) % 2; if (w) wr(A_IOC, 32'h100); b = rnd(0, 31); push(32'h1122_3300 | rnd(0, 255)); push(32'h5566_7788 ^ rnd32(0)); #(8.0 * (Tapb + Tser));
        m0 = `TXM.reg_mem[0]; m1 = `TXM.reg_mem[1];
        case (it % 6) 0: `TXM.reg_mem[0] = m0 ^ bitm(b); 1: `TXM.reg_mem[0] = m0 ^ bitm(b) ^ bitm((b + rnd(1, 31)) % 32); 2: `TXM.reg_mem[0] = m0 ^ bitm(rnd(32, 39));
          3: begin `TXM.reg_mem[0] = m1; `TXM.reg_mem[1] = m0; end 4: `TXM.reg_mem[1] = m0; default: `SEUW(`TXM.reg_rd_sel, 3) endcase
        #(6.0 * Tser); cmd(8'h02, 0, 0, 3, 32'h40, 0, 8); late_first = 1; finish_op(R_TX, {"TX FIFO, ", fn}); late_first = 0;
        `CHK(n_e, (it % 6 == 4) ? 128 : 64, {"SCLK edges, TX FIFO, ", fn}); alarm_is(1 << B_TX, 0, 0, {"TX FIFO, ", fn});
        sva23.n_err = n_pad;                          // a command cut at a word boundary
        // A word that is damaged while SCLK waits for it, as the first or the second word.
        if (it % 6 < 2) begin
          fresh; wr(A_IOC, 32'h100); if (w) push(rnd32(0)); cmd(8'h02, 0, 0, 3, 32'h40, 0, 8); late_first = 1; wait (`ENG.reg_tx_wait === 1); #(rnd(4, 60) * Tser); b = rnd(0, 39);
          fork push(32'h55AA_0000 | rnd(0, 65535)); begin if (w) @(`TXM.reg_mem[1]); else @(`TXM.reg_mem[0]); #0.05; `TXM.reg_mem[w] = `TXM.reg_mem[w] ^ bitm(b); end join
          finish_op(R_TX, "word damaged during the SCLK wait"); late_first = 0; alarm_is(1 << B_TX, 0, 0, "word damaged during the SCLK wait"); sva23.n_err = n_pad;
        end
        // Receive FIFO: the wrong word gives PSLVERR and leaves the FIFO.
        fresh; b = rnd(0, 31); cmd(8'h0B, 0, 1, 3, 32'h100, 8, (DEPTH < 4) ? 8 : 12); wait_idle; #(8.0 * (Tapb + Tser)); m0 = `RXM.reg_mem[0]; m1 = `RXM.reg_mem[1]; bad = 0;
        case (it % 6) 0: `RXM.reg_mem[0] = m0 ^ bitm(b); 1: `RXM.reg_mem[0] = m0 ^ bitm(b) ^ bitm((b + rnd(1, 31)) % 32); 2: `RXM.reg_mem[0] = m0 ^ bitm(rnd(32, 39));
          3: begin `RXM.reg_mem[0] = m1; `RXM.reg_mem[1] = m0; end 4: begin `RXM.reg_mem[1] = m0; bad = 1; end default: `SEUW(`RXM.reg_rd_sel, 3) endcase
        #(6.0 * Tapb); if (bad) pop_chk(word_at(256), "good word before the fault"); #(12.0 * (Tapb + Tser));
        rd(A_LVL, v); q = v[31:16]; apb(0, A_RXF, 0, 0); `CHK(last_err, 1, {"PSLVERR, RX FIFO, ", fn}); #(12.0 * (Tapb + Tser)); rd(A_LVL, v); `CHK(v[31:16], q - 1, {"RX level after a wrong word, ", fn}); alarm_is(1 << B_RX, 0, 0, {"RX FIFO, ", fn});
        // XIP FIFO: the beat of the wrong word and all later beats give SLVERR; the next burst is clean.
        if (MAXB >= 4 && XSIZE != 0) begin
          fresh; b = rnd(0, 35);
          fork
            axi_rd(XBASE + 256, 5 % MAXB, 2, 1, 0, 100, 5000);
            begin wait (dut.w_xip_rsp_push_serial === 1); repeat (1100) @(posedge clk_ser); #0.1; m0 = `XPM.reg_mem[2 % DEPTH]; m1 = `XPM.reg_mem[3 % DEPTH];
              case (it % 6) 0: `XPM.reg_mem[2 % DEPTH] = m0 ^ bitm(b); 1: `XPM.reg_mem[2 % DEPTH] = m0 ^ bitm(b) ^ bitm((b + rnd(1, 35)) % 36); 2: `XPM.reg_mem[2 % DEPTH] = m0 ^ bitm(rnd(36, 43));
                3: begin `XPM.reg_mem[2 % DEPTH] = m1; `XPM.reg_mem[3 % DEPTH] = m0; end 4: `XPM.reg_mem[3 % DEPTH] = m0; default: `SEUW(`XPM.reg_rd_sel, {`XPM.reg_rd_sel, 1'b0} ^ `XPM.reg_rd_sel) endcase end
          join
          bad = 0; for (q = 0; q < rn; q = q + 1) begin
            if (rs[q] != 0) bad = 1;
            if (bad) begin `CHK(rs[q], 2, {"RRESP after the fault, XIP FIFO, ", fn}); end
            else `CHK(rq[q][8 * ((4 * q) % BB) +: 32], word_at(256 + 4 * q), {"beat before the fault, XIP FIFO, ", fn});
          end
          `CHK(bad, 1, {"SLVERR, XIP FIFO, ", fn}); alarm_is(1 << B_XIP, 0, 0, {"XIP FIFO, ", fn});
          if (it % 6 < 5) begin alarm_clear(0, {"XIP FIFO, ", fn}); for (q = 0; q < 3; q = q + 1) xip_all(0, {"burst after the fault, XIP FIFO, ", fn}); alarm_ok = 0; #(4.0 * Tapb); alarm_ok = 1; end
        end
      end
    end
  endtask

  // ---------------------------------------------------------------- TEST-024 damaged request bundles and configuration copies
  `define CMB dut.u_cdc.u_indirect_cmd_mailbox
  `define RSB dut.u_cdc.u_indirect_rsp_mailbox
  `define XRB dut.u_cdc.u_xip_req_mailbox
  integer n_win [0:1];
  task test_024;
    integer it, b, c0, q, k, wc, wx, wg; reg [31:0] v; begin n_win[0] = 0; n_win[1] = 0;
      wc = $bits(`CMB.reg_src_data); wx = $bits(`XRB.reg_src_data);
      // Every bit of the command and of the request, their codes included, when the test runs as one part.
      for (it = 0; it < ((light == 0) ? wx : 48); it = it + 1) if (part < 0 || it % 4 == part) begin
        if (it % 32 < 4) fresh; c0 = n_cs; b = (light == 0) ? it % wc : rnd(0, wc - 1);
        fork cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); begin @(`CMB.reg_req_tgl_src); #0.05; `SEUW(`CMB.reg_src_data, bitm(b)) end join
        finish_op(R_FL, "damaged command"); `CHK(n_cs - c0, 0, "chip selects of a damaged command"); alarm_is(1 << B_CMD, 0, 0, "damaged command"); alarm_clear(0, "damaged command"); ind_read(R_DONE, "command after a damaged one");
        if (XSIZE != 0) begin
          c0 = n_cs; b = (light == 0) ? it : (it % 8 < 4) ? wx - 33 - rnd(0, 10) : rnd(0, wx - 1);   // every second bit from the length and size, which only the request code covers
          fork xip_all(2, "damaged XIP request"); begin @(`XRB.reg_req_tgl_src); #0.05; `SEUW(`XRB.reg_src_data, bitm(b)) end join
          `CHK(n_cs - c0, 0, "chip selects of a damaged XIP request"); alarm_is(0, (1 << B_CMD) | (1 << B_REQ), 0, "damaged XIP request"); alarm_clear(0, "damaged XIP request"); xip_all(0, "XIP read after a damaged request");
        end
        // Completion: an error and no done.
        cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); @(`RSB.reg_req_tgl_src); #0.05; `SEUW(`RSB.reg_src_data, bitm(it / 4 % 10))
        wait_idle; rd(A_RAW, v); `CHK(v[0], 0, "done after a damaged completion"); `CHK(v[3], 1, "fl_err after a damaged completion"); wr(A_RAW, 15); alarm_is(1 << B_RSP, 0, 0, "damaged completion"); alarm_clear(0, "damaged completion"); apb(0, A_RXF, 0, 0);
      end
      // Configuration copies: refused until the periodic refresh repairs them.
      wg = $bits(dut.u_cfg_mailbox_axi.reg_dst_data); wc = $bits(dut.u_ctrl_mailbox_serial.reg_dst_data);
      for (it = 0; it < 4; it = it + 1) if (part < 0 || it == part) begin
        if (XSIZE != 0) begin
          fresh; #(16.0 * (Tapb + Taxi)); /* the first configuration has arrived */ c0 = n_cs; b = rnd(0, wg - 1); @(posedge clk_axi); #0.1; `SEUW(dut.u_cfg_mailbox_axi.reg_dst_data, bitm(b)) #(8.0 * Taxi); xip_all(2, "XIP read with a damaged configuration"); `CHK(n_cs - c0, 0, "chip selects, damaged configuration"); alarm_is(1 << B_CFG, 0, 0, "damaged configuration");
          ind_read(R_DONE, "command with a damaged XIP configuration");
          for (q = 0; q < 34; q = q + 1) begin repeat (1000) @(posedge clk_apb); rd(A_CTRL, v); end
          alarm_clear(0, "repaired configuration"); xip_all(0, "XIP read after the refresh");
        end
        // The same damage in every AXI cycle around the acceptance of a burst: the burst is refused before CS falls or it is right.
        if (XSIZE != 0) for (q = 0; q < ((light == 0) ? 256 : 96); q = q + 1) begin
          fresh; #(16.0 * (Tapb + Taxi)); c0 = n_cs; b = rnd(0, wg - 1);
          fork axi_rd(XBASE + 64, imin(4, MAXB) - 1, 2, 1, 0, 100, 0); begin repeat (q % 24) @(posedge clk_axi); #0.1; `SEUW(dut.u_cfg_mailbox_axi.reg_dst_data, bitm(b)) end join
          for (k = 0; k < rn; k = k + 1) if (rs[k] == 0) begin `CHK(rq[k][8 * ((4 * k) % BB) +: 32], word_at(64 + 4 * k), "OKAY data, configuration damaged at the start of a burst"); end
            else begin `CHK(rs[k], 2, "response, configuration damaged at the start of a burst"); `CHK(n_cs - c0, 0, "chip selects of a refused burst, configuration damaged at its start"); end
          alarm_is(1 << B_CFG, 1 << B_REQ, 0, "configuration damaged at the start of a burst"); /* a request that was already on its way is sent with a wrong code */ n_win[rs[0] == 0] = n_win[rs[0] == 0] + 1;
        end
        fresh; #(16.0 * (Tapb + Tser)); c0 = n_cs; b = (it * wc) / 4 + rnd(0, wc / 4 - 1); @(posedge clk_ser); #0.1; `SEUW(dut.u_ctrl_mailbox_serial.reg_dst_data, bitm(b)) #(8.0 * Tser); alarm_is(1 << B_CTL, 0, 0, "damaged control copy");
        cmd(8'h0B, 0, 1, 3, 0, 8, 4); #(60.0 * (Tser + Tapb + Taxi)); `CHK(n_cs - c0, 0, "chip selects, damaged control copy");
        for (q = 0; q < 34; q = q + 1) begin repeat (1000) @(posedge clk_apb); rd(A_CTRL, v); end
        wait_idle; rd(A_RAW, v); `CHK(v[3:0], R_FL, "command with a damaged control copy"); wr(A_RAW, 15);
        alarm_clear(0, "repaired control copy"); ind_read(R_DONE, "command after the refresh");
      end
      if (XSIZE != 0) begin `CHK(n_win[0] > 0, 1, "bursts refused in the window"); `CHK(n_win[1] > 0, 1, "bursts accepted before the damage"); end
    end
  endtask

  // ---------------------------------------------------------------- TEST-025 lockstep regions
  integer n_bit; reg seen;
  `define SWEEP(vec, w, clk, al, what) for (n_bit = 0; n_bit < (w); n_bit = n_bit + 1) begin @(posedge clk); #0.1; seu_v = vec; seu_v = seu_v ^ bitm(n_bit); force vec = seu_v; @(posedge clk); #0.1; release vec; \
    seen = 0; repeat (6) begin @(posedge clk); #0.1; if (al) seen = 1; end `CHK(seen, 1, {"compared output bit, ", what}); repeat (3) @(posedge clk); end
  // One flop fault while a command runs: alarm, fail-stop, pads released (the pad watch checks the time), stopped until reset.
  integer flop_n = 0, n_try; reg seen_f = 0, at_hold = 0, dbg = 0; initial dbg = $test$plusargs("DBG");
  // A flip that the design overwrites before it has an effect must leave the command correct; then another moment is tried.
  `define FLOP(sig, msk, what) begin flop_n = flop_n + 1; if (part < 0 || flop_n % 4 == part) begin seen_f = 0; for (n_try = 0; n_try < 12 && !seen_f; n_try = n_try + 1) begin \
    if (dbg) $display("FLOP %0d %0s %0t", flop_n, what, $time); fresh; wr(A_IOC, 32'h100); push(32'h1234_5678); push(rnd32(0)); \
    if (flop_n % 3 == 0) cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4 * imin(DEPTH, 8)); else cmd(8'h02, 0, 0, 3, 32'h100, 0, 8); if (cs_any) @(negedge cs_any); #(rnd(4, 150) * Tser + 0.3); \
    if (at_hold) begin wait (`ENG.reg_fsm_ctrl_current_state == 7); #0.1; end `SEU(sig, msk) \
    n_bit = 0; while (dut.w_fail_serial !== 1'b1 && dut.w_qspi_sts_busy && n_bit < 6000) begin @(posedge clk_ser); n_bit = n_bit + 1; end repeat (40) @(posedge clk_ser); seen_f = (dut.w_fail_serial === 1'b1); \
    if (!seen_f) begin finish_op(R_DONE, {what, ": command after a flip without effect"}); `CHK(alarm_p, 0, {what, ": alarm after a flip without effect"}); end end \
    `CHK(seen_f, 1, {what, ": fail-stop reached"}); alarm_is(1 << B_DSER, 18'h1000F, 1, what); stopped(what, 1 << B_DSER); end end   // main logic and copy may stay different until the reset
  // A burst with a broken main or copy: only the reaction is checked, the bus of the broken logic is not.
  `define AFLOP(sig, msk, what) begin flop_n = flop_n + 1; if (part < 0 || flop_n % 4 == part) begin if (dbg) $display("AFLOP %0d %0s %0t", flop_n, what, $time); fresh; @(posedge clk_axi); #0.1; araddr = XBASE + 256; arlen = MAXB - 1; arsize = 2; arburst = 1; arlock = 0; arvalid = 1; \
    @(posedge clk_axi); while (arready !== 1'b1) @(posedge clk_axi); #0.1; arvalid = 0; rready = 1; if (cs_any) @(negedge cs_any); #(rnd(200, 300) * Tser + 0.3); \
    @(posedge clk_axi); #0.1; `SEU(sig, msk) n_bit = 0; while (dut.w_fail_axi !== 1'b1 && n_bit < 60000) begin @(posedge clk_axi); n_bit = n_bit + 1; end repeat (300) @(posedge clk_axi); #0.1; rready = 0; `CHK(dut.w_fail_axi, 1, {what, ": fail-stop"}); `CHK(dut.w_fail_serial, 1, {what, ": fail-stop of the serial side"}); \
    alarm_is(1 << B_DAXI, 1 << B_XIP, 1, what); `CHK(pad_off, 1, {what, ": pads"}); sva1.n_err = n_axi; sva23.n_err = n_pad; fresh; xip_all(0, {what, ": XIP read after reset"}); ind_read(R_DONE, {what, ": command after reset"}); end end
  // A flop that stays wrong: the engine cannot release the pads itself, only the pad gate does.
  `define STUCK(sig, val, what) begin fresh; push(rnd32(0)); push(rnd32(0)); cmd(8'h02, 0, 0, 3, 32'h100, 0, 8); if (cs_any) @(negedge cs_any); #(rnd(4, 150) * Tser + 0.3); force sig = val; \
    n_bit = 0; while (dut.w_fail_serial !== 1'b1 && n_bit < 6000) begin @(posedge clk_ser); n_bit = n_bit + 1; end repeat (40) @(posedge clk_ser); \
    `CHK(dut.w_fail_serial, 1, {what, ": fail-stop reached"}); `CHK(&cs_n, 1, {what, ": chip select"}); `CHK(io_oe, 0, {what, ": drivers"}); alarm_is(1 << B_DSER, 18'h1000F, 1, what); release sig; repeat (4) @(posedge clk_ser); stopped(what, 1 << B_DSER); end
`ifdef SAFE2
  integer n_lv0, n_dm0, n_dm1; reg thr_full = 0;
  // One flop fault of the APB logic while a command runs, a DMA request waits and an interrupt is injected.
  `define DFLOP(sig, msk, what) begin flop_n = flop_n + 1; if (part < 0 || flop_n % 4 == part) begin if (dbg) $display("DFLOP %0d %0s %0t", flop_n, what, $time); fresh; n_lv0 = n_lv; n_dm0 = sva4t.n_err; n_dm1 = sva4r.n_err; wr(A_THR, 32'h0001_0000 | (thr_full ? DEPTH : DEPTH - 1)); wr(A_INJ, 15); wr(A_IOC, 32'h100); push(rnd32(0)); \
    cmd(8'h02, 0, 0, 3, 32'h100, 0, 8); if (cs_any) @(negedge cs_any); wr(A_DMA, 1); while (dma_tx_req !== 1'b1) @(posedge clk_apb); ack_with = 1; push(rnd32(0)); while (dma_tx_req === 1'b1) @(posedge clk_apb); repeat (rnd(1, 3)) @(posedge clk_apb); #0.1; `SEU(sig, msk) \
    n_bit = 0; while (dut.w_fail_apb !== 1'b1 && n_bit < 3000) begin @(posedge clk_apb); n_bit = n_bit + 1; end repeat (40) @(posedge clk_ser); `CHK(dut.w_fail_apb, 1, {what, ": fail-stop"}); `CHK(dut.w_fail_serial, 1, {what, ": fail-stop of the serial side"}); `CHK(pad_off, 1, {what, ": pads"}); \
    alarm_is(1 << B_DAPB, 0, 1, what); `CHK({dma_tx_req, dma_rx_req}, 0, {what, ": DMA requests"}); n_lv = n_lv0; sva4t.n_err = n_dm0; sva4r.n_err = n_dm1; stopped(what, 1 << B_DAPB); n_lv = n_lv0; sva4t.n_err = n_dm0; sva4r.n_err = n_dm1; end end
`endif
  task test_025; begin
`ifdef SAFE2
    if (part < 0 || part == 3) begin
      fresh; #(40.0 * Tapb); `SWEEP(`D.u_dcls_apb.u_dcls_cmp.i_main_out, $bits(`D.u_dcls_apb.u_dcls_cmp.i_main_out), clk_apb, `D.u_dcls_apb.o_alarm, "APB region")
      `CHK(dut.w_fail_apb, 1, "fail-stop from the APB region"); alarm_is(1 << B_DAPB, 0, 1, "APB region outputs"); stopped("APB region outputs");
    end
    `DFLOP(dut.u_indirect.reg_busy_apb, 1, "busy flag of the command")
    `DFLOP(`D.u_dcls_apb.u_indirect.reg_busy_apb, 1, "busy flag of the command, copy")
    `DFLOP(dut.u_indirect.reg_cmd_pending, 1, "pending flag of the command")
    `DFLOP(dut.u_sts_irq.reg_irq_inj_d, 4, "injection edge flop")
    `DFLOP(`D.u_dcls_apb.u_sts_irq.reg_irq_inj_d, 1, "injection edge flop of the copy")
    `DFLOP(dut.u_sts_irq.reg_tgt_err_tgl_apb_d, 1, "target error toggle")
    `DFLOP(dut.u_fifo_level.reg_tx_wr_bin, 1, "FIFO write count")
    `DFLOP(`D.u_dcls_apb.u_fifo_level.reg_tx_lvl, 1, "TX level of the copy")
    `DFLOP(dut.u_fifo_level.reg_rx_cond, 1, "RX condition")
    `DFLOP(dut.u_dma_tx_req.reg_req, 1, "DMA TX request")
    // The count matters only while the level asks for a request. With this threshold it always does;
    // else a FIFO of two words is full after the second word and hides the fault.
    thr_full = 1;
    `DFLOP(dut.u_dma_tx_req.reg_settle_left, 1, "settling count of the DMA TX request")
    thr_full = 0;
    `DFLOP(dut.u_dma_rx_req.reg_req, 1, "DMA RX request")
    `DFLOP(`D.u_dcls_apb.u_dma_tx_req.reg_req, 1, "DMA TX request of the copy")
`endif
    if (part < 0 || part == 2) begin
      `STUCK(`ENG.reg_cs_n, ~(1 << cs_idx), "chip-select flop stuck")
      `STUCK(`ENG.reg_oe, 4'hF, "output-enable flops stuck")
    end
    if (part <= 0) begin
      fresh; #(40.0 * Tser); `SWEEP(`G.u_dcls_serial.u_dcls_cmp.i_main_out, $bits(`G.u_dcls_serial.u_dcls_cmp.i_main_out), clk_ser, `G.u_dcls_serial.o_alarm, "serial region")
      `CHK(dut.w_fail_serial, 1, "fail-stop from the serial region"); alarm_is(1 << B_DSER, 0, 1, "serial region outputs"); stopped("serial region outputs");
    end
    if (part < 0 || part == 1) begin
      fresh; #(40.0 * Taxi); `SWEEP(`G.u_dcls_axi.u_dcls_cmp.i_main_out, $bits(`G.u_dcls_axi.u_dcls_cmp.i_main_out), clk_axi, `G.u_dcls_axi.o_alarm, "AXI region")
      alarm_is(1 << B_DAXI, 0, 1, "AXI region outputs"); stopped("AXI region outputs");
    end
    `FLOP(`ENG.reg_cs_n, 1 << cs_idx, "chip-select flop")
    `FLOP(`ENC.reg_cs_n, 1 << cs_idx, "chip-select flop of the copy")
    `FLOP(`ENG.reg_serial_phase, 1, "phase flag")
    `FLOP(`ENC.reg_bits_left, 1, "bit counter of the copy")
    `FLOP(`ENG.reg_sclk, 1, "SCLK flop")
    `FLOP(`ENG.reg_oe, 4'hF, "output-enable flops")
    `FLOP(`ENC.reg_oe, 1, "output-enable flop of the copy")
    `FLOP(`ENG.reg_div_left, 1, "clock divider")
    `FLOP(`ENC.reg_units_left, 2, "unit counter of the copy")
    `FLOP(`ENG.reg_busy, 1, "busy flag")
    at_hold = 1; `FLOP(`ENG.reg_rx_not_started, 1, "flag of the delayed data phase, in HOLD") at_hold = 0;   // in earlier states the design clears it
    `FLOP(`ENG.reg_in_data, 1, "data phase flag")
    `FLOP(`ENG.reg_phase_complete, 1, "end flag of a phase")
    begin : states integer j; for (j = 0; j < 12; j = j + 1) `FLOP(`ENG.reg_fsm_ctrl_current_state, 1 << (j % 4), "engine state") end
    if (XSIZE != 0) begin
      `AFLOP(dut.u_axi_xip.reg_rd_active, 1, "burst flag")
      `AFLOP(dut.u_xip_rsp_pack.reg_beats_left, 1, "beat counter")
      `AFLOP(dut.u_xip_rsp_pack.reg_beat_size, 1, "beat size")
      `AFLOP(`G.u_dcls_axi.u_xip_rsp_pack.reg_beats_left, 2, "beat counter of the copy")
      `AFLOP(`G.u_dcls_axi.u_axi_xip.reg_rd_active, 1, "burst flag of the copy")
    end
  end endtask

  // ---------------------------------------------------------------- TEST-026 read capture faults
  task test_026;
    integer it, q, bad; reg [31:0] v; begin
      for (it = 0; it < 16; it = it + 1) begin
        // Indirect read: rx_err; the fault is in the first or in the second sampler.
        fresh; if (it % 4 > 1) wr(A_IOC, rnd(1, 15)); cmd(8'h0B, 0, 1, 3, 32'h100, 8, 16); if (cs_any) @(negedge cs_any); #((90 + rnd(0, 120)) * 2.0 * Tser);
        @(posedge clk_ser); #0.1; if (it % 2 == 0) `SEU(`G.u_capture_dup.u_rx_sampler_dup.reg_rx_acc, bitm(rnd(0, 7))) else `SEU(dut.u_rx_sampler.reg_rx_acc, bitm(rnd(0, 7)))
        wait_idle; #(12.0 * (Tapb + Tser)); rd(A_RAW, v); `CHK(v[2], 1, "rx_err after a capture fault"); wr(A_RAW, 15); alarm_is(1 << B_CAP, 0, 0, "capture fault"); alarm_clear(0, "capture fault");
        // XIP read: never wrong data with OKAY.
        if (XSIZE != 0) begin
          fresh; fork axi_rd(XBASE + 256, 7 % MAXB, 2, 1, 0, 100, 0); begin @(negedge cs_any); #((82 + rnd(0, 40)) * 2.0 * Tser); @(posedge clk_ser); #0.1; `SEU(dut.u_rx_sampler.reg_rx_acc, bitm(rnd(0, 7))) end join
          bad = 0; for (q = 0; q < rn; q = q + 1) if (rs[q] != 0) bad = 1; else begin `CHK(bad, 0, "OKAY after SLVERR"); `CHK(rq[q][8 * ((4 * q) % BB) +: 32], word_at(256 + 4 * q), "XIP data with OKAY"); end
          `CHK(bad, 1, "SLVERR after a capture fault"); alarm_is(1 << B_CAP, 0, 0, "XIP capture fault"); alarm_clear(0, "XIP capture fault"); xip_all(0, "XIP read after a capture fault"); ind_read(R_DONE, "command after a capture fault");
        end
      end
    end
  endtask

  // ---------------------------------------------------------------- TEST-027 watchdogs
  task test_027;
    integer it, lim, need, lima, q; realtime t0, t1; reg [31:0] v; begin
      // Longest legal read here: 40 SCLK cycles of command and 32 per word, 4 i_clk_serial cycles each; 25 % and 150 cycles more for the bus and the crossings.
      need = $rtoi((40 + 32 * imin(4, MAXB)) * 4 * 1.25 * Tser / Taxi) + 150;
      lima = $rtoi((40 + 32) * 4 * 1.25 * Tser / Tapb) + 150;
      for (it = 0; it < 3; it = it + 1) begin
        if (XSIZE != 0) begin
          fresh; lim = need * (it + 1) + rnd(0, 300); wr(A_WAXI, lim); #(12.0 * (Tapb + Taxi)); xip_all(0, "XIP read inside the limit");
          axi_rd(XBASE, 0, 2, 1, 0, 100, lim + 3000); `CHK(rs[0], 0, "a slow manager is not a timeout"); rd_chk(A_ALM, 0, "status after a slow manager");
          // A command that waits behind the burst still ends in its own limit.
          force `XRB.o_dst_valid = 0; t0 = $realtime; xip_all(2, "XIP read after the timeout"); t1 = $realtime;
          `CHK((t1 - t0) > lim * Taxi, 1, "XIP timeout not before the limit"); `CHK((t1 - t0) < (lim + 80) * Taxi + 20.0 * (Tapb + Tser), 1, "XIP timeout in time"); release `XRB.o_dst_valid;
          alarm_is(1 << B_WAXI, 0, 1, "XIP timeout"); stopped("XIP timeout");
        end
        fresh; lim = lima * (it + 1) + rnd(0, 300); wr(A_WAPB, lim); ind_read(R_DONE, "command inside the limit"); rd_chk(A_ALM, 0, "status inside the limit");
        force `CMB.o_dst_valid = 0; cmd(8'h0B, 0, 1, 3, 0, 8, 4); t0 = $realtime; wait_idle; t1 = $realtime;
        `CHK((t1 - t0) > (lim - 8) * Tapb, 1, "command timeout not before the limit"); `CHK((t1 - t0) < (lim + 80) * Tapb + 20.0 * (Taxi + Tser), 1, "command timeout in time"); rd(A_RAW, v); `CHK(v[3:0], R_FL, "causes after the timeout"); release `CMB.o_dst_valid;
        alarm_is(1 << B_WAPB, 0, 1, "command timeout"); stopped("command timeout");
        if (it == 0) begin                            // a limit above 65536 uses all three bytes of the counter
          fresh; lim = 65536 + rnd(1, 300); wr(A_WAPB, lim); q = idle_lim; idle_lim = 100000; t_lim = 80000.0 * Tapb; force `CMB.o_dst_valid = 0; cmd(8'h0B, 0, 1, 3, 0, 8, 4); t0 = $realtime; wait_idle; t1 = $realtime; idle_lim = q; rd(A_CTRL, v); t_lim = 200_000;
          `CHK((t1 - t0) > (lim - 8) * Tapb, 1, "long command timeout not before the limit"); `CHK((t1 - t0) < (lim + 80) * Tapb + 20.0 * (Taxi + Tser), 1, "long command timeout in time"); release `CMB.o_dst_valid; alarm_is(1 << B_WAPB, 0, 1, "long command timeout");
        end
        // Limit in the middle of a running command: the command ends early, CS rises, fl_err and no done.
        fresh; wr(A_WAPB, $rtoi((30.0 + 20.0 * it) * 4.0 * Tser / Tapb) + 20); cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4 * imin(DEPTH, 16)); wait_idle; rd(A_RAW, v); `CHK(v[3:0], R_FL, "causes of a command that is too long"); alarm_is(1 << B_WAPB, 0, 1, "long command"); stopped("long command");
        if (XSIZE != 0) begin                         // a command behind a burst whose RREADY stays low: APB watchdog, the burst ends with SLVERR or its held data
          fresh; wr(A_WAPB, 400); fork axi_rd(XBASE + 256, MAXB - 1, 2, 1, 0, 100, 4000 + $rtoi(900.0 * Tapb / Taxi)); begin #(30.0 * (Taxi + Tapb)); if (DEPTH + 3 < MAXB) begin cmd(8'h0B, 0, 1, 3, 0, 8, 4); wait_idle; rd(A_RAW, v); `CHK(v[3:0], R_FL, "command behind a stalled burst"); end end join
          if (DEPTH + 3 < MAXB) begin `CHK(rs[rn - 1], 2, "last beat of the stalled burst"); alarm_is(1 << B_WAPB, 0, 1, "stalled burst"); stopped("stalled burst"); end
        end
      end
    end
  endtask

  // ---------------------------------------------------------------- TEST-028 register faults
  `define R(f) dut.u_csr_qspi.reg_qspi_``f
  integer n_rb;
  `define FLIP(f) for (n_rb = 0; n_rb < $bits(`R(f)); n_rb = n_rb + 1) begin @(posedge clk_apb); #0.1; `SEU(`R(f), bitm(n_rb)) seen = 0; repeat (3) begin @(posedge clk_apb); #0.1; if (`G.u_csr_guard.o_alarm) seen = 1; end \
    `CHK(seen, 1, "flip of a register bit"); `SEU(`R(f), bitm(n_rb)) repeat (3) @(posedge clk_apb); #0.1; `CHK(`G.u_csr_guard.o_alarm, 0, "guard after the repair"); end
  task test_028;
    integer it; reg [7:0] seu2; begin
      for (it = 0; it < 2; it = it + 1) begin
        fresh; alarm_ok = 0; #1; wr(A_CTRL, rnd32(0) & ~32'h3); wr(A_CLKDIV, rnd32(0)); wr(A_FRAME, rnd32(0)); wr(A_XIP_CFG, rnd32(0) & ~32'h1); wr(A_XIP_MODE, rnd32(0)); wr(A_CMD, rnd32(0) & 32'hFF_FFFF); wr(A_ADDR, rnd32(0)); wr(A_LEN, rnd32(0)); wr(A_IEN, rnd32(0));
        wr(A_CS, rnd32(0)); wr(A_IOC, rnd32(0)); wr(A_THR, rnd32(0)); wr(A_WAXI, rnd32(0)); wr(A_WAPB, rnd32(0)); wr(A_INJ, rnd32(0)); wr(A_RAW, 15); #(40.0 * Tapb); rd_chk(A_ALM, 0, "status after legal writes"); alarm_ok = 1;
        `FLIP(ctrl_lsb_first) `FLIP(ctrl_cpha) `FLIP(ctrl_cpol) `FLIP(ctrl_role) `FLIP(ctrl_en) `FLIP(clkdiv_divisor) `FLIP(frame_word_len_m1) `FLIP(xip_cfg_dummy_cyc) `FLIP(xip_cfg_format) `FLIP(xip_cfg_addr_bytes) `FLIP(xip_cfg_opcode) `FLIP(xip_cfg_en)
        `FLIP(xip_mode_mode_count) `FLIP(xip_mode_mode_value) `FLIP(cmd_duplex) `FLIP(cmd_no_opcode) `FLIP(cmd_rd) `FLIP(cmd_dummy_cyc) `FLIP(cmd_addr_bytes) `FLIP(cmd_format) `FLIP(cmd_opcode) `FLIP(addr_addr) `FLIP(len_byte_count)
        `FLIP(irq_en_rx_lvl) `FLIP(irq_en_tx_lvl) `FLIP(irq_en_fl_err) `FLIP(irq_en_rx_err) `FLIP(irq_en_tx_err) `FLIP(irq_en_done) `FLIP(irq_inj_rx_lvl) `FLIP(irq_inj_tx_lvl) `FLIP(irq_inj_fl_err) `FLIP(irq_inj_rx_err) `FLIP(irq_inj_tx_err) `FLIP(irq_inj_done)
        `FLIP(cs_cfg_cs_high) `FLIP(cs_cfg_cs_hold) `FLIP(cs_cfg_cs_setup) `FLIP(cs_cfg_cs_sel) `FLIP(io_cfg_sclk_wait) `FLIP(io_cfg_rx_delay) `FLIP(fifo_thr_rx_thr) `FLIP(fifo_thr_tx_thr) `FLIP(dma_rx_en) `FLIP(dma_tx_en) `FLIP(wdt_axi_limit) `FLIP(wdt_apb_limit)
        alarm_is(1 << B_CSR, 0, 1, "register faults");
      end
`ifdef SAFE2
      // Two flips in one byte: the parity of value 1 does not see them, the inverted copy of value 2 does.
      for (it = 0; it < 12; it = it + 1) begin fresh; @(posedge clk_apb); #0.1; seu2 = (1 << rnd(0, 3)) | (1 << rnd(4, 7)); `SEU(`R(clkdiv_divisor), seu2) repeat (3) @(posedge clk_apb); #0.1; `SEU(`R(clkdiv_divisor), seu2) alarm_is(1 << B_CSR, 0, 1, "two flips in one byte"); end
`endif
      fresh; @(posedge clk_apb); #0.1; `SEU(`R(clkdiv_divisor), 4) alarm_is(1 << B_CSR, 0, 1, "register fault"); @(posedge clk_apb); #0.1; `SEU(`R(clkdiv_divisor), 4) stopped("register fault");
    end
  endtask

`ifdef SAFE2
  // ---------------------------------------------------------------- TEST-029 bus codes
  localparam integer AR_W = AW + IDW + 14;
  reg [31:0] snap [0:27]; integer n_cyc = 0, n_end = 0;
  integer n_late_csr = 0, n_late_bus = 0;
  // After a late change the access may have hit another register: then the register guard sees it as well and the IP is in fail-stop.
  task late_is(input string what); reg [31:0] x; begin #(16.0 * (Tapb + Taxi + Tser)); apb(0, A_ALM, 0, 0); x = last_rd; `CHK(x[B_BAPB], 1, {what, ": alarm bus_apb"}); `CHK(x[17:0] & ~((1 << B_BAPB) | (1 << B_CSR)), 0, {what, ": other alarm bits"}); `CHK(x[31], x[B_CSR], {what, ": fail_stop"});
    `CHK({alarm_p, alarm_n}, 2'b10, {what, ": alarm pins"}); n_late_csr = n_late_csr + x[B_CSR]; n_late_bus = n_late_bus + 1; end endtask
  task regs_save; integer q; for (q = 0; q < 28; q = q + 1) begin apb(0, q * 4, 0, 0); snap[q] = last_rd; end endtask
  // No register, level or status may have changed; the alarm register and the counters of the test are left out.
  task regs_same(input string what); integer q; for (q = 0; q < 28; q = q + 1) if (q * 4 != A_ALM) begin apb(0, q * 4, 0, 0); `CHK(last_rd, snap[q], what); end endtask
  // Two transfers without an idle cycle; the flips belong to the first one. bend: the bus differs from its code only from this ACCESS cycle on.
  task apb_two(input wr1, input [15:0] a1, input [31:0] d1, input wr2, input [15:0] a2, input [31:0] d2, input [19:0] fa, input [35:0] fw, input integer bend, output e1, output e2, output [31:0] r2); begin
    @(posedge clk_apb); #0.1; psel = 1; penable = 0; pwrite = wr1; paddr = a1; pwdata = d1; pstrb = wr1 ? 4'hF : 4'h0; pprot = rnd(0, 7); if (bend == 0) begin a_flip = fa; w_flip = fw; end
    @(posedge clk_apb); #0.1; penable = 1; n_cyc = 1; if (bend == 1) begin a_flip = fa; w_flip = fw; end
    @(posedge clk_apb); while (pready !== 1'b1 && n_cyc < 50) begin #0.1; n_cyc = n_cyc + 1; if (bend == n_cyc) begin a_flip = fa; w_flip = fw; end @(posedge clk_apb); end e1 = pslverr; n_end = n_cyc;
    #0.1; penable = 0; pwrite = wr2; paddr = a2; pwdata = d2; pstrb = wr2 ? 4'hF : 4'h0; pprot = rnd(0, 7); a_flip = 0; w_flip = 0;
    @(posedge clk_apb); #0.1; penable = 1; n_cyc = 1; @(posedge clk_apb); while (pready !== 1'b1 && n_cyc < 50) begin n_cyc = n_cyc + 1; @(posedge clk_apb); end e2 = pslverr; r2 = prdata;
    `CHK(n_end < 50 && n_cyc < 50, 1, "both transfers end"); #0.1; psel = 0; penable = 0; pwrite = 0;
  end endtask
  task test_029;
    integer it, k, q, c0; reg e1, e2; reg [31:0] v, d; reg [19:0] fa; reg [35:0] fw; reg [15:0] a; begin
      // Wrong code on every kind of access: PSLVERR, no effect, one alarm; the next transfer follows at once and is right.
      fresh; push(32'h1111_1111); cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); finish_op(R_DONE, "read before the test"); wr(A_THR, 32'h0001_0001); #(20.0 * Tapb); regs_save;
      for (it = 0; it < 20 + 36 + 120; it = it + 1) begin
        fa = (it < 20) ? 20'd1 << it : (it < 56) ? 0 : $random(seed); fw = (it < 20) ? 0 : (it < 56) ? 36'd1 << (it - 20) : {$random(seed), $random(seed)}; if (it >= 56 && it % 3 == 0) fa = 0; if (it >= 56 && it % 3 == 1) fw = 0;
        case (it % 7) 0: a = A_TXF; 1: a = A_CMD; 2: a = A_CTRL; 3: a = A_CLKDIV; 4: a = A_DMA; 5: a = A_RAW; default: a = A_INJ; endcase
        d = (a == A_CMD) ? 32'h0190_000B | 32'h8000_0000 | rnd32(0) : rnd32(0); k = (it < 20 && rnd(0, 1));
        if (it % 5 == 4 && fw == 0) apb_two(0, A_RXF, 0, 0, A_CLKDIV, 0, fa, 0, 0, e1, e2, v);     // a read of the RX window: the word stays
        else apb_two(1, a, d, 0, A_CLKDIV, 0, fa, fw, 0, e1, e2, v);
        if (crc8(fa, 20) != 8'hFF || (fw != 0 && crc8(fw, 36) != 8'hFF)) begin
          `CHK(e1, 1, "PSLVERR with a wrong code"); `CHK(e2, 0, "PSLVERR of the next transfer"); `CHK(v, snap[1], "read data of the next transfer");
          alarm_is(1 << B_BAPB, 0, 0, "wrong APB code"); alarm_clear(0, "wrong APB code"); regs_same("register after a wrong code"); `CHK(cs_any, 1, "chip select after a wrong code");
        end else begin fresh; push(32'h1111_1111); cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); finish_op(R_DONE, "read"); wr(A_THR, 32'h0001_0001); #(20.0 * Tapb); regs_save; end   // a mask that is a code word is not visible
      end
      pop_chk(word_at(256), "RX word after all wrong codes");
      // The write code does not matter for a read, and every transfer has exactly one wait state more than the FIFO window alone.
      w_flip = 36'h1; rd_chk(A_CLKDIV, snap[1], "read with a wrong write code"); w_flip = 0; rd_chk(A_ALM, 0, "status after it"); apb_two(1, A_TXF, 1, 0, A_CLKDIV, 0, 0, 0, 99, e1, e2, v); `CHK(n_end, 2, "ACCESS cycles of a FIFO write"); `CHK(e1, 0, "FIFO write");
      // The bus changes in an ACCESS cycle: alarm, both transfers end, and the bus works afterwards.
      for (it = 0; it < 60; it = it + 1) begin
        fresh; fa = 20'd1 << rnd(0, 19); fw = 36'd1 << rnd(0, 35); if (it % 2) fa = 0; else fw = 0; apb_two(1, (it % 4 < 2) ? A_ADDR : A_TXF, rnd32(0), 0, A_FRAME, 0, fa, fw, 1, e1, e2, v);
        late_is("change of the bus"); if (n_late_csr == 0 || last_rd[B_CSR] == 0) begin `CHK(e2, 0, "PSLVERR after a change of the bus"); `CHK(v, 7, "read after a change of the bus"); alarm_clear(0, "change of the bus"); end
        else stopped("change of the bus", 1 << B_CSR); d = rnd32(0); wr(A_ADDR, d); rd_chk(A_ADDR, d, "write after a change of the bus"); ind_read(R_DONE, "command after a change of the bus");
      end
      // An upset of the held address in each ACCESS cycle: alarm, the transfer ends, the next ones are right.
      for (it = 0; it < 96; it = it + 1) begin
        fresh; k = it % 3; a = (it % 4 == 0) ? A_TXF : (it % 4 == 1) ? A_ADDR : A_CLKDIV;
        fork apb_two(it % 2, a, rnd32(0), 0, A_FRAME, 0, 0, 0, 99, e1, e2, v);
          begin @(posedge penable); repeat (k) @(posedge clk_apb); #0.2; seen = penable; `SEU(`D.u_bus_code_apb.reg_apb_paddr, 16'd1 << (it / 6)) end join
        if (seen) begin `CHK(e2, 0, "PSLVERR after a held address fault"); late_is("held address fault"); end
        alarm_ok = 1; wr(A_ALM, 32'h3FFFF); fresh; ind_read(R_DONE, "command after a reset");
      end
      // A bit of the held address that stays wrong: every transfer still ends and the alarm stays.
      for (it = 0; it < 16; it = it + 1) begin
        fresh; force `D.u_bus_code_apb.reg_apb_paddr = 16'd1 << it; for (q = 0; q < 6; q = q + 1) begin apb_two(q % 2, 16'h4 * q, rnd32(0) & ~32'h3, 0, A_TXF - 4 * q, 0, 0, 0, 99, e1, e2, v); end
        release `D.u_bus_code_apb.reg_apb_paddr; repeat (3) @(posedge clk_apb); rd(A_ALM, v); `CHK(v[B_BAPB], 1, "stuck address: alarm"); fresh;
      end
      // Read address: every bit, then random masks. SLVERR on every beat, no flash command, and the next burst is right.
      if (XSIZE != 0) for (it = 0; it < AR_W + 40; it = it + 1) begin
        if (it % 16 == 0) fresh; c0 = n_cs; ar_flip = (it < AR_W) ? {{(AR_W-1){1'b0}}, 1'b1} << it : {$random(seed), $random(seed), $random(seed)}; k = (crc8(ar_flip, AR_W) != 8'hFF);
        axi_rd(XBASE + 64, imin(4, MAXB) - 1, 2, 1, 0, 100, 0); ar_flip = 0;
        if (k) begin for (q = 0; q < rn; q = q + 1) `CHK(rs[q], 2, "RRESP with a wrong address code"); `CHK(rn, imin(4, MAXB), "beats with a wrong address code"); `CHK(n_cs - c0, 0, "chip selects with a wrong address code"); end
        xip_all(0, "burst after a wrong address code"); if (k) begin alarm_is(1 << B_BAXI, 0, 0, "wrong AXI code"); alarm_clear(0, "wrong AXI code"); end
      end
      `CHK(n_code > 200, 1, "read codes compared"); $display("  late changes %0d, of them with fail-stop %0d", n_late_bus, n_late_csr);
    end
  endtask

  // ---------------------------------------------------------------- TEST-030 pad monitor
  // One pad signal inverted for one cycle while a command runs. $deposit changes the output net itself and not its driver, so the engine and
  // its lockstep copy do not see the fault; a force would also change the driver, because Icarus joins the nets of a port. After the cycle the
  // net gets the value of its driver again, which may have changed in the meantime.
  `define PADF(net, w, pin, drv, what) begin for (it = 0; it < 3 * (w); it = it + 1) begin fresh; kind = rnd(0, 2); if (kind == 2 && XSIZE == 0) kind = 0; what_s = what; \
    fork begin case (kind) 0: begin push(rnd32(0)); push(rnd32(0)); cmd(8'h02, 0, 0, 3, 32'h100, 0, 8); wait_idle; end 1: begin cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4 * imin(DEPTH, 8)); wait_idle; end default: axi_rd(XBASE + 256, MAXB - 1, 2, 1, 0, 100, 0); endcase end \
      begin if (cs_any) @(negedge cs_any); #(rnd(4, 150) * Tser); @(posedge clk_ser); #0.1; pin_b = pin; seu_v = net; seu_v = seu_v ^ bitm(it % (w)); $deposit(net, seu_v[(w)-1:0]); #0.1; `CHK((pin) !== pin_b, 1, {what_s, ": the pad changes"}); t0 = $realtime; @(posedge clk_ser); #0.1; if ((net) !== (drv)) begin $deposit(net, drv); end wait (dut.w_fail_serial === 1'b1 || $realtime - t0 > 40.0 * Tser); #0.1; lat = $realtime - t0; end join \
    `CHK(lat < 12.0 * Tser, 1, {what_s, ": pads released in time"}); alarm_is(1 << B_PAD, 0, 1, what_s); stopped(what_s); end end
  task test_030; integer it, kind; string what_s; realtime t0; real lat; reg [15:0] pin_b; begin
    `PADF(dut.o_clk_spi_ctrl, 1, sclk, dut.w_eng_sclk, "SCLK pad") `PADF(dut.o_spi_cs_ctrl_n, NCS, cs_n, dut.w_ctrl_cs_n, "chip-select pad") `PADF(dut.o_spi_io_o, 4, io_o, dut.w_ctrl_io_o, "data pad") `PADF(dut.o_spi_io_oe, 4, io_oe, dut.w_ctrl_io_oe, "output-enable pad")
    // The same at the output of the multiplexer, in front of the pad gate.
    `PADF(dut.w_mux_io_oe, 4, dut.w_mux_io_oe, dut.w_ctrl_io_oe, "output enable at the multiplexer")
  end endtask
`endif

  // ---------------------------------------------------------------- TEST-031 software injection
  task inject(input integer d); begin wr(A_KEY, 32'hA55C); wr(A_SEL, 1 << d); #(6.0 * (Tapb + Taxi + Tser)); end endtask   // the request takes some cycles of the clock of the checker to arrive
  task test_031;
    integer d, k; reg [31:0] v; reg e1, e2; begin
      for (d = 0; d < 18; d = d + 1) if (XSIZE != 0 || !(d == B_XIP || d == B_BAXI || d == B_REQ || d == B_WAXI)) begin
        fresh; #(40.0 * (Tapb + Tser)); alarm_ok = 0; #1;
        // Refused: no key, wrong key, two checkers, and a checker that the build does not have.
        wr(A_SEL, 1 << d); rd_chk(A_INJS, 2, "injection without the key"); wr(A_KEY, 32'hA55D); wr(A_SEL, 1 << d); rd_chk(A_INJS, 2, "injection with a wrong key"); wr(A_KEY, 32'hA55C); wr(A_SEL, (1 << d) | (1 << ((d + 1) % 18))); rd_chk(A_INJS, 2, "injection into two checkers");
        rd_chk(A_KEY, 0, "key after a request"); rd_chk(A_SEL, 0, "select after a request");
        if (!PRESENT[d]) begin inject(d); rd_chk(A_INJS, 2, "injection into a missing checker"); xip_all(0, "XIP read"); ind_read(R_DONE, "command"); rd_chk(A_ALM, 0, "status"); end
        else begin
          // Refused while a command runs.
          set_div(20); cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4 * imin(DEPTH, 8)); inject(d); rd_chk(A_INJS, 2, "injection while busy"); wait_idle; set_div(1); wr(A_RAW, 15); for (k = 0; k < imin(DEPTH, 8); k = k + 1) apb(0, A_RXF, 0, 0); rd_chk(A_ALM, 0, "status after refused requests");
          alarm_ok = 1; inject(d); if (d != B_CFG && d != B_CTL && d != B_DSER && d != B_DAXI && d != B_CSR && d != B_DAPB && d != B_BAPB) rd_chk(A_INJS, 1, "armed");
          case (d)
            B_TX:   begin push(32'h0403_0201); cmd(8'h02, 0, 0, 3, 32'h40, 0, 4); wait_idle; rd(A_RAW, v); `CHK(v == 1 || v == 2, 1, "write with an injected FIFO error"); sva23.n_err = n_pad; wr(A_RAW, 15); end
            B_RX:   begin cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); finish_op(R_DONE, "read"); pop_chk(word_at(256), "the word is right after the alarm"); end
            B_XIP:  begin axi_rd(XBASE, 0, 2, 1, 0, 100, 0); `CHK(rs[0], 2, "injected XIP FIFO error"); end
            B_CMD:  ind_read(R_FL, "injected command error");
            B_REQ:  begin axi_rd(XBASE, 0, 2, 1, 0, 100, 0); `CHK(rs[0], 2, "injected request error"); end
            B_RSP:  begin cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); wait_idle; rd(A_RAW, v); `CHK(v[0], 0, "done with an injected completion error"); wr(A_RAW, 15); apb(0, A_RXF, 0, 0); end
            B_WAXI: xip_all(0, "data are right with an injected timeout");
            B_BAXI: begin axi_rd(XBASE, 0, 2, 1, 0, 100, 0); `CHK(rs[0], 2, "injected read address error"); end
`ifdef SAFE2
            B_BAPB: begin apb_two(1, A_ADDR, 32'h5A5A_5A5A, 0, A_FRAME, 0, 0, 0, 99, e1, e2, v); `CHK(e1, 1, "transfer with an injected code error"); `CHK(e2, 0, "the injection acts on one transfer only"); `CHK(v, 7, "read data of the next transfer"); end
`endif
            B_WAPB, B_CAP, B_PAD: ind_read(R_DONE, "data are right with an injected error");
            default: ;
          endcase
          alarm_is(1 << d, 0, 0, "injected error"); rd_chk(A_INJS, 0, "one shot"); alarm_clear(0, "injected error"); alarm_ok = 0; #1;
          // Everything works again and no second alarm comes.
          if (d == B_TX && v == 2) begin cmd(8'h02, 0, 0, 3, 32'h40, 0, 4); finish_op(R_DONE, "write after the injected error"); end
          for (k = 0; k < 2; k = k + 1) begin xip_all(0, "XIP read after the injected error"); ind_read(R_DONE, "command after the injected error"); end push(32'h1); cmd(8'h02, 0, 0, 3, 32'h40, 0, 4); finish_op(R_DONE, "write"); rd_chk(A_ALM, 0, "status at the end");
          // A second request cancels a pending one.
          if (d == B_RX || d == B_CAP || d == B_CMD) begin inject(d); rd_chk(A_INJS, 1, "armed again"); wr(A_KEY, 32'hA55C); wr(A_SEL, 1); rd_chk(A_INJS, 2, "cancelled"); #(8.0 * (Tapb + Tser)); ind_read(R_DONE, "command after a cancelled request"); rd_chk(A_ALM, 0, "status after a cancelled request"); end
        end
      end
    end
  endtask

  // ---------------------------------------------------------------- TEST-032 fail-stop in every wait and phase
  // The cause is a register fault (no watchdog runs in every wait) or the APB watchdog. The lockstep alarm must stay 0:
  // both copies take the fail-stop level in the same cycle.
  integer n_wt = 0, n_ph [0:15];
  task hard_stop; begin @(posedge clk_apb); #0.1; `SEU(`R(addr_addr), 32'h8000_0000) end endtask
  task test_032;
    integer it, kind, rdc, c, q, busy_f; reg [31:0] v; realtime tv; begin
      for (q = 0; q < 16; q = q + 1) n_ph[q] = 0;
      for (it = 0; it < ((light == 0) ? 240 : 64); it = it + 1) if (part < 0 || it % 4 == part) begin
        fresh; kind = (it / 4) % 5; rdc = (kind == 1) || (kind == 3 && rnd(0, 1)); set_mode((kind == 4) ? 3 * ((it / 2) % 2) : (it / 2) % 4, 0); /* a flash works in modes 0 and 3 */ wr(A_IOC, ((kind != 3 || rnd(0, 1)) ? 32'h100 : 0) | (it % 2 ? 15 : 0)); set_div(rnd(0, 3)); set_cs(rnd(0, NCS - 1), rnd(0, 3), rnd(0, 3), rnd(0, 3));
        case (kind)
          0: begin push(1); cmd(8'h02, 0, 0, 3, 32'h40, 0, 64); #(2000.0 * Tser); `CHK(cs_any, 0, "SCLK waits for a word"); n_wt = n_wt + 1; end   // no more words come
          1: begin cmd(8'h0B, 0, 1, 3, 32'h40, 8, 4 * DEPTH + 40); while (dut.w_ctrl_rx_full !== 1'b1 && dut.w_qspi_sts_busy) #(100.0 * Tser); #(1000.0 * Tser); `CHK(cs_any, 0, "SCLK waits for RX room"); n_wt = n_wt + 1; end
          2: begin c = imin(DEPTH, 4); for (q = 0; q < c; q = q + 1) push(rnd32(0)); cmd(8'h02, 0, 0, 3, 32'h40, 0, 4 * c + 8); #((rnd(0, 60) + 2) * 2.0 * (cur_div + 1) * Tser); end
          3: begin c = imin(DEPTH, 8); if (!rdc) for (q = 0; q < c; q = q + 1) push(rnd32(0)); cmd(rdc ? 8'hEB : 8'h38, 4, rdc, 3, 32'h40, rdc ? 6 : 0, 4 * c); #(rnd(1, 40) * 2.0 * (cur_div + 1) * Tser); end
          default: ;
        endcase
        if (it % 3 == 0) begin wr(A_THR, 32'h0001_0000); wr(A_DMA, 1); #(12.0 * Tapb); end
        if (kind == 4) begin                          // XIP burst with a full response queue, or in a random phase
          if (XSIZE != 0) begin c = rnd(0, 1); #(12.0 * (Tapb + Taxi + Tser)); /* the new configuration has to reach the AXI side before the burst */ busy_f = 0; tv = flash.t_v; if (it % 2) flash.t_v = 15.0 * Tser;   // the flash fits the RX sample delay
            fork
              axi_rd(XBASE + 256, MAXB - 1, 2, 1, 0, 100, c ? 5000 : 0);
              begin if (cs_any) @(negedge cs_any); if (c) #(3500.0 * Taxi); else #(rnd(2, 60) * 2.0 * (cur_div + 1) * Tser); busy_f = !cs_any; q = `ENG.reg_fsm_ctrl_current_state; n_ph[q] = n_ph[q] + 1; hard_stop; end
            join
            if (busy_f) `CHK(rs[rn - 1], 2, "last beat of a burst in fail-stop"); for (q = 0; q < rn; q = q + 1) if (rs[q] == 0) `CHK(rq[q][8 * ((4 * q) % BB) +: 32], word_at(256 + 4 * q), "OKAY beat of a burst in fail-stop"); flash.t_v = tv; end
          else hard_stop;
          alarm_is(1 << B_CSR, 0, 1, "fail-stop in a burst"); sva23.n_err = n_pad;
        end else begin
          if (it % 3 == 0) begin rd(A_LVL, v); if (v[15:0] == 0) `CHK(dma_tx_req, 1, "DMA request before the fail-stop"); end
          busy_f = !cs_any; q = `ENG.reg_fsm_ctrl_current_state; n_ph[q] = n_ph[q] + 1;
          if (kind < 2 && it % 8 < 4) begin wr(A_WAPB, 20); v = 1 << B_WAPB; end else begin hard_stop; v = 1 << B_CSR; end
          alarm_is(v, 0, 1, "fail-stop in a command"); wait_idle; rd(A_RAW, v); if (busy_f) `CHK(v[3:0], R_FL, "causes of a command that fail-stop ended"); sva23.n_err = n_pad;
        end
        #(200.0 * Tser); `CHK(`ENG.reg_fsm_ctrl_current_state, 0, "engine idle"); `CHK(dut.w_ctrl_busy_apb, 0, "engine not busy"); `CHK(`ENC.reg_fsm_ctrl_current_state, 0, "engine of the copy idle"); stopped("fail-stop", 1 << B_CSR);
      end
      $write("  engine states at the fault:"); for (q = 0; q < 12; q = q + 1) $write(" %0d:%0d", q, n_ph[q]); $display("  waits %0d", n_wt);
    end
  endtask
`endif
