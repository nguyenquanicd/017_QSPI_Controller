/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Handles a wrong XIP response word (SM-04): removes the rest of the burst and holds
 *                the next request until then. Also blocks requests after a fault. All logic is in
 *                the AXI clock domain.
 */
`timescale 1ns/1ps

module m_qspi_xip_guard #(
  localparam logic [31:0] LPARA_BYTES_PER_WORD = 32'd4,
  localparam logic [31:0] LPARA_HALVES_PER_WORD = 32'd2,
  localparam logic [31:0] LPARA_LOG2_BYTES = 32'd2
) (
  // AXI clock and reset
  input  wire        i_clk_axi,
  input  wire        i_rst_n_axi,

  // Fail-stop level of the AXI domain
  input  wire        i_fail,

  // Request from the XIP block, gated on its way to the request mailbox
  input  wire        i_req_valid,
  input  wire  [7:0] i_req_len,
  input  wire  [2:0] i_req_size,
  output logic       o_req_ready,
  output logic       o_req_send,
  input  wire        i_mbx_ready,

  // Response word: check result, flags {error, strobes} of the word, and the pop of the packer
  input  wire        i_chk_valid,
  input  wire        i_chk_bad,
  input  wire  [3:0] i_word_flags,
  input  wire        i_pack_pop,
  output logic       o_word_none,
  output logic       o_word_take,

  // Run condition of the AXI watchdog
  input  wire        i_burst_active,
  input  wire        i_axi_rvalid,
  input  wire        i_axi_rready,
  output logic       o_wdt_run
);

  // After a wrong or unreliable word the packer answers the burst with SLVERR and reads no more
  // words. The rest of the burst is removed here, and the next request waits for it.
  logic [8:0] reg_words_left;
  logic reg_drain;
  logic [8:0] w_req_words;
  logic w_word_taken;
  logic w_word_marker;

  // Words for the packer, and the requests that wait for a removal.
  assign o_word_none = ~i_chk_valid | reg_drain;
  assign o_word_take = i_pack_pop | (reg_drain & i_chk_valid);
  assign o_req_send = i_req_valid & ~reg_drain & ~i_fail;
  assign o_req_ready = (i_mbx_ready & ~reg_drain) | i_fail;
  assign w_word_taken = o_word_take & i_chk_valid;
  assign w_word_marker = ~i_chk_bad & i_word_flags[3] & (i_word_flags[2:0] == 3'd0);

  // Number of 32-bit words of the request.
  always_comb begin : p_com_req_words
    w_req_words = 9'd0;
    case (i_req_size)
      3'd0:    w_req_words = ({1'b0, i_req_len} + LPARA_BYTES_PER_WORD[8:0]) >> LPARA_LOG2_BYTES;
      3'd1:    w_req_words = ({1'b0, i_req_len} + LPARA_HALVES_PER_WORD[8:0]) >> 1;
      default: w_req_words = {1'b0, i_req_len} + 9'd1;
    endcase
  end

  // Words that the serial side still owes, and the removal of the rest of a burst.
  always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_drain
    if (!i_rst_n_axi) begin
      reg_words_left <= 9'd0;
      reg_drain <= 1'b0;
    end else begin
      if (o_req_send && i_mbx_ready)
        reg_words_left <= w_req_words;
      else if (w_word_taken)
        reg_words_left <= w_word_marker ? 9'd0 : (reg_words_left - 9'd1);
      if (w_word_taken && (w_word_marker || (reg_words_left <= 9'd1)))
        reg_drain <= 1'b0;
      else if (w_word_taken && (i_chk_bad || i_word_flags[3]))
        reg_drain <= 1'b1;
    end
  end

  // A master that does not take a response is not a fault of the IP, so it stops the AXI count.
  assign o_wdt_run = i_burst_active & ~(i_axi_rvalid & ~i_axi_rready);

endmodule
