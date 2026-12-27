# QSPI Controller bug report

| Field | Value |
|---|---|
| Document | Bug report |
| IP | m_qspi (017_QSPI_Controller) |
| Version | 0.16 |
| Date | 2026-12-27 |
| Status | Open |
| Author | Claude (AI), from review/vlsit_spec_2026-12-22.md |

## 1. Index

| Bug ID | Title | Severity | Classification | Proposed action | Engineer Confirmation | Status |
|---|---|---|---|---|---|---|
| BUG-001 | Invalid command executed with the previous snapshot | Critical | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-002 | Command without data phase never completes | Critical | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-003 | CPHA=0 write without dummy sends the first bit twice | Critical | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-004 | Write byte counter never resets, TX underflow hidden | Critical | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-005 | Target TX tail FIFO data shifted by one word | Critical | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-006 | CPHA=0 target loses the next tail word at frame end | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-007 | Queued request hangs after role/en change | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-008 | Role bit not gated | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-009 | CPHA=1 data/OE change on sample edge | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-010 | Controller word length not implemented | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-011 | RX overflow handling in CPHA=0 | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-012 | Late TX underflow clocks a garbage bit | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-013 | XIP sets sticky done and errors | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-014 | Indirect data errors also set fl_err | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-015 | Incoherent XIP configuration crossing | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-016 | Partial reset desynchronises CDC | High | Specification gap | Update specification | Update specification | Closed |
| BUG-017 | Target errors wait for SCLK edges | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-018 | False tx_err in CPHA=0 target frames | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-019 | Partial-word flag not frozen | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-020 | XIP FIFO full aborts instead of stalling | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-021 | SCLK edge coincides with CS rise | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-022 | Combinational sources into status sync | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-023 | SCLK idle follows last command | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-024 | Parity change makes a clock edge | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-025 | XIP not blocked by target CS | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-026 | Indirect done set twice | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-027 | frame_done not gated by role | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-028 | Head write race at CS fall | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-029 | Parameter ranges unchecked | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-030 | Undefined encodings | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-031 | Target byte order undefined | Low | Specification gap | Update specification | Update specification | Closed |
| BUG-032 | Controller CS decoded combinationally from the FSM state | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-033 | Clock-domain synchronisers written as plain RTL flops | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-034 | CTRL cpol/en/role cross to the serial engine as independent bits | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-035 | Block SDC clock periods are literal placeholders | Medium | SDC defect | Fix SDC | Fix SDC | Closed |
| BUG-036 | Target frame configuration and TX-head state held by latches | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-037 | Shared FIFO dependency not pinned and not re-verified | High | RTL defect (integration) | Fix RTL | Fix RTL | Closed |
| BUG-038 | Serial engine paths too deep for 600 MHz | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-039 | FIFO read, write and strobe paths too deep for 600 MHz | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-040 | AXI read address check too deep for 600 MHz | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-041 | Target engine paths too deep for 600 MHz logic depth limit | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-042 | Delivered filelist does not elaborate | High | RTL defect (integration) | Fix RTL | Fix RTL | Closed |
| BUG-043 | Target clocks and frame reset not controllable in scan | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-044 | No identification register, busy undefined | Medium | Specification gap | Fix RTL | Fix RTL | Closed |
| BUG-045 | XIP address-byte code differs from the CSR workbook | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-046 | Interrupt injection is a level, not a rising-edge event | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-047 | CSR workbook descriptions are behind the decided behavior | Low | Specification defect | Update specification | Update specification | Closed |
| BUG-048 | XIP mode bits are taken from the wrong end of mode_value | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-049 | Refused partial-strobe CTRL write still sets fl_err | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-050 | Workbook limits dummy cycles to reads, the RTL applies them to all commands | Low | Specification defect | Update specification | Update specification | Closed |
| BUG-051 | Target can start inside an external frame when the serial reset is released late | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-052 | A command can overtake the CTRL value it depends on and is flushed | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-053 | AXI request accepted during the internal reset is never answered | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-054 | APB access that starts during the internal reset hangs or loses a FIFO word | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-055 | Fault in the unused target engine reports a running controller command as done | Medium | RTL defect | Fix RTL | Fix RTL | Closed |

## 2. Summary

| Item | Count |
|---|---|
| Critical | 5 |
| High | 25 |
| Medium | 19 |
| Low | 6 |
| Pending | 0 |
| Confirmed | 55 |
| Fixed - awaiting commit | 0 |
| Fixed - awaiting CDC evidence | 0 |
| Closed | 55 |

BUG-055 comes from recommendation REC-13 of the functional safety analysis; the user approved the fix plan in chat on
2026-12-27 ("Approve the plan").

BUG-053 and BUG-054 come from a review comment of the user and were confirmed by the user in chat on 2026-12-25
("Approve the fix").

The engineer decision `Fix RTL` for BUG-001..BUG-005 was given by the user in chat on 2026-12-22
("Sửa PB-01 đến PB-05 trong RTL QSPI"). BUG-006..BUG-031 (review PB-06..PB-30, BUG-(n+1) = PB-n) were
confirmed by the user in chat on 2026-12-22 ("fix all bugs"; fix plan approved with "Duyệt, bắt đầu sửa"),
with the design decisions PB-07 hardware veto, PB-09 word length 4-32, PB-14 mailbox and PB-15 specification only. BUG-032 was found during that work and confirmed by the user
in chat on 2026-12-23 ("Sửa lỗi CS glitch trong controller engine"; fix plan approved with "Duyệt, sửa đi").
BUG-033..BUG-036 come from the CDC review review/cdc_2026-12-23 and were decided by the user in chat on
2026-12-23: "F-01, F-02 và F-04 phải fix", "F-02 phải fix dùng lib cell", and for F-03 "Đề xuất cách tối ưu fix
latch F-03, không bao giờ dùng latch"; the plan was approved with "Duyệt, bắt đầu sửa". BUG-037 is review finding F-024, decided by
the user in chat on 2026-12-23 ("Fix F-024 first"; plan approved with "Go ahead"). BUG-038..BUG-041 come from the timing target the
user set in chat on 2026-12-23 ("frequency target is 600 MHz and logic depth must be lower than 16 stages"; the four-phase plan was
approved with "Fix all bugs"). BUG-042..BUG-044 are phase 2 of that plan ("Start phase 2").
BUG-045..BUG-047 were found in phase 3; the user decided in chat on 2026-12-23 to fix them
("Fix the bugs first"), after the proposal to match the RTL to the workbook and to update the workbook text.
BUG-048..BUG-050 were found in phase 4 by TEST-001..TEST-016.
The user decided BUG-048 and BUG-049 in chat on 2026-12-23 ("fix BUG-048 and BUG-049"). and BUG-050 the same day
("fix BUG-050, update the workbook text").
BUG-051 and BUG-052 come from the RDC review review/rdc_2026-12-23 (F-01, F-02).
The user approved both fixes in chat on 2026-12-24 ("Approve all seven").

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
| Resolution | `rtl/m_qspi_controller_engine.sv`: `w_cmd_invalid` blocks IDLE to SETUP and drives the `fl_err` pulse; spec v0.3 (ERR-006, OP-003, section 10.5); testcases in `verification/tests/`; branch `fix/bug-001-005`; commit 935b58d |
| Status | Closed |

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
| Resolution | `rtl/m_qspi_controller_engine.sv`: HOLD entry from OPCODE/ADDR/MODE/DUMMY loads the CS hold and sets success; spec v0.3 (ERR-006, OP-003, section 10.5); testcases in `verification/tests/`; branch `fix/bug-001-005`; commit 935b58d |
| Status | Closed |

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
| Resolution | `rtl/m_qspi_controller_engine.sv`: DATA entry sets `reg_first_shift` only for CPHA=1 or after DUMMY; spec v0.3 (ERR-006, OP-003, section 10.5); testcases in `verification/tests/`; branch `fix/bug-001-005`; commit 935b58d |
| Status | Closed |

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
| Resolution | `rtl/m_qspi_controller_engine.sv`: write byte boundary clears `reg_rx_bits_in_byte`; spec v0.3 (ERR-006, OP-003, section 10.5); testcases in `verification/tests/`; branch `fix/bug-001-005`; commit 935b58d |
| Status | Closed |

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
| Resolution | `rtl/m_qspi_target_engine.sv`: prefetch captures `i_tx_data` on the pop edge; `reg_tx_prefetch_pending` removed; spec v0.3 (ERR-006, OP-003, section 10.5); testcases in `verification/tests/`; branch `fix/bug-001-005`; commit 935b58d |
| Status | Closed |

### BUG-006 CPHA=0 target loses the next tail word at frame end

| Field | Value |
|---|---|
| ID | BUG-006 |
| Title | CPHA=0 target loses the next tail word at frame end |
| Review ID | related to PB-17 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TGT_TX_ORDER |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TGT_TX_ORDER` |
| Symptom | After an exactly filled CPHA=0 frame, the trailing shift edge loads and retires the prefetched word; CS rises before it is sampled, so the word is lost |
| Expected | A tail word is retired only when at least one of its bits has been sampled |
| Root-cause analysis | m_qspi_target_engine.sv retired the prefetch on `w_tx_word_wrap`, which in CPHA=0 also fires on the last trailing edge of the frame |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TGT_TX_ORDER: before FAIL, after PASS; run IDs `BUG-006-TC_TGT_TX_ORDER-before`, `BUG-006-TC_TGT_TX_ORDER-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_target_engine.sv`: in CPHA=0 the word loaded at a word wrap is committed (`reg_tx_commit_pending`) only at the next shift edge inside the frame; frame B is now checked in all four modes; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-007 Queued request hangs after role/en change

| Field | Value |
|---|---|
| ID | BUG-007 |
| Title | Queued request hangs after role/en change |
| Review ID | PB-06 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_FLUSH |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_FLUSH` |
| Symptom | An indirect command that reaches the arbiter after CTRL.en was cleared is never accepted; STS.busy stays 1 |
| Expected | A request that can no longer be served completes with an error (REQ-ARCH-002) |
| Root-cause analysis | m_qspi_arbiter.sv granted only while the engine could accept; the engine `ready` needs `en`, so the held request waited forever |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_FLUSH: before FAIL, after PASS; run IDs `BUG-007-TC_TOP_FLUSH-before`, `BUG-007-TC_TOP_FLUSH-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_arbiter.sv`: new `i_ctrl_en`/`i_target_role`; a held request is flushed with an error and `o_flush_indirect`; the controller engine no longer raises `fl_err` for valid while not ready; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-008 Role bit not gated

