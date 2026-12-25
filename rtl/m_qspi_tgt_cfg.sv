/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : APB-side target configuration: decode of the target enable and word length, and
 *                the values held for the target clock domain while a frame can run.
 */
`timescale 1ns/1ps

module m_qspi_tgt_cfg #(
  localparam logic [31:0] LPARA_TGT_WORD_BITS_RST = 32'd8,
  localparam logic [31:0] LPARA_WORD_LEN_M1_MIN = 32'd3,
  localparam logic [31:0] LPARA_WORD_LEN_M1_MAX = 32'd31
) (
  // APB clock, APB reset, and target reset released on the APB clock
  input  wire        i_clk_apb,
  input  wire        i_rst_n_apb,
  input  wire        i_rst_n_target,

  // CTRL and FRAME fields from the CSR
  input  wire        i_ctrl_en,
  input  wire        i_ctrl_role,
  input  wire        i_ctrl_cpol,
  input  wire        i_ctrl_cpha,
  input  wire        i_ctrl_lsb_first,
  input  wire  [5:0] i_word_len_m1,

  // Target chip select: pad, active-high level for the synchronizers, synchronized level
  input  wire        i_spi_cs_tgt_n,
  output logic       o_tgt_cs_active,
  input  wire        i_tgt_cs_active_apb,

  // Decoded values in the APB domain
  output logic       o_target_apb,
  output logic       o_word_len_ok_apb,

  // Values held for the target domain
  output logic       o_shift_rise,
  output logic       o_cpha,
  output logic       o_target_en,
  output logic       o_lsb_first,
  output logic [5:0] o_word_bits
);

  logic reg_tgt_shift_rise_apb;
  logic reg_tgt_cpha_apb;
  logic reg_tgt_en_apb;
  logic reg_tgt_lsb_first_apb;
  logic [5:0] reg_tgt_word_bits_apb;

  // Active-high chip select for the synchronizers of the APB and AXI domains.
  assign o_tgt_cs_active = ~i_spi_cs_tgt_n;

  // Decode the target enable and the supported word length.
  assign o_target_apb      = i_ctrl_en & i_ctrl_role;
  assign o_word_len_ok_apb = (i_word_len_m1 >= LPARA_WORD_LEN_M1_MIN[5:0]) &
                             (i_word_len_m1 <= LPARA_WORD_LEN_M1_MAX[5:0]);

  // Target clock mode follows the CSR only while the target is disabled, so a mode change
  // cannot make an edge on an active generated clock (BUG-024). These flops replace the frame
  // latches (BUG-036): they are quasi-static for the target domain.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_tgt_clk_sel
    if (!i_rst_n_apb) begin
      reg_tgt_shift_rise_apb <= 1'b0;
      reg_tgt_cpha_apb       <= 1'b0;
    end else if (!o_target_apb) begin
      reg_tgt_shift_rise_apb <= i_ctrl_cpol ^ i_ctrl_cpha;
      reg_tgt_cpha_apb       <= i_ctrl_cpha;
    end
  end

  // Target enable and framing follow the CSR only while the synchronized target CS is inactive,
  // so they stay stable across an external frame (BUG-036). They use the target reset, which is
  // also released on i_clk_apb: the enable is then 0 when the target flops leave reset, so a frame
  // that is already running is ignored (BUG-051).
  always_ff @(posedge i_clk_apb, negedge i_rst_n_target) begin : p_ff_tgt_frame_cfg
    if (!i_rst_n_target) begin
      reg_tgt_en_apb        <= 1'b0;
      reg_tgt_lsb_first_apb <= 1'b0;
      reg_tgt_word_bits_apb <= LPARA_TGT_WORD_BITS_RST[5:0];
    end else if (!i_tgt_cs_active_apb) begin
      reg_tgt_en_apb        <= o_target_apb;
      reg_tgt_lsb_first_apb <= i_ctrl_lsb_first;
      reg_tgt_word_bits_apb <= i_word_len_m1 + 6'd1;
    end
  end

  // Target configuration as held for the whole frame.
  assign o_shift_rise = reg_tgt_shift_rise_apb;
  assign o_cpha       = reg_tgt_cpha_apb;
  assign o_target_en  = reg_tgt_en_apb;
  assign o_lsb_first  = reg_tgt_lsb_first_apb;
  assign o_word_bits  = reg_tgt_word_bits_apb;

endmodule
