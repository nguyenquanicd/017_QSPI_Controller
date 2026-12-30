/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Hides the registers of the safety section in a build without safety mechanisms.
 *                Combinational.
 */
`timescale 1ns/1ps

module m_qspi_csr_map #(
  // Parameter Description: set of safety mechanisms in the build.
  // Parameter values: 0 none, 1 ASIL B set, 2 ASIL D set; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_ASIL_TARGET = 32'd0,
  localparam logic [31:0] LPARA_ASIL_NONE = 32'd0,
  localparam logic [31:0] LPARA_SAFETY_PAGE = 32'd2,
  localparam logic [31:0] LPARA_UNMAPPED_BIT = 32'd7
) (
  // Register address from the APB decode, and the address for the register block
  input  wire  [15:0] i_paddr,
  output logic [15:0] o_paddr
);

  // The registers of the safety section do not exist without safety mechanisms: their addresses
  // 0x44 to 0x5C are moved to 0xC4 to 0xDC, which no register uses, so an access ends as in
  // version 0.20.
  always_comb begin : p_com_csr_map
    o_paddr = i_paddr;
    if ((PARA_ASIL_TARGET == LPARA_ASIL_NONE) && (i_paddr[15:5] == LPARA_SAFETY_PAGE[10:0]) &&
        (i_paddr[4:2] != 3'd0))
      o_paddr[LPARA_UNMAPPED_BIT] = 1'b1;
  end

endmodule
