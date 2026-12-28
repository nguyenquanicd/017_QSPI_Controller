/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-28
 * Description  : Storage of one QSPI asynchronous FIFO. The current and the next entry are read in
 *                parallel with a registered one-hot select and the pop only selects between them,
 *                so the pop does not pass the storage multiplexer (BUG-039). The write side has a
 *                one-hot select as well, so an accepted push passes no address decoder.
 */
`timescale 1ns/1ps

module m_qspi_fifo_mem #(
  // Parameter Description: number of entries; must be a power of two and at least 2.
  // Parameter values: power of two, 2 or greater; default is 16.
  // Parameter unit: count
  parameter logic [31:0] PARA_FIFO_DEPTH = 32'd16,
  // Parameter Description: width of one FIFO entry.
  // Parameter values: 1 or greater; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_FIFO_DATA_W = 32'd32
) (
  // Write port
  input  wire                         i_clk_wr,
  input  wire                         i_rst_n_wr,
  input  wire                         i_wr_en,
  input  wire  [PARA_FIFO_DATA_W-1:0] i_wr_data,

  // Read port: accepted pop of the pointer controller
  input  wire                         i_clk_rd,
  input  wire                         i_rst_n_rd,
  input  wire                         i_rd_acc,
  output logic [PARA_FIFO_DATA_W-1:0] o_rd_data
);

  // Storage and read data are resetless payload; the empty flag qualifies them.
  logic [PARA_FIFO_DATA_W-1:0] reg_mem [PARA_FIFO_DEPTH-1:0];
  logic [PARA_FIFO_DATA_W-1:0] reg_rd_data;
  logic [PARA_FIFO_DEPTH-1:0]  reg_wr_sel;
  logic [PARA_FIFO_DEPTH-1:0]  reg_rd_sel;
  logic [PARA_FIFO_DEPTH-1:0]  w_rd_sel_nxt;
  logic [PARA_FIFO_DATA_W-1:0] w_rd_cur;
  logic [PARA_FIFO_DATA_W-1:0] w_rd_nxt;

  // One-hot copy of the write pointer: it starts at entry 0 with the pointer and moves with every
  // accepted push, so the accept path needs no address decode.
  always_ff @(posedge i_clk_wr, negedge i_rst_n_wr) begin : p_ff_wr_sel
    if (!i_rst_n_wr)
      reg_wr_sel <= {{(PARA_FIFO_DEPTH-32'd1){1'b0}}, 1'b1};
    else if (i_wr_en)
      reg_wr_sel <= {reg_wr_sel[PARA_FIFO_DEPTH-2:0], reg_wr_sel[PARA_FIFO_DEPTH-1]};
  end

  // Write port: one entry per accepted push.
  always_ff @(posedge i_clk_wr) begin : p_ff_wr_port
    for (int idx = 0; idx < PARA_FIFO_DEPTH; idx++) begin
      if (i_wr_en & reg_wr_sel[idx])
        reg_mem[idx] <= i_wr_data;
    end
  end

  // One-hot copy of the read pointer: it starts at entry 0 with the pointer and moves with every
  // accepted pop. The software reset of the pointer controller is tied off, so nothing else moves
  // it.
  always_ff @(posedge i_clk_rd, negedge i_rst_n_rd) begin : p_ff_rd_sel
    if (!i_rst_n_rd)
      reg_rd_sel <= {{(PARA_FIFO_DEPTH-32'd1){1'b0}}, 1'b1};
    else if (i_rd_acc)
      reg_rd_sel <= w_rd_sel_nxt;
  end

  // AND-OR read of the entry at the pointer and of the entry after it. The rotated select wraps
  // from the last entry to entry 0.
  always_comb begin : p_com_rd_mux
    w_rd_sel_nxt = {reg_rd_sel[PARA_FIFO_DEPTH-2:0], reg_rd_sel[PARA_FIFO_DEPTH-1]};
    w_rd_cur = '0;
    w_rd_nxt = '0;
    for (int idx = 0; idx < PARA_FIFO_DEPTH; idx++) begin
      w_rd_cur = w_rd_cur | (reg_mem[idx] & {PARA_FIFO_DATA_W{reg_rd_sel[idx]}});
      w_rd_nxt = w_rd_nxt | (reg_mem[idx] & {PARA_FIFO_DATA_W{w_rd_sel_nxt[idx]}});
    end
  end

  // Show-ahead read: the output holds the entry at the pointer after this clock edge.
  always_ff @(posedge i_clk_rd) begin : p_ff_rd_port
    reg_rd_data <= i_rd_acc ? w_rd_nxt : w_rd_cur;
  end

  // The read data leaves from a register.
  assign o_rd_data = reg_rd_data;

endmodule
