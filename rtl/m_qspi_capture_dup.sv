/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Second capture of the read data (SM-13): a second set of sampler flops on
 *                the same pads and with the same controls. This is not a lockstep. Both
 *                samplers work in the same cycle, so their values are compared in every cycle.
 */
`timescale 1ns/1ps

module m_qspi_capture_dup #(
  localparam logic [31:0] LPARA_SMP_W = 32'd6,
  localparam logic [31:0] LPARA_RSP_W = 32'd36
) (
  // Controller clock and reset
  input  wire                    i_clk_serial,
  input  wire                    i_rst_n_serial,

  // Data pads, and the sampler controls {clear, sample, lanes, LSB first}
  input  wire  [3:0]             i_spi_io_i,
  input  wire  [LPARA_SMP_W-1:0] i_smp_ctl,

  // Value of the first sampler
  input  wire  [31:0]            i_rx_acc,

  // Start of a command, its owner, and self-test
  input  wire                    i_cmd_start,
  input  wire                    i_owner_xip,
  input  wire                    i_inject,

  // XIP response word; its error flag (bit 35) is also set from a mismatch to the next command
  input  wire  [LPARA_RSP_W-1:0] i_rsp_data,
  output logic [LPARA_RSP_W-1:0] o_rsp_data,

  // Result: mismatch, and first real mismatch of an indirect command
  output logic                   o_alarm,
  output logic                   o_ind_first
);

  logic [31:0] w_dup_acc;
  logic w_bad;
  logic reg_sampled;
  logic reg_poison;
  logic reg_alarm;

  m_qspi_rx_sampler u_rx_sampler_dup (
    .i_clk_serial   (i_clk_serial),
    .i_rst_n_serial (i_rst_n_serial),
    .i_clr          (i_smp_ctl[5]),
    .i_sample       (i_smp_ctl[4]),
    .i_lanes        (i_smp_ctl[3:1]),
    .i_lsb_first    (i_smp_ctl[0]),
    .i_spi_io_i     (i_spi_io_i),
    .o_rx_acc       (w_dup_acc)
  );

  // Difference of the two samplers.
  assign w_bad = (w_dup_acc != i_rx_acc);

  // An injected error acts when data arrive. It raises the alarm but does not mark the data.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_result
    if (!i_rst_n_serial) begin
      reg_sampled <= 1'b0;
      reg_poison <= 1'b0;
      reg_alarm <= 1'b0;
    end else begin
      reg_sampled <= i_smp_ctl[4];
      reg_alarm <= w_bad | (i_inject & reg_sampled);
      if (w_bad)
        reg_poison <= 1'b1;
      else if (i_cmd_start)
        reg_poison <= 1'b0;
    end
  end

  // First mismatch of an indirect command, and the mark of unreliable data.
  assign o_ind_first = w_bad & ~reg_poison & ~i_owner_xip;
  assign o_rsp_data = {i_rsp_data[LPARA_RSP_W-1] | reg_poison | w_bad,
                       i_rsp_data[LPARA_RSP_W-2:0]};

  // Registered alarm.
  assign o_alarm = reg_alarm;

endmodule
