/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : APB-side status and interrupt logic: busy, role lock, error code, sticky causes
 *                from controller, target and injection events, and the combined interrupt.
 */
`timescale 1ns/1ps

module m_qspi_sts_irq #(
  localparam logic [31:0] LPARA_ERR_CODE_CMD = 32'd1,
  localparam logic [31:0] LPARA_ERR_CODE_TX = 32'd2,
  localparam logic [31:0] LPARA_ERR_CODE_RX = 32'd3
) (
  // APB clock and reset
  input  wire        i_clk_apb,
  input  wire        i_rst_n_apb,

  // Activity of each part of the IP
  input  wire        i_ind_busy,
  input  wire        i_ctrl_busy,
  input  wire        i_target_en,
  input  wire        i_tgt_cs_active,
  input  wire        i_xip_active,
  input  wire        i_abort,

  // Synchronized controller events {fl_err, rx_err, tx_err}
  input  wire  [2:0] i_ctrl_event,

  // Indirect read whose data were captured wrong, counts as rx_err
  input  wire        i_capture_err,

  // Indirect command and APB events
  input  wire        i_ind_done,
  input  wire        i_ind_err,
  input  wire        i_role_veto,

  // Target events and synchronized error toggles {tx, rx}
  input  wire        i_tgt_frame_done,
  input  wire        i_tgt_frame_cfg_err,
  input  wire        i_tgt_rx_partial_err,
  input  wire  [1:0] i_tgt_err_tgl,

  // Interrupt registers {fl_err, rx_err, tx_err, done}
  input  wire  [3:0] i_irq_raw,
  input  wire  [3:0] i_irq_en,
  input  wire  [3:0] i_irq_inj,
  output logic [3:0] o_irq_set,
  output logic [3:0] o_irq_sts,

  // Level conditions {rx_lvl, tx_lvl} with their enable and injection bits
  input  wire  [1:0] i_lvl_cond,
  input  wire  [1:0] i_lvl_en,
  input  wire  [1:0] i_lvl_inj,
  output logic [1:0] o_lvl_raw,
  output logic [1:0] o_lvl_sts,

  // Status fields and the interrupt output
  output logic       o_busy,
  output logic       o_role_lock,
  output logic [2:0] o_err_code,
  output logic       o_int
);

  logic [3:0] reg_irq_inj_d;
  logic [1:0] reg_tgt_err_tgl_apb_d;
  logic [1:0] reg_target_en_d;
  logic [3:0] w_irq_inj_event;
  logic [1:0] w_tgt_err;
  logic w_tgt_event_en;
  logic w_tgt_frame_done;
  logic w_tgt_frame_cfg_err;
  logic w_tgt_rx_partial_err;
  logic w_fl_err_event;
  logic w_rx_err_event;
  logic w_tx_err_event;
  logic w_done_event;

  // Busy comes from registered or synchronized sources (BUG-022). In fail-stop it reads 0: nothing
  // runs at the pins, and a faulty source could hold it HIGH until the reset.
  assign o_busy = ~i_abort & (i_ind_busy | i_ctrl_busy | (i_target_en & i_tgt_cs_active) |
                              i_xip_active);
  // Role changes are vetoed while any work is in flight or target CS is active (BUG-008).
  assign o_role_lock = o_busy | i_tgt_cs_active;

  // Present sticky event causes using the workbook's error class encodings.
  assign o_err_code = i_irq_raw[3] ? LPARA_ERR_CODE_CMD[2:0] :
                      i_irq_raw[1] ? LPARA_ERR_CODE_TX[2:0] :
                      i_irq_raw[2] ? LPARA_ERR_CODE_RX[2:0] : 3'd0;

  // Previous value of the injection bits and of the target error toggles for the edge detection.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_event_edge
    if (!i_rst_n_apb) begin
      reg_irq_inj_d         <= 4'd0;
      reg_tgt_err_tgl_apb_d <= 2'd0;
    end else begin
      reg_irq_inj_d         <= i_irq_inj;
      reg_tgt_err_tgl_apb_d <= i_tgt_err_tgl;
    end
  end

  // A 0 to 1 change of an injection bit is an event like the hardware ones: it sets the raw cause
  // once and W1C clears it, also while the injection bit stays 1 (BUG-046).
  assign w_irq_inj_event = i_irq_inj & ~reg_irq_inj_d;
  // A level change of a toggle is one target error event (BUG-017).
  assign w_tgt_err = i_tgt_err_tgl ^ reg_tgt_err_tgl_apb_d;

  // Target enable of the last two cycles. The target engine checks the enable at the CS rise and
  // sends its frame events two cycles later, also when CTRL was written in between.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_target_en_dly
    if (!i_rst_n_apb)
      reg_target_en_d <= 2'd0;
    else
      reg_target_en_d <= {reg_target_en_d[0], i_target_en};
  end

  // Accept target frame events only from target operation, so that a fault in the unused target
  // engine cannot report a running controller command as done (BUG-055).
  assign w_tgt_event_en       = reg_target_en_d[1];
  assign w_tgt_frame_done     = i_tgt_frame_done & w_tgt_event_en;
  assign w_tgt_frame_cfg_err  = i_tgt_frame_cfg_err & w_tgt_event_en;
  assign w_tgt_rx_partial_err = i_tgt_rx_partial_err & w_tgt_event_en;

  // Combine controller and target events before setting sticky CSR causes.
  assign w_fl_err_event = i_ctrl_event[2] | i_ind_err | i_role_veto | w_tgt_frame_cfg_err;
  // RX errors: controller overflow, full target RX FIFO, partial target word.
  assign w_rx_err_event = (i_ctrl_event[1] | i_capture_err) | w_tgt_err[0] | w_tgt_rx_partial_err;
  assign w_tx_err_event = i_ctrl_event[0] | w_tgt_err[1];
  // Indirect done comes only from the response mailbox; XIP has no sticky cause (BUG-013, BUG-026).
  assign w_done_event = w_tgt_frame_done | i_ind_done;

  // Set each generated write-one-to-clear interrupt cause from its event pulse.
  assign o_irq_set = {w_fl_err_event, w_rx_err_event, w_tx_err_event, w_done_event} | w_irq_inj_event;
  // Each raw cause drives the interrupt while it is enabled.
  assign o_irq_sts = i_irq_raw & i_irq_en;
  // A level cause shows the present condition and is not stored; injection holds it at 1 (DEC-024).
  assign o_lvl_raw = i_lvl_cond | i_lvl_inj;
  assign o_lvl_sts = o_lvl_raw & i_lvl_en;
  // The interrupt combines the sticky and the level causes.
  assign o_int     = (|o_irq_sts) | (|o_lvl_sts);

endmodule
