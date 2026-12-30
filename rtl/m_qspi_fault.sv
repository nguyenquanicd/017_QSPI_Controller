/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Alarm collector (SM-12, HSR-10). Every detector is latched in its own clock domain
 *                and crosses to the APB clock through its own synchronizer with a level handshake.
 *                A fatal alarm puts the IP into fail-stop until the reset; each domain holds its
 *                own fail-stop cause and receives the others through synchronizers.
 */
`timescale 1ns/1ps

module m_qspi_fault #(
  // Parameter Description: number of detectors in the serial domain.
  // Parameter values: 1 or greater; default is 7.
  // Parameter unit: count
  parameter logic [31:0] PARA_SER_W = 32'd7,
  // Parameter Description: number of detectors in the AXI domain.
  // Parameter values: 1 or greater; default is 5.
  // Parameter unit: count
  parameter logic [31:0] PARA_AXI_W = 32'd5,
  // Parameter Description: number of detectors in the APB domain.
  // Parameter values: 1 or greater; default is 6.
  // Parameter unit: count
  parameter logic [31:0] PARA_APB_W = 32'd6,
  localparam logic [31:0] LPARA_STS_W = PARA_SER_W + PARA_AXI_W + PARA_APB_W,
  localparam logic [31:0] LPARA_OTHER_W = 32'd2
) (
  // Clocks and synchronized resets
  input  wire                    i_clk_apb,
  input  wire                    i_rst_n_apb,
  input  wire                    i_clk_axi,
  input  wire                    i_rst_n_axi,
  input  wire                    i_clk_serial,
  input  wire                    i_rst_n_serial,

  // Detectors, each in its own clock domain; every bit of a fatal input stops the IP
  input  wire  [PARA_SER_W-1:0]  i_alarm_serial,
  input  wire  [1:0]             i_fatal_serial,
  input  wire  [PARA_AXI_W-1:0]  i_alarm_axi,
  input  wire  [1:0]             i_fatal_axi,
  input  wire  [PARA_APB_W-1:0]  i_alarm_apb,
  input  wire  [2:0]             i_fatal_apb,

  // Fail-stop level in each clock domain
  output logic                   o_fail_serial,
  output logic                   o_fail_axi,
  output logic                   o_fail_apb,

  // Set inputs of the status register, and its value
  output logic [PARA_SER_W-1:0]  o_set_serial,
  output logic [PARA_AXI_W-1:0]  o_set_axi,
  output logic [PARA_APB_W-1:0]  o_set_apb,
  input  wire  [LPARA_STS_W-1:0] i_alm_sts,

  // Dual-rail alarm to the SoC
  output logic                   o_safety_alarm_p,
  output logic                   o_safety_alarm_n
);

  logic reg_fail_serial;
  logic reg_safety_alarm_p;
  logic reg_safety_alarm_n;

  logic [PARA_SER_W-1:0] reg_lat_serial;
  logic [PARA_SER_W-1:0] w_ack_serial;
  logic [PARA_AXI_W-1:0] reg_lat_axi;
  logic [PARA_AXI_W-1:0] w_ack_axi;
  logic reg_stop_serial;
  logic reg_fail_axi;
  logic reg_fail_apb;
  logic [1:0] w_fail_to_serial;
  logic [1:0] w_fail_to_axi;
  logic [1:0] w_fail_to_apb;
  logic w_alarm;

  // Serial detectors: held until the APB domain has seen them.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_latch_serial
    if (!i_rst_n_serial) begin
      reg_lat_serial <= '0;
      reg_fail_serial <= 1'b0;
    end else begin
      reg_lat_serial <= i_alarm_serial | (reg_lat_serial & ~w_ack_serial);
      if (|i_fatal_serial)
        reg_fail_serial <= 1'b1;
    end
  end

  // AXI detectors: held until the APB domain has seen them.
  always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_latch_axi
    if (!i_rst_n_axi) begin
      reg_lat_axi <= '0;
      reg_fail_axi <= 1'b0;
    end else begin
      reg_lat_axi <= i_alarm_axi | (reg_lat_axi & ~w_ack_axi);
      if (|i_fatal_axi)
        reg_fail_axi <= 1'b1;
    end
  end

  // APB detectors set the status register directly; the fail-stop cause is held here.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_latch_apb
    if (!i_rst_n_apb) begin
      reg_fail_apb <= 1'b0;
    end else if (|i_fatal_apb) begin
      reg_fail_apb <= 1'b1;
    end
  end

  // APB alarms need no crossing.
  assign o_set_apb = i_alarm_apb;

  // Alarm levels to the APB domain, and their acknowledgement back.
  m_qspi_sync_bus #(.PARA_SYNC_W (PARA_SER_W)) u_alarm_serial_sync (
    .i_clk_dst   (i_clk_apb),
    .i_rst_n_dst (i_rst_n_apb),
    .i_data_src  (reg_lat_serial),
    .o_data_dst  (o_set_serial)
  );

  m_qspi_sync_bus #(.PARA_SYNC_W (PARA_SER_W)) u_ack_serial_sync (
    .i_clk_dst   (i_clk_serial),
    .i_rst_n_dst (i_rst_n_serial),
    .i_data_src  (o_set_serial),
    .o_data_dst  (w_ack_serial)
  );

  m_qspi_sync_bus #(.PARA_SYNC_W (PARA_AXI_W)) u_alarm_axi_sync (
    .i_clk_dst   (i_clk_apb),
    .i_rst_n_dst (i_rst_n_apb),
    .i_data_src  (reg_lat_axi),
    .o_data_dst  (o_set_axi)
  );

  m_qspi_sync_bus #(.PARA_SYNC_W (PARA_AXI_W)) u_ack_axi_sync (
    .i_clk_dst   (i_clk_axi),
    .i_rst_n_dst (i_rst_n_axi),
    .i_data_src  (o_set_axi),
    .o_data_dst  (w_ack_axi)
  );

  // Fail-stop causes to the other two domains.
  m_qspi_sync_bus #(.PARA_SYNC_W (LPARA_OTHER_W)) u_fail_serial_sync (
    .i_clk_dst   (i_clk_serial),
    .i_rst_n_dst (i_rst_n_serial),
    .i_data_src  ({reg_fail_axi, reg_fail_apb}),
    .o_data_dst  (w_fail_to_serial)
  );

  m_qspi_sync_bus #(.PARA_SYNC_W (LPARA_OTHER_W)) u_fail_axi_sync (
    .i_clk_dst   (i_clk_axi),
    .i_rst_n_dst (i_rst_n_axi),
    .i_data_src  ({reg_fail_serial, reg_fail_apb}),
    .o_data_dst  (w_fail_to_axi)
  );

  m_qspi_sync_bus #(.PARA_SYNC_W (LPARA_OTHER_W)) u_fail_apb_sync (
    .i_clk_dst   (i_clk_apb),
    .i_rst_n_dst (i_rst_n_apb),
    .i_data_src  ({reg_fail_serial, reg_fail_axi}),
    .o_data_dst  (w_fail_to_apb)
  );

  // Registered fail-stop level: it gates outputs that must not glitch.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_fail_serial
    if (!i_rst_n_serial)
      reg_stop_serial <= 1'b0;
    else
      reg_stop_serial <= (|i_fatal_serial) | reg_fail_serial | (|w_fail_to_serial);
  end

  // Fail-stop levels of the AXI and APB domains.
  assign o_fail_axi = reg_fail_axi | (|w_fail_to_axi);
  assign o_fail_apb = reg_fail_apb | (|w_fail_to_apb);

  // Two flops drive the two rails, so that one faulty flop gives equal rails.
  assign w_alarm = (|i_alm_sts) | o_fail_apb;
  // Alarm rails.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_rails
    if (!i_rst_n_apb) begin
      reg_safety_alarm_p <= 1'b0;
      reg_safety_alarm_n <= 1'b1;
    end else begin
      reg_safety_alarm_p <= w_alarm;
      reg_safety_alarm_n <= ~w_alarm;
    end
  end

  // Registered fail-stop level and alarm rails.
  assign o_fail_serial = reg_stop_serial;
  assign o_safety_alarm_p = reg_safety_alarm_p;
  assign o_safety_alarm_n = reg_safety_alarm_n;

endmodule
