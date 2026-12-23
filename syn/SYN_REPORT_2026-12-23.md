# QSPI synthesis report 2026-12-23

Pre-layout estimate of `m_qspi` made with the files in this folder. It answers review findings F-003 and
F-025. It is not a sign-off: there is no wire load, clock tree, process corner or scan insertion.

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
| Default | 1094 ps / 12 | 924 ps / 13 | 735 ps / 11 | 892 ps / 11 | 0 |
| XIP window 16 MiB | 1118 ps / 13 | 995 ps / 13 | 865 ps / 11 | 901 ps / 12 | 0 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1178 ps / 14 | 1124 ps / 13 | 1170 ps / 12 | 1027 ps / 12 | 0 |

The external SCLK has no frequency target; only the cell count applies to `i_clk_spi_tgt`.

## Area and power

| Configuration | Flops | Cells | Area (µm²) | Flop share of area | Leakage (mW) |
|---|---|---|---|---|---|
| Default | 4 001 | 19 460 | 76 875 | 47 % | 0.44 |
| XIP window 16 MiB | 5 553 | 26 432 | 105 710 | 48 % | 0.63 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 14 042 | 69 619 | 268 442 | 45 % | 1.41 |

Area is the sum of cell areas with the buffers `sta.py` inserts. Leakage is the sum of the Liberty values
before that buffering. Dynamic power is not estimated: it needs a workload and the target library.

## Lint and rule check

| Check | Result |
|---|---|
| Verilator 5.055 on `rtl/filelist.f` | 0 errors, 58 warnings (22 PINCONNECTEMPTY, 19 UNUSEDSIGNAL, 12 BLKSEQ, 5 UNUSEDPARAM); same as before v0.9 |
| `vlsit_rtl_check.py check rtl/m_qspi*.sv` | **Not clean:** 84 errors, 39 warnings. v0.9 adds none; the main branch before the 600 MHz work had 97 errors |

Rule errors by rule: COM-13 44, COM-09 14, P14 7, COM-07 6, R-019 5, FIL-05 3, FIL-06 2, ARI-05 1, CMT-05 1,
NAM-TBL 1. The largest group (COM-13) is about one register assigned by independent statements of the same
`always_ff`. Earlier documents quoted "0 errors, 19 warnings"; that result could not be reproduced with the
current checker.
