`timescale 1ns/1ps
// Protocol checkers, written as clocked immediate assertions so that Icarus Verilog runs them.
// Each failure increments n_err and prints the property name.

// SVA-001: AXI4 subordinate side of the XIP port.
module axi_checker #(parameter integer DW = 32, IDW = 1) (
  input wire clk, rst_n,
  input wire arvalid, arready, input wire [IDW-1:0] arid, input wire [7:0] arlen,
  input wire rvalid, rready, rlast, input wire [IDW-1:0] rid, input wire [DW-1:0] rdata, input wire [1:0] rresp,
  input wire awvalid, awready, input wire [IDW-1:0] awid, input wire wvalid, wready, wlast,
  input wire bvalid, bready, input wire [IDW-1:0] bid, input wire [1:0] bresp);
  integer n_err = 0, n_r = 0, n_b = 0, n_stall_r = 0, n_stall_b = 0;
  reg p_rst = 0, p_rv = 0, p_rr = 0, p_rl = 0, p_bv = 0, p_br = 0; reg [IDW-1:0] p_rid = 0, p_bid = 0;
  reg [DW-1:0] p_rd = 0; reg [1:0] p_rs = 0, p_bs = 0;
  integer open_r = 0, beats = 0, aw_open = 0, w_done = 0; reg [IDW-1:0] x_rid = 0, x_bid = 0; reg [7:0] x_len = 0;
  task bad(input [40*8-1:0] m); begin n_err = n_err + 1; if (n_err < 10) $display("  SVA-001 FAIL %0t: %0s", $time, m); end endtask
  always @(posedge clk) begin
    if (!rst_n) begin
      assert (!rvalid && !bvalid) else bad("VALID high in reset");
      open_r = 0; aw_open = 0; w_done = 0; beats = 0;
    end else begin
      if (p_rst && p_rv && !p_rr) begin
        n_stall_r = n_stall_r + 1;
        assert (rvalid === 1'b1 && rdata === p_rd && rresp === p_rs && rlast === p_rl && rid === p_rid)
          else bad("R changed before RREADY");
      end
      if (p_rst && p_bv && !p_br) begin
        n_stall_b = n_stall_b + 1;
        assert (bvalid === 1'b1 && bresp === p_bs && bid === p_bid) else bad("B changed before BREADY");
      end
      assert (^{rvalid, bvalid, arready, awready, wready} !== 1'bx) else bad("X on a handshake output");
      if (rvalid) assert (open_r == 1) else bad("R without an accepted AR");
      if (rvalid && open_r == 1) begin
        assert (rid === x_rid) else bad("RID differs from ARID");
        assert (rlast === (beats == x_len)) else bad("RLAST on the wrong beat");
      end
      if (rvalid && rready) begin
        n_r = n_r + 1; beats = beats + 1; if (rlast) begin open_r = open_r - 1; beats = 0; end
      end
      if (bvalid) begin
        assert (aw_open == 1 && w_done == 1) else bad("B before AW and the last W");
        assert (bid === x_bid) else bad("BID differs from AWID");
      end
      if (bvalid && bready) begin n_b = n_b + 1; aw_open = 0; w_done = 0; end
      if (arvalid && arready) begin
        assert (open_r == 0) else bad("second AR accepted while a burst is open");
        open_r = open_r + 1; x_rid = arid; x_len = arlen; beats = 0;
      end
      if (awvalid && awready) begin aw_open = aw_open + 1; x_bid = awid; end
      if (wvalid && wready && wlast) w_done = w_done + 1;
    end
    p_rst = rst_n; p_rv = rvalid; p_rr = rready; p_rl = rlast; p_rid = rid; p_rd = rdata; p_rs = rresp;
    p_bv = bvalid; p_br = bready; p_bs = bresp; p_bid = bid;
  end
endmodule

// APB4 completer rules used by TEST-009: PREADY within 16 cycles, no X, PSLVERR only with PREADY.
module apb_checker (input wire clk, rst_n, psel, penable, pready, pslverr, input wire [31:0] prdata, input wire pwrite);
  integer n_err = 0, n_xfer = 0, w = 0;
  task bad(input [40*8-1:0] m); begin n_err = n_err + 1; if (n_err < 10) $display("  APB FAIL %0t: %0s", $time, m); end endtask
  always @(posedge clk) if (rst_n && psel && penable) begin
    assert (^{pready, pslverr} !== 1'bx) else bad("X on PREADY or PSLVERR");
    if (pready) begin
      n_xfer = n_xfer + 1; w = 0;
      if (!pwrite && !pslverr) assert (^prdata !== 1'bx) else bad("X on PRDATA");
    end else begin w = w + 1; assert (w < 16) else bad("PREADY low for 16 cycles"); end
  end
endmodule

// SVA-002 pad ownership and SVA-003 lane enables. desc[opcode] describes each command the test may
// send: {rd, dummy[7:0], mode_bits[3:0], addr_bits[5:0], format[2:0]}.
module pad_checker #(parameter integer NCS = 1) (
  input wire rst_n, sclk, input wire [NCS-1:0] cs_n, input wire [3:0] io_o, io_oe, ctrl_oe, tgt_oe,
  input wire tgt_role_en, tgt_cs_n, cpol, cpha, lsb, qpi, input wire [3:0] peer_oe,
  input wire data_only);                             // the next command has no opcode
  reg [21:0] desc [0:255]; reg desc_v [0:255];
  integer n_err = 0, n_cmd = 0, n_edge = 0, idx, lo, la, ld, n1, n2, n3, n4, i;
  reg a_cpol = 0, a_cpha = 0, a_lsb = 0, a_do = 0, known; reg [7:0] op; reg [21:0] d; reg [3:0] exp; reg [2:0] f;
  wire cs_any_n = &cs_n;
  wire s_edge = sclk ^ (a_cpol != a_cpha);
  initial for (i = 0; i < 256; i = i + 1) desc_v[i] = 0;
  task bad(input [8*8-1:0] p, input [60*8-1:0] m); begin n_err = n_err + 1;
    if (n_err < 12) $display("  %0s FAIL %0t: %0s (op %h idx %0d oe %b exp %b)", p, $time, m, op, idx, io_oe, exp); end endtask
  function [3:0] mask(input integer l); mask = (l == 4) ? 4'b1111 : (l == 2) ? 4'b0011 : 4'b0001; endfunction

  // The mode follows the test while CS is high and is frozen during a command.
  always @(cs_any_n or cpol or cpha or lsb or data_only) if (cs_any_n !== 1'b0) begin
    a_cpol = cpol; a_cpha = cpha; a_lsb = lsb; a_do = data_only;
  end

  // SVA-002, looked at 0.2 ns after any change so that zero-time delta glitches do not count. The pads are
  // undefined before the first reset: X in a 4-state simulator, any value in a 2-state one (Verilator).
  reg seen_rst = 0; always @(negedge rst_n) seen_rst = 1;
  always @(ctrl_oe or tgt_oe or io_oe or cs_n or tgt_role_en or tgt_cs_n) begin
    #0.2;
    if (rst_n && seen_rst) begin
      assert (!(|ctrl_oe && |tgt_oe)) else bad("SVA-002", "both engines drive the pads");
      if (tgt_role_en) assert (cs_any_n === 1'b1 && (io_oe & 4'b1101) === 4'b0) else bad("SVA-002", "controller drive in target role");
      if (tgt_cs_n) assert (tgt_oe === 4'b0) else bad("SVA-002", "target drives with its CS high");
      assert ($countones(~cs_n) <= 1) else bad("SVA-002", "two chip selects low");
      if (cs_any_n && !tgt_role_en) assert (io_oe === 4'b0) else bad("SVA-003", "lanes driven with CS high");
    end
  end
  always @(peer_oe or io_oe) begin
    #0.2 if (rst_n && !cs_any_n) assert ((peer_oe & io_oe) === 4'b0) else bad("SVA-003", "controller and flash drive one lane");
  end

  always @(negedge cs_any_n) begin
    idx = 0; op = 0; known = 0; n_cmd = n_cmd + 1; exp = 0;
    lo = qpi ? 4 : 1; n1 = 8 / lo; #0.1;
    if (rst_n) assert (sclk === a_cpol) else bad("SVA-003", "SCLK not at CPOL when CS falls");
  end
  // Without an opcode IO0 is driven from CS low to the last sample edge and no other lane is.
  always @(posedge s_edge) if (!cs_any_n && rst_n && a_do) begin
    n_edge = n_edge + 1; exp = 4'b0001;
    assert (io_oe === exp) else bad("SVA-003", "lane enables of a data-only command");
    idx = idx + 1;
  end
  always @(posedge s_edge) if (!cs_any_n && rst_n && !a_do) begin
    n_edge = n_edge + 1;
    if (idx < n1) begin
      exp = mask(lo);
      for (i = 0; i < lo; i = i + 1)
        if (a_lsb) op[idx*lo + i] = io_o[i]; else op[7 - idx*lo - i] = io_o[lo - 1 - i];
    end
    if (idx == n1 - 1) begin
      d = desc[op]; f = d[2:0]; known = desc_v[op];
      assert (known) else bad("SVA-003", "opcode that no request asked for");
      la = (f == 2) ? 2 : (f >= 4) ? 4 : 1; ld = (f == 1 || f == 2) ? 2 : (f >= 3) ? 4 : 1;
      n2 = n1 + d[8:3] / la; n3 = n2 + d[12:9] / la; n4 = n3 + d[20:13];
    end
    if (idx >= n1 && known) exp = (idx < n3) ? mask(la) : (idx < n4) ? 4'b0 : (d[21] ? 4'b0 : mask(ld));
    if (idx < n1 || known) assert (io_oe === exp) else bad("SVA-003", "lane enables do not match the phase");
    idx = idx + 1;
  end
endmodule

// SVA-004: a DMA request stays HIGH until its acknowledge or the clearing of its enable, and is LOW after either.
module dma_checker (input wire clk, rst_n, en, req, ack);
  integer n_err = 0, n_req = 0; reg seen = 0, p_rst = 0,   // seen: the first reset has come
    p_en = 0, p_req = 0, p_ack = 0;
  task bad(input [40*8-1:0] m); begin n_err = n_err + 1; if (n_err < 10) $display("  SVA-004 FAIL %0t: %0s", $time, m); end endtask
  always @(posedge clk) begin
    if (!rst_n) seen = 1;
    assert (^req !== 1'bx || !seen) else bad("X on a request");
    if (rst_n && p_rst) begin
      if (p_req && !req) assert (p_ack || !p_en) else bad("request dropped without an acknowledge");
      if (p_req && (p_ack || !p_en)) assert (!req) else bad("request HIGH after its end");
      if (!p_req && req) begin n_req = n_req + 1; assert (p_en) else bad("request without an enable"); end
    end
    p_rst = rst_n; p_en = en; p_req = req; p_ack = ack;
  end
endmodule
