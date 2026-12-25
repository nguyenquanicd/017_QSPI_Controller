# QSPI synthesis report 2026-12-26

Pre-layout estimate of `m_qspi` made with the files in this folder. It answers review findings F-003 and
F-025, for the RTL of specification 0.17. It replaces the values of `SYN_REPORT_2026-12-25.md`. It is not a sign-off: there is no wire load, clock tree, process corner or scan insertion.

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
| Default | 1024 ps / 13 | 1047 ps / 12 | 748 ps / 11 | 930 ps / 10 | 0 |
| XIP window 16 MiB | 1211 ps / 13 | 1131 ps / 13 | 936 ps / 13 | 902 ps / 10 | 0 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1049 ps / 13 | 1079 ps / 13 | 1280 ps / 13 | 1012 ps / 11 | 0 |

The external SCLK has no frequency target; only the cell count applies to `i_clk_spi_tgt`.

## Area

| Configuration | Flops | Cells | Area (µm²) |
|---|---|---|---|
| Default | 4 007 | 19 593 | 77 187 |
| XIP window 16 MiB | 5 567 | 26 407 | 105 845 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 14 056 | 69 637 | 268 563 |

Area is the sum of cell areas with the buffers `sta.py` inserts. Leakage was not calculated again; the last values
are in the report of 2026-12-23. Dynamic power is not estimated: it needs a workload and the target library.

## Lint and rule check

| Check | Result |
|---|---|
| Verilator 5.055 on `rtl/filelist.f` | 0 errors, 58 warnings (22 PINCONNECTEMPTY, 19 UNUSEDSIGNAL, 12 BLKSEQ, 5 UNUSEDPARAM); same counts as before |
| `vlsit_rtl_check.py check rtl/m_qspi*.sv --top m_qspi` | 0 errors, 0 warnings |

The 49 HIE-02 warnings of the report of 2026-12-25 are fixed: the logic of the top module moved into
`m_qspi_cfg_send`, `m_qspi_fifo_route`, `m_qspi_sts_irq`, `m_qspi_tgt_cfg` and `m_qspi_eng_route`. No finding is waived.

## Proof that the move keeps the function

The complete `m_qspi`, flattened and with the library cells of `VLSIT_SYNTHESIS`, was compared with the version of
2026-12-25 by Yosys equivalence checking. No assumption was used.

| Configuration, FIFO depth 2 | Compared points | Unproven |
|---|---|---|
| Default | 4 547 | 0 |
| XIP window 16 MiB | 4 576 | 0 |
| XIP, AXI address 64 / data 128 / ID 16, 16 chip selects | 5 148 | 0 |
| Default, with one deliberate fault in `m_qspi_sts_irq` | 4 547 | 2, both at the faulty signal |

Depth 2 keeps the proof short. The FIFO modules did not change; the simulations cover the other depths.
