/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Combinational cyclic redundancy code of one data word, most significant bit first.
 *                All safety codes of the IP use it: CRC-8 with polynomial 0x07 and CRC-16 with
 *                0x1021.
 */
`timescale 1ns/1ps

module m_qspi_crc #(
  // Parameter Description: number of data bits covered by the code.
  // Parameter values: 1 or greater; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_DATA_W = 32'd32,
  // Parameter Description: width of the code.
  // Parameter values: 8 or 16; default is 8.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CRC_W = 32'd8,
  // Parameter Description: generator polynomial without its highest term.
  // Parameter values: 0x07 for 8 bits, 0x1021 for 16 bits; default is 0x07.
  // Parameter unit: none
  parameter logic [31:0] PARA_POLY = 32'h0000_0007,
  // Parameter Description: value that inverts bits of the finished code; an all-ones value makes
  //                        the code of an all-zero word non-zero.
  // Parameter values: 0 or all ones in PARA_CRC_W bits; default is 0xFF.
  // Parameter unit: none
  parameter logic [31:0] PARA_XOR_OUT = 32'h0000_00FF
) (
  // Data and its code
  input  wire  [PARA_DATA_W-1:0] i_data,
  output logic [PARA_CRC_W-1:0]  o_crc
);

  logic [PARA_CRC_W-1:0][PARA_DATA_W-1:0] w_sel;
  logic [PARA_DATA_W-1:0] w_fb;

  // Data bits that belong to each code bit. The loop shifts the data, one symbol per bit, through
  // the polynomial; no input takes part, so the result is a constant.
  always_comb begin : p_com_sel
    w_sel = '0;
    w_fb = '0;
    for (int idx = PARA_DATA_W - 32'd1; idx >= 0; idx--) begin
      w_fb = w_sel[PARA_CRC_W-1];
      w_fb[idx] = ~w_fb[idx];
      for (int code = PARA_CRC_W - 32'd1; code > 0; code--)
        w_sel[code] = w_sel[code-1] ^ ({PARA_DATA_W{PARA_POLY[code]}} & w_fb);
      w_sel[0] = {PARA_DATA_W{PARA_POLY[0]}} & w_fb;
    end
  end

  // One parity tree for each code bit, so the depth grows with the logarithm of the data width.
  generate
    for (genvar gen_code = 0; gen_code < PARA_CRC_W; gen_code++) begin : gen_tree
      // Parity of the selected data bits.
      assign o_crc[gen_code] = (^(i_data & w_sel[gen_code])) ^ PARA_XOR_OUT[gen_code];
    end
  endgenerate

endmodule
