`timescale 1ns/1ps
// Self-checking top-level bench for m_qspi (BUG-007..BUG-030 integration fixes).
//   TC_TOP_FLUSH       indirect command that reaches the arbiter after CTRL.en was cleared is
//                      flushed with fl_err and busy clears (BUG-007)
//   TC_TOP_ERR_CLASS   indirect RX overflow raises rx_err only, not fl_err (BUG-014)
//   TC_TOP_ROLE_VETO   CTRL.role write while busy keeps the role and raises fl_err (BUG-008)
//   TC_TOP_XIP_EVENTS  XIP reads raise no sticky event; indirect done never seen while busy
//                      (BUG-013, BUG-026)
//   TC_TOP_XIP_STALL   XIP burst larger than the response FIFO with RREADY held low returns
//                      OKAY data in order (BUG-020)
//   TC_TOP_XIP_CFG     XIP opcode follows the programmed profile read after read (BUG-015)
//   TC_TOP_XIP_CDC     with the CDC jitter model, every XIP command uses one whole profile while
//                      XIP_CFG changes during back-to-back reads (BUG-015)
//   TC_TOP_CTRL_CDC    with the CDC jitter model, the serial-domain copy of CTRL {cpol, en, role}
//                      only ever holds a programmed value (BUG-034)
//   TC_TOP_XIP_TGTCS   XIP read while target CS is active returns SLVERR, no flash access (BUG-025)
//   TC_TOP_STATUS      STS.tx_empty reflects an APB push at once (BUG-022)
//   TC_TOP_TGT_ERR     target RX drop on the last word reaches IRQ_RAW without later SCLK (BUG-017)
//   TC_TOP_TGT_EVENTS  no target frame events in controller role; illegal target word length
//                      gives fl_err, no done, no tx_err (BUG-027, BUG-030)
//   TC_TOP_TGT_CLKSEL  CPHA written while the target is enabled does not change the live target
//                      clock selection (BUG-024)
//   TC_TOP_HEAD_RACE   head word written just after CS fell is sent in the next frame (BUG-028)
//   TC_TOP_SCAN        scan mode puts every target clock on i_clk_scan and every domain and frame
//                      reset on i_rst_n_scan; functional mode ignores both (BUG-043)
//   TC_TOP_ID          the identification register reads the IP code and version, writes ignored
//                      (BUG-044)
//   TC_TOP_BUSY        STS.busy for each source: indirect command, XIP burst, target CS (BUG-044)
//   TC_TOP_XIP_ABYTES  XIP_CFG.addr_bytes: 0 sends three address bytes, 1 sends four, 2 and 3 are
//                      rejected with SLVERR and no flash access (BUG-045)
//   TC_TOP_IRQ_INJ     a 0 to 1 change of an IRQ_INJ bit sets the raw cause once; W1C clears it
//                      while the bit stays 1 (BUG-046)
//   TC_TOP_TGT_LATE_RST  target enabled before the serial reset is released inside an external
//                      frame: that frame is ignored, the next one is received (BUG-051)
//   TC_TOP_CMD_ORDER   a command started right after CTRL writes uses the newest CTRL value, with a
//                      slow serial clock and before the serial reset release (BUG-052)
//   TC_TOP_AXI_RST     AXI reads and writes sent at the first clock edges after the reset pins rise are
//                      all answered, and both address READY outputs are 0 in reset (BUG-053)
//   TC_TOP_APB_RST     APB transfers that start at the first clock edges after the reset pins rise all end
//                      with PREADY and take effect; later ones have no added wait state (BUG-054)
//   TC_TOP_TGT_FAULT   a fault pulse on each target frame event during a controller command sets no
//                      interrupt cause, and the command still ends with done (BUG-055)
//   TC_TOP_TGT_EN_EDGE CTRL disables the target or changes the role around the end of a frame: every
//                      frame event of the target engine still sets its cause (BUG-055)
// The run script defines NO_SCAN when the RTL under test has no scan ports.
// Hierarchy of the serial controller logic; NO_SER_CORE is set by the run script for older RTL.
`ifdef NO_SER_CORE
  `define SER dut
`else
  `define SER dut.u_serial_core
`endif
module tb_qspi_top_bugs;
  localparam logic [31:0] XIP_BASE = 32'h8000_0000;
  localparam logic [31:0] FIFO_DEPTH = 32'd4;

  // Register map
  localparam logic [15:0] A_CTRL = 16'h0000, A_CLKDIV = 16'h0004, A_FRAME = 16'h0008,
                          A_XIP_CFG = 16'h000C, A_XIP_MODE = 16'h0010, A_CMD = 16'h0014,
                          A_ADDR = 16'h0018, A_LEN = 16'h001C, A_STS = 16'h0020,
                          A_IRQ_RAW = 16'h0024, A_IRQ_EN = 16'h0028, A_IRQ_INJ = 16'h002C,
                          A_IRQ_STS = 16'h0030, A_CS_CFG = 16'h0034,
                          A_ID = 16'h0038,
                          A_TXF = 16'h1000, A_RXF = 16'h1004, A_HEAD = 16'h1008;
`ifdef NO_DMA
  localparam logic [31:0] QSPI_ID = 32'h5153_0100;
`else
  localparam logic [31:0] QSPI_ID = 32'h5153_0101;
