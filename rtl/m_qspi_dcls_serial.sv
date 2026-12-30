/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Lockstep copy of the serial domain (SM-06): a second m_qspi_serial_core,
 *                all in i_clk_serial. The samplers, FIFOs and mailboxes stay outside, so no
 *                synchronizer and no other clock is in the region.
 */
`timescale 1ns/1ps

module m_qspi_dcls_serial #(
  // Parameter Description: number of chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  localparam logic [31:0] LPARA_CMD_W = 32'd143,
  localparam logic [31:0] LPARA_REQ_W = 32'd151,
  localparam logic [31:0] LPARA_IN_W = 32'd83 + LPARA_CMD_W + LPARA_REQ_W,
  localparam logic [31:0] LPARA_OUT_W = 32'd97 + PARA_NUM_CS
) (
  // Clock and reset of the region; no other clock enters
  input  wire                    i_clk_serial,
  input  wire                    i_rst_n_serial,

  // Scan test controls
  input  wire                    i_scan_mode,
  input  wire                    i_rst_n_scan,

  // Inputs of the region and outputs of the main logic, packed as listed below
  input  wire  [LPARA_IN_W-1:0]  i_in,
  input  wire  [LPARA_OUT_W-1:0] i_main_out,

  // Self-test and result
  input  wire                    i_inject,
  output logic                   o_alarm,
  output logic                   o_fatal
);

  // Delayed inputs of the copy.
  logic w_i_en;
  logic w_i_role;
  logic w_i_idle_cpol;
  logic w_i_abort;
  logic w_i_cmd_hold;
  logic w_i_cmd_bad;
  logic w_i_req_valid;
  logic [LPARA_REQ_W-1:0] w_i_req_data;
  logic w_i_rsp_full;
  logic w_i_rsp_afull;
  logic [1:0] w_i_rsp_low;
  logic w_i_ind_valid;
  logic [LPARA_CMD_W-1:0] w_i_ind_data;
  logic w_i_ind_rsp_ready;
  logic [31:0] w_i_tx_data;
  logic w_i_tx_empty;
  logic w_i_tx_bad;
  logic w_i_rx_full;
  logic [2:0] w_i_rx_wait_low;
  logic [31:0] w_i_rx_acc;

  // Outputs of the copy.
  logic w_o_req_ready;
  logic w_o_rsp_push;
  logic [35:0] w_o_rsp_data;
  logic w_o_ind_ready;
  logic w_o_ind_rsp_valid;
  logic [1:0] w_o_ind_rsp_data;
  logic w_o_tx_pop;
  logic w_o_rx_push;
  logic [31:0] w_o_rx_data;
  logic [5:0] w_o_smp_ctl;
  logic w_o_sclk;
  logic [PARA_NUM_CS-1:0] w_o_cs_n;
  logic [3:0] w_o_io_o;
  logic [3:0] w_o_io_oe;
  logic [2:0] w_o_event;
  logic w_o_busy;
  logic w_o_owner_xip;
  logic w_o_cmd_start;
  // The command itself is not compared: its code is checked against the main command.
  logic [LPARA_CMD_W-1:0] w_unused_cmd_data;

  logic [LPARA_IN_W-1:0] w_in_dly;
  logic [LPARA_OUT_W-1:0] w_copy_out;
  logic w_rst_n_copy;

  // Unpack the inputs in the order used by the top module.
  assign {
    w_i_en, w_i_role, w_i_idle_cpol, w_i_abort, w_i_cmd_hold, w_i_cmd_bad, w_i_req_valid,
    w_i_req_data, w_i_rsp_full, w_i_rsp_afull, w_i_rsp_low, w_i_ind_valid, w_i_ind_data,
    w_i_ind_rsp_ready, w_i_tx_data, w_i_tx_empty, w_i_tx_bad, w_i_rx_full, w_i_rx_wait_low,
    w_i_rx_acc
  } = w_in_dly;
  // Outputs of the copy, in the same order as the main outputs.
  assign w_copy_out = {
    w_o_req_ready, w_o_rsp_push, w_o_rsp_data, w_o_ind_ready, w_o_ind_rsp_valid, w_o_ind_rsp_data,
    w_o_tx_pop, w_o_rx_push, w_o_rx_data, w_o_smp_ctl, w_o_sclk, w_o_cs_n, w_o_io_o, w_o_io_oe,
    w_o_event, w_o_busy, w_o_owner_xip, w_o_cmd_start
  };

  m_qspi_dcls_cmp #(
    .PARA_IN_W  (LPARA_IN_W),
    .PARA_OUT_W (LPARA_OUT_W)
  ) u_dcls_cmp (
    .i_clk_dom    (i_clk_serial),
    .i_rst_n_dom  (i_rst_n_serial),
    .i_scan_mode  (i_scan_mode),
    .i_rst_n_scan (i_rst_n_scan),
    .i_inject     (i_inject),
    .i_in         (i_in),
    .o_in_dly     (w_in_dly),
    .o_rst_n_copy (w_rst_n_copy),
    .i_main_out   (i_main_out),
    .i_copy_out   (w_copy_out),
    .o_alarm      (o_alarm),
    .o_fatal      (o_fatal)
  );

  m_qspi_serial_core #(
    .PARA_NUM_CS (PARA_NUM_CS)
  ) u_serial_core (
    .i_clk_serial    (i_clk_serial),
    .i_rst_n_serial  (w_rst_n_copy),
    .i_ctrl_en       (w_i_en),
    .i_target_role   (w_i_role),
    .i_idle_cpol     (w_i_idle_cpol),
    .i_abort         (w_i_abort),
    .i_cmd_hold      (w_i_cmd_hold),
    .i_cmd_bad       (w_i_cmd_bad),
    .o_cmd_data      (w_unused_cmd_data),
    .o_cmd_owner_xip (w_o_owner_xip),
    .o_cmd_start     (w_o_cmd_start),
    .i_xip_req_valid (w_i_req_valid),
    .o_xip_req_ready (w_o_req_ready),
    .i_xip_req_data  (w_i_req_data),
    .i_xip_rsp_full  (w_i_rsp_full),
    .i_xip_rsp_afull (w_i_rsp_afull),
    .i_xip_rsp_low   (w_i_rsp_low),
    .o_xip_rsp_push  (w_o_rsp_push),
    .o_xip_rsp_data  (w_o_rsp_data),
    .i_ind_cmd_valid (w_i_ind_valid),
    .o_ind_cmd_ready (w_o_ind_ready),
    .i_ind_cmd_data  (w_i_ind_data),
    .o_ind_rsp_valid (w_o_ind_rsp_valid),
    .i_ind_rsp_ready (w_i_ind_rsp_ready),
    .o_ind_rsp_data  (w_o_ind_rsp_data),
    .i_tx_data       (w_i_tx_data),
    .i_tx_empty      (w_i_tx_empty),
    .i_tx_bad        (w_i_tx_bad),
    .o_tx_pop        (w_o_tx_pop),
    .i_rx_full       (w_i_rx_full),
    .i_rx_wait_low   (w_i_rx_wait_low),
    .o_rx_push       (w_o_rx_push),
    .o_rx_data       (w_o_rx_data),
    .o_smp_clr       (w_o_smp_ctl[5]),
    .o_smp_en        (w_o_smp_ctl[4]),
    .o_smp_lanes     (w_o_smp_ctl[3:1]),
    .o_smp_lsb_first (w_o_smp_ctl[0]),
    .i_rx_acc        (w_i_rx_acc),
    .o_clk_spi_ctrl  (w_o_sclk),
    .o_spi_cs_ctrl_n (w_o_cs_n),
    .o_spi_io_o      (w_o_io_o),
    .o_spi_io_oe     (w_o_io_oe),
    .o_ctrl_event    (w_o_event),
    .o_ctrl_busy     (w_o_busy)
  );

endmodule
