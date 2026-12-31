// Shared environment of tb_qspi: clocks, DUT, peripherals, checkers, bus drivers, coverage.
  localparam [15:0] A_CTRL = 16'h00, A_CLKDIV = 16'h04, A_FRAME = 16'h08, A_XIP_CFG = 16'h0C,
                    A_XIP_MODE = 16'h10, A_CMD = 16'h14, A_ADDR = 16'h18, A_LEN = 16'h1C,
                    A_STS = 16'h20, A_RAW = 16'h24, A_IEN = 16'h28, A_INJ = 16'h2C, A_ISTS = 16'h30,
                    A_CS = 16'h34, A_ID = 16'h38, A_IOC = 16'h60, A_THR = 16'h64, A_LVL = 16'h68, A_DMA = 16'h6C, A_TXF = 16'h1000, A_RXF = 16'h1004, A_HEAD = 16'h1008;
  localparam [31:0] R_DONE = 1, R_TX = 2, R_RX = 4, R_FL = 8;
  localparam integer FLASH_AW = 17, FLASH_SZ = 1 << FLASH_AW;
  localparam integer BB = DW / 8;

  // ------------------------------------------------------------ clocks and reset
  real Tapb = 10.0, Taxi = 8.0, Tser = 6.0;
  integer clkset = 0;
  reg clk_apb = 0, clk_axi = 0, clk_ser = 0, rst_n = 1;
  initial begin
    if (!$value$plusargs("CLK=%d", clkset)) clkset = 0;
    case (clkset)
      1: begin Tapb = 1.668; Taxi = 1.672; Tser = 1.664; end    // all near 600 MHz, drifting phases
      2: begin Tapb = 20.0;  Taxi = 1.668; Tser = 3.0;   end    // slow APB
      3: begin Tapb = 1.668; Taxi = 20.0;  Tser = 1.664; end    // slow AXI
      default: ;
    endcase
    fork
      forever #(Tapb / 2.0) clk_apb = ~clk_apb;
      begin #0.7; forever #(Taxi / 2.0) clk_axi = ~clk_axi; end
      begin #1.1; forever #(Tser / 2.0) clk_ser = ~clk_ser; end
    join
  end

  // ------------------------------------------------------------ random numbers from one seed
  integer seed = 1, seed0 = 1;
  function integer rnd(input integer lo, input integer hi);
    integer r; begin r = $random(seed) & 32'h7FFF_FFFF; rnd = lo + (r % (hi - lo + 1)); end
  endfunction
  function [31:0] rnd32(input integer dummy); rnd32 = $random(seed); endfunction
  function integer imin(input integer a, input integer b); imin = (a < b) ? a : b; endfunction

  // ------------------------------------------------------------ DUT
  reg psel = 0, penable = 0, pwrite = 0; reg [15:0] paddr = 0; reg [31:0] pwdata = 0;
  reg [3:0] pstrb = 0; reg [2:0] pprot = 0; wire pready, pslverr, irq; wire [31:0] prdata;
  reg [AW-1:0] awaddr = 0, araddr = 0; reg [IDW-1:0] awid = 0, arid = 0; reg [7:0] awlen = 0, arlen = 0;
  reg [2:0] awsize = 0, arsize = 0; reg [1:0] awburst = 0, arburst = 0; reg awvalid = 0, arvalid = 0, arlock = 0;
  reg [DW-1:0] wdata = 0; reg [BB-1:0] wstrb = 0; reg wlast = 0, wvalid = 0, bready = 0, rready = 0;
  wire awready, wready, bvalid, arready, rvalid, rlast; wire [IDW-1:0] bid, rid; wire [1:0] bresp, rresp;
  wire [DW-1:0] rdata; wire sclk; wire [3:0] io_i, io_o, io_oe; wire [NCS-1:0] cs_n;
  reg h_sclk = 0, h_cs_n = 0, h_mosi = 1, host_on = 0;
  // AXI attributes the IP ignores: a new random value after every request, stable while VALID is high.
  integer sb_seed = 1; reg [15:0] aw_sb = 0, ar_sb = 0;
  always @(negedge awvalid) aw_sb = $random(sb_seed);
  always @(negedge arvalid) ar_sb = $random(sb_seed);

  reg dma_tx_ack = 0, dma_rx_ack = 0; wire dma_tx_req, dma_rx_req;
  wire alarm_p, alarm_n, mon_apb, mon_axi, mon_ser;
  // Bus codes. A test sets the *_flip masks to send a word that differs from the one its code was made for. Builds without
  // the codes get wrong ones all the time and must ignore them.
  `include "bus_code_model.svh"
  reg [19:0] a_flip = 0; reg [35:0] w_flip = 0; reg [AW+IDW+13:0] ar_flip = 0; wire [7:0] apb_r_code; wire [DW/4-1:0] axi_r_code;
  wire [7:0] a_code  = crc8({pprot, pwrite, paddr} ^ a_flip, 20) ^ ((ASIL == 2) ? 8'h00 : 8'hA5);
  wire [7:0] w_code  = crc8({pstrb, pwdata} ^ w_flip, 36) ^ ((ASIL == 2) ? 8'h00 : 8'h5A);
  wire [7:0] ar_code = crc8({araddr, arid, arlen, arsize, arburst, arlock} ^ ar_flip, AW + IDW + 14) ^ ((ASIL == 2) ? 8'h00 : 8'h3C);
  m_qspi #(
`ifndef NO_ASIL
    .PARA_ASIL_TARGET(ASIL),
