/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-31
 * Description  : Pad monitor (SM-14). While a command runs it compares the signals that go to
 *                the pads with the flops of the controller engine, so that a fault of the pin
 *                multiplexer, of the fail-stop gate or of the nets behind the engine is found.
 *                i_clk_serial domain.
 */
`timescale 1ns/1ps

module m_qspi_pad_mon #(
  // Parameter Description: number of controller chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  localparam logic [31:0] LPARA_PADS_W = PARA_NUM_CS + 32'd9
) (
  // Controller clock and reset
  input  wire                     i_clk_serial,
  input  wire                     i_rst_n_serial,

  // {SCLK, CS, IO, OE} at the engine and at the pads
  input  wire  [LPARA_PADS_W-1:0] i_engine,
  input  wire  [LPARA_PADS_W-1:0] i_pads,

  // Compare window (a command runs and no fail-stop) and self-test
  input  wire                     i_busy,
  input  wire                     i_fail,
  input  wire                     i_inject,

  // Result: every mismatch, and a mismatch that was not injected
  output logic                    o_alarm,
  output logic                    o_fatal
);

  logic [LPARA_PADS_W-1:0] reg_engine;
  logic [LPARA_PADS_W-1:0] reg_pads;
  logic reg_en;
  logic reg_bad;
  logic reg_bad_inj;

  // Sample both sides, then compare. The injected error changes one compared bit.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_pad_mon
    if (!i_rst_n_serial) begin
      reg_engine <= '0;
      reg_pads <= '0;
      reg_en <= 1'b0;
      reg_bad <= 1'b0;
      reg_bad_inj <= 1'b0;
    end else begin
      reg_engine <= i_engine;
      reg_pads <= i_pads;
      reg_en <= i_busy & ~i_fail;
      reg_bad <= reg_en & (reg_engine != (reg_pads ^ {{(LPARA_PADS_W-32'd1){1'b0}}, i_inject}));
      reg_bad_inj <= i_inject;
    end
  end

  // Mismatch, and mismatch without an injected error.
  assign o_alarm = reg_bad;
  assign o_fatal = reg_bad & ~reg_bad_inj;

endmodule
