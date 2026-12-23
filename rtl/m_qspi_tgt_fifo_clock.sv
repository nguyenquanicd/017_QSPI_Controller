/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-11-02
 * Description  : Selects sample/shift SCLK phases (DEC-016, DEC-018) and freezes the TX-head
 *                state at the CS-active edge. No latch is used (BUG-036): the edge selector is
 *                an APB flop that changes only while the target is disabled, and the head state
 *                is held by flops clocked by the CS-active edge. In scan mode all three clocks
 *                are i_clk_scan (BUG-043).
 */
`timescale 1ns/1ps

module m_qspi_tgt_fifo_clock (
  // External target SCLK and frame control
  input  wire        i_clk_spi_tgt,
  input  wire        i_spi_cs_tgt_n,
  input  wire        i_rst_n_tgt,
  // Scan mode select and scan clock
  input  wire        i_scan_mode,
  input  wire        i_clk_scan,
  // Quasi-static edge selector from APB: 1 = shift on the rising SCLK edge
  input  wire        i_shift_edge_rise,
  // APB TX-head slot state, sampled at the CS-active edge
  input  wire        i_head_valid,
  input  wire        i_head_token,
  output logic       o_head_valid_cfg,
  output logic       o_head_token_cfg,
  // Selected positive-edge target clocks
  output logic       o_clk_tgt_shift,
  output logic       o_clk_tgt_sample
);

  logic w_clk_spi_tgt_n;
  logic w_sample_edge_rise;
  logic w_clk_cs_func;
  logic w_clk_cs_active;
  logic w_clk_shift_func;
  logic w_clk_sample_func;

  // The sample edge is always the edge opposite to the shift edge.
  VLSIT_CELL_INV u_dont_touch_sam_sel_inv (
    .I  (i_shift_edge_rise),
    .ZN (w_sample_edge_rise)
  );

  // The APB head slot state is frozen at CS fall: a head written in the synchronizer window
  // after CS fell is neither sent nor acknowledged in this frame (BUG-028). Any mixture of the
  // two sampled bits reads as "no head" in the target engine.
  VLSIT_CELL_CKINV u_dont_touch_cs_clk_inv (
    .I  (i_spi_cs_tgt_n),
    .ZN (w_clk_cs_func)
  );

  VLSIT_CELL_CKMUX2 u_dont_touch_scan_cs_clk (
    .I0 (w_clk_cs_func),
    .I1 (i_clk_scan),
    .S  (i_scan_mode),
    .Z  (w_clk_cs_active)
  );

  VLSIT_CELL_DFF_RN u_dont_touch_tgt_head_valid_ff (
    .CK (w_clk_cs_active),
    .RN (i_rst_n_tgt),
    .D  (i_head_valid),
    .Q  (o_head_valid_cfg)
  );

  VLSIT_CELL_DFF_RN u_dont_touch_tgt_head_token_ff (
    .CK (w_clk_cs_active),
    .RN (i_rst_n_tgt),
    .D  (i_head_token),
    .Q  (o_head_token_cfg)
  );

  // The local library provides the inverter and clock-mux technology-cell models.
  VLSIT_CELL_CKINV u_dont_touch_sclk_inverter (
    .I  (i_clk_spi_tgt),
    .ZN (w_clk_spi_tgt_n)
  );

  VLSIT_CELL_CKMUX2 u_dont_touch_tgt_clk_mux (
    .I0 (w_clk_spi_tgt_n),
    .I1 (i_clk_spi_tgt),
    .S  (i_shift_edge_rise),
    .Z  (w_clk_shift_func)
  );

  VLSIT_CELL_CKMUX2 u_dont_touch_sam_clk_mux (
    .I0 (w_clk_spi_tgt_n),
    .I1 (i_clk_spi_tgt),
    .S  (w_sample_edge_rise),
    .Z  (w_clk_sample_func)
  );

  // The scan muxes follow the edge selection: the selector is a scan flop, so a mux before it
  // would let shifted data change the clock phase.
  VLSIT_CELL_CKMUX2 u_dont_touch_scan_shift_clk (
    .I0 (w_clk_shift_func),
    .I1 (i_clk_scan),
    .S  (i_scan_mode),
    .Z  (o_clk_tgt_shift)
  );

  VLSIT_CELL_CKMUX2 u_dont_touch_scan_sample_clk (
    .I0 (w_clk_sample_func),
    .I1 (i_clk_scan),
    .S  (i_scan_mode),
    .Z  (o_clk_tgt_sample)
  );

endmodule
