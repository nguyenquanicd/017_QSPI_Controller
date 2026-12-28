/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-28
 * Description  : Parameterized dual-clock FIFO wrapper reused for TX, RX and CDC payload queues.
 *                The underlying Gray FIFO is supplied by common_rtl.
 */
`timescale 1ns/1ps

module m_qspi_async_fifo #(
  // Parameter Description: queue depth; must be a power of two and at least 2.
  // Parameter values: power of two, 2 or greater; default is 16.
  // Parameter unit: count
  parameter logic [31:0] PARA_FIFO_DEPTH = 32'd16,
  // Parameter Description: width of one FIFO entry.
  // Parameter values: 1 or greater; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_FIFO_DATA_W = 32'd32,
  // Parameter Description: write-side occupancy threshold reported on o_wr_thr.
  // Parameter values: 1 through PARA_FIFO_DEPTH; default is 1 (write-side not-empty).
  // Parameter unit: count
  parameter logic [31:0] PARA_WR_THR = 32'd1,
  localparam logic [31:0] LPARA_AFIFO_SYNC_CELL = 32'd2,
  localparam logic [31:0] LPARA_AFIFO_SYNC_NONE = 32'd0,
  localparam logic [31:0] LPARA_ADDR_W = $clog2(PARA_FIFO_DEPTH),
  localparam logic [31:0] LPARA_PTR_W = LPARA_ADDR_W + 32'd1,
  // Levels at which two and three entries are left; a smaller queue is always that low.
  localparam logic [31:0] LPARA_LOW2_THR = (PARA_FIFO_DEPTH > 32'd2) ? (PARA_FIFO_DEPTH - 32'd2) : 32'd0,
  localparam logic [31:0] LPARA_LOW3_THR = (PARA_FIFO_DEPTH > 32'd3) ? (PARA_FIFO_DEPTH - 32'd3) : 32'd0,
  localparam logic [31:0] LPARA_FULL_MSK = 32'd3 << (LPARA_PTR_W - 32'd2)
) (
  // Write clock and reset
  input  wire                         i_clk_wr,
  input  wire                         i_rst_n_wr,

  // FIFO write interface
  input  wire                         i_wr_en,
  input  wire  [PARA_FIFO_DATA_W-1:0] i_wr_data,
  output logic                        o_full,
  output logic                        o_wr_thr,
  output logic [1:0]                  o_wr_low,

  // Gray write pointer and the synchronized Gray read pointer, both in the write domain
  output logic [LPARA_PTR_W-1:0]      o_wr_own_gray,
  output logic [LPARA_PTR_W-1:0]      o_wr_peer_gray,

  // Read clock and reset
  input  wire                         i_clk_rd,
  input  wire                         i_rst_n_rd,

  // FIFO read interface
  input  wire                         i_rd_en,
  output logic [PARA_FIFO_DATA_W-1:0] o_rd_data,
  output logic                        o_empty,
  output logic                        o_rd_full,

  // Gray read pointer and the synchronized Gray write pointer, both in the read domain
  output logic [LPARA_PTR_W-1:0]      o_rd_own_gray,
  output logic [LPARA_PTR_W-1:0]      o_rd_peer_gray
);

  logic w_rd_acc;
  logic w_mem_wr_en;
  logic [LPARA_PTR_W-1:0]      w_wr_gray;
  logic [LPARA_PTR_W-1:0]      w_rd_gray;
  logic [LPARA_PTR_W-1:0]      w_rd_gray_sync;
  logic [LPARA_PTR_W-1:0]      w_wr_gray_sync;
  logic [LPARA_ADDR_W-1:0]     w_unused_mem_wr_addr;
  logic [PARA_FIFO_DATA_W-1:0] w_mem_wr_data;
  logic [PARA_FIFO_DATA_W-1:0] w_mem_rd_data;

  // Outputs of the shared FIFO that this wrapper does not need. A push while full and a pop while
  // empty are blocked and classified by the users of the FIFO.
  logic w_unused_full_thr;
  logic w_unused_overflow;
  logic w_unused_sw_rst_busy;
  logic w_unused_req_wr;
  logic w_unused_empty_thr;
  logic w_unused_underflow;
  logic w_unused_rd_blk;
  logic w_unused_ack_rd;
  logic [LPARA_ADDR_W-1:0]     w_unused_mem_rd_addr;

  // The pointer, flag and synchronizer modules of the shared FIFO are used unchanged; only the
  // storage is local (BUG-039). The software reset is tied inactive because the top-level reset
  // clears both pointer domains, so its request and the read block term carry nothing (BUG-037).
  // Each Gray pointer is synchronized once, in this module, and every user takes that copy. The
  // synchronizers inside the shared modules are set to bypass, so i_rd_gray and i_wr_gray must be
  // synchronized here. The bypass also covers the software reset handshake, so its two inputs are
  // tied inactive and no unsynchronized path is left.
  assign w_rd_acc = i_rd_en & ~o_empty;

  // Read pointer in the write domain: full flag, occupancy and threshold flags (BUG-022).
  m_vlsit_afifo_sync #(
    .PARA_AFIFO_SYNC_W       (LPARA_PTR_W),
    .PARA_AFIFO_SYNC_RST_VAL (32'd0),
    .PARA_AFIFO_CELL_TYPE    (LPARA_AFIFO_SYNC_CELL)
  ) u_rd_gray_sync (
    .i_clk_dst   (i_clk_wr),
    .i_rst_n_dst (i_rst_n_wr),
    .i_data      (w_rd_gray),
    .o_data      (w_rd_gray_sync)
  );

  // Write pointer in the read domain: empty flag, read-side full flag and occupancy.
  m_vlsit_afifo_sync #(
    .PARA_AFIFO_SYNC_W       (LPARA_PTR_W),
    .PARA_AFIFO_SYNC_RST_VAL (32'd0),
    .PARA_AFIFO_CELL_TYPE    (LPARA_AFIFO_SYNC_CELL)
  ) u_wr_gray_sync (
    .i_clk_dst   (i_clk_rd),
    .i_rst_n_dst (i_rst_n_rd),
    .i_data      (w_wr_gray),
    .o_data      (w_wr_gray_sync)
  );

  m_vlsit_afifo_wr #(
    .PARA_AFIFO_DEPTH     (PARA_FIFO_DEPTH),
    .PARA_AFIFO_DATA_W    (PARA_FIFO_DATA_W),
    .PARA_AFIFO_CELL_TYPE (LPARA_AFIFO_SYNC_NONE)
  ) u_afifo_wr (
    .i_clk_wr      (i_clk_wr),
    .i_rst_n_wr    (i_rst_n_wr),
    .i_wr_en       (i_wr_en),
    .i_wr_data     (i_wr_data),
    .i_full_thr    ('0),
    .i_rst_n_sw    (1'b1),
    .i_rd_gray     (w_rd_gray_sync),
    .i_ack_rd      (1'b0),
    .o_full        (o_full),
    .o_full_thr    (w_unused_full_thr),
    .o_overflow    (w_unused_overflow),
    .o_sw_rst_busy (w_unused_sw_rst_busy),
    .o_wr_gray     (w_wr_gray),
    .o_req_wr      (w_unused_req_wr),
    .o_mem_wr_en   (w_mem_wr_en),
    .o_mem_wr_addr (w_unused_mem_wr_addr),
    .o_mem_wr_data (w_mem_wr_data)
  );

  m_vlsit_afifo_rd #(
    .PARA_AFIFO_DEPTH     (PARA_FIFO_DEPTH),
    .PARA_AFIFO_DATA_W    (PARA_FIFO_DATA_W),
    .PARA_AFIFO_CELL_TYPE (LPARA_AFIFO_SYNC_NONE)
  ) u_afifo_rd (
    .i_clk_rd      (i_clk_rd),
    .i_rst_n_rd    (i_rst_n_rd),
    .i_rd_en       (i_rd_en),
    .i_empty_thr   ('0),
    .i_wr_gray     (w_wr_gray_sync),
    .i_req_wr      (1'b0),
    .i_mem_rd_data (w_mem_rd_data),
    .o_rd_data     (o_rd_data),
    .o_empty       (o_empty),
    .o_empty_thr   (w_unused_empty_thr),
    .o_underflow   (w_unused_underflow),
    .o_rd_blk      (w_unused_rd_blk),
    .o_rd_gray     (w_rd_gray),
    .o_ack_rd      (w_unused_ack_rd),
    .o_mem_rd_addr (w_unused_mem_rd_addr)
  );

  m_qspi_fifo_mem #(
    .PARA_FIFO_DEPTH  (PARA_FIFO_DEPTH),
    .PARA_FIFO_DATA_W (PARA_FIFO_DATA_W)
  ) u_mem (
    .i_clk_wr      (i_clk_wr),
    .i_rst_n_wr    (i_rst_n_wr),
    .i_wr_en       (w_mem_wr_en),
    .i_wr_data     (w_mem_wr_data),
    .i_clk_rd      (i_clk_rd),
    .i_rst_n_rd    (i_rst_n_rd),
    .i_rd_acc      (w_rd_acc),
    .o_rd_data     (w_mem_rd_data)
  );

  // A write threshold above one needs the full occupancy. It is computed in three registered steps
  // from the synchronized read pointer (BUG-039), so it follows the FIFO after
  // four write clocks; the user keeps that many clocks between its writes, or counts the words that
  // do not show yet and compares them with o_wr_low: bit 0 at most two free entries, bit 1 at most
  // three.
  generate
    if (PARA_WR_THR > 32'd1) begin : gen_wr_level
      logic [LPARA_PTR_W-1:0] w_wr_thr;
      logic [LPARA_PTR_W-1:0] w_wr_bin;
      logic [LPARA_PTR_W-1:0] w_rd_bin;
      logic [LPARA_PTR_W-1:0] reg_wr_bin;
      logic [LPARA_PTR_W-1:0] reg_rd_bin;
      logic [LPARA_PTR_W-1:0] reg_wr_level;
      logic reg_wr_thr;
      logic [1:0] reg_wr_low;

      // Threshold in pointer width.
      assign w_wr_thr = PARA_WR_THR[LPARA_PTR_W-1:0];

      // Gray to binary conversion of both pointers.
      always_comb begin : p_com_wr_level
        w_wr_bin = '0;
        w_rd_bin = '0;
        for (int idx = 0; idx < LPARA_PTR_W; idx++) begin
          w_wr_bin[idx] = ^(w_wr_gray >> idx);
          w_rd_bin[idx] = ^(w_rd_gray_sync >> idx);
        end
      end

      // Register the binary pointers, then their difference, then the threshold compare.
      always_ff @(posedge i_clk_wr, negedge i_rst_n_wr) begin : p_ff_wr_level
        if (!i_rst_n_wr) begin
          reg_wr_bin <= '0;
          reg_rd_bin <= '0;
          reg_wr_level <= '0;
          reg_wr_thr <= 1'b0;
          reg_wr_low <= 2'b00;
        end else begin
          reg_wr_bin <= w_wr_bin;
          reg_rd_bin <= w_rd_bin;
          reg_wr_level <= reg_wr_bin - reg_rd_bin;
          reg_wr_thr <= (reg_wr_level >= w_wr_thr);
          reg_wr_low <= {(reg_wr_level >= LPARA_LOW3_THR[LPARA_PTR_W-1:0]),
                         (reg_wr_level >= LPARA_LOW2_THR[LPARA_PTR_W-1:0])};
        end
      end

      // The threshold flags leave from registers.
      assign o_wr_thr = reg_wr_thr;
      assign o_wr_low = reg_wr_low;
    end else begin : gen_wr_not_empty
      // Not empty: the pointers differ, so no subtraction is needed.
      assign o_wr_thr = (w_wr_gray != w_rd_gray_sync);
      // No occupancy here: always low, which is the exact value for a depth of two.
      assign o_wr_low = 2'b11;
    end
  endgenerate

  // Pointer pairs for a word count outside this module (DEC-024).
  assign o_wr_own_gray  = w_wr_gray;
  assign o_wr_peer_gray = w_rd_gray_sync;
  assign o_rd_own_gray  = w_rd_gray;
  assign o_rd_peer_gray = w_wr_gray_sync;

  // Read-side full flag, for status only: the synchronized write pointer is one full turn ahead of
  // the read pointer. Gray pointers one turn apart differ in the two upper bits only, so this is a
  // plain compare without the occupancy subtraction.
  assign o_rd_full = (w_wr_gray_sync == (w_rd_gray ^ LPARA_FULL_MSK[LPARA_PTR_W-1:0]));

endmodule
