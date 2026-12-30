/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Time limit of one bus burst or command (SM-07). It counts the clock cycles of the
 *                running operation and reports once when the limit is reached.
 */
`timescale 1ns/1ps

module m_qspi_watchdog #(
  // Parameter Description: limit that is used when the programmed limit is 0.
  // Parameter values: 1 through 0xFFFFFF; default is 1000000.
  // Parameter unit: clock cycle
  parameter logic [31:0] PARA_LIMIT_DEF = 32'd1000000,
  localparam logic [31:0] LPARA_LIMIT_TEST = 32'd8
) (
  // Clock and reset of the watched operation
  input  wire         i_clk_dom,
  input  wire         i_rst_n_dom,

  // Operation is running, and its programmed limit
  input  wire         i_run,
  input  wire  [23:0] i_limit,

  // Self-test: use a very short limit
  input  wire         i_inject,

  // Result: every timeout, and a timeout that was not injected
  output logic        o_alarm,
  output logic        o_fatal
);

  logic [7:0]  reg_cnt_low;
  logic [7:0]  reg_cnt_mid;
  logic [7:0]  reg_cnt_high;
  logic        reg_carry_mid;
  logic        reg_carry_high;
  logic        reg_low_ge;
  logic        reg_high_gt;
  logic        reg_high_eq;
  logic [23:0] reg_limit;
  logic        reg_inj;
  logic        reg_hit;
  logic        reg_hit_inj;
  logic        reg_hit_d;

  // Elapsed cycles against the selected limit. The carries between the three bytes are registered
  // one cycle ahead and the compare takes two cycles, which keeps the paths short. The count stops
  // at the limit until the operation ends.
  always_ff @(posedge i_clk_dom, negedge i_rst_n_dom) begin : p_ff_watchdog
    if (!i_rst_n_dom) begin
      reg_cnt_low <= 8'd0;
      reg_cnt_mid <= 8'd0;
      reg_cnt_high <= 8'd0;
      reg_carry_mid <= 1'b0;
      reg_carry_high <= 1'b0;
      reg_low_ge <= 1'b0;
      reg_high_gt <= 1'b0;
      reg_high_eq <= 1'b0;
      reg_limit <= PARA_LIMIT_DEF[23:0];
      reg_inj <= 1'b0;
      reg_hit <= 1'b0;
      reg_hit_inj <= 1'b0;
      reg_hit_d <= 1'b0;
    end else begin
      if (!i_run) begin
        reg_cnt_low <= 8'd0;
        reg_cnt_mid <= 8'd0;
        reg_cnt_high <= 8'd0;
        reg_carry_mid <= 1'b0;
        reg_carry_high <= 1'b0;
      end else if (!reg_hit) begin
        reg_cnt_low <= reg_cnt_low + 8'd1;
        reg_carry_mid <= (reg_cnt_low == 8'hFE);
        reg_carry_high <= (reg_cnt_low == 8'hFE) & (reg_cnt_mid == 8'hFF);
        if (reg_carry_mid)
          reg_cnt_mid <= reg_cnt_mid + 8'd1;
        if (reg_carry_high)
          reg_cnt_high <= reg_cnt_high + 8'd1;
      end
      reg_low_ge <= i_run & ({reg_cnt_mid[3:0], reg_cnt_low} >= reg_limit[11:0]);
      reg_high_gt <= i_run & ({reg_cnt_high, reg_cnt_mid[7:4]} > reg_limit[23:12]);
      reg_high_eq <= i_run & ({reg_cnt_high, reg_cnt_mid[7:4]} == reg_limit[23:12]);
      if (i_inject)
        reg_limit <= LPARA_LIMIT_TEST[23:0];
      else if (i_limit == 24'd0)
        reg_limit <= PARA_LIMIT_DEF[23:0];
      else
        reg_limit <= i_limit;
      reg_inj <= i_inject;
      reg_hit <= i_run & (reg_hit | reg_high_gt | (reg_high_eq & reg_low_ge));
      reg_hit_inj <= reg_inj;
      reg_hit_d <= reg_hit;
    end
  end

  // One pulse for each timeout.
  assign o_alarm = reg_hit & ~reg_hit_d;
  assign o_fatal = o_alarm & ~reg_hit_inj;

endmodule
