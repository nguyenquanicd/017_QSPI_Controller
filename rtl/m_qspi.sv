/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-28
 * Description  : Structural top for the APB-configured QSPI controller/target, AXI XIP path,
 *                CDC queues, role-specific engines, and shared serial pads (DEC-014, DEC-018).
 *                It holds connections and instances only; all logic is in the submodules.
 */
`timescale 1ns/1ps

module m_qspi #(
  // Parameter Description: AXI4 address width for the memory-mapped XIP interface.
  // Parameter values: 32 through 64; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ADDR_W = 32'd32,
  // Parameter Description: AXI4 data width for the memory-mapped XIP interface.
  // Parameter values: 32, 64, or 128; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_DATA_W = 32'd32,
  // Parameter Description: AXI4 transaction ID width.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ID_W = 32'd1,
  // Parameter Description: maximum number of beats in one accepted XIP read burst.
  // Parameter values: 1 through 16; default is 16.
  // Parameter unit: beat count
  parameter logic [31:0] PARA_AXI_MAX_BURST = 32'd16,
  // Parameter Description: byte address at the base of the XIP window.
  // Parameter values: 32-bit byte address; default is 0.
  // Parameter unit: byte address
  parameter logic [31:0] PARA_XIP_BASE_ADDR = 32'd0,
  // Parameter Description: number of byte addresses exposed in the XIP window; zero disables it.
  // Parameter values: 0 through 0xFFFFFFFF; default is 0.
  // Parameter unit: byte
  parameter logic [31:0] PARA_XIP_SIZE_BYTES = 32'd0,
  // Parameter Description: number of controller chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  // Parameter Description: entries in each TX, RX, and XIP response FIFO.
  // Parameter values: power of two, minimum 2; default is 16.
  // Parameter unit: count
  parameter logic [31:0] PARA_FIFO_DEPTH = 32'd16,
  localparam logic [31:0] LPARA_XIP_LEN_W = 32'd8,
  localparam logic [31:0] LPARA_XIP_SIZE_W = 32'd3,
  localparam logic [31:0] LPARA_BYTE_W = 32'd8,
  // Legal parameter ranges of specification section 8.
  localparam logic [31:0] LPARA_AXI_ADDR_W_MIN = 32'd32,
  localparam logic [31:0] LPARA_AXI_ADDR_W_MAX = 32'd64,
  localparam logic [31:0] LPARA_AXI_DATA_W_32 = 32'd32,
  localparam logic [31:0] LPARA_AXI_DATA_W_64 = 32'd64,
  localparam logic [31:0] LPARA_AXI_DATA_W_128 = 32'd128,
  localparam logic [31:0] LPARA_AXI_ID_W_MAX = 32'd16,
  localparam logic [31:0] LPARA_AXI_BURST_MAX = 32'd16,
  localparam logic [31:0] LPARA_NUM_CS_MAX = 32'd16,
  localparam logic [31:0] LPARA_FIFO_DEPTH_MIN = 32'd2,
  // An indirect command is {sclk_wait, duplex, no_opcode} and then the fields it shares with an XIP
  // command.
  localparam logic [31:0] LPARA_CMD_PLAIN_W = 32'd3,
  localparam logic [31:0] LPARA_XIP_CMD_W = 32'd140,
  localparam logic [31:0] LPARA_CMD_DATA_W = LPARA_XIP_CMD_W + LPARA_CMD_PLAIN_W,
  localparam logic [31:0] LPARA_XIP_REQ_DATA_W = LPARA_XIP_CMD_W + LPARA_XIP_LEN_W +
                                                LPARA_XIP_SIZE_W,
  localparam logic [31:0] LPARA_CFG_AXI_W = 32'd88,
  localparam logic [31:0] LPARA_CTRL_CFG_W = 32'd3,
  localparam logic [31:0] LPARA_CTRL_EVENT_W = 32'd3,
  localparam logic [31:0] LPARA_TGT_ERR_W = 32'd2,
  localparam logic [31:0] LPARA_FIFO_DATA_W = 32'd32,
  // Identification register: ASCII "QS" and the RTL version major.minor.
  localparam logic [31:0] LPARA_ID_CODE = 32'h5153,
  localparam logic [31:0] LPARA_VER_MAJOR = 32'd1,
  localparam logic [31:0] LPARA_VER_MINOR = 32'd1,
  // FIFO pointer width, and the RX fill flag at which one entry is free.
  localparam logic [31:0] LPARA_PTR_W = $clog2(PARA_FIFO_DEPTH) + 32'd1,
  localparam logic [31:0] LPARA_RX_WR_THR = PARA_FIFO_DEPTH - 32'd1
) (
  // APB, AXI, controller, and target clocks/resets
  input  wire                          i_clk_apb,
  input  wire                          i_rst_n_apb,
  input  wire                          i_clk_axi,
  input  wire                          i_rst_n_axi,
  input  wire                          i_clk_serial,
  input  wire                          i_rst_n_serial,

  // Scan test controls: tie i_scan_mode to 0 in functional use (BUG-043)
  input  wire                          i_scan_mode,
  input  wire                          i_clk_scan,
  input  wire                          i_rst_n_scan,

  // APB4 CSR and data-window subordinate interface
  input  wire                          i_apb_psel,
  input  wire                          i_apb_penable,
  input  wire                          i_apb_pwrite,
  input  wire  [15:0]                  i_apb_paddr,
  input  wire  [31:0]                  i_apb_pwdata,
  input  wire  [3:0]                   i_apb_pstrb,
  input  wire  [2:0]                   i_apb_pprot,
  output logic                         o_apb_pready,
  output logic [31:0]                  o_apb_prdata,
  output logic                         o_apb_pslverr,

  // AXI4 XIP write-address channel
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

  // AXI4 XIP write-data and response channels
  input  wire  [PARA_AXI_DATA_W-1:0]   i_axi_wdata,
  input  wire  [PARA_AXI_DATA_W/8-1:0] i_axi_wstrb,
  input  wire                          i_axi_wlast,
  input  wire                          i_axi_wvalid,
  output logic                         o_axi_wready,
  output logic [PARA_AXI_ID_W-1:0]     o_axi_bid,
  output logic [1:0]                   o_axi_bresp,
  output logic                         o_axi_bvalid,
  input  wire                          i_axi_bready,

  // AXI4 XIP read-address channel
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

  // AXI4 XIP read-response channel
  output logic [PARA_AXI_ID_W-1:0]     o_axi_rid,
  output logic [PARA_AXI_DATA_W-1:0]   o_axi_rdata,
  output logic [1:0]                   o_axi_rresp,
  output logic                         o_axi_rlast,
  output logic                         o_axi_rvalid,
  input  wire                          i_axi_rready,

  // Controller and target SPI pins
  output logic                         o_clk_spi_ctrl,
  input  wire                          i_clk_spi_tgt,
  input  wire                          i_spi_cs_tgt_n,
  input  wire  [3:0]                   i_spi_io_i,
  output logic [3:0]                   o_spi_io_o,
  output logic [3:0]                   o_spi_io_oe,
  output logic [PARA_NUM_CS-1:0]       o_spi_cs_ctrl_n,

  // DMA request/acknowledge, one pair per direction for both roles; tie unused acknowledges to 0
  output logic                         o_dma_tx_req,
  input  wire                          i_dma_tx_ack,
  output logic                         o_dma_rx_req,
  input  wire                          i_dma_rx_ack,

  // Combined enabled interrupt output
  output logic                         o_int_qspi
);

  // Interconnect declarations: synchronized local resets.
  logic w_rst_n_apb;
  logic w_rst_n_axi;
  logic w_rst_n_serial;
  logic w_rst_n_target;

  // Interconnect declarations: APB decode and generated CSR interface.
  logic w_csr_psel;
  logic w_csr_penable;
  logic w_csr_pwrite;
  logic [15:0] w_csr_paddr;
  logic [31:0] w_csr_pwdata;
  logic [3:0] w_csr_pstrb;
  logic [2:0] w_csr_pprot;
  logic w_csr_pready;
  logic [31:0] w_csr_prdata;
  logic w_csr_pslverr;
  logic w_apb_tx_push;
  logic [31:0] w_apb_tx_data;
  logic w_apb_rx_pop;
  logic w_apb_tgt_head_push;
  logic [31:0] w_apb_tgt_head_data;
  logic [31:0] w_apb_rx_data;
  logic w_apb_tx_full;
  logic w_apb_rx_empty;
  logic w_tgt_cs_active_apb;

  // Interconnect declarations: CSR configuration, command, status, and interrupts.
  logic w_qspi_ctrl_lsb_first;
  logic w_qspi_ctrl_cpha;
  logic w_qspi_ctrl_cpol;
  logic w_qspi_ctrl_role;
  logic w_qspi_ctrl_en;
  logic [15:0] w_qspi_clkdiv_divisor;
  logic [5:0] w_qspi_frame_word_len_m1;
  logic [7:0] w_qspi_xip_cfg_dummy_cyc;
  logic [2:0] w_qspi_xip_cfg_format;
  logic [1:0] w_qspi_xip_cfg_addr_bytes;
  logic [7:0] w_qspi_xip_cfg_opcode;
  logic w_qspi_xip_cfg_en;
  logic [4:0] w_qspi_xip_mode_count;
  logic [7:0] w_qspi_xip_mode_value;
  logic w_qspi_cmd_start;
  logic w_qspi_cmd_rd;
  logic [7:0] w_qspi_cmd_dummy_cyc;
  logic [1:0] w_qspi_cmd_addr_bytes;
  logic [2:0] w_qspi_cmd_format;
  logic [7:0] w_qspi_cmd_opcode;
  logic [31:0] w_qspi_addr_addr;
  logic [15:0] w_qspi_len_byte_count;
  logic [2:0] w_qspi_sts_err_code;
  logic w_qspi_sts_rx_full;
  logic w_qspi_sts_tx_empty;
  logic w_qspi_sts_busy;
  logic w_irq_raw_fl_err;
  logic w_irq_raw_rx_err;
  logic w_irq_raw_tx_err;
  logic w_irq_raw_done;
  logic w_irq_en_fl_err;
  logic w_irq_en_rx_err;
  logic w_irq_en_tx_err;
  logic w_irq_en_done;
  logic w_irq_inj_fl_err;
  logic w_irq_inj_rx_err;
  logic w_irq_inj_tx_err;
  logic w_irq_inj_done;
  logic [7:0] w_cs_cfg_cs_high;
  logic [7:0] w_cs_cfg_cs_hold;
  logic [7:0] w_cs_cfg_cs_setup;
  logic [3:0] w_cs_cfg_cs_sel;
  logic [3:0] w_io_cfg_rx_delay;
  logic w_qspi_cmd_duplex;
  logic w_qspi_cmd_no_opcode;
  logic w_irq_en_rx_lvl;
  logic w_irq_en_tx_lvl;
  logic w_irq_inj_rx_lvl;
  logic w_irq_inj_tx_lvl;
  logic w_io_cfg_sclk_wait;
  logic [15:0] w_fifo_thr_rx_thr;
  logic [15:0] w_fifo_thr_tx_thr;
  logic w_dma_rx_en;
  logic w_dma_tx_en;
  logic [15:0] w_fifo_lvl_rx_lvl;
  logic [15:0] w_fifo_lvl_tx_lvl;
  logic w_tx_lvl_cond;
  logic w_rx_lvl_cond;
  logic [1:0] w_irq_lvl_raw;
  logic [1:0] w_irq_lvl_sts;

  // Interconnect declarations: Gray pointers of the FIFOs, APB side for the levels.
  logic [LPARA_PTR_W-1:0] w_ctrl_tx_apb_own;
  logic [LPARA_PTR_W-1:0] w_ctrl_tx_apb_peer;
  logic [LPARA_PTR_W-1:0] w_ctrl_rx_apb_own;
  logic [LPARA_PTR_W-1:0] w_ctrl_rx_apb_peer;
  logic [LPARA_PTR_W-1:0] w_tgt_tx_apb_own;
  logic [LPARA_PTR_W-1:0] w_tgt_tx_apb_peer;
  logic [LPARA_PTR_W-1:0] w_tgt_rx_apb_own;
  logic [LPARA_PTR_W-1:0] w_tgt_rx_apb_peer;
  // The serial-side pointer pairs have no user.
  logic [LPARA_PTR_W-1:0] w_unused_ctrl_tx_ser_own;
  logic [LPARA_PTR_W-1:0] w_unused_ctrl_tx_ser_peer;
  logic [LPARA_PTR_W-1:0] w_unused_ctrl_rx_ser_own;
  logic [LPARA_PTR_W-1:0] w_unused_ctrl_rx_ser_peer;
  logic [LPARA_PTR_W-1:0] w_unused_tgt_tx_ser_own;
  logic [LPARA_PTR_W-1:0] w_unused_tgt_tx_ser_peer;
  logic [LPARA_PTR_W-1:0] w_unused_tgt_rx_ser_own;
  logic [LPARA_PTR_W-1:0] w_unused_tgt_rx_ser_peer;
  logic w_tie_protect_en;
  logic w_tie_slverr_en;

  // Interconnect declarations: role-specific TX and RX asynchronous FIFOs.
  logic w_ctrl_tx_full;
  logic w_ctrl_tx_empty;
  logic [31:0] w_ctrl_tx_data;
  logic w_ctrl_rx_full;
  logic w_ctrl_rx_empty;
  logic [31:0] w_ctrl_rx_data;
  logic w_tgt_tx_full;
  logic w_tgt_tx_empty;
  logic [31:0] w_tgt_tx_data;
  logic w_tgt_rx_full;
  logic w_tgt_rx_empty;
  logic [31:0] w_tgt_rx_data;
  logic w_tgt_head_full;
  logic [31:0] w_tgt_head_data;
  logic w_tgt_head_token;
  logic w_ctrl_tx_pop;
  logic w_ctrl_rx_push;
  logic w_tgt_tx_pop;
  logic w_tgt_rx_push;
  logic [31:0] w_tgt_rx_push_data;
  logic w_tgt_head_pop;

  // Interconnect declarations: synchronized role and status configuration.
  logic [LPARA_CFG_AXI_W-1:0] w_cfg_csr_bus;
  logic [LPARA_CFG_AXI_W-1:0] w_cfg_axi_bus;
  logic [LPARA_CTRL_CFG_W-1:0] w_cfg_serial_bus;
  logic [LPARA_CTRL_CFG_W-1:0] w_cfg_serial_bus_sync;
  logic w_xip_active_apb;
  logic w_ctrl_en_serial;
  logic w_ctrl_role_serial;
  logic w_ctrl_cpol_serial;
  logic w_tgt_cs_active_pad;
  logic w_ctrl_tx_push;
  logic w_tgt_tx_push;
  logic w_ctrl_rx_pop;
  logic w_tgt_rx_pop;
  logic [LPARA_FIFO_DATA_W-1:0] w_tx_push_data;
  logic w_role_veto_event;
  logic w_ctrl_busy_serial;
  logic w_tgt_shift_rise_cfg;
  logic w_eng_err;
  logic [3:0] w_irq_set;
  logic [3:0] w_irq_sts;
  logic w_ctrl_busy_apb;
  logic w_ctrl_tx_nonempty_apb;
  logic w_ctrl_rx_full_apb;
  logic w_tgt_tx_nonempty_apb;
  logic w_tgt_rx_full_apb;
  // Outputs without a user in this instance: status needs the TX fill level on the write side and
  // the RX fill level on the read side; the two configuration mailboxes always accept.
  logic w_unused_ctrl_tx_rd_full;
  logic w_ctrl_rx_wr_thr;
  logic w_unused_tgt_tx_rd_full;
  logic w_unused_tgt_rx_wr_thr;
  logic [1:0] w_unused_ctrl_tx_wr_low;
  logic [1:0] w_ctrl_rx_wr_low;
  logic [1:0] w_unused_tgt_tx_wr_low;
  logic [1:0] w_unused_tgt_rx_wr_low;
  logic w_unused_cfg_axi_valid;
  logic w_unused_cfg_serial_valid;
  logic w_target_apb;
  logic w_tgt_word_len_ok_apb;
  logic w_role_lock;
  logic w_role_veto;
  logic w_tgt_frame_cfg_err;
  logic w_tgt_head_valid_cfg;
  logic w_tgt_head_token_cfg;
  logic w_tgt_cs_active_axi;
  logic w_cfg_mbx_valid;
  logic w_cfg_mbx_ready;
  logic w_ctrl_mbx_valid;
  logic w_ctrl_mbx_ready;
  logic [LPARA_TGT_ERR_W-1:0] w_tgt_err_tgl_apb;
  logic w_tgt_en_cfg;
  logic w_tgt_cpha_cfg;
  logic w_tgt_lsb_first_cfg;
  logic [5:0] w_tgt_word_bits_cfg;
  logic w_clk_tgt_sample;
  logic w_clk_tgt_shift;

  // Interconnect declarations: indirect request and completion CDC.
  logic w_ind_cmd_start_hw_we;
  logic w_ind_cmd_start_hw_data;
  logic w_ind_busy_apb;
  logic w_ind_done_event_apb;
  logic w_ind_err_event_apb;
  logic w_ind_cmd_valid_apb;
  logic w_ind_cmd_ready_apb;
  logic w_ind_mbx_valid_apb;
  logic w_ind_mbx_ready_apb;
  logic [LPARA_CMD_DATA_W-1:0] w_ind_cmd_data_apb;
  logic w_ind_cmd_valid_serial;
  logic w_ind_cmd_ready_serial;
  logic [LPARA_CMD_DATA_W-1:0] w_ind_cmd_data_serial;
  logic w_ind_rsp_valid_serial;
  logic w_ind_rsp_ready_serial;
  logic [1:0] w_ind_rsp_data_serial;
  logic w_ind_rsp_valid_apb;
  logic w_ind_rsp_ready_apb;
  logic [1:0] w_ind_rsp_data_apb;

  // Interconnect declarations: AXI XIP request and response CDC.
  logic w_xip_req_valid_axi;
  logic w_xip_req_ready_axi;
  logic [LPARA_XIP_LEN_W-1:0] w_xip_req_len_axi;
  logic [LPARA_XIP_SIZE_W-1:0] w_xip_req_size_axi;
  logic [LPARA_XIP_CMD_W-1:0] w_xip_req_cmd_axi;
  logic [LPARA_XIP_REQ_DATA_W-1:0] w_xip_req_bundle_axi;
  logic [$clog2(PARA_AXI_DATA_W / LPARA_BYTE_W)-1:0] w_xip_rsp_lane_axi;
  logic [LPARA_XIP_LEN_W-1:0] w_xip_rsp_len_axi;
  logic [LPARA_XIP_SIZE_W-1:0] w_xip_rsp_size_axi;
  logic w_xip_rsp_active_axi;
  logic w_xip_rsp_valid_axi;
  logic w_xip_rsp_ready_axi;
  logic [PARA_AXI_DATA_W-1:0] w_xip_rsp_data_axi;
  logic [1:0] w_xip_rsp_resp_axi;
  logic w_xip_rsp_last_axi;
  logic w_xip_req_valid_serial;
  logic w_xip_req_ready_serial;
  logic [LPARA_XIP_REQ_DATA_W-1:0] w_xip_req_bundle_serial;
  logic w_xip_rsp_push_serial;
  logic [35:0] w_xip_rsp_data_serial;
  logic w_xip_rsp_full_serial;
  logic [35:0] w_xip_rsp_fifo_data_axi;
  logic w_xip_rsp_empty_axi;
  logic w_xip_rsp_fifo_pop_axi;

  // Interconnect declarations: serial arbiter and controller engine.
  logic w_arb_xip_valid;
  logic w_arb_xip_ready;
  logic [LPARA_XIP_CMD_W-1:0] w_arb_xip_data;
  logic w_arb_cmd_valid;
  logic w_arb_cmd_ready;
  logic w_arb_owner_xip;
  logic [LPARA_CMD_DATA_W-1:0] w_arb_cmd_data;
  logic w_arb_busy;
  logic w_arb_done_xip;
  logic w_arb_done_ind;
  logic w_arb_err_xip;
  logic w_arb_err_ind;
  logic w_eng_busy;
  logic w_eng_done;
  logic w_eng_fl_err;
  logic w_eng_tx_err;
  logic w_eng_rx_err;
  logic w_eng_rx_push;
  logic [31:0] w_eng_rx_data;
  logic w_eng_rx_full;
  logic [2:0] w_xip_engine_rx_low;
  logic w_xip_rsp_afull_serial;
  logic [1:0] w_xip_rsp_low_serial;
  logic [2:0] w_eng_rx_low;
  logic w_arb_flush_ind;
  logic w_cmd_sclk_wait;
  logic w_cmd_duplex;
  logic w_cmd_no_opcode;
  logic [3:0] w_cmd_rx_delay;
  logic [5:0] w_cmd_word_len_m1;
  logic [2:0] w_cmd_format;
  logic w_cmd_cpol;
  logic w_cmd_cpha;
  logic w_cmd_lsb_first;
  logic [15:0] w_cmd_divisor;
  logic [7:0] w_cmd_cs_setup;
  logic [7:0] w_cmd_cs_hold;
  logic [7:0] w_cmd_cs_high;
  logic [3:0] w_cmd_cs_sel;
  logic [7:0] w_cmd_opcode;
  logic [31:0] w_cmd_addr;
  logic [1:0] w_cmd_addr_bytes;
  logic [7:0] w_cmd_mode_value;
  logic [4:0] w_cmd_mode_count;
  logic [7:0] w_cmd_dummy_cycles;
  logic w_cmd_rd;
  logic [15:0] w_cmd_byte_count;
  logic [3:0] w_ctrl_io_o;
  logic [3:0] w_ctrl_io_oe;
  logic [3:0] w_tgt_io_o;
  logic [3:0] w_tgt_io_oe;
  logic w_tgt_frame_done;
  logic w_tgt_tx_err_tgl;
  logic w_tgt_rx_err_tgl;
  logic w_tgt_rx_partial_err;
  logic [LPARA_CTRL_EVENT_W-1:0] w_ctrl_event_src;
  logic [LPARA_CTRL_EVENT_W-1:0] w_ctrl_event_apb;

  // Configuration buses remain stable until software enables or starts the related operation.
  assign w_cfg_csr_bus = {
    w_io_cfg_rx_delay,
    w_qspi_ctrl_en,
    w_qspi_ctrl_role,
    w_qspi_ctrl_cpol,
    w_qspi_ctrl_cpha,
    w_qspi_ctrl_lsb_first,
    w_qspi_clkdiv_divisor,
    w_cs_cfg_cs_setup,
    w_cs_cfg_cs_hold,
    w_cs_cfg_cs_high,
    w_cs_cfg_cs_sel,
    w_qspi_xip_cfg_en,
    w_qspi_xip_cfg_format,
    w_qspi_xip_cfg_addr_bytes,
    w_qspi_xip_cfg_dummy_cyc,
    w_qspi_xip_cfg_opcode,
    w_qspi_xip_mode_count,
    w_qspi_xip_mode_value
  };
  // CTRL bundle to the serial domain, and its fields after the crossing.
  assign w_cfg_serial_bus = {w_qspi_ctrl_cpol, w_qspi_ctrl_en, w_qspi_ctrl_role};
  assign w_ctrl_cpol_serial = w_cfg_serial_bus_sync[2];
  assign w_ctrl_en_serial = w_cfg_serial_bus_sync[1];
  assign w_ctrl_role_serial = w_cfg_serial_bus_sync[0];

  // AXI-to-serial request metadata is kept with its command in one mailbox payload.
  assign w_xip_req_bundle_axi = {
    w_xip_req_size_axi,
    w_xip_req_len_axi,
    w_xip_req_cmd_axi
  };

  // Elaboration-time checks of every section 8 parameter range (BUG-029).
  // An illegal value selects a module that does not exist on purpose, so the tool stops with an
  // unknown-module error that names the parameter. Do not add these modules to a filelist.
  generate
    if ((PARA_AXI_ADDR_W < LPARA_AXI_ADDR_W_MIN) || (PARA_AXI_ADDR_W > LPARA_AXI_ADDR_W_MAX)) begin : gen_err_addr_w
      // PARA_AXI_ADDR_W must be 32 through 64.
      m_qspi_illegal_para_axi_addr_w u_illegal_para_axi_addr_w ();
    end
    if ((PARA_AXI_DATA_W != LPARA_AXI_DATA_W_32) && (PARA_AXI_DATA_W != LPARA_AXI_DATA_W_64) &&
        (PARA_AXI_DATA_W != LPARA_AXI_DATA_W_128)) begin : gen_err_data_w
      // PARA_AXI_DATA_W must be 32, 64 or 128.
      m_qspi_illegal_para_axi_data_w u_illegal_para_axi_data_w ();
    end
    if ((PARA_AXI_ID_W < 32'd1) || (PARA_AXI_ID_W > LPARA_AXI_ID_W_MAX)) begin : gen_err_id_w
      // PARA_AXI_ID_W must be 1 through 16.
      m_qspi_illegal_para_axi_id_w u_illegal_para_axi_id_w ();
    end
    if ((PARA_AXI_MAX_BURST < 32'd1) || (PARA_AXI_MAX_BURST > LPARA_AXI_BURST_MAX)) begin : gen_err_burst
      // PARA_AXI_MAX_BURST must be 1 through 16.
      m_qspi_illegal_para_axi_max_burst u_illegal_para_axi_max_burst ();
    end
    if ((PARA_NUM_CS < 32'd1) || (PARA_NUM_CS > LPARA_NUM_CS_MAX)) begin : gen_err_num_cs
      // PARA_NUM_CS must be 1 through 16.
      m_qspi_illegal_para_num_cs u_illegal_para_num_cs ();
    end
    if ((PARA_FIFO_DEPTH < LPARA_FIFO_DEPTH_MIN) ||
        ((PARA_FIFO_DEPTH & (PARA_FIFO_DEPTH - 32'd1)) != 32'd0)) begin : gen_err_fifo_depth
      // PARA_FIFO_DEPTH must be a power of two, 2 or greater.
      m_qspi_illegal_para_fifo_depth u_illegal_para_fifo_depth ();
    end
    if (({1'b0, PARA_XIP_BASE_ADDR} + {1'b0, PARA_XIP_SIZE_BYTES}) > 33'h1_0000_0000)
    begin : gen_err_xip_window
      // PARA_XIP_BASE_ADDR + PARA_XIP_SIZE_BYTES must not exceed 2^32.
      m_qspi_illegal_para_xip_size_bytes u_illegal_para_xip_size_bytes ();
    end
  endgenerate

  // Synchronize local resets and stable control/status fields into each receiving domain.
  m_qspi_reset_sync u_rst_sync (
    .i_clk_apb      (i_clk_apb),
    .i_rst_n_apb    (i_rst_n_apb),
    .i_clk_axi      (i_clk_axi),
    .i_rst_n_axi    (i_rst_n_axi),
    .i_clk_serial   (i_clk_serial),
    .i_rst_n_serial (i_rst_n_serial),
    .i_scan_mode    (i_scan_mode),
    .i_rst_n_scan   (i_rst_n_scan),
    .o_rst_n_apb    (w_rst_n_apb),
    .o_rst_n_axi    (w_rst_n_axi),
    .o_rst_n_serial (w_rst_n_serial),
    .o_rst_n_spi_tgt(w_rst_n_target)
  );

  // Send a configuration value whenever it changes, and hold a command until the newest CTRL value
  // has arrived in the serial domain (BUG-052).
  m_qspi_cfg_send u_cfg_send (
    .i_clk_apb        (i_clk_apb),
    .i_rst_n_apb      (w_rst_n_apb),
    .i_cfg_axi        (w_cfg_csr_bus),
    .i_cfg_ctrl       (w_cfg_serial_bus),
    .o_cfg_mbx_valid  (w_cfg_mbx_valid),
    .i_cfg_mbx_ready  (w_cfg_mbx_ready),
    .o_ctrl_mbx_valid (w_ctrl_mbx_valid),
    .i_ctrl_mbx_ready (w_ctrl_mbx_ready),
    .i_cmd_valid      (w_ind_cmd_valid_apb),
    .o_cmd_ready      (w_ind_cmd_ready_apb),
    .o_cmd_mbx_valid  (w_ind_mbx_valid_apb),
    .i_cmd_mbx_ready  (w_ind_mbx_ready_apb)
  );

  // The XIP profile crosses APB->AXI as one bundle, so its fields never mix (BUG-015).
  m_qspi_mailbox #(
    .PARA_DATA_W (LPARA_CFG_AXI_W)
  ) u_cfg_mailbox_axi (
    .i_clk_src   (i_clk_apb),
    .i_rst_n_src (w_rst_n_apb),
    .i_src_valid (w_cfg_mbx_valid),
    .o_src_ready (w_cfg_mbx_ready),
    .i_src_data  (w_cfg_csr_bus),
    .i_clk_dst   (i_clk_axi),
    .i_rst_n_dst (w_rst_n_axi),
    .o_dst_valid (w_unused_cfg_axi_valid),
    .i_dst_ready (1'b1),
    .o_dst_data  (w_cfg_axi_bus)
  );

  // Target CS activity blocks XIP like the indirect path (BUG-025).
  m_qspi_sync_bus #(
    .PARA_SYNC_W (32'd1)
  ) u_tgt_cs_sync_axi (
    .i_clk_dst   (i_clk_axi),
    .i_rst_n_dst (w_rst_n_axi),
    .i_data_src  (w_tgt_cs_active_pad),
    .o_data_dst  (w_tgt_cs_active_axi)
  );

  // CTRL {cpol, en, role} crosses APB->SERIAL as one bundle through the library-cell mailbox, so
  // the serial domain never sees a mixed value (BUG-034). The mailbox output resets to 0, the CSR
  // reset value of all three fields.
  m_qspi_mailbox #(
    .PARA_DATA_W (LPARA_CTRL_CFG_W)
  ) u_ctrl_mailbox_serial (
    .i_clk_src   (i_clk_apb),
    .i_rst_n_src (w_rst_n_apb),
    .i_src_valid (w_ctrl_mbx_valid),
    .o_src_ready (w_ctrl_mbx_ready),
    .i_src_data  (w_cfg_serial_bus),
    .i_clk_dst   (i_clk_serial),
    .i_rst_n_dst (w_rst_n_serial),
    .o_dst_valid (w_unused_cfg_serial_valid),
    .i_dst_ready (1'b1),
    .o_dst_data  (w_cfg_serial_bus_sync)
  );

  m_qspi_sync_bus #(
    .PARA_SYNC_W (32'd1)
  ) u_tgt_cs_sync_apb (
    .i_clk_dst   (i_clk_apb),
    .i_rst_n_dst (w_rst_n_apb),
    .i_data_src  (w_tgt_cs_active_pad),
    .o_data_dst  (w_tgt_cs_active_apb)
  );

  m_qspi_sync_bus #(
    .PARA_SYNC_W (32'd1)
  ) u_ctrl_sts_sync_apb (
    .i_clk_dst   (i_clk_apb),
    .i_rst_n_dst (w_rst_n_apb),
    .i_data_src  (w_ctrl_busy_serial),
    .o_data_dst  (w_ctrl_busy_apb)
  );

  m_qspi_sync_bus #(
    .PARA_SYNC_W (32'd1)
  ) u_xip_sts_sync_apb (
    .i_clk_dst   (i_clk_apb),
    .i_rst_n_dst (w_rst_n_apb),
    .i_data_src  (w_xip_rsp_active_axi),
    .o_data_dst  (w_xip_active_apb)
  );

  // Synchronize the controller event pulses to the APB sticky-event inputs.
  m_qspi_event_sync #(
    .PARA_EVENT_W (LPARA_CTRL_EVENT_W)
  ) u_ctrl_event_sync (
    .i_clk_src    (i_clk_serial),
    .i_rst_n_src  (w_rst_n_serial),
    .i_clk_dst    (i_clk_apb),
    .i_rst_n_dst  (w_rst_n_apb),
    .i_event_src  (w_ctrl_event_src),
    .o_event_dst  (w_ctrl_event_apb)
  );

  // Target error toggles are sampled directly by APB, so delivery does not need later SCLK
  // edges (BUG-017); each toggle flips at most once per frame.
  m_qspi_sync_bus #(
    .PARA_SYNC_W (LPARA_TGT_ERR_W)
  ) u_tgt_err_sync_apb (
    .i_clk_dst   (i_clk_apb),
    .i_rst_n_dst (w_rst_n_apb),
    .i_data_src  ({w_tgt_tx_err_tgl, w_tgt_rx_err_tgl}),
    .o_data_dst  (w_tgt_err_tgl_apb)
  );

  // Decode CSR, FIFO-data, and target-head APB accesses into one subordinate response.
  m_qspi_apb_decode u_apb_decode (
    .i_clk_apb           (i_clk_apb),
    .i_rst_n_apb         (w_rst_n_apb),
    .i_apb_psel          (i_apb_psel),
    .i_apb_penable       (i_apb_penable),
    .i_apb_pwrite        (i_apb_pwrite),
    .i_apb_paddr         (i_apb_paddr),
    .i_apb_pwdata        (i_apb_pwdata),
    .i_apb_pstrb         (i_apb_pstrb),
    .i_apb_pprot         (i_apb_pprot),
    .o_csr_psel          (w_csr_psel),
    .o_csr_penable       (w_csr_penable),
    .o_csr_pwrite        (w_csr_pwrite),
    .o_csr_paddr         (w_csr_paddr),
    .o_csr_pwdata        (w_csr_pwdata),
    .o_csr_pstrb         (w_csr_pstrb),
    .o_csr_pprot         (w_csr_pprot),
    .i_csr_pready        (w_csr_pready),
    .i_csr_prdata        (w_csr_prdata),
    .i_csr_pslverr       (w_csr_pslverr),
    .i_tx_full           (w_apb_tx_full),
    .i_rx_empty          (w_apb_rx_empty),
    .i_rx_data           (w_apb_rx_data),
    .i_role_target       (w_qspi_ctrl_role),
    .i_tgt_cs_active     (w_tgt_cs_active_apb),
    .i_tgt_tx_head_full  (w_tgt_head_full),
    .i_role_lock         (w_role_lock),
    .o_tx_push           (w_apb_tx_push),
    .o_tx_data           (w_apb_tx_data),
    .o_rx_pop            (w_apb_rx_pop),
    .o_tgt_tx_head_push  (w_apb_tgt_head_push),
    .o_tgt_tx_head_data  (w_apb_tgt_head_data),
    .o_role_veto         (w_role_veto),
    .o_apb_pready        (o_apb_pready),
    .o_apb_prdata        (o_apb_prdata),
    .o_apb_pslverr       (o_apb_pslverr)
  );

  // Connect the APB data accesses to the FIFOs of the selected role.
  m_qspi_fifo_route u_fifo_route (
    .i_clk_apb          (i_clk_apb),
    .i_rst_n_apb        (w_rst_n_apb),
    .i_role_target      (w_qspi_ctrl_role),
    .i_apb_psel         (i_apb_psel),
    .i_tx_push          (w_apb_tx_push),
    .i_tx_data          (w_apb_tx_data),
    .i_rx_pop           (w_apb_rx_pop),
    .i_role_veto        (w_role_veto),
    .i_ctrl_tx_full     (w_ctrl_tx_full),
    .i_ctrl_tx_nonempty (w_ctrl_tx_nonempty_apb),
    .i_ctrl_rx_empty    (w_ctrl_rx_empty),
    .i_ctrl_rx_full     (w_ctrl_rx_full_apb),
    .i_ctrl_rx_data     (w_ctrl_rx_data),
    .i_tgt_tx_full      (w_tgt_tx_full),
    .i_tgt_tx_nonempty  (w_tgt_tx_nonempty_apb),
    .i_tgt_rx_empty     (w_tgt_rx_empty),
    .i_tgt_rx_full      (w_tgt_rx_full_apb),
    .i_tgt_rx_data      (w_tgt_rx_data),
    .o_tx_full          (w_apb_tx_full),
    .o_tx_empty         (w_qspi_sts_tx_empty),
    .o_rx_empty         (w_apb_rx_empty),
    .o_rx_full          (w_qspi_sts_rx_full),
    .o_rx_data          (w_apb_rx_data),
    .o_ctrl_tx_push     (w_ctrl_tx_push),
    .o_tgt_tx_push      (w_tgt_tx_push),
    .o_ctrl_rx_pop      (w_ctrl_rx_pop),
    .o_tgt_rx_pop       (w_tgt_rx_pop),
    .o_tx_push_data     (w_tx_push_data),
    .o_role_veto        (w_role_veto_event)
  );

  // Build the status fields and the sticky interrupt causes from the events of all domains.
  m_qspi_sts_irq u_sts_irq (
    .i_clk_apb            (i_clk_apb),
    .i_rst_n_apb          (w_rst_n_apb),
    .i_ind_busy           (w_ind_busy_apb),
    .i_ctrl_busy          (w_ctrl_busy_apb),
    .i_target_en          (w_target_apb),
    .i_tgt_cs_active      (w_tgt_cs_active_apb),
    .i_xip_active         (w_xip_active_apb),
    .i_ctrl_event         (w_ctrl_event_apb),
    .i_ind_done           (w_ind_done_event_apb),
    .i_ind_err            (w_ind_err_event_apb),
    .i_role_veto          (w_role_veto_event),
    .i_tgt_frame_done     (w_tgt_frame_done),
    .i_tgt_frame_cfg_err  (w_tgt_frame_cfg_err),
    .i_tgt_rx_partial_err (w_tgt_rx_partial_err),
    .i_tgt_err_tgl        (w_tgt_err_tgl_apb),
    .i_irq_raw            ({w_irq_raw_fl_err, w_irq_raw_rx_err, w_irq_raw_tx_err, w_irq_raw_done}),
    .i_irq_en             ({w_irq_en_fl_err, w_irq_en_rx_err, w_irq_en_tx_err, w_irq_en_done}),
    .i_irq_inj            ({w_irq_inj_fl_err, w_irq_inj_rx_err, w_irq_inj_tx_err, w_irq_inj_done}),
    .o_irq_set            (w_irq_set),
    .o_irq_sts            (w_irq_sts),
    .i_lvl_cond           ({w_rx_lvl_cond, w_tx_lvl_cond}),
    .i_lvl_en             ({w_irq_en_rx_lvl, w_irq_en_tx_lvl}),
    .i_lvl_inj            ({w_irq_inj_rx_lvl, w_irq_inj_tx_lvl}),
    .o_lvl_raw            (w_irq_lvl_raw),
    .o_lvl_sts            (w_irq_lvl_sts),
    .o_busy               (w_qspi_sts_busy),
    .o_role_lock          (w_role_lock),
    .o_err_code           (w_qspi_sts_err_code),
    .o_int                (o_int_qspi)
  );

  // Tie off the CSR access-policy controls using the shared ASIC tie wrapper.
  m_vlsit_tie #(
    .PARA_TIE_WIDTH (32'd1),
    .PARA_TIE_VALUE (32'd0)
  ) u_tie_protect_en (
    .o_tie (w_tie_protect_en)
  );

  m_vlsit_tie #(
    .PARA_TIE_WIDTH (32'd1),
    .PARA_TIE_VALUE (32'd1)
  ) u_tie_slverr_en (
    .o_tie (w_tie_slverr_en)
  );

  // The generated APB CSR is the single register implementation from the approved workbook.
  m_vlsit_csr_qspi u_csr_qspi (
    .i_clk_apb                  (i_clk_apb),
    .i_rst_n_apb                (w_rst_n_apb),
    .i_clk_reg                  (i_clk_apb),
    .i_rst_n_reg                (w_rst_n_apb),
    .i_apb_psel                 (w_csr_psel),
    .i_apb_penable              (w_csr_penable),
    .i_apb_pwrite               (w_csr_pwrite),
    .i_apb_paddr                (w_csr_paddr),
    .i_apb_pwdata               (w_csr_pwdata),
    .i_apb_pstrb                (w_csr_pstrb),
    .i_apb_pprot                (w_csr_pprot),
    .o_apb_pready               (w_csr_pready),
    .o_apb_pslverr              (w_csr_pslverr),
    .o_apb_prdata               (w_csr_prdata),
    .i_protect_en               (w_tie_protect_en),
    .i_slverr_en                (w_tie_slverr_en),
    .o_qspi_ctrl_lsb_first      (w_qspi_ctrl_lsb_first),
    .o_qspi_ctrl_cpha           (w_qspi_ctrl_cpha),
    .o_qspi_ctrl_cpol           (w_qspi_ctrl_cpol),
    .o_qspi_ctrl_role           (w_qspi_ctrl_role),
    .o_qspi_ctrl_en             (w_qspi_ctrl_en),
    .o_qspi_clkdiv_divisor      (w_qspi_clkdiv_divisor),
    .o_qspi_frame_word_len_m1   (w_qspi_frame_word_len_m1),
    .o_qspi_xip_cfg_dummy_cyc   (w_qspi_xip_cfg_dummy_cyc),
    .o_qspi_xip_cfg_format      (w_qspi_xip_cfg_format),
    .o_qspi_xip_cfg_addr_bytes  (w_qspi_xip_cfg_addr_bytes),
    .o_qspi_xip_cfg_opcode      (w_qspi_xip_cfg_opcode),
    .o_qspi_xip_cfg_en          (w_qspi_xip_cfg_en),
    .o_qspi_xip_mode_mode_count (w_qspi_xip_mode_count),
    .o_qspi_xip_mode_mode_value (w_qspi_xip_mode_value),
    .o_qspi_cmd_start           (w_qspi_cmd_start),
    .i_hw_wdata_qspi_cmd_start  (w_ind_cmd_start_hw_data),
    .i_hw_we_qspi_cmd_start     (w_ind_cmd_start_hw_we),
    .o_qspi_cmd_duplex          (w_qspi_cmd_duplex),
    .o_qspi_cmd_no_opcode       (w_qspi_cmd_no_opcode),
    .o_qspi_cmd_rd              (w_qspi_cmd_rd),
    .o_qspi_cmd_dummy_cyc       (w_qspi_cmd_dummy_cyc),
    .o_qspi_cmd_addr_bytes      (w_qspi_cmd_addr_bytes),
    .o_qspi_cmd_format          (w_qspi_cmd_format),
    .o_qspi_cmd_opcode          (w_qspi_cmd_opcode),
    .o_qspi_addr_addr           (w_qspi_addr_addr),
    .o_qspi_len_byte_count      (w_qspi_len_byte_count),
    .i_qspi_sts_err_code        (w_qspi_sts_err_code),
    .i_qspi_sts_rx_empty        (w_apb_rx_empty),
    .i_qspi_sts_rx_full         (w_qspi_sts_rx_full),
    .i_qspi_sts_tx_empty        (w_qspi_sts_tx_empty),
    .i_qspi_sts_tx_full         (w_apb_tx_full),
    .i_qspi_sts_busy            (w_qspi_sts_busy),
    .i_qspi_irq_raw_rx_lvl      (w_irq_lvl_raw[1]),
    .i_qspi_irq_raw_tx_lvl      (w_irq_lvl_raw[0]),
    .o_qspi_irq_raw_fl_err      (w_irq_raw_fl_err),
    .i_hw_wdata_qspi_irq_raw_fl_err(w_irq_set[3]),
    .i_hw_we_qspi_irq_raw_fl_err(w_irq_set[3]),
    .o_qspi_irq_raw_rx_err      (w_irq_raw_rx_err),
    .i_hw_wdata_qspi_irq_raw_rx_err(w_irq_set[2]),
    .i_hw_we_qspi_irq_raw_rx_err(w_irq_set[2]),
    .o_qspi_irq_raw_tx_err      (w_irq_raw_tx_err),
    .i_hw_wdata_qspi_irq_raw_tx_err(w_irq_set[1]),
    .i_hw_we_qspi_irq_raw_tx_err(w_irq_set[1]),
    .o_qspi_irq_raw_done        (w_irq_raw_done),
    .i_hw_wdata_qspi_irq_raw_done(w_irq_set[0]),
    .i_hw_we_qspi_irq_raw_done (w_irq_set[0]),
    .o_qspi_irq_en_rx_lvl       (w_irq_en_rx_lvl),
    .o_qspi_irq_en_tx_lvl       (w_irq_en_tx_lvl),
    .o_qspi_irq_en_fl_err       (w_irq_en_fl_err),
    .o_qspi_irq_en_rx_err       (w_irq_en_rx_err),
    .o_qspi_irq_en_tx_err       (w_irq_en_tx_err),
    .o_qspi_irq_en_done         (w_irq_en_done),
    .o_qspi_irq_inj_rx_lvl      (w_irq_inj_rx_lvl),
    .o_qspi_irq_inj_tx_lvl      (w_irq_inj_tx_lvl),
    .o_qspi_irq_inj_fl_err      (w_irq_inj_fl_err),
    .o_qspi_irq_inj_rx_err      (w_irq_inj_rx_err),
    .o_qspi_irq_inj_tx_err      (w_irq_inj_tx_err),
    .o_qspi_irq_inj_done        (w_irq_inj_done),
    .i_qspi_irq_sts_rx_lvl      (w_irq_lvl_sts[1]),
    .i_qspi_irq_sts_tx_lvl      (w_irq_lvl_sts[0]),
    .i_qspi_irq_sts_fl_err      (w_irq_sts[3]),
    .i_qspi_irq_sts_rx_err      (w_irq_sts[2]),
    .i_qspi_irq_sts_tx_err      (w_irq_sts[1]),
    .i_qspi_irq_sts_done        (w_irq_sts[0]),
    .o_qspi_cs_cfg_cs_high      (w_cs_cfg_cs_high),
    .o_qspi_cs_cfg_cs_hold      (w_cs_cfg_cs_hold),
    .o_qspi_cs_cfg_cs_setup     (w_cs_cfg_cs_setup),
    .o_qspi_cs_cfg_cs_sel       (w_cs_cfg_cs_sel),
    .i_qspi_id_ip_id            (LPARA_ID_CODE[15:0]),
    .i_qspi_id_ver_major        (LPARA_VER_MAJOR[7:0]),
    .i_qspi_id_ver_minor        (LPARA_VER_MINOR[7:0]),
    .o_qspi_io_cfg_sclk_wait    (w_io_cfg_sclk_wait),
    .o_qspi_io_cfg_rx_delay     (w_io_cfg_rx_delay),
    .o_qspi_fifo_thr_rx_thr     (w_fifo_thr_rx_thr),
    .o_qspi_fifo_thr_tx_thr     (w_fifo_thr_tx_thr),
    .i_qspi_fifo_lvl_rx_lvl     (w_fifo_lvl_rx_lvl),
    .i_qspi_fifo_lvl_tx_lvl     (w_fifo_lvl_tx_lvl),
    .o_qspi_dma_rx_en           (w_dma_rx_en),
    .o_qspi_dma_tx_en           (w_dma_tx_en)
  );

  // Buffer controller TX/RX data between APB and the serial-engine clock.
  m_qspi_async_fifo #(
    .PARA_FIFO_DEPTH (PARA_FIFO_DEPTH),
    .PARA_FIFO_DATA_W(LPARA_FIFO_DATA_W)
  ) u_ctrl_tx_fifo (
    .i_clk_wr   (i_clk_apb),
    .i_rst_n_wr (w_rst_n_apb),
    .i_wr_en    (w_ctrl_tx_push),
    .i_wr_data  (w_tx_push_data),
    .o_full     (w_ctrl_tx_full),
    .o_wr_thr   (w_ctrl_tx_nonempty_apb),
    .o_wr_low   (w_unused_ctrl_tx_wr_low),
    .o_wr_own_gray  (w_ctrl_tx_apb_own),
    .o_wr_peer_gray (w_ctrl_tx_apb_peer),
    .i_clk_rd   (i_clk_serial),
    .i_rst_n_rd (w_rst_n_serial),
    .i_rd_en    (w_ctrl_tx_pop),
    .o_rd_data  (w_ctrl_tx_data),
    .o_empty    (w_ctrl_tx_empty),
    .o_rd_full  (w_unused_ctrl_tx_rd_full),
    .o_rd_own_gray  (w_unused_ctrl_tx_ser_own),
    .o_rd_peer_gray (w_unused_ctrl_tx_ser_peer)
  );

  m_qspi_async_fifo #(
    .PARA_FIFO_DEPTH (PARA_FIFO_DEPTH),
    .PARA_FIFO_DATA_W(LPARA_FIFO_DATA_W),
    .PARA_WR_THR     (LPARA_RX_WR_THR)
  ) u_ctrl_rx_fifo (
    .i_clk_wr   (i_clk_serial),
    .i_rst_n_wr (w_rst_n_serial),
    .i_wr_en    (w_ctrl_rx_push),
    .i_wr_data  (w_eng_rx_data),
    .o_full     (w_ctrl_rx_full),
    .o_wr_thr   (w_ctrl_rx_wr_thr),
    .o_wr_low   (w_ctrl_rx_wr_low),
    .o_wr_own_gray  (w_unused_ctrl_rx_ser_own),
    .o_wr_peer_gray (w_unused_ctrl_rx_ser_peer),
    .i_clk_rd   (i_clk_apb),
    .i_rst_n_rd (w_rst_n_apb),
    .i_rd_en    (w_ctrl_rx_pop),
    .o_rd_data  (w_ctrl_rx_data),
    .o_empty    (w_ctrl_rx_empty),
    .o_rd_full  (w_ctrl_rx_full_apb),
    .o_rd_own_gray  (w_ctrl_rx_apb_own),
    .o_rd_peer_gray (w_ctrl_rx_apb_peer)
  );

  // Buffer target TX/RX words on their independently selected serial phase clocks.
  m_qspi_async_fifo #(
    .PARA_FIFO_DEPTH (PARA_FIFO_DEPTH),
    .PARA_FIFO_DATA_W(LPARA_FIFO_DATA_W)
  ) u_tgt_tx_fifo (
    .i_clk_wr   (i_clk_apb),
    .i_rst_n_wr (w_rst_n_apb),
    .i_wr_en    (w_tgt_tx_push),
    .i_wr_data  (w_tx_push_data),
    .o_full     (w_tgt_tx_full),
    .o_wr_thr   (w_tgt_tx_nonempty_apb),
    .o_wr_low   (w_unused_tgt_tx_wr_low),
    .o_wr_own_gray  (w_tgt_tx_apb_own),
    .o_wr_peer_gray (w_tgt_tx_apb_peer),
    .i_clk_rd   (w_clk_tgt_shift),
    .i_rst_n_rd (w_rst_n_target),
    .i_rd_en    (w_tgt_tx_pop),
    .o_rd_data  (w_tgt_tx_data),
    .o_empty    (w_tgt_tx_empty),
    .o_rd_full  (w_unused_tgt_tx_rd_full),
    .o_rd_own_gray  (w_unused_tgt_tx_ser_own),
    .o_rd_peer_gray (w_unused_tgt_tx_ser_peer)
  );

  m_qspi_async_fifo #(
    .PARA_FIFO_DEPTH (PARA_FIFO_DEPTH),
    .PARA_FIFO_DATA_W(LPARA_FIFO_DATA_W)
  ) u_tgt_rx_fifo (
    .i_clk_wr   (w_clk_tgt_sample),
    .i_rst_n_wr (w_rst_n_target),
    .i_wr_en    (w_tgt_rx_push),
    .i_wr_data  (w_tgt_rx_push_data),
    .o_full     (w_tgt_rx_full),
    .o_wr_thr   (w_unused_tgt_rx_wr_thr),
    .o_wr_low   (w_unused_tgt_rx_wr_low),
    .o_wr_own_gray  (w_unused_tgt_rx_ser_own),
    .o_wr_peer_gray (w_unused_tgt_rx_ser_peer),
    .i_clk_rd   (i_clk_apb),
    .i_rst_n_rd (w_rst_n_apb),
    .i_rd_en    (w_tgt_rx_pop),
    .o_rd_data  (w_tgt_rx_data),
    .o_empty    (w_tgt_rx_empty),
    .o_rd_full  (w_tgt_rx_full_apb),
    .o_rd_own_gray  (w_tgt_rx_apb_own),
    .o_rd_peer_gray (w_tgt_rx_apb_peer)
  );

  // Count the words of the selected FIFO pair and compare them with the thresholds.
  m_qspi_fifo_level #(
    .PARA_PTR_W (LPARA_PTR_W)
  ) u_fifo_level (
    .i_clk_apb         (i_clk_apb),
    .i_rst_n_apb       (w_rst_n_apb),
    .i_role_target     (w_qspi_ctrl_role),
    .i_ctrl_tx_wr_gray (w_ctrl_tx_apb_own),
    .i_ctrl_tx_rd_gray (w_ctrl_tx_apb_peer),
    .i_ctrl_rx_wr_gray (w_ctrl_rx_apb_peer),
    .i_ctrl_rx_rd_gray (w_ctrl_rx_apb_own),
    .i_tgt_tx_wr_gray  (w_tgt_tx_apb_own),
    .i_tgt_tx_rd_gray  (w_tgt_tx_apb_peer),
    .i_tgt_rx_wr_gray  (w_tgt_rx_apb_peer),
    .i_tgt_rx_rd_gray  (w_tgt_rx_apb_own),
    .i_tx_thr          (w_fifo_thr_tx_thr),
    .i_rx_thr          (w_fifo_thr_rx_thr),
    .o_tx_lvl          (w_fifo_lvl_tx_lvl),
    .o_rx_lvl          (w_fifo_lvl_rx_lvl),
    .o_tx_cond         (w_tx_lvl_cond),
    .o_rx_cond         (w_rx_lvl_cond)
  );

  // Request DMA bursts into the TX FIFO of the selected role.
  m_qspi_dma_req u_dma_tx_req (
    .i_clk_apb   (i_clk_apb),
    .i_rst_n_apb (w_rst_n_apb),
    .i_en        (w_dma_tx_en),
    .i_cond      (w_tx_lvl_cond),
    .o_dma_req   (o_dma_tx_req),
    .i_dma_ack   (i_dma_tx_ack)
  );

  // Request DMA bursts out of the RX FIFO of the selected role.
  m_qspi_dma_req u_dma_rx_req (
    .i_clk_apb   (i_clk_apb),
    .i_rst_n_apb (w_rst_n_apb),
    .i_en        (w_dma_rx_en),
    .i_cond      (w_rx_lvl_cond),
    .o_dma_req   (o_dma_rx_req),
    .i_dma_ack   (i_dma_rx_ack)
  );

  // Keep the first target TX word stable until its completed RX word is acknowledged.
  m_qspi_target_tx_head u_target_tx_head (
    .i_clk_apb         (i_clk_apb),
    .i_rst_n_apb       (w_rst_n_apb),
    .i_head_push       (w_apb_tgt_head_push),
    .i_head_data       (w_apb_tgt_head_data),
    .o_head_full       (w_tgt_head_full),
    .o_head_data       (w_tgt_head_data),
    .o_head_token      (w_tgt_head_token),
    .i_clk_tgt_sample  (w_clk_tgt_sample),
    .i_rst_n_tgt_sample(w_rst_n_target),
    .i_head_pop        (w_tgt_head_pop)
  );

  // Decode the target configuration and hold it for the target domain while a frame can run.
  m_qspi_tgt_cfg u_tgt_cfg (
    .i_clk_apb           (i_clk_apb),
    .i_rst_n_apb         (w_rst_n_apb),
    .i_rst_n_target      (w_rst_n_target),
    .i_ctrl_en           (w_qspi_ctrl_en),
    .i_ctrl_role         (w_qspi_ctrl_role),
    .i_ctrl_cpol         (w_qspi_ctrl_cpol),
    .i_ctrl_cpha         (w_qspi_ctrl_cpha),
    .i_ctrl_lsb_first    (w_qspi_ctrl_lsb_first),
    .i_word_len_m1       (w_qspi_frame_word_len_m1),
    .i_spi_cs_tgt_n      (i_spi_cs_tgt_n),
    .o_tgt_cs_active     (w_tgt_cs_active_pad),
    .i_tgt_cs_active_apb (w_tgt_cs_active_apb),
    .o_target_apb        (w_target_apb),
    .o_word_len_ok_apb   (w_tgt_word_len_ok_apb),
    .o_shift_rise        (w_tgt_shift_rise_cfg),
    .o_cpha              (w_tgt_cpha_cfg),
    .o_target_en         (w_tgt_en_cfg),
    .o_lsb_first         (w_tgt_lsb_first_cfg),
    .o_word_bits         (w_tgt_word_bits_cfg)
  );

  // Freeze the TX-head state at CS fall and derive separate positive-edge clocks.
  m_qspi_tgt_fifo_clock u_tgt_fifo_clk (
    .i_clk_spi_tgt    (i_clk_spi_tgt),
    .i_spi_cs_tgt_n   (i_spi_cs_tgt_n),
    .i_rst_n_tgt      (w_rst_n_target),
    .i_scan_mode      (i_scan_mode),
    .i_clk_scan       (i_clk_scan),
    .i_shift_edge_rise(w_tgt_shift_rise_cfg),
    .i_head_valid     (w_tgt_head_full),
    .i_head_token     (w_tgt_head_token),
    .o_head_valid_cfg (w_tgt_head_valid_cfg),
    .o_head_token_cfg (w_tgt_head_token_cfg),
    .o_clk_tgt_shift  (w_clk_tgt_shift),
    .o_clk_tgt_sample (w_clk_tgt_sample)
  );

  // Standard target RX samples on the sample clock and TX shifts on the opposite clock.
  m_qspi_target_engine u_target_engine (
    .i_clk_apb         (i_clk_apb),
    .i_rst_n_apb       (w_rst_n_apb),
    .i_clk_tgt_sample  (w_clk_tgt_sample),
    .i_clk_tgt_shift   (w_clk_tgt_shift),
    .i_rst_n_tgt       (w_rst_n_target),
    .i_scan_mode       (i_scan_mode),
    .i_rst_n_scan      (i_rst_n_scan),
    .i_target_en       (w_tgt_en_cfg),
    .i_spi_cs_tgt_n    (i_spi_cs_tgt_n),
    .i_cpha_cfg        (w_tgt_cpha_cfg),
    .i_lsb_first_cfg   (w_tgt_lsb_first_cfg),
    .i_word_bits_cfg   (w_tgt_word_bits_cfg),
    .i_cs_active_apb   (w_tgt_cs_active_apb),
    .i_target_apb      (w_target_apb),
    .i_word_bits_ok_apb(w_tgt_word_len_ok_apb),
    .i_head_valid      (w_tgt_head_valid_cfg),
    .i_head_data       (w_tgt_head_data),
    .i_head_token      (w_tgt_head_token_cfg),
    .o_head_pop        (w_tgt_head_pop),
    .i_tx_data         (w_tgt_tx_data),
    .i_tx_empty        (w_tgt_tx_empty),
    .o_tx_pop          (w_tgt_tx_pop),
    .i_rx_full         (w_tgt_rx_full),
    .o_rx_data         (w_tgt_rx_push_data),
    .o_rx_push         (w_tgt_rx_push),
    .i_spi_io0_i       (i_spi_io_i[0]),
    .o_spi_io_o        (w_tgt_io_o),
    .o_spi_io_oe       (w_tgt_io_oe),
    .o_frame_done      (w_tgt_frame_done),
    .o_frame_cfg_err   (w_tgt_frame_cfg_err),
    .o_tx_err_tgl      (w_tgt_tx_err_tgl),
    .o_rx_full_err_tgl (w_tgt_rx_err_tgl),
    .o_rx_partial_err  (w_tgt_rx_partial_err)
  );

  // Select one role-specific output driver for the shared serial IO pad group.
  m_qspi_pin_mux u_pin_mux (
    .i_role_target (w_tgt_en_cfg),
    .i_ctrl_io_o   (w_ctrl_io_o),
    .i_ctrl_io_oe  (w_ctrl_io_oe),
    .i_tgt_io_o    (w_tgt_io_o),
    .i_tgt_io_oe   (w_tgt_io_oe),
    .o_spi_io_o    (o_spi_io_o),
    .o_spi_io_oe   (o_spi_io_oe)
  );

  // Capture indirect command fields in APB and exchange complete requests/responses with serial.
  m_qspi_indirect u_indirect (
    .i_clk_apb          (i_clk_apb),
    .i_rst_n_apb        (w_rst_n_apb),
    .i_cmd_start        (w_qspi_cmd_start),
    .i_ctrl_en          (w_qspi_ctrl_en),
    .i_ctrl_role        (w_qspi_ctrl_role),
    .i_tgt_cs_active    (w_tgt_cs_active_apb),
    .i_ctrl_cpol        (w_qspi_ctrl_cpol),
    .i_ctrl_cpha        (w_qspi_ctrl_cpha),
    .i_ctrl_lsb_first   (w_qspi_ctrl_lsb_first),
    .i_ctrl_divisor     (w_qspi_clkdiv_divisor),
    .i_cs_setup         (w_cs_cfg_cs_setup),
    .i_cs_hold          (w_cs_cfg_cs_hold),
    .i_cs_high          (w_cs_cfg_cs_high),
    .i_cs_sel           (w_cs_cfg_cs_sel),
    .i_frame_word_len_m1(w_qspi_frame_word_len_m1),
    .i_rx_delay         (w_io_cfg_rx_delay),
    .i_cmd_format       (w_qspi_cmd_format),
    .i_cmd_opcode       (w_qspi_cmd_opcode),
    .i_cmd_addr         (w_qspi_addr_addr),
    .i_cmd_addr_bytes   (w_qspi_cmd_addr_bytes),
    .i_cmd_dummy_cycles (w_qspi_cmd_dummy_cyc),
    .i_cmd_rd           (w_qspi_cmd_rd),
    .i_cmd_no_opcode    (w_qspi_cmd_no_opcode),
    .i_cmd_duplex       (w_qspi_cmd_duplex),
    .i_cmd_sclk_wait    (w_io_cfg_sclk_wait),
    .i_cmd_byte_count   (w_qspi_len_byte_count),
    .o_cmd_start_hw_we  (w_ind_cmd_start_hw_we),
    .o_cmd_start_hw_data(w_ind_cmd_start_hw_data),
    .o_busy             (w_ind_busy_apb),
    .o_done_event       (w_ind_done_event_apb),
    .o_err_event        (w_ind_err_event_apb),
    .o_cmd_src_valid    (w_ind_cmd_valid_apb),
    .i_cmd_src_ready    (w_ind_cmd_ready_apb),
    .o_cmd_src_data     (w_ind_cmd_data_apb),
    .i_clk_serial       (i_clk_serial),
    .i_rst_n_serial     (w_rst_n_serial),
    .i_serial_cmd_done  (w_arb_done_ind),
    .i_serial_cmd_err   (w_arb_err_ind),
    .i_serial_cmd_flush (w_arb_flush_ind),
    .o_rsp_src_valid    (w_ind_rsp_valid_serial),
    .i_rsp_src_ready    (w_ind_rsp_ready_serial),
    .o_rsp_src_data     (w_ind_rsp_data_serial),
    .i_rsp_dst_valid    (w_ind_rsp_valid_apb),
    .i_rsp_dst_data     (w_ind_rsp_data_apb),
    .o_rsp_dst_ready    (w_ind_rsp_ready_apb)
  );

  // Translate AXI XIP traffic to one flash-read command and collect AXI response metadata.
  m_qspi_axi_xip #(
    .PARA_AXI_ADDR_W    (PARA_AXI_ADDR_W),
    .PARA_AXI_DATA_W    (PARA_AXI_DATA_W),
    .PARA_AXI_ID_W      (PARA_AXI_ID_W),
    .PARA_AXI_MAX_BURST (PARA_AXI_MAX_BURST),
    .PARA_XIP_BASE_ADDR (PARA_XIP_BASE_ADDR),
    .PARA_XIP_SIZE_BYTES(PARA_XIP_SIZE_BYTES)
  ) u_axi_xip (
    .i_clk_axi          (i_clk_axi),
    .i_rst_n_axi        (w_rst_n_axi),
    .i_axi_awaddr       (i_axi_awaddr),
    .i_axi_awid         (i_axi_awid),
    .i_axi_awlen        (i_axi_awlen),
    .i_axi_awsize       (i_axi_awsize),
    .i_axi_awburst      (i_axi_awburst),
    .i_axi_awlock       (i_axi_awlock),
    .i_axi_awcache      (i_axi_awcache),
    .i_axi_awprot       (i_axi_awprot),
    .i_axi_awqos        (i_axi_awqos),
    .i_axi_awregion     (i_axi_awregion),
    .i_axi_awvalid      (i_axi_awvalid),
    .o_axi_awready      (o_axi_awready),
    .i_axi_wdata        (i_axi_wdata),
    .i_axi_wstrb        (i_axi_wstrb),
    .i_axi_wlast        (i_axi_wlast),
    .i_axi_wvalid       (i_axi_wvalid),
    .o_axi_wready       (o_axi_wready),
    .o_axi_bid          (o_axi_bid),
    .o_axi_bresp        (o_axi_bresp),
    .o_axi_bvalid       (o_axi_bvalid),
    .i_axi_bready       (i_axi_bready),
    .i_axi_araddr       (i_axi_araddr),
    .i_axi_arid         (i_axi_arid),
    .i_axi_arlen        (i_axi_arlen),
    .i_axi_arsize       (i_axi_arsize),
    .i_axi_arburst      (i_axi_arburst),
    .i_axi_arlock       (i_axi_arlock),
    .i_axi_arcache      (i_axi_arcache),
    .i_axi_arprot       (i_axi_arprot),
    .i_axi_arqos        (i_axi_arqos),
    .i_axi_arregion     (i_axi_arregion),
    .i_axi_arvalid      (i_axi_arvalid),
    .o_axi_arready      (o_axi_arready),
    .o_axi_rid          (o_axi_rid),
    .o_axi_rdata        (o_axi_rdata),
    .o_axi_rresp        (o_axi_rresp),
    .o_axi_rlast        (o_axi_rlast),
    .o_axi_rvalid       (o_axi_rvalid),
    .i_axi_rready       (i_axi_rready),
    .i_xip_en           (w_cfg_axi_bus[34]),
    .i_ctrl_en          (w_cfg_axi_bus[83]),
    .i_ctrl_role        (w_cfg_axi_bus[82]),
    .i_tgt_cs_active    (w_tgt_cs_active_axi),
    .i_ctrl_cpol        (w_cfg_axi_bus[81]),
    .i_ctrl_cpha        (w_cfg_axi_bus[80]),
    .i_ctrl_lsb_first   (w_cfg_axi_bus[79]),
    .i_ctrl_divisor     (w_cfg_axi_bus[78:63]),
    .i_cs_setup         (w_cfg_axi_bus[62:55]),
    .i_cs_hold          (w_cfg_axi_bus[54:47]),
    .i_cs_high          (w_cfg_axi_bus[46:39]),
    .i_cs_sel           (w_cfg_axi_bus[38:35]),
    .i_rx_delay         (w_cfg_axi_bus[87:84]),
    .i_xip_cfg_format   (w_cfg_axi_bus[33:31]),
    .i_xip_cfg_addr_bytes(w_cfg_axi_bus[30:29]),
    .i_xip_cfg_dummy_cyc(w_cfg_axi_bus[28:21]),
    .i_xip_cfg_opcode   (w_cfg_axi_bus[20:13]),
    .i_xip_mode_count   (w_cfg_axi_bus[12:8]),
    .i_xip_mode_value   (w_cfg_axi_bus[7:0]),
    .o_xip_req_valid    (w_xip_req_valid_axi),
    .i_xip_req_ready    (w_xip_req_ready_axi),
    .o_xip_req_len      (w_xip_req_len_axi),
    .o_xip_req_size     (w_xip_req_size_axi),
    .o_xip_req_cmd_data (w_xip_req_cmd_axi),
    .o_xip_rsp_lane     (w_xip_rsp_lane_axi),
    .o_xip_rsp_len      (w_xip_rsp_len_axi),
    .o_xip_rsp_size     (w_xip_rsp_size_axi),
    .o_xip_rsp_active   (w_xip_rsp_active_axi),
    .i_xip_rsp_valid    (w_xip_rsp_valid_axi),
    .o_xip_rsp_ready    (w_xip_rsp_ready_axi),
    .i_xip_rsp_data     (w_xip_rsp_data_axi),
    .i_xip_rsp_resp     (w_xip_rsp_resp_axi),
    .i_xip_rsp_last     (w_xip_rsp_last_axi)
  );

  // Pack serial bytes into AXI-sized beats, retaining response fields during R backpressure.
  m_qspi_xip_rsp_pack #(
    .PARA_AXI_DATA_W(PARA_AXI_DATA_W)
  ) u_xip_rsp_pack (
    .i_clk_axi       (i_clk_axi),
    .i_rst_n_axi     (w_rst_n_axi),
    .i_burst_active  (w_xip_rsp_active_axi),
    .i_burst_lane    (w_xip_rsp_lane_axi),
    .i_burst_len     (w_xip_rsp_len_axi),
    .i_burst_size    (w_xip_rsp_size_axi),
    .i_fifo_data     (w_xip_rsp_fifo_data_axi),
    .i_fifo_empty    (w_xip_rsp_empty_axi),
    .o_fifo_pop      (w_xip_rsp_fifo_pop_axi),
    .o_rsp_valid     (w_xip_rsp_valid_axi),
    .i_rsp_ready     (w_xip_rsp_ready_axi),
    .o_rsp_data      (w_xip_rsp_data_axi),
    .o_rsp_resp      (w_xip_rsp_resp_axi),
    .o_rsp_last      (w_xip_rsp_last_axi)
  );

  // Cross indirect and XIP command bundles plus the XIP return stream between clock domains.
  m_qspi_cdc #(
    .PARA_FIFO_DEPTH(PARA_FIFO_DEPTH)
  ) u_cdc (
    .i_clk_apb             (i_clk_apb),
    .i_rst_n_apb           (w_rst_n_apb),
    .i_clk_axi             (i_clk_axi),
    .i_rst_n_axi           (w_rst_n_axi),
    .i_clk_serial          (i_clk_serial),
    .i_rst_n_serial        (w_rst_n_serial),
    .i_ind_cmd_valid_apb   (w_ind_mbx_valid_apb),
    .o_ind_cmd_ready_apb   (w_ind_mbx_ready_apb),
    .i_ind_cmd_data_apb    (w_ind_cmd_data_apb),
    .o_ind_cmd_valid_serial(w_ind_cmd_valid_serial),
    .i_ind_cmd_ready_serial(w_ind_cmd_ready_serial),
    .o_ind_cmd_data_serial (w_ind_cmd_data_serial),
    .i_ind_rsp_valid_serial(w_ind_rsp_valid_serial),
    .o_ind_rsp_ready_serial(w_ind_rsp_ready_serial),
    .i_ind_rsp_data_serial (w_ind_rsp_data_serial),
    .o_ind_rsp_valid_apb   (w_ind_rsp_valid_apb),
    .i_ind_rsp_ready_apb   (w_ind_rsp_ready_apb),
    .o_ind_rsp_data_apb    (w_ind_rsp_data_apb),
    .i_xip_req_valid_axi   (w_xip_req_valid_axi),
    .o_xip_req_ready_axi   (w_xip_req_ready_axi),
    .i_xip_req_data_axi    (w_xip_req_bundle_axi),
    .o_xip_req_valid_serial(w_xip_req_valid_serial),
    .i_xip_req_ready_serial(w_xip_req_ready_serial),
    .o_xip_req_data_serial (w_xip_req_bundle_serial),
    .i_xip_rsp_push_serial (w_xip_rsp_push_serial),
    .i_xip_rsp_data_serial (w_xip_rsp_data_serial),
    .o_xip_rsp_full_serial (w_xip_rsp_full_serial),
    .o_xip_rsp_afull_serial(w_xip_rsp_afull_serial),
    .o_xip_rsp_low_serial  (w_xip_rsp_low_serial),
    .i_xip_rsp_pop_axi     (w_xip_rsp_fifo_pop_axi),
    .o_xip_rsp_data_axi    (w_xip_rsp_fifo_data_axi),
    .o_xip_rsp_empty_axi   (w_xip_rsp_empty_axi)
  );

  // Convert accepted AXI burst metadata into one controller-domain XIP command.
  m_qspi_xip_serial u_xip_serial (
    .i_clk_serial       (i_clk_serial),
    .i_rst_n_serial     (w_rst_n_serial),
    .i_req_valid        (w_xip_req_valid_serial),
    .o_req_ready        (w_xip_req_ready_serial),
    .i_req_data         (w_xip_req_bundle_serial),
    .o_xip_cmd_valid    (w_arb_xip_valid),
    .i_xip_cmd_ready    (w_arb_xip_ready),
    .o_xip_cmd_data     (w_arb_xip_data),
    .i_xip_cmd_done     (w_arb_done_xip),
    .i_xip_cmd_err      (w_arb_err_xip),
    .i_engine_rx_push   (w_eng_rx_push),
    .i_engine_rx_data   (w_eng_rx_data),
    .i_rsp_fifo_full    (w_xip_rsp_full_serial),
    .i_rsp_fifo_afull   (w_xip_rsp_afull_serial),
    .i_rsp_fifo_low     (w_xip_rsp_low_serial),
    .o_engine_rx_low    (w_xip_engine_rx_low),
    .o_rsp_fifo_push    (w_xip_rsp_push_serial),
    .o_rsp_fifo_data    (w_xip_rsp_data_serial)
  );

  // Give the controller engine exclusive ownership to XIP or indirect work, never target mode.
  m_qspi_arbiter #(
    .PARA_CMD_DATA_W (LPARA_CMD_DATA_W)
  ) u_arb (
    .i_clk_serial      (i_clk_serial),
    .i_rst_n_serial    (w_rst_n_serial),
    .i_ctrl_en         (w_ctrl_en_serial),
    .i_target_role     (w_ctrl_role_serial),
    .i_xip_valid       (w_arb_xip_valid),
    .o_xip_ready       (w_arb_xip_ready),
    .i_xip_data        ({{LPARA_CMD_PLAIN_W{1'b0}}, w_arb_xip_data}),
    .i_indirect_valid  (w_ind_cmd_valid_serial),
    .o_indirect_ready  (w_ind_cmd_ready_serial),
    .i_indirect_data   (w_ind_cmd_data_serial),
    .o_cmd_valid       (w_arb_cmd_valid),
    .i_cmd_ready       (w_arb_cmd_ready),
    .i_cmd_done        (w_eng_done),
    .i_cmd_err         (w_eng_err),
    .o_cmd_owner_xip   (w_arb_owner_xip),
    .o_cmd_data        (w_arb_cmd_data),
    .o_busy            (w_arb_busy),
    .o_done_xip        (w_arb_done_xip),
    .o_done_indirect   (w_arb_done_ind),
    .o_err_xip         (w_arb_err_xip),
    .o_err_indirect    (w_arb_err_ind),
    .o_flush_indirect  (w_arb_flush_ind)
  );

  // Return engine results to the owner of the command, XIP or indirect.
  m_qspi_eng_route u_eng_route (
    .i_clk_serial   (i_clk_serial),
    .i_rst_n_serial (w_rst_n_serial),
    .i_owner_xip    (w_arb_owner_xip),
    .i_eng_rx_push  (w_eng_rx_push),
    .i_ctrl_rx_full (w_ctrl_rx_full),
    .i_xip_rx_low   (w_xip_engine_rx_low),
    .o_eng_rx_full  (w_eng_rx_full),
    .o_eng_rx_low   (w_eng_rx_low),
    .o_ctrl_rx_push (w_ctrl_rx_push),
    .i_eng_fl_err   (w_eng_fl_err),
    .i_eng_rx_err   (w_eng_rx_err),
    .i_eng_tx_err   (w_eng_tx_err),
    .o_eng_err      (w_eng_err),
    .o_ctrl_event   (w_ctrl_event_src),
    .i_eng_busy     (w_eng_busy),
    .i_arb_busy     (w_arb_busy),
    .o_ctrl_busy    (w_ctrl_busy_serial)
  );

  // Decode the selected command bundle according to the fixed 143-bit command contract.
  assign w_cmd_sclk_wait    = w_arb_cmd_data[142];
  assign w_cmd_duplex       = w_arb_cmd_data[141];
  assign w_cmd_no_opcode    = w_arb_cmd_data[140];
  assign w_cmd_rx_delay     = w_arb_cmd_data[139:136];
  assign w_cmd_word_len_m1  = w_arb_cmd_data[135:130];
  assign w_cmd_format       = w_arb_cmd_data[129:127];
  assign w_cmd_cpol         = w_arb_cmd_data[126];
  assign w_cmd_cpha         = w_arb_cmd_data[125];
  assign w_cmd_lsb_first    = w_arb_cmd_data[124];
  assign w_cmd_divisor      = w_arb_cmd_data[123:108];
  assign w_cmd_cs_setup     = w_arb_cmd_data[107:100];
  assign w_cmd_cs_hold      = w_arb_cmd_data[99:92];
  assign w_cmd_cs_high      = w_arb_cmd_data[91:84];
  assign w_cmd_cs_sel       = w_arb_cmd_data[83:80];
  assign w_cmd_opcode       = w_arb_cmd_data[79:72];
  assign w_cmd_addr         = w_arb_cmd_data[71:40];
  assign w_cmd_addr_bytes   = w_arb_cmd_data[39:38];
  assign w_cmd_mode_value   = w_arb_cmd_data[37:30];
  assign w_cmd_mode_count   = w_arb_cmd_data[29:25];
  assign w_cmd_dummy_cycles = w_arb_cmd_data[24:17];
  assign w_cmd_rd         = w_arb_cmd_data[16];
  assign w_cmd_byte_count   = w_arb_cmd_data[15:0];

  // Execute controller commands from the round-robin arbiter and return FIFO/error events.
  m_qspi_controller_engine #(
    .PARA_NUM_CS(PARA_NUM_CS)
  ) u_controller_engine (
    .i_clk_serial       (i_clk_serial),
    .i_rst_n_serial     (w_rst_n_serial),
    .i_en               (w_ctrl_en_serial),
    .i_target_role      (w_ctrl_role_serial),
    .i_idle_cpol        (w_ctrl_cpol_serial),
    .i_cmd_valid        (w_arb_cmd_valid),
    .o_cmd_ready        (w_arb_cmd_ready),
    .i_cmd_format       (w_cmd_format),
    .i_cpol             (w_cmd_cpol),
    .i_cpha             (w_cmd_cpha),
    .i_lsb_first        (w_cmd_lsb_first),
    .i_clk_divisor      (w_cmd_divisor),
    .i_cs_setup         (w_cmd_cs_setup),
    .i_cs_hold          (w_cmd_cs_hold),
    .i_cs_high          (w_cmd_cs_high),
    .i_cs_sel           (w_cmd_cs_sel),
    .i_rx_delay         (w_cmd_rx_delay),
    .i_cmd_opcode       (w_cmd_opcode),
    .i_cmd_addr         (w_cmd_addr),
    .i_cmd_addr_bytes   (w_cmd_addr_bytes),
    .i_cmd_mode_value   (w_cmd_mode_value),
    .i_cmd_mode_count   (w_cmd_mode_count),
    .i_cmd_dummy_cycles (w_cmd_dummy_cycles),
    .i_cmd_rd           (w_cmd_rd),
    .i_cmd_no_opcode    (w_cmd_no_opcode),
    .i_cmd_duplex       (w_cmd_duplex),
    .i_cmd_sclk_wait    (w_cmd_sclk_wait),
    .i_cmd_word_len_m1  (w_cmd_word_len_m1),
    .i_cmd_byte_count   (w_cmd_byte_count),
    .i_tx_data          (w_ctrl_tx_data),
    .i_tx_empty         (w_ctrl_tx_empty),
    .o_tx_pop           (w_ctrl_tx_pop),
    .i_rx_full          (w_eng_rx_full),
    .i_rx_low           (w_eng_rx_low),
    .i_rx_wait_low      ({w_ctrl_rx_wr_low, w_ctrl_rx_wr_thr}),
    .o_rx_data          (w_eng_rx_data),
    .o_rx_push          (w_eng_rx_push),
    .i_spi_io_i         (i_spi_io_i),
    .o_clk_spi_ctrl     (o_clk_spi_ctrl),
    .o_spi_cs_ctrl_n    (o_spi_cs_ctrl_n),
    .o_spi_io_o         (w_ctrl_io_o),
    .o_spi_io_oe        (w_ctrl_io_oe),
    .o_busy             (w_eng_busy),
    .o_done             (w_eng_done),
    .o_fl_err           (w_eng_fl_err),
    .o_tx_err           (w_eng_tx_err),
    .o_rx_err           (w_eng_rx_err)
  );

endmodule

