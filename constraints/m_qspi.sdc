# -----------------------------------------------------------------------------------------------
# File        : m_qspi.sdc
# Design      : m_qspi (017_QSPI_Controller)
# Status      : Block SDC (BUG-035). Written from spec sections 7.1, 7.2 and 17.1 and the RTL clock
#               structure. The IP limit is 600 MHz (DEC-005); the SoC may run slower, so the four
#               primary periods are Tcl variables the integrator sets before sourcing this file:
#                 QSPI_APB_PERIOD, QSPI_AXI_PERIOD, QSPI_SERIAL_PERIOD, QSPI_TGT_PERIOD (ns)
#               A variable left unset falls back to a default and prints a warning; sign-off
#               needs all four set. Every exception is reviewed at integration (spec 17.1.3).
# Method      : the four source clocks are mutually asynchronous. Instead of set_clock_groups
#               (which would also remove the bounds below), every inter-domain path is limited
#               with set_max_delay -datapath_only to one destination period and its hold check is
#               removed. That keeps bundled mailbox data and gray pointers skew-bounded.
# -----------------------------------------------------------------------------------------------

# ---- Primary clock periods (ns): integrator values, defaults only for early runs ----
foreach {qspi_var qspi_def} {QSPI_APB_PERIOD 10.0 QSPI_AXI_PERIOD 5.0 QSPI_SERIAL_PERIOD 5.0 \
                             QSPI_TGT_PERIOD 20.0} {
  if {![info exists $qspi_var]} {
    puts "WARNING: m_qspi.sdc: $qspi_var not set, using the default $qspi_def ns"
    set $qspi_var $qspi_def
  }
}

# ---- Functional mode: the scan controls are inactive (BUG-043) ----
# The scan muxes then pass the functional clocks and resets. Scan shift and capture need their own
# mode file from the SoC DFT flow: i_scan_mode = 1, clocks on i_clk_scan and the functional clock pins.
set_case_analysis 0 [get_ports i_scan_mode]

# ---- Primary clocks ----
create_clock -name CLK_APB    -period $QSPI_APB_PERIOD    [get_ports i_clk_apb]
create_clock -name CLK_AXI    -period $QSPI_AXI_PERIOD    [get_ports i_clk_axi]
create_clock -name CLK_SERIAL -period $QSPI_SERIAL_PERIOD [get_ports i_clk_serial]
create_clock -name CLK_TGT    -period $QSPI_TGT_PERIOD    [get_ports i_clk_spi_tgt]
# Target CS clocks the two TX-head state flops at the CS-active edge (BUG-036). One CS event per
# frame, so the SCLK period is a safe upper bound on its rate.
create_clock -name CLK_TGT_CS -period $QSPI_TGT_PERIOD    [get_ports i_spi_cs_tgt_n]

# ---- Controller SCLK output: reg_sclk toggles at most once per i_clk_serial cycle ----
create_generated_clock -name CLK_SCLK -source [get_ports i_clk_serial] -divide_by 2 \
  [get_ports o_clk_spi_ctrl]

# ---- Target sample/shift clocks: SCLK or inverted SCLK, selector from an APB flop ----
create_generated_clock -name CLK_TGT_N -source [get_ports i_clk_spi_tgt] -invert -combinational \
  [get_pins u_tgt_fifo_clk/u_dont_touch_sclk_inverter/ZN]
create_generated_clock -name CLK_TGT_SAMPLE_R -source [get_ports i_clk_spi_tgt] -combinational \
  -master_clock CLK_TGT [get_pins u_tgt_fifo_clk/u_dont_touch_sam_clk_mux/Z]
create_generated_clock -name CLK_TGT_SAMPLE_F -source [get_pins u_tgt_fifo_clk/u_dont_touch_sclk_inverter/ZN] \
  -combinational -master_clock CLK_TGT_N -add [get_pins u_tgt_fifo_clk/u_dont_touch_sam_clk_mux/Z]
create_generated_clock -name CLK_TGT_SHIFT_R -source [get_ports i_clk_spi_tgt] -combinational \
  -master_clock CLK_TGT [get_pins u_tgt_fifo_clk/u_dont_touch_tgt_clk_mux/Z]
create_generated_clock -name CLK_TGT_SHIFT_F -source [get_pins u_tgt_fifo_clk/u_dont_touch_sclk_inverter/ZN] \
  -combinational -master_clock CLK_TGT_N -add [get_pins u_tgt_fifo_clk/u_dont_touch_tgt_clk_mux/Z]
# Only one input of each clock mux is selected at a time.
set_clock_groups -logically_exclusive -group CLK_TGT_SAMPLE_R -group CLK_TGT_SAMPLE_F
set_clock_groups -logically_exclusive -group CLK_TGT_SHIFT_R  -group CLK_TGT_SHIFT_F