`endif
    .PARA_AXI_ADDR_W(AW), .PARA_AXI_DATA_W(DW), .PARA_AXI_ID_W(IDW), .PARA_AXI_MAX_BURST(MAXB),
    .PARA_XIP_BASE_ADDR(XBASE), .PARA_XIP_SIZE_BYTES(XSIZE), .PARA_NUM_CS(NCS), .PARA_FIFO_DEPTH(DEPTH)) dut (
    .i_clk_apb(clk_apb), .i_rst_n_apb(rst_n), .i_clk_axi(clk_axi), .i_rst_n_axi(rst_n),
    .i_clk_serial(clk_ser), .i_rst_n_serial(rst_n), .i_scan_mode(1'b0), .i_clk_scan(1'b0), .i_rst_n_scan(1'b0),
    .i_apb_psel(psel), .i_apb_penable(penable), .i_apb_pwrite(pwrite), .i_apb_paddr(paddr), .i_apb_pwdata(pwdata),
    .i_apb_pstrb(pstrb), .i_apb_pprot(pprot), .o_apb_pready(pready), .o_apb_prdata(prdata), .o_apb_pslverr(pslverr),
    .i_axi_awaddr(awaddr), .i_axi_awid(awid), .i_axi_awlen(awlen), .i_axi_awsize(awsize), .i_axi_awburst(awburst),
    .i_axi_awlock(aw_sb[15]), .i_axi_awcache(aw_sb[3:0]), .i_axi_awprot(aw_sb[6:4]), .i_axi_awqos(aw_sb[10:7]), .i_axi_awregion(aw_sb[14:11]),
    .i_axi_awvalid(awvalid), .o_axi_awready(awready), .i_axi_wdata(wdata), .i_axi_wstrb(wstrb), .i_axi_wlast(wlast),
    .i_axi_wvalid(wvalid), .o_axi_wready(wready), .o_axi_bid(bid), .o_axi_bresp(bresp), .o_axi_bvalid(bvalid),
    .i_axi_bready(bready), .i_axi_araddr(araddr), .i_axi_arid(arid), .i_axi_arlen(arlen), .i_axi_arsize(arsize),
    .i_axi_arburst(arburst), .i_axi_arlock(arlock), .i_axi_arcache(ar_sb[3:0]), .i_axi_arprot(ar_sb[6:4]), .i_axi_arqos(ar_sb[10:7]),
    .i_axi_arregion(ar_sb[14:11]), .i_axi_arvalid(arvalid), .o_axi_arready(arready), .o_axi_rid(rid), .o_axi_rdata(rdata),
    .o_axi_rresp(rresp), .o_axi_rlast(rlast), .o_axi_rvalid(rvalid), .i_axi_rready(rready),
    .o_clk_spi_ctrl(sclk), .i_clk_spi_tgt(h_sclk), .i_spi_cs_tgt_n(h_cs_n), .i_spi_io_i(io_i), .o_spi_io_o(io_o),
    .o_spi_io_oe(io_oe), .o_spi_cs_ctrl_n(cs_n),
    .o_dma_tx_req(dma_tx_req), .i_dma_tx_ack(dma_tx_ack), .o_dma_rx_req(dma_rx_req), .i_dma_rx_ack(dma_rx_ack),
`ifndef NO_ASIL
    .o_safety_alarm_p(alarm_p), .o_safety_alarm_n(alarm_n), .o_rst_n_apb_mon(mon_apb), .o_rst_n_axi_mon(mon_axi), .o_rst_n_serial_mon(mon_ser),
    .i_axi_ar_code(ar_code), .o_axi_r_code(axi_r_code), .i_apb_a_code(a_code), .i_apb_w_code(w_code), .o_apb_r_code(apb_r_code),
`endif
    .o_int_qspi(irq));
`ifdef NO_ASIL
  assign {alarm_p, alarm_n} = 2'b01, {mon_apb, mon_axi, mon_ser} = 3'b000;
`endif
  // The alarm pins must stay 0/1 in every test (TEST-022 with ASIL = 1). Only the fault tests set alarm_ok.
  integer n_alm = 0; reg alarm_ok = 0, rst_seen = 0; always @(negedge rst_n) rst_seen = 1;
  always @(posedge clk_apb) if (rst_n && rst_seen && !alarm_ok && {alarm_p, alarm_n} !== 2'b01) begin
    n_alm = n_alm + 1; if (n_alm < 4) $display("  ALARM FAIL %0t: pins %b%b", $time, alarm_p, alarm_n); end

  // ------------------------------------------------------------ peripherals on the shared pads
  integer peer = 0, cs_idx = 0;                      // peer 0: flash, 1: generic device, 2: full-duplex peripheral
  wire [3:0] f_o, f_oe, d_o, d_oe;
  wire f_cs_n = (peer == 0) ? cs_n[cs_idx] : 1'b1;
  wire d_cs_n = (peer == 1) ? cs_n[cs_idx] : 1'b1;
  nor_flash_model #(.ADDR_W(FLASH_AW)) flash (.sck(sclk), .cs_n(f_cs_n), .io_i(io_o), .io_o(f_o), .io_oe(f_oe));
  qspi_dev_bfm dev (.sck(sclk), .cs_n(d_cs_n), .io_i(io_o), .io_o(d_o), .io_oe(d_oe));
  wire miso, miso_oe, s_cs_n = (peer == 2) ? cs_n[cs_idx] : 1'b1;
  spi_fd_model spi (.sck(sclk), .cs_n(s_cs_n), .mosi(io_o[0]), .mosi_oe(io_oe[0]), .miso(miso), .miso_oe(miso_oe));
  wire [3:0] p_oe = f_oe | d_oe | {2'b00, miso_oe, 1'b0}, p_o = (f_o & f_oe) | (d_o & d_oe) | {2'b00, miso & miso_oe, 1'b0};
  genvar gk;
  generate for (gk = 0; gk < 4; gk = gk + 1) begin : g_pad
    assign io_i[gk] = host_on ? ((gk == 0) ? h_mosi : 1'b1) : p_oe[gk] ? p_o[gk] : io_oe[gk] ? io_o[gk] : 1'b1;
  end endgenerate

  // ------------------------------------------------------------ checkers
  reg m_cpol = 0, m_cpha = 0, m_lsb = 0, m_qpi = 0, m_do = 0;  // mode of the commands under test
  axi_checker #(.DW(DW), .IDW(IDW)) sva1 (.clk(clk_axi), .rst_n(rst_n), .arvalid(arvalid), .arready(arready),
    .arid(arid), .arlen(arlen), .rvalid(rvalid), .rready(rready), .rlast(rlast), .rid(rid), .rdata(rdata),
    .rresp(rresp), .awvalid(awvalid), .awready(awready), .awid(awid), .wvalid(wvalid), .wready(wready),
    .wlast(wlast), .bvalid(bvalid), .bready(bready), .bid(bid), .bresp(bresp));
  apb_checker sva_apb (.clk(clk_apb), .rst_n(rst_n), .psel(psel), .penable(penable), .pready(pready),
    .pslverr(pslverr), .prdata(prdata), .pwrite(pwrite));
  pad_checker #(.NCS(NCS)) sva23 (.rst_n(rst_n), .sclk(sclk), .cs_n(cs_n), .io_o(io_o), .io_oe(io_oe),
    .ctrl_oe(dut.u_serial_core.u_controller_engine.o_spi_io_oe), .tgt_oe(dut.u_target_engine.o_spi_io_oe),
    .tgt_role_en(dut.u_pin_mux.i_role_target), .tgt_cs_n(h_cs_n), .cpol(m_cpol), .cpha(m_cpha), .lsb(m_lsb),
    .qpi(m_qpi), .peer_oe(p_oe), .data_only(m_do));
  // Fail-stop ends a request like the clearing of its enable.
  wire stop_f;
`ifdef SAFE
  assign stop_f = dut.w_fail_apb;
