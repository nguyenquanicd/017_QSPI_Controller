# QSPI synthesis report 2026-12-29

Pre-layout estimate of `m_qspi` made with the files in this folder, for the RTL whose hierarchy is prepared for the safety
mechanisms: `m_qspi_serial_core`, `m_qspi_rx_sampler` and `m_qspi_indirect_rsp` are new modules, and the engine and the
arbiter have an abort input that is tied to 0. It replaces the timing and area values of `SYN_REPORT_2026-12-28_r4.md`. The
report `SYN_REPORT_2026-12-28.md` explains the method, the source list, the tools and the limits, which are unchanged. It is
not a sign-off: there is no wire load, clock tree, process corner or scan insertion.

## Timing

Worst delay and largest number of cells between flops of the same clock. Paths from inputs, to outputs and from other clocks
were also checked; none is over a limit. Limits: 1667 ps (600 MHz) and 15 cells.

| Configuration | `i_clk_serial` | `i_clk_apb` | `i_clk_axi` | `i_clk_spi_tgt` | Over a limit |
|---|---|---|---|---|---|
| Default | 1118 ps / 14 | 967 ps / 13 | 800 ps / 11 | 907 ps / 12 | 0 |
| XIP window 16 MiB | 1088 ps / 14 | 1024 ps / 13 | 1012 ps / 12 | 914 ps / 11 | 0 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1229 ps / 13 | 1019 ps / 13 | 1307 ps / 13 | 1076 ps / 12 | 0 |

The worst delay and the largest number of cells can belong to different paths.

## Area

| Configuration | Flops | Cells | Area (µm²) | Flops before | Area before (µm²) | Change |
|---|---|---|---|---|---|---|
| Default | 4 290 | 20 668 | 82 240 | 4 290 | 82 289 | -0.1 % |
| XIP window 16 MiB | 5 885 | 27 692 | 111 527 | 5 885 | 111 591 | -0.1 % |
| Largest | 14 627 | 71 421 | 277 477 | 14 627 | 277 958 | -0.2 % |

"Before" is the RTL of `SYN_REPORT_2026-12-28_r4.md`.

## Lint and rule check

| Check | Result |
|---|---|
| Verilator on `rtl/filelist.f` with `VLSIT_SYNTHESIS`, the synthesized view | 0 errors, 4 warnings, the same as before |
| Verilator on `rtl/filelist.f`, the simulation view | 0 errors, 21 warnings, the same as before |
| `vlsit_rtl_check.py check rtl/m_qspi*.sv --top m_qspi` | 0 errors, 0 warnings |

## Proof that the function is unchanged

Equivalence check with Yosys (`equiv_make`, `equiv_struct`, `equiv_simple`, `equiv_induct`) of the complete `m_qspi` against
commit `8a88b55`. The modules whose files are unchanged and that do not belong to the serial core are black boxes: every
connection to them is compared, their content is not. Their parameters and connections in `m_qspi.sv` are unchanged.

| Configuration | Compared points | Not proven |
|---|---|---|
| Default | 2 325 | 0 |
| XIP window 16 MiB | 2 325 | 0 |
| Largest | 2 797 | 0 |

Three RTL copies with one deliberate fault each (abort not constant, two received bits swapped, wrong FIFO flag) fail the
check as expected. The proof covers the abort input at 0 only. The behavior with abort at 1 was simulated on
`m_qspi_serial_core` alone; no part of the IP can set it yet.