| Field | Value |
|---|---|
| ID | BUG-008 |
| Title | Role bit not gated |
| Review ID | PB-07 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_ROLE_VETO |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_ROLE_VETO` |
| Symptom | CTRL.role can be changed while an indirect command is in flight |
| Expected | A role change while busy or while target CS is active keeps the role and raises `fl_err` |
| Root-cause analysis | The generated CSR writes `role` unconditionally; no lock existed in m_qspi_apb_decode.sv |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_ROLE_VETO: before FAIL, after PASS; run IDs `BUG-008-TC_TOP_ROLE_VETO-before`, `BUG-008-TC_TOP_ROLE_VETO-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_apb_decode.sv`: a CTRL write that changes `role` while `i_role_lock` (STS.busy or target CS active) keeps the current role in `pwdata[1]` and pulses `o_role_veto` into sticky `fl_err`; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-009 CPHA=1 data/OE change on sample edge

| Field | Value |
|---|---|
| ID | BUG-009 |
| Title | CPHA=1 data/OE change on sample edge |
| Review ID | PB-08 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_PHASE_EDGE, TC_WRITE_MODES, TC_CMD_ONLY |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_PHASE_EDGE TC_WRITE_MODES TC_CMD_ONLY` |
| Symptom | In CPHA=1 the FSM leaves a phase on the sample edge, so IO and OE change on the edge the flash samples |
| Expected | IO/OE change only on shift edges; phases end on a shift edge |
| Root-cause analysis | m_qspi_controller_engine.sv ended phases on the half tick that samples in CPHA=1 |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_PHASE_EDGE: before FAIL, after PASS; neighbours TC_WRITE_MODES, TC_CMD_ONLY PASS before and after; run IDs `BUG-009-TC_PHASE_EDGE-before`, `BUG-009-TC_PHASE_EDGE-after`, `BUG-009-TC_WRITE_MODES-before`, `BUG-009-TC_WRITE_MODES-after`, `BUG-009-TC_CMD_ONLY-before`, `BUG-009-TC_CMD_ONLY-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_controller_engine.sv`: phase end and DATA exit use `w_phase_shift` (half tick on the shift edge) for both CPHA values; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-010 Controller word length not implemented

| Field | Value |
|---|---|
| ID | BUG-010 |
| Title | Controller word length not implemented |
| Review ID | PB-09 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_WORD_LEN, TC_WRITE_MODES |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_WORD_LEN TC_WRITE_MODES` |
| Symptom | FRAME.word_len_m1 is ignored by the controller; transfers are always 8-bit units |
| Expected | Controller word mode with 4..32-bit words, one FIFO entry per word (decision 2026-12-22) |
| Root-cause analysis | The command bundle had no word-length field |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_WORD_LEN: before FAIL, after PASS; neighbour TC_WRITE_MODES PASS before and after; run IDs `BUG-010-TC_WORD_LEN-before`, `BUG-010-TC_WORD_LEN-after`, `BUG-010-TC_WRITE_MODES-before`, `BUG-010-TC_WRITE_MODES-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | Command bundle 130 -> 136 bits with `word_len_m1` (indirect snapshot from FRAME, XIP fixed 7); engine unit counter, RX/TX word packing and the illegal-length check; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-011 RX overflow handling in CPHA=0

| Field | Value |
|---|---|
| ID | BUG-011 |
| Title | RX overflow handling in CPHA=0 |
| Review ID | PB-10 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_RX_OVERFLOW |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_RX_OVERFLOW` |
| Symptom | RX full is checked at every byte and the transfer aborts only in CPHA=1 |
| Expected | An overflow is raised only when a word is due for push, and the transfer stops at the next shift edge in both modes |
| Root-cause analysis | m_qspi_controller_engine.sv checked `i_rx_full` per byte and the abort path depended on CPHA |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_RX_OVERFLOW: before FAIL, after PASS; run IDs `BUG-011-TC_RX_OVERFLOW-before`, `BUG-011-TC_RX_OVERFLOW-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_controller_engine.sv`: overflow evaluated at a due push only, raises `rx_err` and `reg_abort`, DATA exits at the next shift edge; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-012 Late TX underflow clocks a garbage bit

| Field | Value |
|---|---|
| ID | BUG-012 |
| Title | Late TX underflow clocks a garbage bit |
| Review ID | PB-11 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_UNDERFLOW_EDGE, TC_TX_UNDERFLOW |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_UNDERFLOW_EDGE TC_TX_UNDERFLOW` |
| Symptom | The need for a new TX word is seen half a period late; one bit of stale data is clocked out |
| Expected | Underflow is detected at the word boundary; no extra bit is driven |
| Root-cause analysis | m_qspi_controller_engine.sv popped the next word one half tick after the boundary |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_UNDERFLOW_EDGE: before FAIL, after PASS; neighbour TC_TX_UNDERFLOW PASS before and after; run IDs `BUG-012-TC_UNDERFLOW_EDGE-before`, `BUG-012-TC_UNDERFLOW_EDGE-after`, `BUG-012-TC_TX_UNDERFLOW-before`, `BUG-012-TC_TX_UNDERFLOW-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_controller_engine.sv`: pop at DATA entry and at `w_tx_word_end`; empty FIFO at DATA entry or at a word end raises `tx_err` and stops; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-013 XIP sets sticky done and errors

| Field | Value |
|---|---|
| ID | BUG-013 |
| Title | XIP sets sticky done and errors |
| Review ID | PB-12 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_XIP_EVENTS |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_XIP_EVENTS` |
| Symptom | Every XIP burst sets IRQ_RAW.done (and engine errors) although XIP reports through AXI only |
| Expected | XIP has no sticky interrupt cause |
| Root-cause analysis | m_qspi.sv forwarded engine events regardless of the owner |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_XIP_EVENTS: before FAIL, after PASS; run IDs `BUG-013-TC_TOP_XIP_EVENTS-before`, `BUG-013-TC_TOP_XIP_EVENTS-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi.sv`: controller events masked with `~owner_xip` before the event synchroniser; engine `done` removed from sticky done; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-014 Indirect data errors also set fl_err

| Field | Value |
|---|---|
| ID | BUG-014 |
| Title | Indirect data errors also set fl_err |
| Review ID | PB-13 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_ERR_CLASS, TC_TOP_FLUSH |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_ERR_CLASS TC_TOP_FLUSH` |
| Symptom | An RX overflow of an indirect read sets both rx_err and fl_err |
| Expected | `fl_err` only for a rejected start or a flushed command; data errors keep their own class |
| Root-cause analysis | m_qspi_indirect.sv mapped every error response to `o_err_event` |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_ERR_CLASS: before FAIL, after PASS; TC_TOP_FLUSH: before FAIL, after PASS; run IDs `BUG-014-TC_TOP_ERR_CLASS-before`, `BUG-014-TC_TOP_ERR_CLASS-after`, `BUG-014-TC_TOP_FLUSH-before`, `BUG-014-TC_TOP_FLUSH-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_indirect.sv`: response is {err, flush}; `o_err_event` = start reject or flush; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-015 Incoherent XIP configuration crossing

| Field | Value |
|---|---|
| ID | BUG-015 |
| Title | Incoherent XIP configuration crossing |
| Review ID | PB-14 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_XIP_CDC, TC_TOP_XIP_CFG |
| Seed | 0 (deterministic `$urandom` stream) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_XIP_CDC` (built with the CDC jitter model `verification/tests/cdc_jitter_cells.sv`) |
| Symptom | The 84-bit XIP profile reaches AXI through independent 2-flop synchronisers; a burst may use a mix of old and new fields |
| Expected | The profile crosses as one bundle |
| Root-cause analysis | m_qspi.sv used m_qspi_sync_bus for a multi-bit configuration |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | CDC evidence 2026-12-23: TC_TOP_XIP_CDC with the jitter model (each synchronised bit lands after two or three AXI edges) and XIP_CFG alternating during 150 back-to-back reads: before FAIL, 72 of 150 XIP commands torn (opcode, dummy and address size mixed, including address size 3); after PASS, 0 of 150; run IDs `BUG-015-TC_TOP_XIP_CDC-before`, `BUG-015-TC_TOP_XIP_CDC-after`. Structural CDC review `review/cdc_2026-12-23/vlsit_cdc_2026-12-23.md` finding F-01 (handshake mechanism, `vlsit_cdc_check.py` PASS) with candidate SDC `constraints/m_qspi.sdc`. Earlier zero-delay runs: TC_TOP_XIP_CFG PASS before and after, run IDs `BUG-015-TC_TOP_XIP_CFG-before`, `BUG-015-TC_TOP_XIP_CFG-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi.sv`: profile sent through an APB->AXI `m_qspi_mailbox`, re-sent whenever it changes; spec: a change takes effect after the crossing; spec v0.4; branch `fix/bug-006-031`; commit b995fdc; CDC evidence commit f07b4ba |
| Status | Closed |

### BUG-016 Partial reset desynchronises CDC

| Field | Value |
|---|---|
| ID | BUG-016 |
| Title | Partial reset desynchronises CDC |
| Review ID | PB-15 (review/vlsit_spec_2026-12-22.md) |
| Testcase | n/a |
| Seed | 1 (deterministic) |
| Reproduction | n/a (specification) |
| Symptom | Resetting one clock domain alone leaves the other side of mailboxes/FIFOs in mid-transfer state |
| Expected | All resets of the IP assert together (integration rule) |
| Root-cause analysis | Specification did not define the reset relationship |
| Classification | Specification gap |
| Proposed action | Update specification |
| Engineer Confirmation | Update specification |
| Evidence | Specification change only, no RTL testcase |
| Resolution | Specification only (decision 2026-12-22): section 7.3/10.1 require that all IP resets assert together; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-017 Target errors wait for SCLK edges

| Field | Value |
|---|---|
| ID | BUG-017 |
| Title | Target errors wait for SCLK edges |
| Review ID | PB-16 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_TGT_ERR |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_TGT_ERR` |
| Symptom | An RX drop on the last word of a frame is not reported after SCLK stops |
| Expected | Sticky rx_err/tx_err set without further target clock edges |
| Root-cause analysis | m_qspi_toggle_sync.sv needed another source-side edge to present the toggle |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_TGT_ERR: before FAIL, after PASS; run IDs `BUG-017-TC_TOP_TGT_ERR-before`, `BUG-017-TC_TOP_TGT_ERR-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi.sv`: target error toggles sampled by 2-flop synchronisers in APB plus edge detect; `m_qspi_toggle_sync.sv` removed from rtl/ and filelist.f; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-018 False tx_err in CPHA=0 target frames

