# Tests

Two suites: the specification tests below and the bug testcases after them.

## Specification tests

`tb_qspi.sv` holds TEST-001..TEST-020 of specification section 15.2 and `tb_qspi_safety.svh` the safety tests TEST-021 and
TEST-023..TEST-032; TEST-029 and TEST-030 need `PARA_ASIL_TARGET` 2. TEST-022 is TEST-001..TEST-020 with the mechanisms built in. `run_req_tests.sh` runs them:

```sh
sh verification/tests/run_req_tests.sh                     # all tests, all configurations
sh verification/tests/run_req_tests.sh -s 100              # the same with other random seeds
sh verification/tests/run_req_tests.sh -c def -t "1 9"     # some tests in one configuration
sh verification/tests/run_req_tests.sh -r /path/to/rtl     # an RTL copy
sh verification/tests/run_req_tests.sh -a 1                # PARA_ASIL_TARGET 1 (or 2), with the fault injection tests
```

The full set took 26 minutes with 6 parallel runs (`-j 6`) on a loaded 12-core machine. `summary.log` in the output folder names
the date, tool, commit and seeds, and lists every run and the merged coverage. The stored runs are `../sim/req_2026-12-31_a0/summary.txt` (value 0),
`../sim/req_2026-12-31_a1/summary.txt` (value 1) and `../sim/req_2026-12-31_a2/summary.txt` (value 2), with the rerun of two tests in `../sim/req_2026-12-31_a2/rerun_t25_t30.txt`.

| Configuration | Parameters | Clocks APB / AXI / serial (ns) | Matrices |
|---|---|---|---|
| def | defaults, 128 KiB XIP window | 10 / 8 / 6 | complete |
| wide | 40-bit address, 64-bit data, 4 chip selects, FIFO depth 4 | about 1.667 each, drifting | random quarter |
| max | 64-bit address, 128-bit data, 16-bit ID, 16 chip selects, FIFO depth 64 | 20 / 1.668 / 3 | random quarter |
| min | burst limit 1, FIFO depth 2 | 1.668 / 20 / 1.664 | random quarter |
| noxip | no XIP window | 10 / 8 / 6 | random quarter |
| big | XIP window from 0 to 4 GiB - 4 KiB | about 1.667 each, drifting | TEST-017 only |
| d2 | FIFO depth 2, burst limit 16 | about 1.667 each, drifting | TEST-018 to TEST-020, TEST-023, TEST-026 and TEST-032 only |

The environment is in `../env`: `tb_qspi_env.svh` (clocks, drivers, pin timing monitor, coverage), `nor_flash_model.sv`,
`qspi_dev_bfm.sv` (serial device for any format and word length) and `qspi_checkers.sv` (SVA-001..SVA-004, APB protocol).
The library synchroniser models add random latency in every run. They take the last clock period as their window,
and the external SCLK stops between frames, so the external controller waits 12 % of the idle gap before CS.
With 4-bit target words the second word must be in the TX FIFO before the first SCLK edge: the FIFO needs the
three edges before the word boundary. A design that makes no progress for 200 us fails (600 us in the slow-divider part of TEST-017).

TEST-018 gives the serial device an output delay that the test sets for every read. The delay lies inside the window of
section 6.6, at both of its ends (0.05 ns inside), or just outside it, where the data must be wrong. Overflow and stall
runs serve the FIFO at random times.
It also runs two commands without a pause, the second with a longer `rx_delay`, because a sample of the first one must not
reach the second.

TEST-019 uses `spi_fd_model.sv`, a full-duplex peripheral written from the specification and not from the RTL. It checks
every bit on IO0 and drives IO1 in all four SPI modes with words of 4 to 32 bits. Further sections cover an empty TX FIFO, a
full RX FIFO, every illegal setting, data-only commands between flash commands and XIP reads, and 65535 units.

Detection check, 2026-12-28: five RTL copies with one deliberate fault each (extra TX word after an overflow, received
words lost after a TX underflow, first bit shifted too early, illegal settings accepted, IO0 low while receiving) were all
reported as FAIL by TEST-019.

TEST-020 has a DMA model with one channel per direction that is often late, and a word count at the strobes of all four
FIFOs that is compared with the levels in every APB cycle of every test. `+SEC=<n>` selects one section: 0 DMA with
data-only commands, 1 SCLK wait of commands with an opcode, 2 long waits, 3 levels and interrupts, 4 DMA enable, 5 target
role, 6 the longest command. Sections 0 to 2 are also the `sclk_wait` runs of TEST-018 and TEST-019.

Detection check, 2026-12-28: 14 RTL copies with one deliberate fault each were all reported as FAIL by TEST-020, also after
the FIFO pointers got one synchronizer each. The faults
are in the threshold compare, the role selection, the DMA settle time, holding and clearing a request, the injection of a
level, the late TX word, the RX FIFO room and its last entry, and the first, word and shift waits of SCLK.

