# QSPI Controller bug report

| Field | Value |
|---|---|
| Document | Bug report |
| IP | m_qspi (017_QSPI_Controller) |
| Version | 0.2 |
| Date | 2026-12-22 |
| Status | Open |
| Author | Claude (AI), from review/vlsit_spec_2026-12-22.md |

## 1. Index

| Bug ID | Title | Severity | Classification | Proposed action | Engineer Confirmation | Status |
|---|---|---|---|---|---|---|
| BUG-001 | Invalid command executed with the previous snapshot | Critical | RTL defect | Fix RTL | Fix RTL | Fixed - awaiting regression |
| BUG-002 | Command without data phase never completes | Critical | RTL defect | Fix RTL | Fix RTL | Fixed - awaiting regression |
| BUG-003 | CPHA=0 write without dummy sends the first bit twice | Critical | RTL defect | Fix RTL | Fix RTL | Fixed - awaiting regression |
| BUG-004 | Write byte counter never resets, TX underflow hidden | Critical | RTL defect | Fix RTL | Fix RTL | Fixed - awaiting regression |
| BUG-005 | Target TX tail FIFO data shifted by one word | Critical | RTL defect | Fix RTL | Fix RTL | Fixed - awaiting regression |
| BUG-006 | CPHA=0 target loses the next tail word at frame end | High | RTL defect | Fix RTL | Pending | Open |

## 2. Summary

| Item | Count |
|---|---|
| Critical | 5 |
| High | 1 |
| Pending | 1 |
| Confirmed | 5 |
| Fixed - awaiting regression | 5 |
| Closed | 0 |

The engineer decision `Fix RTL` for BUG-001..BUG-005 was given by the user in chat on 2026-12-22
("Sửa PB-01 đến PB-05 trong RTL QSPI"). BUG-006 was found by the BUG-005 analysis and waits for a decision.

## 3. Bugs

### BUG-001 Invalid command executed with the previous snapshot

| Field | Value |
|---|---|
| ID | BUG-001 |
| Title | Invalid command executed with the previous snapshot |
| Review ID | PB-01 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_INVALID_CMD (tb_qspi_ctrl_engine_bugs) |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_INVALID_CMD` (Icarus Verilog, OSS CAD Suite 2026-12-20) |
| Symptom | Format 7 after a valid write: CS falls, the old opcode is replayed and `done` pulses with `fl_err` |
| Expected | Rejected before CS/SCLK, one `fl_err`, no `done` (spec section 6.3, ERR-006) |
| Root-cause analysis | m_qspi_controller_engine.sv:189 next state goes to SETUP on valid and ready without the validity check of m_qspi_controller_engine.sv:527 |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | C1-B FAIL, C1-A1 PASS; neighbors C1-A2..C1-A4 PASS (TC_CMD_ONLY, TC_WRITE_MODES, TC_TX_UNDERFLOW); lint 53 warnings before and after, 0 new |
| Resolution | `rtl/m_qspi_controller_engine.sv`: `w_cmd_invalid` blocks IDLE to SETUP and drives the `fl_err` pulse; spec v0.3 (ERR-006, OP-003, section 10.5); testcases in `verification/tests/`; branch `fix/bug-001-005`; commit pending |
| Status | Fixed - awaiting regression |

### BUG-002 Command without data phase never completes

| Field | Value |
|---|---|
| ID | BUG-002 |
| Title | Command without data phase never completes |
| Review ID | PB-02 |
| Testcase | TC_CMD_ONLY (tb_qspi_ctrl_engine_bugs) |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_CMD_ONLY` |
| Symptom | WREN and erase (byte_count 0): no `done`, CS rises 1 cycle after the last edge whatever `cs_hold` is |
| Expected | One `done` and the programmed CS hold (OP-003, section 10.1, section 6.2) |
| Root-cause analysis | m_qspi_controller_engine.sv:693 loads `reg_delay_left` and sets `reg_success` only at the end of DATA; OPCODE/ADDR/MODE/DUMMY to HOLD at m_qspi_controller_engine.sv:205 keeps stale values |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | C2-B FAIL, C2-A2 PASS; neighbors C2-A1, C2-A3, C2-A4 PASS; lint 0 new warnings |
| Resolution | `rtl/m_qspi_controller_engine.sv`: HOLD entry from OPCODE/ADDR/MODE/DUMMY loads the CS hold and sets success; spec v0.3 (ERR-006, OP-003, section 10.5); testcases in `verification/tests/`; branch `fix/bug-001-005`; commit pending |
| Status | Fixed - awaiting regression |

### BUG-003 CPHA=0 write without dummy sends the first bit twice

