/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Protection of the writable registers. It follows the register write bus and keeps,
 *                for each register, one parity bit per byte (SM-08) or an inverted copy (SM-09),
 *                and compares it with the register outputs in every cycle. The data come from the
 *                bus and not from the register block, so the access flops of that block are covered
 *                too.
 */
`timescale 1ns/1ps

module m_qspi_csr_guard #(
  // Parameter Description: kind of protection.
  // Parameter values: 0 parity per byte, 1 inverted copy; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_COPY = 32'd1,
  localparam logic [31:0] LPARA_REGS = 32'd16,
  localparam logic [31:0] LPARA_REG_W = 32'd32,
  localparam logic [31:0] LPARA_BYTE_W = 32'd8,
  localparam logic [31:0] LPARA_BITS = LPARA_REGS * LPARA_REG_W
) (
  // APB clock and reset
  input  wire                   i_clk_apb,
  input  wire                   i_rst_n_apb,

  // Register write bus behind the address decode
  input  wire                   i_psel,
  input  wire                   i_penable,
  input  wire                   i_pwrite,
  input  wire  [15:0]           i_paddr,
  input  wire  [31:0]           i_pwdata,
  input  wire                   i_pready,
  input  wire                   i_pslverr,

  // Register outputs in the order of LPARA_OFFSET; bits outside LPARA_MASK are 0
  input  wire  [LPARA_BITS-1:0] i_regs,

  // Self-test: invert one compared bit
  input  wire                   i_inject,

  // Result: every mismatch, and a mismatch that was not injected
  output logic                  o_alarm,
  output logic                  o_fatal
);

  logic [LPARA_REGS-1:0][LPARA_BYTE_W-1:0] w_offset;
  logic [LPARA_REGS-1:0][LPARA_REG_W-1:0] w_wr_mask;
  logic [LPARA_REGS-1:0][LPARA_REG_W-1:0] w_rst_all;
  logic w_wr;
  logic [LPARA_REGS-1:0] w_sel;
  logic [LPARA_REGS-1:0] w_bad;
  logic [LPARA_REGS-1:0] reg_bad;
  logic reg_bad_inj;

  // Constants from the register workbook: offset, writable bits and reset value. The start bit of
  // cmd is left out because hardware clears it.
  assign w_offset = {
    8'h6C,  // dma
    8'h64,  // fifo_thr
    8'h60,  // io_cfg
    8'h5C,  // wdt_apb
    8'h58,  // wdt_axi
    8'h34,  // cs_cfg
    8'h2C,  // irq_inj
    8'h28,  // irq_en
    8'h1C,  // len
    8'h18,  // addr
    8'h14,  // cmd
    8'h10,  // xip_mode
    8'h0C,  // xip_cfg
    8'h08,  // frame
    8'h04,  // clkdiv
    8'h00   // ctrl
  };

  // Writable bits.
  assign w_wr_mask = {
    32'h0000_0003,  // dma
    32'hFFFF_FFFF,  // fifo_thr
    32'h0000_010F,  // io_cfg
    32'h00FF_FFFF,  // wdt_apb
    32'h00FF_FFFF,  // wdt_axi
    32'h0FFF_FFFF,  // cs_cfg
    32'h0000_003F,  // irq_inj
    32'h0000_003F,  // irq_en
    32'h0000_FFFF,  // len
    32'hFFFF_FFFF,  // addr
    32'h00FF_FFFF,  // cmd
    32'h0000_1FFF,  // xip_mode
    32'h1FFF_FF01,  // xip_cfg
    32'h0000_003F,  // frame
    32'h0000_FFFF,  // clkdiv
    32'h0000_001F   // ctrl
  };

  // Reset values.
  assign w_rst_all = {
    32'h0000_0000,  // dma
    32'h0000_0000,  // fifo_thr
    32'h0000_0000,  // io_cfg
    32'h0007_A120,  // wdt_apb
    32'h000F_4240,  // wdt_axi
    32'h0000_0000,  // cs_cfg
    32'h0000_0000,  // irq_inj
    32'h0000_0000,  // irq_en
    32'h0000_0000,  // len
    32'h0000_0000,  // addr
    32'h0000_0000,  // cmd
    32'h0000_0000,  // xip_mode
    32'h0000_0300,  // xip_cfg
    32'h0000_0007,  // frame
    32'h0000_FFFF,  // clkdiv
    32'h0000_0000   // ctrl
  };

  // An accepted write. The register already has the new value in this cycle and the guard gets it
  // at the end of it, so the compare of this register pauses for this one cycle.
  assign w_wr = i_psel & i_penable & i_pwrite & i_pready & ~i_pslverr;

  generate
    for (genvar gen_reg = 0; gen_reg < LPARA_REGS; gen_reg++) begin : gen_guard
      logic [31:0] w_mask;
      logic [31:0] w_rst_val;

      // Writable bits and reset value of this register; both are constants.
      assign w_mask = w_wr_mask[gen_reg];
      assign w_rst_val = w_rst_all[gen_reg];

      // Write to this register.
      assign w_sel[gen_reg] = w_wr & (i_paddr == {8'h00, w_offset[gen_reg]});

      if (PARA_COPY == 32'd1) begin : gen_copy
        logic [31:0] reg_copy_n;

        // Inverted copy of the register.
        always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_copy
          if (!i_rst_n_apb)
            reg_copy_n <= ~w_rst_val;
          else if (w_sel[gen_reg])
            reg_copy_n <= ~(i_pwdata & w_mask);
        end

        // Compare the register with its copy.
        assign w_bad[gen_reg] = (i_regs[gen_reg*LPARA_REG_W +: LPARA_REG_W] != ~reg_copy_n);
      end else begin : gen_par
        logic [3:0] w_par_new;
        logic [3:0] w_par_reg;
        logic [3:0] reg_par;

        // Parity of the bus data and of the register, one bit per byte.
        always_comb begin : p_com_par
          w_par_new = 4'd0;
          w_par_reg = 4'd0;
          for (int lane = 0; lane < 4; lane++) begin
            w_par_new[lane] = ^(i_pwdata[lane*LPARA_BYTE_W +: LPARA_BYTE_W] &
                                w_mask[lane*LPARA_BYTE_W +: LPARA_BYTE_W]);
            w_par_reg[lane] = ^i_regs[(gen_reg*LPARA_REG_W + lane*LPARA_BYTE_W) +: LPARA_BYTE_W];
          end
        end

        // Stored parity.
        always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_par
          if (!i_rst_n_apb)
            reg_par <= {^w_rst_val[31:24], ^w_rst_val[23:16], ^w_rst_val[15:8],
                        ^w_rst_val[7:0]};
          else if (w_sel[gen_reg])
            reg_par <= w_par_new;
        end

        // Compare the parity.
        assign w_bad[gen_reg] = (w_par_reg != reg_par);
      end
    end
  endgenerate

  // Registered result; the injected error changes the check of the first register only.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_result
    if (!i_rst_n_apb) begin
      reg_bad <= '0;
      reg_bad_inj <= 1'b0;
    end else begin
      reg_bad <= (w_bad & ~w_sel) ^ {{(LPARA_REGS-32'd1){1'b0}}, i_inject};
      reg_bad_inj <= i_inject;
    end
  end

  // Any register, and any register without an injected error.
  assign o_alarm = |reg_bad;
  assign o_fatal = o_alarm & ~reg_bad_inj;

endmodule
