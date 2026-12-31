/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-31
 * Description  : Bus codes of the AXI read channels (SM-11). It checks the code of the read address
 *                and makes one code for each 32-bit part of a read beat. AXI clock domain.
 */
`timescale 1ns/1ps

module m_qspi_bus_code_axi #(
  // Parameter Description: AXI address width.
  // Parameter values: 32 through 64; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ADDR_W = 32'd32,
  // Parameter Description: AXI data width.
  // Parameter values: 32, 64 or 128; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_DATA_W = 32'd32,
  // Parameter Description: AXI transaction ID width.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ID_W = 32'd1,
  localparam logic [31:0] LPARA_CODE_W = 32'd8,
  localparam logic [31:0] LPARA_AR_CTL_W = 32'd14,
  localparam logic [31:0] LPARA_WORD_W = 32'd32,
  localparam logic [31:0] LPARA_R_PART_W = 32'd35
) (
  // AXI clock and reset
  input  wire                          i_clk_axi,
  input  wire                          i_rst_n_axi,

  // Read-address channel and its code
  input  wire  [PARA_AXI_ADDR_W-1:0]   i_axi_araddr,
  input  wire  [PARA_AXI_ID_W-1:0]     i_axi_arid,
  input  wire  [7:0]                   i_axi_arlen,
  input  wire  [2:0]                   i_axi_arsize,
  input  wire  [1:0]                   i_axi_arburst,
  input  wire                          i_axi_arlock,
  input  wire                          i_axi_arvalid,
  input  wire                          i_axi_arready,
  input  wire  [LPARA_CODE_W-1:0]      i_axi_ar_code,

  // Read-response channel and its code
  input  wire  [PARA_AXI_ID_W-1:0]     i_axi_rid,
  input  wire  [PARA_AXI_DATA_W-1:0]   i_axi_rdata,
  input  wire  [1:0]                   i_axi_rresp,
  input  wire                          i_axi_rlast,
  output logic [PARA_AXI_DATA_W/4-1:0] o_axi_r_code,

  // Self-test, wrong code of the current address, and one alarm for each accepted address
  input  wire                          i_inject,
  output logic                         o_ar_code_bad,
  output logic                         o_alarm
);

  logic [LPARA_CODE_W-1:0] w_ar_crc;
  logic reg_ar_alarm;

  // Code of the read address.
  m_qspi_crc #(
    .PARA_DATA_W  (PARA_AXI_ADDR_W + PARA_AXI_ID_W + LPARA_AR_CTL_W)
  ) u_crc_ar (
    .i_data ({i_axi_araddr, i_axi_arid, i_axi_arlen, i_axi_arsize, i_axi_arburst, i_axi_arlock}),
    .o_crc  (w_ar_crc)
  );

  // One code for each 32-bit part of the read beat.
  for (genvar gen_word = 0; gen_word < (PARA_AXI_DATA_W / LPARA_WORD_W); gen_word++) begin : gen_r_code
    m_qspi_crc #(
      .PARA_DATA_W  (PARA_AXI_ID_W + LPARA_R_PART_W)
    ) u_crc_r (
      .i_data ({i_axi_rid, i_axi_rlast, i_axi_rresp, i_axi_rdata[gen_word*LPARA_WORD_W +: LPARA_WORD_W]}),
      .o_crc  (o_axi_r_code[gen_word*LPARA_CODE_W +: LPARA_CODE_W])
    );
  end

  // Compare with the code of the bus. A read address with a wrong code is refused with SLVERR like
  // a disabled window.
  assign o_ar_code_bad = (w_ar_crc != (i_axi_ar_code ^ {7'd0, i_inject}));

  // One alarm for each accepted address.
  always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_ar_alarm
    if (!i_rst_n_axi)
      reg_ar_alarm <= 1'b0;
    else
      reg_ar_alarm <= i_axi_arvalid & i_axi_arready & o_ar_code_bad;
  end

  // Registered alarm.
  assign o_alarm = reg_ar_alarm;

endmodule
