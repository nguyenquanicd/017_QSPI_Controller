# QSPI synthesis report 2026-12-27

Pre-layout estimate of `m_qspi` made with the files in this folder, for the RTL of specification 0.19 (BUG-055). It
replaces the timing and area values of `SYN_REPORT_2026-12-26_r2.md`; the explanation of the lint warnings stays there.
It is not a sign-off: there is no wire load, clock tree, process corner or scan insertion.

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
| Default | 1074 ps / 13 | 927 ps / 11 | 759 ps / 11 | 900 ps / 13 | 0 |
| XIP window 16 MiB | 1197 ps / 13 | 1140 ps / 13 | 952 ps / 12 | 873 ps / 11 | 0 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1042 ps / 14 | 1064 ps / 13 | 1315 ps / 13 | 1014 ps / 11 | 0 |

The external SCLK has no frequency target; only the cell count applies to `i_clk_spi_tgt`. The changed logic is in
`i_clk_apb` only; the small differences in the other clocks come from the mapping tool.

## Area

| Configuration | Flops | Cells | Area (µm²) | Flops before |
|---|---|---|---|---|
| Default | 4 009 | 19 552 | 77 184 | 4 007 |
| XIP window 16 MiB | 5 569 | 26 431 | 105 849 | 5 567 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 14 058 | 69 415 | 268 319 | 14 056 |

The two new flops are the delayed target enable in `m_qspi_sts_irq`. Area is the sum of cell areas with the buffers
`sta.py` inserts. Leakage was not calculated again; the last values are in the report of 2026-12-23. Dynamic power is
not estimated.

## Lint and rule check

| Check | Result |
|---|---|
| Verilator 5.055 on `rtl/filelist.f` with `VLSIT_SYNTHESIS`, the synthesized view | 0 errors, 2 warnings (UNUSEDSIGNAL), unchanged |
| Verilator 5.055 on `rtl/filelist.f`, the simulation view | 0 errors, 19 warnings (12 BLKSEQ, 5 UNUSEDPARAM, 2 UNUSEDSIGNAL), unchanged |
| `vlsit_rtl_check.py check rtl/m_qspi*.sv --top m_qspi` | 0 errors, 0 warnings |

## Proof that the fix of BUG-055 keeps the function

The complete `m_qspi`, flattened and with the library cells of `VLSIT_SYNTHESIS`, was compared with the RTL before the
fix by Yosys equivalence checking. No assumption was used. The proof covers operation without a fault; the reaction to
a fault is tested by `TC_TOP_TGT_FAULT`.

| Compared with the RTL before the fix, FIFO depth 2 | Compared points | Unproven |
|---|---|---|
| Fixed RTL, default configuration | 4 492 | 0 |
| Fixed RTL, XIP window 16 MiB | 4 520 | 0 |
| Negative control: events gated with the undelayed target enable | 4 492 | 3 |

The negative control is the simpler gate that was proposed first. It loses frame events when `qspi_ctrl` is written at
the end of a frame, and `TC_TOP_TGT_EN_EDGE` fails with it.
