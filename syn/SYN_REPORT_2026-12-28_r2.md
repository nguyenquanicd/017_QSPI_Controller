# QSPI synthesis report 2026-12-28, revision 2

Pre-layout estimate of `m_qspi` made with the files in this folder, for the RTL with the RX sample delay and with the
commands without opcode, in one direction or full duplex (specification 0.20, REQ-MODE-012 to REQ-MODE-014). It replaces
the timing and area values of `SYN_REPORT_2026-12-28.md`. That report explains the method, the source list, the tools
and the limits, which are unchanged. It is not a sign-off: there is no wire load, clock tree, process corner or scan
insertion.

## Timing

Worst delay and largest number of cells for each clock, including paths from inputs and to outputs. Limits: 1667 ps
(600 MHz) and 15 cells.

| Configuration | `i_clk_serial` | `i_clk_apb` | `i_clk_axi` | `i_clk_spi_tgt` | Over a limit |
|---|---|---|---|---|---|
| Default | 1102 ps / 14 | 973 ps / 12 | 805 ps / 12 | 926 ps / 11 | 0 |
| XIP window 16 MiB | 1087 ps / 13 | 1024 ps / 13 | 961 ps / 11 | 882 ps / 12 | 0 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1173 ps / 14 | 1113 ps / 14 | 1287 ps / 13 | 995 ps / 12 | 0 |

## Area

| Configuration | Flops | Cells | Area (µm²) | Flops before | Area before (µm²) | Change |
|---|---|---|---|---|---|---|
| Default | 4 214 | 20 299 | 80 548 | 4 202 | 80 256 | +0.4 % |
| XIP window 16 MiB | 5 820 | 27 410 | 110 175 | 5 808 | 109 782 | +0.4 % |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 14 549 | 71 202 | 276 248 | 14 537 | 275 668 | +0.2 % |

"Before" is the RTL of `SYN_REPORT_2026-12-28.md`. The final netlists contain no latch.

## Lint and rule check

| Check | Result |
|---|---|
| Verilator 5.055 on `rtl/filelist.f` with `VLSIT_SYNTHESIS`, the synthesized view | 0 errors, 2 warnings, unchanged |
| Verilator 5.055 on `rtl/filelist.f`, the simulation view | 0 errors, 19 warnings, unchanged |
| `vlsit_rtl_check.py check rtl/m_qspi*.sv --top m_qspi` | 0 errors, 0 warnings |

## Proof that commands with an opcode keep their function

Both new bits, `no_opcode` and `duplex`, are 0.

| Part | Method | Result |
|---|---|---|
| `m_qspi_controller_engine` against the RTL before this step, for every value of `rx_delay`; 1 and 16 chip selects | SMT, base case of 7 cycles and induction over 5 cycles | Proven |
| Complete `m_qspi` around the engine against version 0.19, with the version 0.19 engine, register block and FIFO storage in both designs; default configuration | Yosys equivalence, 4 788 points | 0 unproven |
| The same with an XIP window of 16 MiB | Yosys equivalence, 6 632 points | 0 unproven |

The negative control, an engine that shifts on the wrong edge at the start of a phase, fails the induction as expected.
The generated register block is not part of the proof. The proof says nothing about commands with `no_opcode = 1`, which
TEST-019 checks.
