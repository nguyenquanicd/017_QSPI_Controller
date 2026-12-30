/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : DMA request/acknowledge handshake of one direction (REQ-IF-007). A request stays
 *                HIGH until its acknowledge or until the enable is cleared.
 */
`timescale 1ns/1ps

module m_qspi_dma_req #(
  localparam logic [31:0] LPARA_CNT_W = 32'd3,
  // Clocks after an acknowledge before the level condition is used again: a FIFO access in the
  // cycle of the acknowledge shows in the condition five clocks later (strobe, FIFO pointer,
  // binary pointer, level, condition).
  localparam logic [31:0] LPARA_SETTLE_CYC = 32'd5
) (
  // APB clock and reset
  input  wire  i_clk_apb,
  input  wire  i_rst_n_apb,

  // Enable, fail-stop level that ends the requests, and level condition
  input  wire  i_en,
  input  wire  i_abort,
  input  wire  i_cond,

  // Handshake with the DMA
  output logic o_dma_req,
  input  wire  i_dma_ack
);

  logic w_en;
  logic reg_req;
  logic [LPARA_CNT_W-1:0] reg_settle_left;

  // No request in fail-stop.
  assign w_en = i_en & ~i_abort;

  // The settling time runs after every request and, because software may have used the FIFO just
  // before, also after the enable is set. An acknowledge without a request has no effect.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_req
    if (!i_rst_n_apb) begin
      reg_req         <= 1'b0;
      reg_settle_left <= LPARA_SETTLE_CYC[LPARA_CNT_W-1:0];
    end else begin
      if (!w_en || (reg_req && i_dma_ack))
        reg_req <= 1'b0;
      else if (i_cond && (reg_settle_left == '0))
        reg_req <= 1'b1;
      if (!w_en || reg_req)
        reg_settle_left <= LPARA_SETTLE_CYC[LPARA_CNT_W-1:0];
      else if (reg_settle_left != '0)
        reg_settle_left <= reg_settle_left - 1'b1;
    end
  end

  // Drive the registered request.
  assign o_dma_req = reg_req;

endmodule
