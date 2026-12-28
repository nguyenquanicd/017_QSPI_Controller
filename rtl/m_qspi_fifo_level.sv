/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-28
 * Description  : Number of words in the TX and RX FIFO of the selected role, seen from the APB, and
 *                the level conditions for the interrupts and the DMA requests (DEC-024).
 *                It uses the synchronized pointers of the FIFOs, so it adds no clock crossing.
 */
`timescale 1ns/1ps

module m_qspi_fifo_level #(
  // Parameter Description: width of a FIFO pointer, one bit more than the FIFO address.
  // Parameter values: 2 through 16; default is 5.
  // Parameter unit: bit
  parameter logic [31:0] PARA_PTR_W = 32'd5,
  localparam logic [31:0] LPARA_LVL_W = 32'd16
) (
  // APB clock and reset
  input  wire                    i_clk_apb,
  input  wire                    i_rst_n_apb,

  // Selected role
  input  wire                    i_role_target,

  // Gray pointers of the controller FIFOs in the APB domain
  input  wire  [PARA_PTR_W-1:0]  i_ctrl_tx_wr_gray,
  input  wire  [PARA_PTR_W-1:0]  i_ctrl_tx_rd_gray,
  input  wire  [PARA_PTR_W-1:0]  i_ctrl_rx_wr_gray,
  input  wire  [PARA_PTR_W-1:0]  i_ctrl_rx_rd_gray,

  // Gray pointers of the target FIFOs in the APB domain
  input  wire  [PARA_PTR_W-1:0]  i_tgt_tx_wr_gray,
  input  wire  [PARA_PTR_W-1:0]  i_tgt_tx_rd_gray,
  input  wire  [PARA_PTR_W-1:0]  i_tgt_rx_wr_gray,
  input  wire  [PARA_PTR_W-1:0]  i_tgt_rx_rd_gray,

  // Thresholds from the CSR
  input  wire  [LPARA_LVL_W-1:0] i_tx_thr,
  input  wire  [LPARA_LVL_W-1:0] i_rx_thr,

  // Levels and level conditions
  output logic [LPARA_LVL_W-1:0] o_tx_lvl,
  output logic [LPARA_LVL_W-1:0] o_rx_lvl,
  output logic                   o_tx_cond,
  output logic                   o_rx_cond
);

  logic [PARA_PTR_W-1:0] w_tx_wr_gray;
  logic [PARA_PTR_W-1:0] w_tx_rd_gray;
  logic [PARA_PTR_W-1:0] w_rx_wr_gray;
  logic [PARA_PTR_W-1:0] w_rx_rd_gray;
  logic [PARA_PTR_W-1:0] w_tx_wr_bin;
  logic [PARA_PTR_W-1:0] w_tx_rd_bin;
  logic [PARA_PTR_W-1:0] w_rx_wr_bin;
  logic [PARA_PTR_W-1:0] w_rx_rd_bin;
  logic [PARA_PTR_W-1:0] reg_tx_wr_bin;
  logic [PARA_PTR_W-1:0] reg_tx_rd_bin;
  logic [PARA_PTR_W-1:0] reg_rx_wr_bin;
  logic [PARA_PTR_W-1:0] reg_rx_rd_bin;
  logic [PARA_PTR_W-1:0] reg_tx_lvl;
  logic [PARA_PTR_W-1:0] reg_rx_lvl;
  logic w_tx_low;
  logic w_rx_high;
  logic reg_tx_cond;
  logic reg_rx_cond;

  // Pointers of the FIFO pair that belongs to the selected role.
  assign w_tx_wr_gray = i_role_target ? i_tgt_tx_wr_gray : i_ctrl_tx_wr_gray;
  assign w_tx_rd_gray = i_role_target ? i_tgt_tx_rd_gray : i_ctrl_tx_rd_gray;
  assign w_rx_wr_gray = i_role_target ? i_tgt_rx_wr_gray : i_ctrl_rx_wr_gray;
  assign w_rx_rd_gray = i_role_target ? i_tgt_rx_rd_gray : i_ctrl_rx_rd_gray;

  // Gray to binary conversion: bit i is the XOR of the Gray bits from i up.
  always_comb begin : p_com_gray_to_bin
    w_tx_wr_bin = '0;
    w_tx_rd_bin = '0;
    w_rx_wr_bin = '0;
    w_rx_rd_bin = '0;
    for (int idx = 0; idx < PARA_PTR_W; idx++) begin
      w_tx_wr_bin[idx] = ^(w_tx_wr_gray >> idx);
      w_tx_rd_bin[idx] = ^(w_tx_rd_gray >> idx);
      w_rx_wr_bin[idx] = ^(w_rx_wr_gray >> idx);
      w_rx_rd_bin[idx] = ^(w_rx_rd_gray >> idx);
    end
  end

  // Compare the levels with the thresholds. An RX threshold of zero switches the condition off.
  assign w_tx_low  = (o_tx_lvl <= i_tx_thr);
  assign w_rx_high = (o_rx_lvl >= i_rx_thr) & (i_rx_thr != '0);

  // Binary pointers, then the word counts, then the compare with the thresholds: a level follows
  // the pointers after two clocks and a condition after three. The pointer of the serial side is
  // older than the own pointer, so the TX level can only be too high and the RX level too low.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_level
    if (!i_rst_n_apb) begin
      reg_tx_wr_bin <= '0;
      reg_tx_rd_bin <= '0;
      reg_rx_wr_bin <= '0;
      reg_rx_rd_bin <= '0;
      reg_tx_lvl    <= '0;
      reg_rx_lvl    <= '0;
      reg_tx_cond   <= 1'b1;
      reg_rx_cond   <= 1'b0;
    end else begin
      reg_tx_wr_bin <= w_tx_wr_bin;
      reg_tx_rd_bin <= w_tx_rd_bin;
      reg_rx_wr_bin <= w_rx_wr_bin;
      reg_rx_rd_bin <= w_rx_rd_bin;
      reg_tx_lvl    <= reg_tx_wr_bin - reg_tx_rd_bin;
      reg_rx_lvl    <= reg_rx_wr_bin - reg_rx_rd_bin;
      reg_tx_cond   <= w_tx_low;
      reg_rx_cond   <= w_rx_high;
    end
  end

  // Drive the levels in register width and the registered conditions.
  assign o_tx_lvl  = {{(LPARA_LVL_W-PARA_PTR_W){1'b0}}, reg_tx_lvl};
  assign o_rx_lvl  = {{(LPARA_LVL_W-PARA_PTR_W){1'b0}}, reg_rx_lvl};
  assign o_tx_cond = reg_tx_cond;
  assign o_rx_cond = reg_rx_cond;

endmodule
