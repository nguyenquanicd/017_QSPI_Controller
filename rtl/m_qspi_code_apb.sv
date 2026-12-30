/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Codes of the crossing bundles on the APB side (SM-05): makes the codes of
 *                configuration, control and command, checks the result, and repeats both
 *                configurations. APB clock domain.
 */
`timescale 1ns/1ps

module m_qspi_code_apb #(
  // Parameter Description: width of the configuration bundle for the AXI domain.
  // Parameter values: 1 or greater; default is 112.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CFG_W = 32'd112,
  // Parameter Description: width of the control bundle for the serial domain.
  // Parameter values: 1 or greater; default is 3.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CTRL_W = 32'd3,
  // Parameter Description: width of one serial command.
  // Parameter values: 1 or greater; default is 143.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CMD_W = 32'd143,
  localparam logic [31:0] LPARA_CODE_W = 32'd16,
  localparam logic [31:0] LPARA_POLY = 32'h0000_1021,
  localparam logic [31:0] LPARA_XOR_OUT = 32'h0000_FFFF,
  localparam logic [31:0] LPARA_CODE8_W = 32'd8,
  localparam logic [31:0] LPARA_RSP_W = 32'd2
) (
  // APB clock and reset
  input  wire                      i_clk_apb,
  input  wire                      i_rst_n_apb,

  // Configuration, control and command bundles, with their codes
  input  wire  [PARA_CFG_W-1:0]    i_cfg,
  output logic [LPARA_CODE_W-1:0]  o_cfg_code,
  input  wire  [PARA_CTRL_W-1:0]   i_ctrl,
  output logic [LPARA_CODE8_W-1:0] o_ctrl_code,
  input  wire  [PARA_CMD_W-1:0]    i_cmd,
  output logic [LPARA_CODE_W-1:0]  o_cmd_code,

  // Repeated transfer of the configuration and control bundles
  input  wire                      i_cfg_ready,
  input  wire                      i_ctrl_ready,
  output logic                     o_cfg_refresh,
  output logic                     o_ctrl_refresh,

  // Result of an indirect command with its code, and the checked result
  input  wire                      i_rsp_valid,
  input  wire  [1:0]               i_rsp,
  input  wire  [LPARA_CODE8_W-1:0] i_rsp_code,
  output logic [1:0]               o_rsp,

  // Enable of the indirect path
  input  wire                      i_ctrl_en,
  input  wire                      i_fail,
  output logic                     o_ind_en,

  // Self-test and result
  input  wire                      i_inject,
  output logic                     o_alarm
);

  logic [LPARA_CODE8_W-1:0] w_rsp_crc_chk;
  logic w_rsp_bad;
  logic [14:0] reg_refresh_cnt;
  logic reg_cfg_refresh;
  logic reg_ctrl_refresh;

  // Codes of the bundles that leave the APB domain, and of the received result.
  m_qspi_crc #(
    .PARA_CRC_W   (LPARA_CODE_W),
    .PARA_POLY    (LPARA_POLY),
    .PARA_XOR_OUT (LPARA_XOR_OUT),
    .PARA_DATA_W  (PARA_CFG_W)
  ) u_crc_cfg_gen (
    .i_data (i_cfg),
    .o_crc  (o_cfg_code)
  );

  m_qspi_crc #(
    .PARA_DATA_W  (PARA_CTRL_W)
  ) u_crc_ctrl_gen (
    .i_data (i_ctrl),
    .o_crc  (o_ctrl_code)
  );

  m_qspi_crc #(
    .PARA_CRC_W   (LPARA_CODE_W),
    .PARA_POLY    (LPARA_POLY),
    .PARA_XOR_OUT (LPARA_XOR_OUT),
    .PARA_DATA_W  (PARA_CMD_W)
  ) u_crc_ind_gen (
    .i_data (i_cmd),
    .o_crc  (o_cmd_code)
  );

  m_qspi_crc #(
    .PARA_DATA_W  (LPARA_RSP_W)
  ) u_crc_rsp_chk (
    .i_data (i_rsp),
    .o_crc  (w_rsp_crc_chk)
  );

  // A damaged completion ends the command with an error and without done.
  assign w_rsp_bad = i_rsp_valid & (w_rsp_crc_chk != (i_rsp_code ^ {7'd0, i_inject}));
  assign o_rsp = w_rsp_bad ? 2'b11 : i_rsp;
  assign o_alarm = w_rsp_bad;

  // Both configuration mailboxes are sent again every 32768 APB cycles, so a damaged copy is
  // repaired without software.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_refresh
    if (!i_rst_n_apb) begin
      reg_refresh_cnt <= 15'd0;
      reg_cfg_refresh <= 1'b0;
      reg_ctrl_refresh <= 1'b0;
    end else begin
      reg_refresh_cnt <= reg_refresh_cnt + 15'd1;
      if (&reg_refresh_cnt)
        reg_cfg_refresh <= 1'b1;
      else if (i_cfg_ready)
        reg_cfg_refresh <= 1'b0;
      if (&reg_refresh_cnt)
        reg_ctrl_refresh <= 1'b1;
      else if (i_ctrl_ready)
        reg_ctrl_refresh <= 1'b0;
    end
  end

  // Refresh requests to the two mailboxes.
  assign o_cfg_refresh = reg_cfg_refresh;
  assign o_ctrl_refresh = reg_ctrl_refresh;

  // No new indirect command after a fault.
  assign o_ind_en = i_ctrl_en & ~i_fail;

endmodule
