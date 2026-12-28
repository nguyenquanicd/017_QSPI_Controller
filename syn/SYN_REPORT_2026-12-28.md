# QSPI synthesis report 2026-12-28

Pre-layout estimate of `m_qspi` made with the files in this folder, for the RTL with the RX sample delay (specification
0.20, REQ-MODE-012) and the four new registers. It replaces the timing and area values of `SYN_REPORT_2026-12-27.md`;
the explanation of the lint warnings stays in `SYN_REPORT_2026-12-26_r2.md`. It is not a sign-off: there is no wire
load, clock tree, process corner or scan insertion.

## How to reproduce

```sh
PYTHON=python3 sh syn/run_syn.sh def out/def      # also: xip, max
sh verification/tests/run_bug_tests.sh TC_TIMING_600 TC_FILELIST TC_SCAN_CONTROL
```

| Item | Value |
|---|---|
| Source list | `rtl/filelist.f` only, with `VLSIT_SYNTHESIS` defined |
| Tools | Yosys with the slang plugin, OSS CAD Suite 2026-12-20; timing by `syn/sta.py` |
| Library | FreePDK45 `gscl45nm.lib`, 1.1 V |
| Mode | Functional, `i_scan_mode` not a clock source |
| Limits | 1667 ps (600 MHz) and 15 cells per path, buffers and inverters included |

## Timing

Worst delay and largest number of cells for each clock, including paths from inputs and to outputs.

| Configuration | `i_clk_serial` | `i_clk_apb` | `i_clk_axi` | `i_clk_spi_tgt` | Over a limit |
|---|---|---|---|---|---|
| Default | 1132 ps / 14 | 936 ps / 11 | 801 ps / 13 | 864 ps / 10 | 0 |
| XIP window 16 MiB | 1045 ps / 13 | 1078 ps / 13 | 948 ps / 12 | 851 ps / 11 | 0 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1109 ps / 14 | 1098 ps / 13 | 1280 ps / 13 | 999 ps / 12 | 0 |

The longest path has 14 of the 15 permitted cells, and the smallest margin is 387 ps. The external SCLK has no
frequency target; only the cell count applies to `i_clk_spi_tgt`.

**FIFO write select.** The first version of this RTL had 16 cells on five APB paths into the storage of the target TX FIFO
in the largest configuration. `m_qspi_fifo_mem` now holds the write pointer as a registered one-hot select, as it already
did for the read pointer (BUG-039), so an accepted push passes no address decoder.

## Area

| Configuration | Flops | Cells | Area (µm²) | Flops before | Area before (µm²) | Change |
|---|---|---|---|---|---|---|
| Default | 4 202 | 20 183 | 80 256 | 4 009 | 77 184 | +4.0 % |
| XIP window 16 MiB | 5 808 | 27 278 | 109 782 | 5 569 | 105 849 | +3.7 % |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 14 537 | 70 998 | 275 668 | 14 058 | 268 319 | +2.7 % |

"Before" is the version 0.19 RTL. The increase is the delay line and its control, the new registers and the one-hot write
selects. The registers of the functions that are not in the RTL yet are included. Area is the sum of cell areas with the
buffers `sta.py` inserts. Leakage was not calculated again; the last values are in the report of 2026-12-23. Dynamic
power is not estimated.

## Lint and rule check

| Check | Result |
|---|---|
| Verilator 5.055 on `rtl/filelist.f` with `VLSIT_SYNTHESIS`, the synthesized view | 0 errors, 2 warnings (UNUSEDSIGNAL), unchanged |
| Verilator 5.055 on `rtl/filelist.f`, the simulation view | 0 errors, 19 warnings (12 BLKSEQ, 5 UNUSEDPARAM, 2 UNUSEDSIGNAL), unchanged |
| `vlsit_rtl_check.py check rtl/m_qspi*.sv --top m_qspi` | 0 errors, 0 warnings |

## Proof that `rx_delay = 0` keeps the function of version 0.19

The proof is made in three parts, because the parts have different register sets. All use the library cells of
`VLSIT_SYNTHESIS`.

| Part | Method | Result |
|---|---|---|
| `m_qspi_controller_engine` with `rx_delay` tied to 0, against version 0.19; 1 and 16 chip selects | SMT, base case of 7 cycles and induction over 5 cycles | Proven |
| Storage select of `m_qspi_fifo_mem`: the one-hot select always points to the write address of the shared FIFO; depth 2, 16 and 64 | SMT, base case and induction | Proven |
| Complete `m_qspi` around these two, against version 0.19, with the version 0.19 engine, register block and FIFO storage in both designs; default configuration | Yosys equivalence, 4 788 points | 0 unproven |
| The same with an XIP window of 16 MiB | Yosys equivalence, 6 632 points | 0 unproven |

The generated register block is not part of the proof: TEST-009 checks its reset values, masks and access errors. The
reset value of `rx_delay` is 0. The proof says nothing about `rx_delay` above 0, which TEST-018 checks.

| Negative control | Expected | Result |
|---|---|---|
| Engine that counts the words on the way also at delay 0 | Induction fails | Failed; the difference needs more than the 7 cycles of the base case |
| One-hot select compared with the next address | Fails | Base case and induction failed |
| Complete `m_qspi` with the read stall taken from the wrong FIFO level, XIP configuration | Not equivalent | 1 point unproven |
| Engine without the room check for words on the way, TEST-018, FIFO depth 2 | Test fails | 53 errors |