| Field | Value |
|---|---|
| ID | BUG-018 |
| Title | False tx_err in CPHA=0 target frames |
| Review ID | PB-17 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TGT_FALSE_TXERR, TC_TGT_TX_ORDER |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TGT_FALSE_TXERR TC_TGT_TX_ORDER` |
| Symptom | A CPHA=0 frame that ends exactly on a word boundary with an empty queue reports tx_err |
| Expected | Underflow only when a word is really needed inside the frame |
| Root-cause analysis | The underflow was counted at the trailing edge of the last bit |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TGT_FALSE_TXERR: before FAIL, after PASS; TC_TGT_TX_ORDER: before FAIL, after PASS; run IDs `BUG-018-TC_TGT_FALSE_TXERR-before`, `BUG-018-TC_TGT_FALSE_TXERR-after`, `BUG-018-TC_TGT_TX_ORDER-before`, `BUG-018-TC_TGT_TX_ORDER-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_target_engine.sv`: underflow for a CPHA=0 word wrap is counted only at the next shift edge inside the frame (same mechanism as BUG-006); spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-019 Partial-word flag not frozen

| Field | Value |
|---|---|
| ID | BUG-019 |
| Title | Partial-word flag not frozen |
| Review ID | PB-18 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TGT_PARTIAL |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TGT_PARTIAL` |
| Symptom | An SCLK edge after CS rises sets the partial flag; a complete frame reports rx_err |
| Expected | Flag updated only while CS is active and read after it is stable |
| Root-cause analysis | m_qspi_target_engine.sv updated the flag on every sample edge |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TGT_PARTIAL: before FAIL, after PASS; run IDs `BUG-019-TC_TGT_PARTIAL-before`, `BUG-019-TC_TGT_PARTIAL-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_target_engine.sv`: flag updated only with CS low; APB evaluates it one cycle after the synchronised CS rise; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-020 XIP FIFO full aborts instead of stalling

| Field | Value |
|---|---|
| ID | BUG-020 |
| Title | XIP FIFO full aborts instead of stalling |
| Review ID | PB-19 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_RX_STALL, TC_TOP_XIP_STALL |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_RX_STALL TC_TOP_XIP_STALL` |
| Symptom | With a small PARA_FIFO_DEPTH and RREADY low, the XIP burst aborts and returns corrupted data/SLVERR |
| Expected | Backpressure stalls SCLK at a word boundary |
| Root-cause analysis | m_qspi_xip_serial.sv reported response FIFO full as RX full |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_RX_STALL: before FAIL, after PASS; TC_TOP_XIP_STALL: before FAIL, after PASS; run IDs `BUG-020-TC_RX_STALL-before`, `BUG-020-TC_RX_STALL-after`, `BUG-020-TC_TOP_XIP_STALL-before`, `BUG-020-TC_TOP_XIP_STALL-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | New engine input `i_rx_stall` (SCLK held at the idle level before a new word); `m_qspi_cdc.sv` response FIFO almost-full (`PARA_WR_THR = depth-1`); `m_qspi_async_fifo.sv` threshold ports; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-021 SCLK edge coincides with CS rise

| Field | Value |
|---|---|
| ID | BUG-021 |
| Title | SCLK edge coincides with CS rise |
| Review ID | PB-20 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_PHASE_EDGE |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_PHASE_EDGE` |
| Symptom | SCLK returns to idle in the same cycle as CS rises |
| Expected | SCLK idle before CS rises |
| Root-cause analysis | m_qspi_controller_engine.sv toggled SCLK at HOLD->DONE |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_PHASE_EDGE: before FAIL, after PASS; run IDs `BUG-021-TC_PHASE_EDGE-before`, `BUG-021-TC_PHASE_EDGE-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_controller_engine.sv`: `w_sclk_toggle` suppressed on the HOLD entry edge in CPHA=1; HOLD always starts with SCLK idle; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-022 Combinational sources into status sync

| Field | Value |
|---|---|
| ID | BUG-022 |
| Title | Combinational sources into status sync |
| Review ID | PB-21 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_STATUS |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_STATUS` |
| Symptom | STS.tx_empty/rx_full/busy came from serial/target-side combinational values; a push was not visible until the far side updated |
| Expected | Status taken from the APB-side FIFO ports and from registered sources |
| Root-cause analysis | m_qspi.sv synchronised combinational status buses |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_STATUS: before FAIL, after PASS; run IDs `BUG-022-TC_TOP_STATUS-before`, `BUG-022-TC_TOP_STATUS-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_async_fifo.sv` `o_wr_thr`/`o_rd_full`; `m_qspi.sv` status from APB ports, controller busy registered before sync, target busy = role & en & synced CS; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-023 SCLK idle follows last command

| Field | Value |
|---|---|
| ID | BUG-023 |
| Title | SCLK idle follows last command |
| Review ID | PB-22 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_IDLE_CPOL |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_IDLE_CPOL` |
| Symptom | SCLK idle level is loaded at CS fall, so SCLK changes while CS is low |
| Expected | SCLK idles at CTRL.cpol between commands and is set before CS falls |
| Root-cause analysis | m_qspi_controller_engine.sv loaded the command CPOL at CS fall |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_IDLE_CPOL: before FAIL, after PASS; run IDs `BUG-023-TC_IDLE_CPOL-before`, `BUG-023-TC_IDLE_CPOL-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_controller_engine.sv`: new input `i_idle_cpol`, new state LOAD (CS high) before SETUP; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-024 Parity change makes a clock edge

| Field | Value |
|---|---|
| ID | BUG-024 |
| Title | Parity change makes a clock edge |
| Review ID | PB-23 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_TGT_CLKSEL |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_TGT_CLKSEL` |
| Symptom | Writing CPOL/CPHA while the target is enabled switches the live clock selection |
| Expected | Target CPOL/CPHA take effect only while the target is disabled |
| Root-cause analysis | m_qspi_tgt_fifo_clock.sv latches followed the CSR whenever CS was inactive |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_TGT_CLKSEL: before FAIL, after PASS; run IDs `BUG-024-TC_TOP_TGT_CLKSEL-before`, `BUG-024-TC_TOP_TGT_CLKSEL-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi.sv`: `reg_tgt_cpol_apb`/`reg_tgt_cpha_apb` follow the CSR only while the target is disabled; spec rule added; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-025 XIP not blocked by target CS

| Field | Value |
|---|---|
| ID | BUG-025 |
| Title | XIP not blocked by target CS |
| Review ID | PB-24 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_XIP_TGTCS |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_XIP_TGTCS` |
| Symptom | An XIP read while target CS is active drives the flash pins |
| Expected | XIP returns SLVERR with no pin activity |
| Root-cause analysis | m_qspi_axi_xip.sv did not see target CS |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_XIP_TGTCS: before FAIL, after PASS; run IDs `BUG-025-TC_TOP_XIP_TGTCS-before`, `BUG-025-TC_TOP_XIP_TGTCS-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi.sv` synchronises target CS into AXI; `m_qspi_axi_xip.sv` rejects AR while it is active; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-026 Indirect done set twice

| Field | Value |
|---|---|
| ID | BUG-026 |
| Title | Indirect done set twice |
| Review ID | PB-25 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_XIP_EVENTS |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_XIP_EVENTS` |
| Symptom | IRQ_RAW.done visible while STS.busy is still 1 |
| Expected | Done from one source, together with busy clear |
| Root-cause analysis | m_qspi.sv set done from both the engine event and the response mailbox |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_XIP_EVENTS: before FAIL, after PASS; run IDs `BUG-026-TC_TOP_XIP_EVENTS-before`, `BUG-026-TC_TOP_XIP_EVENTS-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi.sv`: indirect done only from the response mailbox; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-027 frame_done not gated by role

| Field | Value |
|---|---|
| ID | BUG-027 |
| Title | frame_done not gated by role |
| Review ID | PB-26 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TGT_EVENTS, TC_TOP_TGT_EVENTS |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TGT_EVENTS TC_TOP_TGT_EVENTS` |
| Symptom | CS activity on the target pins sets done/rx_err in controller role |
| Expected | Frame events only in target role with en=1 |
| Root-cause analysis | m_qspi_target_engine.sv raised frame events on any CS rise |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TGT_EVENTS: before FAIL, after PASS; TC_TOP_TGT_EVENTS: before FAIL, after PASS; run IDs `BUG-027-TC_TGT_EVENTS-before`, `BUG-027-TC_TGT_EVENTS-after`, `BUG-027-TC_TOP_TGT_EVENTS-before`, `BUG-027-TC_TOP_TGT_EVENTS-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_target_engine.sv`: frame events qualified with `i_target_apb`; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-028 Head write race at CS fall

| Field | Value |
|---|---|
| ID | BUG-028 |
| Title | Head write race at CS fall |
| Review ID | PB-27 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_HEAD_RACE |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_HEAD_RACE` |
| Symptom | A head written in the CS synchroniser window is sent partly or acknowledged in the current frame |
| Expected | Such a head is sent in the next frame |
| Root-cause analysis | Head valid/token were read live by the target engine |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_HEAD_RACE: before FAIL, after PASS; run IDs `BUG-028-TC_TOP_HEAD_RACE-before`, `BUG-028-TC_TOP_HEAD_RACE-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_tgt_fifo_clock.sv`: head valid and token held by CS-active latches (VLSIT_CELL_LAT_L); spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-029 Parameter ranges unchecked

