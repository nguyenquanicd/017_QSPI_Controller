/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-31
 * Description  : Bus codes of the APB port (SM-11). It checks the codes of address and write
 *                data in the SETUP cycle, gives the decode a registered select and address one
 *                cycle later, compares the held address with the bus, and makes the code of the
 *                read data. APB clock domain.
 */
`timescale 1ns/1ps

module m_qspi_bus_code_apb #(
  localparam logic [31:0] LPARA_CODE_W = 32'd8,
  localparam logic [31:0] LPARA_RX_FIFO_ADDR = 32'h0000_1004,
  localparam logic [31:0] LPARA_TGT_TX_HEAD_ADDR = 32'h0000_1008,
  localparam logic [31:0] LPARA_A_W = 32'd20,
  localparam logic [31:0] LPARA_W_W = 32'd36,
  localparam logic [31:0] LPARA_R_W = 32'd33,
  localparam logic [31:0] LPARA_UNMAP_W = 32'd4
) (
  // APB clock and reset
  input  wire                     i_clk_apb,
  input  wire                     i_rst_n_apb,

  // APB port and its codes
  input  wire                     i_apb_psel,
  input  wire                     i_apb_penable,
  input  wire                     i_apb_pwrite,
  input  wire  [15:0]             i_apb_paddr,
  input  wire  [31:0]             i_apb_pwdata,
  input  wire  [3:0]              i_apb_pstrb,
  input  wire  [2:0]              i_apb_pprot,
  input  wire  [LPARA_CODE_W-1:0] i_apb_a_code,
  input  wire  [LPARA_CODE_W-1:0] i_apb_w_code,
  input  wire                     i_apb_pready,
  input  wire                     i_apb_pslverr,
  output logic [LPARA_CODE_W-1:0] o_apb_r_code,

  // Checked select and address for the APB decode
  output logic                    o_psel,
  output logic [15:0]             o_paddr,

  // Read data sources of the APB decode
  input  wire                     i_csr_psel,
  input  wire  [31:0]             i_csr_prdata,
  input  wire  [31:0]             i_rx_data,
  input  wire                     i_tgt_head_full,

  // Self-test, and the alarm for a wrong code or a wrong held address
  input  wire                     i_inject,
  output logic                    o_alarm
);

  logic [LPARA_CODE_W-1:0] w_apb_a_crc;
  logic [LPARA_CODE_W-1:0] w_apb_w_crc;
  logic [LPARA_CODE_W-1:0] w_code_csr;
  logic [LPARA_CODE_W-1:0] w_code_rx;
  logic [LPARA_CODE_W-1:0] w_code_err;
  logic [LPARA_CODE_W-1:0] w_code_head;
  logic [LPARA_CODE_W-1:0] w_code_data;
  logic w_sel_rx;
  logic w_sel_head;
  logic w_apb_code_bad;
  logic w_apb_code_hit;
  logic w_apb_addr_bad;
  logic reg_apb_code_bad;
  logic reg_apb_seen;
  logic reg_apb_retry;
  logic [15:0] reg_apb_paddr;
  logic reg_apb_alarm;
  logic reg_inj_used;
  logic w_inject;

  // Codes of the address and of the write data.
  m_qspi_crc #(
    .PARA_DATA_W  (LPARA_A_W)
  ) u_crc_apb_a (
    .i_data ({i_apb_pprot, i_apb_pwrite, i_apb_paddr}),
    .o_crc  (w_apb_a_crc)
  );

  m_qspi_crc #(
    .PARA_DATA_W  (LPARA_W_W)
  ) u_crc_apb_w (
    .i_data ({i_apb_pstrb, i_apb_pwdata}),
    .o_crc  (w_apb_w_crc)
  );

  // The code of the read data is made for each data source and selected like the data, so the
  // address decoding and the code are not in series. The code is linear: the error bit and
  // the head flag each change a fixed set of code bits.
  m_qspi_crc #(
    .PARA_DATA_W  (LPARA_R_W),
    .PARA_XOR_OUT (32'd0)
  ) u_crc_apb_r_csr (
    .i_data ({1'b0, i_csr_prdata}),
    .o_crc  (w_code_csr)
  );

  m_qspi_crc #(
    .PARA_DATA_W  (LPARA_R_W),
    .PARA_XOR_OUT (32'd0)
  ) u_crc_apb_r_rx (
    .i_data ({1'b0, i_rx_data}),
    .o_crc  (w_code_rx)
  );

  m_qspi_crc #(
    .PARA_DATA_W  (LPARA_R_W),
    .PARA_XOR_OUT (32'd0)
  ) u_crc_apb_r_err (
    .i_data ({1'b1, 32'd0}),
    .o_crc  (w_code_err)
  );

  m_qspi_crc #(
    .PARA_DATA_W  (LPARA_R_W),
    .PARA_XOR_OUT (32'd0)
  ) u_crc_apb_r_head (
    .i_data (33'd1),
    .o_crc  (w_code_head)
  );

  // Read data source of the current address, as in m_qspi_apb_decode.
  assign w_sel_rx = o_psel & ~i_apb_pwrite & (o_paddr == LPARA_RX_FIFO_ADDR[15:0]);
  assign w_sel_head = o_psel & ~i_apb_pwrite & i_tgt_head_full &
                      (o_paddr == LPARA_TGT_TX_HEAD_ADDR[15:0]);
  // Code of the selected data.
  assign w_code_data = (w_code_csr & {LPARA_CODE_W{i_csr_psel}}) |
                       (w_code_rx & {LPARA_CODE_W{w_sel_rx}}) |
                       (w_code_head & {LPARA_CODE_W{w_sel_head}});
  // The code bits that the error bit changes are inverted, and then all bits.
  assign o_apb_r_code = ~(w_code_data ^ (w_code_err & {LPARA_CODE_W{i_apb_pslverr}}));

  // One request damages the check of one transfer, in its SETUP cycle. The alarm comes after the
  // end of the transfer, when the next one may already have started.
  assign w_inject = i_inject & ~i_apb_penable & ~reg_inj_used;

  // The request was used; it is free again when the request has ended.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_inj_used
    if (!i_rst_n_apb)
      reg_inj_used <= 1'b0;
    else
      reg_inj_used <= i_inject & (reg_inj_used | (i_apb_psel & ~i_apb_penable));
  end

  // Compare with the codes of the bus. An access with a wrong code goes to an unmapped address, so
  // it ends with PSLVERR and changes nothing.
  assign w_apb_code_bad = (w_apb_a_crc != (i_apb_a_code ^ {7'd0, w_inject})) |
                          (i_apb_pwrite & (w_apb_w_crc != i_apb_w_code));
  // The result of the first cycle holds until the transfer ends.
  assign w_apb_code_hit = w_apb_code_bad | (i_apb_penable & reg_apb_seen & reg_apb_code_bad);

  // The result and the address are registered in the first cycle of a transfer. The decode
  // sees the transfer from the next cycle on, so each APB transfer takes one more wait
  // state in this build. A transfer that started in reset is checked in its first cycle
  // after the reset.
  assign o_psel = i_apb_psel & i_apb_penable & reg_apb_seen;
  assign o_paddr = reg_apb_paddr;

  // Code check of the APB transfer; a change of the bus during the transfer is seen as well.
  // After a wrong held address the decode loses the select for one cycle and then sees a new
  // SETUP phase. Without this the CSR can miss its SETUP phase and PREADY stays low for ever.
  // It is done once for each transfer, so a permanent fault does not hold the bus either. It
  // does not correct the access: the wrong register can already be read or written, and the
  // alarm reports it.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_apb_code
    if (!i_rst_n_apb) begin
      reg_apb_seen <= 1'b0;
      reg_apb_retry <= 1'b0;
      reg_apb_code_bad <= 1'b0;
      reg_apb_paddr <= 16'd0;
    end else begin
      reg_apb_seen <= i_apb_psel & ~(w_apb_addr_bad & ~reg_apb_retry);
      reg_apb_retry <= i_apb_psel & ~(i_apb_penable & i_apb_pready) &
                       (reg_apb_retry | w_apb_addr_bad);
      if (i_apb_psel) begin
        reg_apb_code_bad <= w_apb_code_hit;
        reg_apb_paddr <= {i_apb_paddr[15:12] | {LPARA_UNMAP_W{w_apb_code_hit}}, i_apb_paddr[11:0]};
      end
    end
  end

  // The decode, the lockstep copy and the register copy all use the held address, so an upset of it
  // is only visible against the bus. It is compared in each cycle in which the decode sees it. A
  // refused access holds the unmapped address.
  assign w_apb_addr_bad = o_psel &
    (reg_apb_paddr != {i_apb_paddr[15:12] | {LPARA_UNMAP_W{reg_apb_code_bad}}, i_apb_paddr[11:0]});

  // One alarm for each APB transfer with a wrong code, and one for each cycle with a wrong address.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_apb_alarm
    if (!i_rst_n_apb)
      reg_apb_alarm <= 1'b0;
    else
      reg_apb_alarm <= (i_apb_psel & i_apb_penable & i_apb_pready & reg_apb_code_bad) |
                       w_apb_addr_bad;
  end

  // Registered alarm.
  assign o_alarm = reg_apb_alarm;

endmodule
