/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : APB-side selection of the controller or target FIFOs by the CTRL role: status and
 *                read data to the APB, registered push and pop strobes to the FIFOs.
 */
`timescale 1ns/1ps

module m_qspi_fifo_route (
  // APB clock and reset
  input  wire         i_clk_apb,
  input  wire         i_rst_n_apb,

  // Selected role
  input  wire         i_role_target,

  // Accesses from the APB decode
  input  wire         i_apb_psel,
  input  wire         i_tx_push,
  input  wire  [31:0] i_tx_data,
  input  wire         i_rx_pop,
  input  wire         i_role_veto,

  // Controller FIFO status and data
  input  wire         i_ctrl_tx_full,
  input  wire         i_ctrl_tx_nonempty,
  input  wire         i_ctrl_rx_empty,
  input  wire         i_ctrl_rx_full,
  input  wire  [31:0] i_ctrl_rx_data,
  input  wire         i_ctrl_rx_bad,

  // Target FIFO status and data
  input  wire         i_tgt_tx_full,
  input  wire         i_tgt_tx_nonempty,
  input  wire         i_tgt_rx_empty,
  input  wire         i_tgt_rx_full,
  input  wire  [31:0] i_tgt_rx_data,

  // Status and data of the selected FIFOs
  output logic        o_tx_full,
  output logic        o_tx_empty,
  output logic        o_rx_empty,
  output logic        o_rx_full,
  output logic [31:0] o_rx_data,
  output logic        o_rx_bad,

  // Registered strobes to the FIFOs and the interrupt logic
  output logic        o_ctrl_tx_push,
  output logic        o_tgt_tx_push,
  output logic        o_ctrl_rx_pop,
  output logic        o_tgt_rx_pop,
  output logic [31:0] o_tx_push_data,
  output logic        o_role_veto
);

  logic reg_ctrl_tx_push;
  logic reg_tgt_tx_push;
  logic reg_ctrl_rx_pop;
  logic reg_tgt_rx_pop;
  logic reg_role_veto;
  logic [31:0] reg_tx_push_data;

  // Select the APB-visible role-specific queue status and read data.
  assign o_tx_full  = i_role_target ? i_tgt_tx_full : i_ctrl_tx_full;
  assign o_rx_empty = i_role_target ? i_tgt_rx_empty : i_ctrl_rx_empty;
  assign o_rx_data  = i_role_target ? i_tgt_rx_data : i_ctrl_rx_data;
  // Only the controller words have a code.
  assign o_rx_bad   = i_ctrl_rx_bad & ~i_role_target;
  // The other flags come from the APB-side ports of each FIFO as well (BUG-022).
  assign o_tx_empty = i_role_target ? ~i_tgt_tx_nonempty : ~i_ctrl_tx_nonempty;
  assign o_rx_full  = i_role_target ? i_tgt_rx_full : i_ctrl_rx_full;

  // FIFO strobes leave the APB decode through flops (BUG-039). The access completes without a wait
  // state; the strobe acts in the next cycle, which is at the latest the SETUP phase of the next
  // transfer, so that transfer already sees the new data and flags.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_apb_fifo_strobe
    if (!i_rst_n_apb) begin
      reg_ctrl_tx_push <= 1'b0;
      reg_tgt_tx_push  <= 1'b0;
      reg_ctrl_rx_pop  <= 1'b0;
      reg_tgt_rx_pop   <= 1'b0;
      reg_role_veto    <= 1'b0;
      reg_tx_push_data <= '0;
    end else begin
      reg_ctrl_tx_push <= i_tx_push & ~i_role_target;
      reg_tgt_tx_push  <= i_tx_push & i_role_target;
      reg_ctrl_rx_pop  <= i_rx_pop & ~i_role_target;
      reg_tgt_rx_pop   <= i_rx_pop & i_role_target;
      reg_role_veto    <= i_role_veto;
      if (i_apb_psel)
        reg_tx_push_data <= i_tx_data;
    end
  end

  // Drive the registered strobes.
  assign o_ctrl_tx_push = reg_ctrl_tx_push;
  assign o_tgt_tx_push  = reg_tgt_tx_push;
  assign o_ctrl_rx_pop  = reg_ctrl_rx_pop;
  assign o_tgt_rx_pop   = reg_tgt_rx_pop;
  assign o_tx_push_data = reg_tx_push_data;
  assign o_role_veto    = reg_role_veto;

endmodule