| Field | Value |
|---|---|
| ID | BUG-029 |
| Title | Parameter ranges unchecked |
| Review ID | PB-28 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_PARAM |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_PARAM` |
| Symptom | Illegal parameters (e.g. PARA_FIFO_DEPTH=3) elaborate silently |
| Expected | Elaboration error for every section 8 range |
| Root-cause analysis | No checks existed; the base address was part-selected beyond 32 bits |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_PARAM: before FAIL, after PASS; run IDs `BUG-029-TC_TOP_PARAM-before`, `BUG-029-TC_TOP_PARAM-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi.sv` generate `$error` checks; `m_qspi_axi_xip.sv` base zero-extended to 64 bits; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-030 Undefined encodings

| Field | Value |
|---|---|
| ID | BUG-030 |
| Title | Undefined encodings |
| Review ID | PB-29 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_ILLEGAL_ENC, TC_TGT_EVENTS, TC_TOP_TGT_EVENTS, TC_INVALID_CMD |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_ILLEGAL_ENC TC_TGT_EVENTS TC_TOP_TGT_EVENTS TC_INVALID_CMD` |
| Symptom | Mode counts not matching the lanes, illegal word lengths and word mode with non-STD formats run undefined transfers |
| Expected | Rejected with fl_err; illegal target word length gives fl_err, no done and no tx_err |
| Root-cause analysis | Engine validity check and target frame end did not cover these encodings |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_ILLEGAL_ENC, TC_TGT_EVENTS, TC_TOP_TGT_EVENTS: before FAIL, after PASS; neighbour TC_INVALID_CMD PASS before and after; run IDs `BUG-030-TC_ILLEGAL_ENC-before`, `BUG-030-TC_ILLEGAL_ENC-after`, `BUG-030-TC_TGT_EVENTS-before`, `BUG-030-TC_TGT_EVENTS-after`, `BUG-030-TC_TOP_TGT_EVENTS-before`, `BUG-030-TC_TOP_TGT_EVENTS-after`, `BUG-030-TC_INVALID_CMD-before`, `BUG-030-TC_INVALID_CMD-after` in the session ledger; lint 53 -> 56 warnings, 6 new PINCONNECTEMPTY on unused status outputs, 3 fixed |
| Resolution | `m_qspi_controller_engine.sv` `w_cmd_invalid` extended; `m_qspi_target_engine.sv` `o_frame_cfg_err`; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-031 Target byte order undefined

| Field | Value |
|---|---|
| ID | BUG-031 |
| Title | Target byte order undefined |
| Review ID | PB-30 (review/vlsit_spec_2026-12-22.md) |
| Testcase | n/a |
| Seed | 1 (deterministic) |
| Reproduction | n/a (specification) |
| Symptom | The byte rule for target words and controller word mode was not stated |
| Expected | Little-endian rule for byte-counted controller transfers; target and word-mode words are serial vectors |
| Root-cause analysis | Specification gap |
| Classification | Specification gap |
| Proposed action | Update specification |
| Engineer Confirmation | Update specification |
| Evidence | Specification change only, no RTL testcase |
| Resolution | Specification only: section 6.3; spec v0.4; branch `fix/bug-006-031`; commit b995fdc |
| Status | Closed |

### BUG-032 Controller CS decoded combinationally from the FSM state

