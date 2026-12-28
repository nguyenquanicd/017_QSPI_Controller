# QSPI synthesis report 2026-12-28, revision 4

Pre-layout estimate of `m_qspi` made with the files in this folder, for the RTL with one synchronizer for each FIFO Gray
pointer and for the target chip select in the APB domain. It replaces the timing and area values of
`SYN_REPORT_2026-12-28_r3.md`. The report `SYN_REPORT_2026-12-28.md` explains the method, the source list, the tools and the
limits, which are unchanged. It is not a sign-off: there is no wire load, clock tree, process corner or scan insertion.

## Timing

Worst delay and largest number of cells for each clock, including paths from inputs, to outputs and from other clocks.
Limits: 1667 ps (600 MHz) and 15 cells.

| Configuration | `i_clk_serial` | `i_clk_apb` | `i_clk_axi` | `i_clk_spi_tgt` | Over a limit |
|---|---|---|---|---|---|
| Default | 1121 ps / 15 | 933 ps / 12 | 735 ps / 11 | 902 ps / 14 | 0 |
| XIP window 16 MiB | 1078 ps / 14 | 1022 ps / 13 | 998 ps / 12 | 912 ps / 11 | 0 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1135 ps / 15 | 1075 ps / 13 | 1298 ps / 13 | 1014 ps / 13 | 0 |

Two configurations now have a serial path with exactly 15 cells, the limit. The engine is unchanged; the mapping of its
paths differs a little from run to run of the optimizer because the netlist around it changed.

## Area

| Configuration | Flops | Cells | Area (µm²) | Flops before | Area before (µm²) | Change |
|---|---|---|---|---|---|---|
| Default | 4 290 | 20 715 | 82 289 | 4 292 | 82 525 | -0.3 % |
| XIP window 16 MiB | 5 885 | 27 775 | 111 591 | 5 887 | 111 572 | +0.0 % |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 14 627 | 71 604 | 277 958 | 14 634 | 277 908 | +0.0 % |

"Before" is the RTL of `SYN_REPORT_2026-12-28_r3.md`. The change removes possible disagreement between two copies, not area:
synthesis had already merged most of the equal flops. The final netlists contain no latch.

## Lint and rule check

| Check | Result |
|---|---|
| Verilator 5.055 on `rtl/filelist.f` with `VLSIT_SYNTHESIS`, the synthesized view | 0 errors, 4 warnings: 2 as before in the generated register file, 2 new |
| Verilator 5.055 on `rtl/filelist.f`, the simulation view | 0 errors, 21 warnings: 19 as before, 2 new |
| `vlsit_rtl_check.py check rtl/m_qspi*.sv --top m_qspi` | 0 errors, 0 warnings |

The two new warnings are `UNUSEDSIGNAL` for `i_clk_dst` and `i_rst_n_dst` in
`000_Common/rtl_lib/m_vlsit_afifo_cell_sync.sv`. The synchronizers inside the shared FIFO modules are set to bypass, and a
bypass needs no clock and no reset. They cannot be removed from this repository: the file belongs to the shared library, and
the ports are needed by every other cell type.

## Proof that the function is unchanged

Both parts use SMT with base case and induction. The two copies of the RTL before this change get the same synchronizer
delay, so the proof shows equal behaviour when the old copies agree.

| Part | Configurations | Result |
|---|---|---|
| `m_qspi_async_fifo`: flags, levels, pointers, memory write and read enables | Depth 2, 4, 16 and 64 with write thresholds from 1 to depth - 1 | Proven |
| `m_qspi_target_engine`: all outputs and registers | The only configuration; `i_scan_mode = 0` at the start | Proven |

For each part an RTL copy with one deliberate fault fails the proof as expected.
