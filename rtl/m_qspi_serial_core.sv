/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Serial domain of the controller role: XIP request, arbiter, command decode, timing
 *                engine, result routing and the serial side of the indirect command. It has one
 *                clock and holds no synchronizer, FIFO or pad sampler, so a second instance with
 *                delayed inputs can check it.
 */
`timescale 1ns/1ps

module m_qspi_serial_core #(
  // Parameter Description: number of active-low controller chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  // An indirect command is {sclk_wait, duplex, no_opcode} and then the fields it shares with an XIP
  // command. The XIP request adds {size, len} above the command.
  localparam logic [31:0] LPARA_CMD_PLAIN_W = 32'd3,
  localparam logic [31:0] LPARA_XIP_CMD_W = 32'd140,
  localparam logic [31:0] LPARA_CMD_DATA_W = LPARA_XIP_CMD_W + LPARA_CMD_PLAIN_W,
  localparam logic [31:0] LPARA_XIP_REQ_DATA_W = LPARA_XIP_CMD_W + 32'd11,
  localparam logic [31:0] LPARA_XIP_RSP_W = 32'd36,
  localparam logic [31:0] LPARA_CTRL_EVENT_W = 32'd3
) (
  // Controller clock and reset
  input  wire                             i_clk_serial,
  input  wire                             i_rst_n_serial,

  // Synchronized configuration, and the abort level that ends all serial activity until reset
  input  wire                             i_ctrl_en,
  input  wire                             i_target_role,
  input  wire                             i_idle_cpol,
  input  wire                             i_abort,

  // Command check: hold and result to the arbiter; the command, its owner and its start
  input  wire                             i_cmd_hold,
  input  wire                             i_cmd_bad,
  output logic [LPARA_CMD_DATA_W-1:0]     o_cmd_data,
  output logic                            o_cmd_owner_xip,
  output logic                            o_cmd_start,

  // XIP request mailbox and response FIFO
  input  wire                             i_xip_req_valid,
  output logic                            o_xip_req_ready,
  input  wire  [LPARA_XIP_REQ_DATA_W-1:0] i_xip_req_data,
  input  wire                             i_xip_rsp_full,
  input  wire                             i_xip_rsp_afull,
  input  wire  [1:0]                      i_xip_rsp_low,
  output logic                            o_xip_rsp_push,
  output logic [LPARA_XIP_RSP_W-1:0]      o_xip_rsp_data,

  // Indirect command and response mailboxes
  input  wire                             i_ind_cmd_valid,
  output logic                            o_ind_cmd_ready,
  input  wire  [LPARA_CMD_DATA_W-1:0]     i_ind_cmd_data,
  output logic                            o_ind_rsp_valid,
  input  wire                             i_ind_rsp_ready,
  output logic [1:0]                      o_ind_rsp_data,

  // Controller TX and RX FIFOs; o_rx_data is also the data of an XIP word
  input  wire  [31:0]                     i_tx_data,
  input  wire                             i_tx_empty,
  input  wire                             i_tx_bad,
  output logic                            o_tx_pop,
  input  wire                             i_rx_full,
  input  wire  [2:0]                      i_rx_wait_low,
  output logic                            o_rx_push,
  output logic [31:0]                     o_rx_data,

  // Receive sampler of the serial pads
  output logic                            o_smp_clr,
  output logic                            o_smp_en,
  output logic [2:0]                      o_smp_lanes,
  output logic                            o_smp_lsb_first,
  input  wire  [31:0]                     i_rx_acc,

  // Controller serial pads
  output logic                            o_clk_spi_ctrl,
  output logic [PARA_NUM_CS-1:0]          o_spi_cs_ctrl_n,
  output logic [3:0]                      o_spi_io_o,
  output logic [3:0]                      o_spi_io_oe,

  // Error events of indirect commands {fl_err, rx_err, tx_err} and activity
  output logic [LPARA_CTRL_EVENT_W-1:0]   o_ctrl_event,
  output logic                            o_ctrl_busy
);

  // Interconnect declarations: arbiter, engine and the fields of the selected command.
  logic w_eng_err;
  logic [31:0] w_eng_rx_data;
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
  logic w_eng_rx_full;
  logic [2:0] w_xip_engine_rx_low;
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

  // Convert accepted AXI burst metadata into one controller-domain XIP command.
  m_qspi_xip_serial u_xip_serial (
    .i_clk_serial       (i_clk_serial),
    .i_rst_n_serial     (i_rst_n_serial),
    .i_req_valid        (i_xip_req_valid),
    .o_req_ready        (o_xip_req_ready),
    .i_req_data         (i_xip_req_data),
    .o_xip_cmd_valid    (w_arb_xip_valid),
    .i_xip_cmd_ready    (w_arb_xip_ready),
    .o_xip_cmd_data     (w_arb_xip_data),
    .i_xip_cmd_done     (w_arb_done_xip),
    .i_xip_cmd_err      (w_arb_err_xip),
    .i_engine_rx_push   (w_eng_rx_push),
    .i_engine_rx_data   (w_eng_rx_data),
    .i_rsp_fifo_full    (i_xip_rsp_full),
    .i_rsp_fifo_afull   (i_xip_rsp_afull),
    .i_rsp_fifo_low     (i_xip_rsp_low),
    .o_engine_rx_low    (w_xip_engine_rx_low),
    .o_rsp_fifo_push    (o_xip_rsp_push),
    .o_rsp_fifo_data    (o_xip_rsp_data)
  );

  // Give the controller engine exclusive ownership to XIP or indirect work, never target mode.
  m_qspi_arbiter #(
    .PARA_CMD_DATA_W (LPARA_CMD_DATA_W)
  ) u_arb (
    .i_clk_serial      (i_clk_serial),
    .i_rst_n_serial    (i_rst_n_serial),
    .i_ctrl_en         (i_ctrl_en),
    .i_target_role     (i_target_role),
    .i_abort           (i_abort),
    .i_cmd_hold        (i_cmd_hold),
    .i_cmd_bad         (i_cmd_bad),
    .i_xip_valid       (w_arb_xip_valid),
    .o_xip_ready       (w_arb_xip_ready),
    .i_xip_data        ({{LPARA_CMD_PLAIN_W{1'b0}}, w_arb_xip_data}),
    .i_indirect_valid  (i_ind_cmd_valid),
    .o_indirect_ready  (o_ind_cmd_ready),
    .i_indirect_data   (i_ind_cmd_data),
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

  // The command check and the second sampler follow the running command.
  assign o_cmd_data      = w_arb_cmd_data;
  assign o_cmd_owner_xip = w_arb_owner_xip;
  assign o_cmd_start     = w_arb_cmd_valid & w_arb_cmd_ready;

  // Return engine results to the owner of the command, XIP or indirect.
  m_qspi_eng_route u_eng_route (
    .i_clk_serial   (i_clk_serial),
    .i_rst_n_serial (i_rst_n_serial),
    .i_owner_xip    (w_arb_owner_xip),
    .i_eng_rx_push  (w_eng_rx_push),
    .i_ctrl_rx_full (i_rx_full),
    .i_xip_rx_low   (w_xip_engine_rx_low),
    .o_eng_rx_full  (w_eng_rx_full),
    .o_eng_rx_low   (w_eng_rx_low),
    .o_ctrl_rx_push (o_rx_push),
    .i_eng_fl_err   (w_eng_fl_err),
    .i_eng_rx_err   (w_eng_rx_err),
    .i_eng_tx_err   (w_eng_tx_err),
    .o_eng_err      (w_eng_err),
    .o_ctrl_event   (o_ctrl_event),
    .i_eng_busy     (w_eng_busy),
    .i_arb_busy     (w_arb_busy),
    .o_ctrl_busy    (o_ctrl_busy)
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
    .i_rst_n_serial     (i_rst_n_serial),
    .i_en               (i_ctrl_en),
    .i_target_role      (i_target_role),
    .i_idle_cpol        (i_idle_cpol),
    .i_abort            (i_abort),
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
    .i_tx_data          (i_tx_data),
    .i_tx_empty         (i_tx_empty),
    .i_tx_bad           (i_tx_bad),
    .o_tx_pop           (o_tx_pop),
    .i_rx_full          (w_eng_rx_full),
    .i_rx_low           (w_eng_rx_low),
    .i_rx_wait_low      (i_rx_wait_low),
    .o_rx_data          (w_eng_rx_data),
    .o_rx_push          (w_eng_rx_push),
    .o_smp_clr          (o_smp_clr),
    .o_smp_en           (o_smp_en),
    .o_smp_lanes        (o_smp_lanes),
    .o_smp_lsb_first    (o_smp_lsb_first),
    .i_rx_acc           (i_rx_acc),
    .o_clk_spi_ctrl     (o_clk_spi_ctrl),
    .o_spi_cs_ctrl_n    (o_spi_cs_ctrl_n),
    .o_spi_io_o         (o_spi_io_o),
    .o_spi_io_oe        (o_spi_io_oe),
    .o_busy             (w_eng_busy),
    .o_done             (w_eng_done),
    .o_fl_err           (w_eng_fl_err),
    .o_tx_err           (w_eng_tx_err),
    .o_rx_err           (w_eng_rx_err)
  );

  // Received words go to the RX FIFO or, for an XIP burst, to the XIP response path.
  assign o_rx_data = w_eng_rx_data;

  // Hold the result of an indirect command for the response mailbox.
  m_qspi_indirect_rsp u_indirect_rsp (
    .i_clk_serial       (i_clk_serial),
    .i_rst_n_serial     (i_rst_n_serial),
    .i_serial_cmd_done  (w_arb_done_ind),
    .i_serial_cmd_err   (w_arb_err_ind),
    .i_serial_cmd_flush (w_arb_flush_ind),
    .o_rsp_src_valid    (o_ind_rsp_valid),
    .i_rsp_src_ready    (i_ind_rsp_ready),
    .o_rsp_src_data     (o_ind_rsp_data)
  );

endmodule
