/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-31
 * Description  : Lockstep copy of the APB domain (SM-10B): access decode, indirect commands, status
 *                and interrupts, FIFO levels and DMA requests, all in i_clk_apb. The generated
 *                registers, the mailboxes, the FIFOs and all synchronizers stay outside.
 */
`timescale 1ns/1ps

module m_qspi_dcls_apb #(
  // Parameter Description: width of a FIFO pointer, one bit more than the FIFO address.
  // Parameter values: 2 through 16; default is 5.
  // Parameter unit: bit
  parameter logic [31:0] PARA_PTR_W = 32'd5,
  localparam logic [31:0] LPARA_DATA_W = 32'd32,
  localparam logic [31:0] LPARA_IN_W = 32'd332 + 32'd8 * PARA_PTR_W,
  localparam logic [31:0] LPARA_OUT_W = 32'd332,
  localparam logic [31:0] LPARA_CMP_W = LPARA_OUT_W + LPARA_DATA_W
) (
  // Clock and reset of the region; no other clock enters
  input  wire                    i_clk_apb,
  input  wire                    i_rst_n_apb,

  // Scan test controls
  input  wire                    i_scan_mode,
  input  wire                    i_rst_n_scan,

  // Inputs of the region and outputs of the main logic, packed as listed below
  input  wire  [LPARA_IN_W-1:0]  i_in,
  input  wire  [LPARA_OUT_W-1:0] i_main_out,

  // Read data of the main logic, and the signals that tell when it is defined
  input  wire  [31:0]            i_main_prdata,
  input  wire  [1:0]             i_main_window,
  input  wire                    i_main_rx_empty,

  // Self-test and result
  input  wire                    i_inject,
  output logic                   o_alarm,
  output logic                   o_fatal
);

  // Delayed inputs of the copy.
  logic w_i_psel;
  logic w_i_penable;
  logic w_i_pwrite;
  logic [15:0] w_i_paddr;
  logic [31:0] w_i_pwdata;
  logic [3:0] w_i_pstrb;
  logic [2:0] w_i_pprot;
  logic w_i_csr_pready;
  logic [31:0] w_i_csr_prdata;
  logic w_i_csr_pslverr;
  logic w_i_tx_full;
  logic w_i_rx_empty;
  logic [31:0] w_i_rx_data;
  logic w_i_rx_bad;
  logic w_i_role;
  logic w_i_tgt_cs;
  logic w_i_head_full;
  logic w_i_start;
  logic w_i_ind_en;
  logic w_i_cpol;
  logic w_i_cpha;
  logic w_i_lsb_first;
  logic [15:0] w_i_divisor;
  logic [7:0] w_i_cs_setup;
  logic [7:0] w_i_cs_hold;
  logic [7:0] w_i_cs_high;
  logic [3:0] w_i_cs_sel;
  logic [5:0] w_i_word_len_m1;
  logic [3:0] w_i_rx_delay;
  logic [2:0] w_i_format;
  logic [7:0] w_i_opcode;
  logic [31:0] w_i_addr;
  logic [1:0] w_i_addr_bytes;
  logic [7:0] w_i_dummy;
  logic w_i_rd;
  logic w_i_no_opcode;
  logic w_i_duplex;
  logic w_i_sclk_wait;
  logic [15:0] w_i_byte_count;
  logic w_i_cmd_ready;
  logic w_i_rsp_valid;
  logic [1:0] w_i_rsp_data;
  logic w_i_abort;
  logic w_i_ctrl_busy;
  logic w_i_target_en;
  logic w_i_xip_active;
  logic [2:0] w_i_ctrl_event;
  logic w_i_capture_err;
  logic w_i_veto_event;
  logic w_i_tgt_done;
  logic w_i_tgt_cfg_err;
  logic w_i_tgt_partial;
  logic [1:0] w_i_tgt_err_tgl;
  logic [3:0] w_i_irq_raw;
  logic [3:0] w_i_irq_en;
  logic [3:0] w_i_irq_inj;
  logic [1:0] w_i_lvl_en;
  logic [1:0] w_i_lvl_inj;
  logic [PARA_PTR_W-1:0] w_i_ctrl_tx_wr;
  logic [PARA_PTR_W-1:0] w_i_ctrl_tx_rd;
  logic [PARA_PTR_W-1:0] w_i_ctrl_rx_wr;
  logic [PARA_PTR_W-1:0] w_i_ctrl_rx_rd;
  logic [PARA_PTR_W-1:0] w_i_tgt_tx_wr;
  logic [PARA_PTR_W-1:0] w_i_tgt_tx_rd;
  logic [PARA_PTR_W-1:0] w_i_tgt_rx_wr;
  logic [PARA_PTR_W-1:0] w_i_tgt_rx_rd;
  logic [15:0] w_i_tx_thr;
  logic [15:0] w_i_rx_thr;
  logic w_i_dma_tx_en;
  logic w_i_dma_rx_en;
  logic w_i_dma_tx_ack;
  logic w_i_dma_rx_ack;

  // Outputs of the copy.
  logic w_o_csr_psel;
  logic w_o_csr_penable;
  logic w_o_csr_pwrite;
  logic [15:0] w_o_csr_paddr;
  logic [31:0] w_o_csr_pwdata;
  logic [3:0] w_o_csr_pstrb;
  logic [2:0] w_o_csr_pprot;
  logic w_o_tx_push;
  logic [31:0] w_o_tx_data;
  logic w_o_rx_pop;
  logic w_o_head_push;
  logic [31:0] w_o_head_data;
  logic w_o_role_veto;
  logic w_o_pready;
  logic [31:0] w_o_prdata_ok;
  logic w_o_pslverr;
  logic w_o_start_we;
  logic w_o_start_data;
  logic w_o_ind_busy;
  logic w_o_ind_done;
  logic w_o_ind_err;
  logic w_o_cmd_valid;
  logic [142:0] w_o_cmd_data;
  logic w_o_rsp_ready;
  logic [3:0] w_o_irq_set;
  logic [3:0] w_o_irq_sts;
  logic [1:0] w_o_lvl_raw;
  logic [1:0] w_o_lvl_sts;
  logic w_o_sts_busy;
  logic w_o_role_lock;
  logic [2:0] w_o_err_code;
  logic w_o_int;
  logic [15:0] w_o_tx_lvl;
  logic [15:0] w_o_rx_lvl;
  logic w_o_tx_cond;
  logic w_o_rx_cond;
  logic w_o_dma_tx_req;
  logic w_o_dma_rx_req;

  logic [LPARA_IN_W-1:0] w_in_dly;
  logic [LPARA_CMP_W-1:0] w_copy_out;
  logic [LPARA_CMP_W-1:0] w_main_cmp;
  logic [31:0] w_main_prdata_ok;
  logic w_main_skip;
  logic w_copy_skip;
  logic w_rst_n_copy;
  logic [LPARA_DATA_W-1:0] w_prdata;

  // Unpack the inputs and pack the outputs in the order used by the top module.
  assign {
    w_i_psel, w_i_penable, w_i_pwrite, w_i_paddr, w_i_pwdata, w_i_pstrb, w_i_pprot,
    w_i_csr_pready, w_i_csr_prdata, w_i_csr_pslverr, w_i_tx_full, w_i_rx_empty, w_i_rx_data,
    w_i_rx_bad, w_i_role, w_i_tgt_cs, w_i_head_full, w_i_start, w_i_ind_en, w_i_cpol, w_i_cpha,
    w_i_lsb_first, w_i_divisor, w_i_cs_setup, w_i_cs_hold, w_i_cs_high, w_i_cs_sel,
    w_i_word_len_m1, w_i_rx_delay, w_i_format, w_i_opcode, w_i_addr, w_i_addr_bytes, w_i_dummy,
    w_i_rd, w_i_no_opcode, w_i_duplex, w_i_sclk_wait, w_i_byte_count, w_i_cmd_ready,
    w_i_rsp_valid, w_i_rsp_data, w_i_abort, w_i_ctrl_busy, w_i_target_en, w_i_xip_active,
    w_i_ctrl_event, w_i_capture_err, w_i_veto_event, w_i_tgt_done, w_i_tgt_cfg_err,
    w_i_tgt_partial, w_i_tgt_err_tgl, w_i_irq_raw, w_i_irq_en, w_i_irq_inj, w_i_lvl_en,
    w_i_lvl_inj, w_i_ctrl_tx_wr, w_i_ctrl_tx_rd, w_i_ctrl_rx_wr, w_i_ctrl_rx_rd, w_i_tgt_tx_wr,
    w_i_tgt_tx_rd, w_i_tgt_rx_wr, w_i_tgt_rx_rd, w_i_tx_thr, w_i_rx_thr, w_i_dma_tx_en,
    w_i_dma_rx_en, w_i_dma_tx_ack, w_i_dma_rx_ack
  } = w_in_dly;
  // Outputs of the copy, in the same order as the main outputs.
  assign w_copy_out = {
    w_o_prdata_ok,
    w_o_csr_psel, w_o_csr_penable, w_o_csr_pwrite, w_o_csr_paddr, w_o_csr_pwdata, w_o_csr_pstrb,
    w_o_csr_pprot, w_o_tx_push, w_o_tx_data, w_o_rx_pop, w_o_head_push, w_o_head_data,
    w_o_role_veto, w_o_pready, w_o_pslverr, w_o_start_we, w_o_start_data,
    w_o_ind_busy, w_o_ind_done, w_o_ind_err, w_o_cmd_valid, w_o_cmd_data, w_o_rsp_ready,
    w_o_irq_set, w_o_irq_sts, w_o_lvl_raw, w_o_lvl_sts, w_o_sts_busy, w_o_role_lock, w_o_err_code,
    w_o_int, w_o_tx_lvl, w_o_rx_lvl, w_o_tx_cond, w_o_rx_cond, w_o_dma_tx_req, w_o_dma_rx_req
  };

  m_qspi_dcls_cmp #(
    .PARA_IN_W  (LPARA_IN_W),
    .PARA_OUT_W (LPARA_CMP_W)
  ) u_dcls_cmp (
    .i_clk_dom    (i_clk_apb),
    .i_rst_n_dom  (i_rst_n_apb),
    .i_scan_mode  (i_scan_mode),
    .i_rst_n_scan (i_rst_n_scan),
    .i_inject     (i_inject),
    .i_in         (i_in),
    .o_in_dly     (w_in_dly),
    .o_rst_n_copy (w_rst_n_copy),
    .i_main_out   (w_main_cmp),
    .i_copy_out   (w_copy_out),
    .o_alarm      (o_alarm),
    .o_fatal      (o_fatal)
  );

  // An empty RX FIFO has no defined output word, so the read data of the FIFO windows is not
  // compared while it is empty. Address bit 12 selects the windows. Bit 3 is set only for the
  // target head window, whose data is always defined. i_main_window has these two bits of the main
  // logic, and both sides have the same mask.
  assign w_main_skip = i_main_rx_empty & i_main_window[1] & ~i_main_window[0];
  assign w_copy_skip = w_i_rx_empty & w_i_paddr[12] & ~w_i_paddr[3];
  assign w_main_prdata_ok = i_main_prdata & {LPARA_DATA_W{~w_main_skip}};
  assign w_o_prdata_ok = w_prdata & {LPARA_DATA_W{~w_copy_skip}};
  // Compare vector of the main logic, in the order of the copy.
  assign w_main_cmp = {w_main_prdata_ok, i_main_out};

  // The copies use the results of each other and not of the main blocks, so a fault of a main block
  // cannot reach its own copy through a neighbor.
  m_qspi_apb_decode u_apb_decode (
    .i_clk_apb          (i_clk_apb),
    .i_rst_n_apb        (w_rst_n_copy),
    .i_apb_psel         (w_i_psel),
    .i_apb_penable      (w_i_penable),
    .i_apb_pwrite       (w_i_pwrite),
    .i_apb_paddr        (w_i_paddr),
    .i_apb_pwdata       (w_i_pwdata),
    .i_apb_pstrb        (w_i_pstrb),
    .i_apb_pprot        (w_i_pprot),
    .o_csr_psel         (w_o_csr_psel),
    .o_csr_penable      (w_o_csr_penable),
    .o_csr_pwrite       (w_o_csr_pwrite),
    .o_csr_paddr        (w_o_csr_paddr),
    .o_csr_pwdata       (w_o_csr_pwdata),
    .o_csr_pstrb        (w_o_csr_pstrb),
    .o_csr_pprot        (w_o_csr_pprot),
    .i_csr_pready       (w_i_csr_pready),
    .i_csr_prdata       (w_i_csr_prdata),
    .i_csr_pslverr      (w_i_csr_pslverr),
    .i_tx_full          (w_i_tx_full),
    .i_rx_empty         (w_i_rx_empty),
    .i_rx_data          (w_i_rx_data),
    .i_rx_bad           (w_i_rx_bad),
    .i_role_target      (w_i_role),
    .i_tgt_cs_active    (w_i_tgt_cs),
    .i_tgt_tx_head_full (w_i_head_full),
    .i_role_lock        (w_o_role_lock),
    .o_tx_push          (w_o_tx_push),
    .o_tx_data          (w_o_tx_data),
    .o_rx_pop           (w_o_rx_pop),
    .o_tgt_tx_head_push (w_o_head_push),
    .o_tgt_tx_head_data (w_o_head_data),
    .o_role_veto        (w_o_role_veto),
    .o_apb_pready       (w_o_pready),
    .o_apb_prdata       (w_prdata),
    .o_apb_pslverr      (w_o_pslverr)
  );

  m_qspi_indirect u_indirect (
    .i_clk_apb           (i_clk_apb),
    .i_rst_n_apb         (w_rst_n_copy),
    .i_abort             (w_i_abort),
    .i_cmd_start         (w_i_start),
    .i_ctrl_en           (w_i_ind_en),
    .i_ctrl_role         (w_i_role),
    .i_tgt_cs_active     (w_i_tgt_cs),
    .i_ctrl_cpol         (w_i_cpol),
    .i_ctrl_cpha         (w_i_cpha),
    .i_ctrl_lsb_first    (w_i_lsb_first),
    .i_ctrl_divisor      (w_i_divisor),
    .i_cs_setup          (w_i_cs_setup),
    .i_cs_hold           (w_i_cs_hold),
    .i_cs_high           (w_i_cs_high),
    .i_cs_sel            (w_i_cs_sel),
    .i_frame_word_len_m1 (w_i_word_len_m1),
    .i_rx_delay          (w_i_rx_delay),
    .i_cmd_format        (w_i_format),
    .i_cmd_opcode        (w_i_opcode),
    .i_cmd_addr          (w_i_addr),
    .i_cmd_addr_bytes    (w_i_addr_bytes),
    .i_cmd_dummy_cycles  (w_i_dummy),
    .i_cmd_rd            (w_i_rd),
    .i_cmd_no_opcode     (w_i_no_opcode),
    .i_cmd_duplex        (w_i_duplex),
    .i_cmd_sclk_wait     (w_i_sclk_wait),
    .i_cmd_byte_count    (w_i_byte_count),
    .o_cmd_start_hw_we   (w_o_start_we),
    .o_cmd_start_hw_data (w_o_start_data),
    .o_busy              (w_o_ind_busy),
    .o_done_event        (w_o_ind_done),
    .o_err_event         (w_o_ind_err),
    .o_cmd_src_valid     (w_o_cmd_valid),
    .i_cmd_src_ready     (w_i_cmd_ready),
    .o_cmd_src_data      (w_o_cmd_data),
    .i_rsp_dst_valid     (w_i_rsp_valid),
    .i_rsp_dst_data      (w_i_rsp_data),
    .o_rsp_dst_ready     (w_o_rsp_ready)
  );

  m_qspi_sts_irq u_sts_irq (
    .i_clk_apb            (i_clk_apb),
    .i_rst_n_apb          (w_rst_n_copy),
    .i_ind_busy           (w_o_ind_busy),
    .i_ctrl_busy          (w_i_ctrl_busy),
    .i_target_en          (w_i_target_en),
    .i_tgt_cs_active      (w_i_tgt_cs),
    .i_xip_active         (w_i_xip_active),
    .i_abort              (w_i_abort),
    .i_ctrl_event         (w_i_ctrl_event),
    .i_capture_err        (w_i_capture_err),
    .i_ind_done           (w_o_ind_done),
    .i_ind_err            (w_o_ind_err),
    .i_role_veto          (w_i_veto_event),
    .i_tgt_frame_done     (w_i_tgt_done),
    .i_tgt_frame_cfg_err  (w_i_tgt_cfg_err),
    .i_tgt_rx_partial_err (w_i_tgt_partial),
    .i_tgt_err_tgl        (w_i_tgt_err_tgl),
    .i_irq_raw            (w_i_irq_raw),
    .i_irq_en             (w_i_irq_en),
    .i_irq_inj            (w_i_irq_inj),
    .o_irq_set            (w_o_irq_set),
    .o_irq_sts            (w_o_irq_sts),
    .i_lvl_cond           ({w_o_rx_cond, w_o_tx_cond}),
    .i_lvl_en             (w_i_lvl_en),
    .i_lvl_inj            (w_i_lvl_inj),
    .o_lvl_raw            (w_o_lvl_raw),
    .o_lvl_sts            (w_o_lvl_sts),
    .o_busy               (w_o_sts_busy),
    .o_role_lock          (w_o_role_lock),
    .o_err_code           (w_o_err_code),
    .o_int                (w_o_int)
  );

  m_qspi_fifo_level #(
    .PARA_PTR_W (PARA_PTR_W)
  ) u_fifo_level (
    .i_clk_apb         (i_clk_apb),
    .i_rst_n_apb       (w_rst_n_copy),
    .i_role_target     (w_i_role),
    .i_ctrl_tx_wr_gray (w_i_ctrl_tx_wr),
    .i_ctrl_tx_rd_gray (w_i_ctrl_tx_rd),
    .i_ctrl_rx_wr_gray (w_i_ctrl_rx_wr),
    .i_ctrl_rx_rd_gray (w_i_ctrl_rx_rd),
    .i_tgt_tx_wr_gray  (w_i_tgt_tx_wr),
    .i_tgt_tx_rd_gray  (w_i_tgt_tx_rd),
    .i_tgt_rx_wr_gray  (w_i_tgt_rx_wr),
    .i_tgt_rx_rd_gray  (w_i_tgt_rx_rd),
    .i_tx_thr          (w_i_tx_thr),
    .i_rx_thr          (w_i_rx_thr),
    .o_tx_lvl          (w_o_tx_lvl),
    .o_rx_lvl          (w_o_rx_lvl),
    .o_tx_cond         (w_o_tx_cond),
    .o_rx_cond         (w_o_rx_cond)
  );

  m_qspi_dma_req u_dma_tx_req (
    .i_clk_apb   (i_clk_apb),
    .i_rst_n_apb (w_rst_n_copy),
    .i_en        (w_i_dma_tx_en),
    .i_abort     (w_i_abort),
    .i_cond      (w_o_tx_cond),
    .o_dma_req   (w_o_dma_tx_req),
    .i_dma_ack   (w_i_dma_tx_ack)
  );

  m_qspi_dma_req u_dma_rx_req (
    .i_clk_apb   (i_clk_apb),
    .i_rst_n_apb (w_rst_n_copy),
    .i_en        (w_i_dma_rx_en),
    .i_abort     (w_i_abort),
    .i_cond      (w_o_rx_cond),
    .o_dma_req   (w_o_dma_rx_req),
    .i_dma_ack   (w_i_dma_rx_ack)
  );

endmodule
