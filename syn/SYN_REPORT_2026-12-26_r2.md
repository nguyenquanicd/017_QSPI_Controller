# QSPI synthesis report 2026-12-26, second issue

Pre-layout estimate of `m_qspi` made with the files in this folder. It answers review findings F-003 and
F-025, for the RTL of specification 0.18. It replaces the values of `SYN_REPORT_2026-12-26.md`. It is not a sign-off: there is no wire load, clock tree, process corner or scan insertion.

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
| Default | 1068 ps / 13 | 953 ps / 11 | 762 ps / 11 | 895 ps / 11 | 0 |
| XIP window 16 MiB | 1155 ps / 13 | 1105 ps / 13 | 935 ps / 11 | 922 ps / 12 | 0 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1232 ps / 14 | 1052 ps / 13 | 1305 ps / 13 | 1008 ps / 11 | 0 |

The external SCLK has no frequency target; only the cell count applies to `i_clk_spi_tgt`.

## Area

| Configuration | Flops | Cells | Area (µm²) |
|---|---|---|---|
| Default | 4 007 | 19 587 | 77 152 |
| XIP window 16 MiB | 5 567 | 26 395 | 105 784 |
| Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 14 056 | 69 594 | 268 457 |

Area is the sum of cell areas with the buffers `sta.py` inserts. Leakage was not calculated again; the last values
are in the report of 2026-12-23. Dynamic power is not estimated: it needs a workload and the target library.

## Lint and rule check

| Check | Result |
|---|---|
| Verilator 5.055 on `rtl/filelist.f` with `VLSIT_SYNTHESIS`, the synthesized view | 0 errors, 2 warnings (UNUSEDSIGNAL); before 41 |
| Verilator 5.055 on `rtl/filelist.f`, the simulation view | 0 errors, 19 warnings (12 BLKSEQ, 5 UNUSEDPARAM, 2 UNUSEDSIGNAL); before 58 |
| `vlsit_rtl_check.py check rtl/m_qspi*.sv --top m_qspi` | 0 errors, 0 warnings |

No lint warning is left in the `m_qspi*.sv` files, and no lint waiver or `lint_off` comment is used. How the 39
warnings were fixed:

| Warning | Number | Change |
|---|---|---|
| FIFO overflow and underflow outputs left open | 10 | Ports removed from `m_qspi_async_fifo`; the users of the FIFO already check full and empty |
| XIP address and ID not used in the serial domain | 1 | Removed from the XIP request mailbox: 147 payload bits instead of 180 in the default configuration |
| Target engine data pins IO1 to IO3 not used | 1 | Port reduced to IO0 |
| Middle bits of the output shifter not used | 1 | Only the first and the last four bits are selected |
| Other outputs left open: shared FIFO, fill flags, mailbox valid | 12 | Connected to nets named `w_unused_*` |
| AXI4 attributes that a read-only slave ignores | 14 | Read by one net, `w_unused_axi_attr`; the ports belong to the AXI4 interface |

Warnings that stay, all outside the `m_qspi*.sv` files:

| Warning | Number | Reason |
|---|---|---|
| UNUSEDSIGNAL in `rtl/csr/m_vlsit_csr_qspi.sv`: `i_apb_pprot[2]`, `[0]` and `w_rd_ack_fall` | 2 | The file is generated; the change belongs in APB-CSR-Generator |
| BLKSEQ and UNUSEDPARAM in `m_vlsit_afifo_cell_sync.sv` and `m_vlsit_rst_sync.sv` of `000_Common` | 17 | Simulation models of the shared synchronizers; `VLSIT_SYNTHESIS` removes them, and other IPs use the same files |

## Proof that the lint fixes keep the function

The complete `m_qspi`, flattened and with the library cells of `VLSIT_SYNTHESIS`, was compared with the version of
the first issue by Yosys equivalence checking. No assumption was used. The length and size bits of the XIP request
mailbox were paired by name, because their position in the payload changed.

| Configuration, FIFO depth 2 | Compared points | Unproven |
|---|---|---|
| Default | 4 484 | 0 |
| XIP window 16 MiB | 4 512 | 0 |
| XIP, AXI address 64 / data 128 / ID 16, 16 chip selects | 4 990 | 0 |
| Default, with one deliberate fault in `m_qspi_controller_engine` | 4 484 | 4, all at the pad outputs of the faulty signal |

Depth 2 keeps the proof short; the simulations cover the other depths. The number of flops is unchanged, because
synthesis had already removed the unused mailbox bits.