`else
  assign stop_f = 1'b0;
`endif
  dma_checker sva4t (.clk(clk_apb), .rst_n(rst_n), .en(dut.w_dma_tx_en & ~stop_f), .req(dma_tx_req), .ack(dma_tx_ack));
  dma_checker sva4r (.clk(clk_apb), .rst_n(rst_n), .en(dut.w_dma_rx_en & ~stop_f), .req(dma_rx_req), .ack(dma_rx_ack));

  // ------------------------------------------------------------ word count of every FIFO, index 0 controller, 1 target
  // Words that went in and out are counted at the FIFO strobes. The levels of the IP may differ from the count only
  // to the safe side (TX too high, RX too low) and only for the settling time of 8 APB cycles; 3 cycles for own accesses.
  integer mtp [0:1], mto [0:1], mrp [0:1], mro [0:1], n_lv = 0, mr = 0, m_age = 0, mhk, l_tx, l_rx, t_tx, t_rx;
  integer htp [0:2], hro [0:2], hto [0:8], hrp [0:8]; reg q_tx = 0, q_rx = 0;
  always @(posedge clk_ser or negedge rst_n) if (!rst_n) begin mto[0] = 0; mrp[0] = 0; end else begin
    if (dut.w_ctrl_tx_pop && !dut.w_ctrl_tx_empty) mto[0] = mto[0] + 1; if (dut.w_ctrl_rx_push && !dut.w_ctrl_rx_full) mrp[0] = mrp[0] + 1; end
  always @(posedge dut.w_clk_tgt_shift or negedge rst_n) if (!rst_n) mto[1] = 0; else if (dut.w_tgt_tx_pop && !dut.w_tgt_tx_empty) mto[1] = mto[1] + 1;
  always @(posedge dut.w_clk_tgt_sample or negedge rst_n) if (!rst_n) mrp[1] = 0; else if (dut.w_tgt_rx_push && !dut.w_tgt_rx_full) mrp[1] = mrp[1] + 1;
  task lv_bad(input string what, input integer got, input integer want); begin n_lv = n_lv + 1; if (n_lv < 8) $display("  LEVEL FAIL %0t: %0s %0d, limit %0d", $time, what, got, want); end endtask
  always @(posedge clk_apb or negedge rst_n) if (!rst_n) begin
    mtp[0] = 0; mtp[1] = 0; mro[0] = 0; mro[1] = 0; m_age = 0; q_tx = 0; q_rx = 0;
  end else begin
    if (mr != dut.w_qspi_ctrl_role) begin mr = dut.w_qspi_ctrl_role; m_age = 0; end else m_age = m_age + 1;
    l_tx = dut.w_fifo_lvl_tx_lvl; l_rx = dut.w_fifo_lvl_rx_lvl; t_tx = dut.w_fifo_thr_tx_thr; t_rx = dut.w_fifo_thr_rx_thr;   // signed copies
    if (m_age > 12) begin
      if (l_tx < htp[2] - mto[mr] || l_tx > DEPTH) lv_bad("TX level too low", l_tx, htp[2] - mto[mr]);
      if (l_tx > mtp[mr] - hto[8]) lv_bad("TX level too high", l_tx, mtp[mr] - hto[8]);
      if (l_rx > mrp[mr] - hro[2]) lv_bad("RX level too high", l_rx, mrp[mr] - hro[2]);
      if (l_rx < hrp[8] - mro[mr]) lv_bad("RX level too low", l_rx, hrp[8] - mro[mr]);
      if (dma_tx_req && !q_tx && mtp[mr] - mto[mr] > t_tx) lv_bad("TX request with words", mtp[mr] - mto[mr], t_tx);
      if (dma_rx_req && !q_rx && (mrp[mr] - mro[mr] < t_rx || t_rx == 0)) lv_bad("RX request with words", mrp[mr] - mro[mr], t_rx);
    end
    q_tx = dma_tx_req; q_rx = dma_rx_req;
    if (mr == 0) begin if (dut.w_ctrl_tx_push && !dut.w_ctrl_tx_full) mtp[0] = mtp[0] + 1; if (dut.w_ctrl_rx_pop && !dut.w_ctrl_rx_empty) mro[0] = mro[0] + 1; end
    else begin if (dut.w_tgt_tx_push && !dut.w_tgt_tx_full) mtp[1] = mtp[1] + 1; if (dut.w_tgt_rx_pop && !dut.w_tgt_rx_empty) mro[1] = mro[1] + 1; end
    for (mhk = 2; mhk > 0; mhk = mhk - 1) begin htp[mhk] = htp[mhk - 1]; hro[mhk] = hro[mhk - 1]; end
    for (mhk = 8; mhk > 0; mhk = mhk - 1) begin hto[mhk] = hto[mhk - 1]; hrp[mhk] = hrp[mhk - 1]; end
    htp[0] = mtp[mr]; hro[0] = mro[mr]; hto[0] = mto[mr]; hrp[0] = mrp[mr];
  end

  // ------------------------------------------------------------ controller pin timing (section 6.6)
  integer n_cs = 0, n_te = 0; reg tm_on = 0; integer tm_h = 1, tm_su = 0, tm_ho = 0, tm_hi = 0, tm_hi_q = 0, tm_rxd = 0;   // tm_rxd: RX sample delay of a read
  reg tm_cpha = 0;
  realtime t_f = 0, t_r = 0, t_e = 0; integer n_e = 0; wire cs_any = &cs_n;
  task tm_chk(input real got, input real cyc, input integer exact, input [30*8-1:0] what);
    if ((exact != 0) ? (got > cyc * Tser + 0.05 || got < cyc * Tser - 0.05) : (got < cyc * Tser - 0.05)) begin
      n_te = n_te + 1; if (n_te < 8) $display("  TIMING FAIL %0t: %0s %.3f ns, expected %.3f", $time, what, got, cyc * Tser);
    end
  endtask
  always @(negedge cs_any) begin
    n_cs = n_cs + 1; if (tm_on && n_cs > 1 && t_r > 0) tm_chk($realtime - t_r, tm_hi_q + 5, 0, "CS high");
    t_f = $realtime; n_e = 0;
  end
  always @(sclk) if (cs_any === 1'b0) begin
    if (tm_on) begin
      if (n_e == 0) tm_chk($realtime - t_f, tm_su + 1 + tm_h, 1, "CS setup"); else tm_chk($realtime - t_e, tm_h, 1, "SCLK half period");
    end
    n_e = n_e + 1; t_e = $realtime;
  end
  always @(posedge cs_any) begin
    if (tm_on && n_e > 0) tm_chk($realtime - t_e, ((tm_rxd > tm_ho) ? tm_rxd : tm_ho) + 1 + (tm_cpha ? tm_h : 0), 1, "CS hold");
    t_r = $realtime; tm_hi_q = tm_hi;                // the high time belongs to the command that ends here
  end

  // ------------------------------------------------------------ scoreboard helpers
  integer errors = 0, checks = 0;
  integer n_code = 0, n_code_bad = 0, k_code; reg [7:0] e_code;
  // Every read code in every run. An empty FIFO has no defined word in simulation.
  always @(posedge clk_apb) if (rst_n && psel && penable && pready === 1'b1 && (^prdata) !== 1'bx) begin
    e_code = (ASIL == 2) ? crc8({pslverr, prdata}, 33) : 8'd0; n_code = n_code + 1;
    if (apb_r_code !== e_code) begin errors = errors + 1; n_code_bad = n_code_bad + 1; if (n_code_bad < 5) $display("  CHECK FAIL %0t: APB read code %h, expected %h", $time, apb_r_code, e_code); end
  end
  always @(posedge clk_axi) if (rst_n && rvalid === 1'b1) for (k_code = 0; k_code < DW / 32; k_code = k_code + 1) begin
    e_code = (ASIL == 2) ? crc8({rid, rlast, rresp, rdata[32 * k_code +: 32]}, IDW + 35) : 8'd0; n_code = n_code + 1;
    if (axi_r_code[8 * k_code +: 8] !== e_code) begin errors = errors + 1; n_code_bad = n_code_bad + 1; if (n_code_bad < 5) $display("  CHECK FAIL %0t: AXI read code %h, expected %h", $time, axi_r_code[8 * k_code +: 8], e_code); end
  end
  // The macro formats the message only on a mismatch; it keeps long comparisons fast.
  `define CHK(g, e, s) if ((g) !== (e)) chk(g, e, s); else checks = checks + 1
  task chk(input [31:0] got, input [31:0] exp_v, input string what);
    begin checks = checks + 1;
      if (got !== exp_v) begin errors = errors + 1;
        if (errors <= 25) $display("  CHECK FAIL %0t: %0s = 0x%0h, expected 0x%0h", $time, what, got, exp_v); end end
  endtask

  // ------------------------------------------------------------ coverage
  integer cv_ctrl [0:463], cv_tgt [0:231], cv_fmt [0:79], cv_xip [0:47], cv_evt [0:95], cv_wt [0:47], cv_dma [0:43], cv_rxd [0:95], cv_pl [0:695];
  integer ci;
  initial begin for (ci = 0; ci < 464; ci = ci + 1) cv_ctrl[ci] = 0; for (ci = 0; ci < 232; ci = ci + 1) cv_tgt[ci] = 0;
    for (ci = 0; ci < 80; ci = ci + 1) cv_fmt[ci] = 0; for (ci = 0; ci < 48; ci = ci + 1) cv_xip[ci] = 0;
    for (ci = 0; ci < 96; ci = ci + 1) cv_evt[ci] = 0; for (ci = 0; ci < 48; ci = ci + 1) cv_wt[ci] = 0; for (ci = 0; ci < 44; ci = ci + 1) cv_dma[ci] = 0; for (ci = 0; ci < 96; ci = ci + 1) cv_rxd[ci] = 0;
    for (ci = 0; ci < 696; ci = ci + 1) cv_pl[ci] = 0; end
  localparam integer E_RSTALL = 0, E_RLONG = 1, E_RFAST = 2, E_BSTALL = 3, E_WFIRST = 4, E_FIXED = 5, E_WRAP = 6, E_SIZE = 7,
    E_LOCK = 8, E_4K = 9, E_MISH = 10, E_MISW = 11, E_BELOW = 12, E_ABOVE = 13, E_STRAD = 14, E_XDIS = 15, E_CDIS = 16,
    E_XROLE = 17, E_XTCS = 18, E_LEN = 19, E_XFMT = 20, E_XAB = 21, E_XMODE = 22, E_PSTRB = 23, E_PMIS = 24, E_PUNM = 25,
    E_POUT = 26, E_TXSTRB = 27, E_TXFULLERR = 28, E_TXFULL = 29, E_RXEMPTYERR = 30, E_RXFULL = 31, E_TXUND = 32, E_RXOVF = 33,
    E_SIMUL = 34, E_OVXIP = 35, E_OVIND = 36, E_BUSYST = 37, E_VETO = 38, E_HFULL = 39, E_HCS = 40, E_HROLE = 41, E_RXWR = 42,
    E_TXRD = 43, E_TRXFULL = 44, E_TUND = 45, E_RSTMID = 46, E_WERR = 47, E_TPART = 48, E_FLXIP = 49, E_FLIND = 50, E_DOVF = 51, E_DSTALL = 52, E_DDUE2 = 53, E_DSHORT = 54,
    E_PEMPTY = 55, E_PUND = 56, E_PUNDD = 57, E_POVF = 58, E_PILL = 59, E_PLONG = 60, E_DNEXT = 61,
    E_WTX1 = 62, E_WTX = 63, E_WRX1 = 64, E_WRX = 65, E_ITXL = 66, E_IRXL = 67, E_RTHR0 = 68, E_LINJ = 69, E_DCLR = 70, E_DRST = 71, E_DIDLE = 72, E_DLONG = 73, N_EVT = 74;
  string en [0:N_EVT-1];
  initial begin
    en[0]="axi_r_stall"; en[1]="axi_r_long_stall"; en[2]="axi_r_no_stall"; en[3]="axi_b_stall"; en[4]="axi_w_before_aw";
    en[5]="axi_fixed"; en[6]="axi_wrap"; en[7]="axi_size"; en[8]="axi_lock"; en[9]="axi_4k"; en[10]="axi_misaligned_half";
    en[11]="axi_misaligned_word"; en[12]="axi_below_window"; en[13]="axi_above_window"; en[14]="axi_leaves_window";
    en[15]="xip_disabled"; en[16]="controller_disabled"; en[17]="xip_target_role"; en[18]="xip_target_cs"; en[19]="axi_len_over";
    en[20]="xip_bad_format"; en[21]="xip_bad_addr_bytes"; en[22]="xip_bad_mode_count"; en[23]="apb_partial_strobe";
    en[24]="apb_misaligned"; en[25]="apb_unmapped"; en[26]="apb_outside"; en[27]="txf_partial"; en[28]="txf_push_full";
    en[29]="txf_full"; en[30]="rxf_pop_empty"; en[31]="rxf_full"; en[32]="tx_underflow"; en[33]="rx_overflow";
    en[34]="fifo_both_sides"; en[35]="overlap_xip_first"; en[36]="overlap_indirect_first"; en[37]="busy_start";
    en[38]="role_veto"; en[39]="head_push_full"; en[40]="head_push_cs"; en[41]="head_push_role"; en[42]="rxf_write";
    en[43]="txf_read"; en[44]="tgt_rx_full"; en[45]="tgt_tx_underflow"; en[46]="reset_mid_command"; en[47]="axi_write";
    en[48]="tgt_partial_word"; en[49]="flush_queued_xip"; en[50]="flush_queued_indirect";
    en[51]="rx_delay_overflow"; en[52]="rx_delay_sclk_stall"; en[53]="rx_delay_two_words_on_the_way"; en[54]="rx_delay_longer_than_data_phase"; en[61]="longer_rx_delay_in_next_command";
    en[55]="plain_tx_empty_at_start"; en[56]="plain_tx_underflow"; en[57]="plain_tx_underflow_with_rx_delay"; en[58]="plain_rx_overflow";
    en[59]="plain_illegal_setting"; en[60]="plain_65535_units";
    en[62]="sclk_waits_for_first_tx_word"; en[63]="sclk_waits_for_tx_word"; en[64]="sclk_waits_for_room_at_start"; en[65]="sclk_waits_for_room"; en[66]="tx_level_interrupt"; en[67]="rx_level_interrupt";
    en[68]="rx_threshold_zero"; en[69]="level_injection"; en[70]="dma_enable_cleared_in_request"; en[71]="reset_in_dma_request"; en[72]="dma_ack_without_request"; en[73]="dma_65535_units";
  end
  task hit(input integer e); cv_evt[e] = cv_evt[e] + 1; endtask
  task cov_print;
    begin
      for (ci = 0; ci < 464; ci = ci + 1) $display("COV ctrl_std:mode%0d_%s_wl%0d_%s %0d", ci / 116, ((ci / 58) % 2) ? "lsb" : "msb", ((ci / 2) % 29) + 4, (ci % 2) ? "rd" : "wr", cv_ctrl[ci]);
      for (ci = 0; ci < 232; ci = ci + 1) $display("COV tgt:mode%0d_%s_wl%0d %0d", ci / 58, ((ci / 29) % 2) ? "lsb" : "msb", (ci % 29) + 4, cv_tgt[ci]);
      for (ci = 0; ci < 80; ci = ci + 1) $display("COV ctrl_multi:fmt%0d_mode%0d_%s_%s %0d", ci / 16 + 1, (ci / 4) % 4, ((ci / 2) % 2) ? "lsb" : "msb", (ci % 2) ? "rd" : "wr", cv_fmt[ci]);
      for (ci = 0; ci < 48; ci = ci + 1) $display("COV xip:fmt%0d_mode%0d_%s %0d", ci / 8, (ci / 2) % 4, (ci % 2) ? "lsb" : "msb", cv_xip[ci]);
      for (ci = 0; ci < 96; ci = ci + 1) $display("COV rx_delay:d%0d_div%0d_%s %0d", ci / 6, (ci / 2) % 3 + ((ci / 2) % 3 == 2), (ci % 2) ? "xip" : "ind", cv_rxd[ci]);
      for (ci = 0; ci < 696; ci = ci + 1) $display("COV plain_spi:mode%0d_%s_wl%0d_%s %0d", ci / 174, ((ci / 87) % 2) ? "lsb" : "msb", ((ci / 3) % 29) + 4, (ci % 3 == 0) ? "dup" : (ci % 3 == 1) ? "txo" : "rxo", cv_pl[ci]);
      for (ci = 0; ci < 48; ci = ci + 1) $display("COV sclk_wait:fmt%0d_mode%0d_%s %0d", ci / 8, (ci / 2) % 4, (ci % 2) ? "rd" : "wr", cv_wt[ci]);
      for (ci = 0; ci < 36; ci = ci + 1) $display("COV dma:ctrl_mode%0d_%s_burst_%s %0d", ci / 9, (ci / 3 % 3 == 0) ? "dup" : (ci / 3 % 3 == 1) ? "txo" : "rxo", (ci % 3 == 0) ? "1" : (ci % 3 == 1) ? "mid" : "depth", cv_dma[ci]);
      for (ci = 36; ci < 44; ci = ci + 1) $display("COV dma:tgt_mode%0d_burst_%s %0d", (ci - 36) / 2, (ci % 2) ? "mid" : "1", cv_dma[ci]);
      for (ci = 0; ci < N_EVT; ci = ci + 1) $display("COV event:%s %0d", en[ci], cv_evt[ci]);
    end
  endtask

  // ------------------------------------------------------------ APB4 driver
  // ack_with: DMA acknowledges {rx, tx} that come in the ACCESS cycle of the next transfer.
  reg last_err; reg [31:0] last_rd; reg [1:0] ack_with = 0; reg [31:0] len_w = 0;
  task apb(input wr, input [15:0] a, input [31:0] d, input [3:0] s);
    begin
      @(posedge clk_apb); #0.1; psel = 1; penable = 0; pwrite = wr; paddr = a; pwdata = d; pstrb = wr ? s : 4'h0; pprot = rnd(0, 7);
      @(posedge clk_apb); #0.1; penable = 1; {dma_rx_ack, dma_tx_ack} = ack_with; if (wr && a == A_LEN) len_w = d;
      @(posedge clk_apb); while (pready !== 1'b1) @(posedge clk_apb);
      last_err = pslverr; last_rd = prdata;
      #0.1; psel = 0; penable = 0; pwrite = 0; if (ack_with != 0) begin {dma_rx_ack, dma_tx_ack} = 2'b00; ack_with = 0; end
    end
  endtask
  task wr(input [15:0] a, input [31:0] d); begin apb(1, a, d, 4'hF); `CHK(last_err, 0, "PSLVERR of a legal write"); end endtask
  // IRQ_RAW: the two level bits show the FIFO state; tests of the sticky causes leave them out (raw_all = 0).
  reg raw_all = 0, late_first = 0;                   // late_first: the first TX word may come after CS
  task rd(input [15:0] a, output [31:0] d); begin apb(0, a, 0, 0); d = last_rd; if (a == A_RAW && !raw_all) d[5:4] = 0; `CHK(last_err, 0, "PSLVERR of a legal read"); end endtask
  task rd_chk(input [15:0] a, input [31:0] e, input string what); reg [31:0] v; begin rd(a, v); `CHK(v, e, what); end endtask

  // ------------------------------------------------------------ controller operations
  integer cur_div = 0, cur_wl = 8;
  task set_mode(input [1:0] mode, input lsb);        // SPI mode number = {CPOL, CPHA}
    begin m_cpol = mode[1]; m_cpha = mode[0]; m_lsb = lsb; tm_cpha = mode[0];
      wr(A_CTRL, {27'd0, lsb, mode[0], mode[1], 1'b0, 1'b1}); end
  endtask
  task set_div(input integer d); begin cur_div = d; tm_h = d + 1; wr(A_CLKDIV, d); end endtask
  task set_cs(input integer idx, input integer su, input integer ho, input integer hi);
    begin cs_idx = idx; tm_su = su; tm_ho = ho; tm_hi = hi; wr(A_CS, (hi << 20) | (ho << 12) | (su << 4) | idx); end
  endtask
  task set_wl(input integer w); begin cur_wl = w; wr(A_FRAME, w - 1); end endtask
  // Smallest divisor at which APB keeps up with a stream on L lanes.
  function integer stream_div(input integer lanes);
    real need; begin need = 40.0 * Tapb / ((64.0 / lanes) * Tser); stream_div = (need < 1.0) ? 0 : $rtoi(need) + 1; end
  endfunction
  function integer dlanes(input integer f); dlanes = (f == 0) ? 1 : (f < 3) ? 2 : 4; endfunction
  function integer alanes(input integer f); alanes = (f == 2) ? 2 : (f >= 4) ? 4 : 1; endfunction
  task describe(input [7:0] op, input integer fmt, input rdn, input integer abits, input integer mbits, input integer dummy);
    begin sva23.desc[op] = {rdn, dummy[7:0], mbits[3:0], abits[5:0], fmt[2:0]}; sva23.desc_v[op] = 1'b1; end
  endtask
  task cmd(input [7:0] op, input integer fmt, input rdn, input integer ab, input [31:0] a, input integer dummy, input integer cnt);
    begin m_do = 0;                                  // ab: number of address bytes 0, 3 or 4
      describe(op, fmt, rdn, ab * 8, 0, dummy);
      wr(A_ADDR, a); wr(A_LEN, cnt);
      wr(A_CMD, 32'h8000_0000 | (rdn << 21) | (dummy << 13) | (((ab == 0) ? 0 : ab - 2) << 11) | (fmt << 8) | op);
    end
  endtask
  // Polls, AXI cycles and time without progress before a wait gives up; TEST-017 raises them for its slowest clocks.
  integer idle_lim = 30000, rd_lim = 400000; realtime t_lim = 200_000;
  task wait_idle; reg [31:0] v; integer n;
    begin n = 0; v = 1; while (v[0] && n < idle_lim) begin rd(A_STS, v); n = n + 1; end `CHK(v[0], 0, "STS.busy after the command time"); end
  endtask
  task finish_op(input [31:0] exp_raw, input string what); reg [31:0] v, e;
    begin wait_idle; rd(A_RAW, v); `CHK(v, exp_raw, {what, ": IRQ_RAW"}); rd(A_IEN, e);
      rd_chk(A_ISTS, v & e, "IRQ_STS"); `CHK(irq, |(v & e), "o_int_qspi"); wr(A_RAW, 32'hF); end
  endtask
  task push(input [31:0] d); wr(A_TXF, d); endtask
  task pop_chk(input [31:0] e, input string what); reg [31:0] v; begin rd(A_RXF, v); `CHK(v, e, what); end endtask
  // Payload bytes go through these arrays; long transfers are fed and drained while they run.
  reg [7:0] pb [0:1023], qb [0:1023];
  task send_bytes(input integer n, input integer from);
    integer k; reg [31:0] s;
    for (k = from; k < n; k = k + 4) begin
      s = 2; while (s[1]) begin rd(A_STS, s); if (s[1]) hit(E_TXFULL); end
      push({pb[k + 3], pb[k + 2], pb[k + 1], pb[k]});
    end
  endtask
  task get_bytes(input integer n);
    integer k; reg [31:0] s, v;
    for (k = 0; k < n; k = k + 4) begin
      s = 16; while (s[4]) rd(A_STS, s);
      rd(A_RXF, v); {qb[k + 3], qb[k + 2], qb[k + 1], qb[k]} = v;
    end
  endtask
  task write_cmd(input [7:0] op, input integer fmt, input integer ab, input [31:0] a, input integer n);
    integer pre; begin
      pre = imin(n, 4 * DEPTH); send_bytes(pre, 0);
      cmd(op, fmt, 0, ab, a, 0, n); if (n > pre) begin hit(E_SIMUL); send_bytes(n, pre); end
    end
  endtask
  task read_cmd(input [7:0] op, input integer fmt, input integer ab, input [31:0] a, input integer dummy, input integer n);
    begin cmd(op, fmt, 1, ab, a, dummy, n); get_bytes(n); end
  endtask

  // ------------------------------------------------------------ flash operations and reference image
  reg [7:0] refm [0:FLASH_SZ-1];
  integer ri;
  initial for (ri = 0; ri < FLASH_SZ; ri = ri + 1) refm[ri] = (ri * 8'h1D) ^ (ri >> 8) ^ (ri >> 13) ^ 8'h5A;
  task flash_wren; begin cmd(8'h06, m_qpi ? 5 : 0, 0, 0, 0, 0, 0); finish_op(R_DONE, "WREN"); end endtask
  task flash_wait(output integer busy_seen); reg [7:0] s;
    begin busy_seen = 0; s = 1;
      while (s[0]) begin read_cmd(8'h05, m_qpi ? 5 : 0, 0, 0, 0, 1); s = qb[0]; if (s[0]) busy_seen = busy_seen + 1; finish_op(R_DONE, "RDSR"); end end
  endtask
  task set_qpi(input on);
    begin if (on) cmd(8'h35, 0, 0, 0, 0, 0, 0); else cmd(8'hF5, 5, 0, 0, 0, 0, 0);
      finish_op(R_DONE, "QPI switch"); m_qpi = on; `CHK(flash.qpi, on, "flash QPI state"); end
  endtask

  // ------------------------------------------------------------ XIP profile and AXI4 drivers
  task set_xip(input en_x, input [7:0] op, input integer fmt, input integer ab_code, input integer dummy, input integer mc, input [7:0] mv);
    begin
      describe(op, fmt, 1, (ab_code == 1) ? 32 : 24, mc, dummy);
      wr(A_XIP_MODE, (mc << 8) | mv);
      wr(A_XIP_CFG, (dummy << 21) | (fmt << 18) | (ab_code << 16) | (op << 8) | en_x);
      #(12.0 * (Tapb + Taxi));
    end
  endtask
  reg [DW-1:0] rq [0:255]; reg [1:0] rs [0:255]; integer rn; reg r_idok;
  // pct: probability of RREADY per cycle; hold: cycles RREADY stays low first.
  task axi_rd(input [63:0] a, input integer len, input integer size, input [1:0] burst, input lock, input integer pct, input integer hold);
    integer t, st; reg fin; reg [IDW-1:0] id;
    begin
      id = rnd32(0); rn = 0; r_idok = 1; fin = 0; t = 0; st = 0;
      @(posedge clk_axi); #0.1; araddr = a[AW-1:0]; arlen = len; arsize = size; arburst = burst; arlock = lock; arid = id; arvalid = 1;
      @(posedge clk_axi); while (arready !== 1'b1) @(posedge clk_axi);
      #0.1; arvalid = 0; araddr = rnd32(0); arlen = rnd32(0); arid = ~id;
      while (!fin && t < rd_lim) begin
        rready = (t >= hold) && (rnd(1, 100) <= pct);
        @(posedge clk_axi); t = t + 1;
        if (rvalid && !rready) st = st + 1;
        if (rvalid && rready) begin
          rq[rn] = rdata; rs[rn] = rresp; if (rid !== id) r_idok = 0; rn = rn + 1; if (rlast || rn > 255) fin = 1;
        end
        #0.1;
      end
      rready = 0; `CHK(fin, 1, "AXI read finished"); `CHK(rn, len + 1, "R beats"); `CHK(r_idok, 1, "RID equals ARID");
      if (st > 0) hit(E_RSTALL); else hit(E_RFAST); if (st > 20) hit(E_RLONG);
    end
  endtask
  task axi_err(input [63:0] a, input integer len, input integer size, input [1:0] burst, input lock, input integer ev);
    integer k, c0; begin                             // expect SLVERR on every beat and no chip select
      c0 = n_cs; axi_rd(a, len, size, burst, lock, rnd(30, 100), 0);
      for (k = 0; k < rn; k = k + 1) `CHK(rs[k], 2, {"RRESP of a rejected burst, case ", en[ev]});
      #(40.0 * Tser + 10.0 * (Tapb + Taxi)); `CHK(n_cs - c0, 0, {"flash commands, case ", en[ev]}); hit(ev);
    end
  endtask
  // Random legal burst from the flash image.
  task pick(output [31:0] off, output integer len, output integer size);
    integer span; begin
      size = rnd(0, 2); len = rnd(0, MAXB - 1); if (rnd(0, 3) == 0) len = MAXB - 1;
      off = rnd(0, FLASH_SZ - 1) & ~((1 << size) - 1); span = (len + 1) << size;
      if ((off & 4095) + span > 4096) off = (off & ~4095) + 4096 - span;
    end
  endtask
  task xip_flash_read(input integer pct, input integer hold);
    reg [31:0] off; integer len, size, k, b; reg [31:0] ba; begin
      pick(off, len, size); axi_rd(XBASE + off, len, size, 2'b01, 0, pct, hold);
      for (k = 0; k < rn; k = k + 1) begin
        `CHK(rs[k], 0, "RRESP of a legal burst");
        for (b = 0; b < (1 << size); b = b + 1) begin
          ba = off + (k << size) + b; `CHK(rq[k][8 * (ba % BB) +: 8], refm[ba], "XIP byte");
        end
      end
    end
  endtask
  task axi_wr(input [63:0] a, input integer len, input integer size, input integer order, input integer bstall);
    reg [IDW-1:0] id; integer c0, kw, kb; begin
      id = rnd32(0); c0 = n_cs;
      fork
        begin : aw_p
          if (order == 1) begin #(Taxi * 4); hit(E_WFIRST); end
          @(posedge clk_axi); #0.1; awaddr = a[AW-1:0]; awlen = len; awsize = size; awburst = aw_sb[1:0]; awid = id; awvalid = 1;
          @(posedge clk_axi); while (awready !== 1'b1) @(posedge clk_axi); #0.1; awvalid = 0; awid = ~id;
        end
        begin : w_p
          if (order == 2) #(Taxi * 5);
          for (kw = 0; kw <= len; kw = kw + 1) begin
            @(posedge clk_axi); #0.1; wdata = {4{rnd32(0)}}; wstrb = rnd32(0); wlast = (kw == len); wvalid = 1;
            @(posedge clk_axi); while (wready !== 1'b1) @(posedge clk_axi); #0.1; wvalid = 0; wlast = 0;
            if (rnd(0, 2) == 0) #(Taxi);
          end
        end
        begin : b_p
          @(posedge clk_axi); while (bvalid !== 1'b1) @(posedge clk_axi);
          for (kb = 0; kb < bstall; kb = kb + 1) @(posedge clk_axi); if (bstall > 0) hit(E_BSTALL);
          `CHK(bresp, 2, "BRESP"); `CHK(bid === id, 1, "BID equals AWID"); #0.1; bready = 1; @(posedge clk_axi); #0.1; bready = 0;
        end
      join
      hit(E_WERR); `CHK(n_cs - c0, 0, "flash commands after an AXI write");
    end
  endtask

  // ------------------------------------------------------------ external SPI controller (target role)
  reg h_cpol = 0, h_cpha = 0, h_lsb = 0; integer h_wl = 8; real h_half = 20.0;
  reg [31:0] h_tx [0:255], h_rx [0:255]; reg h_pre, h_pre_oe; integer h_oe_bad = 0;
  task tgt_setup(input [1:0] mode, input lsb, input integer w);
    begin                                            // the mode is written with en = 0, then enabled
      wr(A_CTRL, {27'd0, lsb, mode[0], mode[1], 1'b1, 1'b0}); set_wl(w);
      h_cpol = mode[1]; h_cpha = mode[0]; h_lsb = lsb; h_wl = w; host_on = 1; h_sclk = mode[1]; #(6.0 * Tapb);
      wr(A_CTRL, {27'd0, lsb, mode[0], mode[1], 1'b1, 1'b1}); #(8.0 * Tapb);
    end
  endtask
  function hbit(input [31:0] w, input integer k); hbit = h_lsb ? w[k] : w[h_wl - 1 - k]; endfunction
  // The library synchroniser model takes the last clock period as 100 % of its window. SCLK stops between
  // frames, so that period is the idle gap: words written shortly before CS would look like late changes.
  // The host therefore waits 12 % of the gap (window: 10 %) before CS; the model stays on.
  realtime h_t_sh = 0, h_t_sa = 0;
  always @(posedge dut.w_clk_tgt_shift) h_t_sh = $realtime;
  always @(posedge dut.w_clk_tgt_sample) h_t_sa = $realtime;
  task host_cs(input low); begin
    if (low) begin #(0.12 * ($realtime - ((h_t_sh < h_t_sa) ? h_t_sh : h_t_sa))); h_cs_n = 0; if (!h_cpha) h_mosi = hbit(h_tx[0], 0); #(6.0 * Tapb + h_half); h_pre = io_o[1]; h_pre_oe = io_oe[1]; end
    else begin h_cs_n = 1; #(12.0 * Tapb + 12.0 * Tser); end end
  endtask
  task host_bits(input integer from, input integer n);   // bits [from, from+n) of the word array
    integer k; for (k = from; k < from + n; k = k + 1) begin
      if (h_cpha) begin h_sclk = ~h_sclk; h_mosi = hbit(h_tx[k / h_wl], k % h_wl); #(h_half); end
      if (h_lsb) h_rx[k / h_wl][k % h_wl] = io_o[1]; else h_rx[k / h_wl][h_wl - 1 - k % h_wl] = io_o[1];
      if (io_oe !== 4'b0010) h_oe_bad = h_oe_bad + 1;
      h_sclk = ~h_sclk; if (h_cpha) begin if (k + 1 < from + n) #(h_half); else #1.0; end
      else begin #(h_half); h_sclk = ~h_sclk; h_mosi = hbit(h_tx[(k + 1) / h_wl], (k + 1) % h_wl); if (k + 1 < from + n) #(h_half); else #1.0; end
    end
  endtask
  task host_frame(input integer nbits); begin host_cs(1); host_bits(0, nbits); host_cs(0); end endtask
  function [31:0] wmask(input integer w); wmask = (w == 32) ? 32'hFFFF_FFFF : ((32'd1 << w) - 1); endfunction
  task to_ctrl; begin wr(A_CTRL, 32'h2); #(8.0 * Tapb); wr(A_CTRL, 32'h0); host_on = 0; #(8.0 * Tapb); set_wl(8); end endtask

  // Target CS starts low and rises before reset: always_ff needs one edge of the CS-derived reset.
  initial #0.2 h_cs_n = 1;
  task do_reset; begin rst_n = 0; #(5.0 * (Tapb + Taxi + Tser)); rst_n = 1; #(8.0 * (Tapb + Taxi + Tser));
    // The longest commands at slow clocks need more than the reset value of the time limits.
    if (ASIL != 0) begin wr(16'h58, 32'h00FF_FFFF); wr(16'h5C, 32'h00FF_FFFF); #(12.0 * (Tapb + Taxi)); end end endtask