The safety tests force one fault into a flop or a net and check the alarm bits, the alarm pins, the fail-stop, the time until the
pads are released, and that the IP works again after a reset. Without a fault any alarm is a failure, in every test. A flip
that the design overwrites before it has an effect must leave the result correct. Each flip is read back at once, because
`$deposit` writes wrong bits into flops wider than 32 bits in Icarus; those use force and release.

Detection check, 2026-12-30: 35 RTL copies with a deliberate fault in the safety mechanisms (one of them with two). All but one
were reported as FAIL. The remaining one (`reg_chk_valid` without the pointer step) cannot change the result: the word it
would check too early is checked again with the same outcome before it is used.

Detection check, 2026-12-31: 26 RTL copies with one deliberate fault each, in the mechanisms that only value 2 has and in the
logic changed for timing, were all reported as FAIL.

Detection check, 2026-12-23: 17 RTL copies with one deliberate fault each (chip-select hold, output enables,
address bytes, target word commit, partial word, head acknowledge, FIFO full, role lock, arbiter flush and priority, AXI
responses and RLAST, busy start, alignment) were all reported as FAIL by the test for that function.

## Code coverage

`run_coverage.sh` builds the benches with Verilator, runs the specification tests and the simulation testcases of the
bug benches, and writes `<out>/coverage.txt`. It fails when a run fails or a coverage type is not above 95 % in a module.

```sh
export VERILATOR_ROOT=/path/to/share/verilator             # verilator_bin, g++ and python in PATH
bash verification/tests/run_coverage.sh -o /path/to/out -j 6 -s "0 100"    # two seed sets
bash verification/tests/run_coverage.sh -o /path/to/out -s "200" -b 0      # reuse the simulators
```

Ten simulators are built: the seven configurations above and one per bug bench. Building took about 45 minutes and the
runs about 15 on a loaded 12-core machine. `cov_report.py` prints one table with nothing excluded and one without the points of
`cov_exclusions.txt`. That list holds only points that cannot change, each with its reason; an entry that a test hits
or that names nothing fails the report. The stored result is `../sim/cov_2026-12-29/coverage.txt`.

Verilator has two signal values only, so a reset that is LOW from time 0 gives no falling edge to flops whose clock
stands still, such as the FIFO write side of the target. `tb_qspi.sv` therefore resets twice at power-up under Verilator.

## Bug testcases

Self-checking benches added with the BUG-001..BUG-044 fixes (see `../sim/docs/bug_report.md`).
The two unit benches exercise one engine each; the top bench drives `m_qspi` through APB, AXI and
the target pins. Together they are the regression of the fixed bugs.

