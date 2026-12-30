/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Fail-stop gate of the controller chip selects and of the output enables of both
 *                roles. Combinational.
 */
`timescale 1ns/1ps

module m_qspi_pad_if #(
  // Parameter Description: number of controller chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  localparam logic [31:0] LPARA_IO_W = 32'd4
) (
  // Fail-stop level of the serial domain, from a flop
  input  wire                    i_fail,

  // Chip selects of the controller and output enables of the selected role
  input  wire  [PARA_NUM_CS-1:0] i_cs_ctrl_n,
  input  wire  [LPARA_IO_W-1:0]  i_io_oe,

  // Pads
  output logic [PARA_NUM_CS-1:0] o_spi_cs_ctrl_n,
  output logic [LPARA_IO_W-1:0]  o_spi_io_oe
);

  // Fail-stop releases the flash and turns all drivers off.
  assign o_spi_cs_ctrl_n = i_cs_ctrl_n | {PARA_NUM_CS{i_fail}};
  assign o_spi_io_oe     = i_io_oe & {LPARA_IO_W{~i_fail}};

endmodule
