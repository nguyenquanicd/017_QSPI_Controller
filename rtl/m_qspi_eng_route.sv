/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-28
 * Description  : Serial-side routing of controller engine results to the owner of the command, XIP
 *                or indirect, and the registered controller busy flag.
 */
`timescale 1ns/1ps

module m_qspi_eng_route #(
  // Fill flags of the XIP response FIFO: at most one, two and three free entries.
  localparam logic [31:0] LPARA_RX_LOW_W = 32'd3
) (
  // Serial clock and reset
  input  wire                       i_clk_serial,
  input  wire                       i_rst_n_serial,

  // Owner of the running command
  input  wire                       i_owner_xip,

  // Receive path of the engine
  input  wire                       i_eng_rx_push,
  input  wire                       i_ctrl_rx_full,
  input  wire  [LPARA_RX_LOW_W-1:0] i_xip_rx_low,
  output logic                      o_eng_rx_full,
  output logic [LPARA_RX_LOW_W-1:0] o_eng_rx_low,
  output logic                      o_ctrl_rx_push,

  // Engine errors, and the events of indirect commands {fl_err, rx_err, tx_err}
  input  wire                       i_eng_fl_err,
  input  wire                       i_eng_rx_err,
  input  wire                       i_eng_tx_err,
  output logic                      o_eng_err,
  output logic [2:0]                o_ctrl_event,

  // Activity of the engine and the arbiter
  input  wire                       i_eng_busy,
  input  wire                       i_arb_busy,
  output logic                      o_ctrl_busy
);

  logic reg_ctrl_busy_serial;

  // Route controller receive words to the owner-specific destination. XIP never overflows: its
  // response FIFO stalls SCLK instead (BUG-020).
  assign o_eng_rx_full  = ~i_owner_xip & i_ctrl_rx_full;
  assign o_eng_rx_low   = {LPARA_RX_LOW_W{i_owner_xip}} & i_xip_rx_low;
  assign o_ctrl_rx_push = i_eng_rx_push & ~i_owner_xip;

  // XIP-owned engine events never reach the sticky causes (BUG-013); indirect done is taken from
  // the response mailbox only (BUG-026).
  assign o_eng_err    = i_eng_fl_err | i_eng_tx_err | i_eng_rx_err;
  assign o_ctrl_event = {i_eng_fl_err & ~i_owner_xip, i_eng_rx_err & ~i_owner_xip,
                         i_eng_tx_err & ~i_owner_xip};

  // Controller busy is registered in the serial domain before it is synchronized (BUG-022).
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_ctrl_busy
    if (!i_rst_n_serial)
      reg_ctrl_busy_serial <= 1'b0;
    else
      reg_ctrl_busy_serial <= i_eng_busy | i_arb_busy;
  end

  // Drive the registered busy flag.
  assign o_ctrl_busy = reg_ctrl_busy_serial;

endmodule
