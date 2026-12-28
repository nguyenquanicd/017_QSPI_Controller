# QSPI synthesis report 2026-12-28, revision 3

Pre-layout estimate of `m_qspi` made with the files in this folder, for the RTL with all functions of specification 0.20:
RX sample delay, commands without opcode, and FIFO levels with interrupts, DMA requests and SCLK wait (REQ-MODE-012 to
REQ-MODE-014, REQ-IF-006 to REQ-IF-008). It replaces the timing and area values of `SYN_REPORT_2026-12-28_r2.md`. The report
`SYN_REPORT_2026-12-28.md` explains the method, the source list, the tools and the limits, which are unchanged. It is not a
sign-off: there is no wire load, clock tree, process corner or scan insertion.

## Timing

Worst delay and largest number of cells for each clock, including paths from inputs, to outputs and from other clocks.
Limits: 1667 ps (600 MHz) and 15 cells.

| Configuration | `i_clk_serial` | `i_clk_apb` | `i_clk_axi` | `i_clk_spi_tgt` | Over a limit |
|---|---|---|---|---|---|
| Default | 1103 ps / 12 | 1018 ps / 12 | 812 ps / 11 | 869 ps / 11 | 0 |
| XIP window 16 MiB | 1209 ps / 13 | 1037 ps / 13 | 959 ps / 14 | 857 ps / 12 | 0 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1117 ps / 14 | 1046 ps / 13 | 1315 ps / 14 | 1103 ps / 12 | 0 |

The first version of the SCLK wait decided in the same cycle whether a phase may end and needed 18 cells. The wait
conditions are now registered one cycle ahead.

## Area

| Configuration | Flops | Cells | Area (µm²) | Flops before | Area before (µm²) | Change |
|---|---|---|---|---|---|---|
| Default | 4 292 | 20 850 | 82 525 | 4 214 | 80 548 | +2.5 % |
| XIP window 16 MiB | 5 887 | 27 741 | 111 572 | 5 820 | 110 175 | +1.3 % |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 14 634 | 71 548 | 277 908 | 14 549 | 276 248 | +0.6 % |

"Before" is the RTL of `SYN_REPORT_2026-12-28_r2.md`. The final netlists contain no latch.

## Lint and rule check

| Check | Result |
|---|---|
| Verilator 5.055 on `rtl/filelist.f` with `VLSIT_SYNTHESIS`, the synthesized view | 0 errors, 2 warnings, unchanged |
| Verilator 5.055 on `rtl/filelist.f`, the simulation view | 0 errors, 19 warnings, unchanged |
| `vlsit_rtl_check.py check rtl/m_qspi*.sv --top m_qspi` | 0 errors, 0 warnings |

## Proof that commands without SCLK wait keep their function

`qspi_cmd.sclk_wait` is 0. The new input for the RX FIFO room may have any value.

| Part | Method | Result |
|---|---|---|
| `m_qspi_controller_engine` against the RTL before this step; 1 and 16 chip selects | SMT, base case of 3 cycles and induction over 2 cycles | Proven |

The negative control, an engine with one deliberate fault, fails the induction as expected. The proof covers the engine
only. The levels, the interrupts, the DMA requests and commands with `sclk_wait = 1` are checked by TEST-020.