| Testcase | Bench | Bug | Checks |
|---|---|---|---|
| TC_INVALID_CMD | `tb_qspi_ctrl_engine_bugs.sv` | BUG-001 | invalid format, CS select, address size: no CS activity, one `fl_err`, no `done` |
| TC_CMD_ONLY | `tb_qspi_ctrl_engine_bugs.sv` | BUG-002 | WREN and erase: one `done`, programmed CS hold, opcode/address bits |
| TC_WRITE_MODES | `tb_qspi_ctrl_engine_bugs.sv` | BUG-003 | write stream in modes 0..3 and 1-1-4 with and without dummy |
| TC_TX_UNDERFLOW | `tb_qspi_ctrl_engine_bugs.sv` | BUG-004 | 8-byte write stream; 5-byte write with one word ends with `tx_err`, no `done` |
| TC_PHASE_EDGE | `tb_qspi_ctrl_engine_bugs.sv` | BUG-009, BUG-021 | IO/OE stable at every sample edge, SCLK idle at CS rise and fall, all formats and modes |
| TC_WORD_LEN | `tb_qspi_ctrl_engine_bugs.sv` | BUG-010 | 4/12/32-bit controller words, write and read, MSB and LSB first |
| TC_RX_OVERFLOW | `tb_qspi_ctrl_engine_bugs.sv` | BUG-011 | overflow only for a lost word; stop at the next shift edge in both CPHA |
| TC_UNDERFLOW_EDGE | `tb_qspi_ctrl_engine_bugs.sv` | BUG-012 | underflow at the word boundary, no extra bit; empty FIFO at DATA entry |
| TC_RX_STALL | `tb_qspi_ctrl_engine_bugs.sv` | BUG-020 | a full receive queue holds SCLK at a word boundary; data intact, no `rx_err` |
| TC_IDLE_CPOL | `tb_qspi_ctrl_engine_bugs.sv` | BUG-023 | SCLK idles at CTRL.cpol and reaches the command CPOL before CS falls |
| TC_CS_GLITCH | `tb_qspi_ctrl_engine_bugs.sv` | BUG-032 | exactly one CS fall and one rise per command, all modes, 1-4-4 with mode and dummy, zero CS delays |
| TC_ILLEGAL_ENC | `tb_qspi_ctrl_engine_bugs.sv` | BUG-030 | mode-count and word-length encodings rejected without pin activity |
| TC_TGT_TX_ORDER | `tb_qspi_tgt_engine_bugs.sv` | BUG-005, BUG-006 | head plus tail words in order; the next frame continues the queue in modes 0..3 |
| TC_TGT_FALSE_TXERR | `tb_qspi_tgt_engine_bugs.sv` | BUG-018 | no `tx_err` for a frame ending on a word boundary; real underflow still reported |
| TC_TGT_PARTIAL | `tb_qspi_tgt_engine_bugs.sv` | BUG-019 | partial-word event only for a partial frame, not for an SCLK glitch after CS rise |
| TC_TGT_EVENTS | `tb_qspi_tgt_engine_bugs.sv` | BUG-027, BUG-030 | no frame events outside target role; illegal word length gives `frame_cfg_err` only |
| TC_TOP_FLUSH | `tb_qspi_top_bugs.sv` | BUG-007, BUG-014 | command that arrives after `en=0` is flushed with `fl_err`, busy clears |
| TC_TOP_ERR_CLASS | `tb_qspi_top_bugs.sv` | BUG-014 | indirect RX overflow sets `rx_err` only |
| TC_TOP_ROLE_VETO | `tb_qspi_top_bugs.sv` | BUG-008 | role write while busy is vetoed with `fl_err`; accepted when idle |
| TC_TOP_XIP_EVENTS | `tb_qspi_top_bugs.sv` | BUG-013, BUG-026 | XIP raises no sticky cause; indirect `done` never seen while busy |
| TC_TOP_XIP_STALL | `tb_qspi_top_bugs.sv` | BUG-020 | 16-beat burst into a 4-entry response FIFO with RREADY held low: OKAY, data in order |
| TC_TOP_XIP_CFG | `tb_qspi_top_bugs.sv` | BUG-015 | XIP opcode follows the programmed profile (tearing itself needs CDC analysis) |
| TC_TOP_XIP_CDC | `tb_qspi_top_bugs.sv` + `cdc_jitter_cells.sv` | BUG-015 | XIP_CFG changes during 150 reads with synchroniser jitter: every command uses one whole profile |
| TC_TOP_XIP_TGTCS | `tb_qspi_top_bugs.sv` | BUG-025 | XIP read while target CS is active: SLVERR, no flash access |
| TC_TOP_STATUS | `tb_qspi_top_bugs.sv` | BUG-022 | STS.tx_empty follows an APB push with the serial clock stopped; target busy follows CS |
| TC_TOP_TGT_ERR | `tb_qspi_top_bugs.sv` | BUG-017 | RX drop on the last word of a frame reaches IRQ_RAW without later SCLK |
| TC_TOP_TGT_EVENTS | `tb_qspi_top_bugs.sv` | BUG-027, BUG-030 | no target events in controller role; illegal target word length gives `fl_err` |
| TC_TOP_TGT_CLKSEL | `tb_qspi_top_bugs.sv` | BUG-024 | CPHA written while enabled does not change the live target mode |
| TC_TOP_HEAD_RACE | `tb_qspi_top_bugs.sv` | BUG-028 | head written in the CS synchroniser window is sent in the next frame |
| TC_TOP_PARAM | run script (yosys, slang) | BUG-029 | 15 illegal parameter values stop elaboration with the `$error` of that parameter; both ends of every range elaborate |
| TC_TOP_CTRL_CDC | `tb_qspi_top_bugs.sv` + `cdc_jitter_cells.sv` | BUG-034 | CTRL alternates 0x1/0x6 with synchroniser jitter: the serial-domain `{cpol, en, role}` only holds programmed values |
| TC_CDC_SYNC_CELLS | run script (grep) | BUG-033 | no synchroniser written as an RTL flop chain in `rtl/m_qspi*.sv` |
| TC_NO_LATCH | run script (grep) | BUG-036 | no `VLSIT_CELL_LAT_*` and no `always_latch` in `rtl/m_qspi*.sv` |
| TC_SDC_PERIODS | `sdc_check.tcl` (tclsh) | BUG-035 | `constraints/m_qspi.sdc` takes the four periods from `QSPI_*_PERIOD`, bounds every domain pair, constrains the reset paths and the CS-rise margin (RDC F-04, F-05), loads with defaults |
| TC_AFIFO_CONTRACT | `tb_qspi_afifo_contract.sv` | BUG-037 | `m_qspi_async_fifo` on two unrelated clocks: reset state, underflow, show-ahead read, full/overflow, `o_rd_full`, order of 64 random entries |
| TC_AFIFO_PIN | run script (git) | BUG-037 | the checked-out 001_AsyncGrayFIFO commit equals the `DEPENDENCY` pin in `rtl/filelist.f` |
| TC_FILELIST | run script (Icarus) | BUG-042 | `rtl/filelist.f` alone elaborates `m_qspi`, with and without `VLSIT_SYNTHESIS` |
| TC_SCAN_CONTROL | run script (yosys, slang) + `scan_check.py` | BUG-043 | scan mode: clock and reset of every flop come from pins; functional mode: no scan pin reaches a clock or reset |
| TC_TOP_SCAN | `tb_qspi_top_bugs.sv` | BUG-043 | target clocks follow `i_clk_scan`, domain and frame resets follow `i_rst_n_scan`, pads have no effect; a target frame works after scan mode |
| TC_TOP_ID | `tb_qspi_top_bugs.sv` | BUG-044 | `qspi_id` reads `0x51530101`, writes are ignored |
| TC_TOP_BUSY | `tb_qspi_top_bugs.sv` | BUG-044 | `qspi_sts.busy` for each source listed in specification section 11.3 |
| TC_TOP_XIP_ABYTES | `tb_qspi_top_bugs.sv` | BUG-045 | `qspi_xip_cfg.addr_bytes` 0 and 1 send three and four address bytes; 2 and 3 return SLVERR without a flash access |
| TC_TOP_IRQ_INJ | `tb_qspi_top_bugs.sv` | BUG-046 | A 0 to 1 change of a `qspi_irq_inj` bit sets the raw cause once, and W1C clears it |
| TC_TOP_TGT_LATE_RST | `tb_qspi_top_bugs.sv` | BUG-051 | target enabled before the serial reset is released at 48 points of an external frame: no output drive, no RX word, next frame complete |
| TC_TOP_CMD_ORDER | `tb_qspi_top_bugs.sv` | BUG-052 | command right after CTRL writes, serial period 2 to 16 times the APB period, and before the serial reset release: always done, never flushed |
| TC_TOP_AXI_RST | `tb_qspi_top_bugs.sv` | BUG-053 | AXI reads and writes raised 0 to 7 clock edges after the reset pins rise are all answered; both address READY outputs are 0 in reset |
| TC_TOP_APB_RST | `tb_qspi_top_bugs.sv` | BUG-054 | register write and read, TX FIFO write and unmapped read started 0 to 7 clock edges after the reset pins rise all complete and take effect; no added wait state later |
| TC_TOP_TGT_FAULT | `tb_qspi_top_bugs.sv` | BUG-055 | frame done, configuration error and partial-word pulses forced in the disabled target engine during a controller command set no raw cause; the command then sets `done` only |
| TC_TOP_TGT_EN_EDGE | `tb_qspi_top_bugs.sv` | BUG-055 | target disabled or role changed close to the end of a frame, CS rise swept in 90 steps of 1 ns for four cases: each event of the target engine still sets its cause |
| TC_DCLS_STRUCT | run script (yosys, slang) + `dcls_check.py` | - | only with `-a 1` or `-a 2`: each lockstep region has one clock, no latch and no synchronizer, and all its inputs come from flops or pins of the same clock |
| TC_TIMING_600 | `syn/run_syn.sh`, `syn/sta.py` | BUG-038..BUG-041 | no path over 1667 ps or 15 cells in three configurations |

