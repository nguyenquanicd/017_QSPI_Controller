/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-11-02
 * Description  : Controller timing engine for Standard, Dual, Quad and QPI command phases.
 *                It serializes opcode/address/data, applies programmed SCLK and CS timing, and
 *                reports TX/RX FIFO faults without claiming flash-internal operation status.
 *                Every phase ends on the shift edge after its last sample edge, so IO and OE
 *                change only on shift edges (BUG-009). Standard format supports 4-32-bit words
 *                (BUG-010).
 */
`timescale 1ns/1ps

module m_qspi_controller_engine #(
  // Parameter Description: number of active-low controller chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  localparam logic [31:0] LPARA_CS_IDX_W = (PARA_NUM_CS > 32'd1) ? $clog2(PARA_NUM_CS) : 32'd1,
  localparam logic [31:0] LPARA_FMT_STD = 32'd0,
  localparam logic [31:0] LPARA_FMT_112 = 32'd1,
  localparam logic [31:0] LPARA_FMT_122 = 32'd2,
  localparam logic [31:0] LPARA_FMT_114 = 32'd3,
  localparam logic [31:0] LPARA_FMT_144 = 32'd4,
  localparam logic [31:0] LPARA_FMT_QPI = 32'd5,
  localparam logic [31:0] LPARA_LANES_1 = 32'd1,
  localparam logic [31:0] LPARA_LANES_2 = 32'd2,
  localparam logic [31:0] LPARA_LANES_4 = 32'd4,
  localparam logic [31:0] LPARA_BITS_PER_BYTE = 32'd8,
  localparam logic [31:0] LPARA_TX_WORD_BITS = 32'd32,
  localparam logic [31:0] LPARA_BYTE_LAST_IDX = 32'd3,
  localparam logic [31:0] LPARA_ADDR_3BYTE_BITS = 32'd24,
  localparam logic [31:0] LPARA_ADDR_4BYTE_BITS = 32'd32,
  localparam logic [31:0] LPARA_MODE_BITS_MAX = 32'd8,
  localparam logic [31:0] LPARA_WORD_LEN_M1_MIN = 32'd3,
  localparam logic [31:0] LPARA_WORD_LEN_M1_MAX = 32'd31,
  localparam logic [31:0] LPARA_WORD_LEN_M1_BYTE = 32'd7
) (
  // Controller clock and reset
  input  wire                    i_clk_serial,
  input  wire                    i_rst_n_serial,

  // Request control and phase fields
  input  wire                    i_en,
  input  wire                    i_target_role,
  input  wire                    i_idle_cpol,
  input  wire                    i_cmd_valid,
  output logic                   o_cmd_ready,
  input  wire  [2:0]             i_cmd_format,
  input  wire                    i_cpol,
  input  wire                    i_cpha,
  input  wire                    i_lsb_first,
  input  wire  [15:0]            i_clk_divisor,
  input  wire  [7:0]             i_cs_setup,
  input  wire  [7:0]             i_cs_hold,
  input  wire  [7:0]             i_cs_high,
  input  wire  [3:0]             i_cs_sel,
  input  wire  [7:0]             i_cmd_opcode,
  input  wire  [31:0]            i_cmd_addr,
  input  wire  [1:0]             i_cmd_addr_bytes,
  input  wire  [7:0]             i_cmd_mode_value,
  input  wire  [4:0]             i_cmd_mode_count,
  input  wire  [7:0]             i_cmd_dummy_cycles,
  input  wire                    i_cmd_rd,
  input  wire  [5:0]             i_cmd_word_len_m1,
  input  wire  [15:0]            i_cmd_byte_count,

  // Controller TX/RX FIFO interfaces
  input  wire  [31:0]            i_tx_data,
  input  wire                    i_tx_empty,
  output logic                   o_tx_pop,
  input  wire                    i_rx_full,
  input  wire                    i_rx_stall,
  output logic [31:0]            o_rx_data,
  output logic                   o_rx_push,

  // Controller serial pads and status
  input  wire  [3:0]             i_spi_io_i,
  output logic                   o_clk_spi_ctrl,
  output logic [PARA_NUM_CS-1:0] o_spi_cs_ctrl_n,
  output logic [3:0]             o_spi_io_o,
  output logic [3:0]             o_spi_io_oe,
  output logic                   o_busy,
  output logic                   o_done,
  output logic                   o_fl_err,
  output logic                   o_tx_err,
  output logic                   o_rx_err
);

  // FSM states: each command phase is separated so CS remains asserted across the full request.
  // LOAD settles SCLK at the command CPOL while CS is still high (BUG-023).
  typedef enum logic [3:0] {
    ENUM_ST_IDLE   = 4'b0000,
    ENUM_ST_SETUP  = 4'b0001,
    ENUM_ST_OPCODE = 4'b0010,
    ENUM_ST_ADDR   = 4'b0011,
    ENUM_ST_MODE   = 4'b0100,
    ENUM_ST_DUMMY  = 4'b0101,
    ENUM_ST_DATA   = 4'b0110,
    ENUM_ST_HOLD   = 4'b0111,
    ENUM_ST_DONE   = 4'b1000,
    ENUM_ST_HIGH   = 4'b1001,
    ENUM_ST_LOAD   = 4'b1010
  } ctrl_state_type_def;

  // Internal state and transfer registers.
  ctrl_state_type_def reg_fsm_ctrl_current_state;
  ctrl_state_type_def w_fsm_ctrl_nxt_state;
  ctrl_state_type_def w_seq_nxt_state;
  logic [15:0] reg_div_count;
  logic [15:0] reg_clk_divisor;
  logic [7:0]  reg_delay_left;
  logic [7:0]  reg_cs_hold;
  logic [7:0]  reg_cs_high;
  logic [7:0]  reg_cs_high_left;
  logic [7:0]  reg_dummy_left;
  logic [2:0]  reg_format;
  logic        reg_cpol;
  logic        reg_cpha;
  logic        reg_lsb_first;
  logic        reg_cmd_rd;
  logic [3:0]  reg_cs_sel;
  logic [7:0]  reg_opcode;
  logic [31:0] reg_addr;
  logic [1:0]  reg_addr_bytes;
  logic [7:0]  reg_mode_value;
  logic [4:0]  reg_mode_count;
  logic        reg_word_mode;
  logic [5:0]  reg_unit_bits;
  logic [15:0] reg_units_left;
  logic [5:0]  reg_unit_cnt;
  logic [5:0]  reg_bits_left;
  logic [31:0] reg_phase_shift;
  logic [31:0] reg_tx_shift;
  logic        reg_tx_word_valid;
  logic [5:0]  reg_tx_word_bits_left;
  logic [31:0] reg_rx_acc;
  logic [31:0] reg_rx_word;
  logic [1:0]  reg_rx_byte_idx;
  logic [31:0] reg_rx_data;
  logic        reg_rx_push_pulse;
  logic        reg_abort;
  logic        reg_phase_complete;
  logic        reg_first_shift;
  logic        reg_sclk;
  logic [PARA_NUM_CS-1:0] reg_cs_n;
  logic [PARA_NUM_CS-1:0] w_cs_n_nxt;
  logic        reg_busy;
  logic        reg_done_pulse;
  logic        reg_fl_err_pulse;
  logic        reg_tx_err_pulse;
  logic        reg_rx_err_pulse;

  // Combinational decode.
  logic [2:0]  w_lane_count;
  logic [5:0]  w_lane_count_6;
  logic [2:0]  w_mode_lanes;
  logic        w_cmd_invalid;
  logic        w_cmd_accept;
  logic [LPARA_CS_IDX_W-1:0] w_cs_idx;
  logic        w_cs_valid;
  logic        w_serial_phase;
  logic        w_half_tick_raw;
  logic        w_half_tick;
  logic        w_sample_edge;
  logic        w_shift_edge;
  logic        w_phase_sample;
  logic        w_phase_shift;
  logic        w_stall;
  logic        w_data_wr;
  logic        w_data_rd;
  logic        w_unit_done;
  logic        w_unit_last;
  logic        w_tx_word_end;
  logic        w_tx_underflow_word;
  logic        w_enter_data;
  logic        w_tx_underflow_entry;
  logic        w_rx_push_due;
  logic        w_to_hold;
  logic        w_sclk_toggle;
  logic [3:0]  w_in_bits;
  logic [31:0] w_rx_acc_nxt;
  logic [31:0] w_rx_word_nxt;
  logic [31:0] w_tx_load_data;
  logic [5:0]  w_tx_word_bits;
  logic [31:0] w_out_shift;
  logic [3:0]  w_lane_oe;

  // The current-state register is isolated for FSM extraction and recoding.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_fsm_ctrl
    if (!i_rst_n_serial)
      reg_fsm_ctrl_current_state <= ENUM_ST_IDLE;
    else
      reg_fsm_ctrl_current_state <= w_fsm_ctrl_nxt_state;
  end

  // CS is decoded from the next state and registered, so it changes on the same edge as the
  // state and never passes through an intermediate state code at the pad (BUG-032).
  always_comb begin : p_com_cs_nxt
    w_cs_n_nxt = '1;
    if ((w_fsm_ctrl_nxt_state != ENUM_ST_IDLE) &&
        (w_fsm_ctrl_nxt_state != ENUM_ST_LOAD) &&
        (w_fsm_ctrl_nxt_state != ENUM_ST_DONE) &&
        (w_fsm_ctrl_nxt_state != ENUM_ST_HIGH) && w_cs_valid)
      w_cs_n_nxt[w_cs_idx] = 1'b0;
  end

  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_cs
    if (!i_rst_n_serial)
      reg_cs_n <= '1;
    else
      reg_cs_n <= w_cs_n_nxt;
  end

  // Select lane width for the active command phase from the programmed flash format.
  always_comb begin : p_com_lane_count
    w_lane_count = LPARA_LANES_1[2:0];
    case (reg_fsm_ctrl_current_state)
      ENUM_ST_OPCODE: begin
        if (reg_format == LPARA_FMT_QPI[2:0])
          w_lane_count = LPARA_LANES_4[2:0];
      end
      ENUM_ST_ADDR, ENUM_ST_MODE: begin
        case (reg_format)
          LPARA_FMT_122[2:0]: w_lane_count = LPARA_LANES_2[2:0];
          LPARA_FMT_144[2:0], LPARA_FMT_QPI[2:0]: w_lane_count = LPARA_LANES_4[2:0];
          default: w_lane_count = LPARA_LANES_1[2:0];
        endcase
      end
      ENUM_ST_DATA: begin
        case (reg_format)
          LPARA_FMT_112[2:0], LPARA_FMT_122[2:0]: w_lane_count = LPARA_LANES_2[2:0];
          LPARA_FMT_114[2:0], LPARA_FMT_144[2:0], LPARA_FMT_QPI[2:0]: w_lane_count = LPARA_LANES_4[2:0];
          default: w_lane_count = LPARA_LANES_1[2:0];
        endcase
      end
      default: w_lane_count = LPARA_LANES_1[2:0];
    endcase
    w_lane_count_6 = {3'd0, w_lane_count};
  end

  // Command legality is decoded once so the FSM never leaves IDLE for a rejected command.
  // Mode bits must fill whole lane groups and the word length must be legal (BUG-030, BUG-010).
  always_comb begin : p_com_cmd_check
    case (i_cmd_format)
      LPARA_FMT_122[2:0]: w_mode_lanes = LPARA_LANES_2[2:0];
      LPARA_FMT_144[2:0], LPARA_FMT_QPI[2:0]: w_mode_lanes = LPARA_LANES_4[2:0];
      default: w_mode_lanes = LPARA_LANES_1[2:0];
    endcase
    w_cmd_invalid = (i_cmd_format > LPARA_FMT_QPI[2:0]) ||
                    ((i_cmd_format != LPARA_FMT_STD[2:0]) && i_target_role) ||
                    ({1'b0, i_cs_sel} >= PARA_NUM_CS[4:0]) || (i_cmd_addr_bytes == 2'b11) ||
                    ({27'd0, i_cmd_mode_count} > LPARA_MODE_BITS_MAX) ||
                    ((w_mode_lanes == LPARA_LANES_2[2:0]) && i_cmd_mode_count[0]) ||
                    ((w_mode_lanes == LPARA_LANES_4[2:0]) && (i_cmd_mode_count[1:0] != 2'd0)) ||
                    (i_cmd_word_len_m1 < LPARA_WORD_LEN_M1_MIN[5:0]) ||
                    (i_cmd_word_len_m1 > LPARA_WORD_LEN_M1_MAX[5:0]) ||
                    ((i_cmd_word_len_m1 != LPARA_WORD_LEN_M1_BYTE[5:0]) &&
                     (i_cmd_format != LPARA_FMT_STD[2:0]));
    w_cmd_accept = i_cmd_valid & o_cmd_ready;
  end

  // Edge and phase events are derived from the registered SCLK level and divider state.
  always_comb begin : p_com_serial_events
    w_cs_idx = reg_cs_sel[LPARA_CS_IDX_W-1:0];
    w_cs_valid = ({1'b0, reg_cs_sel} < PARA_NUM_CS[4:0]);
    w_serial_phase = (reg_fsm_ctrl_current_state == ENUM_ST_OPCODE) ||
                     (reg_fsm_ctrl_current_state == ENUM_ST_ADDR) ||
                     (reg_fsm_ctrl_current_state == ENUM_ST_MODE) ||
                     (reg_fsm_ctrl_current_state == ENUM_ST_DUMMY) ||
                     (reg_fsm_ctrl_current_state == ENUM_ST_DATA);
    w_data_wr = (reg_fsm_ctrl_current_state == ENUM_ST_DATA) & ~reg_cmd_rd;
    w_data_rd = (reg_fsm_ctrl_current_state == ENUM_ST_DATA) & reg_cmd_rd;
    w_half_tick_raw = w_serial_phase & (reg_div_count == reg_clk_divisor);
    w_sample_edge = ((reg_sclk == reg_cpol) & ~reg_cpha) |
                    ((reg_sclk != reg_cpol) & reg_cpha);
    w_shift_edge = ~w_sample_edge;
    // XIP response backpressure holds SCLK idle before the first edge of a new RX word (BUG-020).
    w_stall = w_data_rd & i_rx_stall & (reg_sclk == reg_cpol) & (reg_unit_cnt == 6'd0) &
              (reg_word_mode | (reg_rx_byte_idx == 2'd0)) & (reg_units_left != 16'd0) &
              ~reg_abort & ~reg_phase_complete;
    w_half_tick = w_half_tick_raw & ~w_stall;
    w_phase_sample = w_half_tick & w_sample_edge;
    w_phase_shift = w_half_tick & w_shift_edge;
    // Data-unit accounting: a unit is a byte, or a word of reg_unit_bits in word mode.
    w_unit_done = (reg_fsm_ctrl_current_state == ENUM_ST_DATA) & w_phase_sample &
                  ((reg_unit_cnt + w_lane_count_6) >= reg_unit_bits);
    w_unit_last = w_unit_done & (reg_units_left == 16'd1);
    // TX word end is seen on the shift edge after its last sampled bit (BUG-012).
    w_tx_word_end = w_data_wr & w_phase_shift & reg_tx_word_valid &
                    (reg_tx_word_bits_left <= w_lane_count_6) & (reg_units_left != 16'd0);
    w_tx_underflow_word = w_tx_word_end & i_tx_empty;
    w_rx_push_due = reg_word_mode | (reg_rx_byte_idx == LPARA_BYTE_LAST_IDX[1:0]) |
                    (reg_units_left == 16'd1);
  end

  // Next phase after a completed phase, in the fixed command order.
  always_comb begin : p_com_seq_nxt
    w_seq_nxt_state = ENUM_ST_HOLD;
    case (reg_fsm_ctrl_current_state)
      ENUM_ST_OPCODE: begin
        if (reg_addr_bytes != 2'd0)       w_seq_nxt_state = ENUM_ST_ADDR;
        else if (reg_mode_count != 5'd0)  w_seq_nxt_state = ENUM_ST_MODE;
        else if (reg_dummy_left != 8'd0)  w_seq_nxt_state = ENUM_ST_DUMMY;
        else if (reg_units_left != 16'd0) w_seq_nxt_state = ENUM_ST_DATA;
        else                              w_seq_nxt_state = ENUM_ST_HOLD;
      end
      ENUM_ST_ADDR: begin
        if (reg_mode_count != 5'd0)       w_seq_nxt_state = ENUM_ST_MODE;
        else if (reg_dummy_left != 8'd0)  w_seq_nxt_state = ENUM_ST_DUMMY;
        else if (reg_units_left != 16'd0) w_seq_nxt_state = ENUM_ST_DATA;
        else                              w_seq_nxt_state = ENUM_ST_HOLD;
      end
      ENUM_ST_MODE: begin
        if (reg_dummy_left != 8'd0)       w_seq_nxt_state = ENUM_ST_DUMMY;
        else if (reg_units_left != 16'd0) w_seq_nxt_state = ENUM_ST_DATA;
        else                              w_seq_nxt_state = ENUM_ST_HOLD;
      end
      ENUM_ST_DUMMY: begin
        if (reg_units_left != 16'd0)      w_seq_nxt_state = ENUM_ST_DATA;
        else                              w_seq_nxt_state = ENUM_ST_HOLD;
      end
      default: w_seq_nxt_state = ENUM_ST_HOLD;
    endcase
    // A write that finds no TX word at DATA entry ends there without clocking a bit.
    w_tx_underflow_entry = (w_seq_nxt_state == ENUM_ST_DATA) & ~reg_cmd_rd & i_tx_empty;
    w_enter_data = (w_seq_nxt_state == ENUM_ST_DATA) & ~w_tx_underflow_entry;
  end

  // Next-state logic: every serial phase ends on the shift edge after its last sample edge.
  always_comb begin : p_com_fsm_nxt
    w_fsm_ctrl_nxt_state = reg_fsm_ctrl_current_state;
    w_to_hold = 1'b0;
    case (reg_fsm_ctrl_current_state)
      ENUM_ST_IDLE: begin
        if (w_cmd_accept && !w_cmd_invalid)
          w_fsm_ctrl_nxt_state = ENUM_ST_LOAD;
      end
      ENUM_ST_LOAD: w_fsm_ctrl_nxt_state = ENUM_ST_SETUP;
      ENUM_ST_SETUP: begin
        if (reg_delay_left == 8'd0)
          w_fsm_ctrl_nxt_state = ENUM_ST_OPCODE;
      end
      ENUM_ST_OPCODE, ENUM_ST_ADDR, ENUM_ST_MODE, ENUM_ST_DUMMY: begin
        if (w_phase_shift && reg_phase_complete) begin
          if (w_enter_data)
            w_fsm_ctrl_nxt_state = ENUM_ST_DATA;
          else if (w_seq_nxt_state == ENUM_ST_DATA)
            w_fsm_ctrl_nxt_state = ENUM_ST_HOLD;
          else
            w_fsm_ctrl_nxt_state = w_seq_nxt_state;
        end
      end
      ENUM_ST_DATA: begin
        if (w_phase_shift && (reg_phase_complete || reg_abort || w_tx_underflow_word))
          w_fsm_ctrl_nxt_state = ENUM_ST_HOLD;
      end
      ENUM_ST_HOLD: begin
        if (reg_delay_left == 8'd0)
          w_fsm_ctrl_nxt_state = ENUM_ST_DONE;
      end
      ENUM_ST_DONE: w_fsm_ctrl_nxt_state = ENUM_ST_HIGH;
      ENUM_ST_HIGH: begin
        if (reg_cs_high_left == 8'd0)
          w_fsm_ctrl_nxt_state = ENUM_ST_IDLE;
      end
      default: w_fsm_ctrl_nxt_state = ENUM_ST_IDLE;
    endcase
    if ((w_fsm_ctrl_nxt_state == ENUM_ST_HOLD) && (reg_fsm_ctrl_current_state != ENUM_ST_HOLD))
      w_to_hold = 1'b1;
    // In CPHA=1 the shift edge is a leading edge: it is produced only when another bit follows,
    // so SCLK is already idle on HOLD entry and before CS rises (BUG-021).
    w_sclk_toggle = w_half_tick & ~(w_to_hold & reg_cpha);
  end

  // Map received lanes, TX words and the phase shifter to the physical IO ordering.
  always_comb begin : p_com_data_map
    case (w_lane_count)
      LPARA_LANES_2[2:0]: w_in_bits = {2'b00, i_spi_io_i[1:0]};
      LPARA_LANES_4[2:0]: w_in_bits = i_spi_io_i;
      default:            w_in_bits = {3'b000, i_spi_io_i[1]};
    endcase
    if (reg_lsb_first)
      w_rx_acc_nxt = reg_rx_acc | ({28'd0, w_in_bits} << reg_unit_cnt[4:0]);
    else
      w_rx_acc_nxt = (reg_rx_acc << w_lane_count) | {28'd0, w_in_bits};
    w_rx_word_nxt = reg_rx_word;
    w_rx_word_nxt[(reg_rx_byte_idx * LPARA_BITS_PER_BYTE) +: LPARA_BITS_PER_BYTE] =
      w_rx_acc_nxt[7:0];
    // Byte mode keeps the little-endian byte order; word mode sends one right-aligned word.
    w_tx_word_bits = reg_word_mode ? reg_unit_bits : LPARA_TX_WORD_BITS[5:0];
    if (reg_word_mode)
      w_tx_load_data = reg_lsb_first ? i_tx_data : (i_tx_data << (6'd32 - reg_unit_bits));
    else
      w_tx_load_data = reg_lsb_first ? i_tx_data :
                       {i_tx_data[7:0], i_tx_data[15:8], i_tx_data[23:16], i_tx_data[31:24]};
    w_out_shift = reg_phase_shift;
    if (reg_fsm_ctrl_current_state == ENUM_ST_DATA)
      w_out_shift = reg_tx_word_valid ? reg_tx_shift : 32'd0;
  end

  // Drive the current phase's active lanes. The receiver owns IO1 for standard reads.
  always_comb begin : p_com_serial_pads
    o_clk_spi_ctrl = reg_sclk;
    o_spi_cs_ctrl_n = reg_cs_n;
    case (w_lane_count)
      LPARA_LANES_2[2:0]: w_lane_oe = 4'b0011;
      LPARA_LANES_4[2:0]: w_lane_oe = 4'b1111;
      default:            w_lane_oe = 4'b0001;
    endcase
    o_spi_io_oe = 4'b0000;
    if ((reg_fsm_ctrl_current_state == ENUM_ST_OPCODE) ||
        (reg_fsm_ctrl_current_state == ENUM_ST_ADDR) ||
        (reg_fsm_ctrl_current_state == ENUM_ST_MODE) || w_data_wr)
      o_spi_io_oe = w_lane_oe;
    o_spi_io_o = 4'b0000;
    case (w_lane_count)
      LPARA_LANES_2[2:0]: o_spi_io_o[1:0] = reg_lsb_first ? w_out_shift[1:0] : w_out_shift[31:30];
      LPARA_LANES_4[2:0]: o_spi_io_o[3:0] = reg_lsb_first ? w_out_shift[3:0] : w_out_shift[31:28];
      default:            o_spi_io_o[0]   = reg_lsb_first ? w_out_shift[0] : w_out_shift[31];
    endcase
  end

  // Handshake, status and request pulses are driven from registered state.
  always_comb begin : p_com_ctrl_out
    o_cmd_ready = i_en & ~i_target_role & (reg_fsm_ctrl_current_state == ENUM_ST_IDLE);
    o_busy = reg_busy;
    o_done = reg_done_pulse;
    o_fl_err = reg_fl_err_pulse;
    o_tx_err = reg_tx_err_pulse;
    o_rx_err = reg_rx_err_pulse;
    // A TX word is popped when DATA starts and when the previous word ends with units left.
    o_tx_pop = ((reg_fsm_ctrl_current_state != ENUM_ST_DATA) && w_phase_shift &&
                reg_phase_complete && w_enter_data && !reg_cmd_rd) ||
               (w_tx_word_end & ~i_tx_empty);
    o_rx_push = reg_rx_push_pulse;
    o_rx_data = reg_rx_data;
  end

  // Transfer and timing state is separate from the FSM state register.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_ctrl_data
    if (!i_rst_n_serial) begin
      reg_div_count <= 16'd0;
      reg_clk_divisor <= 16'd0;
      reg_delay_left <= 8'd0;
      reg_cs_hold <= 8'd0;
      reg_cs_high <= 8'd0;
      reg_cs_high_left <= 8'd0;
      reg_dummy_left <= 8'd0;
      reg_format <= LPARA_FMT_STD[2:0];
      reg_cpol <= 1'b0;
      reg_cpha <= 1'b0;
      reg_lsb_first <= 1'b0;
      reg_cmd_rd <= 1'b0;
      reg_cs_sel <= 4'd0;
      reg_opcode <= 8'd0;
      reg_addr <= 32'd0;
      reg_addr_bytes <= 2'd0;
      reg_mode_value <= 8'd0;
      reg_mode_count <= 5'd0;
      reg_word_mode <= 1'b0;
      reg_unit_bits <= LPARA_BITS_PER_BYTE[5:0];
      reg_units_left <= 16'd0;
      reg_unit_cnt <= 6'd0;
      reg_bits_left <= 6'd0;
      reg_phase_shift <= 32'd0;
      reg_tx_shift <= 32'd0;
      reg_tx_word_valid <= 1'b0;
      reg_tx_word_bits_left <= 6'd0;
      reg_rx_acc <= 32'd0;
      reg_rx_word <= 32'd0;
      reg_rx_byte_idx <= 2'd0;
      reg_rx_data <= 32'd0;
      reg_rx_push_pulse <= 1'b0;
      reg_abort <= 1'b0;
      reg_phase_complete <= 1'b0;
      reg_first_shift <= 1'b0;
      reg_sclk <= 1'b0;
      reg_busy <= 1'b0;
      reg_done_pulse <= 1'b0;
      reg_fl_err_pulse <= 1'b0;
      reg_tx_err_pulse <= 1'b0;
      reg_rx_err_pulse <= 1'b0;
    end else begin
      reg_done_pulse <= 1'b0;
      reg_fl_err_pulse <= 1'b0;
      reg_tx_err_pulse <= 1'b0;
      reg_rx_err_pulse <= 1'b0;
      reg_rx_push_pulse <= 1'b0;
      reg_busy <= (w_fsm_ctrl_nxt_state != ENUM_ST_IDLE);
      case (reg_fsm_ctrl_current_state)
      ENUM_ST_IDLE: begin
        reg_div_count <= 16'd0;
        // Between commands SCLK rests at the programmed CSR polarity (BUG-023).
        reg_sclk <= i_idle_cpol;
        if (w_cmd_accept) begin
          if (w_cmd_invalid) begin
            reg_fl_err_pulse <= 1'b1;
          end else begin
            // SCLK moves to the command polarity one cycle before CS falls (BUG-023).
            reg_sclk <= i_cpol;
            reg_format <= i_cmd_format;
            reg_cpol <= i_cpol;
            reg_cpha <= i_cpha;
            reg_lsb_first <= i_lsb_first;
            reg_cmd_rd <= i_cmd_rd;
            reg_cs_sel <= i_cs_sel;
            reg_clk_divisor <= i_clk_divisor;
            reg_cs_hold <= i_cs_hold;
            reg_cs_high <= i_cs_high;
            reg_opcode <= i_cmd_opcode;
            reg_addr <= i_cmd_addr;
            reg_addr_bytes <= i_cmd_addr_bytes;
            reg_mode_value <= i_cmd_mode_value;
            reg_mode_count <= i_cmd_mode_count;
            reg_dummy_left <= i_cmd_dummy_cycles;
            reg_units_left <= i_cmd_byte_count;
            reg_word_mode <= (i_cmd_word_len_m1 != LPARA_WORD_LEN_M1_BYTE[5:0]);
            reg_unit_bits <= i_cmd_word_len_m1 + 6'd1;
            reg_delay_left <= i_cs_setup;
            reg_abort <= 1'b0;
            reg_phase_complete <= 1'b0;
            reg_tx_word_valid <= 1'b0;
            reg_unit_cnt <= 6'd0;
            reg_rx_acc <= 32'd0;
            reg_rx_word <= 32'd0;
            reg_rx_byte_idx <= 2'd0;
          end
        end
      end
      ENUM_ST_LOAD: begin
        reg_div_count <= 16'd0;
      end
      ENUM_ST_SETUP, ENUM_ST_HOLD: begin
        reg_div_count <= 16'd0;
        if (reg_delay_left != 8'd0)
          reg_delay_left <= reg_delay_left - 8'd1;
      end
      ENUM_ST_DONE: begin
        reg_div_count <= 16'd0;
        reg_sclk <= reg_cpol;
        reg_cs_high_left <= reg_cs_high;
      end
      ENUM_ST_HIGH: begin
        if (reg_cs_high_left != 8'd0)
          reg_cs_high_left <= reg_cs_high_left - 8'd1;
      end
      default: begin
        // Serial phases OPCODE, ADDR, MODE, DUMMY and DATA.
        if (w_stall) begin
          reg_div_count <= reg_div_count;
        end else if (w_half_tick) begin
          reg_div_count <= 16'd0;
          if (w_sclk_toggle)
            reg_sclk <= ~reg_sclk;
        end else begin
          reg_div_count <= reg_div_count + 16'd1;
        end

        // Opcode, address and mode bits: count on sample edges, shift on shift edges.
        if ((reg_fsm_ctrl_current_state == ENUM_ST_OPCODE) ||
            (reg_fsm_ctrl_current_state == ENUM_ST_ADDR) ||
            (reg_fsm_ctrl_current_state == ENUM_ST_MODE)) begin
          if (w_phase_sample) begin
            if (reg_bits_left <= w_lane_count_6) begin
              reg_bits_left <= 6'd0;
              reg_phase_complete <= 1'b1;
            end else begin
              reg_bits_left <= reg_bits_left - w_lane_count_6;
            end
          end
          if (w_phase_shift) begin
            reg_first_shift <= 1'b0;
            if (!reg_first_shift)
              reg_phase_shift <= reg_lsb_first ? (reg_phase_shift >> w_lane_count) :
                                                 (reg_phase_shift << w_lane_count);
          end
        end

        // Dummy cycles are counted on sample edges.
        if ((reg_fsm_ctrl_current_state == ENUM_ST_DUMMY) && w_phase_sample) begin
          if (reg_dummy_left <= 8'd1) begin
            reg_dummy_left <= 8'd0;
            reg_phase_complete <= 1'b1;
          end else begin
            reg_dummy_left <= reg_dummy_left - 8'd1;
          end
        end

        // Data units are counted on sample edges for reads and writes.
        if ((reg_fsm_ctrl_current_state == ENUM_ST_DATA) && w_phase_sample) begin
          if (reg_cmd_rd)
            reg_rx_acc <= w_rx_acc_nxt;
          reg_unit_cnt <= reg_unit_cnt + w_lane_count_6;
        end
        if (w_unit_done) begin
          reg_unit_cnt <= 6'd0;
          reg_units_left <= reg_units_left - 16'd1;
          if (w_unit_last)
            reg_phase_complete <= 1'b1;
          if (reg_cmd_rd) begin
            reg_rx_acc <= 32'd0;
            if (w_rx_push_due) begin
              reg_rx_word <= 32'd0;
              reg_rx_byte_idx <= 2'd0;
              if (i_rx_full) begin
                // RX overflow: finish this unit, stop at the next shift edge (BUG-011).
                reg_rx_err_pulse <= 1'b1;
                reg_abort <= 1'b1;
              end else begin
                reg_rx_push_pulse <= 1'b1;
                reg_rx_data <= reg_word_mode ? w_rx_acc_nxt : w_rx_word_nxt;
              end
            end else begin
              reg_rx_word <= w_rx_word_nxt;
              reg_rx_byte_idx <= reg_rx_byte_idx + 2'd1;
            end
          end
        end

        // TX words shift on shift edges; the next word is loaded on the edge that ends one.
        if (w_data_wr && w_phase_shift) begin
          reg_tx_shift <= reg_lsb_first ? (reg_tx_shift >> w_lane_count) :
                                          (reg_tx_shift << w_lane_count);
          reg_tx_word_bits_left <= (reg_tx_word_bits_left <= w_lane_count_6) ? 6'd0 :
                                   (reg_tx_word_bits_left - w_lane_count_6);
        end
        if (o_tx_pop) begin
          reg_tx_shift <= w_tx_load_data;
          reg_tx_word_valid <= 1'b1;
          reg_tx_word_bits_left <= w_tx_word_bits;
        end
        if (w_tx_underflow_word || (w_phase_shift && reg_phase_complete && w_tx_underflow_entry &&
                                    (reg_fsm_ctrl_current_state != ENUM_ST_DATA))) begin
          reg_tx_word_valid <= 1'b0;
          reg_tx_err_pulse <= 1'b1;
          reg_abort <= 1'b1;
        end

        // Load the next phase on its entry edge.
        if (w_fsm_ctrl_nxt_state != reg_fsm_ctrl_current_state) begin
          reg_phase_complete <= 1'b0;
          case (w_fsm_ctrl_nxt_state)
            ENUM_ST_ADDR: begin
              if (reg_addr_bytes == 2'd1) begin
                reg_phase_shift <= reg_lsb_first ? {8'd0, reg_addr[23:0]} : {reg_addr[23:0], 8'd0};
                reg_bits_left <= LPARA_ADDR_3BYTE_BITS[5:0];
              end else begin
                reg_phase_shift <= reg_addr;
                reg_bits_left <= LPARA_ADDR_4BYTE_BITS[5:0];
              end
            end
            ENUM_ST_MODE: begin
              reg_phase_shift <= reg_lsb_first ? {24'd0, reg_mode_value} : {reg_mode_value, 24'd0};
              reg_bits_left <= {1'b0, reg_mode_count};
            end
            ENUM_ST_DATA: begin
              reg_unit_cnt <= 6'd0;
              reg_rx_acc <= 32'd0;
              reg_rx_word <= 32'd0;
              reg_rx_byte_idx <= 2'd0;
            end
            default: begin
              reg_phase_shift <= reg_phase_shift;
            end
          endcase
        end
      end
      endcase

      // The opcode phase is loaded at SETUP exit; in CPHA=1 its first edge must not shift.
      if ((reg_fsm_ctrl_current_state == ENUM_ST_SETUP) &&
          (w_fsm_ctrl_nxt_state == ENUM_ST_OPCODE)) begin
        reg_phase_shift <= reg_lsb_first ? {24'd0, reg_opcode} : {reg_opcode, 24'd0};
        reg_bits_left <= LPARA_BITS_PER_BYTE[5:0];
        reg_phase_complete <= 1'b0;
        reg_first_shift <= reg_cpha;
      end

      // Every path into HOLD applies the programmed CS hold; done only without an error.
      if (w_to_hold)
        reg_delay_left <= reg_cs_hold;
      if ((reg_fsm_ctrl_current_state == ENUM_ST_HOLD) && (w_fsm_ctrl_nxt_state == ENUM_ST_DONE))
        reg_done_pulse <= ~reg_abort;
    end
  end

endmodule
