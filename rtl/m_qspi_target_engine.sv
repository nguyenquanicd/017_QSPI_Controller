/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Standard SPI target engine with independent sample-edge RX and shift-edge TX
 *                state (DEC-018). The final CPHA=1 sample needs no later SCLK edge.
 */
`timescale 1ns/1ps

module m_qspi_target_engine #(
  localparam logic [31:0] LPARA_TX_ONES = 32'hFFFF_FFFF,
  localparam logic [31:0] LPARA_MIN_WORD_BITS = 32'd4,
  localparam logic [31:0] LPARA_MAX_WORD_BITS = 32'd32,
  // Distance in bits from the current bit to the one a registered look-ahead decides on.
  localparam logic [31:0] LPARA_LOOK_AHEAD = 32'd2
) (
  // APB status clock and reset
  input  wire         i_clk_apb,
  input  wire         i_rst_n_apb,

  // Selected target sample and shift clocks
  input  wire         i_clk_tgt_sample,
  input  wire         i_clk_tgt_shift,
  input  wire         i_rst_n_tgt,

  // Scan mode select and scan reset
  input  wire         i_scan_mode,
  input  wire         i_rst_n_scan,

  // Target enable, frame and word configuration
  input  wire         i_target_en,
  input  wire         i_spi_cs_tgt_n,
  input  wire         i_cpha_cfg,
  input  wire         i_lsb_first_cfg,
  input  wire  [5:0]  i_word_bits_cfg,

  // APB-domain role/enable and word-length legality for frame events
  input  wire         i_target_apb,
  input  wire         i_word_bits_ok_apb,

  // First-word APB holding slot
  input  wire         i_head_valid,
  input  wire  [31:0] i_head_data,
  input  wire         i_head_token,
  output logic        o_head_pop,

  // Tail TX FIFO
  input  wire  [31:0] i_tx_data,
  input  wire         i_tx_empty,
  output logic        o_tx_pop,

  // RX FIFO
  input  wire         i_rx_full,
  output logic [31:0] o_rx_data,
  output logic        o_rx_push,

  // Shared target pads and status events
  input  wire  [3:0]  i_spi_io_i,
  output logic [3:0]  o_spi_io_o,
  output logic [3:0]  o_spi_io_oe,
  output logic        o_frame_done,
  output logic        o_frame_cfg_err,
  output logic        o_tx_err_tgl,
  output logic        o_rx_full_err_tgl,
  output logic        o_rx_partial_err
);

  logic [31:0] reg_tx_word;
  logic [31:0] reg_tx_prefetch_data;
  logic [5:0] reg_tx_word_bits;
  logic [5:0] reg_tx_bit_idx;
  logic reg_tx_frame_active;
  logic reg_tx_word_valid;
  logic reg_tx_lsb_first;
  logic reg_tx_prefetch_valid;
  logic reg_tx_underflow_seen;
  logic reg_tx_commit_pending;
  logic reg_tx_commit_prefetch;
  logic reg_tx_err_tgl;
  logic [31:0] reg_rx_word;
  logic [5:0] reg_rx_word_bits;
  logic [5:0] reg_rx_bit_count;
  logic reg_rx_frame_active;
  logic reg_rx_lsb_first;
  logic reg_rx_full_seen;
  logic reg_rx_full_err_tgl;
  logic reg_head_token_seen;
  logic reg_partial_frame;
  logic w_cs_sync_apb;
  logic reg_cs_sync_prev;
  logic reg_cs_rise_d;
  logic reg_frame_cfg_err_pulse;
  logic w_partial_sync_apb;
  logic reg_frame_done_pulse;
  logic reg_rx_partial_pulse;
  logic [31:0] w_rx_word_nxt;
  logic w_tx_config_valid;
  logic w_rx_config_valid;
  logic w_rx_lsb_first;
  logic w_rx_word_complete;
  logic w_tx_word_wrap;
  logic w_tx_underflow_event;
  logic w_rx_full_event;
  logic w_tx_prefetch_consume;
  logic w_tx_prefetch_retire;
  logic w_rst_n_frame_func;
  logic w_rst_n_frame;
  logic w_rst_n_rx_frame;
  logic w_rst_n_tx_frame;
  logic w_tx_first_bit;
  // Quasi-static decode of the frame configuration, registered in APB (BUG-041).
  logic reg_cfg_ok_apb;
  logic [4:0] reg_first_idx_apb;
  logic [4:0] reg_start_idx_apb;
  // Look-ahead: the next sampled (shifted) bit is the last one of its word (BUG-041).
  logic reg_rx_word_end;
  logic reg_tx_word_end;
  logic [4:0] reg_tx_sel;
  logic [4:0] reg_tx_sel_first;
  logic w_head_available;

  // Word-length validation is shared by the independent RX and TX timing domains.
  always_comb begin : p_com_tgt_cfg
    w_tx_config_valid = reg_tx_frame_active | reg_cfg_ok_apb;
    w_rx_config_valid = reg_rx_frame_active | reg_cfg_ok_apb;
    w_rx_lsb_first = reg_rx_frame_active ? reg_rx_lsb_first : i_lsb_first_cfg;
    w_head_available = i_head_valid & (i_head_token != reg_head_token_seen);
  end

  // The word length check and the output bit index of a frame start are settled in APB before CS
  // falls: the configuration inputs are APB flops that hold while the target CS is active.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_apb_cfg_decode
    if (!i_rst_n_apb) begin
      reg_cfg_ok_apb <= 1'b0;
      reg_first_idx_apb <= 5'd0;
      reg_start_idx_apb <= 5'd0;
    end else begin
      reg_cfg_ok_apb <= (i_word_bits_cfg >= LPARA_MIN_WORD_BITS[5:0]) &
                        (LPARA_MAX_WORD_BITS[5:0] >= i_word_bits_cfg);
      reg_first_idx_apb <= i_lsb_first_cfg ? 5'd0 : (i_word_bits_cfg[4:0] - 5'd1);
      // In CPHA=0 the first bit is on the pad before the first shift edge.
      if (i_lsb_first_cfg)
        reg_start_idx_apb <= i_cpha_cfg ? 5'd0 : 5'd1;
      else
        reg_start_idx_apb <= i_word_bits_cfg[4:0] - (i_cpha_cfg ? 5'd1 : LPARA_LOOK_AHEAD[4:0]);
    end
  end

  // Remember each accepted APB head token so a fast second word cannot acknowledge it twice.
  always_ff @(posedge i_clk_tgt_sample, negedge i_rst_n_tgt) begin : p_ff_tgt_head_token
    if (!i_rst_n_tgt)
      reg_head_token_seen <= 1'b0;
    else if (o_head_pop)
      reg_head_token_seen <= i_head_token;
  end

  // CS deassertion resets per-frame state even if the external SCLK has stopped.
  // In scan mode the CS pad must not reset flops, so the scan reset takes over (BUG-043).
  assign w_rst_n_frame_func = i_rst_n_tgt & ~i_spi_cs_tgt_n;
  VLSIT_CELL_MUX2 u_dont_touch_scan_frame_rst (
    .I0 (w_rst_n_frame_func),
    .I1 (i_rst_n_scan),
    .S  (i_scan_mode),
    .Z  (w_rst_n_frame)
  );

  // RX and TX frame state share the frame reset.
  assign w_rst_n_rx_frame = w_rst_n_frame;
  assign w_rst_n_tx_frame = w_rst_n_frame;

  // Build the receive word including the bit sampled at the current sample-clock edge.
  always_comb begin : p_com_tgt_rx_word
    // The word and the bit count are cleared by CS, so a new frame starts from zero.
    w_rx_word_nxt = reg_rx_word;
    if (w_rx_lsb_first)
      w_rx_word_nxt[reg_rx_bit_count[4:0]] = i_spi_io_i[0];
    else
      w_rx_word_nxt = {reg_rx_word[30:0], i_spi_io_i[0]};
    w_rx_word_complete = ~i_spi_cs_tgt_n & i_target_en & reg_rx_word_end;
    o_rx_push = w_rx_word_complete & ~i_rx_full;
    o_rx_data = w_rx_word_nxt;
    w_rx_full_event = w_rx_word_complete & i_rx_full;
  end

  // RX samples on the configured sample edge; FIFO writes occur on this same selected edge.
  always_ff @(posedge i_clk_tgt_sample, negedge w_rst_n_rx_frame) begin : p_ff_tgt_rx
    if (!w_rst_n_rx_frame) begin
      reg_rx_word <= 32'd0;
      reg_rx_word_bits <= LPARA_MIN_WORD_BITS[5:0];
      reg_rx_bit_count <= 6'd0;
      reg_rx_frame_active <= 1'b0;
      reg_rx_lsb_first <= 1'b0;
      reg_rx_word_end <= 1'b0;
    end else if (i_target_en && w_rx_config_valid) begin
      // A word has at least four bits, so neither the first bit of a frame nor of a word ends it.
      reg_rx_word_end <= reg_rx_frame_active & ~reg_rx_word_end &
                         ((reg_rx_bit_count + LPARA_LOOK_AHEAD[5:0]) >= reg_rx_word_bits);
      if (!reg_rx_frame_active) begin
        reg_rx_frame_active <= 1'b1;
        reg_rx_word_bits <= i_word_bits_cfg;
        reg_rx_lsb_first <= i_lsb_first_cfg;
      end
      if (w_rx_word_complete) begin
        reg_rx_word <= 32'd0;
        reg_rx_bit_count <= 6'd0;
      end else begin
        reg_rx_word <= w_rx_word_nxt;
        reg_rx_bit_count <= reg_rx_bit_count + 6'd1;
      end
    end
  end

  // Keep the current partial-word condition stable across CS deassertion for APB event capture.
  always_ff @(posedge i_clk_tgt_sample, negedge i_rst_n_tgt) begin : p_ff_tgt_partial
    if (!i_rst_n_tgt) begin
      reg_partial_frame <= 1'b0;
    end else if (i_target_en && w_rx_config_valid && !i_spi_cs_tgt_n) begin
      // Only edges inside the frame update the flag, so it is stable after CS rises (BUG-019).
      if (w_rx_word_complete)
        reg_partial_frame <= 1'b0;
      else
        reg_partial_frame <= 1'b1;
    end
  end

  // Latch FIFO-full once per frame; the RX stream continues and drops newest complete words.
  // A CS-derived asynchronous reset is only used to re-arm the per-frame seen flag.
  always_ff @(posedge i_clk_tgt_sample, negedge w_rst_n_rx_frame) begin : p_ff_tgt_rx_err_seen
    if (!w_rst_n_rx_frame)
      reg_rx_full_seen <= 1'b0;
    else if (w_rx_full_event && !reg_rx_full_seen)
      reg_rx_full_seen <= 1'b1;
  end

  // Convert each frame's first RX-full event to a toggle for the APB-side synchronizer.
  always_ff @(posedge i_clk_tgt_sample, negedge i_rst_n_tgt) begin : p_ff_tgt_rx_err_tgl
    if (!i_rst_n_tgt)
      reg_rx_full_err_tgl <= 1'b0;
    else if (w_rx_full_event && !reg_rx_full_seen)
      reg_rx_full_err_tgl <= ~reg_rx_full_err_tgl;
  end

  // Prefetch the next TX word; the show-ahead FIFO presents the popped entry at the pop edge.
  always_ff @(posedge i_clk_tgt_shift, negedge i_rst_n_tgt) begin : p_ff_tgt_tx_prefetch
    if (!i_rst_n_tgt) begin
      reg_tx_prefetch_data <= 32'd0;
      reg_tx_prefetch_valid <= 1'b0;
    end else begin
      if (o_tx_pop) begin
        reg_tx_prefetch_data <= i_tx_data;
        reg_tx_prefetch_valid <= 1'b1;
      end else if (w_tx_prefetch_retire) begin
        reg_tx_prefetch_valid <= 1'b0;
      end
    end
  end

  // TX changes on the configured shift edge and retains a prefetched tail word between frames.
  always_ff @(posedge i_clk_tgt_shift, negedge w_rst_n_tx_frame) begin : p_ff_tgt_tx
    if (!w_rst_n_tx_frame) begin
      reg_tx_word <= LPARA_TX_ONES;
      reg_tx_word_bits <= LPARA_MIN_WORD_BITS[5:0];
      reg_tx_bit_idx <= 6'd0;
      reg_tx_frame_active <= 1'b0;
      reg_tx_word_valid <= 1'b0;
      reg_tx_lsb_first <= 1'b0;
      reg_tx_commit_pending <= 1'b0;
      reg_tx_commit_prefetch <= 1'b0;
      reg_tx_word_end <= 1'b0;
      reg_tx_sel <= 5'd0;
      reg_tx_sel_first <= 5'd0;
    end else if (i_target_en && w_tx_config_valid) begin
      if (reg_tx_commit_pending)
        reg_tx_commit_pending <= 1'b0;
      casez ({reg_tx_frame_active, w_tx_word_wrap})
        2'b0?: begin
        reg_tx_frame_active <= 1'b1;
        reg_tx_word_bits <= i_word_bits_cfg;
        reg_tx_lsb_first <= i_lsb_first_cfg;
        reg_tx_bit_idx <= i_cpha_cfg ? 6'd0 : 6'd1;
        reg_tx_word_end <= 1'b0;
        reg_tx_sel <= reg_start_idx_apb;
        reg_tx_sel_first <= reg_first_idx_apb;
        if (w_head_available) begin
          reg_tx_word <= i_head_data;
          reg_tx_word_valid <= 1'b1;
        end else if (reg_tx_prefetch_valid) begin
          reg_tx_word <= reg_tx_prefetch_data;
          reg_tx_word_valid <= 1'b1;
        end else begin
          reg_tx_word <= LPARA_TX_ONES;
          reg_tx_word_valid <= 1'b0;
        end
        end
        2'b11: begin
        reg_tx_bit_idx <= 6'd0;
        reg_tx_word_end <= 1'b0;
        reg_tx_sel <= reg_tx_sel_first;
        // CPHA=0: this trailing edge can be the last edge of the frame, so the new word is
        // committed only at the next shift edge inside the frame (BUG-006, BUG-018).
        reg_tx_commit_pending <= ~i_cpha_cfg;
        reg_tx_commit_prefetch <= reg_tx_prefetch_valid;
        if (reg_tx_prefetch_valid) begin
          reg_tx_word <= reg_tx_prefetch_data;
          reg_tx_word_valid <= 1'b1;
        end else begin
          reg_tx_word <= LPARA_TX_ONES;
          reg_tx_word_valid <= 1'b0;
        end
        end
        2'b10: begin
          reg_tx_bit_idx <= reg_tx_bit_idx + 6'd1;
          reg_tx_word_end <= ((reg_tx_bit_idx + LPARA_LOOK_AHEAD[5:0]) == reg_tx_word_bits);
          reg_tx_sel <= reg_tx_lsb_first ? (reg_tx_sel + 5'd1) : (reg_tx_sel - 5'd1);
        end
        default: begin
          reg_tx_bit_idx <= reg_tx_bit_idx;
        end
      endcase
    end
  end

  // Report target TX starvation once per frame; missing bits are driven HIGH.
  always_ff @(posedge i_clk_tgt_shift, negedge w_rst_n_tx_frame) begin : p_ff_tgt_tx_err_seen
    if (!w_rst_n_tx_frame)
      reg_tx_underflow_seen <= 1'b0;
    else if (w_tx_underflow_event && !reg_tx_underflow_seen)
      reg_tx_underflow_seen <= 1'b1;
  end

  // Convert each frame's first TX-underflow event to a toggle for the APB-side synchronizer.
  always_ff @(posedge i_clk_tgt_shift, negedge i_rst_n_tgt) begin : p_ff_tgt_tx_err_tgl
    if (!i_rst_n_tgt)
      reg_tx_err_tgl <= 1'b0;
    else if (w_tx_underflow_event && !reg_tx_underflow_seen)
      reg_tx_err_tgl <= ~reg_tx_err_tgl;
  end

  // CS and the held partial-word indication cross into APB through library synchronizer cells
  // (BUG-033); CS resets inactive (high).
  VLSIT_CELL_SYNC_2FF_SN u_dont_touch_cs_sync_apb (
    .CK (i_clk_apb),
    .SN (i_rst_n_apb),
    .D  (i_spi_cs_tgt_n),
    .Q  (w_cs_sync_apb)
  );

  VLSIT_CELL_SYNC_2FF_RN u_dont_touch_partial_sync_apb (
    .CK (i_clk_apb),
    .RN (i_rst_n_apb),
    .D  (reg_partial_frame),
    .Q  (w_partial_sync_apb)
  );

  // Frame events in APB, from the synchronized CS and partial-word indication.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_apb_frame_events
    if (!i_rst_n_apb) begin
      reg_cs_sync_prev <= 1'b1;
      reg_cs_rise_d <= 1'b0;
      reg_frame_cfg_err_pulse <= 1'b0;
      reg_frame_done_pulse <= 1'b0;
      reg_rx_partial_pulse <= 1'b0;
    end else begin
      reg_cs_sync_prev <= w_cs_sync_apb;
      reg_frame_done_pulse <= 1'b0;
      reg_rx_partial_pulse <= 1'b0;
      reg_frame_cfg_err_pulse <= 1'b0;
      // Frame events exist only for target operation (BUG-027); the partial flag is read one
      // cycle after the CS rise so its synchronizer has caught up with the frame (BUG-019).
      reg_cs_rise_d <= w_cs_sync_apb & ~reg_cs_sync_prev & i_target_apb;
      if (reg_cs_rise_d) begin
        if (!i_word_bits_ok_apb) begin
          reg_frame_cfg_err_pulse <= 1'b1;
        end else begin
          reg_frame_done_pulse <= 1'b1;
          if (w_partial_sync_apb)
            reg_rx_partial_pulse <= 1'b1;
        end
      end
    end
  end

  // Output the first target word from the APB head before the first SCLK edge.
  always_comb begin : p_com_tgt_pads
    w_tx_first_bit = 1'b1;
    if (w_tx_config_valid)
      w_tx_first_bit = w_head_available ? i_head_data[reg_first_idx_apb] :
                       (reg_tx_prefetch_valid ? reg_tx_prefetch_data[reg_first_idx_apb] : 1'b1);
    w_tx_word_wrap = reg_tx_frame_active & reg_tx_word_end;
    w_tx_prefetch_consume = ~reg_tx_frame_active & ~w_head_available &
                            reg_tx_prefetch_valid & ~i_spi_cs_tgt_n & i_target_en;
    w_tx_prefetch_retire = reg_tx_prefetch_valid &
                           (w_tx_prefetch_consume |
                            (w_tx_word_wrap & i_cpha_cfg) |
                            (reg_tx_commit_pending & reg_tx_commit_prefetch));
    w_tx_underflow_event = ~i_spi_cs_tgt_n & i_target_en & w_tx_config_valid &
                           ((~reg_tx_frame_active & ~w_head_available & ~reg_tx_prefetch_valid) |
                            (w_tx_word_wrap & i_cpha_cfg & ~reg_tx_prefetch_valid) |
                            (reg_tx_commit_pending & ~reg_tx_commit_prefetch));
    o_head_pop = w_rx_word_complete & w_head_available;
    o_tx_pop = ~i_spi_cs_tgt_n & i_target_en & reg_tx_frame_active &
               ~reg_tx_prefetch_valid & ~reg_tx_commit_pending & ~i_tx_empty;
    o_spi_io_o = 4'b0000;
    o_spi_io_oe = 4'b0000;
    if (i_rst_n_tgt && !i_spi_cs_tgt_n && i_target_en) begin
      case ({reg_tx_frame_active, reg_tx_word_valid})
        2'b00, 2'b01: o_spi_io_o[1] = w_tx_first_bit;
        2'b11:        o_spi_io_o[1] = reg_tx_word[reg_tx_sel];
        default:      o_spi_io_o[1] = 1'b1;
      endcase
      o_spi_io_oe[1] = 1'b1;
    end
    o_frame_done = reg_frame_done_pulse;
    o_frame_cfg_err = reg_frame_cfg_err_pulse;
    o_tx_err_tgl = reg_tx_err_tgl;
    o_rx_full_err_tgl = reg_rx_full_err_tgl;
    o_rx_partial_err = reg_rx_partial_pulse;
  end

endmodule