# ---- Asynchronous crossings: bounded data path, no hold check ----
# Domain sets: APB | AXI | SERIAL (+ SCLK) | TARGET (SCLK, inverted SCLK, sample, shift, CS).
set QSPI_DOM(APB)    [get_clocks CLK_APB]
set QSPI_DOM(AXI)    [get_clocks CLK_AXI]
set QSPI_DOM(SERIAL) [get_clocks {CLK_SERIAL CLK_SCLK}]
set QSPI_DOM(TGT)    [get_clocks {CLK_TGT CLK_TGT_N CLK_TGT_SAMPLE_R CLK_TGT_SAMPLE_F CLK_TGT_SHIFT_R CLK_TGT_SHIFT_F CLK_TGT_CS}]
# Destination bound: the smallest period of the destination set. The target domain uses both
# SCLK edges, so its bound is half the SCLK period.
set QSPI_PER(APB)    $QSPI_APB_PERIOD
set QSPI_PER(AXI)    $QSPI_AXI_PERIOD
set QSPI_PER(SERIAL) $QSPI_SERIAL_PERIOD
set QSPI_PER(TGT)    [expr {$QSPI_TGT_PERIOD / 2.0}]
foreach src {APB AXI SERIAL TGT} {
  foreach dst {APB AXI SERIAL TGT} {
    if {$src ne $dst} {
      set_max_delay -datapath_only -from $QSPI_DOM($src) -to $QSPI_DOM($dst) $QSPI_PER($dst)
      set_false_path -hold -from $QSPI_DOM($src) -to $QSPI_DOM($dst)
    }
  }
}
# Inside the target set, CS and SCLK have no fixed phase: the TX-head flops are written at CS fall
# and read from the first SCLK edge, so that path is bounded like a crossing (BUG-036).
set_max_delay -datapath_only -from [get_clocks CLK_TGT_CS] \
  -to [get_clocks {CLK_TGT_SAMPLE_R CLK_TGT_SAMPLE_F CLK_TGT_SHIFT_R CLK_TGT_SHIFT_F}] $QSPI_PER(TGT)
# CS rising clears the frame flops, which the target flops sample at the last SCLK edge. The external
# controller keeps at least half an SCLK period from that edge to CS rising (spec 6.6), so the CS path
# may be faster than the SCLK tree by at most that time (RDC review 2026-12-23, F-04). The path runs
# through the asynchronous clear pins of the frame flops: enable that arc in the STA tool, or add its
# clear-to-output delay to the margin.
set_min_delay [expr {-$QSPI_PER(TGT)}] -from [get_clocks CLK_TGT_CS] \
  -to [get_clocks {CLK_TGT_SAMPLE_R CLK_TGT_SAMPLE_F CLK_TGT_SHIFT_R CLK_TGT_SHIFT_F}]

# ---- Flash inputs and the RX sample delay (spec 6.6) ----
# The flash I/O delays depend on the datasheet, the pads and the board and stay with the integrator.
# With D = qspi_io_cfg.rx_delay and H = divisor + 1 the data of io_i is captured H + D serial cycles
# after the SCLK shift edge and has to stay until then. For the one D and H that firmware programs,
# with <max> and <min> the round trip from the SCLK pin of the IP back to io_i, that is:
#   set_input_delay -clock CLK_SERIAL -max <max> [get_ports {i_spi_io_i[*]}]
#   set_input_delay -clock CLK_SERIAL -min <min> [get_ports {i_spi_io_i[*]}] -add_delay
#   set_multicycle_path -setup [expr {H + D}] -from [get_ports {i_spi_io_i[*]}]
#   set_multicycle_path -hold  [expr {2 * H - 1}] -from [get_ports {i_spi_io_i[*]}]
# The data stays valid for one SCLK period, 2 x H cycles, which gives the hold multiplier.

# ---- Reset paths (RDC review 2026-12-23, F-05) ----
# The raw reset pins drive only the asynchronous pins of the reset synchronisers. Recovery and removal
# of the synchronised resets inside APB, AXI and SERIAL stay timed.
set_false_path -from [get_ports {i_rst_n_apb i_rst_n_axi i_rst_n_serial}]
# The target reset is released on i_clk_apb with no relation to SCLK. The target enable is 0 at that
# time (BUG-051), so every SCLK-clocked target flop holds its value and needs no recovery check. The
# two flops clocked by CS falling settle before the first SCLK edge (CDC-005). The enable flops,
# which use the same reset on i_clk_apb, stay timed.
set_false_path -through [get_pins u_rst_sync/u_dont_touch_scan_rst_target/Z] -to $QSPI_DOM(TGT)

# ---- Target CS as data: it goes only to library synchroniser cells (BUG-033) ----
set_false_path -from [get_ports i_spi_cs_tgt_n] \
  -to [get_pins -hierarchical {*u_dont_touch_cfg_sync*/D *u_dont_touch_cs_sync_apb/D}]