`endif
  localparam int IRQ_DONE = 0, IRQ_TX = 1, IRQ_RX = 2, IRQ_FL = 3;

  logic clk_apb = 1'b0, clk_axi = 1'b0, clk_ser = 1'b0;
  logic ser_run = 1'b1;
  always #5 clk_apb = ~clk_apb;
  always #4 clk_axi = ~clk_axi;
  integer ser_half = 3;                            // half period of the serial clock in ns
  always #(ser_half) if (ser_run) clk_ser = ~clk_ser;
  logic rst_n = 1'b0;
  logic ser_rst_hold = 1'b0;                       // 1: i_rst_n_serial is released after the others
  wire  rst_ser_n = rst_n & ~ser_rst_hold;
  // i_rst_n_scan stays 0 in functional mode: it must have no effect there.
  logic scan_mode = 1'b0, scan_clk = 1'b0, scan_rst_n = 1'b0;

  logic psel, penable, pwrite; logic [15:0] paddr; logic [31:0] pwdata; wire pready, pslverr;
  wire [31:0] prdata;
  logic [31:0] araddr; logic [7:0] arlen; logic [2:0] arsize; logic arvalid; wire arready;
  wire [31:0] rdata; wire [1:0] rresp; wire rlast, rvalid, rid; logic rready;
  wire sclk_ctrl; wire [0:0] cs_ctrl_n; wire [3:0] io_o, io_oe;
  wire cs0_n = cs_ctrl_n[0];
  wire irq;
  logic sclk_tgt, cs_tgt_n; logic [3:0] io_i;
  logic awvalid = 1'b0, wvalid = 1'b0;
  wire awready, wready, bid, bvalid; wire [1:0] bresp;

`ifndef ASIL
`define ASIL 0
`endif
  `include "bus_code_model.svh"
  // Codes of the ASIL D build; the other builds ignore them.
  wire [7:0] a_code  = crc8({3'b000, pwrite, paddr}, 20);
  wire [7:0] w_code  = crc8({4'hF, pwdata}, 36);
  wire [7:0] ar_code = crc8({araddr, 1'b0, arlen, arsize, 2'b01, 1'b0}, 47);
  m_qspi #(
`ifndef NO_ASIL
    .PARA_ASIL_TARGET   (`ASIL),
`endif
    .PARA_XIP_BASE_ADDR (XIP_BASE),
    .PARA_XIP_SIZE_BYTES(32'h0100_0000),
    .PARA_FIFO_DEPTH    (FIFO_DEPTH)
  ) dut (
    .i_clk_apb(clk_apb), .i_rst_n_apb(rst_n), .i_clk_axi(clk_axi), .i_rst_n_axi(rst_n),
    .i_clk_serial(clk_ser), .i_rst_n_serial(rst_ser_n),
`ifndef NO_SCAN
    .i_scan_mode(scan_mode), .i_clk_scan(scan_clk), .i_rst_n_scan(scan_rst_n),
`endif
    .i_apb_psel(psel), .i_apb_penable(penable), .i_apb_pwrite(pwrite), .i_apb_paddr(paddr),
    .i_apb_pwdata(pwdata), .i_apb_pstrb(4'hF), .i_apb_pprot(3'b000),
    .o_apb_pready(pready), .o_apb_prdata(prdata), .o_apb_pslverr(pslverr),
    .i_axi_awaddr(32'h0), .i_axi_awid(1'b0), .i_axi_awlen(8'h0), .i_axi_awsize(3'h0),
    .i_axi_awburst(2'h0), .i_axi_awlock(1'b0), .i_axi_awcache(4'h0), .i_axi_awprot(3'h0),
    .i_axi_awqos(4'h0), .i_axi_awregion(4'h0), .i_axi_awvalid(awvalid), .o_axi_awready(awready),
    .i_axi_wdata(32'h0), .i_axi_wstrb(4'h0), .i_axi_wlast(1'b1), .i_axi_wvalid(wvalid),
    .o_axi_wready(wready), .o_axi_bid(bid), .o_axi_bresp(bresp), .o_axi_bvalid(bvalid),
    .i_axi_bready(1'b1),
    .i_axi_araddr(araddr), .i_axi_arid(1'b0), .i_axi_arlen(arlen), .i_axi_arsize(arsize),
    .i_axi_arburst(2'b01), .i_axi_arlock(1'b0), .i_axi_arcache(4'h0), .i_axi_arprot(3'h0),
    .i_axi_arqos(4'h0), .i_axi_arregion(4'h0), .i_axi_arvalid(arvalid), .o_axi_arready(arready),
    .o_axi_rid(rid), .o_axi_rdata(rdata), .o_axi_rresp(rresp), .o_axi_rlast(rlast),
    .o_axi_rvalid(rvalid), .i_axi_rready(rready),
    .o_clk_spi_ctrl(sclk_ctrl), .i_clk_spi_tgt(sclk_tgt), .i_spi_cs_tgt_n(cs_tgt_n),
    .i_spi_io_i(io_i), .o_spi_io_o(io_o), .o_spi_io_oe(io_oe), .o_spi_cs_ctrl_n(cs_ctrl_n),
`ifndef NO_DMA
    .o_dma_tx_req(), .i_dma_tx_ack(1'b0), .o_dma_rx_req(), .i_dma_rx_ack(1'b0),
`endif
`ifndef NO_ASIL
    .o_safety_alarm_p(), .o_safety_alarm_n(), .o_rst_n_apb_mon(), .o_rst_n_axi_mon(), .o_rst_n_serial_mon(),
    .i_axi_ar_code(ar_code), .o_axi_r_code(), .i_apb_a_code(a_code), .i_apb_w_code(w_code), .o_apb_r_code(),
`endif
    .o_int_qspi(irq));

  // ---------------------------------------------------------------- flash responder (mode 0, STD)
  // Bit k after CS fall is bit (7 - k%8) of byte (k/8): every data byte equals its byte position
  // on the wire, so a lost or repeated byte shows as a gap in the sequence.
  integer flash_k, n_cs_fall, flash_opcode_bits;
  logic [7:0] flash_opcode;
  logic flash_drive;
  function automatic logic flash_bit(input integer k);
    logic [7:0] b; b = k / 8; return b[7 - (k % 8)];
  endfunction
  // The engine decodes CS combinationally from its state register, which Icarus shows as
  // zero-width pulses; CS is therefore sampled between serial-clock edges.
  logic cs_s = 1'b1;
  always @(negedge clk_ser) begin
    if (cs_s && !cs0_n) begin flash_k = 0; n_cs_fall++; flash_opcode_bits = 0; end
    cs_s <= cs0_n;
  end
  always @(posedge sclk_ctrl) if (!cs0_n && flash_opcode_bits < 8) begin
    flash_opcode = {flash_opcode[6:0], io_o[0]}; flash_opcode_bits++;
  end
  always @(negedge sclk_ctrl) if (!cs0_n) flash_k++;
  // First 40 bits on IO0 (opcode, then address) and the SCLK cycles of the last command.
  logic [39:0] wire_bits = 40'd0; integer n_wire = 0;
  always @(negedge cs0_n) n_wire = 0;
  always @(posedge sclk_ctrl) if (!cs0_n) begin
    if (n_wire < 40) wire_bits[39 - n_wire] = io_o[0];
    n_wire++;
  end
  always @* begin
    if (flash_drive) io_i = {2'b00, (cs0_n ? 1'b1 : flash_bit(flash_k)), 1'b0};
  end

  // ---------------------------------------------------------------- XIP command snapshots
  // Opcode, dummy cycles and address size of every command the controller engine accepts.
  logic xip_cdc_mon = 1'b0;
  logic [17:0] xip_cdc_snap [$];
  always @(posedge clk_ser)
    if (xip_cdc_mon && `SER.u_controller_engine.i_cmd_valid && `SER.u_controller_engine.o_cmd_ready)
      xip_cdc_snap.push_back({`SER.u_controller_engine.i_cmd_opcode,
                              `SER.u_controller_engine.i_cmd_dummy_cycles,
                              `SER.u_controller_engine.i_cmd_addr_bytes});

  // ---------------------------------------------------------------- CTRL serial-domain copy
  // {cpol, en, role} as the serial domain sees it: 3'b010 (CTRL=0x1) or 3'b101 (CTRL=0x6).
  // Bits [2:0] are {cpol, en, role}; a safety build has its code above them.
  logic ctrl_cdc_mon = 1'b0;
  integer ctrl_cdc_bad = 0, ctrl_cdc_a = 0, ctrl_cdc_b = 0;
  always @(posedge clk_ser) if (ctrl_cdc_mon) begin
    if (dut.w_cfg_serial_bus_sync[2:0] === 3'b010) ctrl_cdc_a++;
    else if (dut.w_cfg_serial_bus_sync[2:0] === 3'b101) ctrl_cdc_b++;
    else ctrl_cdc_bad++;
  end

  // ---------------------------------------------------------------- target frame events
  // Events that set no cause, and events that arrive after the target enable was cleared.
  integer n_tgt_evt = 0, n_tgt_late = 0, n_tgt_lost = 0;
  always @(negedge clk_apb) if (rst_n) begin
    if (dut.w_tgt_frame_done || dut.w_tgt_frame_cfg_err || dut.w_tgt_rx_partial_err) begin
      n_tgt_evt++;
      if (!dut.w_target_apb) n_tgt_late++;
      if ((dut.w_tgt_frame_done && !dut.w_irq_set[IRQ_DONE]) ||
          (dut.w_tgt_frame_cfg_err && !dut.w_irq_set[IRQ_FL]) ||
          (dut.w_tgt_rx_partial_err && !dut.w_irq_set[IRQ_RX])) n_tgt_lost++;
    end
  end

  // ---------------------------------------------------------------- APB and AXI drivers
  integer errors;
  string  tc;

  // ---------------------------------------------------------------- scan observation
  integer n_smp = 0, n_shf = 0, n_csc = 0;
  always @(posedge dut.u_tgt_fifo_clk.o_clk_tgt_sample) n_smp++;
  always @(posedge dut.u_tgt_fifo_clk.o_clk_tgt_shift) n_shf++;
  always @(posedge dut.u_tgt_fifo_clk.w_clk_cs_active) n_csc++;
  wire [5:0] all_rst_n = {dut.w_rst_n_apb, dut.w_rst_n_axi, dut.w_rst_n_serial, dut.w_rst_n_target,
                          dut.u_target_engine.w_rst_n_rx_frame, dut.u_target_engine.w_rst_n_tx_frame};
  task automatic clk_cnt_clear(); n_smp = 0; n_shf = 0; n_csc = 0; endtask
  task automatic clk_cnt_check(input integer n, input string what);
    if (n_smp != n || n_shf != n || n_csc != n) begin
      errors++; $display("  CHECK FAIL: %s: sample/shift/CS clock edges %0d/%0d/%0d, expected %0d",
                         what, n_smp, n_shf, n_csc, n);
    end
  endtask

  // ---------------------------------------------------------------- bus tasks
  task automatic apb_wr(input logic [15:0] a, input logic [31:0] d);
    @(posedge clk_apb); #1; psel = 1'b1; pwrite = 1'b1; paddr = a; pwdata = d; penable = 1'b0;
    @(posedge clk_apb); #1; penable = 1'b1;
    @(posedge clk_apb); while (!pready) @(posedge clk_apb);
    #1; psel = 1'b0; penable = 1'b0; pwrite = 1'b0;
  endtask

  task automatic apb_rd(input logic [15:0] a, output logic [31:0] d);
    @(posedge clk_apb); #1; psel = 1'b1; pwrite = 1'b0; paddr = a; penable = 1'b0;
    @(posedge clk_apb); #1; penable = 1'b1;
    @(posedge clk_apb); while (!pready) @(posedge clk_apb);
    d = prdata; if (a == A_IRQ_RAW) d[5:4] = 2'b00;   // the level bits follow the FIFO state (TEST-020)
    #1; psel = 1'b0; penable = 1'b0;
  endtask

  task automatic expect_eq(input logic [31:0] act, input logic [31:0] exp_v, input string what);
    if (act !== exp_v) begin
      errors++; $display("  CHECK FAIL: %s = 0x%0h, expected 0x%0h", what, act, exp_v);
    end
  endtask

  // Poll STS.busy until it clears; returns the number of APB reads used (-1 on timeout).
  task automatic wait_idle(input integer max_polls, output integer used);
    logic [31:0] v; integer i;
    used = -1;
    for (i = 0; i < max_polls; i++) begin
      apb_rd(A_STS, v);
      if (!v[0]) begin used = i; break; end
    end
  endtask

  task automatic irq_clear();
    apb_wr(A_IRQ_RAW, 32'hF);
  endtask

  // One AXI read burst; rready held low for hold_ns after arready, then always high.
  logic [31:0] rbeats [$]; logic [1:0] rresps [$];
  task automatic axi_rd(input logic [31:0] addr, input logic [7:0] len, input integer hold_ns,
                        input integer timeout_ns);
    integer t; logic done_r;
    rbeats.delete(); rresps.delete();
    @(posedge clk_axi); #1; araddr = addr; arlen = len; arsize = 3'd2; arvalid = 1'b1;
    @(posedge clk_axi); while (!arready) @(posedge clk_axi);
    #1; arvalid = 1'b0;
    if (hold_ns > 0) begin rready = 1'b0; #(hold_ns); end
    rready = 1'b1; t = 0; done_r = 1'b0;
    while (!done_r && t < timeout_ns) begin
      @(posedge clk_axi); t += 8;
      if (rvalid && rready) begin
        rbeats.push_back(rdata); rresps.push_back(rresp);
        if (rlast) done_r = 1'b1;
      end
    end
    #1; rready = 1'b0;
    if (!done_r) begin errors++; $display("  CHECK FAIL: AXI read 0x%0h timed out", addr); end
  endtask

  // ---------------------------------------------------------------- target SPI host driver (mode 0)
  task automatic tgt_frame(input integer nbits, output logic [31:0] miso);
    integer i;
    miso = 0;
    sclk_tgt = 1'b0; cs_tgt_n = 1'b0; #60;
    for (i = 0; i < nbits; i++) begin
      miso = {miso[30:0], io_o[1]}; sclk_tgt = 1'b1; #30; sclk_tgt = 1'b0; #30;
    end
    #30; cs_tgt_n = 1'b1; #200;
  endtask

  // Configure the XIP profile: STD format, opcode, 3 address bytes, 8 dummy cycles.
  task automatic xip_setup(input logic [7:0] opcode);
    apb_wr(A_XIP_MODE, 32'h0);
    apb_wr(A_XIP_CFG, (32'd8 << 21) | ({24'd0, opcode} << 8) | 32'd1);
    #300;                                          // profile crossing to the AXI domain
  endtask

  // Assert all resets together; hold keeps the serial reset asserted after the release.
  task automatic reset_all(input logic hold);
    rst_n = 1'b0; ser_rst_hold = hold; #400; rst_n = 1'b1; #200;
  endtask

  integer used, i, k;
  logic [31:0] v, v2, miso;
  logic seen_bad;
  initial begin
    errors = 0; psel = 0; penable = 0; pwrite = 0; paddr = 0; pwdata = 0;
    araddr = 0; arlen = 0; arsize = 0; arvalid = 0; rready = 0;
    sclk_tgt = 0; cs_tgt_n = 1; io_i = 4'h0; flash_drive = 1'b1; n_cs_fall = 0;
    flash_k = 0; flash_opcode_bits = 8; flash_opcode = 0;
    if (!$value$plusargs("TC=%s", tc)) tc = "TC_TOP_FLUSH";
    #100; rst_n = 1'b1; #200;
    apb_wr(A_CLKDIV, 32'd1);
    apb_wr(A_FRAME, 32'd7);
    case (tc)
      "TC_TOP_FLUSH": begin
        apb_wr(A_CTRL, 32'h1);                       // controller, enabled
        repeat (10) @(posedge clk_apb);
        ser_run = 1'b0;                              // freeze the serial domain
        apb_wr(A_LEN, 32'd4);
        apb_wr(A_CMD, (32'd1 << 31) | (32'd1 << 21) | 32'h03);
        apb_wr(A_CTRL, 32'h0);                       // disable before the command arrives
        repeat (5) @(posedge clk_apb);
        ser_run = 1'b1;
        wait_idle(400, used);
        apb_rd(A_IRQ_RAW, v);
        $display("  [flush] idle after %0d polls, IRQ_RAW=0x%0h, CS falls=%0d", used, v, n_cs_fall);
        if (used < 0) begin errors++; $display("  CHECK FAIL: STS.busy never cleared"); end
        expect_eq(v[IRQ_FL], 1, "IRQ_RAW.fl_err after flush");
        expect_eq(v[IRQ_DONE], 0, "IRQ_RAW.done after flush");
        expect_eq(n_cs_fall, 0, "flash accesses of the flushed command");
        // The controller works again once re-enabled.
        irq_clear(); apb_wr(A_CTRL, 32'h1);
        apb_wr(A_LEN, 32'd4); apb_wr(A_CMD, (32'd1 << 31) | (32'd1 << 21) | 32'h03);
        wait_idle(400, used); apb_rd(A_IRQ_RAW, v);
        expect_eq(v[IRQ_DONE], 1, "IRQ_RAW.done of the next command");
      end
      "TC_TOP_ERR_CLASS": begin
        apb_wr(A_CTRL, 32'h1);
        apb_wr(A_LEN, 32'd64);                       // 16 words into a 4-word RX FIFO, no pops
        apb_wr(A_CMD, (32'd1 << 31) | (32'd1 << 21) | 32'h03);
        wait_idle(2000, used); apb_rd(A_IRQ_RAW, v);
        $display("  [rx overflow] idle after %0d polls, IRQ_RAW=0x%0h", used, v);
        expect_eq(v[IRQ_RX], 1, "IRQ_RAW.rx_err on RX overflow");
        expect_eq(v[IRQ_FL], 0, "IRQ_RAW.fl_err on RX overflow");
        expect_eq(v[IRQ_DONE], 0, "IRQ_RAW.done on RX overflow");
      end
      "TC_TOP_ROLE_VETO": begin
        apb_wr(A_CTRL, 32'h1);
        apb_wr(A_CLKDIV, 32'd20);
        apb_wr(A_LEN, 32'd8);
        apb_wr(A_CMD, (32'd1 << 31) | (32'd1 << 21) | 32'h03);
        apb_wr(A_CTRL, 32'h3);                       // role change while busy
        apb_rd(A_CTRL, v); apb_rd(A_IRQ_RAW, v2);
        $display("  [veto] CTRL=0x%0h IRQ_RAW=0x%0h", v, v2);
        expect_eq(v[1], 0, "CTRL.role after a write while busy");
        expect_eq(v[0], 1, "CTRL.en after a write while busy");
        expect_eq(v2[IRQ_FL], 1, "IRQ_RAW.fl_err after a vetoed role write");
        wait_idle(4000, used); apb_rd(A_IRQ_RAW, v2);
        expect_eq(v2[IRQ_DONE], 1, "command completes after the vetoed write");
        apb_wr(A_CTRL, 32'h3); apb_rd(A_CTRL, v);
        expect_eq(v[1], 1, "CTRL.role written while idle");
      end
      "TC_TOP_XIP_EVENTS": begin
        apb_wr(A_CTRL, 32'h1); xip_setup(8'h0B);
        irq_clear();
        axi_rd(XIP_BASE + 32'h40, 8'd3, 0, 40000);
        repeat (40) @(posedge clk_apb);
        apb_rd(A_IRQ_RAW, v);
        $display("  [xip] beats=%0d IRQ_RAW=0x%0h", rbeats.size(), v);
        expect_eq(v, 0, "IRQ_RAW after an XIP read");
        // Indirect read: done must never be visible while STS.busy is still set.
        apb_wr(A_LEN, 32'd4);
        apb_wr(A_CMD, (32'd1 << 31) | (32'd1 << 21) | 32'h03);
        seen_bad = 1'b0;
        for (i = 0; i < 400; i++) begin
          apb_rd(A_IRQ_RAW, v); apb_rd(A_STS, v2);
          if (v[IRQ_DONE] && v2[0]) seen_bad = 1'b1;
          if (!v2[0]) break;
        end
        apb_rd(A_IRQ_RAW, v);
        expect_eq(seen_bad, 0, "IRQ_RAW.done seen while STS.busy");
        expect_eq(v[IRQ_DONE], 1, "IRQ_RAW.done after the indirect read");
      end
      "TC_TOP_XIP_STALL": begin   // 16-beat burst into a 4-entry response FIFO
        apb_wr(A_CTRL, 32'h1); xip_setup(8'h0B);
        axi_rd(XIP_BASE + 32'h100, 8'd15, 20000, 80000); // 16 words, RREADY low for 20 us
        seen_bad = 1'b0;
        for (i = 0; i < rbeats.size(); i++) begin
          if (rresps[i] != 2'b00) seen_bad = 1'b1;
          for (k = 0; k < 4; k++) begin
            v = rbeats[0]; v2 = rbeats[i];
            if (v2[8*k +: 8] != (v[7:0] + 4*i + k) % 256) seen_bad = 1'b1;
          end
        end
        $display("  [xip stall] beats=%0d first=0x%0h last=0x%0h resp0=%0d bad=%0d", rbeats.size(),
                 rbeats.size() ? rbeats[0] : 0, rbeats.size() ? rbeats[rbeats.size()-1] : 0,
                 rresps.size() ? rresps[0] : 0, seen_bad);
        expect_eq(rbeats.size(), 16, "beats of the stalled burst");
        expect_eq(seen_bad, 0, "stalled burst data and response");
      end
      "TC_TOP_XIP_CDC": begin
        // Two profiles that differ in every opcode and dummy bit and in the address size. Run with
        // cdc_jitter_cells.sv so each synchronised bit lands after two or three AXI edges.
        logic [31:0] pa, pb; integer n_rd, n_a, n_b, n_bad;
        pa = (32'd8 << 21) | (32'h0B << 8) | 32'd1;
        pb = (32'd23 << 21) | (32'd1 << 16) | (32'h74 << 8) | 32'd1;
        apb_wr(A_CTRL, 32'h1); apb_wr(A_XIP_MODE, 32'h0); apb_wr(A_XIP_CFG, pa); #300;
        xip_cdc_mon = 1'b1; xip_cdc_snap.delete();
        fork
          begin : writer
            forever begin
              apb_wr(A_XIP_CFG, pb); #($urandom_range(0, 60));
              apb_wr(A_XIP_CFG, pa); #($urandom_range(0, 60));
            end
          end
          begin
            for (n_rd = 0; n_rd < 150; n_rd++) axi_rd(XIP_BASE + 4 * n_rd, 8'd0, 0, 20000);
            disable writer;
          end
        join
        xip_cdc_mon = 1'b0;
        n_a = 0; n_b = 0; n_bad = 0;
        foreach (xip_cdc_snap[i]) begin
          if (xip_cdc_snap[i] == {8'h0B, 8'd8, 2'd1}) n_a++;
          else if (xip_cdc_snap[i] == {8'h74, 8'd23, 2'd2}) n_b++;
          else begin
            n_bad++;
            if (n_bad <= 5)
              begin
                logic [17:0] t; t = xip_cdc_snap[i];
                $display("  torn profile: opcode %h dummy %0d abytes %0d", t[17:10], t[9:2], t[1:0]);
              end
          end
        end
        $display("  XIP commands %0d: profile A %0d, profile B %0d, torn %0d",
                 xip_cdc_snap.size(), n_a, n_b, n_bad);
        expect_eq(xip_cdc_snap.size(), 150, "one flash command per read");
        expect_eq(n_bad, 0, "no XIP command mixes two profiles");
        if (n_a == 0 || n_b == 0) begin errors++; $display("  CHECK FAIL: both profiles not exercised"); end
      end
      "TC_TOP_CTRL_CDC": begin
        // Two CTRL values that differ in cpol, en and role; the serial copy must never mix them.
        integer n_chg;
        apb_wr(A_CTRL, 32'h1); #300;
        ctrl_cdc_bad = 0; ctrl_cdc_mon = 1'b1; n_chg = 0;
        for (int k = 0; k < 200; k++) begin
          apb_wr(A_CTRL, 32'h6); #($urandom_range(0, 40));
          apb_wr(A_CTRL, 32'h1); #($urandom_range(0, 40));
        end
        #300; ctrl_cdc_mon = 1'b0;
        $display("  serial-domain CTRL samples with an unprogrammed value: %0d (seen A %0d, B %0d)",
                 ctrl_cdc_bad, ctrl_cdc_a, ctrl_cdc_b);
        expect_eq(ctrl_cdc_bad, 0, "no mixed CTRL value in the serial domain");
        if (ctrl_cdc_a == 0 || ctrl_cdc_b == 0) begin
          errors++; $display("  CHECK FAIL: both CTRL values not seen in the serial domain");
        end
      end
      "TC_TOP_XIP_CFG": begin
        apb_wr(A_CTRL, 32'h1);
        xip_setup(8'h0B); axi_rd(XIP_BASE, 8'd0, 0, 20000);
        expect_eq(flash_opcode, 8'h0B, "opcode of read 1");
        xip_setup(8'h3B); axi_rd(XIP_BASE + 4, 8'd0, 0, 20000);
        expect_eq(flash_opcode, 8'h3B, "opcode of read 2");
        // A profile change takes effect as one bundle after the APB->AXI crossing.
        apb_wr(A_XIP_CFG, (32'd8 << 21) | (32'h6B << 8) | 32'd1);
        #300;
        axi_rd(XIP_BASE + 8, 8'd0, 0, 20000);
        expect_eq(flash_opcode, 8'h6B, "opcode of read 3");
      end
      "TC_TOP_XIP_TGTCS": begin
        apb_wr(A_CTRL, 32'h1); xip_setup(8'h0B);
        cs_tgt_n = 1'b0; #200;
        k = n_cs_fall;
        axi_rd(XIP_BASE, 8'd1, 0, 20000);
        $display("  [xip tgt cs] resp=%0d flash accesses=%0d", rresps.size() ? rresps[0] : 0, n_cs_fall - k);
        expect_eq(rresps.size() ? rresps[0] : 0, 2'b10, "RRESP while target CS is active");
        expect_eq(n_cs_fall - k, 0, "flash accesses while target CS is active");
        cs_tgt_n = 1'b1; #200;
        axi_rd(XIP_BASE, 8'd1, 0, 20000);
        expect_eq(rresps.size() ? rresps[0] : 3, 2'b00, "RRESP after target CS released");
      end
      "TC_TOP_STATUS": begin
        apb_wr(A_CTRL, 32'h1);
        repeat (10) @(posedge clk_apb);
        ser_run = 1'b0;
        apb_rd(A_STS, v);
        expect_eq(v[2], 1, "STS.tx_empty before the push");
        apb_wr(A_TXF, 32'h1234_5678);
        apb_rd(A_STS, v);
        $display("  [status] STS after push = 0x%0h", v);
        expect_eq(v[2], 0, "STS.tx_empty right after an APB push");
        ser_run = 1'b1;
        // Target role: busy follows target CS.
        apb_wr(A_CTRL, 32'h0); apb_wr(A_CTRL, 32'h3);
        cs_tgt_n = 1'b0; repeat (6) @(posedge clk_apb);
        apb_rd(A_STS, v); expect_eq(v[0], 1, "STS.busy with target CS active");
        cs_tgt_n = 1'b1; repeat (6) @(posedge clk_apb);
        apb_rd(A_STS, v); expect_eq(v[0], 0, "STS.busy with target CS released");
      end
      "TC_TOP_TGT_ERR": begin
        apb_wr(A_CTRL, 32'h3);                       // target, enabled, mode 0
        apb_wr(A_HEAD, 32'hFF); #200;
        irq_clear();
        // Five words into a 4-word RX FIFO: the drop happens on the frame's last sample edge.
        tgt_frame(40, miso);
        repeat (20) @(posedge clk_apb);              // no SCLK after the frame
        apb_rd(A_IRQ_RAW, v);
        $display("  [tgt err] IRQ_RAW=0x%0h", v);
        expect_eq(v[IRQ_RX], 1, "IRQ_RAW.rx_err after an RX drop on the last word");
      end
      "TC_TOP_TGT_EVENTS": begin
        apb_wr(A_CTRL, 32'h1);                       // controller role
        irq_clear();
        tgt_frame(12, miso);
        repeat (10) @(posedge clk_apb);
        apb_rd(A_IRQ_RAW, v);
        $display("  [controller role, foreign CS] IRQ_RAW=0x%0h", v);
        expect_eq(v, 0, "IRQ_RAW after target CS activity in controller role");
        apb_wr(A_CTRL, 32'h0); apb_wr(A_FRAME, 32'd1); apb_wr(A_CTRL, 32'h3);
        irq_clear();
        tgt_frame(8, miso);
        repeat (10) @(posedge clk_apb);
        apb_rd(A_IRQ_RAW, v);
        $display("  [illegal target word length] IRQ_RAW=0x%0h", v);
        expect_eq(v[IRQ_FL], 1, "IRQ_RAW.fl_err with illegal word length");
        expect_eq(v[IRQ_DONE], 0, "IRQ_RAW.done with illegal word length");
        expect_eq(v[IRQ_TX], 0, "IRQ_RAW.tx_err with illegal word length");
      end
      "TC_TOP_TGT_CLKSEL": begin
        apb_wr(A_CTRL, 32'h3);                       // target, enabled, mode 0
        apb_wr(A_HEAD, 32'h0000_00A5); #200;
        apb_wr(A_CTRL, 32'hB);                       // CPHA=1 written while enabled
        tgt_frame(8, miso);                          // host keeps driving mode 0
        $display("  [clksel] MISO=0x%0h", miso[7:0]);
        expect_eq(miso[7:0], 8'hA5, "mode-0 frame after a CPOL write while enabled");
      end
      "TC_TOP_HEAD_RACE": begin
        apb_wr(A_CTRL, 32'h3);
        // CS falls 3 ns before the APB access completes: the head write lands inside the CS
        // synchronizer window, so APB still accepts it.
        sclk_tgt = 1'b0;
        fork
          apb_wr(A_HEAD, 32'h0000_003C);
          begin @(posedge clk_apb); @(posedge clk_apb); #7; cs_tgt_n = 1'b0; end
        join
        apb_rd(A_HEAD, v);
        expect_eq(v[0], 1, "head slot full after the window write");
        #40;
        miso = 0;
        for (i = 0; i < 8; i++) begin
          miso = {miso[30:0], io_o[1]}; sclk_tgt = 1'b1; #30; sclk_tgt = 1'b0; #30;
        end
        #30; cs_tgt_n = 1'b1; #200;
        $display("  [head race] frame 1 MISO=0x%0h", miso[7:0]);
        expect_eq(miso[7:0], 8'hFF, "frame 1 does not send a head written after CS fell");
        tgt_frame(8, miso);
        $display("  [head race] frame 2 MISO=0x%0h", miso[7:0]);
        expect_eq(miso[7:0], 8'h3C, "frame 2 sends the head");
      end
      "TC_TOP_SCAN": begin
`ifdef NO_SCAN
        errors++; $display("  CHECK FAIL: m_qspi has no scan ports");
`endif
        // Functional mode: the scan pins do nothing.
        clk_cnt_clear();
        repeat (8) begin #5 scan_clk = 1'b1; #5 scan_clk = 1'b0; end
        clk_cnt_check(0, "functional mode, scan clock running");
        expect_eq(all_rst_n, 6'b111100, "resets in functional mode, scan reset low, CS high");
        // Scan mode with the external SCLK stopped and CS inactive.
        #1 scan_rst_n = 1'b1; scan_mode = 1'b1; #5;
        clk_cnt_clear();
        repeat (8) begin #5 scan_clk = 1'b1; #5 scan_clk = 1'b0; end
        clk_cnt_check(8, "scan mode, 8 scan clock pulses");
        expect_eq(all_rst_n, 6'b111111, "resets in scan mode, scan reset high, CS high");
        // Pad and selector activity must not reach a clock or a reset.
        clk_cnt_clear();
        repeat (4) begin #5 sclk_tgt = 1'b1; cs_tgt_n = 1'b0; #5 sclk_tgt = 1'b0; cs_tgt_n = 1'b1; end
        force dut.u_tgt_cfg.reg_tgt_shift_rise_apb = 1'b1; #5;
        force dut.u_tgt_cfg.reg_tgt_shift_rise_apb = 1'b0; #5;
        release dut.u_tgt_cfg.reg_tgt_shift_rise_apb;
        clk_cnt_check(0, "scan mode, SCLK, CS and edge selector toggling");
        expect_eq(all_rst_n, 6'b111111, "resets in scan mode after pad activity");
        scan_rst_n = 1'b0; #5;
        expect_eq(all_rst_n, 6'b000000, "resets in scan mode, scan reset low");
        scan_rst_n = 1'b1; #5;
        expect_eq(all_rst_n, 6'b111111, "resets in scan mode, scan reset released without a clock");
        // Back to functional mode through reset: a target frame works.
        rst_n = 1'b0; #20; scan_mode = 1'b0; scan_rst_n = 1'b0; #100; rst_n = 1'b1; #200;
        apb_wr(A_FRAME, 32'd7); apb_wr(A_CTRL, 32'h3); apb_wr(A_HEAD, 32'h0000_00A5); #200;
        tgt_frame(8, miso);
        expect_eq(miso[7:0], 8'hA5, "target frame after leaving scan mode");
      end
      "TC_TOP_ID": begin
        apb_rd(A_ID, v);
        $display("  [id] 0x%0h", v);
        expect_eq(v, QSPI_ID, "qspi_id");
        apb_wr(A_CS_CFG, 32'h0012_3450);
        apb_wr(A_ID, 32'hFFFF_FFFF);
        apb_rd(A_ID, v); expect_eq(v, QSPI_ID, "qspi_id after a write");
        apb_rd(A_CS_CFG, v); expect_eq(v, 32'h0012_3450, "qspi_cs_cfg after a write to qspi_id");
      end
      "TC_TOP_BUSY": begin
        apb_rd(A_STS, v); expect_eq(v[0], 0, "busy when idle");
        // Indirect command: busy from the start write until the command ends.
        apb_wr(A_CTRL, 32'h1); apb_wr(A_LEN, 32'd4);
        apb_wr(A_CMD, (32'd1 << 31) | (32'd1 << 21) | 32'h03);
        repeat (2) @(posedge clk_apb);
        apb_rd(A_STS, v); expect_eq(v[0], 1, "busy during an indirect command");
        wait_idle(2000, used);
        if (used < 0) begin errors++; $display("  CHECK FAIL: busy stays set after the command"); end
        expect_eq(cs0_n, 1, "CS inactive when busy clears");
        // XIP burst: busy while the burst is open, also when only RREADY holds it.
        xip_setup(8'h0B);
        fork
          axi_rd(XIP_BASE, 8'd1, 6000, 20000);
          begin
            #5000; apb_rd(A_STS, v);
            expect_eq(v[0], 1, "busy while an XIP burst waits for RREADY");
          end
        join
        wait_idle(100, used);
        if (used < 0) begin errors++; $display("  CHECK FAIL: busy stays set after the burst"); end
        // Target chip select counts only in target role.
        cs_tgt_n = 1'b0; repeat (6) @(posedge clk_apb);
        apb_rd(A_STS, v); expect_eq(v[0], 0, "busy in controller role with target CS active");
        cs_tgt_n = 1'b1; repeat (6) @(posedge clk_apb);
        apb_wr(A_CTRL, 32'h0); apb_wr(A_CTRL, 32'h3); repeat (6) @(posedge clk_apb);
        apb_rd(A_STS, v); expect_eq(v[0], 0, "busy in target role with CS inactive");
        cs_tgt_n = 1'b0; repeat (6) @(posedge clk_apb);
        apb_rd(A_STS, v); expect_eq(v[0], 1, "busy in target role with CS active");
        cs_tgt_n = 1'b1; repeat (6) @(posedge clk_apb);
        apb_rd(A_STS, v); expect_eq(v[0], 0, "busy after target CS is released");
      end
      "TC_TOP_XIP_ABYTES": begin
        apb_wr(A_CTRL, 32'h1); apb_wr(A_XIP_MODE, 32'h0);
        for (i = 0; i < 4; i++) begin
          apb_wr(A_XIP_CFG, (32'd8 << 21) | (i << 16) | (32'h0B << 8) | 32'd1); #300;
          k = n_cs_fall; irq_clear();
          axi_rd(XIP_BASE + 32'h00A5_C3F0, 8'd1, 0, 20000);
          #500; apb_rd(A_IRQ_RAW, v);
          $display("  [addr_bytes %0d] resp %0d/%0d, CS falls %0d, SCLK %0d, IO0 %h", i, rresps[0],
                   rresps[1], n_cs_fall - k, n_wire, wire_bits);
          expect_eq(rresps.size(), 2, "beats returned");
          expect_eq(v, 0, "IRQ_RAW after the XIP read");
          if (i < 2) begin
            expect_eq({rresps[0], rresps[1]}, 4'b0000, "RRESP of a legal address size");
            expect_eq(n_wire, (i == 0) ? 104 : 112, "SCLK cycles: opcode, address, dummy, 8 bytes");
            expect_eq(wire_bits[39:32], 8'h0B, "opcode on IO0");
            if (i == 0) expect_eq(wire_bits[31:8], 24'hA5C3F0, "three address bytes on IO0");
            else        expect_eq(wire_bits[31:0], 32'h00A5C3F0, "four address bytes on IO0");
          end else begin
            expect_eq({rresps[0], rresps[1]}, 4'b1010, "RRESP of a reserved address size");
            expect_eq(n_cs_fall - k, 0, "flash accesses with a reserved address size");
          end
        end
      end
      "TC_TOP_IRQ_INJ": begin
        apb_wr(A_IRQ_EN, 32'hF);
        for (i = 0; i < 4; i++) begin
          apb_wr(A_IRQ_INJ, 32'd1 << i);
          apb_rd(A_IRQ_RAW, v); apb_rd(A_IRQ_STS, v2);
          $display("  [inject bit %0d] raw=%h sts=%h int=%b", i, v[3:0], v2[3:0], irq);
          expect_eq(v, 32'd1 << i, "IRQ_RAW after injection");
          expect_eq(v2, 32'd1 << i, "IRQ_STS after injection");
          expect_eq(irq, 1, "o_int_qspi after injection");
          irq_clear();                               // the injection bit is still 1
          apb_rd(A_IRQ_RAW, v); apb_rd(A_IRQ_STS, v2);
          expect_eq(v, 0, "IRQ_RAW after W1C with the injection bit still 1");
          expect_eq(v2, 0, "IRQ_STS after W1C with the injection bit still 1");
          expect_eq(irq, 0, "o_int_qspi after W1C with the injection bit still 1");
          apb_wr(A_IRQ_INJ, 32'd1 << i); apb_rd(A_IRQ_RAW, v);
          expect_eq(v, 0, "IRQ_RAW after writing 1 over 1");
          apb_wr(A_IRQ_INJ, 32'd0); apb_rd(A_IRQ_RAW, v);
          expect_eq(v, 0, "IRQ_RAW after the injection bit returns to 0");
        end
        // Masked injection reaches only the raw bits; the enable then shows it.
        apb_wr(A_IRQ_EN, 32'h0); apb_wr(A_IRQ_INJ, 32'hF);
        apb_rd(A_IRQ_RAW, v); apb_rd(A_IRQ_STS, v2);
        expect_eq(v, 32'hF, "IRQ_RAW after a masked injection of all bits");
        expect_eq(v2, 0, "IRQ_STS while masked"); expect_eq(irq, 0, "o_int_qspi while masked");
        apb_wr(A_IRQ_INJ, 32'd0); apb_wr(A_IRQ_EN, 32'h4); repeat (2) @(posedge clk_apb);
        apb_rd(A_IRQ_STS, v2);
        expect_eq(v2, 32'h4, "IRQ_STS after enabling one cause"); expect_eq(irq, 1, "o_int_qspi after enabling");
      end
      "TC_TOP_TGT_LATE_RST": begin
        // The release point moves through a 24-bit frame in steps of half an SCLK bit.
        for (k = 0; k < 48; k++) begin
          reset_all(1'b1);
          apb_wr(A_FRAME, 32'd7); apb_wr(A_CTRL, 32'h3);   // target, enabled, mode 0, 8-bit words
          repeat (4) @(posedge clk_apb);
          flash_drive = 1'b0; io_i = 4'h1; seen_bad = 1'b0;   // this test drives the pads, not the flash model
          cs_tgt_n = 1'b0; #60;
          for (i = 0; i < 48; i++) begin
            if (i == k) ser_rst_hold = 1'b0;
            sclk_tgt = ~sclk_tgt; #30;
            seen_bad |= (io_oe !== 4'h0);
          end
          #30; cs_tgt_n = 1'b1; #200;
          if (seen_bad) begin errors++;
            $display("  CHECK FAIL: release at half bit %0d: an output is driven inside the running frame", k); end
          apb_rd(A_STS, v);
          expect_eq(v[4], 1, "STS.rx_empty after the cut frame");
          // The next frame is received completely.
          apb_wr(A_HEAD, 32'h0000_00C3); #200;
          tgt_frame(8, miso);
          repeat (10) @(posedge clk_apb);
          expect_eq(miso[7:0], 8'hC3, "MISO of the next frame");
          apb_rd(A_RXF, v); expect_eq(v[7:0], 8'hFF, "RX word of the next frame");
          apb_rd(A_STS, v); expect_eq(v[4], 1, "STS.rx_empty after one RX word");
        end
      end
      "TC_TOP_CMD_ORDER": begin
        // 0..3: serial period 2, 4, 8 and 16 times the APB period; 4: start before the serial release
        for (k = 0; k < 5; k++) begin
          ser_half = (k == 4) ? 3 : (10 << k);
          reset_all(k == 4); #2000;
          for (i = 0; i < 4; i++) begin
            apb_wr(A_CLKDIV, 32'd0); apb_wr(A_FRAME, 32'd7); apb_wr(A_LEN, 32'd4);
            irq_clear(); n_cs_fall = 0;
            if (k != 4) begin apb_wr(A_CTRL, 32'h0); #(ser_half * 40); apb_wr(A_CTRL, 32'h4); end
            apb_wr(A_CTRL, 32'h1);
            apb_wr(A_CMD, (32'd1 << 31) | (32'd1 << 21) | 32'h03);
            apb_rd(A_STS, v); expect_eq(v[0], 1, "STS.busy right after the start");
            if (k == 4) begin #(500 + 7 * i); ser_rst_hold = 1'b0; end
            wait_idle(4000, used); apb_rd(A_IRQ_RAW, v);
            if (used < 0) begin errors++; $display("  CHECK FAIL: STS.busy never cleared"); end
            $display("  [cmd order] case %0d start %0d: IRQ_RAW=0x%0h, CS falls=%0d", k, i, v, n_cs_fall);
            expect_eq(v, 32'd1 << IRQ_DONE, "IRQ_RAW of a legal command after CTRL writes");
            expect_eq(n_cs_fall, 1, "flash accesses of the command");
            if (k == 4 && i < 3) begin reset_all(1'b1); #2000; end
            else repeat (4) apb_rd(A_RXF, v);           // drain the four RX words
          end
        end
      end
      "TC_TOP_AXI_RST": for (i = 0; i < 2; i++) for (k = 0; k < 8; k++) begin
        // i: 0 read, 1 write; the request is raised at the k-th AXI edge after the reset release
        rst_n = 1'b0; #400;
        expect_eq({arready, awready}, 2'b00, "ARREADY and AWREADY in reset");
        @(posedge clk_axi); #1; rst_n = 1'b1; repeat (k) @(posedge clk_axi); #1;
        seen_bad = 1'b1; used = 0;
        if (i == 0) begin
          araddr = XIP_BASE; arlen = 8'd0; arsize = 3'd2; arvalid = 1'b1; rready = 1'b1;
          @(posedge clk_axi); while (!arready) @(posedge clk_axi);
          #1; arvalid = 1'b0;
          while (seen_bad && used < 200) begin @(posedge clk_axi); used++; seen_bad = !rvalid; end
          v = rresp; #1; rready = 1'b0;
        end else begin
          awvalid = 1'b1;
          @(posedge clk_axi); while (!awready) @(posedge clk_axi);
          #1; awvalid = 1'b0; wvalid = 1'b1;
          while (seen_bad && used < 200) begin
            @(posedge clk_axi); used++; seen_bad = !bvalid;
            if (wready) begin #1; wvalid = 1'b0; end
          end
          v = bresp; #1; wvalid = 1'b0;
        end
        $display("  [axi reset] %s at edge %0d: %s", (i == 0) ? "read" : "write", k, seen_bad ? "no response" : "answered");
        expect_eq(seen_bad, 0, "missing AXI response after reset");
        if (!seen_bad) expect_eq(v, 2'b10, "response with XIP disabled, or of a write");
      end
      "TC_TOP_APB_RST": for (i = 0; i < 4; i++) for (k = 0; k < 8; k++) begin
        // i: 0 CSR write, 1 CSR read, 2 TX FIFO write, 3 unmapped read; SETUP starts after edge k
        rst_n = 1'b0; #400; @(posedge clk_apb); #1; rst_n = 1'b1; repeat (k) @(posedge clk_apb); #1;
        psel = 1'b1; penable = 1'b0; pwrite = (i == 0) || (i == 2); pwdata = 32'h5;
        paddr = (i == 0) ? A_CS_CFG : (i == 1) ? A_ID : (i == 2) ? A_TXF : 16'h2000;
        @(posedge clk_apb); #1; penable = 1'b1;
        seen_bad = 1'b1; used = 0;
        while (seen_bad && used < 20) begin @(posedge clk_apb); used++; seen_bad = !pready; end
        v = prdata; v2 = pslverr;
        #1; psel = 1'b0; penable = 1'b0; pwrite = 1'b0;
        $display("  [apb reset] case %0d after edge %0d: %s, %0d ACCESS cycles", i, k, seen_bad ? "no PREADY" : "done", used);
        expect_eq(seen_bad, 0, "missing PREADY after reset");
        if (k == 7) expect_eq(used, ((i < 2) ? 2 : 1) + (`ASIL == 2), "ACCESS cycles of a transfer long after the reset");
        if (!seen_bad) begin
          expect_eq(v2, (i == 3) ? 1 : 0, "PSLVERR after reset");
          if (i == 1) expect_eq(v, QSPI_ID, "identification register after reset");
          if (i == 0) begin apb_rd(A_CS_CFG, v); expect_eq(v, 32'h5, "register written right after reset"); end
          if (i == 2) begin apb_rd(A_STS, v); expect_eq(v[2], 0, "STS.tx_empty after a push right after reset"); end
        end
      end
      "TC_TOP_TGT_FAULT": for (k = 0; k < 4; k++) begin
        apb_wr(A_CTRL, 32'h1); irq_clear();          // controller role
        apb_wr(A_LEN, 32'd8);
        apb_wr(A_CMD, (32'd1 << 31) | (32'd1 << 21) | 32'h03);
        repeat (6) @(posedge clk_apb); #1;
        case (k)                                     // one-cycle fault in the idle target engine
          0: force dut.u_target_engine.reg_frame_done_pulse = 1'b1;
          1: force dut.u_target_engine.reg_cs_rise_d = 1'b1;
          2: force dut.u_target_engine.reg_rx_partial_pulse = 1'b1;
          default: force dut.u_target_engine.reg_frame_cfg_err_pulse = 1'b1;
        endcase
        @(posedge clk_apb); #1;
        release dut.u_target_engine.reg_frame_done_pulse;
        release dut.u_target_engine.reg_cs_rise_d;
        release dut.u_target_engine.reg_rx_partial_pulse;
        release dut.u_target_engine.reg_frame_cfg_err_pulse;
        apb_rd(A_IRQ_RAW, v); apb_rd(A_STS, v2);
        $display("  [target fault %0d] IRQ_RAW=0x%0h, busy=%0b", k, v, v2[0]);
        expect_eq(v2[0], 1, "STS.busy, the controller command still runs");
        expect_eq(v, 0, "IRQ_RAW after a fault in the target engine");
        wait_idle(400, used); apb_rd(A_IRQ_RAW, v);
        expect_eq(v, 1, "IRQ_RAW after the command: done only");
        repeat (2) apb_rd(A_RXF, v);
      end
      "TC_TOP_TGT_EN_EDGE": begin
        // i: 0 clear en, 1 change the role, 2 clear en after a partial word, 3 illegal word length
        for (i = 0; i < 4; i++) begin
          n_tgt_evt = 0; n_tgt_late = 0; n_tgt_lost = 0;
          for (k = 0; k < 90; k++) begin             // CS rises 1 to 90 ns after a fixed clock edge
            apb_wr(A_CTRL, 32'h0); apb_wr(A_FRAME, (i == 3) ? 32'd1 : 32'd7); apb_wr(A_CTRL, 32'h3);
            repeat (4) @(posedge clk_apb);
            sclk_tgt = 1'b0; cs_tgt_n = 1'b0; #60;
            repeat ((i == 2) ? 12 : 8) begin sclk_tgt = 1'b1; #30; sclk_tgt = 1'b0; #30; end
            repeat (3) @(posedge clk_apb);
            fork
              begin repeat (3) @(posedge clk_apb); apb_wr(A_CTRL, (i == 1) ? 32'h1 : 32'h0); end
              begin #(k + 1); cs_tgt_n = 1'b1; end
            join
            repeat (12) @(posedge clk_apb);
          end
          $display("  [enable edge %0d] %0d event cycles, %0d after the enable was cleared, %0d lost",
                   i, n_tgt_evt, n_tgt_late, n_tgt_lost);
          expect_eq(n_tgt_lost, 0, "frame events that set no cause");
          if (n_tgt_late == 0) begin
            errors++; $display("  CHECK FAIL: no event arrived after the enable was cleared");
          end
        end
      end
      default: begin errors++; $display("unknown testcase %s", tc); end
    endcase
    if (errors == 0) $display("TEST %s PASS", tc);
    else             $display("TEST %s FAIL (%0d errors)", tc, errors);
    $finish;
  end

  initial begin #5_000_000; $display("TEST %s FAIL (global timeout)", tc); $finish; end
endmodule
