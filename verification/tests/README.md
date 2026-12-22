# Unit testcases

Self-checking unit benches added with the BUG-001..BUG-005 fixes (see `../sim/docs/bug_report.md`).
They exercise one engine each and are not a full IP verification environment.

| Testcase | Bench | Bug | Checks |
|---|---|---|---|
| TC_INVALID_CMD | `tb_qspi_ctrl_engine_bugs.sv` | BUG-001 | invalid format, CS select, address size: no CS activity, one `fl_err`, no `done` |
| TC_CMD_ONLY | `tb_qspi_ctrl_engine_bugs.sv` | BUG-002 | WREN and erase: one `done`, programmed CS hold, opcode/address bits |
| TC_WRITE_MODES | `tb_qspi_ctrl_engine_bugs.sv` | BUG-003 | write stream in modes 0..3 and 1-1-4 with and without dummy |
| TC_TX_UNDERFLOW | `tb_qspi_ctrl_engine_bugs.sv` | BUG-004 | 8-byte write stream; 5-byte write with one word ends with `tx_err`, no `done` |
| TC_TGT_TX_ORDER | `tb_qspi_tgt_engine_bugs.sv` | BUG-005 | head plus tail words in order in modes 0..3; next frame continues the queue (CPHA=1, see BUG-006) |

Run from any folder with Icarus Verilog in `PATH`:

```sh
sh verification/tests/run_bug_tests.sh            # all testcases, output in verification/tests/out
sh verification/tests/run_bug_tests.sh TC_CMD_ONLY -o /path/to/out
```
