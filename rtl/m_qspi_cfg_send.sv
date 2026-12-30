/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : APB-side send control of the configuration mailboxes to AXI and serial, and the
 *                hold of an indirect command until the newest CTRL value has arrived.
 */
`timescale 1ns/1ps

module m_qspi_cfg_send #(
  // Parameter Description: width of the configuration bundle for the AXI domain.
  // Parameter values: 1 or greater; default is 88.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CFG_AXI_W = 32'd88,
  localparam logic [31:0] LPARA_CTRL_CFG_W = 32'd3
) (
  // APB clock and reset
  input  wire                         i_clk_apb,
  input  wire                         i_rst_n_apb,

  // Configuration values from the CSR
  input  wire  [PARA_CFG_AXI_W-1:0]   i_cfg_axi,
  input  wire  [LPARA_CTRL_CFG_W-1:0] i_cfg_ctrl,

  // Requests to send an unchanged value again
  input  wire                         i_cfg_refresh,
  input  wire                         i_ctrl_refresh,

  // Source handshake of the AXI configuration mailbox
  output logic                        o_cfg_mbx_valid,
  input  wire                         i_cfg_mbx_ready,

  // Source handshake of the serial CTRL mailbox
  output logic                        o_ctrl_mbx_valid,
  input  wire                         i_ctrl_mbx_ready,

  // Indirect command from its source to the command mailbox
  input  wire                         i_cmd_valid,
  output logic                        o_cmd_ready,
  output logic                        o_cmd_mbx_valid,
  input  wire                         i_cmd_mbx_ready
);

  logic [PARA_CFG_AXI_W-1:0] reg_cfg_sent_apb;
  logic reg_cfg_init_apb;
  logic [LPARA_CTRL_CFG_W-1:0] reg_ctrl_sent_apb;
  logic reg_ctrl_init_apb;
  logic w_ctrl_mbx_idle;

  // The XIP profile crosses APB->AXI as one bundle and is re-sent whenever it changes, so an
  // AXI read never sees a mixture of old and new fields (BUG-015).
  assign o_cfg_mbx_valid = reg_cfg_init_apb | i_cfg_refresh | (i_cfg_axi != reg_cfg_sent_apb);

  // Remember the profile that was sent last.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_cfg_mbx_src
    if (!i_rst_n_apb) begin
      reg_cfg_sent_apb <= '0;
      reg_cfg_init_apb <= 1'b1;
    end else if (o_cfg_mbx_valid && i_cfg_mbx_ready) begin
      reg_cfg_sent_apb <= i_cfg_axi;
      reg_cfg_init_apb <= 1'b0;
    end
  end

  // CTRL {cpol, en, role} crosses APB->SERIAL as one bundle and is re-sent whenever it changes, so
  // the serial domain never sees a mixed value (BUG-034).
  assign o_ctrl_mbx_valid = reg_ctrl_init_apb | i_ctrl_refresh | (i_cfg_ctrl != reg_ctrl_sent_apb);

  // Remember the CTRL value that was sent last.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_ctrl_mbx_src
    if (!i_rst_n_apb) begin
      reg_ctrl_sent_apb <= '0;
      reg_ctrl_init_apb <= 1'b1;
    end else if (o_ctrl_mbx_valid && i_ctrl_mbx_ready) begin
      reg_ctrl_sent_apb <= i_cfg_ctrl;
      reg_ctrl_init_apb <= 1'b0;
    end
  end

  // A command enters its own mailbox only when the serial domain has acknowledged the newest CTRL
  // value, so it cannot overtake the enable or role it depends on (BUG-052).
  assign w_ctrl_mbx_idle = i_ctrl_mbx_ready & ~o_ctrl_mbx_valid;
  assign o_cmd_mbx_valid = i_cmd_valid & w_ctrl_mbx_idle;
  assign o_cmd_ready     = i_cmd_mbx_ready & w_ctrl_mbx_idle;

endmodule
