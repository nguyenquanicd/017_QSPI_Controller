/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Lockstep copy of the AXI domain (SM-10A): AXI XIP subordinate and response packer,
 *                all in i_clk_axi. The mailboxes, FIFO pointers and synchronizers stay outside.
 */
`timescale 1ns/1ps

module m_qspi_dcls_axi #(
  // Parameter Description: AXI address width.
  // Parameter values: 32 through 64; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ADDR_W = 32'd32,
  // Parameter Description: AXI data width.
  // Parameter values: 32, 64 or 128; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_DATA_W = 32'd32,
  // Parameter Description: AXI ID width.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ID_W = 32'd1,
  // Parameter Description: largest accepted burst.
  // Parameter values: 1 through 16; default is 16.
  // Parameter unit: beat count
  parameter logic [31:0] PARA_AXI_MAX_BURST = 32'd16,
  // Parameter Description: base of the XIP window.
  // Parameter values: 32-bit byte address; default is 0.
  // Parameter unit: byte address
  parameter logic [31:0] PARA_XIP_BASE_ADDR = 32'd0,
  // Parameter Description: size of the XIP window.
  // Parameter values: 0 through 0xFFFFFFFF; default is 0.
  // Parameter unit: byte
  parameter logic [31:0] PARA_XIP_SIZE_BYTES = 32'd0,
  localparam logic [31:0] LPARA_BYTE_W = 32'd8,
  localparam logic [31:0] LPARA_LANE_W = $clog2(PARA_AXI_DATA_W / LPARA_BYTE_W),
  localparam logic [31:0] LPARA_IN_W = 32'd157 + 32'd2 * PARA_AXI_ID_W + PARA_AXI_ADDR_W,
  localparam logic [31:0] LPARA_OUT_W = 32'd164 + 32'd2 * PARA_AXI_ID_W + PARA_AXI_DATA_W
) (
  // Clock and reset of the region; no other clock enters
  input  wire                    i_clk_axi,
  input  wire                    i_rst_n_axi,

  // Scan test controls
  input  wire                    i_scan_mode,
  input  wire                    i_rst_n_scan,

  // Inputs of the region and outputs of the main logic, packed as listed below
  input  wire  [LPARA_IN_W-1:0]  i_in,
  input  wire  [LPARA_OUT_W-1:0] i_main_out,

  // Self-test and result
  input  wire                    i_inject,
  output logic                   o_alarm,
  output logic                   o_fatal
);

  // Delayed inputs of the copy.
  logic [PARA_AXI_ID_W-1:0] w_i_awid;
  logic [7:0] w_i_awlen;
  logic w_i_awvalid;
  logic w_i_wlast;
  logic w_i_wvalid;
  logic w_i_bready;
  logic [PARA_AXI_ADDR_W-1:0] w_i_araddr;
  logic [PARA_AXI_ID_W-1:0] w_i_arid;
  logic [7:0] w_i_arlen;
  logic [2:0] w_i_arsize;
  logic [1:0] w_i_arburst;
  logic w_i_arlock;
  logic w_i_arvalid;
  logic w_i_rready;
  // Bit 34 is the window enable after the checks, not the bit of the crossing bundle.
  logic [87:0] w_i_cfg;
  logic w_i_tgt_cs;
  logic w_i_req_ready;
  logic [35:0] w_i_fifo_data;
  logic w_i_fifo_empty;
  logic w_i_word_bad;
  logic w_i_abort;

  // Outputs of the copy.
  logic w_o_awready;
  logic w_o_wready;
  logic [PARA_AXI_ID_W-1:0] w_o_bid;
  logic [1:0] w_o_bresp;
  logic w_o_bvalid;
  logic w_o_arready;
  logic [PARA_AXI_ID_W-1:0] w_o_rid;
  logic [PARA_AXI_DATA_W-1:0] w_o_rdata;
  logic [1:0] w_o_rresp;
  logic w_o_rlast;
  logic w_o_rvalid;
  logic w_o_req_valid;
  logic [7:0] w_o_req_len;
  logic [2:0] w_o_req_size;
  logic [139:0] w_o_req_cmd;
  logic w_o_active;
  logic w_o_fifo_pop;

  logic [LPARA_IN_W-1:0] w_in_dly;
  logic [LPARA_OUT_W-1:0] w_copy_out;
  logic w_rst_n_copy;

  // Unpack the inputs and pack the outputs in the order used by the top module.
  assign {
    w_i_awid, w_i_awlen, w_i_awvalid, w_i_wlast, w_i_wvalid, w_i_bready, w_i_araddr, w_i_arid,
    w_i_arlen, w_i_arsize, w_i_arburst, w_i_arlock, w_i_arvalid, w_i_rready, w_i_cfg, w_i_tgt_cs,
    w_i_req_ready, w_i_fifo_data, w_i_fifo_empty, w_i_word_bad, w_i_abort
  } = w_in_dly;
  // Outputs of the copy, in the same order as the main outputs.
  assign w_copy_out = {
    w_o_awready, w_o_wready, w_o_bid, w_o_bresp, w_o_bvalid, w_o_arready, w_o_rid, w_o_rdata,
    w_o_rresp, w_o_rlast, w_o_rvalid, w_o_req_valid, w_o_req_len, w_o_req_size, w_o_req_cmd,
    w_o_active, w_o_fifo_pop
  };

  m_qspi_dcls_cmp #(
    .PARA_IN_W  (LPARA_IN_W),
    .PARA_OUT_W (LPARA_OUT_W)
  ) u_dcls_cmp (
    .i_clk_dom    (i_clk_axi),
    .i_rst_n_dom  (i_rst_n_axi),
    .i_scan_mode  (i_scan_mode),
    .i_rst_n_scan (i_rst_n_scan),
    .i_inject     (i_inject),
    .i_in         (i_in),
    .o_in_dly     (w_in_dly),
    .o_rst_n_copy (w_rst_n_copy),
    .i_main_out   (i_main_out),
    .i_copy_out   (w_copy_out),
    .o_alarm      (o_alarm),
    .o_fatal      (o_fatal)
  );

  // Nets between the copied blocks.
  logic [LPARA_LANE_W-1:0] w_rsp_lane;
  logic [7:0] w_rsp_len;
  logic [2:0] w_rsp_size;
  logic w_rsp_valid;
  logic w_rsp_ready;
  logic [PARA_AXI_DATA_W-1:0] w_rsp_data;
  logic [1:0] w_rsp_resp;
  logic w_rsp_last;

  // The write data and the attributes that the block ignores are tied to 0.
  m_qspi_axi_xip #(
    .PARA_AXI_ADDR_W     (PARA_AXI_ADDR_W),
    .PARA_AXI_DATA_W     (PARA_AXI_DATA_W),
    .PARA_AXI_ID_W       (PARA_AXI_ID_W),
    .PARA_AXI_MAX_BURST  (PARA_AXI_MAX_BURST),
    .PARA_XIP_BASE_ADDR  (PARA_XIP_BASE_ADDR),
    .PARA_XIP_SIZE_BYTES (PARA_XIP_SIZE_BYTES)
  ) u_axi_xip (
    .i_clk_axi            (i_clk_axi),
    .i_rst_n_axi          (w_rst_n_copy),
    .i_axi_awaddr         ('0),
    .i_axi_awid           (w_i_awid),
    .i_axi_awlen          (w_i_awlen),
    .i_axi_awsize         (3'd0),
    .i_axi_awburst        (2'd0),
    .i_axi_awlock         (1'b0),
    .i_axi_awcache        (4'd0),
    .i_axi_awprot         (3'd0),
    .i_axi_awqos          (4'd0),
    .i_axi_awregion       (4'd0),
    .i_axi_awvalid        (w_i_awvalid),
    .o_axi_awready        (w_o_awready),
    .i_axi_wdata          ('0),
    .i_axi_wstrb          ('0),
    .i_axi_wlast          (w_i_wlast),
    .i_axi_wvalid         (w_i_wvalid),
    .o_axi_wready         (w_o_wready),
    .o_axi_bid            (w_o_bid),
    .o_axi_bresp          (w_o_bresp),
    .o_axi_bvalid         (w_o_bvalid),
    .i_axi_bready         (w_i_bready),
    .i_axi_araddr         (w_i_araddr),
    .i_axi_arid           (w_i_arid),
    .i_axi_arlen          (w_i_arlen),
    .i_axi_arsize         (w_i_arsize),
    .i_axi_arburst        (w_i_arburst),
    .i_axi_arlock         (w_i_arlock),
    .i_axi_arcache        (4'd0),
    .i_axi_arprot         (3'd0),
    .i_axi_arqos          (4'd0),
    .i_axi_arregion       (4'd0),
    .i_axi_arvalid        (w_i_arvalid),
    .o_axi_arready        (w_o_arready),
    .o_axi_rid            (w_o_rid),
    .o_axi_rdata          (w_o_rdata),
    .o_axi_rresp          (w_o_rresp),
    .o_axi_rlast          (w_o_rlast),
    .o_axi_rvalid         (w_o_rvalid),
    .i_axi_rready         (w_i_rready),
    .i_xip_en             (w_i_cfg[34]),
    .i_tgt_cs_active      (w_i_tgt_cs),
    .i_ctrl_en            (w_i_cfg[83]),
    .i_ctrl_role          (w_i_cfg[82]),
    .i_ctrl_cpol          (w_i_cfg[81]),
    .i_ctrl_cpha          (w_i_cfg[80]),
    .i_ctrl_lsb_first     (w_i_cfg[79]),
    .i_ctrl_divisor       (w_i_cfg[78:63]),
    .i_cs_setup           (w_i_cfg[62:55]),
    .i_cs_hold            (w_i_cfg[54:47]),
    .i_cs_high            (w_i_cfg[46:39]),
    .i_cs_sel             (w_i_cfg[38:35]),
    .i_rx_delay           (w_i_cfg[87:84]),
    .i_xip_cfg_format     (w_i_cfg[33:31]),
    .i_xip_cfg_addr_bytes (w_i_cfg[30:29]),
    .i_xip_cfg_dummy_cyc  (w_i_cfg[28:21]),
    .i_xip_cfg_opcode     (w_i_cfg[20:13]),
    .i_xip_mode_count     (w_i_cfg[12:8]),
    .i_xip_mode_value     (w_i_cfg[7:0]),
    .o_xip_req_valid      (w_o_req_valid),
    .i_xip_req_ready      (w_i_req_ready),
    .o_xip_req_len        (w_o_req_len),
    .o_xip_req_size       (w_o_req_size),
    .o_xip_req_cmd_data   (w_o_req_cmd),
    .o_xip_rsp_lane       (w_rsp_lane),
    .o_xip_rsp_len        (w_rsp_len),
    .o_xip_rsp_size       (w_rsp_size),
    .o_xip_rsp_active     (w_o_active),
    .i_xip_rsp_valid      (w_rsp_valid),
    .o_xip_rsp_ready      (w_rsp_ready),
    .i_xip_rsp_data       (w_rsp_data),
    .i_xip_rsp_resp       (w_rsp_resp),
    .i_xip_rsp_last       (w_rsp_last)
  );

  m_qspi_xip_rsp_pack #(
    .PARA_AXI_DATA_W (PARA_AXI_DATA_W)
  ) u_xip_rsp_pack (
    .i_clk_axi      (i_clk_axi),
    .i_rst_n_axi    (w_rst_n_copy),
    .i_burst_active (w_o_active),
    .i_burst_lane   (w_rsp_lane),
    .i_burst_len    (w_rsp_len),
    .i_burst_size   (w_rsp_size),
    .i_fifo_data    (w_i_fifo_data),
    .i_fifo_empty   (w_i_fifo_empty),
    .o_fifo_pop     (w_o_fifo_pop),
    .i_word_bad     (w_i_word_bad),
    .i_abort        (w_i_abort),
    .o_rsp_valid    (w_rsp_valid),
    .i_rsp_ready    (w_rsp_ready),
    .o_rsp_data     (w_rsp_data),
    .o_rsp_resp     (w_rsp_resp),
    .o_rsp_last     (w_rsp_last)
  );

endmodule