| Field | Value |
|---|---|
| ID | BUG-003 |
| Title | CPHA=0 write without dummy sends the first bit twice |
| Review ID | PB-03 |
| Testcase | TC_WRITE_MODES (tb_qspi_ctrl_engine_bugs) |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_WRITE_MODES` |
| Symptom | Mode 0/2: A5 3C received as D2 9E; 1-1-4 AA BB CC DD received as AA AB BC CD |
| Expected | The FIFO bytes on the line unchanged in every mode (OP-004, section 6.3) |
| Root-cause analysis | m_qspi_controller_engine.sv:669 sets `reg_first_shift` on every DATA entry; correct only when DATA starts on a leading edge (CPHA=1 or after DUMMY) |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | C3-B FAIL, C3-A3 PASS; neighbors C3-A1, C3-A2, C3-A4 PASS; lint 0 new warnings |
| Resolution | `rtl/m_qspi_controller_engine.sv`: DATA entry sets `reg_first_shift` only for CPHA=1 or after DUMMY; spec v0.3 (ERR-006, OP-003, section 10.5); testcases in `verification/tests/`; branch `fix/bug-001-005`; commit pending |
| Status | Fixed - awaiting regression |

### BUG-004 Write byte counter never resets, TX underflow hidden

| Field | Value |
|---|---|
| ID | BUG-004 |
| Title | Write byte counter never resets, TX underflow hidden |
| Review ID | PB-04 |
| Testcase | TC_TX_UNDERFLOW (tb_qspi_ctrl_engine_bugs) |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TX_UNDERFLOW` |
| Symptom | 5-byte write with one FIFO word ends with `done` and no `tx_err` |
| Expected | `tx_err`, CS hold, no `done` (section 6.3, ERR-004) |
| Root-cause analysis | m_qspi_controller_engine.sv:613-621 write branch never clears `reg_rx_bits_in_byte`, so `w_data_byte_done` fires early and `reg_bytes_left` reaches 0 before the underflow check |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | C4-B FAIL, C4-A4 PASS; neighbors C4-A1..C4-A3 PASS; lint 0 new warnings |
| Resolution | `rtl/m_qspi_controller_engine.sv`: write byte boundary clears `reg_rx_bits_in_byte`; spec v0.3 (ERR-006, OP-003, section 10.5); testcases in `verification/tests/`; branch `fix/bug-001-005`; commit pending |
| Status | Fixed - awaiting regression |

### BUG-005 Target TX tail FIFO data shifted by one word

| Field | Value |
|---|---|
| ID | BUG-005 |
| Title | Target TX tail FIFO data shifted by one word |
| Review ID | PB-05 |
| Testcase | TC_TGT_TX_ORDER (tb_qspi_tgt_engine_bugs) |
| Seed | 1 (AFIFO metastability model seed) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TGT_TX_ORDER` |
| Symptom | Head H, tail T0..T3: MISO sends H T1 T2 T3 T4, then stale `xx` in the next frame |
| Expected | Words 2..n from the tail FIFO in order (REQ-MODE-010, OP-005) |
| Root-cause analysis | m_qspi_target_engine.sv:207-213 captures `i_tx_data` one shift edge after the pop; the AFIFO is show-ahead (001_AsyncGrayFIFO m_vlsit_afifo_rd.sv:201-208), so the capture takes the next entry |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | T5-B FAIL, T5-B2 FAIL (final bench, frame B checked for CPHA=1 only), T5-A PASS; lint 0 new warnings |
| Resolution | `rtl/m_qspi_target_engine.sv`: prefetch captures `i_tx_data` on the pop edge; `reg_tx_prefetch_pending` removed; spec v0.3 (ERR-006, OP-003, section 10.5); testcases in `verification/tests/`; branch `fix/bug-001-005`; commit pending |
| Status | Fixed - awaiting regression |

### BUG-006 CPHA=0 target loses the next tail word at frame end

| Field | Value |
|---|---|
| ID | BUG-006 |
| Title | CPHA=0 target loses the next tail word at frame end |
| Review ID | related to PB-17 |
| Testcase | TC_TGT_TX_ORDER frame B, modes 0 and 2 |
| Seed | 1 |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TGT_TX_ORDER` with the frame B check enabled for CPHA=0 (the bench skips it while BUG-006 is open) |
| Symptom | After an exactly filled CPHA=0 frame, the trailing shift edge loads and retires the prefetched word; CS rises before it is sampled, so the word is lost |
| Expected | A tail word is retired only when at least one of its bits has been sampled |
| Root-cause analysis | m_qspi_target_engine.sv:246-254 and :209 retire the prefetch on `w_tx_word_wrap`, which in CPHA=0 also fires on the last trailing edge of the frame |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Pending |
| Evidence | found during BUG-005 analysis: with the BUG-005 fix, frame B in modes 0 and 2 starts with FF and the queued word is lost |
| Resolution | |
| Status | Open |

## 4. Closing rules

A `Fix RTL` bug is Closed when its Resolution names the commit and the run IDs of the same testcase
failing before and passing after the fix, and `close-check` passes.