| Field | Value |
|---|---|
| ID | BUG-032 |
| Title | Controller CS decoded combinationally from the FSM state |
| Review ID | Found during the BUG-006..BUG-031 fix work (not in review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_CS_GLITCH, TC_IDLE_CPOL, TC_PHASE_EDGE |
| Seed | 0 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_CS_GLITCH` |
| Symptom | `o_spi_cs_ctrl_n` is a combinational decode of the 4-bit state register and drives the pad directly. Transitions that flip several state bits (SETUP->OPCODE, OPCODE->MODE/DUMMY, ADDR->MODE) can pass the IDLE code and pulse CS high inside a command; HIGH->IDLE and LOAD->SETUP can pass an active code and pulse CS low between commands. Icarus shows 25 to 168 CS value changes per command instead of 2 |
| Expected | CS falls once and rises once per command, glitch-free at the pad |
| Root-cause analysis | `m_qspi_controller_engine.sv` `p_com_serial_pads` decoded CS from `reg_fsm_ctrl_current_state` without a flop; `m_qspi.sv` connects it straight to the output port |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_CS_GLITCH: before FAIL, after PASS; neighbours TC_IDLE_CPOL and TC_PHASE_EDGE PASS after; full bug regression 29/29 PASS; run IDs `BUG-032-TC_CS_GLITCH-before`, `BUG-032-TC_CS_GLITCH-after`, `BUG-032-TC_IDLE_CPOL-after`, `BUG-032-TC_PHASE_EDGE-after` in the session ledger; lint 56 -> 56, no new warning. The simulator shows only the zero-delay re-evaluation pulses; the multi-bit decode hazard itself is a structural finding |
| Resolution | `m_qspi_controller_engine.sv`: CS decoded from `w_fsm_ctrl_nxt_state` and registered in `reg_cs_n` (same edge as the state, CS timing unchanged); spec v0.5; branch `fix/bug-032`; commit 6798d0e |
| Status | Closed |

### BUG-033 Clock-domain synchronisers written as plain RTL flops

| Field | Value |
|---|---|
| ID | BUG-033 |
| Title | Clock-domain synchronisers written as plain RTL flops |
| Review ID | review/cdc_2026-12-23 F-01 (engineer decision: fix; synchronisers must be library cells) |
| Testcase | TC_CDC_SYNC_CELLS, TC_TOP_XIP_CDC |
| Seed | 0 (deterministic; TC_TOP_XIP_CDC uses the jitter model) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_CDC_SYNC_CELLS` |
| Symptom | Five two-flop synchronisers are RTL flop chains, not `VLSIT_CELL_SYNC_*` cells: the mailbox request and acknowledge toggles (used by all four mailboxes, including the BUG-015 XIP profile mailbox), the TX-head acknowledge, and the target CS and partial-word flag into APB. The CDC flow, the `dont_touch` handling and the MTBF data of the library apply to the cells only |
| Expected | Every synchroniser is a library synchroniser cell |
| Root-cause analysis | `m_qspi_mailbox.sv:56-57,74-75`, `m_qspi_target_tx_head.sv:51-52`, `m_qspi_target_engine.sv:309-313` declared the stages as `reg_*_sync_1/2` flops |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_CDC_SYNC_CELLS: before FAIL (10 plain-flop stages), after PASS; TC_TOP_XIP_CDC PASS after, with the jitter model now also on the mailbox handshake (0/150 torn); run IDs `BUG-033-TC_CDC_SYNC_CELLS-before`, `BUG-033-TC_CDC_SYNC_CELLS-after`, `BUG-033-TC_TOP_XIP_CDC-after`; lint 56 -> 56 |
| Resolution | `m_qspi_mailbox.sv`, `m_qspi_target_tx_head.sv`: `VLSIT_CELL_SYNC_2FF_RN`; `m_qspi_target_engine.sv`: `VLSIT_CELL_SYNC_2FF_SN` for CS (resets inactive) and `VLSIT_CELL_SYNC_2FF_RN` for the partial flag; same latency and reset values; spec v0.6 section 7.2; branch `fix/bug-033-036`; commit 12d006e |
| Status | Closed |

### BUG-034 CTRL cpol/en/role cross to the serial engine as independent bits

| Field | Value |
|---|---|
| ID | BUG-034 |
| Title | CTRL cpol/en/role cross to the serial engine as independent bits |
| Review ID | review/cdc_2026-12-23 F-02 (engineer decision: fix with library cells) |
| Testcase | TC_TOP_CTRL_CDC, TC_TOP_ROLE_VETO, TC_TOP_FLUSH |
| Seed | 0 (jitter model, `$urandom` default seed) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_CTRL_CDC` |
| Symptom | `u_cfg_sync_serial` synchronised `{cpol, en, role}` bit by bit. With the jitter model, the serial-domain copy held a value software never wrote in 755 of 4054 samples while CTRL alternated between 0x1 and 0x6 |
| Expected | The serial engine only sees programmed CTRL values |
| Root-cause analysis | `m_qspi.sv:568` used `m_qspi_sync_bus` (one 2FF per bit) for a value whose bits are consumed together (`~en | role` flush, `en & ~role` ready, `cpol` idle level) |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_CTRL_CDC: before FAIL (755 mixed samples), after PASS (0); TC_TOP_ROLE_VETO and TC_TOP_FLUSH PASS after; run IDs `BUG-034-TC_TOP_CTRL_CDC-before`, `BUG-034-TC_TOP_CTRL_CDC-after`, `BUG-034-TC_TOP_ROLE_VETO-after`, `BUG-034-TC_TOP_FLUSH-after`; lint: one more PINCONNECTEMPTY for the unused `o_dst_valid` of the new mailbox, the same accepted pattern as the XIP profile mailbox |
| Resolution | `m_qspi.sv`: `u_ctrl_mailbox_serial` (`m_qspi_mailbox`, library sync cells after BUG-033) re-sends the bundle on change; mailbox output resets to 0, the CSR reset of the three fields; spec v0.6 section 7.2; branch `fix/bug-033-036`; commit 12d006e |
| Status | Closed |

### BUG-035 Block SDC clock periods are literal placeholders

| Field | Value |
|---|---|
| ID | BUG-035 |
| Title | Block SDC clock periods are literal placeholders |
| Review ID | review/cdc_2026-12-23 F-04 (engineer decision: fix) |
| Testcase | TC_SDC_PERIODS |
| Seed | n/a |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_SDC_PERIODS` (needs `tclsh`) |
| Symptom | `constraints/m_qspi.sdc` created the four clocks and the inter-domain bounds from literal periods, so the integrator's clocks were not applied and the crossing bounds did not follow them |
| Expected | Periods come from integrator variables and every bound is derived from them |
| Root-cause analysis | Candidate SDC from the CDC review used fixed numbers (spec DEC-005 leaves frequencies to the SoC) |
| Classification | SDC defect |
| Proposed action | Fix SDC |
| Engineer Confirmation | Fix SDC |
| Evidence | TC_SDC_PERIODS: before FAIL (10 errors), after PASS; run IDs `BUG-035-TC_SDC_PERIODS-before`, `BUG-035-TC_SDC_PERIODS-after` |
| Resolution | `constraints/m_qspi.sdc`: `QSPI_APB_PERIOD`, `QSPI_AXI_PERIOD`, `QSPI_SERIAL_PERIOD`, `QSPI_TGT_PERIOD` with defaults and a warning; bounds derived from them (target domain half an SCLK period); `CLK_TGT_CS` for the BUG-036 flops; CS false paths cover every CS synchroniser; spec v0.6 section 17.1.3; branch `fix/bug-033-036`; commit 12d006e |
| Status | Closed |

### BUG-036 Target frame configuration and TX-head state held by latches

| Field | Value |
|---|---|
| ID | BUG-036 |
| Title | Target frame configuration and TX-head state held by latches |
| Review ID | review/cdc_2026-12-23 F-03 (engineer decision: fix, never use a latch) |
| Testcase | TC_NO_LATCH, TC_TOP_HEAD_RACE, TC_TOP_TGT_CLKSEL, TC_TOP_TGT_EVENTS |
| Seed | 0 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_NO_LATCH` |
| Symptom | `m_qspi_tgt_fifo_clock.sv` held CPHA, enable, bit order, word length, the two edge selectors and the TX-head valid/token in 13 `VLSIT_CELL_LAT_L` latches that closed on the raw asynchronous CS; the head latches could go metastable when software wrote the head as CS fell |
| Expected | No latch in the IP; configuration quasi-static, head state sampled by flops |
| Root-cause analysis | The latches were the frame-hold mechanism of DEC-016/DEC-018 |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_NO_LATCH: before FAIL (8 latch references), after PASS; TC_TOP_HEAD_RACE, TC_TOP_TGT_CLKSEL and TC_TOP_TGT_EVENTS PASS after; full bug regression 34/34 PASS; run IDs `BUG-036-TC_NO_LATCH-before`, `BUG-036-TC_NO_LATCH-after`, `BUG-036-TC_TOP_HEAD_RACE-after`, `BUG-036-TC_TOP_TGT_CLKSEL-after`, `BUG-036-TC_TOP_TGT_EVENTS-after`; lint LATCHDLY gone |
| Resolution | `m_qspi.sv`: edge selector and CPHA in APB flops updated only while the target is disabled; enable, bit order and word length in APB flops updated only while the synchronised CS is inactive; `m_qspi_tgt_fifo_clock.sv`: TX-head valid/token in two `VLSIT_CELL_DFF_RN` clocked by the CS-active edge (`VLSIT_CELL_CKINV`), so BUG-028 behaviour is kept; spec v0.6 CDC-005; branch `fix/bug-033-036`; commit 12d006e |
| Status | Closed |

### BUG-037 Shared FIFO dependency not pinned and not re-verified

| Field | Value |
|---|---|
| ID | BUG-037 |
| Title | Shared FIFO dependency not pinned and not re-verified |
| Review ID | review/vlsit_spec_2026-12-22.md F-024 (engineer decision: fix, user in chat 2026-12-23 "Fix F-024 first") |
| Testcase | TC_AFIFO_PIN, TC_AFIFO_CONTRACT, TC_TGT_TX_ORDER, TC_TOP_FLUSH |
| Seed | 1 (AFIFO simulation synchroniser model default) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_AFIFO_PIN` |
| Symptom | QSPI compiles 001_AsyncGrayFIFO through relative paths without naming a version. The FIFO became show-ahead (DEC-022) and gained `o_rd_blk` after the QSPI RTL was written; nothing in QSPI detected it, which led to PB-05/BUG-005 and an unconnected-port lint warning |
| Expected | The FIFO version QSPI is verified with is pinned, its read latency is specified, and a change is detected and re-verified |
| Root-cause analysis | `rtl/filelist.f` and spec section 10.5 named no FIFO version; no testcase covered the FIFO semantics QSPI relies on; `m_qspi_async_fifo.sv` left `o_rd_blk` unconnected |
| Classification | RTL defect (integration) |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_AFIFO_PIN: before FAIL (no pin), after PASS; TC_AFIFO_CONTRACT PASS on the pinned FIFO and FAIL (3 errors) on a mutant FIFO with one extra read-latency cycle; TC_TGT_TX_ORDER and TC_TOP_FLUSH PASS after; full bug regression 36/36 PASS; run IDs `BUG-037-TC_AFIFO_PIN-before`, `BUG-037-TC_AFIFO_PIN-after`, `BUG-037-TC_AFIFO_CONTRACT-after`, `BUG-037-TC_TGT_TX_ORDER-after`, `BUG-037-TC_TOP_FLUSH-after`; lint 56 -> 56 (PINMISSING replaced by PINCONNECTEMPTY for `o_rd_blk`) |
| Resolution | `rtl/filelist.f`: `# DEPENDENCY 001_AsyncGrayFIFO 68f6a485c0f8...`; `m_qspi_async_fifo.sv`: `o_rd_blk` connected open with its reason; new `tb_qspi_afifo_contract.sv`; run script TC_AFIFO_PIN and TC_AFIFO_CONTRACT; spec v0.7 section 10.5; branch `fix/bug-037`; commit adcd082 |
| Status | Closed |

### BUG-038 Serial engine paths too deep for 600 MHz

| Field | Value |
|---|---|
| ID | BUG-038 |
| Title | Serial engine paths too deep for 600 MHz |
| Review ID | None; timing target set by the engineer (user, in chat 2026-12-23: 600 MHz, fewer than 16 logic stages) |
| Testcase | TC_TIMING_600, TC_WRITE_MODES, TC_PHASE_EDGE, TC_WORD_LEN |
| Seed | 1 (AFIFO simulation synchroniser model default) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TIMING_600` |
| Symptom | Divider compare, bit and byte counters, phase end, next phase and the TX/RX shifters are evaluated in one `i_clk_serial` cycle |
| Expected | Every path settles within 1667 ps and has at most 15 cells |
| Root-cause analysis | `m_qspi_controller_engine.sv` computed the SCLK tick, the last-group test, the next phase and the shifter load from counters in the same cycle; the command check and the capture were one step |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TIMING_600: before FAIL, after PASS. Worst delay and depth of the paths of this clock: default 2237 ps / 26 cells (24 over) -> 1048 ps / 13 cells; XIP on 2120 ps / 29 cells (25 over) -> 1192 ps / 13 cells; largest 2782 ps / 40 cells (29 over) -> 1189 ps / 14 cells. Old/new engine comparison: 1 800 random commands on the final RTL (seeds 21-23) and 4 200 on its two previous revisions, 0 mismatches on driven pins, received data and status. Full bug regression 37/37 PASS; run IDs `BUG-038-TC_TIMING_600-before`, `BUG-038-TC_TIMING_600-after` in the session ledger; lint 56 -> 58: one UNSIGNED warning fixed, three PINCONNECTEMPTY added for shared FIFO outputs that the local storage and level logic replace (`o_full_thr`, `o_empty_thr`, `o_mem_rd_addr`). The timing numbers are a pre-layout estimate without wire load, clock tree or process corners |
| Resolution | `m_qspi_controller_engine.sv`: new CHECK state, down-counting divider with registered tick, registered last-group flags, lane selects, next phase, SCLK, CS and OE. A command starts at most two `i_clk_serial` cycles later; the SCLK, CS and IO sequence inside a command is unchanged; spec v0.8; branch `fix/600mhz-findings`; commit c9101c3 |
| Status | Closed |

### BUG-039 FIFO read, write and strobe paths too deep for 600 MHz

| Field | Value |
|---|---|
| ID | BUG-039 |
| Title | FIFO read, write and strobe paths too deep for 600 MHz |
| Review ID | None; timing target set by the engineer (user, in chat 2026-12-23: 600 MHz, fewer than 16 logic stages) |
| Testcase | TC_TIMING_600, TC_AFIFO_CONTRACT, TC_TOP_STATUS, TC_TOP_XIP_STALL |
| Seed | 1 (AFIFO simulation synchroniser model default) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TIMING_600` |
| Symptom | APB address decode drives the FIFO push and pop in the same cycle; the show-ahead read passes the pop through the pointer adder and the storage multiplexer; the write-side level uses a Gray conversion, a subtraction and a compare in one cycle |
| Expected | Every path settles within 1667 ps and has at most 15 cells |
| Root-cause analysis | `m_qspi.sv` connected the decoded strobes straight to the FIFOs; `m_qspi_async_fifo.sv` used the shared FIFO top with its storage read by the next pointer |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TIMING_600: before FAIL, after PASS. Worst delay and depth of the paths of this clock: default 1665 ps / 22 cells (14 over) -> 993 ps / 12 cells; XIP on 1580 ps / 22 cells (14 over) -> 1147 ps / 13 cells; largest 1821 ps / 27 cells (82 over) -> 1098 ps / 14 cells. TC_AFIFO_CONTRACT now runs at FIFO depths 2, 16 and 64. Full bug regression 37/37 PASS; run IDs `BUG-039-TC_TIMING_600-before`, `BUG-039-TC_TIMING_600-after` in the session ledger; lint 56 -> 58: one UNSIGNED warning fixed, three PINCONNECTEMPTY added for shared FIFO outputs that the local storage and level logic replace (`o_full_thr`, `o_empty_thr`, `o_mem_rd_addr`). The timing numbers are a pre-layout estimate without wire load, clock tree or process corners |
| Resolution | `m_qspi.sv`: registered FIFO strobes (no APB wait state added); new `m_qspi_fifo_mem.sv`: local storage with a registered one-hot read select; `m_qspi_async_fifo.sv`: uses `m_vlsit_afifo_wr` and `m_vlsit_afifo_rd` of the pinned shared FIFO unchanged, three-step write level, full flag from a Gray compare; `m_qspi_xip_serial.sv` and `m_qspi_xip_rsp_pack.sv`: registered push and pop; spec v0.8; branch `fix/600mhz-findings`; commit c9101c3 |
| Status | Closed |

### BUG-040 AXI read address check too deep for 600 MHz

| Field | Value |
|---|---|
| ID | BUG-040 |
| Title | AXI read address check too deep for 600 MHz |
| Review ID | None; timing target set by the engineer (user, in chat 2026-12-23: 600 MHz, fewer than 16 logic stages) |
| Testcase | TC_TIMING_600, TC_TOP_XIP_CFG, TC_TOP_XIP_EVENTS |
| Seed | 1 (AFIFO simulation synchroniser model default) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TIMING_600` |
| Symptom | The window, 4 KiB page, alignment and profile checks run from the `i_axi_ar*` inputs to the request registers in one `i_clk_axi` cycle |
| Expected | Every path settles within 1667 ps and has at most 15 cells |
| Root-cause analysis | `m_qspi_axi_xip.sv` added the burst length to the full address and compared it with the window and page limits before the first flop |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TIMING_600: before FAIL, after PASS. Worst delay and depth of the paths of this clock: default 714 ps / 11 cells (0 over) -> 736 ps / 11 cells; XIP on 1629 ps / 28 cells (9 over) -> 972 ps / 11 cells; largest 2221 ps / 36 cells (19 over) -> 1153 ps / 12 cells. Old/new comparison of 40 000 random and boundary bursts in 5 address and window configurations: 0 mismatches; a deliberately wrong window compare is detected. Full bug regression 37/37 PASS; run IDs `BUG-040-TC_TIMING_600-before`, `BUG-040-TC_TIMING_600-after` in the session ledger; lint 56 -> 58: one UNSIGNED warning fixed, three PINCONNECTEMPTY added for shared FIFO outputs that the local storage and level logic replace (`o_full_thr`, `o_empty_thr`, `o_mem_rd_addr`). The timing numbers are a pre-layout estimate without wire load, clock tree or process corners |
| Resolution | `m_qspi_axi_xip.sv`: the address is captured first, then decoded, added and compared in three steps; `o_axi_arready` is a flop. The accept or reject decision comes three `i_clk_axi` cycles later; spec v0.8; branch `fix/600mhz-findings`; commit c9101c3 |
| Status | Closed |

### BUG-041 Target engine paths too deep for 600 MHz logic depth limit

| Field | Value |
|---|---|
| ID | BUG-041 |
| Title | Target engine paths too deep for 600 MHz logic depth limit |
| Review ID | None; timing target set by the engineer (user, in chat 2026-12-23: 600 MHz, fewer than 16 logic stages) |
| Testcase | TC_TIMING_600, TC_TGT_TX_ORDER, TC_TGT_PARTIAL, TC_TGT_EVENTS |
| Seed | 1 (AFIFO simulation synchroniser model default) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TIMING_600` |
| Symptom | Word-length check, word-end compare and output bit index are evaluated from the frame configuration and the bit counter in one SCLK edge |
| Expected | Every path settles within 1667 ps and has at most 15 cells |
| Root-cause analysis | `m_qspi_target_engine.sv` compared the counter plus one with the word length and subtracted the bit index from it in front of the 32-to-1 output multiplexer |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TIMING_600: before FAIL, after PASS. Worst delay and depth of the paths of this clock: default 1592 ps / 18 cells (21 over) -> 912 ps / 12 cells; XIP on 1592 ps / 19 cells (20 over) -> 912 ps / 12 cells; largest 1752 ps / 21 cells (70 over) -> 1014 ps / 11 cells. Old/new comparison of 18 000 random frames (seeds 1-6), 0 mismatches on pins, FIFO strobes, received data and events; a deliberately wrong word-end flag is detected. Full bug regression 37/37 PASS; run IDs `BUG-041-TC_TIMING_600-before`, `BUG-041-TC_TIMING_600-after` in the session ledger; lint 56 -> 58: one UNSIGNED warning fixed, three PINCONNECTEMPTY added for shared FIFO outputs that the local storage and level logic replace (`o_full_thr`, `o_empty_thr`, `o_mem_rd_addr`). The timing numbers are a pre-layout estimate without wire load, clock tree or process corners |
| Resolution | `m_qspi_target_engine.sv`: the frame configuration is decoded in APB flops, the word-end flags and the output bit index are registered one bit ahead. A frame configuration write takes effect one `i_clk_apb` cycle later; spec v0.8; branch `fix/600mhz-findings`; commit c9101c3 |
| Status | Closed |

### BUG-042 Delivered filelist does not elaborate

| Field | Value |
|---|---|
| ID | BUG-042 |
| Title | Delivered filelist does not elaborate |
| Review ID | F-002, F-028 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_FILELIST |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_FILELIST` |
| Symptom | `rtl/filelist.f` alone stops with 10 unknown modules; read without a define, the shared synchronizers bring their simulation model into synthesis |
| Expected | The filelist elaborates `m_qspi` alone, for simulation and for synthesis |
| Root-cause analysis | `rtl/filelist.f` named no file of `000_Common`; the tests and `syn/run_syn.sh` collected those files themselves, so nothing showed the gap. The synthesis define `VLSIT_SYNTHESIS` was not documented, and `#` comments are not accepted by every tool |
| Classification | RTL defect (integration) |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_FILELIST: before FAIL (10 modules missing), after PASS with and without the define. Full bug regression 42/42 PASS including TC_TIMING_600; run IDs `BUG-042-TC_FILELIST-before`, `BUG-042-TC_FILELIST-after` in the session ledger; lint 58 -> 58 warnings, none added; rule check adds no finding |
| Resolution | `rtl/filelist.f`: all shared cells and library modules, `//` comments, synthesis define stated; `syn/run_syn.sh` reads only this filelist; spec v0.9; branch `fix/600mhz-findings`; commit 686cbf4 |
| Status | Closed |

### BUG-043 Target clocks and frame reset not controllable in scan

| Field | Value |
|---|---|
| ID | BUG-043 |
| Title | Target clocks and frame reset not controllable in scan |
| Review ID | F-010 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_SCAN_CONTROL, TC_TOP_SCAN, TC_SDC_PERIODS |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_SCAN_CONTROL` |
| Symptom | Target flops are clocked by multiplexed external SCLK or by chip select, and are reset by the chip-select pad and by synchronizer flops; no scan control exists |
| Expected | In scan mode the clock and the reset of every flop come from pins; in functional mode the scan pins have no effect |
| Root-cause analysis | `m_qspi_tgt_fifo_clock.sv`, `m_qspi_target_engine.sv` and `m_qspi_reset_sync.sv` had no test override; the specification left DFT open |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_SCAN_CONTROL and TC_TOP_SCAN: before FAIL (no scan control), after PASS: 5 759 flops traced to pins (XIP configuration, before optimization). Four copies with one multiplexer disabled each are detected by both tests. With `i_scan_mode = 0` the netlist cell counts equal the previous RTL except the address compare and read input of `qspi_id`; old/new target engine comparison of 4 000 random frames: 0 mismatches. Full bug regression 42/42 PASS including TC_TIMING_600; run IDs `BUG-043-TC_SCAN_CONTROL-before`, `BUG-043-TC_SCAN_CONTROL-after` in the session ledger; lint 58 -> 58 warnings, none added; rule check adds no finding |
| Resolution | New ports `i_scan_mode`, `i_clk_scan`, `i_rst_n_scan`; library multiplexer cells for three target clocks, four domain resets and the frame reset; `constraints/m_qspi.sdc` sets `i_scan_mode` to 0; `syn/sta.py` ignores the scan pins when it names a clock; spec v0.9; branch `fix/600mhz-findings`; commit 686cbf4 |
| Status | Closed |

### BUG-044 No identification register, busy undefined

| Field | Value |
|---|---|
| ID | BUG-044 |
| Title | No identification register, busy undefined |
| Review ID | F-021 (review/vlsit_spec_2026-12-22.md) |
| Testcase | TC_TOP_ID, TC_TOP_BUSY |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_ID` |
| Symptom | Software cannot read which IP and version it drives; the specification does not say what sets `qspi_sts.busy` |
| Expected | A read-only register reports IP code and version; every status bit is defined |
| Root-cause analysis | The CSR workbook had no such register and described `busy` only as an active serial transaction, while the RTL also covers pending commands, open XIP bursts and target chip select |
| Classification | Specification gap |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_ID: before FAIL (reads 0), after PASS. TC_TOP_BUSY passes on both: the RTL behavior was right, only its definition was missing. Full bug regression 42/42 PASS including TC_TIMING_600; run IDs `BUG-044-TC_TOP_ID-before`, `BUG-044-TC_TOP_ID-after` in the session ledger; lint 58 -> 58 warnings, none added; rule check adds no finding |
| Resolution | `qspi_CSR_Specification_RTL.xlsx`: `qspi_id` at `0x0038` (`0x51530100`) and a full `busy` description; CSR regenerated with generator v3.3 (`2d651c0`), other registers unchanged; `m_qspi.sv` drives the constants; spec v0.9; branch `fix/600mhz-findings`; commit 686cbf4 |
| Status | Closed |

### BUG-045 XIP address-byte code differs from the CSR workbook

| Field | Value |
|---|---|
| ID | BUG-045 |
| Title | XIP address-byte code differs from the CSR workbook |
| Review ID | Found while fixing the specification (phase 3) |
| Testcase | TC_TOP_XIP_ABYTES |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_XIP_ABYTES` |
| Symptom | Value 0 (the reset value) sends no address phase, 1 sends three address bytes, 2 sends four and 3 returns SLVERR. A 4-byte 1-1-1 read takes 48, 72 and 80 SCLK cycles for 0, 1 and 2 |
| Expected | CSR workbook, the register authority (spec 2.2): 0 = three address bytes, 1 = four, 2 and 3 reserved |
| Root-cause analysis | `m_qspi.sv` hands the raw field to `m_qspi_axi_xip.sv`, which copies it into the serial command. The engine decodes it with the encoding of `qspi_cmd.addr_bytes` (0 none, 1 three, 2 four). The existing XIP tests program 1 for three bytes, so they follow the RTL and could not show the difference |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_XIP_ABYTES: before FAIL (0 sends no address, 1 sends three bytes, 2 accepted), after PASS. Full bug regression 44/44 PASS including TC_TIMING_600; lint 58 -> 58 warnings, none added; rule check 84 errors and 39 warnings, unchanged; run IDs `BUG-045-TC_TOP_XIP_ABYTES-before`, `BUG-045-TC_TOP_XIP_ABYTES-after` in the session ledger |
| Resolution | `m_qspi_axi_xip.sv`: translates the workbook code (0 three, 1 four) to the serial command code; codes 2 and 3 reject the burst in the AXI check. Existing XIP tests use the workbook code. Spec v0.11 section 9; branch `fix/600mhz-findings`; commit 655aabf |
| Status | Closed |

### BUG-046 Interrupt injection is a level, not a rising-edge event

| Field | Value |
|---|---|
| ID | BUG-046 |
| Title | Interrupt injection is a level, not a rising-edge event |
| Review ID | Found while fixing the specification (phase 3) |
| Testcase | TC_TOP_IRQ_INJ |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_IRQ_INJ` |
| Symptom | The raw bit stays 0, the status bit and `o_int_qspi` go to 1 and stay 1 after the W1C write; only writing 0 to the injection bit clears them |
| Expected | CSR workbook: writing 0 and then 1 injects a rising-edge event into the raw bit, which W1C then clears |
| Root-cause analysis | `m_qspi.sv` ORs the injection bit with the raw bit in `o_int_qspi` and in the status read data; no edge detection sets the raw bit. An interrupt handler that clears causes with W1C cannot finish under injection |
| Classification | RTL defect |
| Proposed action | Fix RTL |
| Engineer Confirmation | Fix RTL |
| Evidence | TC_TOP_IRQ_INJ: before FAIL (raw stays 0, W1C has no effect), after PASS for all four causes, masked and enabled. Full bug regression 44/44 PASS including TC_TIMING_600; lint 58 -> 58 warnings, none added; rule check 84 errors and 39 warnings, unchanged; run IDs `BUG-046-TC_TOP_IRQ_INJ-before`, `BUG-046-TC_TOP_IRQ_INJ-after` in the session ledger |
| Resolution | `m_qspi.sv`: four flops detect a 0 to 1 change of each injection bit and set the raw cause; the level term is removed from `o_int_qspi` and `qspi_irq_sts`. Spec v0.11 section 6.5; branch `fix/600mhz-findings`; commit 655aabf |
| Status | Closed |

### BUG-047 CSR workbook descriptions are behind the decided behavior

| Field | Value |
|---|---|
| ID | BUG-047 |
| Title | CSR workbook descriptions are behind the decided behavior |
| Review ID | Found while fixing the specification (phase 3) |
| Testcase | None (text only) |
| Seed | 1 (deterministic) |
| Reproduction | Compare the workbook field descriptions with spec v0.10 sections 6.5 and 9 |
| Symptom | `qspi_len.byte_count` is described only as bytes; `rx_err` includes an invalid RX FIFO access; `done`, `rx_err`, `tx_err` and `fl_err` describe only the indirect command and not the target frame, role-veto and flush sources |
| Expected | The descriptions state the behavior decided for BUG-008, BUG-010, BUG-013, BUG-014 and BUG-026 |
| Root-cause analysis | Those fixes changed the RTL and the specification but not the descriptions in `spec/qspi_CSR_Specification_RTL.xlsx`. No address, access type or reset value is affected |
| Classification | Specification defect |
| Proposed action | Update specification |
| Engineer Confirmation | Update specification |
| Evidence | Regenerated with generator v3.3 (`2d651c0`): both CSR `.sv` files are identical. Full bug regression 44/44 PASS including TC_TIMING_600; lint 58 -> 58 warnings, none added; rule check 84 errors and 39 warnings, unchanged |
| Resolution | `spec/qspi_CSR_Specification_RTL.xlsx`: descriptions of `byte_count`, XIP `addr_bytes` and the four causes in all four interrupt registers; `spec/csr/debug.json` and the recorded workbook hash updated; branch `fix/600mhz-findings`; commit 655aabf |
| Status | Closed |

### BUG-048 XIP mode bits are taken from the wrong end of mode_value

| Field | Value |
|---|---|
| ID | BUG-048 |
| Title | XIP mode bits are taken from the wrong end of mode_value |
| Review ID | Found by the specification tests of phase 4 |
| Testcase | TEST-001 |
| Seed | 1 (also 2, 3 and 4) |
| Reproduction | `sh verification/tests/run_req_tests.sh -c def -t 1` |
| Symptom | With `qspi_xip_mode.mode_count` 1 to 7 and MSB-first order, the pins carry the high-order bits of `mode_value`. Example: count 4 and value 0x0A sends 0x0 instead of 0xA. Count 8 and LSB-first order are correct |
| Expected | The low-order `mode_count` bits, most significant selected bit first (workbook, `qspi_xip_mode.mode_count`) |
| Root-cause analysis | `rtl/m_qspi_controller_engine.sv:511` left-aligns the whole 8-bit value whatever the count is. Impact: a flash command with fewer than 8 mode bits gets wrong mode bits, which can switch its continuous-read mode; software can work around it by shifting the value |
| Classification | RTL defect |
| Proposed action | Fix RTL: align by the count when the command is captured, so that the 600 MHz path does not grow. Alternative: keep the RTL and change the workbook text to "high-order bits" |
| Engineer Confirmation | Fix RTL |
| Evidence | TEST-001 FAIL on the current RTL in the `def`, `wide`, `max` and `min` configurations, always on the same check. A trial copy that shifts the value left by 8 minus the count passes TEST-001 for SPI modes 0 and 3 in the default configuration. Specification regression 117/117 PASS; full bug regression 44/44 PASS including TC_TIMING_600; lint 58 -> 58 warnings, none added; rule check 84 errors and 39 warnings, unchanged; run IDs `BUG-048-TEST-001-before`, `BUG-048-TEST-001-after` in the session ledger |
| Resolution | `m_qspi_controller_engine.sv`: the CHECK state registers the value shifted left by 8 minus the count (`reg_mode_msb`), and the MSB-first load uses it; branch `fix/600mhz-findings`; commit 25f7e5c |
| Status | Closed |

### BUG-049 Refused partial-strobe CTRL write still sets fl_err

| Field | Value |
|---|---|
| ID | BUG-049 |
| Title | Refused partial-strobe CTRL write still sets fl_err |
| Review ID | Found by the specification tests of phase 4 |
| Testcase | TEST-009 |
| Seed | 1 (also 2 to 5) |
| Reproduction | `sh verification/tests/run_req_tests.sh -c def -t 9` |
| Symptom | A `qspi_ctrl` write with PSTRB = 0001 that changes `role` while the IP is busy returns PSLVERR and leaves the register unchanged, but sets the sticky `fl_err` cause |
| Expected | No state change: a write with PSTRB not all ones returns PSLVERR and does not update the CSR (specification section 11.4) |
| Root-cause analysis | The role veto in `rtl/m_qspi_apb_decode.sv:89` tests only `i_apb_pstrb[0]`, not the full strobe. Impact: one false error interrupt after a software access error |
| Classification | RTL defect |
| Proposed action | Fix RTL: test for the full strobe in the veto. Alternative: keep the RTL and document that `fl_err` is also set |
| Engineer Confirmation | Fix RTL |
| Evidence | TEST-009 FAIL on the current RTL in all five configurations with one check: IRQ_RAW 0x9, expected 0x1. A trial copy with the full-strobe test passes TEST-009 in the default configuration. Specification regression 117/117 PASS; full bug regression 44/44 PASS including TC_TIMING_600; lint 58 -> 58 warnings, none added; rule check 84 errors and 39 warnings, unchanged; run IDs `BUG-049-TEST-009-before`, `BUG-049-TEST-009-after` in the session ledger |
| Resolution | `m_qspi_apb_decode.sv`: the role veto requires all four strobes; branch `fix/600mhz-findings`; commit 25f7e5c |
| Status | Closed |

### BUG-050 Workbook limits dummy cycles to reads, the RTL applies them to all commands

| Field | Value |
|---|---|
| ID | BUG-050 |
| Title | Workbook limits dummy cycles to reads, the RTL applies them to all commands |
| Review ID | Found by the specification tests of phase 4 |
| Testcase | None (text only); TC_WRITE_MODES checks a write with dummy cycles |
| Seed | 1 |
| Reproduction | Compare `qspi_cmd.dummy_cyc` in the workbook with `rtl/m_qspi_controller_engine.sv` |
| Symptom | The workbook says the field "applies only when the selected command has an input data phase". The engine sends the programmed dummy cycles for writes and for commands without data too |
| Expected | Text and RTL agree |
| Root-cause analysis | The dummy phase depends only on the programmed count. Impact: software that leaves a read value in the field delays the write data by that many cycles, and the flash stores wrong data |
| Classification | Specification defect |
| Proposed action | Update specification: state that the count applies to every command and is 0 for commands without dummy cycles. Alternative: RTL ignores the field for writes |
| Engineer Confirmation | Update specification |
| Evidence | TC_WRITE_MODES PASS with dummy cycles in a 1-1-4 write. Regenerated with generator v3.3 (`2d651c0`): both CSR `.sv` files are identical |
| Resolution | `spec/qspi_CSR_Specification_RTL.xlsx`: description, usage and unit of `qspi_cmd.dummy_cyc`; `spec/csr/debug.json` and the recorded workbook hash updated; branch `fix/600mhz-findings`; commit 92b68ae |
| Status | Closed |

### BUG-051 Target can start inside an external frame when the serial reset is released late

| Field | Value |
|---|---|
| ID | BUG-051 |
| Title | Target can start inside an external frame when the serial reset is released late |
| Review ID | review/rdc_2026-12-23 F-01 |
| Testcase | TC_TOP_TGT_LATE_RST |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_TGT_LATE_RST` |
| Symptom | Software enables the target while `i_rst_n_serial` is still asserted. When it is released during an external frame, IO1 starts to drive in the middle of the frame (40 of 40 frames) and wrong words enter the RX FIFO (32 of 40 frames) |
| Expected | A frame that is already running at the target reset release is ignored; the next frame is received correctly (spec 7.3 allows different release times) |
| Root-cause analysis | The target reset needs both the APB and the serial reset, but `p_ff_tgt_frame_cfg` (`rtl/m_qspi.sv:974`), which holds the target enable, uses the APB reset only. In silicon the frame flops can also go metastable at the release |
| Classification | RTL defect |
| Proposed action | (a) Fix RTL: reset `p_ff_tgt_frame_cfg` with `w_rst_n_target`. (b) Keep the RTL and add to spec 7.3 that software enables the target only after `i_rst_n_serial` is released |
| Engineer Confirmation | Fix RTL |
| Evidence | `TC_TOP_TGT_LATE_RST` moves the release through 48 points of a frame. Before: FAIL, IO1 driven inside the frame at 47 points and wrong RX words at 32. After: PASS. Full bug regression 46/46 PASS including TC_TIMING_600; specification regression 117/117 PASS; lint 58 -> 58 warnings, none added; rule check 84 errors and 39 warnings, unchanged. Review evidence: `review/rdc_2026-12-23/sim/results.txt`; run IDs `BUG-051-TC_TOP_TGT_LATE_RST-before`, `BUG-051-TC_TOP_TGT_LATE_RST-after` in the session ledger |
| Resolution | `m_qspi.sv`: `p_ff_tgt_frame_cfg` uses `w_rst_n_target`, which is released on the same clock. Spec v0.14 section 7.3; branch `fix/bug-051-052`; commit 214686a |
| Status | Closed |

### BUG-052 A command can overtake the CTRL value it depends on and is flushed

| Field | Value |
|---|---|
| ID | BUG-052 |
| Title | A command can overtake the CTRL value it depends on and is flushed |
| Review ID | review/rdc_2026-12-23 F-02 |
| Testcase | TC_TOP_CMD_ORDER |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_CMD_ORDER` |
| Symptom | A legal command is dropped with `fl_err` and without `done`: 60 of 60 when it is started before the serial reset release; without any reset, after two CTRL writes, 25 of 30 at a serial period of 4 times the APB period and 30 of 30 at 8 times. None is lost at 2 times |
| Expected | A command that software starts after it wrote `en = 1` runs with that CTRL value |
| Root-cause analysis | CTRL and commands cross in two independent mailboxes (`rtl/m_qspi.sv:623`, `rtl/m_qspi_cdc.sv:77`). While an older CTRL value waits for its acknowledge, the newer one is held back, the command overtakes it, and `rtl/m_qspi_arbiter.sv:69` flushes it as disabled |
| Classification | RTL defect |
| Proposed action | (a) Fix RTL: hold the command in APB until the CTRL mailbox is idle (two gates). (b) Keep the RTL and add a waiting rule for software to the spec |
| Engineer Confirmation | Fix RTL |
| Evidence | `TC_TOP_CMD_ORDER` starts a command right after CTRL writes at serial periods of 2, 4, 8 and 16 times the APB period, and before the serial release. Before: FAIL, 16 of 20 commands flushed with `fl_err`. After: PASS, 20 of 20 done. XIP reads were checked for the same defect: they can get one SLVERR, a wait rule covers it (spec 11.2). Full bug regression 46/46 PASS including TC_TIMING_600; specification regression 117/117 PASS; lint 58 -> 58 warnings, none added; rule check 84 errors and 39 warnings, unchanged. Review evidence: `review/rdc_2026-12-23/sim/results.txt`; run IDs `BUG-052-TC_TOP_CMD_ORDER-before`, `BUG-052-TC_TOP_CMD_ORDER-after` in the session ledger |
| Resolution | `m_qspi.sv`: a command enters its mailbox only while `w_ctrl_mbx_idle` is 1. Spec v0.14 sections 7.2, 7.3 and 11.2; branch `fix/bug-051-052`; commit 214686a |
| Status | Closed |

### BUG-053 AXI request accepted during the internal reset is never answered

| Field | Value |
|---|---|
| ID | BUG-053 |
| Title | AXI request accepted during the internal reset is never answered |
| Review ID | Review comment given by the user in chat, 2026-12-25 |
| Testcase | TC_TOP_AXI_RST |
| Seed | 1 (deterministic); trial bench 1 to 4 |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_AXI_RST` |
| Symptom | A read or write address sent in the first 1 to 2 clock cycles after `i_rst_n_axi` rises gets READY but never a response. The manager waits without limit |
| Expected | READY stays 0 until the request can be kept, or the accepted request is answered |
| Root-cause analysis | The internal reset ends 2 or more `i_clk_axi` cycles after the pin. Until then the flops are held in reset, but `reg_ar_ready` resets to 1 and `o_axi_awready` is `~reg_wr_active & ~reg_bvalid`, which is also 1 (`m_qspi_axi_xip.sv`) |
| Classification | RTL defect |
| Proposed action | Fix RTL: both address READY outputs are flops that reset to 0 and rise when the channel is idle |
| Engineer Confirmation | Fix RTL |
| Evidence | Reproduced on `main` (`0d0888c`) with the trial bench, 2026-12-25. Start at +0: read and write without response for every seed; at +1: read for 4 of 4 seeds, write for 2 of 4; from +2: all answered. `TC_TOP_AXI_RST`: before FAIL (22 errors), after PASS. Specification regression 126/126 PASS. Full bug regression 48/48 PASS including TC_TIMING_600; lint 58 -> 58 warnings |
| Resolution | `m_qspi_axi_xip.sv`: `reg_ar_ready` and the new `reg_aw_ready` reset to 0 and rise when their channel is idle. Spec v0.16 section 7.3; branch `fix/rule-check`; commit `fe9b29b` |
| Status | Closed |

### BUG-054 APB access that starts during the internal reset hangs or loses a FIFO word

| Field | Value |
|---|---|
| ID | BUG-054 |
| Title | APB access that starts during the internal reset hangs or loses a FIFO word |
| Review ID | Review comment given by the user in chat, 2026-12-25 |
| Testcase | TC_TOP_APB_RST |
| Seed | 1 (deterministic); trial bench 1 to 4 |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_APB_RST` |
| Symptom | A register access whose SETUP phase falls in the first cycles after `i_rst_n_apb` rises never gets PREADY, so the APB bus hangs. A TX FIFO write in that time gets PREADY without an error, but the word is lost |
| Expected | The access waits with PREADY 0 and then completes with its normal effect |
| Root-cause analysis | The CSR block decodes the access from the SETUP phase only; when that cycle is still in reset it never answers. The FIFO and head windows drive PREADY 1 without looking at the reset (`m_qspi_apb_decode.sv`) |
| Classification | RTL defect |
| Proposed action | Fix RTL: a flop records that SETUP was seen out of reset; if it was missed, the CSR gets a SETUP cycle again and PREADY waits. Normal accesses get no extra wait state |
| Engineer Confirmation | Fix RTL |
| Evidence | Reproduced on `main` (`0d0888c`) with the trial bench, 2026-12-25. Register write: hangs at +0 and +1 for 4 of 4 seeds and at +2 for 1 of 4. Register read: hangs at +0 for 4 of 4 and at +1 for 3 of 4. TX FIFO word lost at +0 for 3 of 4 seeds and at +1 for 2 of 4. `TC_TOP_APB_RST`: before FAIL (8 errors), after PASS. Specification regression 126/126 PASS. Full bug regression 48/48 PASS including TC_TIMING_600; lint 58 -> 58 warnings |
| Resolution | `m_qspi_apb_decode.sv`: `reg_setup_seen` records a SETUP phase seen out of reset; without it the CSR gets SETUP again and PREADY waits. Spec v0.16 section 7.3; branch `fix/rule-check`; commit `fe9b29b` |
| Status | Closed |

### BUG-055 Fault in the unused target engine reports a running controller command as done

| Field | Value |
|---|---|
| ID | BUG-055 |
| Title | Fault in the unused target engine reports a running controller command as done |
| Review ID | REC-13 and OI-09 of the functional safety analysis (`safety/`, issue 0.2, 2026-12-27) |
| Testcase | TC_TOP_TGT_FAULT, TC_TOP_TGT_EN_EDGE |
| Seed | 1 (deterministic) |
| Reproduction | `sh verification/tests/run_bug_tests.sh TC_TOP_TGT_FAULT TC_TOP_TGT_EN_EDGE` |
| Symptom | In controller role, one upset flop in the target engine sets `done`, `rx_err` or `fl_err` while an indirect command still runs. Without a fault the behaviour is correct |
| Expected | Target frame events reach the interrupt causes only from target operation, also with a fault in the target engine. Events of a real frame are never lost |
| Root-cause analysis | The target engine checks role and enable at the CS rise (BUG-027), but `m_qspi_sts_irq` used its three event pulses without a check of its own, so a fault behind the first check was not stopped |
| Classification | RTL defect |
| Proposed action | Fix RTL: `m_qspi_sts_irq` gates the three events with the target enable delayed by two `i_clk_apb` cycles, the time from the check to the event. The undelayed enable loses genuine events when `qspi_ctrl` is written at the end of a frame |
| Engineer Confirmation | Fix RTL |
| Evidence | `TC_TOP_TGT_FAULT`: before FAIL (6 errors), after PASS (run IDs `BUG-055-TC_TOP_TGT_FAULT-before`, `BUG-055-TC_TOP_TGT_FAULT-after` in the session ledger). `TC_TOP_TGT_EN_EDGE`: PASS before and after, FAIL (4 errors) with the undelayed enable. Equivalence with the RTL before the fix: 4 492 points (default) and 4 520 points (XIP), 0 unproven; 3 unproven with the undelayed enable. Specification regression 126/126 PASS, one run repeated after a time limit (`verification/sim/req_2026-12-27`). Full bug regression 50/50 PASS, TC_TIMING_600 repeated after a wrong output path; lint 2 and 19 warnings, unchanged (`syn/SYN_REPORT_2026-12-27.md`) |
| Resolution | `m_qspi_sts_irq.sv`: `reg_target_en_d` and three gated events. Spec v0.19 section 6.5; branch `fix/bug-055`; commit `9bc3d59` |
| Status | Closed |

## 4. Closing rules

A `Fix RTL` bug is Closed when its Resolution names the commit and the run IDs of the same testcase
failing before and passing after the fix, and `close-check` passes.
