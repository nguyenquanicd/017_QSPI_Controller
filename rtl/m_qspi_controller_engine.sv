/*
 * Project      : QSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Controller timing engine for Standard, Dual, Quad and QPI command phases.
 *                It serializes opcode/address/data, applies programmed SCLK and CS timing, and
 *                reports TX/RX FIFO faults without claiming flash-internal operation status.
 *                Every phase ends on the shift edge after its last sample edge, so IO and OE
 *                change only on shift edges (BUG-009). Standard format supports 4-32-bit words
 *                (BUG-010). Divider ticks, last-group flags, lane selects and the next phase are
 *                registered one cycle ahead of their use, so no path needs the divider compare,
 *                the phase end and the shifter in one clock (BUG-038).
 *                Serial inputs are sampled rx_delay clocks after the SCLK sample edge (DEC-022).
 *                The room check then counts the words still on their way to the receive FIFO.
 *                A command without opcode goes from CS setup to the data phase; in full duplex the
 *                TX and RX paths run in the same data phase (DEC-023).
 *                With sclk_wait an indirect command holds SCLK idle while the next word cannot be
 *                sent or stored, in place of a TX or RX error (DEC-024).
 *                i_abort is a level that lasts until reset. It raises CS, stops SCLK, ends every
 *                wait and phase, and reports the running command with fl_err and without done.
 *                i_tx_bad tells that the next TX word is there but wrong. The word counts as
 *                missing and the command ends with tx_err, also with sclk_wait.
 */
