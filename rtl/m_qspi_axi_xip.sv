/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-28
 * Description  : AXI4 subordinate for read-only XIP. It validates requests, reports write errors,
 *                and exchanges one read burst at a time with the controller-side request path.
 */
`timescale 1ns/1ps

module m_qspi_axi_xip #(
  // Parameter Description: AXI4 address width.
  // Parameter values: 32 through 64; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ADDR_W = 32'd32,
  // Parameter Description: AXI4 data width.
  // Parameter values: 32, 64 or 128; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_DATA_W = 32'd32,
  // Parameter Description: AXI4 transaction ID width.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ID_W = 32'd1,
  // Parameter Description: maximum accepted XIP read burst length.
  // Parameter values: 1 through 16 beats; default is 16.
  // Parameter unit: beat count
  parameter logic [31:0] PARA_AXI_MAX_BURST = 32'd16,
  // Parameter Description: base byte address of the XIP window.
  // Parameter values: 32-bit byte address; default is 0.
  // Parameter unit: byte address
  parameter logic [31:0] PARA_XIP_BASE_ADDR = 32'd0,
  // Parameter Description: size of the XIP window; zero disables XIP.
  // Parameter values: 0 through 0xFFFFFFFF bytes; default is 0.
  // Parameter unit: byte
  parameter logic [31:0] PARA_XIP_SIZE_BYTES = 32'd0,
  localparam logic [31:0] LPARA_AXI_BURST_INCR = 32'h0000_0001,
  localparam logic [31:0] LPARA_AXI_RESP_SLVERR = 32'h0000_0002,
  localparam logic [31:0] LPARA_AXI_SIZE_BYTE = 32'd0,
  localparam logic [31:0] LPARA_AXI_SIZE_HALF = 32'd1,
  localparam logic [31:0] LPARA_AXI_SIZE_WORD = 32'd2,
  localparam logic [31:0] LPARA_PAGE_LSB = 32'd12,
  localparam logic [31:0] LPARA_SPAN_W = 32'd16,
  localparam logic [31:0] LPARA_SPAN_LOW_W = 32'd3,
  localparam logic [31:0] LPARA_SPAN_MID_W = 32'd3,
  localparam logic [31:0] LPARA_SPAN_HIGH_W = 32'd7,
  localparam logic [31:0] LPARA_CMD_ADDR_LSB = 32'd40,
  localparam logic [31:0] LPARA_AXI_ADDR_W_MINUS_ONE = 32'd31,
  localparam logic [31:0] LPARA_CMD_DATA_W = 32'd140,
  localparam logic [31:0] LPARA_FLASH_ADDR_W = 32'd32,
  localparam logic [31:0] LPARA_BYTE_W = 32'd8,
  localparam logic [31:0] LPARA_RSP_LANE_W = $clog2(PARA_AXI_DATA_W / LPARA_BYTE_W),
  // XIP reads always use 8-bit controller words.
  localparam logic [31:0] LPARA_XIP_WORD_LEN_M1 = 32'd7
) (
  // AXI clock and reset
  input  wire                          i_clk_axi,
  input  wire                          i_rst_n_axi,

  // AXI4 write address channel
  input  wire  [PARA_AXI_ADDR_W-1:0]   i_axi_awaddr,
  input  wire  [PARA_AXI_ID_W-1:0]     i_axi_awid,
  input  wire  [7:0]                   i_axi_awlen,
  input  wire  [2:0]                   i_axi_awsize,
  input  wire  [1:0]                   i_axi_awburst,
  input  wire                          i_axi_awlock,
  input  wire  [3:0]                   i_axi_awcache,
  input  wire  [2:0]                   i_axi_awprot,
  input  wire  [3:0]                   i_axi_awqos,
  input  wire  [3:0]                   i_axi_awregion,
  input  wire                          i_axi_awvalid,
  output logic                         o_axi_awready,

  // AXI4 write data channel
  input  wire  [PARA_AXI_DATA_W-1:0]   i_axi_wdata,
  input  wire  [PARA_AXI_DATA_W/8-1:0] i_axi_wstrb,
  input  wire                          i_axi_wlast,
  input  wire                          i_axi_wvalid,
  output logic                         o_axi_wready,

  // AXI4 write response channel
  output logic [PARA_AXI_ID_W-1:0]     o_axi_bid,
  output logic [1:0]                   o_axi_bresp,
  output logic                         o_axi_bvalid,
  input  wire                          i_axi_bready,

  // AXI4 read address channel
  input  wire  [PARA_AXI_ADDR_W-1:0]   i_axi_araddr,
  input  wire  [PARA_AXI_ID_W-1:0]     i_axi_arid,
  input  wire  [7:0]                   i_axi_arlen,
  input  wire  [2:0]                   i_axi_arsize,
  input  wire  [1:0]                   i_axi_arburst,
  input  wire                          i_axi_arlock,
  input  wire  [3:0]                   i_axi_arcache,
  input  wire  [2:0]                   i_axi_arprot,
  input  wire  [3:0]                   i_axi_arqos,
  input  wire  [3:0]                   i_axi_arregion,
  input  wire                          i_axi_arvalid,
  output logic                         o_axi_arready,

  // AXI4 read response channel
  output logic [PARA_AXI_ID_W-1:0]     o_axi_rid,
  output logic [PARA_AXI_DATA_W-1:0]   o_axi_rdata,
  output logic [1:0]                   o_axi_rresp,
  output logic                         o_axi_rlast,
  output logic                         o_axi_rvalid,
  input  wire                          i_axi_rready,

  // XIP configuration and controller availability
  input  wire                          i_xip_en,
  input  wire                          i_ctrl_en,
  input  wire                          i_ctrl_role,
  input  wire                          i_tgt_cs_active,
  input  wire                          i_ctrl_cpol,
  input  wire                          i_ctrl_cpha,
  input  wire                          i_ctrl_lsb_first,
  input  wire  [15:0]                  i_ctrl_divisor,
  input  wire  [7:0]                   i_cs_setup,
  input  wire  [7:0]                   i_cs_hold,
  input  wire  [7:0]                   i_cs_high,
  input  wire  [3:0]                   i_cs_sel,
  input  wire  [3:0]                   i_rx_delay,
  input  wire  [2:0]                   i_xip_cfg_format,
  input  wire  [1:0]                   i_xip_cfg_addr_bytes,
  input  wire  [7:0]                   i_xip_cfg_dummy_cyc,
  input  wire  [7:0]                   i_xip_cfg_opcode,
  input  wire  [4:0]                   i_xip_mode_count,
  input  wire  [7:0]                   i_xip_mode_value,

  // XIP request path to the controller-domain CDC
  output logic                         o_xip_req_valid,
  input  wire                          i_xip_req_ready,
  output logic [7:0]                   o_xip_req_len,
  output logic [2:0]                   o_xip_req_size,
  output logic [LPARA_CMD_DATA_W-1:0]  o_xip_req_cmd_data,

  // Accepted burst metadata for the AXI-side response packer
  output logic [LPARA_RSP_LANE_W-1:0]  o_xip_rsp_lane,
  output logic [7:0]                   o_xip_rsp_len,
  output logic [2:0]                   o_xip_rsp_size,
  output logic                         o_xip_rsp_active,

  // XIP response path from the controller-domain CDC
  input  wire                          i_xip_rsp_valid,
  output logic                         o_xip_rsp_ready,
  input  wire  [PARA_AXI_DATA_W-1:0]   i_xip_rsp_data,
  input  wire  [1:0]                   i_xip_rsp_resp,
  input  wire                          i_xip_rsp_last
);

  // One outstanding read burst and one write-error response may be tracked here.
  logic reg_rd_active;
  logic reg_req_pending;
  logic reg_err_active;
  logic [8:0] reg_err_beats_left;
  logic [PARA_AXI_ID_W-1:0] reg_rd_id;
  logic [PARA_AXI_ADDR_W-1:0] reg_rsp_addr;
  logic [7:0] reg_req_len;
  logic [2:0] reg_req_size;
  logic [LPARA_CMD_DATA_W-1:0] reg_req_cmd_data;
  logic reg_wr_active;
  logic [8:0] reg_wr_beats_left;
  logic [PARA_AXI_ID_W-1:0] reg_wr_id;
  logic reg_bvalid;
  // Address check pipeline, one step per cycle: decode, add, compare (BUG-040).
  logic reg_chk_decode;
  logic reg_chk_add;
  logic reg_chk_cmp;
  logic reg_ar_ready;
  logic reg_aw_ready;
  logic w_ar_idle;
  logic [1:0] reg_ar_burst;
  logic reg_ar_lock;
  logic reg_ar_cfg_ok;
  logic reg_ar_profile_ok;
  logic reg_ar_base_ok;
  logic [LPARA_SPAN_W-1:0] reg_ar_last_byte;
  logic [LPARA_PAGE_LSB:0] reg_ar_end_low;
  logic [LPARA_SPAN_LOW_W:0] w_ar_sum_low;
  logic [LPARA_SPAN_MID_W:0] w_ar_sum_mid0;
  logic [LPARA_SPAN_MID_W:0] w_ar_sum_mid1;
  logic [LPARA_SPAN_MID_W:0] w_ar_sum_mid;
  logic [LPARA_SPAN_HIGH_W-1:0] w_ar_high;
  logic [LPARA_SPAN_HIGH_W-1:0] w_ar_high_inc;
  logic [1:0] w_cmd_addr_bytes;
  logic w_ar_accept;
  logic w_ar_aligned;
  logic w_ar_bad;
  logic [PARA_AXI_ADDR_W:0] w_xip_limit;
  logic [PARA_AXI_ADDR_W:0] w_xip_base;
  logic [PARA_AXI_ADDR_W:0] w_ar_end_addr;
  logic w_r_err_handshake;
  logic w_r_data_handshake;
  logic w_w_handshake;
  logic w_err_last;
  logic w_rd_last;
  logic w_wr_last;
  logic w_aw_accept;
  logic w_unused_axi_attr;

  // AXI4 attributes that do not change the answer: every write ends in SLVERR, and a read ignores
  // its cache, protection, QoS and region attributes.
  assign w_unused_axi_attr = (^{i_axi_awaddr, i_axi_awsize, i_axi_awburst, i_axi_awlock,
                                i_axi_awcache, i_axi_awprot, i_axi_awqos, i_axi_awregion,
                                i_axi_wdata, i_axi_wstrb, i_axi_arcache, i_axi_arprot,
                                i_axi_arqos, i_axi_arregion});

  // Validate the captured burst geometry before issuing any controller request. A burst inside one
  // 4 KiB page has the page number of its start address, so only the page offset is added.
  always_comb begin : p_com_axi_validate
    w_ar_accept = i_axi_arvalid & o_axi_arready;
    // XIP_CFG.addr_bytes is 0 for three and 1 for four address bytes; the serial command uses the
    // CMD.addr_bytes code, 1 for three and 2 for four (BUG-045).
    w_cmd_addr_bytes = {i_xip_cfg_addr_bytes[0], ~i_xip_cfg_addr_bytes[0]};
    w_xip_base  = {{(PARA_AXI_ADDR_W-LPARA_AXI_ADDR_W_MINUS_ONE){1'b0}}, PARA_XIP_BASE_ADDR};
    w_xip_limit = w_xip_base +
                  {{(PARA_AXI_ADDR_W-LPARA_AXI_ADDR_W_MINUS_ONE){1'b0}}, PARA_XIP_SIZE_BYTES};
    w_ar_aligned = 1'b0;
    case (reg_req_size)
      LPARA_AXI_SIZE_BYTE[2:0]: w_ar_aligned = 1'b1;
      LPARA_AXI_SIZE_HALF[2:0]: w_ar_aligned = ~reg_rsp_addr[0];
      LPARA_AXI_SIZE_WORD[2:0]: w_ar_aligned = (reg_rsp_addr[1:0] == 2'b00);
      default:                  w_ar_aligned = 1'b0;
    endcase
    w_ar_end_addr = {1'b0, reg_rsp_addr[PARA_AXI_ADDR_W-1:LPARA_PAGE_LSB],
                     reg_ar_end_low[LPARA_PAGE_LSB-1:0]};
    w_ar_bad = ~reg_ar_profile_ok | ~reg_ar_base_ok | (PARA_XIP_SIZE_BYTES == 32'd0) |
               reg_ar_end_low[LPARA_PAGE_LSB] |
               (w_ar_end_addr >= w_xip_limit);
  end

  // Offset of the last byte in the page, with the carry out of the page. A burst that passes the
  // profile check has at most 16 beats of 4 bytes, so only the six low bits of its length count; a
  // longer burst is refused by that check. The middle and the upper part are ready for both values
  // of their carry, and the carry only selects.
  assign w_ar_sum_low  = {1'b0, reg_rsp_addr[2:0]} + {1'b0, reg_ar_last_byte[2:0]};
  assign w_ar_sum_mid0 = {1'b0, reg_rsp_addr[5:3]} + {1'b0, reg_ar_last_byte[5:3]};
  assign w_ar_sum_mid1 = {1'b0, reg_rsp_addr[5:3]} + {1'b0, reg_ar_last_byte[5:3]} + 4'd1;
  assign w_ar_sum_mid  = w_ar_sum_low[LPARA_SPAN_LOW_W] ? w_ar_sum_mid1 : w_ar_sum_mid0;
  assign w_ar_high     = {1'b0, reg_rsp_addr[LPARA_PAGE_LSB-1:6]};
  assign w_ar_high_inc = w_ar_high + 7'd1;

  // Every accepted read address passes the three check steps; the configuration that applies to it
  // is captured with the address.
  always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_ar_check
    if (!i_rst_n_axi) begin
      reg_chk_decode <= 1'b0;
      reg_chk_add <= 1'b0;
      reg_chk_cmp <= 1'b0;
      reg_ar_burst <= 2'd0;
      reg_ar_lock <= 1'b0;
      reg_ar_cfg_ok <= 1'b0;
      reg_ar_profile_ok <= 1'b0;
      reg_ar_base_ok <= 1'b0;
      reg_ar_last_byte <= '0;
      reg_ar_end_low <= '0;
    end else begin
      reg_chk_decode <= w_ar_accept;
      reg_chk_add <= reg_chk_decode;
      reg_chk_cmp <= reg_chk_add;
      if (w_ar_accept) begin
        reg_ar_burst <= i_axi_arburst;
        reg_ar_lock <= i_axi_arlock;
        // Address-size codes 2 and 3 are reserved and reject the burst (BUG-045).
        reg_ar_cfg_ok <= i_xip_en & i_ctrl_en & ~i_ctrl_role & ~i_tgt_cs_active &
                         ~i_xip_cfg_addr_bytes[1];
      end
      reg_ar_profile_ok <= (reg_ar_burst == LPARA_AXI_BURST_INCR[1:0]) &
                           ({24'd0, reg_req_len} < PARA_AXI_MAX_BURST) & ~reg_ar_lock &
                           w_ar_aligned & reg_ar_cfg_ok;
      reg_ar_base_ok <= ({1'b0, reg_rsp_addr} >= w_xip_base);
      // Offset of the last byte: beats times beat bytes, minus one.
      case (reg_req_size)
        LPARA_AXI_SIZE_BYTE[2:0]: reg_ar_last_byte <= {8'd0, reg_req_len};
        LPARA_AXI_SIZE_HALF[2:0]: reg_ar_last_byte <= {7'd0, reg_req_len, 1'b1};
        default:                  reg_ar_last_byte <= {6'd0, reg_req_len, 2'b11};
      endcase
      reg_ar_end_low <= {(w_ar_sum_mid[LPARA_SPAN_MID_W] ? w_ar_high_inc : w_ar_high),
                         w_ar_sum_mid[LPARA_SPAN_MID_W-1:0], w_ar_sum_low[LPARA_SPAN_LOW_W-1:0]};
    end
  end

  // AXI output decode is registered-state based; only CDC queue response signals pass through.
  always_comb begin : p_com_axi_out
    o_axi_awready = reg_aw_ready;
    o_axi_wready  = reg_wr_active;
    o_axi_bid     = reg_wr_id;
    o_axi_bresp   = LPARA_AXI_RESP_SLVERR[1:0];
    o_axi_bvalid  = reg_bvalid;
    o_axi_arready = reg_ar_ready;
    o_axi_rid     = reg_rd_id;
    o_axi_rdata   = '0;
    o_axi_rresp   = LPARA_AXI_RESP_SLVERR[1:0];
    o_axi_rlast   = 1'b0;
    o_axi_rvalid  = 1'b0;
    o_xip_req_valid = reg_req_pending;
    o_xip_req_len   = reg_req_len;
    o_xip_req_size  = reg_req_size;
    o_xip_req_cmd_data = reg_req_cmd_data;
    o_xip_rsp_lane = reg_rsp_addr[LPARA_RSP_LANE_W-1:0];
    o_xip_rsp_len = reg_req_len;
    o_xip_rsp_size = reg_req_size;
    o_xip_rsp_active = reg_rd_active;
    o_xip_rsp_ready = 1'b0;
    w_r_err_handshake  = 1'b0;
    w_r_data_handshake = 1'b0;
    w_w_handshake      = 1'b0;

    if (reg_err_active) begin
      o_axi_rvalid = 1'b1;
      o_axi_rlast = (reg_err_beats_left == 9'd1);
      w_r_err_handshake = i_axi_rready;
    end else if (reg_rd_active && !reg_req_pending) begin
      o_axi_rdata = i_xip_rsp_data;
      o_axi_rresp = i_xip_rsp_resp;
      o_axi_rlast = i_xip_rsp_last;
      o_axi_rvalid = i_xip_rsp_valid;
      o_xip_rsp_ready = i_axi_rready;
      w_r_data_handshake = i_xip_rsp_valid & i_axi_rready;
    end

    w_w_handshake = reg_wr_active & i_axi_wvalid;
  end

  // Last beat of an error response, of a data response and of a drained write burst.
  always_comb begin : p_com_axi_last
    w_ar_idle = ~(reg_chk_decode | reg_chk_add | reg_chk_cmp | reg_rd_active | reg_err_active);
    w_err_last = w_r_err_handshake & (reg_err_beats_left == 9'd1);
    w_rd_last = w_r_data_handshake & i_xip_rsp_last;
    w_aw_accept = i_axi_awvalid & o_axi_awready;
    w_wr_last = w_w_handshake & (i_axi_wlast | (reg_wr_beats_left == 9'd1));
  end

  // Hold AXI channel state until handshakes complete; writes are drained then answered SLVERR.
  always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_axi_xip
    if (!i_rst_n_axi) begin
      reg_rd_active      <= 1'b0;
      reg_req_pending      <= 1'b0;
      reg_err_active       <= 1'b0;
      reg_err_beats_left   <= 9'd0;
      reg_rd_id          <= '0;
      reg_ar_ready         <= 1'b0;
      reg_aw_ready         <= 1'b0;
      reg_rsp_addr         <= '0;
      reg_req_len          <= 8'd0;
      reg_req_size         <= 3'd0;
      reg_req_cmd_data <= '0;
      reg_wr_active     <= 1'b0;
      reg_wr_beats_left <= 9'd0;
      reg_wr_id         <= '0;
      reg_bvalid           <= 1'b0;
    end else begin
      if (w_ar_accept) begin
        reg_rd_id <= i_axi_arid;
        reg_req_len <= i_axi_arlen;
        reg_req_size <= i_axi_arsize;
        reg_rsp_addr <= i_axi_araddr;
      end
      // ARREADY is low from the accepted address to the last response beat, so the check steps of
      // one address never meet the next address. READY is 0 in reset and rises when the channel is
      // idle: the internal reset ends after the reset pin, and a request accepted before that would
      // be lost (BUG-053).
      if (w_ar_accept)
        reg_ar_ready <= 1'b0;
      else if (w_err_last || w_rd_last || w_ar_idle)
        reg_ar_ready <= 1'b1;
      // The address and byte-count fields are completed in the check steps.
      casez ({w_ar_accept, reg_chk_decode, reg_chk_add})
        3'b1??: reg_req_cmd_data <= {
          i_rx_delay,
          LPARA_XIP_WORD_LEN_M1[5:0],
          i_xip_cfg_format,
          i_ctrl_cpol,
          i_ctrl_cpha,
          i_ctrl_lsb_first,
          i_ctrl_divisor,
          i_cs_setup,
          i_cs_hold,
          i_cs_high,
          i_cs_sel,
          i_xip_cfg_opcode,
          i_axi_araddr[31:0],
          w_cmd_addr_bytes,
          i_xip_mode_value,
          i_xip_mode_count,
          i_xip_cfg_dummy_cyc,
          1'b1,
          16'd0
        };
        3'b01?: reg_req_cmd_data[LPARA_CMD_ADDR_LSB +: LPARA_FLASH_ADDR_W] <=
                  reg_rsp_addr[31:0] - PARA_XIP_BASE_ADDR;
        3'b001: reg_req_cmd_data[15:0] <= reg_ar_last_byte + 16'd1;
        default: reg_req_cmd_data <= reg_req_cmd_data;
      endcase
      if (reg_req_pending && i_xip_req_ready)
        reg_req_pending <= 1'b0;
      else if (reg_chk_cmp && !w_ar_bad)
        reg_req_pending <= 1'b1;
      if (w_rd_last)
        reg_rd_active <= 1'b0;
      else if (reg_chk_cmp && !w_ar_bad)
        reg_rd_active <= 1'b1;
      if (w_err_last)
        reg_err_active <= 1'b0;
      else if (reg_chk_cmp && w_ar_bad)
        reg_err_active <= 1'b1;
      if (w_r_err_handshake)
        reg_err_beats_left <= reg_err_beats_left - 9'd1;
      else if (reg_chk_cmp && w_ar_bad)
        reg_err_beats_left <= {1'b0, reg_req_len} + 9'd1;

      if (w_aw_accept)
        reg_aw_ready <= 1'b0;
      else if (!reg_wr_active && (!reg_bvalid || i_axi_bready))
        reg_aw_ready <= 1'b1;
      if (w_aw_accept)
        reg_wr_id <= i_axi_awid;
      if (w_wr_last)
        reg_wr_active <= 1'b0;
      else if (w_aw_accept)
        reg_wr_active <= 1'b1;
      if (w_w_handshake)
        reg_wr_beats_left <= w_wr_last ? 9'd0 : (reg_wr_beats_left - 9'd1);
      else if (w_aw_accept)
        reg_wr_beats_left <= {1'b0, i_axi_awlen} + 9'd1;
      if (reg_bvalid && i_axi_bready)
        reg_bvalid <= 1'b0;
      else if (w_wr_last)
        reg_bvalid <= 1'b1;
    end
  end

endmodule
