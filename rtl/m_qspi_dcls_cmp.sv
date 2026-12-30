/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Timing and compare part of one lockstep region (SM-06, SM-10A, SM-10B). It delays
 *                the region inputs by 2 cycles for the copy, delays the main outputs by 2 cycles
 *                for the compare, and releases the reset of the copy 2 cycles late. The functional
 *                outputs do not pass through this module. Every port belongs to the one clock of
 *                the region.
 */
`timescale 1ns/1ps

module m_qspi_dcls_cmp #(
  // Parameter Description: number of input bits of the region.
  // Parameter values: 1 or greater; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_IN_W = 32'd32,
  // Parameter Description: number of compared output bits of the region.
  // Parameter values: 1 or greater; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_OUT_W = 32'd32,
  localparam logic [31:0] LPARA_GRP_W = 32'd4,
  localparam logic [31:0] LPARA_GRP = (PARA_OUT_W + LPARA_GRP_W - 32'd1) / LPARA_GRP_W
) (
  // Clock and reset of the region
  input  wire                   i_clk_dom,
  input  wire                   i_rst_n_dom,

  // Scan test controls
  input  wire                   i_scan_mode,
  input  wire                   i_rst_n_scan,

  // Self-test: invert one compared bit
  input  wire                   i_inject,

  // Region inputs, and the delayed inputs and reset of the copy
  input  wire  [PARA_IN_W-1:0]  i_in,
  output logic [PARA_IN_W-1:0]  o_in_dly,
  output logic                  o_rst_n_copy,

  // Outputs of the main logic and of the copy
  input  wire  [PARA_OUT_W-1:0] i_main_out,
  input  wire  [PARA_OUT_W-1:0] i_copy_out,

  // Result: every mismatch, and a mismatch that was not injected
  output logic                  o_alarm,
  output logic                  o_fatal
);

  logic reg_alarm;
  logic reg_fatal;

  logic [PARA_IN_W-1:0]  reg_in_d1;
  logic [PARA_IN_W-1:0]  reg_in_d2;
  logic [PARA_OUT_W-1:0] reg_out_d1;
  logic [PARA_OUT_W-1:0] reg_out_d2;
  logic [1:0]            reg_run;
  logic [LPARA_GRP*LPARA_GRP_W-1:0] w_diff;
  logic [LPARA_GRP-1:0]  reg_diff;
  logic                  reg_diff_inj;

  // Input and output delay lines, and the start of the copy.
  always_ff @(posedge i_clk_dom, negedge i_rst_n_dom) begin : p_ff_delay
    if (!i_rst_n_dom) begin
      reg_in_d1 <= '0;
      reg_in_d2 <= '0;
      reg_out_d1 <= '0;
      reg_out_d2 <= '0;
      reg_run <= 2'b00;
    end else begin
      reg_in_d1 <= i_in;
      reg_in_d2 <= reg_in_d1;
      reg_out_d1 <= i_main_out;
      reg_out_d2 <= reg_out_d1;
      reg_run <= {reg_run[0], 1'b1};
    end
  end

  // Delayed inputs of the copy.
  assign o_in_dly = reg_in_d2;

  // Scan tests control the reset of the copy directly.
  VLSIT_CELL_MUX2 u_dont_touch_scan_rst_copy (
    .I0 (reg_run[1]),
    .I1 (i_rst_n_scan),
    .S  (i_scan_mode),
    .Z  (o_rst_n_copy)
  );

  // Bitwise difference; the injected error changes the compare input only.
  always_comb begin : p_com_diff
    w_diff = '0;
    w_diff[PARA_OUT_W-1:0] = reg_out_d2 ^ i_copy_out;
    w_diff[0] = w_diff[0] ^ i_inject;
  end

  // Two compare stages: groups of 4 bits, then all groups.
  always_ff @(posedge i_clk_dom, negedge i_rst_n_dom) begin : p_ff_compare
    if (!i_rst_n_dom) begin
      reg_diff <= '0;
      reg_diff_inj <= 1'b0;
      reg_alarm <= 1'b0;
      reg_fatal <= 1'b0;
    end else begin
      for (int grp = 0; grp < LPARA_GRP; grp++)
        reg_diff[grp] <= reg_run[1] & (|w_diff[(grp * LPARA_GRP_W) +: LPARA_GRP_W]);
      reg_diff_inj <= i_inject;
      reg_alarm <= |reg_diff;
      reg_fatal <= (|reg_diff) & ~reg_diff_inj;
    end
  end

  // Registered results.
  assign o_alarm = reg_alarm;
  assign o_fatal = reg_fatal;

endmodule
