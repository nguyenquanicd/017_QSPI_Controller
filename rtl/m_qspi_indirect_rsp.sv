/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Serial side of the indirect command: holds the result of one command until the
 *                response mailbox takes it.
 */
`timescale 1ns/1ps

module m_qspi_indirect_rsp #(
  localparam logic [31:0] LPARA_RSP_DATA_W = 32'd2
) (
  // Controller clock and reset
  input  wire                         i_clk_serial,
  input  wire                         i_rst_n_serial,

  // Command result from the arbiter
  input  wire                         i_serial_cmd_done,
  input  wire                         i_serial_cmd_err,
  input  wire                         i_serial_cmd_flush,

  // Response mailbox source interface
  output logic                        o_rsp_src_valid,
  input  wire                         i_rsp_src_ready,
  output logic [LPARA_RSP_DATA_W-1:0] o_rsp_src_data
);

  logic reg_rsp_pending;
  logic reg_rsp_err;
  logic reg_rsp_flush;

  // Convert the one-bit command completion into a held cross-domain status response.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_indirect_rsp_src
    if (!i_rst_n_serial) begin
      reg_rsp_pending <= 1'b0;
      reg_rsp_err <= 1'b0;
      reg_rsp_flush <= 1'b0;
    end else begin
      if (!reg_rsp_pending && (i_serial_cmd_done || i_serial_cmd_err)) begin
        reg_rsp_pending <= 1'b1;
        reg_rsp_err <= i_serial_cmd_err;
        reg_rsp_flush <= i_serial_cmd_flush;
      end else if (reg_rsp_pending && i_rsp_src_ready) begin
        reg_rsp_pending <= 1'b0;
      end
    end
  end

  // Mailbox source signals.
  assign o_rsp_src_valid = reg_rsp_pending;
  assign o_rsp_src_data = {reg_rsp_err, reg_rsp_flush};

endmodule
