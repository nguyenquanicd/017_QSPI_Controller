# -----------------------------------------------------------------------------------------------
# File        : m_qspi.sdc
# Design      : m_qspi (017_QSPI_Controller)
# Status      : CANDIDATE - written for the CDC review of 2026-12-23 from spec sections 7.1, 7.2
#               and 17.1 and from the RTL clock structure. Periods are placeholders: the spec leaves
#               every frequency TBD (DEC-005). The integrator replaces them with the SoC values
#               and reviews every exception (spec EXC-001).
# Method      : the four source clocks are mutually asynchronous. Instead of set_clock_groups
#               (which would also remove the bounds below), every inter-domain path is limited
#               with set_max_delay -datapath_only to one destination period and its hold check is
#               removed. That keeps bundled mailbox data and gray pointers skew-bounded.
# -----------------------------------------------------------------------------------------------

# ---- Primary clocks (placeholder periods, ns) ----
create_clock -name CLK_APB    -period 10.000 [get_ports i_clk_apb]
create_clock -name CLK_AXI    -period  5.000 [get_ports i_clk_axi]
create_clock -name CLK_SERIAL -period  5.000 [get_ports i_clk_serial]
create_clock -name CLK_TGT    -period 20.000 [get_ports i_clk_spi_tgt]

# ---- Controller SCLK output: reg_sclk toggles at most once per i_clk_serial cycle ----
create_generated_clock -name CLK_SCLK -source [get_ports i_clk_serial] -divide_by 2 \
  [get_ports o_clk_spi_ctrl]

# ---- Target sample/shift clocks: SCLK or inverted SCLK selected by latched CPOL/CPHA ----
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
# Domain sets: APB | AXI | SERIAL (+ SCLK) | TARGET (SCLK, inverted SCLK, sample, shift).
set QSPI_DOM(APB)    [get_clocks CLK_APB]
set QSPI_DOM(AXI)    [get_clocks CLK_AXI]
set QSPI_DOM(SERIAL) [get_clocks {CLK_SERIAL CLK_SCLK}]
set QSPI_DOM(TGT)    [get_clocks {CLK_TGT CLK_TGT_N CLK_TGT_SAMPLE_R CLK_TGT_SAMPLE_F CLK_TGT_SHIFT_R CLK_TGT_SHIFT_F}]
# Destination period used as the data-path bound (smallest period of the destination set).
set QSPI_PER(APB)    10.000
set QSPI_PER(AXI)     5.000
set QSPI_PER(SERIAL)  5.000
set QSPI_PER(TGT)    10.000
foreach src {APB AXI SERIAL TGT} {
  foreach dst {APB AXI SERIAL TGT} {
    if {$src ne $dst} {
      set_max_delay -datapath_only -from $QSPI_DOM($src) -to $QSPI_DOM($dst) $QSPI_PER($dst)
      set_false_path -hold -from $QSPI_DOM($src) -to $QSPI_DOM($dst)
    }
  }
}

# ---- Asynchronous inputs without a clock: target CS goes only to synchroniser cells ----
set_false_path -from [get_ports i_spi_cs_tgt_n] -to [get_pins -hierarchical *u_dont_touch_cfg_sync*/D]
