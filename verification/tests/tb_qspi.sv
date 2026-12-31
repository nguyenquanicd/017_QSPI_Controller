`timescale 1ns/1ps
// Requirement tests of the design specification, section 15.2: TEST-001..TEST-020 here, the safety tests in
// tb_qspi_safety.svh (TEST-021, and with SAFE defined TEST-023..028, 031 and 032, with SAFE2 also TEST-029 and 030).
//   +TEST=<n> +SEED=<n> +CLK=<0..3>; +PART=<0..3> runs one SPI mode of the long matrices of
//   TEST-001, 005, 006, 018, 019 and 020, or one section of TEST-017 (four parallel runs make the whole test); +LIGHT=1 samples a quarter of them; elaboration parameters select the DUT configuration.
// Expected values come from the specification and the register workbook, never from the RTL.
module tb_qspi #(
  parameter integer AW = 32, DW = 32, IDW = 1, MAXB = 16, NCS = 1, DEPTH = 16, ASIL = 0,
  parameter [31:0] XBASE = 32'h6000_0000, XSIZE = 32'h0002_0000
);
`include "tb_qspi_env.svh"
  integer part = -1, light = 0;
  function on(input integer mode); on = (part < 0) || (part == mode); endfunction
  integer pk_n = 0, pk_sel = 0;
  function pick_it(input integer dummy);             // LIGHT: one random case of every four, so no part is empty
    begin
      if (pk_n % 4 == 0) pk_sel = rnd(0, 3);
      pick_it = (light == 0) || (pk_n % 4 == pk_sel); pk_n = pk_n + 1;
    end
  endfunction
  integer test_id = 1, i, j, k, m, n, f, l, w, c0, busy_seen, v0; reg [31:0] v, a, e; reg [7:0] op;

  // Program n random bytes at a with opcode/format, poll, update the reference image, compare.
  task program_check(input [7:0] opc, input integer fmt, input integer ab, input [31:0] ad, input integer cnt);
    integer q; begin
      for (q = 0; q < cnt + 3; q = q + 1) pb[q] = rnd32(0);
      flash_wren; set_div(imax(cur_div, (cnt > 4 * DEPTH) ? stream_div(dlanes(fmt)) : 0));
      write_cmd(opc, fmt, ab, ad, cnt); finish_op(R_DONE, "page program"); flash_wait(busy_seen);
      for (q = 0; q < cnt; q = q + 1) refm[ad + q] = refm[ad + q] & pb[q];
      for (q = -4; q < cnt + 4; q = q + 1) if (ad + q >= 0 && ad + q < FLASH_SZ) `CHK(flash.mem[ad + q], refm[ad + q], "flash byte after program");
    end
  endtask
  function integer imax(input integer x, input integer y); imax = (x > y) ? x : y; endfunction

  // ---------------------------------------------------------------- TEST-001 XIP reads
  task run_xip_profile(input [7:0] opc, input integer fmt, input integer ab, input integer dum, input integer mc, input integer cnt);
    reg [7:0] mv; begin
      mv = rnd32(0); set_xip(1, opc, fmt, ab, dum, mc, mv); c0 = n_cs;
      for (i = 0; i < cnt; i = i + 1) begin
        case (i % 4) 0: xip_flash_read(100, 0); 1: xip_flash_read(50, 0); 2: xip_flash_read(10, 0);
          default: xip_flash_read(100, (i == 3) ? 3000 : 60); endcase
        if (mc == 8) `CHK(flash.mode_bits, mv, "mode bits seen by the flash");
      end
      `CHK(n_cs - c0, cnt, "one flash command per burst");
    end
  endtask
  task test_001;
    begin
      for (m = 0; m < 4; m = m + 3) if (on(m)) begin
        set_mode(m, 0); set_div(rnd(1, 3)); set_cs(rnd(0, NCS - 1), rnd(0, 3), rnd(0, 3), rnd(0, 8));
        run_xip_profile(8'h03, 0, 0, 0, 0, 6);  run_xip_profile(8'h0B, 0, 0, 8, 0, 6);
        run_xip_profile(8'h3B, 1, 0, 8, 0, 6);  run_xip_profile(8'hBB, 2, 0, 0, 8, 6);
        run_xip_profile(8'h6B, 3, 0, 8, 0, 6);  run_xip_profile(8'hEB, 4, 0, 4, 8, 6);
        run_xip_profile(8'h13, 0, 1, 0, 0, 3);  run_xip_profile(8'hEC, 4, 1, 4, 8, 3);
        set_qpi(1); run_xip_profile(8'hEB, 5, 0, 4, 8, 6); set_qpi(0);
      end
      if (on(1)) begin set_mode(0, 0); set_div(0); run_xip_profile(8'h6B, 3, 0, 8, 0, 8); end
      `CHK(flash.n_viol, 0, "flash protocol violations");
      // Every format, SPI mode and bit order against the generic device, with random mode bits.
      peer = 1;
      for (f = 0; f < 6; f = f + 1) for (m = 0; m < 4; m = m + 1) for (l = 0; l < 2; l = l + 1) if (on(m) && pick_it(0)) begin
        set_mode(m, l); set_div(rnd(0, 3)); m_qpi = (f == 5);
        for (j = 0; j < 4096; j = j + 1) if (j < 80) dev.tx[j] = rnd32(0) & 255;
        n = alanes(f) * rnd(0, 8 / alanes(f)); v0 = rnd32(0) & 255; w = rnd(0, 1); k = rnd(0, 12);
        dev.cfg_cpol = m_cpol; dev.cfg_cpha = m_cpha; dev.cfg_lsb = l; dev.cfg_rd = 1; dev.cfg_wl = 8;
        dev.cfg_lop = m_qpi ? 4 : 1; dev.cfg_lad = alanes(f); dev.cfg_lda = dlanes(f);
        dev.cfg_abits = w ? 32 : 24; dev.cfg_mbits = n; dev.cfg_dummy = k;
        op = 8'h40 + f * 8 + m * 2 + l; set_xip(1, op, f, w, k, n, v0);
        pick(a, i, j); axi_rd(XBASE + a, i, j, 1, 0, rnd(20, 100), 0);
        for (v = 0; v < rn; v = v + 1) begin
          `CHK(rs[v], 0, "RRESP, generic device");
          for (e = 0; e < (1 << j); e = e + 1) `CHK(rq[v][8 * ((a + (v << j) + e) % BB) +: 8], dev.tx[(v << j) + e], "XIP byte, generic device");
        end
        `CHK(dev.got_op, op, "XIP opcode on the pins"); `CHK(dev.got_addr, a, "XIP address on the pins");
        if (n > 0) `CHK(dev.got_mode, v0 & ((1 << n) - 1), "XIP mode bits (low-order mode_count bits)");
        cv_xip[f * 8 + m * 2 + l] = cv_xip[f * 8 + m * 2 + l] + 1;
      end
      m_qpi = 0; peer = 0; rd_chk(A_RAW, 0, "IRQ_RAW after XIP reads");
    end
  endtask

  // ---------------------------------------------------------------- TEST-002 rejected XIP reads
  task xip_ok; begin set_xip(1, 8'h0B, 0, 0, 8, 0, 0); xip_flash_read(80, 0); end endtask
  task test_002;
    begin
      set_mode(0, 0); set_div(1);
      if (XSIZE == 0) begin                          // window removed at elaboration
        set_xip(1, 8'h0B, 0, 0, 8, 0, 0);
        for (i = 0; i < 6; i = i + 1) axi_err(XBASE + 4 * i, i, 2, 1, 0, E_XDIS);
        axi_err(0, 0, 2, 1, 0, E_XDIS);
      end else begin
        xip_ok;
        axi_err(XBASE, 3, 2, 0, 0, E_FIXED); axi_err(XBASE, 0, 2, 0, 0, E_FIXED); axi_err(XBASE + 32, 3, 2, 2, 0, E_WRAP);
        axi_err(XBASE, 3, 2, 3, 0, E_WRAP);  axi_err(XBASE, 1, 2, 1, 1, E_LOCK); xip_ok;
        for (i = 3; i < 8; i = i + 1) axi_err(XBASE, 1, i, 1, 0, E_SIZE);
        axi_err(XBASE + 1, 2, 1, 1, 0, E_MISH); for (i = 1; i < 4; i = i + 1) axi_err(XBASE + i, 0, 2, 1, 0, E_MISW); xip_ok;
        if (MAXB > 1) begin axi_err(XBASE + 4092, 1, 2, 1, 0, E_4K); axi_err(XBASE + 4095, 1, 0, 1, 0, E_4K);
          axi_err(XBASE + XSIZE - 4, 1, 2, 1, 0, E_STRAD); end
        axi_err(XBASE - 4, 0, 2, 1, 0, E_BELOW); axi_err(XBASE + XSIZE, 0, 2, 1, 0, E_ABOVE); axi_err(32'hFFFF_FFFC, 0, 2, 1, 0, E_ABOVE);
        axi_err(0, 0, 2, 1, 0, E_BELOW); if (AW > 32) axi_err({32'd1, XBASE}, 0, 2, 1, 0, E_ABOVE);
        axi_err(XBASE, MAXB, 0, 1, 0, E_LEN); axi_err(XBASE, 255, 0, 1, 0, E_LEN); xip_ok;
        axi_rd(XBASE + XSIZE - 4, 0, 2, 1, 0, 100, 0); `CHK(rs[0], 0, "last word of the window");
        for (i = 0; i < 4; i = i + 1) `CHK(rq[0][8 * (((XSIZE - 4) % BB) + i) +: 8], refm[XSIZE - 4 + i], "last word data");
        if (MAXB > 1) begin axi_rd(XBASE + 4088, 1, 2, 1, 0, 100, 0); `CHK(rs[1], 0, "burst ending at a 4 KiB boundary"); end
        set_xip(0, 8'h0B, 0, 0, 8, 0, 0); axi_err(XBASE, 2, 2, 1, 0, E_XDIS); xip_ok;
        set_xip(1, 8'h0B, 6, 0, 8, 0, 0); axi_err(XBASE, 2, 2, 1, 0, E_XFMT); set_xip(1, 8'h0B, 7, 0, 8, 0, 0); axi_err(XBASE, 0, 0, 1, 0, E_XFMT); xip_ok;
        set_xip(1, 8'h0B, 0, 2, 8, 0, 0); axi_err(XBASE, 2, 2, 1, 0, E_XAB);  set_xip(1, 8'h0B, 0, 3, 8, 0, 0); axi_err(XBASE, 0, 2, 1, 0, E_XAB); xip_ok;
        set_xip(1, 8'h0B, 0, 0, 8, 9, 0); axi_err(XBASE, 2, 2, 1, 0, E_XMODE); set_xip(1, 8'hBB, 2, 0, 0, 3, 0); axi_err(XBASE, 1, 2, 1, 0, E_XMODE);
        set_xip(1, 8'hEB, 4, 0, 4, 6, 0); axi_err(XBASE, 1, 2, 1, 0, E_XMODE); xip_ok;
        wr(A_CTRL, 0); #(12.0 * (Tapb + Taxi)); axi_err(XBASE, 2, 2, 1, 0, E_CDIS);
        wr(A_CTRL, 3); #(12.0 * (Tapb + Taxi)); axi_err(XBASE, 2, 2, 1, 0, E_XROLE);
        set_mode(0, 0); #(12.0 * (Tapb + Taxi)); xip_ok;
        h_cs_n = 0; #(12.0 * (Tapb + Taxi)); axi_err(XBASE, 2, 2, 1, 0, E_XTCS); h_cs_n = 1; #(12.0 * (Tapb + Taxi)); xip_ok;
        for (i = 0; i < 40; i = i + 1) begin         // random mix of legal and illegal bursts
          if (rnd(0, 1)) xip_flash_read(rnd(20, 100), 0);
          else case (rnd(0, 3)) 0: axi_err(XBASE + 4 * rnd(0, 99), rnd(0, 15), 2, 0, 0, E_FIXED); 1: axi_err(XBASE + 4 * rnd(0, 99) + rnd(1, 3), 0, 2, 1, 0, E_MISW);
            2: axi_err(XBASE + XSIZE + 4 * rnd(0, 99), rnd(0, MAXB - 1), 2, 1, 0, E_ABOVE); default: axi_err(XBASE + 4 * rnd(0, 99), rnd(0, 15), rnd(3, 7), 1, 0, E_SIZE); endcase
        end
        `CHK(flash.n_viol, 0, "flash protocol violations"); rd_chk(A_RAW, 0, "IRQ_RAW after rejected XIP reads");
      end
    end
  endtask

  // ---------------------------------------------------------------- TEST-003 flash program
  task test_003;
    begin
      wr(A_IEN, 32'hF); set_mode(0, 0); set_div(2); set_cs(rnd(0, NCS - 1), 2, 2, 4);
      // Without WREN the flash ignores the program; the IP still reports the serial command as done.
      pb[0] = 0; pb[1] = 0; pb[2] = 0; pb[3] = 0; write_cmd(8'h02, 0, 3, 32'h100, 4); finish_op(R_DONE, "program without WREN");
      `CHK(flash.n_noaccept, 1, "program ignored by the flash"); `CHK(flash.mem[32'h100], refm[32'h100], "byte after ignored program");
      program_check(8'h02, 0, 3, 32'h0000_1000, 256); program_check(8'h12, 0, 4, 32'h0001_2203, 5);
      program_check(8'hA2, 1, 3, 32'h0000_3010, 64);  program_check(8'hD2, 2, 3, 32'h0000_4001, 7);
      program_check(8'h32, 3, 3, 32'h0000_5000, 256); program_check(8'h38, 4, 3, 32'h0000_6004, 33);
      set_mode(3, 0); for (i = 0; i < 6; i = i + 1) begin a = rnd(0, FLASH_SZ / 256 - 1) * 256 + rnd(0, 200); program_check((i % 2) ? 8'h32 : 8'h02, (i % 2) ? 3 : 0, 3, a, rnd(1, 40)); end
      set_qpi(1); program_check(8'h02, 5, 3, 32'h0000_7000, 19); set_qpi(0);
      // Read back through both paths.
      set_div(stream_div(1)); read_cmd(8'h03, 0, 3, 32'h1000, 0, 256); finish_op(R_DONE, "read back");
      for (i = 0; i < 256; i = i + 1) `CHK(qb[i], refm[32'h1000 + i], "indirect read back");
      set_xip(1, 8'h0B, 0, 0, 8, 0, 0); axi_rd(XBASE + 32'h5000, MAXB - 1, 2, 1, 0, 100, 0);
      for (i = 0; i < 4 * MAXB; i = i + 1) `CHK(rq[i / 4][8 * ((32'h5000 + i) % BB) +: 8], refm[32'h5000 + i], "XIP read back");
      `CHK(flash.n_viol, 0, "flash protocol violations");
    end
  endtask

  // ---------------------------------------------------------------- TEST-004 flash erase
  task erase_check(input [7:0] opc, input integer fmt, input integer ab, input [31:0] ad, input integer sz);
    reg [31:0] b; begin
      flash_wren; cmd(opc, fmt, 0, ab, ad, 0, 0); finish_op(R_DONE, "erase command");
      `CHK(flash.wip, 1, "flash busy when the command is done"); flash_wait(busy_seen); `CHK(busy_seen > 0, 1, "status polling saw WIP");
      b = ad & ~(sz - 1); for (j = 0; j < sz; j = j + 1) refm[b + j] = 8'hFF;
      for (j = -8; j < sz + 8; j = j + 1) if (b + j < FLASH_SZ && $signed(b + j) >= 0) `CHK(flash.mem[b + j], refm[b + j], "flash byte after erase");
    end
  endtask
  task test_004;
    begin
      wr(A_IEN, R_DONE); set_mode(0, 0); set_div(1); set_cs(rnd(0, NCS - 1), 0, 0, 0);
      cmd(8'h20, 0, 0, 3, 32'h2000, 0, 0); finish_op(R_DONE, "erase without WREN"); `CHK(flash.n_noaccept, 1, "erase ignored by the flash");
      erase_check(8'h20, 0, 3, 32'h2abc, 4096); program_check(8'h02, 0, 3, 32'h2100, 32);
      for (i = 0; i < 32; i = i + 1) `CHK(flash.mem[32'h2100 + i], pb[i], "erased then programmed byte");
      erase_check(8'h21, 0, 4, 32'h0_8000, 4096); erase_check(8'hD8, 0, 3, 32'h1_2345, 65536);
      set_mode(3, 0); erase_check(8'h20, 0, 3, 32'h0, 4096); set_qpi(1); erase_check(8'h20, 5, 3, 32'h5000, 4096); set_qpi(0);
      `CHK(flash.n_erase, 5, "erases executed"); `CHK(flash.n_viol, 0, "flash protocol violations");
    end
  endtask

  // ---------------------------------------------------------------- TEST-005 / TEST-007 generic device
  // One indirect command: random payload, all pins checked by the device, the pad checker and timing.
  task dev_op(input integer mode, input integer lsb, input integer fmt, input integer wl, input rdn, input integer cnt, input integer ab, input integer dum);
    integer q, nw, bits; reg [31:0] ex; begin
      peer = 1; set_mode(mode, lsb); if (cur_wl != wl) set_wl(wl); m_qpi = (fmt == 5);
      dev.cfg_cpol = m_cpol; dev.cfg_cpha = m_cpha; dev.cfg_lsb = lsb; dev.cfg_rd = rdn; dev.cfg_wl = wl;
      dev.cfg_lop = m_qpi ? 4 : 1; dev.cfg_lad = alanes(fmt); dev.cfg_lda = dlanes(fmt);
      dev.cfg_abits = ab * 8; dev.cfg_mbits = 0; dev.cfg_dummy = dum;
      op = rnd32(0); a = rnd32(0); if (ab == 3) a = a & 32'hFF_FFFF;
      for (q = 0; q < cnt; q = q + 1) dev.tx[q] = rnd32(0) & wmask(wl);
      nw = (wl == 8) ? (cnt + 3) / 4 : cnt;
      if (!rdn) for (q = 0; q < nw; q = q + 1) begin h_tx[q] = rnd32(0); push(h_tx[q]); end
      cmd(op, fmt, rdn, ab, a, dum, cnt); finish_op(R_DONE, "serial command");
      `CHK(dev.got_op, op, "opcode on the pins"); if (ab != 0) `CHK(dev.got_addr, a, "address on the pins");
      bits = 8 / dev.cfg_lop + (ab * 8) / alanes(fmt) + dum + (cnt * wl) / dlanes(fmt);
      `CHK(dev.n_edges, bits, "SCLK cycles of the command");
      if (!rdn) begin
        `CHK(dev.n_units, cnt, "words received by the device");
        for (q = 0; q < cnt; q = q + 1) `CHK(dev.rx[q], (wl == 8) ? h_tx[q / 4][8 * (q % 4) +: 8] : h_tx[q] & wmask(wl), "transmitted word");
        rd(A_STS, v); `CHK(v[2], 1, "TX FIFO empty after the command");
      end else begin
        for (q = 0; q < nw; q = q + 1) begin
          if (wl == 8) begin ex = 0; for (bits = 0; bits < 4; bits = bits + 1) if (4 * q + bits < cnt) ex[8 * bits +: 8] = dev.tx[4 * q + bits]; end else ex = dev.tx[q];
          pop_chk(ex, "received word");
        end
        rd(A_STS, v); `CHK(v[4], 1, "RX FIFO empty after the reads");
      end
      if (errors > 0 && errors < 25) $display("    in: mode %0d lsb %0d fmt %0d wl %0d rd %0d cnt %0d ab %0d dummy %0d div %0d", mode, lsb, fmt, wl, rdn, cnt, ab, dum, cur_div);
    end
  endtask
  task rand_pins; begin set_div(rnd(0, 4)); set_cs(rnd(0, NCS - 1), rnd(0, 6), rnd(0, 6), rnd(0, 12)); end endtask
  task test_005;
    begin
      tm_on = 1; rand_pins;
      for (m = 0; m < 4; m = m + 1) for (l = 0; l < 2; l = l + 1) for (w = 4; w <= 32; w = w + 1) for (f = 0; f < 2; f = f + 1) if (on(m) && pick_it(0)) begin
        if (rnd(0, 3) == 0) rand_pins;
        dev_op(m, l, 0, w, f, rnd(1, imin((rnd(0, 3) == 0) ? 4 : 2, DEPTH)), 0, 0); k = m * 116 + l * 58 + (w - 4) * 2 + f; cv_ctrl[k] = cv_ctrl[k] + 1;
      end
      for (i = 0; i < ((part < 0) ? 60 : 15); i = i + 1) begin           // constrained random, addresses included
        rand_pins; f = rnd(0, 1); w = (i % 3 == 0) ? 8 : rnd(4, 32); j = 3 * rnd(0, 1);
        dev_op(rnd(0, 3), rnd(0, 1), 0, w, f, rnd(1, (w == 8) ? imin(16, 4 * DEPTH) : imin(8, DEPTH)), j, f ? rnd(0, 9) : 0);
      end
      dev_op(0, 0, 0, 8, 1, 0, 0, 0); `CHK(n_te, 0, "pin timing violations");
      // Illegal word lengths and an illegal chip select: fl_err, no pin activity.
      peer = 1; set_mode(0, 0); c0 = n_cs;
      for (i = 0; i < 4; i = i + 1) begin set_wl((i == 0) ? 1 : (i == 1) ? 3 : (i == 2) ? 33 : 64); cmd(8'h11, 0, 1, 0, 0, 0, 1); finish_op(R_FL, "illegal word length"); end
      set_wl(8); if (NCS < 16) begin wr(A_CS, NCS); cmd(8'h11, 0, 1, 0, 0, 0, 1); finish_op(R_FL, "illegal chip select"); wr(A_CS, 0); cs_idx = 0; end
      `CHK(n_cs - c0, 0, "chip selects of rejected commands");
    end
  endtask
  task test_007;
    begin
      tm_on = 1; rand_pins;
      for (f = 1; f < 6; f = f + 1) for (m = 0; m < 4; m = m + 1) for (l = 0; l < 2; l = l + 1) for (j = 0; j < 2; j = j + 1) begin
        rand_pins; k = rnd(0, 2);
        dev_op(m, l, f, 8, j, rnd(1, imin(16, 4 * DEPTH)), (k == 0) ? 0 : k + 2, j ? rnd(0, 10) : 0); k = (f - 1) * 16 + m * 4 + l * 2 + j; cv_fmt[k] = cv_fmt[k] + 1;
      end
      `CHK(n_te, 0, "pin timing violations"); tm_on = 0; m_qpi = 0; peer = 0; set_mode(0, 0); set_div(1); set_cs(0, 1, 1, 4);
      // The same formats against the flash, QPI entry and exit included (WF-009, WF-010).
      for (i = 0; i < 6; i = i + 1) begin
        a = rnd(0, FLASH_SZ - 64); n = rnd(1, imin(32, 4 * DEPTH)); if (i == 5) set_qpi(1);
        case (i) 0: read_cmd(8'h03, 0, 3, a, 0, n); 1: read_cmd(8'h3B, 1, 3, a, 8, n); 2: read_cmd(8'hBB, 2, 3, a, 4, n);
          3: read_cmd(8'h6B, 3, 3, a, 8, n); 4: read_cmd(8'hEB, 4, 3, a, 6, n); default: read_cmd(8'hEB, 5, 3, a, 6, n); endcase
        finish_op(R_DONE, "flash read"); for (j = 0; j < n; j = j + 1) `CHK(qb[j], refm[a + j], "flash byte, indirect read");
      end
      set_qpi(0); `CHK(flash.n_viol, 0, "flash protocol violations");
      // Multi-lane formats are byte-counted, and formats 6 and 7 are reserved.
      c0 = n_cs; set_wl(16); cmd(8'h6B, 3, 1, 3, 0, 8, 4); finish_op(R_FL, "word mode with four lanes"); set_wl(8);
      cmd(8'h6B, 6, 1, 3, 0, 8, 4); finish_op(R_FL, "format 6"); cmd(8'h6B, 7, 1, 3, 0, 8, 4); finish_op(R_FL, "format 7");
      wr(A_CMD, 32'h8000_0000 | (3 << 11) | 8'h6B); finish_op(R_FL, "address-byte code 3"); `CHK(n_cs - c0, 0, "chip selects of rejected commands");
    end
  endtask

  // ---------------------------------------------------------------- TEST-006 target role
  task tgt_op(input integer mode, input integer lsb, input integer wl, input integer cnt);
    integer q; reg [31:0] t [0:15]; begin
      tgt_setup(mode, lsb, wl); h_oe_bad = 0; h_half = 2.0 + rnd(0, 20) * 0.5;
      for (q = 0; q < cnt; q = q + 1) begin t[q] = rnd32(0); h_tx[q] = rnd32(0) & wmask(wl); end h_tx[cnt] = 0;
      wr(A_HEAD, t[0]); for (q = 1; q < cnt; q = q + 1) push(t[q]);
      rd_chk(A_HEAD, 1, "TX head full"); host_frame(cnt * wl);
      for (q = 0; q < cnt; q = q + 1) begin `CHK(h_rx[q] & wmask(wl), t[q] & wmask(wl), "word from the target"); pop_chk(h_tx[q], "word into the target"); end
      rd_chk(A_HEAD, 0, "TX head after the frame"); rd(A_STS, v); `CHK(v[4:1], 4'b1010, "target FIFOs empty after the frame"); `CHK(h_oe_bad, 0, "target lane enables");
      finish_op(R_DONE, "target frame");
      if (errors > 0 && errors < 25) $display("    in: target mode %0d lsb %0d wl %0d words %0d half %.1f", mode, lsb, wl, cnt, h_half);
    end
  endtask
  task test_006;
    begin
      for (m = 0; m < 4; m = m + 1) for (l = 0; l < 2; l = l + 1) for (w = 4; w <= 32; w = w + 1) if (on(m) && pick_it(0)) begin
        tgt_op(m, l, w, rnd(1, imin(4, DEPTH))); k = m * 58 + l * 29 + w - 4; cv_tgt[k] = cv_tgt[k] + 1; end
      for (i = 0; i < ((part < 0) ? 40 : 10); i = i + 1) tgt_op(rnd(0, 3), rnd(0, 1), rnd(4, 32), rnd(1, imin(8, DEPTH)));
      // Partial last word and TX underflow (WF-007).
      tgt_setup(0, 0, 8); wr(A_HEAD, 32'h3C); h_tx[0] = 32'hA5; h_tx[1] = 32'hF0; h_rx[1] = 0; host_frame(12); hit(E_TPART); hit(E_TUND);
      `CHK(h_rx[0] & 255, 32'h3C, "head word"); `CHK((h_rx[1] >> 4) & 15, 15, "underflow sends ones"); pop_chk(32'hA5, "complete word"); finish_op(R_DONE | R_TX | R_RX, "partial frame");
      apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "partial word not stored"); to_ctrl;
    end
  endtask

  // ---------------------------------------------------------------- TEST-008 roles
  task test_008;
    begin
      set_div(20); set_mode(0, 0); set_xip(XSIZE != 0, 8'h0B, 0, 0, 8, 0, 0);
      // Controller busy: the role write is refused, other fields apply, fl_err is set.
      cmd(8'h03, 0, 1, 3, 32'h40, 0, 8); wr(A_CTRL, 32'h13); hit(E_VETO); rd_chk(A_CTRL, 32'h11, "CTRL after a role write while busy");
      finish_op(R_DONE | R_FL, "role write while busy"); for (i = 0; i < 2; i = i + 1) pop_chk({refm[32'h43 + 4 * i], refm[32'h42 + 4 * i], refm[32'h41 + 4 * i], refm[32'h40 + 4 * i]}, "read data of the running command");
      // An XIP burst also locks the role.
      if (XSIZE != 0) begin set_mode(0, 0); #(20.0 * (Tapb + Taxi)); fork axi_rd(XBASE + 32'h80, (MAXB >= 4) ? 3 : 0, 2, 1, 0, 100, 0); begin #(20.0 * (Tapb + Taxi) + 60.0 * Tser); wr(A_CTRL, 3); rd_chk(A_CTRL, 1, "CTRL after a role write during XIP"); end join
        `CHK(rs[rn - 1], 0, "XIP burst during the role write"); finish_op(R_FL, "role write during XIP"); end
      // Idle: the role changes; target mode answers only its own chip select.
      wait_idle; c0 = n_cs; tgt_op(0, 0, 8, 2);
      h_cs_n = 0; #(10.0 * Tapb); wr(A_CTRL, 1); rd_chk(A_CTRL, 3, "CTRL after a role write with target CS active"); hit(E_VETO);
      apb(1, A_HEAD, 5, 4'hF); `CHK(last_err, 1, "head write with CS active"); hit(E_HCS); h_cs_n = 1; #(12.0 * Tapb); finish_op(R_DONE | R_FL, "role write in a frame");
      // Controller requests in target role: refused, no controller traffic.
      cmd(8'h03, 0, 1, 3, 0, 0, 4); rd(A_CMD, v); `CHK(v[31], 0, "CMD.start cleared"); finish_op(R_FL, "start in target role");
      if (XSIZE != 0) axi_err(XBASE, 1, 2, 1, 0, E_XROLE); `CHK(n_cs - c0, 0, "controller chip selects in target role"); to_ctrl;
      // Controller role: an external frame has no effect and drives nothing.
      set_mode(0, 0); set_div(1); host_on = 1; h_wl = 8; h_cpol = 0; h_cpha = 0; h_tx[0] = 8'h77; h_cs_n = 0; #(10.0 * Tapb); `CHK(io_oe, 0, "pads in controller role with target CS low");
      for (i = 0; i < 8; i = i + 1) begin h_sclk = 1; #10; h_sclk = 0; #10; end
      cmd(8'h03, 0, 1, 3, 0, 0, 4); finish_op(R_FL, "start while target CS is active"); h_cs_n = 1; #(12.0 * Tapb); host_on = 0;
      rd(A_STS, v); `CHK(v[4], 1, "RX FIFO after an external frame in controller role"); rd_chk(A_RAW, 0, "events of an external frame in controller role");
      apb(1, A_HEAD, 5, 4'hF); `CHK(last_err, 1, "head write in controller role"); hit(E_HROLE);
      for (i = 0; i < 12; i = i + 1) begin           // alternate roles with traffic in each
        tgt_op(rnd(0, 3), rnd(0, 1), rnd(4, 32), 1); to_ctrl; set_mode(0, 0); set_div(1); a = rnd(0, FLASH_SZ - 9); read_cmd(8'h03, 0, 3, a, 0, 5); finish_op(R_DONE, "read after a role change");
        for (j = 0; j < 5; j = j + 1) `CHK(qb[j], refm[a + j], "flash byte after a role change"); end
    end
  endtask

  // ---------------------------------------------------------------- TEST-009 APB
  // Masks from the CSR workbook. Entries 15 to 18 are the registers at 0x60 to 0x6C.
  // qspi_fifo_lvl (17) is read-only.
  function [31:0] ra9(input integer k); ra9 = (k < 15) ? 4 * k : 32'h60 + 4 * (k - 15); endfunction
  reg [31:0] rm [0:18], mk [0:18];
  task test_009;
    begin
      for (i = 0; i < 19; i = i + 1) begin rm[i] = 0; mk[i] = 0; end
      rm[1] = 32'hFFFF; rm[2] = 7; rm[3] = 32'h300; rm[8] = 32'h14; rm[14] = 32'h5153_0101; rm[9] = 32'h10; raw_all = 1;   // TX FIFO empty: tx_lvl is 1
      mk[0] = 32'h1F; mk[1] = 32'hFFFF; mk[2] = 32'h3F; mk[3] = 32'h1FFF_FF01; mk[4] = 32'h1FFF; mk[5] = 32'hFF_FFFF; mk[6] = 32'hFFFF_FFFF;
      mk[7] = 32'hFFFF; mk[10] = 32'h3F; mk[13] = 32'h0FFF_FFFF;
      mk[15] = 32'h10F; mk[16] = 32'hFFFF_FFFF; mk[18] = 3;
      for (i = 0; i < 19; i = i + 1) rd_chk(ra9(i), rm[i], "register reset value");
      for (n = 0; n < 600; n = n + 1) begin
        i = rnd(0, 18); v = rnd32(0); if (i == 5) v[31] = 0; if (i == 11) i = 13;
        case (rnd(0, 7))
          0, 1, 2: begin wr(ra9(i), v); rm[i] = (rm[i] & ~mk[i]) | (v & mk[i]); rm[12] = rm[10] & 32'h10; rd_chk(ra9(i), rm[i], "register after a write"); end
          3: rd_chk(ra9(i), rm[i], "register");
          4: begin apb(1, ra9(i), v, rnd(0, 14)); `CHK(last_err, 1, "PSLVERR of a partial write"); hit(E_PSTRB); rd_chk(ra9(i), rm[i], "register after a partial write"); end
          5: begin apb(rnd(0, 1), ra9(i) + rnd(1, 3), v, 4'hF); `CHK(last_err, 1, "PSLVERR of a misaligned access"); hit(E_PMIS); rd_chk(ra9(i), rm[i], "register after a misaligned access"); end
          6: begin a = 4 * rnd(15, 1023); if (a >= 32'h60 && a <= 32'h6C) a = a + 32'h10; if (ASIL != 0 && a >= 32'h44 && a <= 32'h5C) a = a + 32'h40; wr(a, v); rd_chk(a, 0, "unmapped register"); hit(E_PUNM); end
          default: begin a = (rnd(0, 1) ? 32'h100C : 32'h2000) + 4 * rnd(0, 60); apb(rnd(0, 1), a, v, 4'hF); `CHK(last_err, 1, "PSLVERR outside the windows"); hit(E_POUT); end
        endcase
      end
      for (i = 0; i < 19; i = i + 1) rd_chk(ra9(i), rm[i], "register at the end"); rd_chk(A_RAW, 32'h10, "no event from CSR traffic"); raw_all = 0;
      for (i = 15; i < 19; i = i + 1) wr(ra9(i), 0);
      // Injection sets a cause once; W1C clears only the written bits; the pin follows enable.
      wr(A_CTRL, 0); wr(A_IEN, 0); wr(A_INJ, 32'hF); rd_chk(A_RAW, 32'hF, "raw after injection"); `CHK(irq, 0, "interrupt while disabled");
      for (i = 0; i < 4; i = i + 1) begin wr(A_IEN, 1 << i); rd_chk(A_ISTS, 1 << i, "status of one cause"); `CHK(irq, 1, "interrupt"); wr(A_RAW, 1 << i);
        rd_chk(A_RAW, 32'hF & ~((2 << i) - 1), "raw after W1C"); `CHK(irq, 0, "interrupt after W1C"); end
      // FIFO windows: wrong direction, partial strobe, misaligned.
      apb(0, A_TXF, 0, 0); `CHK(last_err, 1, "TX window read"); hit(E_TXRD); apb(1, A_RXF, 0, 4'hF); `CHK(last_err, 1, "RX window write"); hit(E_RXWR);
      apb(1, A_TXF, 1, 4'h7); `CHK(last_err, 1, "TX push with a partial strobe"); hit(E_TXSTRB); apb(1, A_TXF + 1, 1, 4'hF); `CHK(last_err, 1, "misaligned TX push");
      apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "RX pop when empty"); hit(E_RXEMPTYERR); rd_chk(A_STS, 32'h14, "status after refused FIFO accesses");
      // A malformed CTRL write must change nothing, also while the role is locked.
      set_wl(8); wr(A_CS, 0); set_mode(0, 0); set_div(30); cmd(8'h03, 0, 1, 3, 0, 0, 4); apb(1, A_CTRL, 32'h3, 4'h1); `CHK(last_err, 1, "PSLVERR of a partial CTRL write");
      finish_op(R_DONE, "partial CTRL write with a role change while busy"); rd_chk(A_CTRL, 1, "CTRL after a partial write"); rd(A_RXF, v);
    end
  endtask

  // ---------------------------------------------------------------- TEST-010 FIFO boundaries
  task test_010;
    begin
      peer = 1; set_mode(0, 0); set_div(1); dev.cfg_cpol = 0; dev.cfg_cpha = 0; dev.cfg_lsb = 0; dev.cfg_wl = 8; dev.cfg_lop = 1; dev.cfg_lda = 1; dev.cfg_abits = 0; dev.cfg_mbits = 0; dev.cfg_dummy = 0;
      for (n = 0; n < 3; n = n + 1) begin            // fill to full, refuse one more, send all
        dev.cfg_rd = 0; for (i = 0; i < 4 * DEPTH; i = i + 1) pb[i] = rnd32(0);
        for (i = 0; i < DEPTH; i = i + 1) begin rd(A_STS, v); `CHK(v[1], 0, "tx_full before the last word"); push({pb[4 * i + 3], pb[4 * i + 2], pb[4 * i + 1], pb[4 * i]}); end
        rd(A_STS, v); `CHK(v[2:1], 1, "tx_full after FIFO_DEPTH words"); hit(E_TXFULL); apb(1, A_TXF, 32'hDEAD_BEEF, 4'hF); `CHK(last_err, 1, "push when full"); hit(E_TXFULLERR);
        cmd(8'h02, 0, 0, 0, 0, 0, 4 * DEPTH); finish_op(R_DONE, "full FIFO write"); `CHK(dev.n_units, 4 * DEPTH, "bytes sent");
        for (i = 0; i < 4 * DEPTH; i = i + 1) `CHK(dev.rx[i], pb[i], "byte sent"); rd(A_STS, v); `CHK(v[2:1], 2, "tx_empty after the command");
        // RX: exactly full, then one word more overflows and the stored words survive.
        dev.cfg_rd = 1; for (i = 0; i < 4 * DEPTH + 8; i = i + 1) dev.tx[i] = rnd32(0) & 255;
        cmd(8'h03, 0, 1, 0, 0, 0, 4 * DEPTH + ((n == 2) ? 8 : 0)); finish_op((n == 2) ? R_RX : R_DONE, "RX FIFO filled"); rd(A_STS, v); `CHK(v[4:3], 1, "rx_full"); hit(E_RXFULL); if (n == 2) hit(E_RXOVF);
        for (i = 0; i < DEPTH; i = i + 1) pop_chk({dev.tx[4 * i + 3][7:0], dev.tx[4 * i + 2][7:0], dev.tx[4 * i + 1][7:0], dev.tx[4 * i][7:0]}, "word from a full RX FIFO");
        apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "pop when empty"); hit(E_RXEMPTYERR);
      end
      // TX underflow: the word present is sent, then the command aborts without done.
      dev.cfg_rd = 0; push(32'h4433_2211); cmd(8'h02, 0, 0, 0, 0, 0, 12); finish_op(R_TX, "TX underflow"); `CHK(dev.n_units, 4, "bytes sent before the underflow"); `CHK(dev.left_bits, 0, "no extra bit"); hit(E_TXUND);
      push(32'h0000_00AA); cmd(8'h02, 0, 0, 0, 0, 0, 1); finish_op(R_DONE, "command after an underflow"); `CHK(dev.rx[0], 8'hAA, "byte after an underflow");
      // Streams longer than the FIFO, fed and drained while the engine runs.
      set_div(stream_div(1));
      for (n = 0; n < 4; n = n + 1) begin
        k = 4 * DEPTH + rnd(1, 120); for (i = 0; i < k + 4; i = i + 1) begin pb[i] = rnd32(0); dev.tx[i] = rnd32(0) & 255; end
        dev.cfg_rd = 0; write_cmd(8'h02, 0, 0, 0, k); finish_op(R_DONE, "long write"); `CHK(dev.n_units, k, "bytes of a long write"); for (i = 0; i < k; i = i + 1) `CHK(dev.rx[i], pb[i], "byte of a long write");
        dev.cfg_rd = 1; read_cmd(8'h03, 0, 0, 0, 0, k); finish_op(R_DONE, "long read"); for (i = 0; i < k; i = i + 1) `CHK(qb[i], dev.tx[i][7:0], "byte of a long read");
      end
      // Target FIFOs: tail full, head full.
      tgt_setup(0, 0, 8); for (i = 0; i < DEPTH; i = i + 1) push(i); apb(1, A_TXF, 0, 4'hF); `CHK(last_err, 1, "target push when full"); wr(A_HEAD, 32'h99); apb(1, A_HEAD, 1, 4'hF); `CHK(last_err, 1, "head push when full"); hit(E_HFULL);
      n = imin(DEPTH, 16); h_wl = 8; for (i = 0; i <= n; i = i + 1) h_tx[i] = i ^ 8'h5C; host_frame(8 * n); for (i = 0; i < n; i = i + 1) begin `CHK(h_rx[i] & 255, (i == 0) ? 32'h99 : i - 1, "target stream"); pop_chk(i ^ 8'h5C, "target RX stream"); end
      finish_op(R_DONE, "target stream"); to_ctrl;
      // Reset in the middle of a write and of a read: pins safe at once, state cleared, next command clean.
      for (n = 0; n < 6; n = n + 1) begin
        peer = 1; set_mode(0, 0); set_div(3); dev.cfg_rd = n % 2; if (!(n % 2)) for (i = 0; i < 2; i = i + 1) push(rnd32(0));
        cmd(n % 2 ? 8'h03 : 8'h02, 0, n % 2, 0, 0, 0, 8); #(Tser * rnd(30, 400)); hit(E_RSTMID);
        rst_n = 0; #0.5; `CHK(&cs_n, 1, "CS in reset"); `CHK(io_oe, 0, "lane enables in reset"); `CHK(sclk, 0, "SCLK in reset"); `CHK({rvalid, bvalid, irq}, 0, "AXI valid and interrupt in reset");
        do_reset; rd_chk(A_STS, 32'h14, "STS after reset"); rd_chk(A_CLKDIV, 32'hFFFF, "CLKDIV after reset"); rd_chk(A_RAW, 0, "raw after reset"); apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "RX FIFO empty after reset");
        cur_wl = 8; set_mode(0, 0); set_div(1); dev.cfg_rd = 0; push(32'h0403_0201 + n); cmd(8'h02, 0, 0, 0, 0, 0, 4); finish_op(R_DONE, "command after reset"); `CHK({dev.rx[3][7:0], dev.rx[2][7:0], dev.rx[1][7:0], dev.rx[0][7:0]}, 32'h0403_0201 + n, "data after reset");
      end
    end
  endtask

  // ---------------------------------------------------------------- TEST-011 arbitration
  reg ov_run = 0; integer g_x = 0, g_i = 0, g_streak = 0, g_max = 0; reg go;
  wire a_x = dut.u_serial_core.u_arb.i_xip_valid & dut.u_serial_core.u_arb.o_xip_ready, a_i = dut.u_serial_core.u_arb.i_indirect_valid & dut.u_serial_core.u_arb.o_indirect_ready;
  // Both requests in the same cycle: the source that was not served last wins (reset: XIP first).
  reg g_last = 0; real g_tx = 0, g_ti = 0, g_d = 0;
  always @(posedge dut.u_serial_core.u_arb.i_xip_valid) g_tx = $realtime;
  always @(posedge dut.u_serial_core.u_arb.i_indirect_valid) g_ti = $realtime;
  always @(posedge clk_ser) if (!rst_n) g_last = 0; else begin
    if (a_x && dut.u_serial_core.u_arb.i_indirect_valid) `CHK(g_last, 0, "round robin: XIP wins only after an indirect command");
    if (a_i && dut.u_serial_core.u_arb.i_xip_valid) `CHK(g_last, 1, "round robin: an indirect command wins only after XIP");
    if (a_x) g_last = 1; if (a_i) g_last = 0;
  end
  always @(posedge clk_ser) if (rst_n) begin
    if (a_x) begin g_x = g_x + 1; if (dut.u_serial_core.u_arb.i_indirect_valid) begin g_streak = g_streak + 1; hit(E_OVXIP); end if (g_streak > g_max) g_max = g_streak; end
    if (a_i) begin g_i = g_i + 1; g_streak = 0; if (dut.u_serial_core.u_arb.i_xip_valid) hit(E_OVIND); end
  end
  task test_011;
    integer x_n; begin
      set_mode(0, 0); set_div(0); set_cs(0, 0, 0, 0); set_xip(1, 8'h0B, 0, 0, 8, 0, 0); c0 = n_cs; x_n = 0; go = 1;
      fork
        while (go) begin xip_flash_read(rnd(30, 100), 0); x_n = x_n + 1; if (rnd(0, 3) == 0) #(Taxi * rnd(1, 300)); end
        begin
          for (n = 0; n < 60; n = n + 1) begin
            a = rnd(0, FLASH_SZ - 20); k = rnd(1, imin(12, 4 * DEPTH)); cmd(8'h03, 0, 1, 3, a, 0, k); finish_op(R_DONE, "indirect read during XIP");
            for (j = 0; j < (k + 3) / 4; j = j + 1) begin rd(A_RXF, v); for (i = 0; i < 4; i = i + 1) if (4 * j + i < k) `CHK(v[8 * i +: 8], refm[a + 4 * j + i], "indirect byte during XIP"); end
            if (rnd(0, 2) == 0) #(Tapb * rnd(1, 100));
          end
          go = 0;
        end
      join
      `CHK(n_cs - c0, x_n + 60, "one flash command per request"); `CHK(g_max <= 1, 1, "round robin: at most one XIP grant while a command waits"); `CHK(flash.n_viol, 0, "flash protocol violations");
      // A continuous XIP load: a waiting command is served next.
      for (n = 0; n < 12; n = n + 1) begin
        fork begin axi_rd(XBASE, 3, 2, 1, 0, 100, 0); axi_rd(XBASE + 64, 0, 2, 1, 0, 100, 0); end begin #(Taxi * 4 + Tser * rnd(1, 200)); cmd(8'h03, 0, 1, 3, 32'h20, 0, 4); end join
        finish_op(R_DONE, "command between bursts"); pop_chk({refm[32'h23], refm[32'h22], refm[32'h21], refm[32'h20]}, "data between bursts");
      end
      // Both requests reach the idle arbiter together; the start offset follows the measured difference.
      g_d = 0;
      for (n = 0; n < 48; n = n + 1) begin
        if (n % 2) axi_rd(XBASE, 0, 2, 1, 0, 100, 0); else begin cmd(8'h03, 0, 1, 3, 32'h20, 0, 4); finish_op(R_DONE, "command before the pair"); pop_chk({refm[32'h23], refm[32'h22], refm[32'h21], refm[32'h20]}, "data before the pair"); end
        wait_idle; #(20.0 * (Tapb + Taxi + Tser));
        fork begin if (g_d > 0) #(g_d); axi_rd(XBASE + 64, 0, 2, 1, 0, 100, 0); end begin if (g_d < 0) #(-g_d); cmd(8'h03, 0, 1, 3, 32'h20, 0, 4); end join
        `CHK(rs[0], 0, "XIP read of the pair"); finish_op(R_DONE, "command of the pair"); pop_chk({refm[32'h23], refm[32'h22], refm[32'h21], refm[32'h20]}, "data of the pair");
        g_d = g_d - (g_tx - g_ti) + rnd(0, 4) - 2.0;
      end
      // en = 0 while a request waits behind a running one: the running one ends normally, the waiting one is flushed (section 5.5).
      for (n = 0; n < 4; n = n + 1) begin
        set_mode(0, 0); set_div(20 + n); #(20.0 * (Tapb + Taxi)); wait_idle; c0 = n_cs; a = rnd(0, 64) * 4;
        if (n % 2 == 0) begin
          cmd(8'h03, 0, 1, 3, a, 0, 4); wait (!cs_n[0]);
          fork axi_rd(XBASE, imin(MAXB, 4) - 1, 2, 1, 0, 100, 0); begin #(40.0 * (Tapb + Taxi + Tser)); wr(A_CTRL, 0); end join
          for (i = 0; i < rn; i = i + 1) `CHK(rs[i], 2, "RRESP of a flushed XIP burst"); `CHK(rn, imin(MAXB, 4), "beats of a flushed XIP burst"); hit(E_FLXIP);
          finish_op(R_DONE, "running command with en = 0"); pop_chk({refm[a + 3], refm[a + 2], refm[a + 1], refm[a]}, "data of the running command with en = 0");
        end else begin
          fork axi_rd(XBASE + a, imin(MAXB, 4) - 1, 2, 1, 0, 100, 0); begin wait (!cs_n[0]); cmd(8'h03, 0, 1, 3, 0, 0, 4); #(40.0 * (Tapb + Taxi + Tser)); wr(A_CTRL, 0); end join
          for (i = 0; i < rn; i = i + 1) `CHK(rs[i], 0, "RRESP of the running burst with en = 0"); finish_op(R_FL, "flushed indirect command"); hit(E_FLIND);
        end
        `CHK(n_cs - c0, 1, "a flushed request has no chip select");
      end
      set_mode(0, 0); wait_idle;
      // Target role: neither path may start controller traffic.
      wait_idle; wr(A_CTRL, 3); #(12.0 * (Tapb + Taxi)); c0 = n_cs;
      fork axi_err(XBASE, 3, 2, 1, 0, E_XROLE); begin cmd(8'h03, 0, 1, 3, 0, 0, 4); finish_op(R_FL, "start in target role"); end join
      #(100.0 * Tser); `CHK(n_cs - c0, 0, "controller traffic in target role"); to_ctrl;
    end
  endtask

  // ---------------------------------------------------------------- TEST-012 AXI writes
  task test_012;
    begin
      set_mode(0, 0); set_div(1); if (XSIZE != 0) set_xip(1, 8'h0B, 0, 0, 8, 0, 0); v0 = flash.n_cmd;
      for (n = 0; n < 40; n = n + 1) axi_wr(XBASE + 4 * rnd(0, 1000), rnd(0, 15), rnd(0, 2), rnd(0, 2), rnd(0, 6) * rnd(0, 1));
      #(200.0 * Tser); `CHK(flash.n_cmd - v0, 0, "flash commands after AXI writes"); `CHK(flash.n_prog + flash.n_erase, 0, "flash programs and erases");
      if (XSIZE != 0) for (n = 0; n < 15; n = n + 1) begin c0 = n_cs; xip_flash_read(60, 0); `CHK(n_cs - c0, 1, "read after writes"); end
      if (XSIZE != 0) begin                          // writes and reads at the same time
        v0 = flash.n_cmd; fork for (n = 0; n < 10; n = n + 1) xip_flash_read(60, 0);
          for (k = 0; k < 20; k = k + 1) begin @(posedge clk_axi); #0.1; awaddr = XBASE; awlen = 0; awid = 1; awvalid = 1; wvalid = 1; wlast = 1; bready = 1;
            @(posedge clk_axi); while (!awready) @(posedge clk_axi); #0.1; awvalid = 0; while (!wready) begin @(posedge clk_axi); #0.1; end @(posedge clk_axi); #0.1; wvalid = 0; wlast = 0;
            while (!bvalid) begin @(posedge clk_axi); #0.1; end `CHK(bresp, 2, "BRESP during a read"); @(posedge clk_axi); #0.1; bready = 0; #(Taxi * rnd(1, 60)); end join
        `CHK(flash.n_cmd - v0, 10, "flash commands with writes in parallel");
      end
      rd_chk(A_RAW, 0, "IRQ_RAW after AXI writes");
    end
  endtask

  // ---------------------------------------------------------------- TEST-013 snapshot (WF-015)
  task test_013;
    begin
      peer = 1; tm_on = 1; set_cs(NCS - 1, 1, 1, 2); set_div(12);
      for (n = 0; n < 4; n = n + 1) begin
        set_mode(0, 0); set_wl(8); set_div(12 + n); tm_h = 13 + n;
        dev.cfg_cpol = 0; dev.cfg_cpha = 0; dev.cfg_lsb = 0; dev.cfg_rd = 0; dev.cfg_wl = 8; dev.cfg_lop = 1; dev.cfg_lda = 1; dev.cfg_abits = 24; dev.cfg_mbits = 0; dev.cfg_dummy = 0;
        push(32'hA1B2_C3D4 + n); cmd(8'h02, 0, 0, 3, 32'h12_3456, 0, 4); #(Tser * 13 * rnd(4, 60)); rd(A_STS, v); `CHK(v[0], 1, "busy"); v0 = n_cs;
        // Every command field is rewritten while the first command runs; the new start is refused.
        wr(A_CTRL, 32'h0D); wr(A_FRAME, 15); wr(A_CLKDIV, 3); wr(A_CS, (2 << 20) | (NCS - 1)); wr(A_ADDR, 32'h65_4321); wr(A_LEN, 1);
        wr(A_CMD, 32'h8000_0000 | 8'h77); hit(E_BUSYST); rd_chk(A_CMD, 32'h77, "CMD after a refused start"); rd(A_RAW, v); `CHK(v, R_FL, "fl_err while the first command runs");
        finish_op(R_DONE | R_FL, "first command"); `CHK(dev.got_op, 8'h02, "first opcode"); `CHK(dev.got_addr, 32'h12_3456, "first address"); `CHK(dev.n_units, 4, "first length"); `CHK(dev.n_edges, 64, "first SCLK count");
        `CHK({dev.rx[3][7:0], dev.rx[2][7:0], dev.rx[1][7:0], dev.rx[0][7:0]}, 32'hA1B2_C3D4 + n, "first payload"); #(Tser * 200); `CHK(n_cs - v0 <= 1, 1, "the refused start does not run later"); rd_chk(A_STS, 32'h14, "idle after the first command");
        // The next command uses mode 3 with 16-bit words.
        m_cpol = 1; m_cpha = 1; tm_cpha = 1; tm_h = 4; tm_su = 0; tm_ho = 0; tm_hi = 2; dev.cfg_cpol = 1; dev.cfg_cpha = 1; dev.cfg_wl = 16; dev.cfg_abits = 0;
        `CHK(sclk, 1, "SCLK idles at the new CPOL"); push(32'h0000_BEEF); describe(8'h77, 0, 0, 0, 0, 0); wr(A_CMD, 32'h8000_0077); finish_op(R_DONE, "second command");
        `CHK(dev.got_op, 8'h77, "second opcode"); `CHK(dev.n_units, 1, "second length"); `CHK(dev.rx[0], 32'hBEEF, "second payload"); tm_su = 1; tm_ho = 1;
        wr(A_CS, (2 << 20) | (1 << 12) | (1 << 4) | (NCS - 1));
      end
      `CHK(n_te, 0, "pin timing violations");
      // Target: mode and word length are held while the target is enabled and in a frame.
      tgt_setup(0, 0, 8); wr(A_HEAD, 32'h5A); push(32'hC3); h_tx[0] = 32'h81; h_tx[1] = 32'h42; h_tx[2] = 0; host_cs(1); host_bits(0, 4); wr(A_CTRL, 32'h1F); wr(A_FRAME, 15); #(10.0 * Tapb); host_bits(4, 12); host_cs(0);
      `CHK(h_rx[0] & 255, 32'h5A, "target word 1 with a CTRL write in the frame"); `CHK(h_rx[1] & 255, 32'hC3, "target word 2 with a CTRL write in the frame"); pop_chk(32'h81, "target RX 1"); pop_chk(32'h42, "target RX 2"); finish_op(R_DONE, "target frame with CSR writes"); to_ctrl;
    end
  endtask

  // ---------------------------------------------------------------- TEST-014 target RX full (WF-016)
  task test_014;
    begin
      for (n = 0; n < 4; n = n + 1) begin
        tgt_setup(n, 0, 8); h_half = 4.0 * Tapb; for (i = 0; i < DEPTH; i = i + 1) h_tx[i] = 8'h10 + i; h_tx[DEPTH] = 32'hA5; h_tx[DEPTH + 1] = 32'h3C; h_tx[DEPTH + 2] = 32'hC7; h_tx[DEPTH + 3] = 0;
        host_cs(1); host_bits(0, 8 * DEPTH); #(12.0 * Tapb); rd(A_STS, v); `CHK(v[3], 1, "rx_full"); rd(A_RAW, v); `CHK(v & R_RX, 0, "rx_err before the drop");
        host_bits(8 * DEPTH, 8); #(12.0 * Tapb); hit(E_TRXFULL); rd(A_RAW, v); `CHK(v & R_RX, R_RX, "rx_err after the dropped word");
        pop_chk(32'h10, "oldest word"); #(12.0 * Tapb); host_bits(8 * DEPTH + 8, 8);     // room again: sampling went on and 0x3C is stored
        host_bits(8 * DEPTH + 16, 8); host_cs(0);                                       // full again: 0xC7 is dropped
        for (i = 1; i < DEPTH; i = i + 1) pop_chk(8'h10 + i, "stored word"); pop_chk(32'h3C, "word after the drop"); apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "no further word");
        finish_op(R_DONE | R_RX | R_TX, "overflow frame"); tgt_op(n, 0, 8, 1);
      end
      to_ctrl;
    end
  endtask

  // ---------------------------------------------------------------- TEST-015 misaligned XIP (WF-017)
  task test_015;
    begin
      set_mode(0, 0); set_div(1); set_xip(1, 8'h0B, 0, 0, 8, 0, 0); c0 = n_cs;
      axi_err(32'h6000_0101, 0, 1, 1, 0, E_MISH); `CHK(&cs_n, 1, "controller CS"); `CHK(sclk, 0, "SCLK");
      for (n = 0; n < 30; n = n + 1) begin a = XBASE + 4 * rnd(0, 900); if (rnd(0, 1)) axi_err(a + 1 + 2 * rnd(0, 1), rnd(0, MAXB - 1), 1, 1, 0, E_MISH); else axi_err(a + rnd(1, 3), rnd(0, MAXB - 1), 2, 1, 0, E_MISW); end
      `CHK(n_cs - c0, 0, "flash commands"); axi_rd(32'h6000_0101, 0, 0, 1, 0, 100, 0); `CHK(rs[0], 0, "byte read at the same address"); `CHK(rq[0][8 * (32'h101 % BB) +: 8], refm[32'h101], "byte at the same address");
      axi_rd(32'h6000_0102, 0, 1, 1, 0, 100, 0); `CHK(rs[0], 0, "aligned halfword read"); `CHK(rq[0][8 * (32'h102 % BB) +: 16], {refm[32'h103], refm[32'h102]}, "aligned halfword"); rd_chk(A_RAW, 0, "IRQ_RAW");
    end
  endtask

  // ---------------------------------------------------------------- TEST-016 target edges (WF-018)
  integer e_s = 0, e_h = 0; reg e_on = 0;
  always @(posedge dut.u_tgt_fifo_clk.o_clk_tgt_sample) if (e_on) begin e_s = e_s + 1; #0.001; `CHK(h_sclk, (h_cpol == h_cpha), "SCLK level at the sample clock edge"); end
  always @(posedge dut.u_tgt_fifo_clk.o_clk_tgt_shift)  if (e_on) begin e_h = e_h + 1; #0.001; `CHK(h_sclk, (h_cpol != h_cpha), "SCLK level at the shift clock edge"); end
  task test_016;
    begin
      for (n = 0; n < 6; n = n + 1) for (m = 0; m < 4; m = m + 1) begin
        l = n % 2; tgt_setup(m, l, 8); h_half = (n < 2) ? 2.0 : rnd(3, 30); v0 = rnd32(0) & 255; h_tx[0] = rnd32(0) & 255; h_tx[1] = 0; wr(A_HEAD, v0);
        // Seven bits only: the word is not complete, so the head stays and no word is stored.
        host_cs(1); `CHK(h_pre, l ? v0[0] : v0[7], "first MISO bit before the first SCLK edge"); `CHK(h_pre_oe, 1, "IO1 driven before the first SCLK edge"); host_bits(0, 7); host_cs(0);
        rd_chk(A_HEAD, 1, "head after an incomplete word"); apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "no word from seven bits"); finish_op(R_DONE | R_RX, "seven-bit frame");
        // Eight bits, CS rises 1 ns after the last edge: no ninth edge exists.
        e_s = 0; e_h = 0; e_on = 1; host_frame(8); e_on = 0; `CHK(e_s, 8, "sample edges"); `CHK(e_h, 8, "shift edges");
        `CHK(h_rx[0] & 255, v0, "MISO word"); pop_chk(h_tx[0], "MOSI word with its last bit"); rd_chk(A_HEAD, 0, "head acknowledged by the complete word"); finish_op(R_DONE, "eight-bit frame");
        // A new head word is accepted and acknowledged once, also when its value repeats.
        wr(A_HEAD, v0); rd_chk(A_HEAD, 1, "head refilled"); h_tx[0] = ~h_tx[0] & 255; host_frame(8); `CHK(h_rx[0] & 255, v0, "second MISO word"); pop_chk(h_tx[0], "second MOSI word"); rd_chk(A_HEAD, 0, "head acknowledged again"); finish_op(R_DONE, "third frame");
      end
      to_ctrl;
    end
  endtask

  // ---------------------------------------------------------------- TEST-017 full value ranges
  // The fields the other tests keep small take values over their whole width; every value is checked
  // on the pins or on the bus. Parts: 0 ranges, 1 long reads, 2 and 3 the two slowest clock divisors.
  task xip_dev_rd(input integer mode, input integer lsb, input integer fmt, input integer ab4, input integer dum, input integer mc, input integer one);
    begin
      peer = 1; set_mode(mode, lsb); m_qpi = (fmt == 5);
      for (j = 0; j < 80; j = j + 1) dev.tx[j] = rnd32(0) & 255;
      dev.cfg_cpol = m_cpol; dev.cfg_cpha = m_cpha; dev.cfg_lsb = lsb; dev.cfg_rd = 1; dev.cfg_wl = 8;
      dev.cfg_lop = m_qpi ? 4 : 1; dev.cfg_lad = alanes(fmt); dev.cfg_lda = dlanes(fmt);
      dev.cfg_abits = ab4 ? 32 : 24; dev.cfg_mbits = mc; dev.cfg_dummy = dum;
      op = rnd32(0); v0 = rnd32(0) & 255; set_xip(1, op, fmt, ab4, dum, mc, v0);
      pick(a, i, j); if (one) begin i = 0; j = 0; end
      a = ((rnd32(0) % XSIZE) & 32'hFFFF_F000) | (a & 32'hFFF); axi_rd(XBASE + a, i, j, 1, 0, 100, 0);
      for (v = 0; v < rn; v = v + 1) begin
        `CHK(rs[v], 0, "RRESP, full-range XIP read");
        for (e = 0; e < (1 << j); e = e + 1) `CHK(rq[v][8 * ((a + (v << j) + e) % BB) +: 8], dev.tx[(v << j) + e], "XIP byte, full-range read");
      end
      `CHK(dev.got_op, op, "XIP opcode"); `CHK(dev.got_addr, ab4 ? a : (a & 32'hFF_FFFF), "XIP address, full range");
      if (mc > 0) `CHK(dev.got_mode, v0 & ((1 << mc) - 1), "XIP mode bits");
      wait_idle; wait (&cs_n); m_qpi = 0;            // the last beat arrives before the CS hold time ends
    end
  endtask
  task test_017;
    begin
      // A start with en = 0 and a head write with a partial strobe are refused.
      set_mode(0, 0); set_div(1); wr(A_CTRL, 0); #(12.0 * (Tapb + Tser)); c0 = n_cs;
      cmd(8'h9F, 0, 1, 0, 0, 0, 4); finish_op(R_FL, "start with en = 0"); `CHK(n_cs - c0, 0, "chip selects of a start with en = 0");
      tgt_setup(0, 0, 8); for (i = 0; i < 15; i = i + 1) begin apb(1, A_HEAD, rnd32(0), i); `CHK(last_err, 1, "head write with a partial strobe"); end
      rd_chk(A_HEAD, 0, "head after refused writes"); to_ctrl;
      // The APB address is decoded over all 16 bits: no alias of a register above 0x1008.
      for (i = 0; i < 24; i = i + 1) begin a = rnd(32'h404, 32'h3FFF) * 4; apb(i % 2, a, rnd32(0), 4'hF); `CHK(last_err, 1, "PSLVERR above the last address"); end
      rd_chk(A_RAW, 0, "IRQ_RAW after refused accesses");
      // Chip-select timing, dummy cycles, address and opcode over their whole ranges.
      tm_on = 1;
      if (on(0)) for (n = 0; n < 24; n = n + 1) begin
        set_div(rnd(0, 6)); set_cs(rnd(0, NCS - 1), rnd(0, 255), rnd(0, 255), rnd(0, 255)); f = rnd(0, 5); k = rnd(0, 1);
        dev_op(rnd(0, 3), rnd(0, 1), f, 8, k, rnd(1, imin(32, 4 * DEPTH)), rnd(3, 4), k ? rnd(0, 255) : 0);
      end
      if (on(0) && XSIZE != 0) for (n = 0; n < 32; n = n + 1) begin
        set_div(rnd(0, 6)); set_cs(rnd(0, NCS - 1), rnd(0, 255), rnd(0, 255), rnd(0, 255)); f = rnd(0, 5);
        xip_dev_rd(rnd(0, 3), rnd(0, 1), f, (n % 4) != 0, rnd(0, 255), alanes(f) * rnd(0, 8 / alanes(f)), 0);
      end
      if (on(0) && XSIZE != 0) begin
        // Illegal mode counts of the upper half range, bursts up to 256 beats and the end of the address space.
        for (n = 0; n < 4; n = n + 1) begin set_xip(1, 8'h0B, 0, 0, 8, rnd(16, 31), rnd32(0)); axi_err(XBASE, 0, 2, 1, 0, E_XMODE); end
        set_xip(1, 8'h0B, 0, 0, 8, 0, 0);
        for (n = 0; n < 8; n = n + 1) axi_err(XBASE, n ? rnd(MAXB, 255) : 255, 2, 1, 0, E_LEN);
        axi_err({64{1'b1}} - 3, 1, 2, 1, 0, E_ABOVE);
        // A reset after traffic returns every register to its reset value.
        wait_idle; do_reset; m_cpol = 0; m_cpha = 0; m_lsb = 0; c0 = n_cs;
        rd_chk(A_CTRL, 0, "CTRL after a reset"); rd_chk(A_CLKDIV, 32'hFFFF, "CLKDIV after a reset"); rd_chk(A_FRAME, 7, "FRAME after a reset"); rd_chk(A_XIP_CFG, 32'h300, "XIP_CFG after a reset");
        rd_chk(A_CS, 0, "CS_CFG after a reset"); rd_chk(A_RAW, 0, "IRQ_RAW after a reset"); axi_err(XBASE, 0, 2, 1, 0, E_CDIS); set_div(1);
      end
      // Clock divisors with every bit set and cleared; the pin timing check measures each half period.
      if (light == 0) begin
        idle_lim = 2_000_000; rd_lim = 4_000_000; t_lim = 600_000; set_cs(0, 1, 1, 1);
        for (n = 0; n < 2; n = n + 1) if (on(2 + n)) begin
          set_div(n ? 32'h5555 : 32'hAAAA); dev_op(0, 0, 5, 8, 1, 1, 0, 0);
          if (XSIZE != 0) xip_dev_rd(3, 0, 5, 0, 0, 0, 1);
          set_div(1); dev_op(0, 0, 0, 8, 1, 2, 0, 0); if (XSIZE != 0) xip_dev_rd(0, 0, 0, 0, 0, 0, 1);
        end
        set_div(1); idle_lim = 30000; rd_lim = 400000;
      end
      `CHK(n_te, 0, "pin timing violations"); tm_on = 0; m_qpi = 0; peer = 0; set_mode(0, 0); set_cs(0, 1, 1, 4);
      // Byte counts above 32 KiB, compared with the flash image.
      if (on(1) && light == 0) for (n = 0; n < 2; n = n + 1) begin
        k = n ? 32'h5A3C : 32'hA5C3; a = rnd(0, 32'hFFFF); set_div(imax(1, stream_div(4))); cmd(8'h6B, 3, 1, 3, a, 8, k);
        for (i = 0; i < k; i = i + 4) begin v = 16; while (v[4]) rd(A_STS, v); rd(A_RXF, v);
          for (j = 0; j < 4 && i + j < k; j = j + 1) `CHK(v[8 * j +: 8], refm[a + i + j], "byte of a long read"); end
        finish_op(R_DONE, "long read"); read_cmd(8'h03, 0, 3, a, 0, 1); `CHK(qb[0], refm[a], "short read after a long one"); finish_op(R_DONE, "short read");
      end
      // Reads above 4 GiB: the upper address bits take part in the window check.
      if (on(0) && XSIZE != 0 && AW > 32) begin
        set_xip(1, 8'h0B, 0, 0, 8, 0, 0); xip_flash_read(100, 0);
        for (n = 0; n < 16; n = n + 1) axi_err({rnd32(0) | 32'd1, XBASE | (rnd32(0) & 32'h1_FFFC)}, 0, 2, 1, 0, E_ABOVE);
        for (n = 0; n < 16; n = n + 1) axi_err({rnd32(0) | 32'd1, rnd32(0) & ~32'd3}, 0, 2, 1, 0, E_ABOVE);
      end
      // AXI writes of any address, length, size and burst type are answered with SLVERR.
      if (on(0)) for (n = 0; n < 16; n = n + 1) axi_wr({rnd32(0), rnd32(0)}, n ? rnd(0, 255) : 255, rnd(0, 7), rnd(0, 2), rnd(0, 3));
      rd_chk(A_RAW, 0, "IRQ_RAW at the end"); `CHK(flash.n_viol, 0, "flash protocol violations");
    end
  endtask

  // ---------------------------------------------------------------- TEST-018 RX sample delay
  // The device answers rt ns after the shift edge at the SCLK pin; no signal of the IP is used for that.
  // Section 6.6: data is right when (D - H) x T < rt < (H + D) x T, and wrong outside.
  integer d18 = 0, h18 = 1, bad18 = 0, pops18 = 0;
  task set_rxd(input integer d); begin d18 = d; wr(A_IOC, d); end endtask
  // One read of the generic device, indirect or XIP; bad18 counts the wrong bytes.
  task dly_read(input xip, input integer mode, input integer lsb, input integer fmt, input integer cnt, input real rt);
    integer q, len; begin
      peer = 1; dev.t_v = rt; set_mode(mode, lsb); m_qpi = (fmt == 5); bad18 = 0; tm_rxd = d18; h18 = cur_div + 1;
      for (q = 0; q < cnt + 32; q = q + 1) dev.tx[q] = rnd32(0) & 255;
      dev.cfg_cpol = m_cpol; dev.cfg_cpha = m_cpha; dev.cfg_lsb = lsb; dev.cfg_rd = 1; dev.cfg_wl = 8;
      dev.cfg_lop = m_qpi ? 4 : 1; dev.cfg_lad = alanes(fmt); dev.cfg_lda = dlanes(fmt);
      dev.cfg_abits = 24; dev.cfg_mbits = 0; dev.cfg_dummy = 4; op = rnd32(0); a = 256 * rnd(0, 255); n = 0;
      if (xip) begin
        set_xip(1, op, fmt, 0, 4, 0, 0); len = cnt / 4 - 1; axi_rd(XBASE + a, len, 2, 1, 0, 100, 0);
        for (q = 0; q < cnt; q = q + 1) if (rq[q / 4][8 * ((a + q) % BB) +: 8] !== dev.tx[q][7:0]) bad18 = bad18 + 1;
        for (q = 0; q < rn; q = q + 1) `CHK(rs[q], 0, "RRESP with an RX delay");
        wait_idle; wait (&cs_n);
      end else begin
        cmd(op, fmt, 1, 3, a, 4, cnt); finish_op(R_DONE, "read with an RX delay");
        for (q = 0; q < (cnt + 3) / 4; q = q + 1) begin rd(A_RXF, v);
          for (k = 0; k < 4 && 4 * q + k < cnt; k = k + 1) if (v[8 * k +: 8] !== dev.tx[4 * q + k][7:0]) bad18 = bad18 + 1; end
        rd(A_STS, v); `CHK(v[4], 1, "RX FIFO empty after the read");
      end
      `CHK(dev.got_op, op, "opcode with an RX delay"); `CHK(dev.got_addr, a, "address with an RX delay");
      `CHK(dev.n_edges, 8 / dev.cfg_lop + 24 / alanes(fmt) + 4 + cnt * 8 / dlanes(fmt), "SCLK cycles do not move with rx_delay");
      #(rt + Tser);                                  // the late device releases the lines
    end
  endtask
  function real rt_max(input integer dummy); rt_max = (cur_div + 1 + d18) * Tser; endfunction
  function real rt_min(input integer dummy); rt_min = (d18 > cur_div + 1) ? (d18 - cur_div - 1) * Tser : 0.0; endfunction
  // Reads far longer than the queue, with the consumer late or slow at a random time.
  always @(posedge clk_ser) if (test_id == 18 && d18 != 0) begin
    if (dut.u_serial_core.u_controller_engine.w_stall && dut.u_serial_core.u_controller_engine.reg_tick) hit(E_DSTALL);
    if (dut.u_serial_core.u_controller_engine.reg_rx_due >= 2) hit(E_DDUE2);
  end
  // An indirect read into a full FIFO: what software reads is the start of the data without a hole.
  task dly_overflow(input integer fmt, input integer wl);
    integer q, w4, extra; reg [31:0] ex, s; begin
      peer = 1; set_mode(rnd(0, 3), rnd(0, 1)); m_qpi = (fmt == 5); if (cur_wl != wl) set_wl(wl); dev.t_v = (rt_min(0) + rt_max(0)) / 2.0;
      w4 = (wl == 8) ? 4 : 1; k = w4 * (DEPTH + 12); for (q = 0; q < k + 8; q = q + 1) dev.tx[q] = rnd32(0) & wmask(wl);
      dev.cfg_cpol = m_cpol; dev.cfg_cpha = m_cpha; dev.cfg_lsb = m_lsb; dev.cfg_rd = 1; dev.cfg_wl = wl;
      dev.cfg_lop = m_qpi ? 4 : 1; dev.cfg_lad = alanes(fmt); dev.cfg_lda = dlanes(fmt); dev.cfg_abits = 0; dev.cfg_mbits = 0; dev.cfg_dummy = 0;
      op = rnd32(0); cmd(op, fmt, 1, 0, 0, 0, k); pops18 = 0; extra = rnd(0, 3);
      s = 0; while (!s[3]) rd(A_STS, s);             // full: the overflow follows within one word
      #(rnd(0, 40) * Tser);
      s = 0; while (!s[4]) begin
        rd(A_RXF, v); ex = dev.tx[pops18]; if (wl == 8) for (q = 0; q < 4; q = q + 1) ex[8 * q +: 8] = dev.tx[4 * pops18 + q];
        `CHK(v, ex, "word before the overflow"); pops18 = pops18 + 1;
        if (extra > 0) begin extra = extra - 1; #(rnd(0, 20) * Tser); end
        rd(A_STS, s); if (s[4] && s[0]) begin wait_idle; rd(A_STS, s); end
      end
      rd(A_RAW, v); if (pops18 * w4 < k) begin `CHK(v, R_RX, "IRQ_RAW after an overflow"); hit(E_DOVF);
        // Units clocked after the overflow: those of the delay and of the edge that stops SCLK.
        `CHK(dev.n_units <= (pops18 + 1) * w4 + (d18 + 4) / (2 * (cur_div + 1)) + 1, 1, "SCLK stops after the overflow"); end
      else `CHK(v, R_DONE, "IRQ_RAW without an overflow");
      wr(A_RAW, 32'hF); wait_idle; #(dev.t_v + Tser);
    end
  endtask
  task test_018;
    real lo_t, hi_t; integer dv, di, nb, sec, it; begin
      if (!$value$plusargs("SEC=%d", sec)) sec = -1;  // one section only: 0 window, 1 short phases, 2 words, 3 value in use, 4 stalls, 5 overflow, 6 flash model, 7 next command
      rd_chk(A_IOC, 0, "IO_CFG after a reset"); wr(A_IOC, 32'hF); rd_chk(A_IOC, 32'hF, "IO_CFG written"); wr(A_IOC, 0);
      if (sec < 0 || sec == 0) for (dv = 0; dv < 16; dv = dv + 1) for (di = 0; di < 3; di = di + 1) for (f = 0; f < 6; f = f + 1) for (m = 0; m < 4; m = m + 1) if (on(m) && pick_it(0)) begin
        set_div((di == 2) ? 3 : di); set_cs(rnd(0, NCS - 1), rnd(0, 3), rnd(0, 1) ? rnd(0, 18) : 0, 24); set_rxd(dv); tm_on = 1;
        lo_t = rt_min(0); hi_t = rt_max(0);
        for (w = 0; w < ((XSIZE != 0) ? 2 : 1); w = w + 1) begin
          nb = w ? 4 * rnd(1, imin(MAXB, 6)) : rnd(1, imin(24, 4 * DEPTH));
          if (w && DEPTH < 8) tm_on = 0;             // a short queue may stop SCLK between two words
          // Inside the window, at both ends of it, and outside on both sides.
          case (rnd(0, 2)) 0: dly_read(w, m, rnd(0, 1), f, nb, lo_t + 0.05); 1: dly_read(w, m, rnd(0, 1), f, nb, hi_t - 0.05);
            default: dly_read(w, m, rnd(0, 1), f, nb, lo_t + (hi_t - lo_t) * rnd(10, 90) / 100.0); endcase
          `CHK(bad18, 0, "wrong bytes inside the sampling window"); cv_rxd[dv * 6 + di * 2 + w] = cv_rxd[dv * 6 + di * 2 + w] + 1;
          if (rnd(0, 2) == 0) begin
            nb = w ? 4 * imin(MAXB, 6) : imin(24, 4 * DEPTH);
            dly_read(w, m, rnd(0, 1), f, nb, hi_t + 0.05); if (nb > 4) `CHK(bad18 > 0, 1, "wrong data above the longest round trip");
            if (lo_t > 0.1) begin dly_read(w, m, rnd(0, 1), f, nb, lo_t - 0.05); if (nb > 4) `CHK(bad18 > 0, 1, "wrong data below the shortest round trip"); end
          end
        end
      end
      // Data phases shorter than the delay: CS and done still wait for the last sample.
      if (sec < 0 || sec == 1) for (dv = 1; dv < 16; dv = dv + 1) for (f = 1; f < 6; f = f + 1) begin
        set_div(0); set_cs(rnd(0, NCS - 1), rnd(0, 3), (f == 3) ? rnd(0, 4) : 0, 24); set_rxd(dv); tm_on = 1;
        dly_read(0, (part < 0) ? rnd(0, 3) : part, rnd(0, 1), f, (f == 4) ? 2 : 1, (rt_min(0) + rt_max(0)) / 2.0);
        `CHK(bad18, 0, "short read"); if (dv > 2 * ((f == 4) ? 2 : 1) * 8 / dlanes(f)) hit(E_DSHORT);
      end
      `CHK(n_te, 0, "pin timing violations"); tm_on = 0;
      // Words of 4 to 32 bits, and commands without read data: a write never extends CS.
      if (sec < 0 || sec == 2) for (it = 0; it < ((part < 0) ? 48 : 12); it = it + 1) begin
        set_div(rnd(0, 2)); set_cs(rnd(0, NCS - 1), rnd(0, 3), rnd(0, 18), 24); set_rxd(rnd(0, 15)); dev.t_v = (rt_min(0) + rt_max(0)) / 2.0; tm_on = 1;
        k = rnd(0, 3) > 0; tm_rxd = k ? d18 : 0;
        dev_op(rnd(0, 3), rnd(0, 1), 0, (it % 3 == 0) ? 4 : rnd(4, 32), k, rnd(1, imin(8, DEPTH)), 0, 0); tm_on = 0; #(dev.t_v + Tser);
      end
      `CHK(n_te, 0, "pin timing violations, word lengths and writes"); set_wl(8);
      // The value is taken with the command: a write during the command changes only the next one.
      if (sec < 0 || sec == 3) for (it = 0; it < 6; it = it + 1) begin
        set_div(1); set_cs(0, 1, 0, 24); set_rxd(rnd(3, 15)); j = d18; wr(A_IOC, j);
        fork dly_read((XSIZE != 0) && it[0], rnd(0, 3), 0, rnd(0, 5), 4 * imin(MAXB, DEPTH), (j + 0.0) * Tser);
          begin wait (cs_any === 1'b0); #(rnd(1, 20) * Tser); wait (psel === 1'b0); end join
        `CHK(bad18, 0, "read before the change");
      end
      if (sec < 0 || sec == 3) for (it = 0; it < 8; it = it + 1) begin
        set_div(1); set_cs(0, 1, 0, 24); set_rxd(rnd(3, 15)); j = d18; peer = 1; dev.t_v = j * Tser; set_mode(0, 0); m_qpi = 0;
        for (i = 0; i < 16; i = i + 1) dev.tx[i] = rnd32(0) & 255;
        dev.cfg_cpol = 0; dev.cfg_cpha = 0; dev.cfg_lsb = 0; dev.cfg_rd = 1; dev.cfg_wl = 8; dev.cfg_lop = 1; dev.cfg_lad = 1; dev.cfg_lda = 1; dev.cfg_abits = 24; dev.cfg_mbits = 0; dev.cfg_dummy = 0;
        op = rnd32(0); k = 4 * imin(4, DEPTH);
        if (it % 2 == 0 || XSIZE == 0) begin
          cmd(op, 0, 1, 3, 0, 0, k); wait (cs_any === 1'b0); set_rxd((j + 8) % 16); finish_op(R_DONE, "rx_delay written during a read");
          for (i = 0; i < k / 4; i = i + 1) pop_chk({dev.tx[4 * i + 3][7:0], dev.tx[4 * i + 2][7:0], dev.tx[4 * i + 1][7:0], dev.tx[4 * i][7:0]}, "word of the running read");
        end else begin
          k = 4 * imin(4, MAXB); set_xip(1, op, 0, 0, 0, 0, 0);
          fork axi_rd(XBASE, k / 4 - 1, 2, 1, 0, 100, 0); begin wait (cs_any === 1'b0); set_rxd((j + 8) % 16); end join
          for (i = 0; i < k; i = i + 1) `CHK(rq[i / 4][8 * (i % BB) +: 8], dev.tx[i], "byte of the running XIP read"); wait_idle; wait (&cs_n);
        end
        #(dev.t_v + Tser);
      end
      // XIP bursts against a late or slow RREADY: SCLK waits and no word is lost, for every queue depth.
      if (XSIZE != 0 && (sec < 0 || sec == 4)) for (it = 0; it < ((part < 0) ? 96 : 24); it = it + 1) begin
        set_div((it % 4 == 3) ? rnd(1, 3) : 0); set_cs(rnd(0, NCS - 1), 0, 0, 24); set_rxd((it % 2) ? 15 : rnd(0, 15)); peer = 1; set_mode(rnd(0, 3), rnd(0, 1));
        f = (it % 3 == 0) ? rnd(0, 5) : rnd(3, 5); m_qpi = (f == 5); dev.t_v = (rt_min(0) + rt_max(0)) / 2.0; op = rnd32(0);
        for (i = 0; i < 80; i = i + 1) dev.tx[i] = rnd32(0) & 255;
        dev.cfg_cpol = m_cpol; dev.cfg_cpha = m_cpha; dev.cfg_lsb = m_lsb; dev.cfg_rd = 1; dev.cfg_wl = 8; dev.cfg_lop = m_qpi ? 4 : 1; dev.cfg_lad = alanes(f); dev.cfg_lda = dlanes(f);
        dev.cfg_abits = 24; dev.cfg_mbits = 0; dev.cfg_dummy = 3; set_xip(1, op, f, 0, 3, 0, 0);
        axi_rd(XBASE, MAXB - 1, 2, 1, 0, (it % 5 == 0) ? 100 : rnd(3, 60), (it % 2) ? rnd(0, 60) * DEPTH : 0);
        for (i = 0; i < rn; i = i + 1) `CHK(rs[i], 0, "RRESP of a stalled burst");
        for (i = 0; i < 4 * MAXB; i = i + 1) `CHK(rq[i / 4][8 * (i % BB) +: 8], dev.tx[i], "byte of a stalled burst");
        `CHK(dev.n_units, 4 * MAXB, "bytes clocked in a stalled burst"); wait_idle; wait (&cs_n); #(dev.t_v + Tser);
      end
      rd_chk(A_RAW, 0, "IRQ_RAW after the XIP bursts");
      // RX FIFO overflow without sclk_wait, while software frees the FIFO at a random time.
      if (sec < 0 || sec == 5) for (it = 0; it < ((part < 0) ? 96 : 24); it = it + 1) begin
        set_div((it % 4 == 3) ? rnd(1, 3) : 0); set_cs(rnd(0, NCS - 1), 0, 0, 24); set_rxd((it % 3 == 0) ? rnd(0, 15) : rnd(10, 15));
        if (it % 4 == 1) dly_overflow(0, rnd(4, 9)); else dly_overflow(rnd(3, 5), 8);
      end
      set_wl(8); set_rxd(0); tm_rxd = 0; dev.t_v = 1.0; m_qpi = 0; peer = 0; set_cs(0, 1, 1, 4);
      // The flash model with a round trip that needs a delay.
      if (XSIZE != 0 && (sec < 0 || sec == 6)) begin set_mode(0, 0); set_div(0); set_rxd(4); flash.t_v = 4.0 * Tser; set_cs(0, 1, 0, 24); set_xip(1, 8'h6B, 3, 0, 8, 0, 0);
        for (it = 0; it < 8; it = it + 1) xip_flash_read(100, 0); set_xip(1, 8'hEB, 4, 0, 4, 8, 0); for (it = 0; it < 8; it = it + 1) xip_flash_read(50, 0);
        wait_idle; set_rxd(0); flash.t_v = 1.0; end
      // Two commands without a pause, the second with a longer delay: it takes nothing from the first one.
      if (XSIZE != 0 && (sec < 0 || sec == 7)) for (it = 0; it < ((part < 0) ? 48 : 12); it = it + 1) begin
        peer = 0; set_mode((it % 4 < 2) ? 0 : 3, 0); set_wl(8); set_cs(0, 0, 0, 0); set_div(rnd(0, 1)); set_rxd(0); flash.t_v = 0.5 * Tser; k = 4 * imin(DEPTH, 8); a = 4 * rnd(0, 1000); i = rnd(8, 15);
        set_xip(1, 8'h03, 0, 0, 0, 0, 0);
        if (it % 2) begin                            // indirect read, then XIP
          cmd(8'h03, 0, 1, 3, a, 0, k); wait (cs_any === 1'b0); wr(A_CLKDIV, i - 1); wr(A_IOC, i); #(12.0 * (Tapb + Taxi)); xip_flash_read(100, 0);
          finish_op(R_DONE, "read before one with a longer delay");
        end else begin                               // XIP, then indirect read
          fork axi_rd(XBASE + a, MAXB - 1, 2, 1, 0, 100, 0); begin wait (cs_any === 1'b0); #(20.0 * Tser); wr(A_CLKDIV, i - 1); wr(A_IOC, i); cmd(8'h03, 0, 1, 3, a, 0, k); end join
          for (j = 0; j < 4 * rn; j = j + 1) `CHK(rq[j / 4][8 * ((a + j) % BB) +: 8], refm[a + j], "XIP byte before a longer delay");
          finish_op(R_DONE, "read with a longer delay after XIP");
        end
        for (j = 0; j < k; j = j + 4) pop_chk({refm[a + j + 3], refm[a + j + 2], refm[a + j + 1], refm[a + j]}, "word next to a longer delay"); rd(A_STS, v); `CHK(v[4], 1, "RX FIFO after two commands without a pause"); hit(E_DNEXT);
        wr(A_IOC, 0); set_div(1); #(12.0 * (Tapb + Taxi)); if (it % 2) xip_flash_read(100, 0);
      end
      flash.t_v = 1.0; wait_idle; set_rxd(0); set_div(1); set_cs(0, 1, 1, 4);
      `CHK(flash.n_viol, 0, "flash protocol violations");
    end
  endtask

  // ---------------------------------------------------------------- TEST-019 commands without opcode, full duplex
  // +SEC selects one section: 0 matrix, 1 TX FIFO empty, 2 RX FIFO full, 3 illegal settings, 4 mixed commands, 5 long command.
  integer s19, w19, d19, m19, l19, dir19, it19, k19, ne19, nf19, a19; reg [31:0] u19, mask19;
  function integer ent(input integer n); ent = (cur_wl == 8) ? (n + 3) / 4 : n; endfunction
  // Unit u of the sent (s = 1) or returned (s = 0) stream; the long command needs no stored copy.
  reg [31:0] key19 = 1;
  function [31:0] pat(input integer u, input integer s); reg [31:0] x;
    begin x = (u + 1) * 32'h9E37_79B1 ^ key19 ^ (s ? 32'h5A5A_1234 : 0); x = x ^ (x >> 15); x = x * 32'h85EB_CA77; pat = (x ^ (x >> 13)) & mask19; end
  endfunction
  function [31:0] word19(input integer e, input integer n, input integer s); integer b;
    begin word19 = 0; if (cur_wl != 8) word19 = pat(e, s); else for (b = 0; b < 4; b = b + 1) if (4 * e + b < n) word19[8 * b +: 8] = pat(4 * e + b, s); end
  endfunction
  task p_setup(input [1:0] mode, input lsb, input integer w, input integer dv, input integer rd_dly);
    begin
      set_mode(mode, lsb); set_wl(w); set_div(dv); wr(A_IOC, rd_dly); d19 = rd_dly; mask19 = (w == 32) ? 32'hFFFF_FFFF : (32'd1 << w) - 1; key19 = rnd32(0);
      spi.cfg_cpol = mode[1]; spi.cfg_cpha = mode[0]; spi.cfg_lsb = lsb; spi.cfg_wl = w; spi.t_v = rd_dly * Tser + 0.3;
      set_cs(rnd(0, imin(NCS, 16) - 1), rnd(0, 5), rnd(0, 5), rnd(0, 6));
    end
  endtask
  // dir 0: full duplex, 1: send only, 2: receive only. In full duplex rd is ignored; the opcode always is.
  task p_cmd(input integer dir, input integer n);
    begin
      for (a19 = 0; a19 <= n && a19 < 65536; a19 = a19 + 1) spi.tx[a19] = pat(a19, 0);
      m_do = 1; tm_rxd = (dir == 1) ? 0 : d19; wr(A_ADDR, rnd32(0)); wr(A_LEN, n);
      wr(A_CMD, 32'h8040_0000 | ((dir == 0) << 23) | (((dir == 2) || (dir == 0 && rnd(0, 1))) << 21) | rnd(0, 255));
    end
  endtask
  task p_push(input integer from, input integer to, input integer n); integer e; for (e = from; e < to; e = e + 1) push(word19(e, n, 1)); endtask
  task p_pop(input integer cnt, input integer n); integer e; for (e = 0; e < cnt; e = e + 1) pop_chk(word19(e, n, 0), "word received without opcode"); endtask
  // Pins of the command that has ended: one frame, the right bits from the first one, IO0 driven and stable.
  task p_pins(input integer dir, input integer units); integer e;
    begin
      `CHK(spi.n_frames - nf19, 1, "chip selects of a data-only command"); `CHK(spi.n_bits, units * cur_wl, "bits of a data-only command"); `CHK(spi.n_edges, 2 * units * cur_wl, "SCLK edges of a data-only command");
      `CHK(spi.n_z, 0, "IO0 not driven"); if (dir == 2) begin `CHK(spi.n_low, 0, "IO0 low in a receive-only command"); end
      else begin for (e = 0; e < units; e = e + 1) `CHK(spi.rx[e], pat(e, 1), "word sent without opcode"); if (!late_first) `CHK(spi.first_bit, pat(0, 1) >> (m_lsb ? 0 : cur_wl - 1) & 1, "IO0 when CS falls");
        `CHK(spi.su_min > (cur_div + 1) * Tser - 0.1, 1, "IO0 stable for half a period before the sample edge"); end
    end
  endtask
  task p_run(input integer dir, input integer n, input string what);
    begin
      nf19 = spi.n_frames; if (dir != 2) p_push(0, ent(n), n); p_cmd(dir, n); finish_op(R_DONE, what); p_pins(dir, n);
      if (dir != 1) p_pop(ent(n), n); rd(A_STS, v); `CHK(v[4:1], 4'b1010, "FIFO flags after a data-only command");
    end
  endtask
  // Send what is left in the TX FIFO; the words must follow number "from" without a gap.
  task p_drain(input integer from, input integer n); integer f;
    begin
      f = from; rd(A_STS, v);
      while (!v[2] && f < from + 70) begin nf19 = spi.n_frames; p_cmd(1, 1); finish_op(R_DONE, "command that empties the TX FIFO"); `CHK(spi.rx[0], pat(f, 1), "word left in the TX FIFO"); f = f + 1; rd(A_STS, v); end
      ne19 = f - from;
    end
  endtask
  task test_019;
    begin
      if (!$value$plusargs("SEC=%d", s19)) s19 = -1; peer = 2; tm_on = 1; if (part == 4 && s19 < 0) s19 = 5;
      for (m19 = (part < 0 || part > 3) ? 0 : part; m19 <= ((part < 0) ? 3 : (part > 3) ? 0 : part); m19 = m19 + 1) begin
        if (s19 < 0 || s19 == 0) begin
          // The shortest cases first: one unit at divisor 0 in every direction.
          for (l19 = 0; l19 < 2; l19 = l19 + 1) for (dir19 = 0; dir19 < 3; dir19 = dir19 + 1) begin p_setup(m19, l19, 4, 0, 0); set_cs(0, 0, 0, 0); p_run(dir19, 1, "one 4-bit word"); end
          for (l19 = 0; l19 < 2; l19 = l19 + 1) for (w19 = 4; w19 <= 32; w19 = w19 + 1) for (dir19 = 0; dir19 < 3; dir19 = dir19 + 1) if (!light || rnd(0, 3) == 0) begin
            p_setup(m19, l19, w19, rnd(0, 3), (dir19 != 1 && rnd(0, 1)) ? rnd(1, 15) : 0);
            k19 = (w19 == 8) ? 4 * DEPTH : DEPTH; p_run(dir19, (rnd(0, 7) == 0) ? k19 : rnd(1, imin(k19, 6)), "data-only command");
            cv_pl[m19 * 174 + l19 * 87 + (w19 - 4) * 3 + dir19] = cv_pl[m19 * 174 + l19 * 87 + (w19 - 4) * 3 + dir19] + 1; end
        end
        if (s19 < 0 || s19 == 1) for (it19 = 0; it19 < (light ? 8 : 24); it19 = it19 + 1) begin
          // TX FIFO empty at the start: CS falls and rises, no bit is clocked, tx_err without done.
          p_setup(m19, rnd(0, 1), rnd(4, 32), rnd(0, 3), (it19 % 2) ? rnd(1, 15) : 0); dir19 = it19 / 2 % 2; nf19 = spi.n_frames;
          p_cmd(dir19, rnd(1, 9)); finish_op(R_TX, "TX FIFO empty at the start"); `CHK(spi.n_frames - nf19, 1, "chip selects without a TX word"); `CHK(spi.n_edges, 0, "SCLK edges without a TX word"); hit(E_PEMPTY);
          rd(A_STS, v); `CHK(v[4], 1, "RX FIFO without a TX word");
          // TX FIFO empty later: the words before it are sent, and in full duplex every one of them is received.
          k19 = rnd(1, imin(DEPTH, 5)); w19 = (cur_wl == 8) ? 4 * k19 : k19; nf19 = spi.n_frames; p_push(0, k19, w19);
          p_cmd(dir19, w19 + rnd(1, 9)); finish_op(R_TX, "TX underflow without opcode"); p_pins(dir19, w19); hit(E_PUND); if (dir19 == 0 && d19 != 0) hit(E_PUNDD);
          if (dir19 == 0) p_pop(k19, w19); rd(A_STS, v); `CHK(v[4:1], 4'b1010, "FIFO flags after a TX underflow");
          p_run(rnd(0, 2), 1, "command after a TX underflow");
        end
        if (s19 < 0 || s19 == 2) for (it19 = 0; it19 < (light ? 6 : 16); it19 = it19 + 1) begin
          // RX FIFO full: the stored words stay, the next one is lost, the command ends with rx_err.
          w19 = rnd(4, 32); if (w19 == 8) w19 = 9; p_setup(m19, rnd(0, 1), w19, imin(stream_div(1) + 2, 60) + rnd(0, 2), (it19 % 2) ? rnd(1, 15) : 0); dir19 = (it19 % 4 < 2) ? 0 : 2; nf19 = spi.n_frames;
          if (dir19 == 0) p_push(0, DEPTH, DEPTH + 2); p_cmd(dir19, DEPTH + 2);
          if (dir19 == 0) for (k19 = DEPTH; k19 < DEPTH + 2; k19 = k19 + 1) begin v = 2; while (v[1]) rd(A_STS, v); push(word19(k19, DEPTH + 2, 1)); end
          finish_op(R_RX, "RX overflow without opcode"); hit(E_POVF); `CHK(spi.n_frames - nf19, 1, "chip selects with an RX overflow"); k19 = spi.n_bits;
          // With divisors this slow the delayed decision still comes inside the word after the lost one.
          if (d19 == 0) begin `CHK(k19, (DEPTH + 1) * w19, "bits until the overflow"); end else `CHK(k19 >= (DEPTH + 1) * w19 && k19 < (DEPTH + 2) * w19, 1, "bits until a delayed overflow");
          p_pop(DEPTH, DEPTH + 2); rd(A_STS, v); `CHK(v[4], 1, "RX FIFO after an overflow");
          if (dir19 == 0) begin
            if (k19 % w19 == 0 && d19 == 0) begin p_drain(DEPTH + 1, DEPTH + 2); `CHK(ne19, 1, "TX words left after an overflow"); end
            else p_drain((k19 + w19 - 1) / w19, DEPTH + 2); end
          p_run(rnd(0, 2), 1, "command after an RX overflow");
        end
        if (s19 < 0 || s19 == 3) for (it19 = 0; it19 < 26; it19 = it19 + 1) begin
          // Illegal settings: fl_err, no pin activity, and the TX FIFO keeps its word.
          p_setup(m19, 0, (it19 % 2) ? 8 : rnd(4, 32), 0, 0); p_push(0, 1, 1); u19 = 32'h8040_0000 | (rnd(0, 1) << 21) | rnd(0, 255); k19 = rnd(1, 9); u19[23] = rnd(0, 1);
          case (it19)
            0, 1, 2, 3, 4, 5, 6: u19 = u19 | ((it19 + 1) << 8);
            7, 8, 9: u19 = u19 | ((it19 - 6) << 11);
            10, 11, 12, 13, 14, 15, 16, 17: u19 = u19 | (1 << (it19 + 3));
            18, 19, 20: k19 = 0;
            21, 22: begin u19[22] = 0; u19[23] = 1; end
            23: begin u19[22] = 0; u19[23] = 1; k19 = 0; end
            24: u19 = u19 | (255 << 13);
            default: begin u19[22] = 0; u19[23] = 1; u19[21] = 0; end
          endcase
          c0 = n_cs; k = spi.n_frames; wr(A_LEN, k19); wr(A_CMD, u19); finish_op(R_FL, "illegal data-only setting"); #(40.0 * Tser); hit(E_PILL);
          `CHK(n_cs - c0, 0, "chip selects of an illegal command"); `CHK(sclk, m19 >> 1, "SCLK of an illegal command"); `CHK(io_oe, 0, "lane enables of an illegal command");
          rd(A_STS, v); `CHK(v[2], 0, "TX FIFO after an illegal command"); nf19 = spi.n_frames; p_cmd(1, 1); finish_op(R_DONE, "legal command after an illegal one"); p_pins(1, 1);
        end
        if (s19 < 0 || s19 == 4) for (it19 = 0; it19 < (light ? 10 : 30); it19 = it19 + 1) begin
          // Flash commands with an opcode, XIP reads and data-only commands one after the other, at every CS timing.
          if (rnd(0, 1)) begin p_setup(rnd(0, 3), rnd(0, 1), rnd(4, 32), rnd(0, 2), rnd(0, 1) ? rnd(1, 15) : 0); p_run(rnd(0, 2), rnd(1, imin(DEPTH, 4)), "data-only command between others"); end
          else begin peer = 0; set_mode((rnd(0, 1)) ? 3 : 0, 0); set_wl(8); set_div(rnd(1, 3)); wr(A_IOC, 0); tm_rxd = 0; set_cs(0, 0, 1, 8); a = rnd(0, FLASH_SZ - 9); read_cmd(8'h03, 0, 3, a, 0, 5); finish_op(R_DONE, "flash read between data-only commands");
            for (j = 0; j < 5; j = j + 1) `CHK(qb[j], refm[a + j], "flash byte between data-only commands");
            if (XSIZE != 0) begin tm_on = DEPTH >= 8; set_xip(1, 8'h0B, 0, 0, 8, 0, 0); xip_flash_read(100, 0); wait_idle; tm_on = 1; end peer = 2; end
        end
      end
      // The longest command, sent and received while software serves both FIFOs.
      if (s19 == 5) begin
        p_setup(0, 0, 8, imin(stream_div(1) * 2, 60), 3); nf19 = spi.n_frames; n = 65535; p_push(0, DEPTH, n); p_cmd(0, n); i = DEPTH; j = 0;
        while (j < ent(n)) begin rd(A_STS, v); if (!v[1] && i < ent(n)) begin push(word19(i, n, 1)); i = i + 1; end if (!v[4]) begin pop_chk(word19(j, n, 0), "word of the longest command"); j = j + 1; end
          else if (!v[0] && j < ent(n) && v[4]) begin rd(A_STS, v); if (v[4]) begin `CHK(j, ent(n), "words received before the longest command ended"); j = n; end end end
        finish_op(R_DONE, "65535 units"); p_pins(0, n); hit(E_PLONG); end
      `CHK(n_te, 0, "pin timing violations"); tm_on = 0; wr(A_IOC, 0); tm_rxd = 0; m_do = 0; set_wl(8); peer = 0; set_cs(0, 1, 1, 4);
    end
  endtask

  // ---------------------------------------------------------------- TEST-020 FIFO levels, DMA requests, SCLK wait
  // +SEC selects one section: 0 DMA with data-only commands, 1 SCLK wait of commands with an opcode, 2 long waits,
  // 3 levels and interrupts, 4 DMA enable, 5 target role, 6 the longest command.
  integer s20, b20, n20, ne20, it20, dir20, ti20, ri20, bi20, lim20, k20, t20, src20 = 0, f20; reg [31:0] v20; reg cnd20;
  reg [31:0] old20 [0:255];
  // Shortest time from a change of a driven lane to the SCLK sample edge.
  realtime t_io20 = 0, su20 = 1.0e9;
  always @(io_o) t_io20 = $realtime;
  always @(negedge cs_any) su20 = 1.0e9;
  always @(sclk) if (cs_any === 1'b0 && ((sclk != m_cpol) != m_cpha) && io_oe != 0 && $realtime - t_io20 < su20) su20 = $realtime - t_io20;
  // SCLK waits only at its idle level and with CS low. A wait is the first one while no unit has been clocked.
  integer n_bad20 = 0; wire first20 = dut.u_serial_core.u_controller_engine.reg_units_left == len_w[15:0];
  always @(posedge clk_ser) if (test_id == 20 && rst_n && dut.u_serial_core.u_controller_engine.reg_sclk_wait && !dut.u_serial_core.u_controller_engine.w_half_tick && dut.u_serial_core.u_controller_engine.reg_tick && dut.u_serial_core.u_controller_engine.reg_serial_phase) begin
    if (sclk !== m_cpol || cs_any !== 1'b0) begin n_bad20 = n_bad20 + 1; if (n_bad20 < 4) $display("  WAIT FAIL %0t: SCLK %b CS %b", $time, sclk, cs_any); end
    if (dut.u_serial_core.u_controller_engine.reg_tx_on && dut.u_serial_core.u_controller_engine.reg_tx_empty) hit(first20 ? E_WTX1 : E_WTX);
    if (dut.u_serial_core.u_controller_engine.reg_rx_on && dut.u_serial_core.u_controller_engine.reg_rx_stall) hit(first20 ? E_WRX1 : E_WRX);
  end
  function integer pick_b(input integer top); integer e; begin e = 1; while (e < top && rnd(0, 2) != 0) e = e * 2; pick_b = (rnd(0, 3) == 0) ? top : e; end endfunction
  // Every fifth run has a half period long enough for the FIFO flags to settle before the next SCLK edge.
  // A deep FIFO takes the short end of the range, because its transfers are long.
  function integer div20(input integer it); div20 = (it % 5 == 2) ? ((DEPTH > 16) ? rnd(6, 8) : rnd(8, 14)) : rnd(0, 1) ? 0 : rnd(1, 3); endfunction
  // Word i of the running transfer. In target role every FIFO word is one SPI word.
  function [31:0] tx20(input integer i); tx20 = (src20 == 2) ? pat(i, 1) : word19(i, n20, 1); endfunction
  function [31:0] rx20(input integer i); rx20 = (src20 == 2) ? pat(i, 0) : word19(i, n20, 0); endfunction
  // In a transfer of many bursts about six of them are late, otherwise two of three.
  // A delay stays below 60 us, because the hang check allows 200 us without progress.
  integer den20 = 0;
  task late20; if (lim20 > 0 && (den20 < 10 ? rnd(0, 2) != 0 : rnd(1, den20) <= 6)) #(rnd(0, imin(lim20, 60_000)) * 1.0); endtask
  // The acknowledge comes in the last access of the burst or later.
  task ack20(input integer x); begin #(rnd(0, 4) * Tapb); @(posedge clk_apb); #0.1; if (x) dma_rx_ack = 1; else dma_tx_ack = 1; @(posedge clk_apb); #0.1; dma_rx_ack = 0; dma_tx_ack = 0; end endtask
  // DMA with one channel per direction on the one APB: b20 words for every request.
  task dma20(input integer nt, input integer nr); reg w; integer q;
    begin
      ti20 = 0; ri20 = 0;
      while (ti20 < nt || ri20 < nr) begin
        if (dma_tx_req && ti20 < nt && (!dma_rx_req || ri20 >= nr || rnd(0, 1))) begin
          late20; w = rnd(0, 1);
          for (q = 0; q < b20; q = q + 1) begin if (w && q == b20 - 1) ack_with = 2'b01; push(tx20(ti20)); ti20 = ti20 + 1; end
          if (!w) ack20(0);
        end else if (dma_rx_req && ri20 < nr) begin
          late20; w = rnd(0, 1);
          for (q = 0; q < b20; q = q + 1) begin if (w && q == b20 - 1) ack_with = 2'b10; pop_chk(rx20(ri20), "word read by the DMA"); ri20 = ri20 + 1; end
          if (!w) ack20(1);
        end else @(posedge clk_apb);
      end
    end
  endtask
  task thr20(input integer b); wr(A_THR, (b << 16) | (DEPTH - b)); endtask
  task lvl20(input integer t, input integer r, input string what); begin #(8.0 * Tapb + 8.0 * Tser); rd_chk(A_LVL, (r << 16) | t, what); end endtask
  task dev_cfg20(input integer mode, input integer fmt, input rdn);
    begin
      peer = 1; m_qpi = (fmt == 5); dev.cfg_cpol = m_cpol; dev.cfg_cpha = m_cpha; dev.cfg_lsb = m_lsb; dev.cfg_rd = rdn; dev.cfg_wl = cur_wl; dev.cfg_lop = m_qpi ? 4 : 1; dev.cfg_lad = alanes(fmt);
      dev.cfg_lda = dlanes(fmt); dev.cfg_mbits = 0; dev.t_v = d19 * Tser + 0.3;
      for (t20 = 0; t20 < n20 + 8; t20 = t20 + 1) dev.tx[t20] = pat(t20, 0);
    end
  endtask
  task test_020;
    begin
      if (!$value$plusargs("SEC=%d", s20)) s20 = (part == 4) ? 6 : -1; m19 = (part < 0 || part > 3) ? rnd(0, 3) : part; n_lv = 0; late_first = 1; raw_all = 1; lim20 = 0;
      // Data-only commands in all directions, both FIFOs served by a DMA that is often late.
      if (s20 < 0 || s20 == 0) for (it20 = 0; it20 < (light ? (DEPTH > 16) ? 12 : 18 : 48); it20 = it20 + 1) begin
        peer = 2; src20 = 0; if (part < 0) m19 = it20 % 4; dir20 = it20 % 3; p_setup(m19, rnd(0, 1), rnd(0, 2) ? rnd(4, 32) : 8, div20(it20), rnd(0, 1) ? rnd(1, 15) : 0); wr(A_IOC, 32'h100 | d19);
        b20 = (it20 < 3) ? 1 : (it20 < 6) ? DEPTH : (it20 < 9 && DEPTH > 2) ? DEPTH / 2 : pick_b(DEPTH); ne20 = b20 * rnd(1, imax(2, 3 * DEPTH / b20)); if (ne20 > 120) ne20 = b20 * (120 / b20);
        n20 = (cur_wl == 8) ? 4 * ne20 : ne20; thr20(b20); lim20 = (it20 % 4 == 3) ? 0 : (it20 % 4 == 2) ? 20 * Tapb : 3.0 * DEPTH * ((cur_wl == 8) ? 32 : cur_wl) * 2 * (cur_div + 1) * Tser;
        den20 = ne20 / b20; nf19 = spi.n_frames; v20 = (dir20 == 0) ? 3 : (dir20 == 1) ? 1 : 2; if (rnd(0, 1)) begin wr(A_DMA, v20); p_cmd(dir20, n20); end else begin p_cmd(dir20, n20); wr(A_DMA, v20); end
        dma20((dir20 == 2) ? 0 : ne20, (dir20 == 1) ? 0 : ne20); wait_idle; wr(A_DMA, 0); rd(A_RAW, v); `CHK(v[3:0], R_DONE, "sticky causes of a DMA transfer"); wr(A_RAW, 32'hF);
        p_pins(dir20, n20); lvl20(0, 0, "levels after a DMA transfer"); `CHK(su20 > (cur_div + 1) * Tser - 0.1, 1, "half a period from data to the sample edge");
        k20 = m19 * 9 + dir20 * 3 + ((b20 == 1) ? 0 : (b20 == DEPTH) ? 2 : 1); cv_dma[k20] = cv_dma[k20] + 1; den20 = 0;
      end
      // Commands with an opcode in every format and SPI mode; software serves the FIFO late at every word.
      if (s20 < 0 || s20 == 1) for (it20 = 0; it20 < (light ? (DEPTH > 16) ? 12 : 24 : 72); it20 = it20 + 1) begin
        if (part < 0) m19 = it20 / 12 % 4; f20 = it20 % 6; dir20 = it20 / 6 % 2;
        p_setup(m19, rnd(0, 1), (f20 != 0 || rnd(0, 1)) ? 8 : rnd(4, 32), div20(it20), rnd(0, 1) ? rnd(1, 15) : 0); wr(A_IOC, 32'h100 | d19);
        ne20 = rnd(1, 2 * imin(DEPTH, 16) + 2); n20 = (cur_wl == 8) ? 4 * ne20 - rnd(0, 3) : ne20; dev_cfg20(m19, f20, dir20); dev.cfg_abits = rnd(0, 1) ? 24 : 0; dev.cfg_dummy = rnd(0, 1) ? 4 : 0; op = rnd32(0); a = rnd32(0) & 32'hFF_FFFF;
        lim20 = (it20 % 5 == 4) ? 0 : 2 * (cur_div + 1) * Tser * ((cur_wl == 8) ? 32 : cur_wl) / dlanes(f20) * (rnd(0, 1) ? 2 : DEPTH + 2); if (dir20 == 0) for (ti20 = 0; ti20 < rnd(0, 1) && ti20 < ne20; ti20 = ti20 + 1) push(tx20(ti20));
        else ti20 = 0; cmd(op, f20, dir20, dev.cfg_abits / 8, a, dev.cfg_dummy, n20);
        if (dir20) begin for (ri20 = 0; ri20 < ne20; ri20 = ri20 + 1) begin late20; v = 16; while (v[4]) rd(A_STS, v); pop_chk(rx20(ri20), "word read late"); end end
        else while (ti20 < ne20) begin late20; v = 2; while (v[1]) rd(A_STS, v); push(tx20(ti20)); ti20 = ti20 + 1; end
        wait_idle; rd(A_RAW, v); `CHK(v[3:0], R_DONE, "sticky causes of a command that waited"); wr(A_RAW, 32'hF); `CHK(dev.got_op, op, "opcode before a wait"); if (dev.cfg_abits != 0) `CHK(dev.got_addr, a, "address before a wait");
        `CHK(dev.n_edges, 8 / dev.cfg_lop + dev.cfg_abits / alanes(f20) + dev.cfg_dummy + n20 * cur_wl / dlanes(f20), "SCLK cycles with waits"); `CHK(dev.n_units, n20, "units with waits");
        if (!dir20) for (t20 = 0; t20 < n20; t20 = t20 + 1) `CHK(dev.rx[t20], pat(t20, 1), "unit sent with waits"); lvl20(0, 0, "levels after a command that waited");
        `CHK(su20 > (cur_div + 1) * Tser - 0.1, 1, "half a period from data to the sample edge"); cv_wt[f20 * 8 + m19 * 2 + dir20] = cv_wt[f20 * 8 + m19 * 2 + dir20] + 1; #(dev.t_v + Tser);
      end
      // Long waits: nothing moves on the pins, busy stays, no cause is set; then every word is there.
      if (s20 < 0 || s20 == 2) for (it20 = 0; it20 < (light ? 8 : 24); it20 = it20 + 1) begin
        peer = 2; src20 = 0; if (part < 0) m19 = it20 / 2 % 4; p_setup(m19, rnd(0, 1), rnd(4, 32), div20(it20), rnd(0, 1) ? rnd(1, 15) : 0); if (cur_wl == 8) set_wl(9); mask19 = wmask(cur_wl); spi.cfg_wl = cur_wl; wr(A_IOC, 32'h100 | d19); lim20 = 0;
        // The RX FIFO takes exactly PARA_FIFO_DEPTH words without help.
        n20 = DEPTH; p_cmd(2, n20); wait_idle; rd(A_RAW, v); `CHK(v[3:0], R_DONE, "read that fills the RX FIFO"); wr(A_RAW, 32'hF); lvl20(0, DEPTH, "level of a full RX FIFO"); for (t20 = 0; t20 < DEPTH; t20 = t20 + 1) old20[t20] = rx20(t20);
        dir20 = it20 % 2; n20 = rnd(1, 2 * DEPTH); key19 = rnd32(0); nf19 = spi.n_frames;
        if (rnd(0, 1)) begin p_cmd(dir20 ? 2 : 0, n20); #(3000.0 * Tser); `CHK(spi.n_edges, 0, "SCLK edges before there is room"); end
        else begin                                   // a read with an opcode waits after its command phases
          dir20 = 1; dev_cfg20(m19, 0, 1); dev.cfg_abits = 24; dev.cfg_dummy = rnd(0, 1) * 4; op = rnd32(0); cmd(op, 0, 1, 3, 0, dev.cfg_dummy, n20); #(3000.0 * Tser); `CHK(dev.n_edges, 32 + dev.cfg_dummy, "SCLK cycles before there is room"); end
        `CHK(cs_any, 0, "CS in a wait"); `CHK(sclk, m_cpol, "SCLK in a wait"); rd(A_STS, v); `CHK(v[0], 1, "busy in a wait"); rd(A_RAW, v); `CHK(v[3:0], 0, "causes in a wait");
        ti20 = 0; ri20 = -DEPTH;
        while (ri20 < n20) begin rd(A_STS, v); if (!dir20 && !v[1] && ti20 < n20 && rnd(0, 1)) begin push(tx20(ti20)); ti20 = ti20 + 1; end if (!v[4]) begin pop_chk((ri20 < 0) ? old20[ri20 + DEPTH] : rx20(ri20), "word after a long wait"); ri20 = ri20 + 1; end end
        wait_idle; rd(A_RAW, v); `CHK(v[3:0], R_DONE, "causes after a long wait"); wr(A_RAW, 32'hF); if (peer == 2) p_pins(dir20 ? 2 : 0, n20); #(dev.t_v + Tser);
        // Nothing to send: CS is low and SCLK does not move until the word comes.
        peer = 2; p_setup(m19, rnd(0, 1), rnd(4, 32), rnd(0, 2), 0); wr(A_IOC, 32'h100); n20 = 1; nf19 = spi.n_frames; p_cmd(1, 1); #(1000.0 * Tser); `CHK(spi.n_edges, 0, "SCLK edges before the first word"); `CHK(cs_any, 0, "CS before the first word");
        push(tx20(0)); wait_idle; rd(A_RAW, v); `CHK(v[3:0], R_DONE, "causes after the first word"); wr(A_RAW, 32'hF); p_pins(1, 1); lvl20(0, 0, "levels after the waits");
      end
      // Levels, thresholds and interrupts, controller idle.
      if (s20 < 0 || s20 == 3) for (it20 = 0; it20 < (light ? 12 : 40); it20 = it20 + 1) begin
        peer = 2; src20 = 0; p_setup(rnd(0, 3), 0, 9, 0, 0); lim20 = 0; k20 = (it20 % 4 == 0) ? DEPTH : rnd(0, DEPTH); b20 = (it20 % 4 == 1) ? 0 : (it20 % 4 == 2) ? DEPTH : rnd(0, DEPTH);
        // RX: k20 words received, compared with thresholds around the level.
        if (k20 != 0) begin n20 = k20; p_cmd(2, k20); wait_idle; wr(A_RAW, 32'hF); end
        for (t20 = 0; t20 < k20; t20 = t20 + 1) old20[t20] = rx20(t20); wr(A_IEN, 32'h20);
        for (j = 0; j < 7; j = j + 1) begin
          case (j) 0: v20 = 0; 1: v20 = 1; 2: v20 = k20; 3: v20 = k20 + 1; 4: v20 = DEPTH; 5: v20 = 32'hFFFF; default: v20 = rnd(0, DEPTH); endcase
          wr(A_THR, v20 << 16); lvl20(0, k20, "RX level"); cnd20 = (v20 != 0) && (k20 >= v20); if (v20 == 0) hit(E_RTHR0);
          rd_chk(A_RAW, {cnd20, 5'h10}, "raw levels against rx_thr"); rd_chk(A_ISTS, {cnd20, 5'h0}, "RX level status"); `CHK(irq, cnd20, "RX level interrupt"); if (cnd20) hit(E_IRXL);
          wr(A_RAW, 32'h3F); rd_chk(A_RAW, {cnd20, 5'h10}, "raw levels after W1C");
        end
        for (t20 = 0; t20 < k20; t20 = t20 + 1) pop_chk(old20[t20], "word counted by the level"); wr(A_THR, 0);
        // TX: b20 words written.
        for (t20 = 0; t20 < b20; t20 = t20 + 1) push(rnd32(0)); wr(A_IEN, 32'h10);
        for (j = 0; j < 7; j = j + 1) begin
          case (j) 0: v20 = 0; 1: v20 = b20; 2: v20 = (b20 == 0) ? 0 : b20 - 1; 3: v20 = DEPTH; 4: v20 = 32'hFFFF; 5: v20 = DEPTH - 1; default: v20 = rnd(0, DEPTH); endcase
          wr(A_THR, v20); lvl20(b20, 0, "TX level"); cnd20 = (b20 <= v20); rd_chk(A_RAW, {cnd20, 4'h0}, "raw levels against tx_thr"); rd_chk(A_ISTS, {cnd20, 4'h0}, "TX level status"); `CHK(irq, cnd20, "TX level interrupt"); if (cnd20) hit(E_ITXL);
        end
        // Injection holds the raw bit and the interrupt, but asks for no DMA burst; it is not an edge.
        wr(A_THR, 0); wr(A_IEN, 32'h30); wr(A_DMA, 3); wr(A_INJ, 32'h30); #(12.0 * Tapb); rd_chk(A_RAW, 32'h30, "raw levels with injection"); `CHK(irq, 1, "interrupt with injection"); wr(A_RAW, 32'h3F); rd_chk(A_ISTS, 32'h30, "injection after W1C");
        `CHK(dma_rx_req, 0, "RX request with injection"); `CHK(dma_tx_req, (b20 == 0), "TX request with injection"); hit(E_LINJ); wr(A_INJ, 0); wr(A_DMA, 0); #(4.0 * Tapb); rd_chk(A_RAW, (b20 == 0) ? 32'h10 : 0, "raw levels after injection"); wr(A_IEN, 0);
        if (b20 != 0) begin wr(A_LEN, b20); m_do = 1; wr(A_CMD, 32'h8040_0000); wait_idle; wr(A_RAW, 32'hF); end lvl20(0, 0, "levels at the end");
      end
      // DMA enable: words written just before it, cleared and reset during a request, acknowledge without a request.
      if (s20 < 0 || s20 == 4) for (it20 = 0; it20 < (light ? 16 : 48); it20 = it20 + 1) begin
        peer = 2; src20 = 0; p_setup(rnd(0, 3), 0, 9, 0, 0); k20 = rnd(1, DEPTH); v20 = rnd(0, DEPTH - 1); wr(A_THR, v20); #(10.0 * Tapb);
        `CHK(dma_tx_req, 0, "request without an enable"); ack20(0); ack20(1);
        for (t20 = 0; t20 < k20; t20 = t20 + 1) push(rnd32(0)); wr(A_DMA, 1); #(14.0 * Tapb); `CHK(dma_tx_req, k20 <= v20, "TX request after the enable");
        if (dma_tx_req) begin
          case (it20 % 3)
            0: begin wr(A_DMA, 0); #(2.0 * Tapb); `CHK(dma_tx_req, 0, "request after the enable was cleared"); hit(E_DCLR); for (t20 = k20; t20 <= v20 && t20 < DEPTH; t20 = t20 + 1) push(rnd32(0)); wr(A_DMA, 1); #(14.0 * Tapb); `CHK(dma_tx_req, 0, "request with a stale level"); end
            1: begin #(rnd(0, 20) * Tapb); `CHK(dma_tx_req, 1, "request without an acknowledge"); for (t20 = k20; t20 <= v20 && t20 < DEPTH; t20 = t20 + 1) push(rnd32(0)); #(12.0 * Tapb); `CHK(dma_tx_req, 1, "request while the level changes"); ack20(0); `CHK(dma_tx_req, 0, "request after the acknowledge"); #(14.0 * Tapb); `CHK(dma_tx_req, 0, "request above the threshold"); end
            default: begin rst_n = 0; #0.5; `CHK({dma_tx_req, dma_rx_req}, 0, "requests in reset"); hit(E_DRST); end
          endcase
        end else begin ack20(0); #(14.0 * Tapb); `CHK(dma_tx_req, 0, "request after an idle acknowledge"); hit(E_DIDLE); end
        do_reset; cur_wl = 8; #(10.0 * Tapb); `CHK({dma_tx_req, dma_rx_req}, 0, "requests after a reset"); rd_chk(A_THR, 0, "thresholds after a reset"); rd_chk(A_DMA, 0, "DMA enables after a reset"); lvl20(0, 0, "levels after a reset");
      end
      // Target role: the external controller does not wait, so the clock leaves time for the DMA.
      if (s20 < 0 || s20 == 5) for (it20 = 0; it20 < (light ? 6 : 16); it20 = it20 + 1) begin
        src20 = 2; if (part < 0) m19 = it20 % 4; w19 = rnd(4, 32); key19 = rnd32(0); mask19 = wmask(w19); b20 = (it20 % 2) ? 1 : pick_b(DEPTH / 2); ne20 = b20 * rnd(1, imax(1, 3 * DEPTH / b20)); if (ne20 > 100) ne20 = b20 * (100 / b20);
        tgt_setup(m19, rnd(0, 1), w19); h_half = (50.0 * Tapb) / w19 * 2.0 + 2.0 * Tapb; lim20 = 4 * Tapb; thr20(b20); v20 = rnd32(0) & mask19; wr(A_HEAD, v20); wr(A_DMA, 3);
        for (t20 = 0; t20 <= ne20; t20 = t20 + 1) h_tx[t20] = pat(t20, 0);
        fork dma20(ne20, ne20); begin wait (mtp[1] - mto[1] >= imin(ne20, DEPTH)); #(10.0 * Tapb); host_cs(1); host_bits(0, ne20 * w19); end join
        host_cs(0); wr(A_DMA, 0); wait_idle; rd(A_RAW, v); `CHK(v[3:0], R_DONE, "sticky causes of a target frame with DMA"); for (t20 = 0; t20 < ne20; t20 = t20 + 1) `CHK(h_rx[t20] & mask19, (t20 == 0) ? v20 : pat(t20 - 1, 1), "target word sent by the DMA");
        rd(A_LVL, v); `CHK(v[31:16], 0, "target RX level after the frame"); k20 = 36 + m19 * 2 + (b20 != 1); cv_dma[k20] = cv_dma[k20] + 1;
        to_ctrl; do_reset; cur_wl = 8; h_half = 20.0; src20 = 0;
      end
      // The longest command in full duplex at the highest rate: SCLK waits for the DMA again and again.
      if (s20 == 6) begin
        peer = 2; src20 = 0; p_setup(rnd(0, 3), 0, 8, 0, 5); wr(A_IOC, 32'h105); n20 = 65535; ne20 = 16384; b20 = DEPTH; thr20(b20); lim20 = 0; nf19 = spi.n_frames; wr(A_DMA, 3); p_cmd(0, n20); dma20(ne20, ne20);
        wait_idle; wr(A_DMA, 0); rd(A_RAW, v); `CHK(v[3:0], R_DONE, "causes of the longest DMA transfer"); wr(A_RAW, 32'hF); p_pins(0, n20); hit(E_DLONG); end
      `CHK(n_bad20, 0, "SCLK or CS moved in a wait"); `CHK(n_lv, 0, "levels against the scoreboard"); late_first = 0; raw_all = 0; wr(A_IOC, 0); tm_rxd = 0; m_do = 0; peer = 0;
    end
  endtask

  // ---------------------------------------------------------------- safety tests
  integer n_pads = 0;                                // pads not released in fail-stop
`include "tb_qspi_safety.svh"
`ifdef SAFE
  always @(n_late or n_rel) n_pads = n_late + n_rel;
`endif

  // ---------------------------------------------------------------- control
  initial begin
    if (!$value$plusargs("TEST=%d", test_id)) test_id = 1; if (!$value$plusargs("SEED=%d", seed0)) seed0 = 1; if (!$value$plusargs("PART=%d", part)) part = -1; if (!$value$plusargs("LIGHT=%d", light)) light = 0;
    seed = seed0 * 7919 + test_id * 16 + part; sb_seed = seed + 1;
    #1; $display("RUN TEST-%03d part %0d seed %0d clk %0d AW%0d DW%0d ID%0d MAXB%0d NCS%0d DEPTH%0d XSIZE%0h ASIL%0d", test_id, part, seed0, clkset, AW, DW, IDW, MAXB, NCS, DEPTH, XSIZE, ASIL);
`ifdef VERILATOR
    // Two-state simulation starts the reset synchronizers at 0, so the first reset of the target domain has no falling
    // edge, and SCLK does not run during reset: flops with a non-zero reset value would keep 0. A second reset has the edge.
    do_reset;
`endif
    do_reset;
    case (test_id)
      1: test_001; 2: test_002; 3: test_003; 4: test_004; 5: test_005; 6: test_006; 7: test_007; 8: test_008; 9: test_009; 10: test_010;
      11: test_011; 12: test_012; 13: test_013; 14: test_014; 15: test_015; 16: test_016; 17: test_017; 18: test_018; 19: test_019; 20: test_020; 21: test_021;
`ifdef SAFE
      23: test_023; 24: test_024; 25: test_025; 26: test_026; 27: test_027; 28: test_028; 31: test_031; 32: test_032;
`ifdef SAFE2
      29: test_029; 30: test_030;
`endif
`endif
      default: errors = errors + 1;
    endcase
    #(50.0 * (Tapb + Taxi + Tser)); report(0);
  end
  initial begin #30_000_000; $display("  TIMEOUT"); report(1); end
  // A hung design fails at once: 200 us without a pin edge, an AXI handshake or an APB access other than polling STS.
  realtime t_prog = 0;
  always @(cs_n or sclk or h_cs_n or h_sclk or rst_n) t_prog = $realtime;
  always @(posedge clk_axi) if ((arvalid && arready) || (rvalid && rready) || (awvalid && awready) || (wvalid && wready) || (bvalid && bready)) t_prog = $realtime;
  always @(posedge clk_apb) if (psel && penable && pready && (pwrite || paddr != A_STS)) t_prog = $realtime;
  always #1000 if ($realtime - t_prog > t_lim) begin $display("  CHECK FAIL %0d: no progress for %.0f us, the design hangs", $time, t_lim / 1000.0); report(1); end
  task report(input to);
    begin
      cov_print;
      $display("SVA sva001 %0d sva_apb %0d sva002_003 %0d r_beats %0d b %0d apb %0d commands %0d edges %0d sva004 %0d dma %0d", sva1.n_err, sva_apb.n_err, sva23.n_err, sva1.n_r, sva1.n_b, sva_apb.n_xfer, sva23.n_cmd, sva23.n_edge, sva4t.n_err + sva4r.n_err, sva4t.n_req + sva4r.n_req);
      if (to || errors + sva1.n_err + sva_apb.n_err + sva23.n_err + sva4t.n_err + sva4r.n_err + n_lv + n_alm + n_pads != 0 || checks < 10)
        $display("RESULT TEST-%03d FAIL errors %0d checks %0d%s", test_id, errors + sva1.n_err + sva_apb.n_err + sva23.n_err + sva4t.n_err + sva4r.n_err + n_lv + n_alm + n_pads, checks, to ? " timeout" : "");
      else $display("RESULT TEST-%03d PASS checks %0d", test_id, checks);
      $finish;
    end
  endtask
endmodule
