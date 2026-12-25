# QSPI synthesis report 2026-12-25

Pre-layout estimate of `m_qspi` made with the files in this folder. It answers review findings F-003 and
F-025, for the RTL of specification 0.16. It replaces the values of `SYN_REPORT_2026-12-23.md`. It is not a sign-off: there is no wire load, clock tree, process corner or scan insertion.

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
| Default | 1083 ps / 13 | 949 ps / 13 | 771 ps / 11 | 926 ps / 12 | 0 |
| XIP window 16 MiB | 1042 ps / 13 | 1034 ps / 13 | 951 ps / 13 | 916 ps / 12 | 0 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1251 ps / 13 | 1089 ps / 13 | 1307 ps / 13 | 1023 ps / 11 | 0 |

The external SCLK has no frequency target; only the cell count applies to `i_clk_spi_tgt`.

## Area

| Configuration | Flops | Cells | Area (µm²) |
|---|---|---|---|
| Default | 4 007 | 19 591 | 77 150 |
| XIP window 16 MiB | 5 567 | 26 534 | 105 966 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 14 056 | 69 481 | 268 468 |

Area is the sum of cell areas with the buffers `sta.py` inserts. Leakage was not calculated again; the last values
are in the report of 2026-12-23. Dynamic power is not estimated: it needs a workload and the target library.

## Lint and rule check

| Check | Result |
|---|---|
| Verilator 5.055 on `rtl/filelist.f` | 0 errors, 58 warnings (22 PINCONNECTEMPTY, 19 UNUSEDSIGNAL, 12 BLKSEQ, 5 UNUSEDPARAM); same counts as before |
| `vlsit_rtl_check.py check rtl/m_qspi*.sv --top m_qspi --existing-rtl` | 0 errors, 49 warnings, all HIE-02 |

The 84 errors and 39 warnings of the report of 2026-12-23 are fixed in the RTL; none is waived.

HIE-02 was added to the rule set on 2026-12-25: the IP top holds connections only. `m_qspi.sv` still has 49
places with an operator or a process, for example status and interrupt decode, the mailbox send control and the held
target settings. For existing RTL the rule keeps the hierarchy and asks for a report, so this logic was not moved.

## Proof that the rule fixes keep the function

- The rule fixes changed 11 submodules. Each was compared with its version before the fixes by Yosys equivalence
  checking, and all points were proven. `m_qspi_xip_rsp_pack` and `m_qspi_axi_xip` were proven under the condition that a
  valid response has an active burst, and that at most one step of a read is active. Both conditions were proven by
  induction from reset on the old RTL. Three copies with one deliberate fault each were reported as different.
- `m_qspi.sv` has no such proof: comments, named constants and the form of the parameter checks changed (`TC_TOP_PARAM`).
- The fixes of BUG-053 and BUG-054 were made after the proof and change the function right after reset on purpose, in
  `m_qspi_axi_xip` and `m_qspi_apb_decode`. The simulations cover them.
