/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Codes of the crossing bundles on the AXI side (SM-05): checks the configuration,
 *                makes the codes of an XIP request, and closes the XIP window after an error. AXI
 *                clock domain.
 */
`timescale 1ns/1ps

module m_qspi_code_axi #(
  // Parameter Description: width of the configuration bundle for the AXI domain.
  // Parameter values: 1 or greater; default is 112.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CFG_W = 32'd112,
  // Parameter Description: width of one serial command.
  // Parameter values: 1 or greater; default is 143.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CMD_W = 32'd143,
  // Parameter Description: width of one XIP request with its command.
  // Parameter values: 1 or greater; default is 151.
  // Parameter unit: bit
  parameter logic [31:0] PARA_REQ_W = 32'd151,
  localparam logic [31:0] LPARA_CODE_W = 32'd16,
  localparam logic [31:0] LPARA_POLY = 32'h0000_1021,
  localparam logic [31:0] LPARA_XOR_OUT = 32'h0000_FFFF
) (
  // AXI clock and reset
  input  wire                     i_clk_axi,
  input  wire                     i_rst_n_axi,

  // Configuration bundle with its code, and the transfer that delivers it
  input  wire                     i_cfg_valid,
  input  wire  [PARA_CFG_W-1:0]   i_cfg,
  input  wire  [LPARA_CODE_W-1:0] i_cfg_code,

  // Serial command as the arbiter holds it, and complete XIP request, with their codes
  input  wire  [PARA_CMD_W-1:0]   i_cmd,
  input  wire  [PARA_REQ_W-1:0]   i_req,
  output logic [LPARA_CODE_W-1:0] o_cmd_code,
  output logic [LPARA_CODE_W-1:0] o_req_code,

  // Enable of the XIP window, and the conditions that close it
  input  wire                     i_xip_en,
  input  wire                     i_ar_code_bad,
  input  wire                     i_fail,
  output logic                    o_xip_en,

  // Self-test and result
  input  wire                     i_inject,
  output logic                    o_alarm
);

  logic [LPARA_CODE_W-1:0] w_cfg_crc_chk;
  logic [LPARA_CODE_W-1:0] w_xip_cmd_crc;
  logic [LPARA_CODE_W-1:0] w_xip_req_crc;
  logic [LPARA_CODE_W-1:0] reg_cfg_synd;
  logic [LPARA_CODE_W-1:0] reg_xip_cmd_crc;
  logic [LPARA_CODE_W-1:0] reg_xip_req_crc;
  logic reg_cfg_seen;
  logic reg_cfg_seen_d;
  logic reg_cfg_bad;

  // Code of the received configuration, of the command and of the request.
  m_qspi_crc #(
    .PARA_CRC_W   (LPARA_CODE_W),
    .PARA_POLY    (LPARA_POLY),
    .PARA_XOR_OUT (LPARA_XOR_OUT),
    .PARA_DATA_W  (PARA_CFG_W)
  ) u_crc_cfg_chk (
    .i_data (i_cfg),
    .o_crc  (w_cfg_crc_chk)
  );

  m_qspi_crc #(
    .PARA_CRC_W   (LPARA_CODE_W),
    .PARA_POLY    (LPARA_POLY),
    .PARA_XOR_OUT (LPARA_XOR_OUT),
    .PARA_DATA_W  (PARA_CMD_W)
  ) u_crc_xip_gen (
    .i_data (i_cmd),
    .o_crc  (w_xip_cmd_crc)
  );

  m_qspi_crc #(
    .PARA_CRC_W   (LPARA_CODE_W),
    .PARA_POLY    (LPARA_POLY),
    .PARA_XOR_OUT (LPARA_XOR_OUT),
    .PARA_DATA_W  (PARA_REQ_W)
  ) u_crc_req_gen (
    .i_data (i_req),
    .o_crc  (w_xip_req_crc)
  );

  // The request fields are complete one cycle before the request, so its codes are registered.
  always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_crc_axi
    if (!i_rst_n_axi) begin
      reg_xip_cmd_crc <= 16'd0;
      reg_xip_req_crc <= 16'd0;
      reg_cfg_synd <= 16'd0;
      reg_cfg_seen <= 1'b0;
      reg_cfg_seen_d <= 1'b0;
      reg_cfg_bad <= 1'b0;
    end else begin
      reg_xip_cmd_crc <= w_xip_cmd_crc;
      reg_xip_req_crc <= w_xip_req_crc;
      // Continuous check of the configuration in the AXI domain, from its first transfer on.
      reg_cfg_synd <= w_cfg_crc_chk ^ i_cfg_code ^ {15'd0, i_inject};
      reg_cfg_seen <= reg_cfg_seen | i_cfg_valid;
      reg_cfg_seen_d <= reg_cfg_seen;
      reg_cfg_bad <= reg_cfg_seen_d & (|reg_cfg_synd);
    end
  end

  // A request that was built from a damaged configuration gets a wrong code on purpose, so the
  // serial side refuses it.
  assign o_cmd_code = reg_xip_cmd_crc;
  assign o_req_code = reg_xip_req_crc ^ {15'd0, reg_cfg_bad};

  // A damaged configuration, a wrong address code or a fault closes the window.
  assign o_xip_en = i_xip_en & ~reg_cfg_bad & ~i_ar_code_bad & ~i_fail;
  assign o_alarm = reg_cfg_bad;

endmodule
