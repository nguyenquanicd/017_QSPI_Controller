/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Serializes XIP and indirect requests onto the controller timing engine.
 *                A granted XIP request remains the owner until its full burst completes.
 *                A request that can no longer be served (target role or disabled) is flushed
 *                with an error to its owner instead of waiting forever (BUG-007). The same
 *                holds for every request while i_abort is HIGH. With safety mechanisms a request
 *                waits until its code is checked, and a wrong one is flushed.
 */
`timescale 1ns/1ps

module m_qspi_arbiter #(
  // Parameter Description: controller command payload width.
  // Parameter values: 1 or greater; default is 143.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CMD_DATA_W = 32'd143
) (
  // Controller clock and reset
  input  wire                        i_clk_serial,
  input  wire                        i_rst_n_serial,

  // Controller availability (synchronized CSR enable and role, abort level)
  input  wire                        i_ctrl_en,
  input  wire                        i_target_role,
  input  wire                        i_abort,

  // Result of the command check: not ready yet, and wrong
  input  wire                        i_cmd_hold,
  input  wire                        i_cmd_bad,

  // Request sources
  input  wire                        i_xip_valid,
  output logic                       o_xip_ready,
  input  wire  [PARA_CMD_DATA_W-1:0] i_xip_data,
  input  wire                        i_indirect_valid,
  output logic                       o_indirect_ready,
  input  wire  [PARA_CMD_DATA_W-1:0] i_indirect_data,

  // Controller engine request and completion
  output logic                       o_cmd_valid,
  input  wire                        i_cmd_ready,
  input  wire                        i_cmd_done,
  input  wire                        i_cmd_err,
  output logic                       o_cmd_owner_xip,
  output logic [PARA_CMD_DATA_W-1:0] o_cmd_data,
  output logic                       o_busy,
  output logic                       o_done_xip,
  output logic                       o_done_indirect,
  output logic                       o_err_xip,
  output logic                       o_err_indirect,
  output logic                       o_flush_indirect
);

  logic [PARA_CMD_DATA_W-1:0] reg_cmd_data;
  logic reg_cmd_valid;
  logic reg_owner_xip;
  logic reg_active;
  logic reg_rr_xip_first;
  logic reg_flush_pulse;
  logic w_accept_xip;
  logic w_accept_indirect;
  logic w_unservable;
  logic w_flush;
  logic w_take;
  logic w_cmd_end;

  // Grant one source according to the round-robin preference while the engine is free.
  // Requests are granted even when the controller cannot serve them, so they can be flushed.
  always_comb begin : p_com_arb_gnt
    w_accept_xip = 1'b0;
    w_accept_indirect = 1'b0;
    o_xip_ready = 1'b0;
    o_indirect_ready = 1'b0;
    w_unservable = ~i_ctrl_en | i_target_role | i_abort | i_cmd_bad;
    w_flush = reg_cmd_valid & w_unservable;
    w_take = reg_cmd_valid & i_cmd_ready & ~i_cmd_hold;
    w_cmd_end = reg_active & (i_cmd_done | i_cmd_err);
    if (!reg_cmd_valid && !reg_active && !reg_flush_pulse) begin
      if (reg_rr_xip_first) begin
        if (i_xip_valid) begin
          w_accept_xip = 1'b1;
          o_xip_ready = 1'b1;
        end else if (i_indirect_valid) begin
          w_accept_indirect = 1'b1;
          o_indirect_ready = 1'b1;
        end
      end else begin
        if (i_indirect_valid) begin
          w_accept_indirect = 1'b1;
          o_indirect_ready = 1'b1;
        end else if (i_xip_valid) begin
          w_accept_xip = 1'b1;
          o_xip_ready = 1'b1;
        end
      end
    end
  end

  // Hold the command payload and owner until the engine accepts and completes the operation.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_arb
    if (!i_rst_n_serial) begin
      reg_cmd_data <= '0;
      reg_cmd_valid <= 1'b0;
      reg_owner_xip <= 1'b0;
      reg_active <= 1'b0;
      reg_rr_xip_first <= 1'b1;
      reg_flush_pulse <= 1'b0;
    end else begin
      // The engine never accepts while unservable, so a flushed request completes here once.
      reg_flush_pulse <= w_flush;
      if (w_accept_xip) begin
        reg_cmd_data <= i_xip_data;
        reg_owner_xip <= 1'b1;
      end else if (w_accept_indirect) begin
        reg_cmd_data <= i_indirect_data;
        reg_owner_xip <= 1'b0;
      end
      if (w_flush || w_take)
        reg_cmd_valid <= 1'b0;
      else if (w_accept_xip || w_accept_indirect)
        reg_cmd_valid <= 1'b1;
      if (w_cmd_end)
        reg_active <= 1'b0;
      else if (w_take && !w_flush)
        reg_active <= 1'b1;
      if (w_cmd_end || w_flush)
        reg_rr_xip_first <= ~reg_owner_xip;
    end
  end

  // Expose a stable command bundle and completion pulses for the selected owner.
  always_comb begin : p_com_arb_out
    o_cmd_valid = reg_cmd_valid & ~w_unservable & ~i_cmd_hold;
    o_cmd_owner_xip = reg_owner_xip;
    o_cmd_data = reg_cmd_data;
    o_busy = reg_cmd_valid | reg_active;
    o_done_xip = reg_active & i_cmd_done & reg_owner_xip;
    o_done_indirect = reg_active & i_cmd_done & ~reg_owner_xip;
    o_err_xip = ((reg_active & i_cmd_err) | reg_flush_pulse) & reg_owner_xip;
    o_err_indirect = ((reg_active & i_cmd_err) | reg_flush_pulse) & ~reg_owner_xip;
    o_flush_indirect = reg_flush_pulse & ~reg_owner_xip;
  end

endmodule