Run from any folder with Icarus Verilog in `PATH`; TC_TOP_PARAM, TC_SCAN_CONTROL, TC_DCLS_STRUCT and TC_TIMING_600 also need Yosys with the
slang plugin, and the last three Python 3 (`PYTHON=<path>` when it is not `python`):

```sh
sh verification/tests/run_bug_tests.sh                     # all testcases, output in verification/tests/out
sh verification/tests/run_bug_tests.sh -a 1                # the same with PARA_ASIL_TARGET 1 (or 2)
sh verification/tests/run_bug_tests.sh TC_CMD_ONLY -o /path/to/out
sh verification/tests/run_bug_tests.sh -r /path/to/old/rtl -old   # fail-before run on an older RTL copy
sh verification/tests/run_bug_tests.sh TC_SDC_PERIODS -sdc /path/to/other.sdc
```

`TC_TOP_XIP_CDC` and `TC_TOP_CTRL_CDC` are built with `cdc_jitter_cells.sv` in place of `VLSIT_CELL_SYNC_2FF_RN`: a changing
input reaches the output after two or three destination edges, chosen per bit, as a real synchroniser
can; the run script selects it for these testcases only. The model is for simulation only.

`-old` builds the unit benches with the pre-BUG-007 port lists (`OLD_RTL`). Before BUG-032 the
controller engine decoded CS combinationally from its state register, which Icarus shows as
zero-width pulses; the top bench therefore samples CS between serial-clock edges.
