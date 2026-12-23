# Bug testcases

Self-checking benches added with the BUG-001..BUG-044 fixes (see `../sim/docs/bug_report.md`).
The two unit benches exercise one engine each; the top bench drives `m_qspi` through APB, AXI and
the target pins. Together they are a bug regression, not a full IP verification environment.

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
| TC_RX_STALL | `tb_qspi_ctrl_engine_bugs.sv` | BUG-020 | `i_rx_stall` holds SCLK at a word boundary; data intact, no `rx_err` |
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
| TC_SDC_PERIODS | `sdc_check.tcl` (tclsh) | BUG-035 | `constraints/m_qspi.sdc` takes the four periods from `QSPI_*_PERIOD`, bounds every domain pair, loads with defaults |
| TC_AFIFO_CONTRACT | `tb_qspi_afifo_contract.sv` | BUG-037 | `m_qspi_async_fifo` on two unrelated clocks: reset state, underflow, show-ahead read, full/overflow, `o_rd_full`, order of 64 random entries |
| TC_AFIFO_PIN | run script (git) | BUG-037 | the checked-out 001_AsyncGrayFIFO commit equals the `DEPENDENCY` pin in `rtl/filelist.f` |
| TC_FILELIST | run script (Icarus) | BUG-042 | `rtl/filelist.f` alone elaborates `m_qspi`, with and without `VLSIT_SYNTHESIS` |
| TC_SCAN_CONTROL | run script (yosys, slang) + `scan_check.py` | BUG-043 | scan mode: clock and reset of every flop come from pins; functional mode: no scan pin reaches a clock or reset |
| TC_TOP_SCAN | `tb_qspi_top_bugs.sv` | BUG-043 | target clocks follow `i_clk_scan`, domain and frame resets follow `i_rst_n_scan`, pads have no effect; a target frame works after scan mode |
| TC_TOP_ID | `tb_qspi_top_bugs.sv` | BUG-044 | `qspi_id` reads `0x51530100`, writes are ignored |
| TC_TOP_BUSY | `tb_qspi_top_bugs.sv` | BUG-044 | `qspi_sts.busy` for each source listed in specification section 11.3 |
| TC_TOP_XIP_ABYTES | `tb_qspi_top_bugs.sv` | BUG-045 | `qspi_xip_cfg.addr_bytes` 0 and 1 send three and four address bytes; 2 and 3 return SLVERR without a flash access |
| TC_TOP_IRQ_INJ | `tb_qspi_top_bugs.sv` | BUG-046 | A 0 to 1 change of a `qspi_irq_inj` bit sets the raw cause once, and W1C clears it |
| TC_TIMING_600 | `syn/run_syn.sh`, `syn/sta.py` | BUG-038..BUG-041 | no path over 1667 ps or 15 cells in three configurations |

Run from any folder with Icarus Verilog in `PATH`; TC_TOP_PARAM, TC_SCAN_CONTROL and TC_TIMING_600 also need Yosys with the
slang plugin, and the last two Python 3 (`PYTHON=<path>` when it is not `python`):

```sh
sh verification/tests/run_bug_tests.sh                     # all testcases, output in verification/tests/out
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