`timescale 1ns/1ps

module m_qspi_controller_engine #(
  // Parameter Description: number of active-low controller chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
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
  localparam logic [31:0] LPARA_WORD_LEN_M1_BYTE = 32'd7,
  // Clocks from the end of a received word at the sample stage to the FIFO fill flags, minus one:
  // two in this engine, one in the XIP path, one in the FIFO pointer and two in its level.
  localparam logic [31:0] LPARA_RX_SEEN_DLY = 32'd6,
  // Sample delay stages before the last one: a delay of 15 uses 14 of them.
  localparam logic [31:0] LPARA_RX_DLY_NUM = 32'd14,
  // Smallest delay that uses the delay stages; a delay of one is the output register alone.
  localparam logic [31:0] LPARA_RX_DLY_LINE_MIN = 32'd2,
  localparam logic [31:0] LPARA_RX_EVT_W = 32'd4,
  // IO2 and IO3 share one output enable value.
  localparam logic [31:0] LPARA_UPPER_IO_NUM = 32'd2,
  localparam logic [31:0] LPARA_IO_NUM = 32'd4
) (
  // Controller clock and reset
  input  wire                    i_clk_serial,
  input  wire                    i_rst_n_serial,

  // Request control and phase fields
  input  wire                    i_en,
  input  wire                    i_target_role,
  input  wire                    i_idle_cpol,
  input  wire                    i_abort,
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
  input  wire  [3:0]             i_rx_delay,
  input  wire  [7:0]             i_cmd_opcode,
  input  wire  [31:0]            i_cmd_addr,
  input  wire  [1:0]             i_cmd_addr_bytes,
  input  wire  [7:0]             i_cmd_mode_value,
  input  wire  [4:0]             i_cmd_mode_count,
  input  wire  [7:0]             i_cmd_dummy_cycles,
  input  wire                    i_cmd_rd,
  input  wire                    i_cmd_no_opcode,
  input  wire                    i_cmd_duplex,
  input  wire                    i_cmd_sclk_wait,
  input  wire  [5:0]             i_cmd_word_len_m1,
  input  wire  [15:0]            i_cmd_byte_count,

  // Controller TX/RX FIFO interfaces
  input  wire  [31:0]            i_tx_data,
  input  wire                    i_tx_empty,
  input  wire                    i_tx_bad,
  output logic                   o_tx_pop,
  input  wire                    i_rx_full,
  input  wire  [2:0]             i_rx_low,
  input  wire  [2:0]             i_rx_wait_low,
  output logic [31:0]            o_rx_data,
  output logic                   o_rx_push,

  // Receive sampler of the serial pads
  output logic                   o_smp_clr,
  output logic                   o_smp_en,
  output logic [2:0]             o_smp_lanes,
  output logic                   o_smp_lsb_first,
  input  wire  [31:0]            i_rx_acc,

  // Controller serial pads and status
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
  // CHECK tests the captured command (BUG-038); LOAD settles SCLK at the command CPOL while CS
  // is still high (BUG-023).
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
    ENUM_ST_LOAD   = 4'b1010,
    ENUM_ST_CHECK  = 4'b1011
  } ctrl_state_type_def;

  ctrl_state_type_def reg_fsm_ctrl_current_state;
  ctrl_state_type_def w_fsm_ctrl_nxt_state;
  ctrl_state_type_def w_seq_nxt_state;
  ctrl_state_type_def reg_seq_nxt_state;
  logic        reg_enter_data;
  logic        reg_enter_hold;
  logic        reg_enter_underflow;

  // Captured command.
  logic [15:0] reg_clk_divisor;
  logic [7:0]  reg_cs_setup;
  logic [7:0]  reg_cs_hold;
  logic [7:0]  reg_cs_high;
  logic [2:0]  reg_format;
  logic        reg_cpol;
  logic        reg_cpha;
  logic        reg_lsb_first;
  logic        reg_no_opcode;
  logic        reg_duplex;
  logic        reg_sclk_wait;
  logic        reg_tx_on;
  logic        reg_rx_on;
  logic [3:0]  reg_cs_sel;
  logic [3:0]  reg_rx_delay;
  logic [7:0]  reg_opcode;
  logic [31:0] reg_addr;
  logic [1:0]  reg_addr_bytes;
  logic [7:0]  reg_mode_value;
  logic [4:0]  reg_mode_count;
  logic [7:0]  reg_mode_msb;
  logic [5:0]  reg_word_len_m1;
  logic        reg_target_role;

  // Flags derived from the captured command; stable from the LOAD state on.
  logic        reg_word_mode;
  logic [5:0]  reg_unit_bits;
  logic        reg_has_addr;
  logic        reg_has_mode;
  logic        reg_has_dummy;
  logic        reg_has_data;
  logic        reg_mode_last;
  logic        reg_div_zero;
  logic        reg_rx_dly_zero;
  logic [2:0]  reg_opcode_lanes;
  logic [2:0]  reg_addr_lanes;
  logic [2:0]  reg_data_lanes;
  logic [PARA_NUM_CS-1:0] reg_cs_onehot_n;

  // Divider and edge look-ahead.
  logic [15:0] reg_div_left;
  logic        reg_tick;
  logic        reg_edge_sample;
  logic        reg_edge_lead;
  logic        reg_serial_phase;
  logic        reg_rx_stall;
  logic        reg_rx_word_start;
  logic        reg_rx_full;
  logic        reg_tx_empty;
  logic        reg_tx_bad;

  // Phase, unit and word accounting.
  logic [2:0]  reg_lanes;
  logic [3:0]  reg_oe;
  logic        reg_in_cmd;
  logic        reg_in_data;
  logic [7:0]  reg_delay_left;
  logic        reg_delay_zero;
  logic [7:0]  reg_cs_high_left;
  logic [7:0]  reg_dummy_left;
  logic        reg_dummy_last;
  logic [5:0]  reg_bits_left;
  logic        reg_bits_last;
  logic [31:0] reg_phase_load;
  logic [5:0]  reg_phase_load_bits;
  logic        reg_phase_load_last;
  logic [15:0] reg_units_left;
  logic reg_units_none;
  logic [15:0] reg_units_left_m1;
  logic        reg_units_last;
  logic [5:0]  reg_unit_cnt;
  logic        reg_unit_end;
  logic [31:0] reg_phase_shift;
  logic [31:0] reg_tx_load;
  logic [31:0] reg_tx_shift;
  logic        reg_tx_word_valid;
  logic [5:0]  reg_tx_word_bits_left;
  logic        reg_tx_word_last;
  logic        reg_tx_wait;
  logic        reg_wait_first;
  logic        reg_wait_rx;
  logic        reg_wait_tx;
  // RX sample delay: events of the sample edge {in data, sample, unit end, word end}.
  logic [LPARA_RX_DLY_NUM-1:0][LPARA_RX_EVT_W-1:0] reg_rx_evt_dly;
  logic [LPARA_RX_EVT_W-1:0] reg_rx_evt;
  logic        reg_rx_not_started;
  logic [1:0]  reg_sck_byte_idx;
  logic [LPARA_RX_SEEN_DLY-1:0] reg_rx_seen_dly;
  logic [1:0]  reg_rx_due;
  logic        reg_rx_fin;
  logic        reg_rx_fin_push;
  logic        reg_rx_push_due;
  logic [31:0] reg_rx_word;
  logic [1:0]  reg_rx_byte_idx;
  logic [31:0] reg_rx_data;
  logic        reg_rx_push_pulse;
  logic        reg_abort;
  logic        reg_rx_lost;
  logic        reg_phase_complete;
  logic        reg_first_shift;
  logic        reg_sclk;
  logic [PARA_NUM_CS-1:0] reg_cs_n;
  logic        reg_busy;
  logic        reg_done_pulse;
  logic        reg_fl_err_pulse;
  logic        reg_tx_err_pulse;
  logic        reg_rx_err_pulse;

  // Combinational decode.
  logic [2:0]  w_mode_lanes;
  logic        w_cmd_invalid;
  logic        w_plain_invalid;
  logic        w_cmd_accept;
  logic        w_stall;
  logic        w_wait_first;
  logic        w_wait_rx;
  logic        w_wait_word;
  logic        w_wait_shift;
  logic        w_tx_miss;
  logic        w_tx_late;
  logic        w_tx_wait_en;
  logic        w_tx_wait_nxt;
  logic        reg_wait_bad;
  logic        w_half_tick;
  logic        w_phase_sample;
  logic        w_phase_shift;
  logic        w_unit_done;
  logic        w_sck_word_end;
  logic [LPARA_RX_EVT_W-1:0] w_sck_evt;
  logic [LPARA_RX_EVT_W-1:0] w_rx_evt_tap;
  logic [LPARA_RX_EVT_W-1:0] w_rx_evt_line;
  logic        w_rx_in_data;
  logic        w_rx_sample;
  logic        w_rx_unit_done;
  logic        w_rx_unit_push;
  logic        w_rx_room_low;
  logic [1:0]  w_rx_low_sel;
  logic [1:0]  w_rx_wait_full;
  logic [1:0]  w_rx_due_one;
  logic [1:0]  w_rx_due_two;
  logic [1:0]  w_rx_due_three;
  logic        w_hold_done;
  logic        w_tx_word_end;
  logic        w_tx_underflow_word;
  logic        w_phase_exit;
  logic        w_shift_raw;
  logic        w_to_hold;
  logic        w_delay_done;
  logic        w_halt;
  logic        w_tx_pop;
  logic        reg_tx_pop;
  logic        w_seq_addr;
  logic        w_seq_mode;
  logic        w_seq_dummy;
  logic        w_setup_exit;
  logic        w_setup_abort;
  logic        w_plain_load;
  logic        w_plain_underflow;
  logic [31:0] w_rx_unit;
  logic [4:0]  w_rx_unit_shift;
  logic [31:0] w_rx_word_nxt;
  logic [3:0]  w_out_first;
  logic [3:0]  w_out_last;

  // The current-state register is isolated for FSM extraction and recoding.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_fsm_ctrl
    if (!i_rst_n_serial)
      reg_fsm_ctrl_current_state <= ENUM_ST_IDLE;
    else
      reg_fsm_ctrl_current_state <= w_fsm_ctrl_nxt_state;
  end

  // Command legality is decoded from the captured command in CHECK, before CS or SCLK can move.
  // Mode bits must fill whole lane groups and the word length must be legal (BUG-030, BUG-010).
  always_comb begin : p_com_cmd_check
    w_mode_lanes = LPARA_LANES_1[2:0];
    case (reg_format)
      LPARA_FMT_122[2:0]: w_mode_lanes = LPARA_LANES_2[2:0];
      LPARA_FMT_144[2:0], LPARA_FMT_QPI[2:0]: w_mode_lanes = LPARA_LANES_4[2:0];
      default: w_mode_lanes = LPARA_LANES_1[2:0];
    endcase
    // A command without opcode has a data phase only, on one lane; full duplex needs such a
    // command.
    w_plain_invalid = reg_no_opcode ? ((reg_format != LPARA_FMT_STD[2:0]) |
                                       (reg_addr_bytes != 2'd0) | (reg_mode_count != 5'd0) |
                                       (reg_dummy_left != 8'd0) | reg_units_none) :
                                      reg_duplex;
    w_cmd_invalid = i_abort | w_plain_invalid | (reg_format > LPARA_FMT_QPI[2:0]) |
                    ((reg_format != LPARA_FMT_STD[2:0]) & reg_target_role) |
                    ({1'b0, reg_cs_sel} >= PARA_NUM_CS[4:0]) | (reg_addr_bytes == 2'b11) |
                    ({27'd0, reg_mode_count} > LPARA_MODE_BITS_MAX) |
                    (w_mode_lanes[1] & reg_mode_count[0]) |
                    (w_mode_lanes[2] & (reg_mode_count[1:0] != 2'd0)) |
                    (reg_word_len_m1 < LPARA_WORD_LEN_M1_MIN[5:0]) |
                    (reg_word_len_m1 > LPARA_WORD_LEN_M1_MAX[5:0]) |
                    ((reg_word_len_m1 != LPARA_WORD_LEN_M1_BYTE[5:0]) &
                     (reg_format != LPARA_FMT_STD[2:0]));
    w_cmd_accept = i_cmd_valid & o_cmd_ready;
  end

  // Capture the whole command at the handshake; only the direction and word mode are decoded.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_cmd
    if (!i_rst_n_serial) begin
      reg_clk_divisor <= 16'd0;
      reg_cs_setup <= 8'd0;
      reg_cs_hold <= 8'd0;
      reg_cs_high <= 8'd0;
      reg_format <= LPARA_FMT_STD[2:0];
      reg_cpol <= 1'b0;
      reg_cpha <= 1'b0;
      reg_lsb_first <= 1'b0;
      reg_no_opcode <= 1'b0;
      reg_duplex <= 1'b0;
      reg_sclk_wait <= 1'b0;
      reg_tx_on <= 1'b1;
      reg_rx_on <= 1'b0;
      reg_word_mode <= 1'b0;
      reg_cs_sel <= 4'd0;
      reg_rx_delay <= 4'd0;
      reg_opcode <= 8'd0;
      reg_addr <= 32'd0;
      reg_addr_bytes <= 2'd0;
      reg_mode_value <= 8'd0;
      reg_mode_count <= 5'd0;
      reg_word_len_m1 <= LPARA_WORD_LEN_M1_BYTE[5:0];
      reg_target_role <= 1'b0;
    end else if (w_cmd_accept) begin
      reg_clk_divisor <= i_clk_divisor;
      reg_cs_setup <= i_cs_setup;
      reg_cs_hold <= i_cs_hold;
      reg_cs_high <= i_cs_high;
      reg_format <= i_cmd_format;
      reg_cpol <= i_cpol;
      reg_cpha <= i_cpha;
      reg_lsb_first <= i_lsb_first;
      reg_no_opcode <= i_cmd_no_opcode;
      reg_duplex <= i_cmd_duplex;
      reg_sclk_wait <= i_cmd_sclk_wait;
      reg_tx_on <= i_cmd_duplex | ~i_cmd_rd;
      reg_rx_on <= i_cmd_duplex | i_cmd_rd;
      // Decoded here, because a data-only command aligns its first TX word in CHECK.
      reg_word_mode <= (i_cmd_word_len_m1 != LPARA_WORD_LEN_M1_BYTE[5:0]);
      reg_cs_sel <= i_cs_sel;
      reg_rx_delay <= i_rx_delay;
      reg_opcode <= i_cmd_opcode;
      reg_addr <= i_cmd_addr;
      reg_addr_bytes <= i_cmd_addr_bytes;
      reg_mode_value <= i_cmd_mode_value;
      reg_mode_count <= i_cmd_mode_count;
      reg_word_len_m1 <= i_cmd_word_len_m1;
      reg_target_role <= i_target_role;
    end
  end

  // Static decodes of the captured command, registered in CHECK and used from LOAD on. The lane
  // selects are one-hot {4, 2, 1} lanes.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_cmd_flags
    if (!i_rst_n_serial) begin
      reg_unit_bits <= LPARA_BITS_PER_BYTE[5:0];
      reg_has_addr <= 1'b0;
      reg_has_mode <= 1'b0;
      reg_has_dummy <= 1'b0;
      reg_has_data <= 1'b0;
      reg_mode_last <= 1'b0;
      reg_mode_msb <= 8'd0;
      reg_div_zero <= 1'b0;
      reg_rx_dly_zero <= 1'b1;
      reg_opcode_lanes <= LPARA_LANES_1[2:0];
      reg_addr_lanes <= LPARA_LANES_1[2:0];
      reg_data_lanes <= LPARA_LANES_1[2:0];
      reg_cs_onehot_n <= '1;
    end else if (reg_fsm_ctrl_current_state == ENUM_ST_CHECK) begin
      reg_unit_bits <= reg_word_len_m1 + 6'd1;
      reg_has_addr <= (reg_addr_bytes != 2'd0);
      reg_has_mode <= (reg_mode_count != 5'd0);
      reg_has_dummy <= (reg_dummy_left != 8'd0);
      reg_has_data <= ~reg_units_none;
      reg_mode_last <= (reg_mode_count <= {2'd0, w_mode_lanes});
      // MSB-first order starts with bit mode_count-1 of the value (BUG-048): shift by 8 - count.
      // The count is 1 to 8 here, so the shift is the negated count modulo 8.
      reg_mode_msb <= reg_mode_value << (3'd0 - reg_mode_count[2:0]);
      reg_div_zero <= (reg_clk_divisor == 16'd0);
      reg_rx_dly_zero <= (reg_rx_delay == 4'd0);
      reg_opcode_lanes <= (reg_format == LPARA_FMT_QPI[2:0]) ? LPARA_LANES_4[2:0] :
                                                               LPARA_LANES_1[2:0];
      reg_addr_lanes <= w_mode_lanes;
      case (reg_format)
        LPARA_FMT_112[2:0], LPARA_FMT_122[2:0]: reg_data_lanes <= LPARA_LANES_2[2:0];
        LPARA_FMT_114[2:0], LPARA_FMT_144[2:0], LPARA_FMT_QPI[2:0]:
          reg_data_lanes <= LPARA_LANES_4[2:0];
        default: reg_data_lanes <= LPARA_LANES_1[2:0];
      endcase
      for (int idx = 0; idx < PARA_NUM_CS; idx++)
        reg_cs_onehot_n[idx] <= (reg_cs_sel != idx[3:0]);
    end
  end

  // Edge and phase events come from registered look-ahead flags only.
  always_comb begin : p_com_serial_events
    // A command waits for a missing TX word, but not for a word that is wrong. A word that turns
    // out to be wrong during the wait ends the command one cycle later; SCLK stands still then.
    w_tx_wait_en = reg_sclk_wait & ~reg_tx_bad;
    // XIP response backpressure holds SCLK idle before the first edge of a new RX word (BUG-020).
    w_stall = reg_rx_word_start & reg_edge_lead & reg_rx_stall;
    // SCLK wait of an indirect command (DEC-024). With CPHA = 1 the shift edge that starts a word
    // is the leading edge, so SCLK stops before it. With CPHA = 0 it is the trailing edge: SCLK
    // returns to idle and reg_tx_wait blocks the edge after it. Both wait at the idle level. Each
    // decision below takes only the wait that can fall on its own edge, to keep the paths short.
    w_wait_first = reg_wait_first & reg_enter_data;
    w_wait_rx = reg_wait_rx & reg_rx_word_start & reg_edge_lead;
    w_wait_word = w_wait_rx | (reg_wait_tx & reg_tx_word_valid & reg_tx_word_last &
                               ~reg_phase_complete);
    w_wait_shift = ~reg_edge_sample & (reg_in_data ? w_wait_word :
                                                     (w_wait_first & reg_phase_complete));
    w_half_tick = reg_tick & reg_serial_phase & ~w_stall & ~reg_tx_wait & ~w_wait_shift;
    w_phase_sample = reg_tick & reg_serial_phase & reg_edge_sample & ~w_stall & ~reg_tx_wait;
    w_phase_shift = w_half_tick & ~reg_edge_sample;
    // A stall never falls on the end of a command or, without sclk_wait, on a TX edge.
    w_shift_raw = reg_tick & reg_serial_phase & ~reg_edge_sample;
    // Data-unit accounting: a unit is a byte, or a word of reg_unit_bits in word mode.
    w_unit_done = reg_in_data & w_phase_sample & reg_unit_end;
    w_sck_word_end = w_unit_done & reg_rx_on & reg_rx_push_due;
    // TX word end is seen on the shift edge after its last sampled bit (BUG-012).
    // After an RX overflow in full duplex the command ends here and takes no further TX word.
    w_tx_word_end = w_shift_raw & reg_in_data & reg_tx_on & reg_tx_word_valid &
                    reg_tx_word_last & ~reg_phase_complete & ~reg_abort &
                    ~reg_wait_tx & ~w_wait_rx;
    w_tx_underflow_word = w_tx_word_end & reg_tx_empty & ~w_tx_wait_en;
    // A write that finds no TX word at DATA entry ends there without clocking a bit.
    w_phase_exit = w_shift_raw & ~reg_in_data & reg_phase_complete & ~w_wait_first;
    w_delay_done = reg_delay_zero;
    // First cycle of an abort in a command that has not reported its end yet.
    w_halt = i_abort & ~reg_abort & (reg_serial_phase |
                                     (reg_fsm_ctrl_current_state == ENUM_ST_LOAD) |
                                     (reg_fsm_ctrl_current_state == ENUM_ST_SETUP) |
                                     (reg_fsm_ctrl_current_state == ENUM_ST_HOLD));
    w_setup_exit = (reg_fsm_ctrl_current_state == ENUM_ST_SETUP) & w_delay_done & ~reg_abort &
                   ~i_abort & ~reg_wait_bad;
    w_setup_abort = (reg_fsm_ctrl_current_state == ENUM_ST_SETUP) &
                    ((w_delay_done & reg_abort) | i_abort);
    w_to_hold = (w_phase_exit & reg_enter_hold) |
                (w_shift_raw & reg_in_data & (reg_phase_complete | reg_abort)) |
                w_tx_underflow_word | w_setup_abort |
                ((i_abort | reg_wait_bad) & reg_serial_phase);
    // HOLD also waits until the last delayed sample of a read is taken.
    w_hold_done = w_delay_done & ~(w_rx_in_data & reg_rx_on) & ~reg_rx_not_started;
    // A data-only command takes its first TX word in LOAD, so the first bit is out when CS falls.
    // Without a word it ends after the CS setup time and clocks no bit.
    w_plain_load = (reg_fsm_ctrl_current_state == ENUM_ST_LOAD) & reg_no_opcode;
    w_plain_underflow = w_plain_load & reg_tx_on & reg_tx_empty & ~w_tx_wait_en;
    // A TX word is popped when DATA starts and when the previous word ends with units left. With
    // sclk_wait a missing word is popped as soon as it is there.
    w_tx_miss = w_tx_wait_en & reg_tx_empty &
                ((w_phase_exit & reg_enter_data & reg_tx_on) | w_tx_word_end |
                 (w_plain_load & reg_tx_on));
    w_tx_late = reg_tx_wait & ~reg_tx_empty;
    w_tx_pop = (w_phase_exit & reg_enter_data & reg_tx_on & ~(reg_sclk_wait & reg_tx_empty)) |
               (w_tx_word_end & ~reg_tx_empty) |
               (w_plain_load & reg_tx_on & ~reg_tx_empty) | w_tx_late;
  end

  // Next phase after the current one, in the fixed command order. It is registered in the first
  // cycle of a phase; a phase lasts at least two cycles, so it is ready at the phase end.
  always_comb begin : p_com_seq_nxt
    w_seq_nxt_state = ENUM_ST_HOLD;
    w_seq_addr = reg_has_addr & (reg_fsm_ctrl_current_state == ENUM_ST_OPCODE);
    w_seq_mode = reg_has_mode & ((reg_fsm_ctrl_current_state == ENUM_ST_OPCODE) |
                                 (reg_fsm_ctrl_current_state == ENUM_ST_ADDR));
    w_seq_dummy = reg_has_dummy & (reg_fsm_ctrl_current_state != ENUM_ST_DUMMY);
    w_tx_wait_nxt = reg_sclk_wait & ~i_tx_bad;
    casez ({w_seq_addr, w_seq_mode, w_seq_dummy, reg_has_data})
      4'b1???: w_seq_nxt_state = ENUM_ST_ADDR;
      4'b01??: w_seq_nxt_state = ENUM_ST_MODE;
      4'b001?: w_seq_nxt_state = ENUM_ST_DUMMY;
      4'b0001: w_seq_nxt_state = ENUM_ST_DATA;
      default: w_seq_nxt_state = ENUM_ST_HOLD;
    endcase
  end

  // Next-state logic: every serial phase ends on the shift edge after its last sample edge.
  always_comb begin : p_com_fsm_nxt
    w_fsm_ctrl_nxt_state = reg_fsm_ctrl_current_state;
    case (reg_fsm_ctrl_current_state)
      ENUM_ST_IDLE: begin
        if (w_cmd_accept)
          w_fsm_ctrl_nxt_state = ENUM_ST_CHECK;
      end
      ENUM_ST_CHECK: begin
        w_fsm_ctrl_nxt_state = ENUM_ST_LOAD;
        if (w_cmd_invalid)
          w_fsm_ctrl_nxt_state = ENUM_ST_IDLE;
      end
      ENUM_ST_LOAD: w_fsm_ctrl_nxt_state = ENUM_ST_SETUP;
      ENUM_ST_SETUP: begin
        if (w_setup_abort)
          w_fsm_ctrl_nxt_state = ENUM_ST_HOLD;
        else if (w_setup_exit) begin
          w_fsm_ctrl_nxt_state = ENUM_ST_OPCODE;
          if (reg_no_opcode)
            w_fsm_ctrl_nxt_state = ENUM_ST_DATA;
        end
      end
      ENUM_ST_OPCODE, ENUM_ST_ADDR, ENUM_ST_MODE, ENUM_ST_DUMMY: begin
        if (w_to_hold)
          w_fsm_ctrl_nxt_state = ENUM_ST_HOLD;
        else if (w_phase_exit)
          w_fsm_ctrl_nxt_state = reg_seq_nxt_state;
      end
      ENUM_ST_DATA: begin
        if (w_to_hold)
          w_fsm_ctrl_nxt_state = ENUM_ST_HOLD;
      end
      ENUM_ST_HOLD: begin
        if (w_hold_done)
          w_fsm_ctrl_nxt_state = ENUM_ST_DONE;
      end
      ENUM_ST_DONE: w_fsm_ctrl_nxt_state = ENUM_ST_HIGH;
      ENUM_ST_HIGH: begin
        if (reg_cs_high_left == 8'd0)
          w_fsm_ctrl_nxt_state = ENUM_ST_IDLE;
      end
      default: w_fsm_ctrl_nxt_state = ENUM_ST_IDLE;
    endcase
  end

  // CS is a registered output that changes on the same edge as the state: it falls on SETUP entry
  // and rises on HOLD exit (BUG-032), or at once on an abort.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_cs
    if (!i_rst_n_serial)
      reg_cs_n <= '1;
    else if (i_abort || ((reg_fsm_ctrl_current_state == ENUM_ST_HOLD) && w_hold_done))
      reg_cs_n <= '1;
    else if (reg_fsm_ctrl_current_state == ENUM_ST_LOAD)
      reg_cs_n <= reg_cs_onehot_n;
  end

  // Divider: reg_tick is high in the last cycle of each half period, one cycle for divisor 0.
  // reg_edge_sample tells which edge the next tick makes; reg_edge_lead is high while SCLK idles
  // at CPOL. All three rest in their phase-start value outside the serial phases.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_div
    if (!i_rst_n_serial) begin
      reg_div_left <= 16'd0;
      reg_tick <= 1'b0;
      reg_edge_sample <= 1'b1;
      reg_edge_lead <= 1'b1;
    end else if (reg_serial_phase && w_tx_late) begin
      // The first bit of a late word gets a full half period before the next edge.
      reg_div_left <= reg_clk_divisor;
      reg_tick <= reg_div_zero;
    end else begin
      casez ({reg_serial_phase, w_half_tick, reg_tick})
        3'b0??: begin
          reg_div_left <= reg_clk_divisor;
          reg_tick <= reg_div_zero;
          reg_edge_sample <= ~reg_cpha;
          reg_edge_lead <= 1'b1;
        end
        3'b11?: begin
          reg_div_left <= reg_clk_divisor;
          reg_tick <= reg_div_zero;
          reg_edge_sample <= ~reg_edge_sample;
          reg_edge_lead <= ~reg_edge_lead;
        end
        3'b100: begin
          reg_div_left <= reg_div_left - 16'd1;
          reg_tick <= (reg_div_left == 16'd1);
        end
        // The tick waits while SCLK is stopped.
        default: reg_tick <= reg_tick;
      endcase
    end
  end

  // Serial clock. In CPHA=1 the shift edge is a leading edge: it is produced only when another bit
  // follows, so SCLK is already idle on HOLD entry and before CS rises (BUG-021). On an abort SCLK
  // keeps its level and returns to idle in DONE, when CS is already HIGH.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_sclk
    if (!i_rst_n_serial) begin
      reg_sclk <= 1'b0;
    end else begin
      case (reg_fsm_ctrl_current_state)
        // Between commands SCLK rests at the programmed CSR polarity (BUG-023).
        ENUM_ST_IDLE: reg_sclk <= i_idle_cpol;
        // SCLK moves to the command polarity one cycle before CS falls (BUG-023).
        ENUM_ST_CHECK: reg_sclk <= w_cmd_invalid ? i_idle_cpol : reg_cpol;
        ENUM_ST_DONE: reg_sclk <= reg_cpol;
        default: begin
          if (w_half_tick && !(w_to_hold && reg_cpha) && !i_abort)
            reg_sclk <= ~reg_sclk;
        end
      endcase
    end
  end

  // Phase-dependent selects are loaded together with the state, so the pads and the counters see
  // registered one-hot lane selects and output enables.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_phase_sel
    if (!i_rst_n_serial) begin
      reg_seq_nxt_state <= ENUM_ST_HOLD;
      reg_enter_data <= 1'b0;
      reg_enter_hold <= 1'b0;
      reg_enter_underflow <= 1'b0;
      reg_serial_phase <= 1'b0;
      reg_in_cmd <= 1'b0;
      reg_in_data <= 1'b0;
      reg_lanes <= LPARA_LANES_1[2:0];
      reg_oe <= 4'b0000;
      reg_phase_load <= 32'd0;
      reg_phase_load_bits <= 6'd0;
      reg_phase_load_last <= 1'b0;
    end else begin
      reg_seq_nxt_state <= w_seq_nxt_state;
      reg_enter_data <= (w_seq_nxt_state == ENUM_ST_DATA) &
                        (~reg_tx_on | ~i_tx_empty | w_tx_wait_nxt);
      reg_enter_hold <= (w_seq_nxt_state == ENUM_ST_HOLD) |
                        ((w_seq_nxt_state == ENUM_ST_DATA) & reg_tx_on & i_tx_empty &
                         ~w_tx_wait_nxt);
      reg_enter_underflow <= (w_seq_nxt_state == ENUM_ST_DATA) & reg_tx_on & i_tx_empty &
                             ~w_tx_wait_nxt;
      // Payload of the next command phase: the address after OPCODE, the mode bits otherwise.
      if ((reg_fsm_ctrl_current_state == ENUM_ST_OPCODE) && reg_has_addr) begin
        if (reg_addr_bytes == 2'd1) begin
          reg_phase_load <= reg_lsb_first ? {8'd0, reg_addr[23:0]} : {reg_addr[23:0], 8'd0};
          reg_phase_load_bits <= LPARA_ADDR_3BYTE_BITS[5:0];
        end else begin
          reg_phase_load <= reg_addr;
          reg_phase_load_bits <= LPARA_ADDR_4BYTE_BITS[5:0];
        end
        reg_phase_load_last <= 1'b0;
      end else begin
        reg_phase_load <= reg_lsb_first ? {24'd0, reg_mode_value} : {reg_mode_msb, 24'd0};
        reg_phase_load_bits <= {1'b0, reg_mode_count};
        reg_phase_load_last <= reg_mode_last;
      end
      casez ({w_setup_exit, w_to_hold, w_phase_exit})
        3'b1??: begin
          reg_serial_phase <= 1'b1;
          reg_in_cmd <= ~reg_no_opcode;
          reg_lanes <= reg_opcode_lanes;
          reg_oe <= {{LPARA_UPPER_IO_NUM{reg_opcode_lanes[2]}}, ~reg_opcode_lanes[0], 1'b1};
        end
        3'b01?: begin
          reg_serial_phase <= 1'b0;
          reg_in_cmd <= 1'b0;
          reg_in_data <= 1'b0;
          reg_lanes <= LPARA_LANES_1[2:0];
          reg_oe <= 4'b0000;
        end
        3'b001: begin
          reg_in_cmd <= (reg_seq_nxt_state == ENUM_ST_ADDR) | (reg_seq_nxt_state == ENUM_ST_MODE);
          reg_in_data <= (reg_seq_nxt_state == ENUM_ST_DATA);
          case (reg_seq_nxt_state)
            ENUM_ST_DATA: begin
              reg_lanes <= reg_data_lanes;
              reg_oe <= reg_rx_on ? 4'b0000 :
                        {{LPARA_UPPER_IO_NUM{reg_data_lanes[2]}}, ~reg_data_lanes[0], 1'b1};
            end
            ENUM_ST_DUMMY: begin
              reg_lanes <= LPARA_LANES_1[2:0];
              reg_oe <= 4'b0000;
            end
            default: begin
              reg_lanes <= reg_addr_lanes;
              reg_oe <= {{LPARA_UPPER_IO_NUM{reg_addr_lanes[2]}}, ~reg_addr_lanes[0], 1'b1};
            end
          endcase
        end
        default: begin
          // The data phase of a data-only command begins with CS; SCLK starts after the setup time.
          if (w_plain_load) begin
            reg_in_data <= 1'b1;
            reg_oe <= 4'b0001;
          end
        end
      endcase
    end
  end

  // Opcode, address, mode and dummy phases: count on sample edges, shift on shift edges. A counter
  // changes at most every second cycle, so its registered last flag is ready for the next use.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_cmd_phase
    if (!i_rst_n_serial) begin
      reg_phase_shift <= 32'd0;
      reg_bits_left <= 6'd0;
      reg_bits_last <= 1'b0;
      reg_first_shift <= 1'b0;
      reg_dummy_left <= 8'd0;
      reg_dummy_last <= 1'b0;
    end else begin
      reg_bits_last <= (reg_bits_left <= {3'd0, reg_lanes});
      reg_dummy_last <= (reg_dummy_left <= 8'd1);
      if (w_cmd_accept)
        reg_dummy_left <= i_cmd_dummy_cycles;
      else if ((reg_fsm_ctrl_current_state == ENUM_ST_DUMMY) && w_phase_sample)
        reg_dummy_left <= reg_dummy_left - 8'd1;
      casez ({(reg_fsm_ctrl_current_state == ENUM_ST_SETUP), w_phase_exit, reg_in_cmd})
        3'b1??: begin
          // The opcode phase is loaded at SETUP exit; in CPHA=1 the first edge of a command must
          // not shift, also when the command starts with its data phase.
          reg_phase_shift <= reg_lsb_first ? {24'd0, reg_opcode} : {reg_opcode, 24'd0};
          reg_bits_left <= LPARA_BITS_PER_BYTE[5:0];
          reg_bits_last <= 1'b0;
          reg_first_shift <= reg_cpha;
        end
        3'b01?: begin
          reg_phase_shift <= reg_phase_load;
          reg_bits_left <= reg_phase_load_bits;
          reg_bits_last <= reg_phase_load_last;
          reg_first_shift <= 1'b0;
        end
        3'b001: begin
          if (w_phase_sample)
            reg_bits_left <= reg_bits_left - {3'd0, reg_lanes};
          if (w_phase_shift) begin
            reg_first_shift <= 1'b0;
            if (!reg_first_shift) begin
              case (reg_lanes)
                LPARA_LANES_4[2:0]: reg_phase_shift <= reg_lsb_first ? (reg_phase_shift >> LPARA_LANES_4) :
                                                                       (reg_phase_shift << LPARA_LANES_4);
                LPARA_LANES_2[2:0]: reg_phase_shift <= reg_lsb_first ? (reg_phase_shift >> LPARA_LANES_2) :
                                                                       (reg_phase_shift << LPARA_LANES_2);
                default:            reg_phase_shift <= reg_lsb_first ? (reg_phase_shift >> 1) :
                                                                       (reg_phase_shift << 1);
              endcase
            end
          end
        end
        default: begin
          if (w_phase_shift)
            reg_first_shift <= 1'b0;
        end
      endcase
    end
  end

  // Data units are counted on sample edges for reads and writes; phase_complete marks the last
  // sample edge of every serial phase.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_units
    if (!i_rst_n_serial) begin
      reg_units_left <= 16'd0;
      reg_units_none <= 1'b1;
      reg_units_left_m1 <= 16'd0;
      reg_units_last <= 1'b0;
      reg_unit_cnt <= 6'd0;
      reg_unit_end <= 1'b0;
      reg_phase_complete <= 1'b0;
      reg_abort <= 1'b0;
      reg_rx_lost <= 1'b0;
      reg_rx_word_start <= 1'b0;
    end else begin
      reg_units_last <= (reg_units_left == 16'd1);
      // Units are at least four cycles apart, so the decremented value is ready for each one.
      reg_units_left_m1 <= reg_units_left - 16'd1;
      // The flag is used in CHECK only, before the first unit is counted.
      if (w_cmd_accept)
        reg_units_none <= (i_cmd_byte_count == 16'd0);
      if (w_cmd_accept)
        reg_units_left <= i_cmd_byte_count;
      else if (w_unit_done)
        reg_units_left <= reg_units_left_m1;

      if (!reg_in_data || w_unit_done) begin
        reg_unit_cnt <= 6'd0;
        reg_unit_end <= 1'b0;
      end else begin
        reg_unit_end <= ((reg_unit_cnt + {3'd0, reg_lanes}) >= reg_unit_bits);
        if (w_phase_sample)
          reg_unit_cnt <= reg_unit_cnt + {3'd0, reg_lanes};
      end

      if (!reg_serial_phase || w_phase_exit)
        reg_phase_complete <= 1'b0;
      else if (w_phase_sample && ((reg_in_cmd && reg_bits_last) ||
               (reg_in_data && reg_unit_end && reg_units_last) ||
               (!reg_in_cmd && !reg_in_data && reg_dummy_last)))
        reg_phase_complete <= 1'b1;

      // RX overflow finishes the unit and stops at the next shift edge (BUG-011); a missing TX word
      // stops at once.
      if (w_cmd_accept)
        reg_abort <= 1'b0;
      else if ((w_rx_unit_push && reg_rx_full) || w_tx_underflow_word || w_plain_underflow ||
               (w_phase_exit && reg_enter_underflow) || w_halt || reg_wait_bad)
        reg_abort <= 1'b1;

      // Only an RX overflow drops the words after it: after a TX underflow in full duplex the words
      // already received are still stored.
      if (w_cmd_accept)
        reg_rx_lost <= 1'b0;
      else if (w_rx_unit_push && reg_rx_full)
        reg_rx_lost <= 1'b1;

      // High while the next leading edge starts a new RX word: the only place SCLK may stall.
      casez ({reg_in_data, w_sck_word_end, w_phase_sample})
        3'b0??: reg_rx_word_start <= (w_phase_exit & reg_enter_data & reg_rx_on) |
                                     (w_plain_load & reg_rx_on);
        3'b11?: reg_rx_word_start <= ~reg_units_last & ~reg_rx_full;
        3'b101: reg_rx_word_start <= 1'b0;
        default: reg_rx_word_start <= reg_rx_word_start;
      endcase
    end
  end

  // FIFO status is registered before use. A word lasts at least eight cycles, so the flags have
  // settled after a push or pop before they are used again.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_fifo_sts
    if (!i_rst_n_serial) begin
      reg_rx_stall <= 1'b0;
      reg_rx_full <= 1'b0;
      reg_tx_empty <= 1'b1;
      reg_tx_bad <= 1'b0;
      reg_wait_bad <= 1'b0;
      reg_wait_first <= 1'b0;
      reg_wait_rx <= 1'b0;
      reg_wait_tx <= 1'b0;
      reg_tx_load <= 32'd0;
    end else begin
      reg_rx_stall <= w_rx_room_low;
      reg_rx_full <= i_rx_full;
      reg_tx_empty <= i_tx_empty;
      reg_tx_bad <= i_tx_bad;
      reg_wait_bad <= reg_tx_wait & reg_tx_bad & ~reg_wait_bad;
      // The same two states for the shift edges of a CPHA = 1 command with sclk_wait.
      reg_wait_first <= reg_sclk_wait & reg_cpha &
                        ((reg_tx_on & i_tx_empty & ~i_tx_bad) | (reg_rx_on & w_rx_room_low));
      reg_wait_rx <= reg_sclk_wait & reg_cpha & w_rx_room_low;
      reg_wait_tx <= w_tx_wait_nxt & reg_cpha & reg_tx_on & i_tx_empty;
      // Byte mode keeps the little-endian byte order; word mode sends one right-aligned word.
      if (reg_lsb_first)
        reg_tx_load <= i_tx_data;
      else if (reg_word_mode)
        reg_tx_load <= i_tx_data << (~reg_word_len_m1[4:0]);
      else
        reg_tx_load <= {i_tx_data[7:0], i_tx_data[15:8], i_tx_data[23:16], i_tx_data[31:24]};
    end
  end

  // TX words shift on shift edges; the next word is loaded on the edge that ends one.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_tx
    if (!i_rst_n_serial) begin
      reg_tx_shift <= 32'd0;
      reg_tx_word_valid <= 1'b0;
      reg_tx_word_bits_left <= 6'd0;
      reg_tx_word_last <= 1'b0;
      reg_tx_wait <= 1'b0;
      reg_tx_pop <= 1'b0;
    end else begin
      // The FIFO pops one cycle after the word was taken; the next word is needed much later.
      reg_tx_pop <= w_tx_pop;
      // A word is due and missing: SCLK waits until it is there.
      if (w_tx_miss && !i_abort)
        reg_tx_wait <= 1'b1;
      else if (w_cmd_accept || w_tx_late || reg_wait_bad || i_abort)
        reg_tx_wait <= 1'b0;
      if (w_cmd_accept || w_tx_underflow_word)
        reg_tx_word_valid <= 1'b0;
      else if (w_tx_pop)
        reg_tx_word_valid <= 1'b1;
      if (w_tx_pop) begin
        reg_tx_shift <= reg_tx_load;
        reg_tx_word_bits_left <= reg_word_mode ? reg_unit_bits : LPARA_TX_WORD_BITS[5:0];
        reg_tx_word_last <= 1'b0;
      end else begin
        reg_tx_word_last <= (reg_tx_word_bits_left <= {3'd0, reg_lanes});
        if (reg_in_data && w_shift_raw && !reg_first_shift && !reg_tx_wait && !w_wait_word) begin
          case (reg_lanes)
            LPARA_LANES_4[2:0]: reg_tx_shift <= reg_lsb_first ? (reg_tx_shift >> LPARA_LANES_4) :
                                                                (reg_tx_shift << LPARA_LANES_4);
            LPARA_LANES_2[2:0]: reg_tx_shift <= reg_lsb_first ? (reg_tx_shift >> LPARA_LANES_2) :
                                                                (reg_tx_shift << LPARA_LANES_2);
            default:            reg_tx_shift <= reg_lsb_first ? (reg_tx_shift >> 1) :
                                                                (reg_tx_shift << 1);
          endcase
          reg_tx_word_bits_left <= reg_tx_word_bits_left - {3'd0, reg_lanes};
        end
      end
    end
  end

  // RX sample delay: the events of the sample edge are delayed, not the data (DEC-022). SCLK, CS,
  // TX data and output enables never use the delayed events.
  always_comb begin : p_com_rx_delay
    w_rx_wait_full = 2'b00;
    w_rx_low_sel = 2'b00;
    w_sck_evt = {reg_in_data, w_phase_sample, w_unit_done & reg_rx_on, w_sck_word_end};
    {w_rx_in_data, w_rx_sample, w_rx_unit_done, w_rx_unit_push} = reg_rx_dly_zero ? w_sck_evt :
                                                                                    reg_rx_evt;
    // The events of this cycle are late, so they join after the selection of the delay line. They
    // are taken for a delay of 0 or 1; every other delay has its own entry in the line.
    w_rx_evt_line = '0;
    for (int idx = 0; idx < LPARA_RX_DLY_NUM; idx++) begin
      if ({28'd0, reg_rx_delay} == (idx + LPARA_RX_DLY_LINE_MIN))
        w_rx_evt_line = w_rx_evt_line | reg_rx_evt_dly[idx];
    end
    w_rx_evt_tap = w_rx_evt_line | (w_sck_evt & {LPARA_RX_EVT_W{(reg_rx_delay[3:1] == 3'd0)}});
    // Without a delay at most one finished word is missing in the fill flags, and bit 0 allows for
    // it. With a delay every missing word needs one more free entry. A word that ends now counts at
    // once, because with CPHA = 1 the next word can start one cycle later.
    // The word end is the latest signal here, so both results are ready and it only selects.
    // Index 0 is without and index 1 with a word that ends now.
    w_rx_due_one   = {1'b1, (reg_rx_due != 2'd0)};
    w_rx_due_two   = {(reg_rx_due != 2'd0), reg_rx_due[1]};
    w_rx_due_three = {reg_rx_due[1], (&reg_rx_due)};
    // Room for an indirect word with sclk_wait is counted exactly, with and without a delay: the
    // FIFO fills to its last entry, because software or a DMA may wait for a full FIFO (DEC-024).
    for (int idx = 0; idx < 2; idx++) begin
      w_rx_wait_full[idx] = i_rx_full | (w_rx_due_one[idx] & i_rx_wait_low[0]) |
                            (w_rx_due_two[idx] & i_rx_wait_low[1]) |
                            (w_rx_due_three[idx] & i_rx_wait_low[2]);
      w_rx_low_sel[idx] = i_rx_low[0] |
                          (~reg_rx_dly_zero & ((w_rx_due_two[idx] & i_rx_low[1]) |
                                               (w_rx_due_three[idx] & i_rx_low[2]))) |
                          (reg_sclk_wait & w_rx_wait_full[idx]);
    end
    w_rx_room_low = w_sck_word_end ? w_rx_low_sel[1] : w_rx_low_sel[0];
  end

  // Delay line of rx_delay cycles in total. The tap is registered, so the sample path has one mux.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_rx_delay
    if (!i_rst_n_serial) begin
      reg_rx_evt_dly <= '0;
      reg_rx_evt <= '0;
      reg_rx_not_started <= 1'b0;
    end else begin
      // The data phase of a read has begun and its delayed copy has not. A short phase can end
      // before that, and CS must still wait for its samples. Without a delay this never happens.
      reg_rx_not_started <= ~w_rx_in_data & (reg_rx_not_started | (reg_in_data & reg_rx_on));
      // The last sample of a command is stored before the next one is accepted. The older events
      // still in the line are dropped, because a longer delay of the next command would reach them.
      if (w_cmd_accept) begin
        reg_rx_evt_dly <= '0;
        reg_rx_evt <= '0;
      end else begin
        reg_rx_evt_dly <= {reg_rx_evt_dly[LPARA_RX_DLY_NUM-2:0], w_sck_evt};
        reg_rx_evt <= w_rx_evt_tap;
      end
    end
  end

  // Words whose clocks have ended and that the FIFO fill flags do not show yet. A word lasts at
  // least eight cycles and is missing for at most 21, so the count never passes three.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_rx_due
    if (!i_rst_n_serial) begin
      reg_rx_seen_dly <= '0;
      reg_rx_due <= 2'd0;
    end else begin
      reg_rx_seen_dly <= {reg_rx_seen_dly[LPARA_RX_SEEN_DLY-2:0], w_rx_unit_push};
      case ({w_sck_word_end, reg_rx_seen_dly[LPARA_RX_SEEN_DLY-1]})
        2'b10: reg_rx_due <= reg_rx_due + 2'd1;
        2'b01: reg_rx_due <= reg_rx_due - 2'd1;
        default: reg_rx_due <= reg_rx_due;
      endcase
    end
  end

  // Byte position of the unit on the SCLK side: it decides the word end before the delay. Four
  // bytes fill a word, so the counter returns to zero by itself.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_sck_byte
    if (!i_rst_n_serial) begin
      reg_sck_byte_idx <= 2'd0;
      reg_rx_push_due <= 1'b0;
    end else begin
      reg_rx_push_due <= reg_word_mode | (reg_sck_byte_idx == LPARA_BYTE_LAST_IDX[1:0]) |
                         (reg_units_left == 16'd1);
      if (w_cmd_accept)
        reg_sck_byte_idx <= 2'd0;
      else if (w_unit_done)
        reg_sck_byte_idx <= reg_sck_byte_idx + 2'd1;
    end
  end

  // The bits are collected in m_qspi_rx_sampler, outside this module. The finished unit is aligned
  // and packed in the cycle after its last sample, before the next sample edge.
  always_comb begin : p_com_rx_map
    o_smp_clr = ~w_rx_in_data | reg_rx_fin;
    o_smp_en = w_rx_sample;
    o_smp_lanes = reg_data_lanes;
    o_smp_lsb_first = reg_lsb_first;
    // Only a unit that comes LSB first is aligned; the shift is zero for the other order.
    w_rx_unit_shift = ~reg_word_len_m1[4:0] & {5{reg_lsb_first}};
    w_rx_unit = i_rx_acc >> w_rx_unit_shift;
    w_rx_word_nxt = reg_rx_word;
    w_rx_word_nxt[(reg_rx_byte_idx * LPARA_BITS_PER_BYTE) +: LPARA_BITS_PER_BYTE] =
      w_rx_unit[7:0];
  end

  // Unit and word assembly and the push to the FIFO, one step per cycle.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_rx
    if (!i_rst_n_serial) begin
      reg_rx_fin <= 1'b0;
      reg_rx_fin_push <= 1'b0;
      reg_rx_word <= 32'd0;
      reg_rx_byte_idx <= 2'd0;
      reg_rx_data <= 32'd0;
      reg_rx_push_pulse <= 1'b0;
    end else begin
      // Units that end after an overflow are dropped.
      reg_rx_fin <= w_rx_unit_done;
      reg_rx_fin_push <= w_rx_unit_push & ~reg_rx_full & ~reg_rx_lost;
      reg_rx_push_pulse <= reg_rx_fin_push;
      if (reg_rx_fin_push)
        reg_rx_data <= reg_word_mode ? w_rx_unit : w_rx_word_nxt;
      if (w_cmd_accept || reg_rx_fin_push) begin
        reg_rx_word <= 32'd0;
        reg_rx_byte_idx <= 2'd0;
      end else if (reg_rx_fin) begin
        reg_rx_word <= w_rx_word_nxt;
        reg_rx_byte_idx <= reg_rx_byte_idx + 2'd1;
      end
    end
  end

  // CS setup, hold and inactive delays, and the status pulses.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_ctrl_sts
    if (!i_rst_n_serial) begin
      reg_delay_left <= 8'd0;
      reg_delay_zero <= 1'b1;
      reg_cs_high_left <= 8'd0;
      reg_busy <= 1'b0;
      reg_done_pulse <= 1'b0;
      reg_fl_err_pulse <= 1'b0;
      reg_tx_err_pulse <= 1'b0;
      reg_rx_err_pulse <= 1'b0;
    end else begin
      // Every path into HOLD applies the programmed CS hold.
      casez ({(reg_fsm_ctrl_current_state == ENUM_ST_LOAD), w_to_hold, w_delay_done})
        3'b1??: reg_delay_left <= reg_cs_setup;
        3'b01?: reg_delay_left <= reg_cs_hold;
        3'b000: reg_delay_left <= reg_delay_left - 8'd1;
        default: reg_delay_left <= reg_delay_left;
      endcase
      // The zero flag is computed with the count, because many decisions wait for it.
      casez ({(reg_fsm_ctrl_current_state == ENUM_ST_LOAD), w_to_hold, w_delay_done})
        3'b1??: reg_delay_zero <= (reg_cs_setup == 8'd0);
        3'b01?: reg_delay_zero <= (reg_cs_hold == 8'd0);
        3'b000: reg_delay_zero <= (reg_delay_left == 8'd1);
        default: reg_delay_zero <= reg_delay_zero;
      endcase
      if (reg_fsm_ctrl_current_state == ENUM_ST_DONE)
        reg_cs_high_left <= reg_cs_high;
      else if (reg_cs_high_left != 8'd0)
        reg_cs_high_left <= reg_cs_high_left - 8'd1;
      // A rejected command never raises busy; done is reported only without an error.
      if (reg_fsm_ctrl_current_state == ENUM_ST_CHECK)
        reg_busy <= ~w_cmd_invalid;
      else if ((reg_fsm_ctrl_current_state == ENUM_ST_HIGH) && (reg_cs_high_left == 8'd0))
        reg_busy <= 1'b0;
      reg_done_pulse <= (reg_fsm_ctrl_current_state == ENUM_ST_HOLD) & w_hold_done & ~reg_abort &
                        ~i_abort;
      reg_fl_err_pulse <= ((reg_fsm_ctrl_current_state == ENUM_ST_CHECK) & w_cmd_invalid) | w_halt;
      reg_tx_err_pulse <= w_tx_underflow_word | w_plain_underflow | (reg_wait_bad & ~i_abort) |
                          (w_phase_exit & reg_enter_underflow);
      reg_rx_err_pulse <= w_rx_unit_push & reg_rx_full & ~reg_rx_lost;
    end
  end

  // Drive the current phase's active lanes. The receiver owns IO1 for standard reads.
  always_comb begin : p_com_serial_pads
    o_clk_spi_ctrl = reg_sclk;
    o_spi_cs_ctrl_n = reg_cs_n;
    o_spi_io_oe = reg_oe;
    // Only the nibble at either end of the shifter can reach the pads.
    w_out_first = reg_phase_shift[31:28];
    w_out_last = reg_phase_shift[3:0];
    if (reg_in_data) begin
      // A data-only receive command drives IO0 HIGH.
      w_out_first = reg_tx_word_valid ? reg_tx_shift[31:28] : {LPARA_IO_NUM{reg_no_opcode}};
      w_out_last = reg_tx_word_valid ? reg_tx_shift[3:0] : {LPARA_IO_NUM{reg_no_opcode}};
    end
    o_spi_io_o = 4'b0000;
    case (reg_lanes)
      LPARA_LANES_2[2:0]: o_spi_io_o[1:0] = reg_lsb_first ? w_out_last[1:0] : w_out_first[3:2];
      LPARA_LANES_4[2:0]: o_spi_io_o[3:0] = reg_lsb_first ? w_out_last : w_out_first;
      default:            o_spi_io_o[0]   = reg_lsb_first ? w_out_last[0] : w_out_first[3];
    endcase
  end

  // Handshake, status and request pulses are driven from registered state.
  always_comb begin : p_com_ctrl_out
    o_cmd_ready = i_en & ~i_target_role & ~i_abort & (reg_fsm_ctrl_current_state == ENUM_ST_IDLE);
    o_busy = reg_busy;
    o_done = reg_done_pulse;
    o_fl_err = reg_fl_err_pulse;
    o_tx_err = reg_tx_err_pulse;
    o_rx_err = reg_rx_err_pulse;
    o_tx_pop = reg_tx_pop;
    o_rx_push = reg_rx_push_pulse;
    o_rx_data = reg_rx_data;
  end

endmodule
