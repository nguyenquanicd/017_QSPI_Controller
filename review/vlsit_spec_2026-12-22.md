# Specification review of m_qspi (017_QSPI_Controller) - 2026-12-22

Scope: `spec/VLSIT_QSPI_CONTROLLER_HDS.md` v0.2 (Draft) reviewed against its standards, commercial
practice and ASIC feasibility, with a mandatory cross-check of the RTL in `rtl/` (commit `34c1201`)
because the requester asked for "review spec và RTL". The verification source set is absent
(`verification/env`, `tests`, `sim` hold only `.gitkeep`), so no requirement is proven by an
existing test. Severity mapping to the bilingual report `REVIEW_QSPI_SPEC_RTL.md`: Critical =
Blocker, High = Major, Medium = Minor, Low = Observation. Confidence: `FACT` = read in the code or
the specification, or reproduced in the reviewer's standalone simulation; `INFERENCE` = reasoned.

Tóm tắt (VI): Spec mô tả đầy đủ kiến trúc và quyết định thiết kế, nhưng RTL hiện tại có 5 lỗi mức
Critical (ghi sai dữ liệu flash, treo arbiter, dữ liệu target TX lệch một word) và không có bất kỳ
testbench nào. Kết luận: **Not ready** — phải sửa RTL, bổ sung verification và làm rõ các điểm mâu
thuẫn của spec trước khi tích hợp.

## 1. Summary

| Item | Value |
|---|---|
| Design | `m_qspi` |
| Review | Specification review |
| Date | 2026-12-22 |
| Review items | 25 |
| Items with issues | 24 |
| Potential bugs | 30 |
| Findings | 29 |
| Critical | 1 |
| High | 11 |
| Medium | 11 |
| Low | 6 |
| Waivable | 0 |
| Fixable | 29 |
| Engineer confirmed (2026-12-23) | 59 |
| Pending confirmation | 0 |

The severity counts above are those of the 29 findings (`F-`); the 30 potential bugs carry their
own severity: 5 Critical, 13 High, 10 Medium, 2 Low.

Verdict: **Not ready** (weighted score 1.78 / 5; the scorecard script prints "Conditional" because its Blocker rule overrides the < 2.5 threshold, see `REVIEW_QSPI_SPEC_RTL.md` section 2).

Evidence produced by this review (session folder `C:\AIUsage\sessions\2026-12-22_qspi-spec-rtl-review`):

| Evidence | Tool and version | Result |
|---|---|---|
| `logs/verilator_lint.log` | Verilator 5.055 devel rev v5.054-666, `--lint-only -Wall` top `m_qspi` | 0 errors, 53 warnings (20 UNUSEDSIGNAL, 12 PINCONNECTEMPTY, 12 BLKSEQ in `000_Common`, 5 UNUSEDPARAM, 1 PINMISSING `o_rd_blk`, 1 UNSIGNED, 1 LATCHDLY) |
| `logs/slang.log` | slang 12.1.0 | elaboration of `m_qspi` passes, 1 warning (unconnected `o_rd_blk`) |
| `logs/yosys_synth.log` | Yosys + yosys-slang plugin (OSS CAD Suite 2026-12-20) | not completed: frontend stops at `000_Common/rtl_lib/m_vlsit_afifo_cell_sync.sv:186` (simulation timing model) |
| `logs/eng_sim.log`, `logs/eng_sim_r3.log` | Icarus Verilog (OSS CAD Suite), standalone bench `scripts/eng_tb/tb_eng*.sv` on `m_qspi_controller_engine` | reproduces PB-01..PB-04, PB-08, PB-10, PB-11, PB-20 |
| `data/filelist_review.f` | review copy of `rtl/filelist.f` plus the 10 missing `000_Common` dependencies | used for all runs above; the repository is unchanged |

## 2. Review items

Every review point is checked one by one. Each item names its scope, the behaviour analysed in
detail (from the specification and from the RTL that implements it), what is expected, the result
and the related findings.

| Item | Title | Result | Related |
|---|---|---|---|
| RI-01 | Standard SPI controller CPOL/CPHA and bit order | issue | PB-03, PB-20, PB-22 |
| RI-02 | Controller word length 4-32 bits | issue | PB-09, F-006 |
| RI-03 | Multi-lane formats, lane mapping and turnaround | issue | PB-08, PB-29 |
| RI-04 | Command phase sequencing and command-only operations | issue | PB-01, PB-02 |
| RI-05 | Configuration snapshot, busy start and invalid configuration | issue | PB-01, PB-06, PB-13 |
| RI-06 | Controller TX underflow and RX overflow | issue | PB-04, PB-10, PB-11 |
| RI-07 | CS timing and SCLK divider | issue | PB-20, PB-22, F-013 |
| RI-08 | AXI XIP read acceptance and error checks | issue | PB-24, PB-28, F-007, F-023 |
| RI-09 | AXI R channel, backpressure and ordering | issue | PB-19 |
| RI-10 | AXI write path to the read-only window | pass | none |
| RI-11 | XIP/indirect arbitration and target-role blocking | issue | PB-06 |
| RI-12 | Role change control | issue | PB-07, F-005 |
| RI-13 | APB decode and FIFO/head windows | issue | PB-27 |
| RI-14 | CSR status, sticky events and interrupt | issue | PB-12, PB-25, F-012, F-015, F-021 |
| RI-15 | Target sample/shift clock selection and frame latching | issue | PB-23, F-019 |
| RI-16 | Target RX assembly, overflow and partial word | issue | PB-18, PB-26 |
| RI-17 | Target TX head and tail FIFO | issue | PB-05, PB-17, PB-30, F-024 |
| RI-18 | Target error and status crossing into APB | issue | PB-16, PB-21 |
| RI-19 | Configuration crossing to the AXI and serial domains | issue | PB-14 |
| RI-20 | Reset architecture and partial reset | issue | PB-15, F-008 |
| RI-21 | Parameters and elaboration checks | issue | PB-28, F-026 |
| RI-22 | Performance targets and XIP throughput | issue | F-009, F-027 |
| RI-23 | DFT, SDC and synthesis readiness | issue | F-010, F-011, F-025, F-028 |
| RI-24 | Verification evidence and traceability | issue | F-001, F-003, F-014 |
| RI-25 | Documentation, references and package integrity | issue | F-002, F-004, F-016, F-017, F-018, F-020, F-022, F-029 |

### RI-01 Standard SPI controller CPOL/CPHA and bit order

- Scope: REQ-MODE-001, REQ-MODE-006, OP-004, section 6.3 (lane mapping), WF-005.
- RTL: `m_qspi_controller_engine.sv:300-330` (edge generation, shift), `m_qspi_controller_engine.sv:427-440` (first shift), `m_qspi_controller_engine.sv:515-540` (IDLE/SETUP).
- Behaviour: At reset SCLK takes CPOL=0 (`qspi_ctrl.cpol` resets to 0) and CS is high. In IDLE the engine copies `i_cpol` of the held arbiter bundle into `reg_sclk`, so the idle level follows the last command rather than the CSR, and a CPOL change lands on the same `i_clk_serial` edge that asserts CS (PB-22). SETUP counts `cs_setup`, then OPCODE shifts eight bits on one lane. For CPHA=0 the first bit must be on the line before the first edge; the engine preloads it and suppresses the first shift with `reg_first_shift`. On DATA entry from OPCODE/ADDR/MODE the suppression is applied again without the `~reg_cpha` term used elsewhere, so in modes 0 and 2 the first data bit is sent twice and the last is lost (PB-03, reproduced: 0xA5 0x3C left as 0xD2 0x9E). MSB/LSB order and the byte swap of the 32-bit little-endian FIFO word (`m_qspi_controller_engine.sv:322-323`) are correct. After a CPHA=1 abort the trailing SCLK edge coincides with CS rise (PB-20).
- Expected: Correct serial stream in all four modes, SCLK at the CPOL idle level before CS falls and after CS rises (REQ-MODE-006, section 6.2 `o_clk_spi_ctrl`).
- Result: `issue`
- Related: PB-03, PB-20, PB-22

### RI-02 Controller word length 4-32 bits

- Scope: FEAT-001, REQ-MODE-007, section 9 row 1, OP-004, section 10.1 STD_CTRL.
- RTL: `m_qspi.sv:399` (`w_frame_word_bits` only to the target), `m_qspi_indirect.sv:99-117` (command bundle without word length), `m_qspi_controller_engine.sv:41-61` (no word-length port).
- Behaviour: `qspi_frame.word_len_m1` (6 bits, reset 7) is decoded to `w_frame_word_bits` and wired only to `m_qspi_tgt_fifo_clock`. The indirect snapshot carries opcode, address, format, dummy count, direction and a 16-bit byte count, and the controller engine counts whole bytes. A controller transfer can therefore only be a multiple of 8 bits; a 12-bit or 4-bit peripheral word cannot be produced, and the field has no effect in controller role. The specification itself is contradictory: REQ-MODE-007 asks for 4-32-bit words in controller role while section 9 and OP-004 say transfers are byte-counted, and the packing of non-byte words into 32-bit FIFO entries is not defined (F-006).
- Expected: Software-configurable 4-32-bit words in both roles with MSB/LSB order (REQ-MODE-007).
- Result: `issue`
- Related: PB-09, F-006

### RI-03 Multi-lane formats, lane mapping and turnaround

- Scope: REQ-MODE-003, REQ-MODE-004, REQ-MODE-005, section 6.3 lane rule, WF-008, SVA-003.
- RTL: `m_qspi_controller_engine.sv:300-306` (lane count per phase), `m_qspi_controller_engine.sv:353-403` (combinational IO and OE from state), `m_qspi_controller_engine.sv:586-587`.
- Behaviour: Lane counts per phase are correct for 1-1-1, 1-1-2, 1-2-2, 1-1-4, 1-4-4 and 4-4-4, and the MSB-first mapping (highest-order bit on the highest active lane) and LSB-first mapping match section 6.3. IO and OE are decoded combinationally from the FSM state, and in CPHA=1 the state advances on the last sample edge, so the next phase's first bit or the OE release for a read turnaround appears in the same `i_clk_serial` cycle that creates the SCLK sample edge; the target gets only pad-skew hold time (PB-08, reproduced for QPI mode 3 and a mode-1 read). Mode bits that are not a multiple of the lane width are rounded up to a full lane group, and the specification does not say which encodings are illegal (PB-29).
- Expected: Data and OE stable across the sample edge and changed on the shift edge; defined turnaround (section 6.2 `o_spi_io_oe`, section 6.3).
- Result: `issue`
- Related: PB-08, PB-29

### RI-04 Command phase sequencing and command-only operations

- Scope: OP-002, OP-003, section 10.1 INDIRECT_CMD, WF-003, WF-004.
- RTL: `m_qspi_controller_engine.sv:186-240` (next-state), `m_qspi_controller_engine.sv:688-701` (success and CS hold), `m_qspi_arbiter.sv:98-105`.
- Behaviour: The FSM goes IDLE, SETUP, OPCODE, then ADDR/MODE/DUMMY/DATA depending on non-zero counters, then HOLD, DONE and HIGH. `reg_success` and `reg_delay_left <= reg_cs_hold` are set only when DATA ends. A WREN (opcode only) or an erase (opcode and address) has `byte_count = 0`, so it goes from OPCODE or ADDR straight to HOLD with a stale `reg_delay_left = 0` and `reg_success = 0`: CS rises one cycle after the last edge whatever `cs_hold` is, and neither `done` nor an error is raised. The arbiter clears `reg_active` only on done or error, so it never releases and every later XIP read and indirect command hangs (PB-02, reproduced). An invalid command is also executed with the previous snapshot (PB-01).
- Expected: `done` at the end of the command phase with the programmed CS hold (OP-003, section 10.1, section 6.2 `o_spi_cs_ctrl_n`).
- Result: `issue`
- Related: PB-01, PB-02

### RI-05 Configuration snapshot, busy start and invalid configuration

- Scope: REQ-MODE-008, ERR-006, DEC-012, section 6.3 table row "Dual/Quad/QPI", WF-006, WF-015, TEST-013.
- RTL: `m_qspi_indirect.sv:84-140`, `m_qspi_indirect.sv:145-147`, `m_qspi_controller_engine.sv:520-540`, `csr/m_vlsit_csr_qspi.sv:684`.
- Behaviour: The indirect block snapshots all command fields in the APB domain at `start`, and `start` self-clears in the CSR. A start while busy, pending, disabled, in target role or with target CS active raises `o_err_event` and sets `fl_err` without launching a command, as required. Validation of format 6/7, `cs_sel >= PARA_NUM_CS`, `addr_bytes = 3` and `mode_count > 8` happens only inside the engine: it pulses `fl_err` but the next-state logic still goes to SETUP with the previous snapshot, asserting CS and replaying the old opcode, address and direction (PB-01, reproduced, sometimes ending with `done`). When the engine is not ready (disabled or target role) while the arbiter holds a command, `fl_err` pulses every serial cycle and the command never completes (PB-06). A data-flow error of an indirect command is also reported as `fl_err` with `err_code = CMD` (PB-13).
- Expected: Invalid configuration rejected before CS/SCLK with one sticky `fl_err`; only the matching error class set (ERR-006, section 6.3).
- Result: `issue`
- Related: PB-01, PB-06, PB-13

### RI-06 Controller TX underflow and RX overflow

- Scope: section 6.3 (abort rule), ERR-004, OP-004, DEC-003.
- RTL: `m_qspi_controller_engine.sv:238-240`, `m_qspi_controller_engine.sv:305-315`, `m_qspi_controller_engine.sv:600-621`.
- Behaviour: On a write, `reg_rx_bits_in_byte` is never cleared at a byte boundary, so `w_data_byte_done` fires on 9 of 16 samples and `reg_bytes_left` reaches zero early; the underflow check requires `bytes_left != 0` and is therefore masked. A 5-byte write with one FIFO word ended with `done` and no `tx_err` while undefined data was clocked out (PB-04, reproduced). With that counter fixed, the underflow is still detected half a period late, so one garbage bit is clocked before the abort (PB-11). On a CPHA=0 read with the RX FIFO full the FSM does not leave DATA until all bytes are clocked, raising `rx_err` once per byte, and overflow is flagged at byte completion even when no FIFO word is pushed (PB-10). While the FIFO is empty the TX lane shows the FIFO head memory, which is undefined.
- Expected: Finish the current byte, apply CS hold, deassert CS, set the matching sticky error, no `done` (section 6.3, ERR-004).
- Result: `issue`
- Related: PB-04, PB-10, PB-11

### RI-07 CS timing and SCLK divider

- Scope: section 6.2 (`o_clk_spi_ctrl`, `o_spi_cs_ctrl_n`), section 7.1 CLK-SCLK-OUT, DEC-003.
- RTL: `m_qspi_controller_engine.sv:560-580` (divider), `m_qspi_controller_engine.sv:688-701`, `csr/m_vlsit_csr_qspi.sv:548`.
- Behaviour: The divider toggles SCLK every `divisor + 1` serial cycles, giving `f_sclk = f_ref / (2 x (divisor + 1))` including divisor 0, and the CSR resets the divisor to `0xFFFF` as section 6.2 states. `cs_setup`, `cs_hold` and `cs_high` are counted in `i_clk_serial` cycles with +1/+2 offsets, but the specification never defines their unit or reference edge (F-013). CS hold is skipped for command-only operations (PB-02), SCLK returns to idle at the same edge as CS rise after a CPHA=1 abort (PB-20), and the idle level follows the last command (PB-22).
- Expected: Programmed setup, hold and inactive times measured from defined edges; SCLK idle around CS edges.
- Result: `issue`
- Related: PB-20, PB-22, F-013

### RI-08 AXI XIP read acceptance and error checks

- Scope: REQ-IF-002, REQ-IF-005, REQ-ARCH-003, ERR-003, DEC-002, DEC-011, WF-002, WF-017.
- RTL: `m_qspi_axi_xip.sv:180-210` (checks), `m_qspi_axi_xip.sv:270-296` (request build), `m_qspi.sv:929`.
- Behaviour: AR is accepted only when no burst is active. The adapter rejects FIXED/WRAP, size above 4 bytes or above the bus, misalignment, a 4 KiB crossing, `ARLEN + 1 > PARA_AXI_MAX_BURST`, an address range outside `[BASE, BASE + SIZE)` including the overflow case, XIP or controller disabled, target role, and `ARLOCK = 1`, and returns SLVERR for every beat of the rejected burst without a flash command. Target CS active is not a reject condition although sections 5.4 and 10.4 require it (PB-24). `ARLOCK` returns SLVERR whereas AXI lets a subordinate without exclusive support answer OKAY (F-023). With `PARA_AXI_ADDR_W > 32`, `PARA_XIP_BASE_ADDR[PARA_AXI_ADDR_W-1:0]` selects outside a 32-bit parameter, and no parameter range is checked at elaboration (PB-28). The specification contradicts itself on per-beat versus whole-burst rejection (F-007).
- Expected: Every rejection condition of section 6.3 and ERR-003 applied consistently, legal parameters enforced.
- Result: `issue`
- Related: PB-24, PB-28, F-007, F-023

### RI-09 AXI R channel, backpressure and ordering

- Scope: REQ-FUNC-001, section 6.3 AXI paragraph, OP-001, WF-001, SVA-001.
- RTL: `m_qspi_xip_rsp_pack.sv:60-180`, `m_qspi_xip_serial.sv:70-90`, `m_qspi_cdc.sv:122-138`.
- Behaviour: The response packer holds RDATA, RID, RRESP and RLAST stable while `RVALID && !RREADY`, issues exactly `ARLEN + 1` beats with RLAST on the last one, packs byte/halfword/word beats little-endian, and RVALID is low in reset. One flash command reads the whole burst. When the master stalls RREADY, the serial engine does not stop: once the response FIFO is full it treats the condition as RX overflow, aborts the burst and returns SLVERR for the rest. At the default `PARA_FIFO_DEPTH = 16` the FIFO holds a 64-byte burst so this cannot happen, but a legal depth of 2-8 makes ordinary backpressure fail (PB-19).
- Expected: R backpressure supported with correct data for every legal parameter set (section 6.3, OP-001).
- Result: `issue`
- Related: PB-19

### RI-10 AXI write path to the read-only window

- Scope: REQ-IF-004, ERR-002, WF-012, TEST-012.
- RTL: `m_qspi_axi_xip.sv:110-170`.
- Behaviour: AW is accepted and stored with its ID, then W beats are accepted until WLAST, and one B response with BRESP = SLVERR and the stored BID is returned per AW, held until BREADY. W is held off until AW is accepted, which AXI permits. No path from the write channels reaches the arbiter or the serial engine, so no flash command is issued. BVALID is low in reset. Multi-beat writes and back-to-back AW are handled without losing a response.
- Expected: BRESP = SLVERR and no flash side effect for every write (REQ-IF-004).
- Result: `pass`
- Related: none

### RI-11 XIP/indirect arbitration and target-role blocking

- Scope: REQ-ARCH-003, section 5.4 items 4-5, section 10.4, WF-013, TEST-011.
- RTL: `m_qspi_arbiter.sv:53-105`, `m_qspi_controller_engine.sv:408-409`, `m_qspi_controller_engine.sv:524-525`.
- Behaviour: The arbiter grants round-robin when no command is held or active, and a granted XIP burst is atomic, as required. The grant is blocked while `i_target_active` (enable and role synchronised to the serial clock). A request already accepted on the AXI side or started on the APB side before the role is switched to target is never granted and never completed: R never returns and indirect busy stays set until reset. If instead the enable is cleared, the arbiter grants but the engine's `o_cmd_ready` stays low, so the engine pulses `fl_err` every serial cycle and the command is never consumed (PB-06).
- Expected: No controller traffic in target role, and every accepted request completed, with SLVERR or `fl_err` when it cannot be served (REQ-ARCH-003, ERR-003).
- Result: `issue`
- Related: PB-06

### RI-12 Role change control

- Scope: REQ-ARCH-002, section 5.4 item 2, section 11.2, TEST-008.
- RTL: `csr/m_vlsit_csr_qspi.sv:503`, `m_qspi.sv:418-422`, `m_qspi.sv:776`, `m_qspi.sv:825`.
- Behaviour: `qspi_ctrl.role` is a generated plain RW bit updated on any APB write. Nothing checks controller busy, queued requests or target CS. After a write the APB FIFO windows and status switch immediately; the pad mux follows when the target-domain latch is transparent (target CS inactive), so an in-flight controller command loses its IO drive while SCLK and CS continue. Section 11.2 describes the rule as a software duty while REQ-ARCH-002 states it as a hardware acceptance rule, and neither says what "idle" covers or what a rejected write returns (F-005).
- Expected: A role change accepted only when the controller is idle and target CS is inactive (REQ-ARCH-002).
- Result: `issue`
- Related: PB-07, F-005

### RI-13 APB decode and FIFO/head windows

- Scope: REQ-IF-001, REQ-IF-003, REQ-MODE-010, section 6.3 APB paragraph, section 11.4, DEC-009, DEC-010, WF-011.
- RTL: `m_qspi_apb_decode.sv:60-130`, `m_qspi.sv:418-420`.
- Behaviour: The decoder routes `0x0000-0x0FFF` to the CSR (one wait state) and serves `0x1000`, `0x1004` and `0x1008` locally with zero wait states. It returns PSLVERR without state change for misaligned addresses, partial strobes, TX full, RX empty, head full, head writes in controller role or with target CS active, and addresses outside the windows; unmapped aligned CSR offsets read zero. The CS-active check uses a two-flop synchronised copy, so a head write issued just as CS falls is accepted for two or three APB cycles and the head can become valid in mid-frame, then be acknowledged without being sent (PB-27).
- Expected: Head writes refused whenever CS is active (section 6.3).
- Result: `issue`
- Related: PB-27

### RI-14 CSR status, sticky events and interrupt

- Scope: section 6.5, section 11.3, ERR-006, CSR workbook.
- RTL: `m_qspi.sv:426-455`, `m_qspi.sv:526`, `csr/m_vlsit_csr_qspi.sv:791-878`.
- Behaviour: Raw causes are sticky W1C with hardware set winning, and `o_int_qspi = |((raw | inj) & en)`; the injection register is not in the specification formula (F-015). The controller event bundle carries `w_eng_done` and the engine errors whatever the owner, so every XIP burst sets `done` and XIP aborts set `tx_err`/`rx_err`/`fl_err` (PB-12). Indirect `done` arrives through two paths (event synchroniser and response mailbox) with different latencies, so a W1C between them lets it be set twice (PB-25). `err_code` encodes the highest-priority sticky cause. The specification does not list which events drive `done` and each error (F-012), and the IP has no identification or version register (F-021).
- Expected: One `done` per indirect command or target frame, error classes as defined, interrupt formula matching the workbook.
- Result: `issue`
- Related: PB-12, PB-25, F-012, F-015, F-021

### RI-15 Target sample/shift clock selection and frame latching

- Scope: REQ-MODE-011, REQ-ARCH-001, DEC-016, DEC-018, section 14.1 latch allowance, section 17.1.1.
- RTL: `m_qspi_tgt_fifo_clock.sv:57-145`.
- Behaviour: Latches (`VLSIT_CELL_LAT_L`) are transparent while target CS is inactive and the FIFO enables are low, and hold CPHA, LSB order, word length, enable and the two clock selects while CS is active. `sample_edge_rise = (CPOL == CPHA)`, `shift_edge_rise = (CPOL != CPHA)`, and each select drives a `VLSIT_CELL_CKMUX2` between SCLK and its inverse, which matches DEC-018 in all four modes. Because the mux inputs are complementary, any change of `CPOL ^ CPHA` toggles the output and creates a clock edge even when SCLK is quiet, and a change near an SCLK edge can make a runt pulse (PB-23). The latch use exceeds the scope allowed by section 14.1 (F-019).
- Expected: Glitch-free selection and no spurious edge on the generated clocks.
- Result: `issue`
- Related: PB-23, F-019

### RI-16 Target RX assembly, overflow and partial word

- Scope: REQ-MODE-009, REQ-MODE-011, OP-005, ERR-004, DEC-013, WF-016, WF-018, TEST-014, TEST-016.
- RTL: `m_qspi_target_engine.sv:140-200`, `m_qspi_target_engine.sv:297-305`.
- Behaviour: RX bits are shifted on the sample clock, the word is committed on the sample edge that carries its last bit (including the final CPHA=1 bit, no ninth edge), word lengths 4 and 32 and both bit orders work, and a full RX FIFO drops the newest word, toggles the error flag and continues. The partial-word flag is updated on every sample edge, including edges while CS is inactive (shared SCLK bus, mode change), and crosses to APB separately from CS, so `rx_err` can be raised for a complete frame or missed for a partial one (PB-18). `frame_done` is raised on any CS rise even in controller role or with the target disabled (PB-26).
- Expected: `rx_err` only when the final word of a frame is incomplete or dropped; frame completion only for target operation.
- Result: `issue`
- Related: PB-18, PB-26

### RI-17 Target TX head and tail FIFO

- Scope: REQ-MODE-010, DEC-017, section 5.3 target paragraph, OP-005, MEM-003.
- RTL: `m_qspi_target_engine.sv:200-260`, `m_qspi_target_engine.sv:318-335`, `m_qspi_target_tx_head.sv:20-80`, `001_AsyncGrayFIFO/rtl/m_vlsit_afifo_rd.sv:201-208`.
- Behaviour: The APB-held head drives the first MISO bit before the first edge for CPHA 0 and 1 and is acknowledged once per token after the first complete RX word. The tail FIFO is read through a prefetch: `o_tx_pop` sets `pending`, and the next shift edge copies `i_tx_data`. The shared AFIFO is show-ahead (AFIFO DEC-022): after the pop edge `o_rd_data` already shows the next entry, so the prefetch captures the word after the popped one. The first tail word is lost, the last word sent is stale memory without `tx_err`, and a pending capture at frame end adds a ones word with `tx_err` in the next frame (PB-05; root cause F-024). In modes 0 and 2 an exactly filled frame still raises `tx_err` because the reload happens on a real trailing edge (PB-17). Target words are not byte-reordered, which may conflict with the global little-endian FIFO rule (PB-30).
- Expected: Words 2..n from the tail FIFO in order; ones and `tx_err` only on a real underflow.
- Result: `issue`
- Related: PB-05, PB-17, PB-30, F-024

### RI-18 Target error and status crossing into APB

- Scope: CDC-002, section 6.5, section 14.1 CDC rule.
- RTL: `m_qspi.sv:538-554`, `m_qspi_toggle_sync.sv:40-80`, `m_qspi.sv:400-401`, `m_qspi.sv:506-514`.
- Behaviour: The target `tx_err`/`rx_err` toggles cross through `m_qspi_toggle_sync`, whose source side is clocked by the generated target clocks. The source compares toggle and seen state only on its next clock edge, and SCLK may stop while CS is high, so an error on the last word reaches APB only during the next frame or never; two error frames in quick succession can cancel (PB-16). Busy and FIFO status are combinational decodes fed into two-flop synchronisers (controller busy is an OR of FSM decodes; target `tx_empty`/`rx_full` come from the SCLK-domain flags and update only on SCLK edges), which is contrary to section 14.1 and can show a false idle state for one cycle; the engine busy also dips for one cycle in DONE (PB-21).
- Expected: Error events delivered while SCLK is stopped; registered CDC sources (section 14.1).
- Result: `issue`
- Related: PB-16, PB-21

### RI-19 Configuration crossing to the AXI and serial domains

- Scope: CDC-001, CDC-003, CDC-004, section 11.3, REQ-MODE-008.
- RTL: `m_qspi.sv:374-392`, `m_qspi.sv:471-487`, `m_qspi_sync_bus.sv:20-39`, `m_qspi_axi_xip.sv:278-296`.
- Behaviour: Indirect commands cross as one APB snapshot through `m_qspi_mailbox`, which is coherent. The XIP profile instead crosses as an 84-bit bus of independent two-flop synchronisers (`u_cfg_sync_axi`) and is sampled when AR is accepted. CTRL, CLKDIV and CS_CFG are shared with indirect commands and may legally be written while XIP is enabled, so a write close to an AR acceptance can mix old and new bits of the divisor, opcode, format or dummy count and the burst returns wrong data with OKAY (PB-14). Section 7.2 CDC-001 promises a mailbox for configuration snapshots.
- Expected: Coherent configuration snapshot per accepted operation.
- Result: `issue`
- Related: PB-14

### RI-20 Reset architecture and partial reset

- Scope: section 7.3, section 10.1 RESET, DEC-019, WF-014, RST-AXI "in-flight reset policy".
- RTL: `m_qspi_reset_sync.sv:28-54`, `m_qspi.sv:720-770`, `m_qspi_mailbox.sv:49-84`, `m_qspi_async_fifo.sv:45-60`.
- Behaviour: Each domain reset asserts asynchronously and releases through `m_vlsit_rst_sync`; the target reset is `apb & serial` released on the APB clock, as DEC-019 requires, and serial outputs are safe in reset. The CDC structures, however, have halves in different reset domains: the target FIFOs, head and toggle synchronisers have an APB half on RST-APB and a target half on the target reset; the XIP response FIFO and the mailboxes have AXI, APB and serial halves. Asserting one reset alone leaves pointers and toggles out of step: stale XIP words returned as OKAY data, a spurious zero request from a mailbox, a stuck head slot, spurious error pulses, or an indirect busy that never clears (PB-15). The specification does not say whether resets may be asserted independently (F-008).
- Expected: A defined reset policy and CDC structures that stay coherent under it.
- Result: `issue`
- Related: PB-15, F-008

### RI-21 Parameters and elaboration checks

- Scope: section 8 parameter table, section 14.3 "legal values are checked at elaboration".
- RTL: `m_qspi.sv:16-50`, `m_qspi_axi_xip.sv:274`.
- Behaviour: The eight parameters exist with the specified defaults. `PARA_APB_ADDR_W` is listed in the specification but is a fixed width in the RTL. No `$error` or generate guard exists in `rtl/`, so `PARA_AXI_MAX_BURST` of 0 or above 16, a non-power-of-two `PARA_FIFO_DEPTH`, `PARA_NUM_CS` above 16, a `BASE + SIZE` wrap and `PARA_AXI_ADDR_W > 32` all elaborate silently; the last one selects outside the 32-bit base parameter (PB-28). Several legal ranges are still marked "proposed" (F-026), and the FIFO depth is not tied to the burst size (PB-19).
- Expected: Legal ranges stated and enforced at elaboration (section 14.3).
- Result: `issue`
- Related: PB-28, F-026

### RI-22 Performance targets and XIP throughput

- Scope: section 1.4, section 13 PERF-001 and PPA-001, DEC-005.
- RTL: `m_qspi_xip_serial.sv:40-110`.
- Behaviour: No numeric SCLK, bandwidth, XIP latency or core frequency target exists (DEC-005 open). The RTL issues one complete opcode, address, mode and dummy sequence per AXI burst, with no prefetch buffer, cache, continuous-read (mode-bit) reuse across bursts or DDR. A 16-beat word burst on 1-4-4 with 8 dummy cycles costs about 2 + 6 + 8 + 128 = 144 SCLK edges per 64 bytes before CDC overhead, and a CPU instruction fetch stream pays the full command overhead every cache line. There is no requirement against which to judge this (F-009, F-027).
- Expected: Quantified targets and an architecture shown to meet them.
- Result: `issue`
- Related: F-009, F-027

### RI-23 DFT, SDC and synthesis readiness

- Scope: section 14.3, section 16, section 17.1.
- RTL: `m_qspi_tgt_fifo_clock.sv:84-145`, `m_qspi_target_engine.sv:127-128`, `000_Common/rtl_lib/m_vlsit_afifo_cell_sync.sv:186`.
- Behaviour: The target engine runs on two clocks generated by clock muxes from the external SCLK, held by latches, and the frame flops are reset asynchronously from the CS pad. None of these has a test-mode override or scan-clock control, and section 16 leaves DFT entirely TBD (F-010). No SDC is delivered, and the generated clocks, latch timing, clock-select loop and CDC exceptions all need constraints (F-011). A generic Yosys synthesis of the review filelist stopped in the shared AFIFO cell synchroniser at a simulation timing model, so the RTL could not be shown synthesizable end-to-end with open tools (F-028). No area or power number exists (F-025).
- Expected: A DFT plan, an SDC and a clean synthesis run before integration.
- Result: `issue`
- Related: F-010, F-011, F-025, F-028

### RI-24 Verification evidence and traceability

- Scope: section 15, section 19, REQ to TEST matrix.
- RTL: `rtl/filelist.f:1`; repository folder `verification/`.
- Behaviour: Section 15 plans 16 directed tests, 3 assertions and 2 coverage models and section 19 maps every requirement to them, but `verification/env`, `tests` and `sim` contain only `.gitkeep`; there is no testbench, BFM, flash model, log or coverage database. The lint logs that section 14.3 quotes are not in the repository. The reviewer's standalone simulation of the controller engine reproduced four Critical defects in under a hundred cycles each, which shows that the RTL was never simulated. Section 19 rows REQ-ARCH-001/002 hold requirement text in the RTL column (F-014).
- Expected: Every requirement traced to an executed test or proof with a current log (section 15, section 19).
- Result: `issue`
- Related: F-001, F-003, F-014

### RI-25 Documentation, references and package integrity

- Scope: section 2.1, section 10.3, section 14.2, section 14.3, README.md, review folder.
- RTL: `rtl/filelist.f:1`, `rtl/m_qspi_async_fifo.sv:51`.
- Behaviour: The four normative references REF-001, REF-008, REF-009 and REF-010 point to files that do not exist in the workspace (F-004). `rtl/filelist.f` omits ten dependencies in `000_Common` (event sync, reset sync, tie, AFIFO cell sync and six `VLSIT_CELL_*` cells), so the filelist does not elaborate on its own (F-002). WF-007 contradicts its caption (F-016); section 10.1 STD_CTRL still says the FIFO error behaviour is "to be confirmed" (F-017); the port table carries a CSR reset value (F-018); `review/rtl_ip_report.md` describes another RTL (F-022); the specification remains Draft with three unresolved decisions (F-029); the security policy is open (F-020).
- Expected: A self-contained package whose references, filelist, waveforms and review records match the current RTL.
- Result: `issue`
- Related: F-002, F-004, F-016, F-017, F-018, F-020, F-022, F-029

## 3. Potential bugs

Each potential bug found by the item analysis: the scenario that triggers it, what happens, what
should happen, the consequence and how to confirm it. RTL locations are relative to
`017_QSPI_Controller/rtl/` unless another IP folder is named.

### PB-01 Invalid command flagged but still executed with the previous snapshot

- Location: section 6.3 table row "Dual/Quad/QPI", ERR-006; `m_qspi_controller_engine.sv:189-192` versus `m_qspi_controller_engine.sv:527-531`.
- Trigger: An accepted command with format 6 or 7, `cs_sel >= PARA_NUM_CS`, `addr_bytes = 3` or `mode_count > 8`, from the indirect path or the XIP profile, after any earlier valid command.
- Behaviour: The validation block pulses `fl_err` and skips loading the snapshot registers, but the next-state logic moves IDLE to SETUP on `i_cmd_valid && o_cmd_ready` regardless. CS asserts and the previous command's opcode, address, direction, byte count and CPHA are replayed; RX words are pushed and TX words popped, and the run can end with `done` (reproduced: format 7 gave FL_ERR then DONE).
- Expected: Reject before any CS or SCLK activity, set sticky `fl_err`, no `done` (section 6.3, ERR-006).
- Impact: A stale program or erase opcode can be re-issued to the flash, FIFOs are corrupted and firmware sees a false completion; for XIP the stale RX data can be routed to the next owner.
- Severity: Critical
- Confidence: FACT
- Confirm: Directed test: a valid write, then format 7; assert `state==IDLE && cmd_valid && cmd_ready && invalid |=> state==IDLE` and that CS stays high.
- Verdict: fix
- Fix: Compute one `w_cmd_invalid` signal and use it both to block the IDLE to SETUP transition and to raise `fl_err`, and consume the command so the arbiter releases.
- Why: The FSM can no longer leave IDLE for an invalid command, so no pin activity and no stale replay occur; the single pulse gives one sticky `fl_err`.

```systemverilog
assign w_cmd_invalid = (i_cmd_format > LPARA_FMT_QPI[2:0]) ||
                       ({1'b0, i_cs_sel} >= PARA_NUM_CS[4:0]) ||
                       (i_cmd_addr_bytes == 2'b11) ||
                       ({27'd0, i_cmd_mode_count} > LPARA_MODE_BITS_MAX);
ENUM_ST_IDLE: if (i_cmd_valid && o_cmd_ready && !w_cmd_invalid)
                w_fsm_ctrl_nxt_state = ENUM_ST_SETUP;
```

### PB-02 Command without a data phase never completes and deadlocks the arbiter

- Location: OP-003, section 10.1 INDIRECT_CMD; `m_qspi_controller_engine.sv:205`, `m_qspi_controller_engine.sv:693-697`, `m_qspi_arbiter.sv:102`.
- Trigger: Any indirect command with `byte_count = 0`, which covers WREN, write-disable, chip or sector erase and QPI entry/exit, the main flash management commands.
- Behaviour: OPCODE or ADDR goes directly to HOLD. `reg_success` and `reg_delay_left <= reg_cs_hold` are only set at the end of DATA, so HOLD uses a stale zero delay, CS rises one cycle after the last edge whatever `cs_hold` is, and DONE is reached with `reg_success = 0`: no `done`, no error. The arbiter waits for done or error before clearing `reg_active`, so it never grants again (reproduced: no DONE after WREN and erase).
- Expected: `done` at the end of the command phase and the programmed CS hold (OP-003, section 6.2).
- Impact: The whole controller hangs on the first erase or WREN; every later XIP read and indirect command waits forever until reset.
- Severity: Critical
- Confidence: FACT
- Confirm: WREN with `cs_hold = 5`: expect one `done` pulse and `cs_hold + 1` cycles from the last SCLK edge to CS rise; then issue an XIP read and expect data.
- Verdict: fix
- Fix: Load `reg_delay_left` and set `reg_success` on every transition into HOLD that comes from a phase other than DATA.
- Why: Command-only operations then follow the same hold and completion path as data operations, so the arbiter receives `done` and releases.

```systemverilog
if ((reg_fsm_ctrl_current_state != ENUM_ST_DATA) &&
    (reg_fsm_ctrl_current_state != ENUM_ST_HOLD) &&
    (w_fsm_ctrl_nxt_state == ENUM_ST_HOLD)) begin
  reg_delay_left <= reg_cs_hold;
  reg_success    <= 1'b1;
end
```

### PB-03 CPHA=0 write without dummy sends the first bit twice

- Location: OP-004, section 6.3; `m_qspi_controller_engine.sv:436`, `m_qspi_controller_engine.sv:669`.
- Trigger: Mode 0 or mode 2 (mode 0 is the reset default), a write data phase entered from OPCODE, ADDR or MODE without a dummy phase, on any lane count.
- Behaviour: On DATA entry `reg_first_shift` suppresses the first shift edge, which is only correct when DATA is entered on a leading edge (after DUMMY or for CPHA=1). The first bit or nibble stays on the lane for two periods and the stream slips by one bit group; the last bit is never sent. Reproduced: 0xA5 0x3C received as 0xD2 0x9E; quad AA BB CC DD sent as nibbles a,a,a,b,b,c,c,d.
- Expected: The FIFO bytes on the line unchanged (OP-004, section 6.3).
- Impact: Every page program and every Standard SPI write in modes 0 and 2 writes corrupted data to the device.
- Severity: Critical
- Confidence: FACT
- Confirm: Scoreboard comparing the bits sampled on the target edge with the TX FIFO bytes, in all four modes and all formats, with and without a dummy phase.
- Verdict: fix
- Fix: On DATA entry set `reg_first_shift <= reg_cpha | (current_state == ENUM_ST_DUMMY)`.
- Why: The suppression is then applied only when DATA starts on a leading edge, which is the only case where the first bit is already on the lane; validated on a patched review copy.

### PB-04 Write byte counter never resets, so TX underflow is not detected

- Location: section 6.3, ERR-004; `m_qspi_controller_engine.sv:613-621` (read path at `m_qspi_controller_engine.sv:600-601` is correct), `m_qspi_controller_engine.sv:307-313`.
- Trigger: Any write with `byte_count > 1`; the corruption becomes visible when the TX FIFO runs empty after the first word.
- Behaviour: `reg_rx_bits_in_byte` counts 0 to 15 and wraps on writes because it is never cleared at a byte boundary, so `w_data_byte_done` is true on 9 of every 16 samples and `reg_bytes_left` reaches zero early. The underflow check needs `bytes_left != 0` and is masked. Reproduced: a 5-byte write with one FIFO word clocked 8 undefined bits and ended with `done` and no `tx_err`.
- Expected: Finish the byte, apply CS hold, deassert CS, set `tx_err`, no `done` (section 6.3, ERR-004).
- Impact: Silent data corruption: firmware sees a successful program while undefined data was written.
- Severity: Critical
- Confidence: FACT
- Confirm: Assert `w_data_byte_done |-> reg_rx_bits_in_byte + w_lane_count == 8` on writes; directed 5-byte write with one TX word, expect `tx_err` and no `done`.
- Verdict: fix
- Fix: Clear `reg_rx_bits_in_byte` at each byte boundary in the write branch, as the read branch does.
- Why: The byte counter then decrements once per byte, so `bytes_left` stays non-zero until the last byte and the underflow check fires; validated on the patched copy.

### PB-05 Target TX tail FIFO data is shifted by one word

- Location: REQ-MODE-010, section 5.3, OP-005; `m_qspi_target_engine.sv:207-213`, `m_qspi_target_engine.sv:329-330`, `001_AsyncGrayFIFO/rtl/m_vlsit_afifo_rd.sv:201-208`.
- Trigger: Any target frame longer than one word, which uses the tail TX FIFO after the APB head word.
- Behaviour: `o_tx_pop` sets `reg_tx_prefetch_pending`, and on the next shift edge `reg_tx_prefetch_data <= i_tx_data`. The AFIFO is show-ahead: before the pop `o_rd_data` is entry N, and at the pop edge the read pointer advances and the read register loads entry N+1. The capture one edge later therefore takes N+1. With head H and tail T0..T2 the target sends H, T1, T2, then stale memory with no `tx_err`; a capture left pending at frame end loads on the first edge of the next frame after the frame start chose ones.
- Expected: Words 2..n taken from the tail FIFO in order; ones with `tx_err` only on a real underflow (REQ-MODE-010, ERR-004).
- Impact: Corrupted MISO data in every multi-word target transfer; the external controller reads the wrong payload with no error indication.
- Severity: Critical
- Confidence: FACT
- Confirm: Push H to the head and T0..T3 to the tail, run 5-word frames in all four modes and compare MISO; assert `o_tx_pop |=> reg_tx_prefetch_data == $past(i_tx_data)`.
- Verdict: fix
- Fix: Capture `i_tx_data` on the pop edge itself and remove `reg_tx_prefetch_pending` and its term in `o_tx_pop`.
- Why: With a show-ahead FIFO the data at the pop edge is the popped entry, so capturing there takes the right word and also removes the one-edge latency that made 4-bit CPHA=0 frames underflow.

```systemverilog
if (o_tx_pop) begin
  reg_tx_prefetch_data  <= i_tx_data;
  reg_tx_prefetch_valid <= 1'b1;
end else if ((w_tx_word_wrap || w_tx_prefetch_consume) && reg_tx_prefetch_valid)
  reg_tx_prefetch_valid <= 1'b0;
```

### PB-06 Queued XIP or indirect request hangs after a role or enable change

- Location: REQ-ARCH-003, ERR-003; `m_qspi_arbiter.sv:59`, `m_qspi_arbiter.sv:98-105`, `m_qspi_controller_engine.sv:408-409`, `m_qspi_controller_engine.sv:524-525`.
- Trigger: An AXI read is accepted (or an indirect start is queued) in controller role, and before the arbiter grants it software writes `qspi_ctrl.role = 1` or `qspi_ctrl.en = 0`.
- Behaviour: With role = 1 the arbiter never grants because `i_target_active` is high; the XIP adapter keeps the burst active, ARREADY stays low and R never comes, and indirect busy stays set. With en = 0 the arbiter grants but the engine's `o_cmd_ready` is low while `i_cmd_valid` is high, so `reg_fl_err_pulse` fires every serial cycle and the command is never consumed.
- Expected: No controller traffic, but every accepted request completed with SLVERR or `fl_err` (REQ-ARCH-003, ERR-003).
- Impact: The AXI master (for example a CPU instruction fetch) deadlocks, the indirect path is dead until reset, and the interrupt line is flooded.
- Severity: High
- Confidence: FACT
- Confirm: Issue an AR, write `role = 1` before the mailbox delivers it, wait 10 us; expect SLVERR beats with RLAST and exactly one `fl_err`.
- Verdict: fix
- Fix: Let the arbiter flush a request it can no longer serve (target role or disabled) by accepting it and returning an error to its owner; remove the per-cycle `fl_err` in the engine.
- Why: Every accepted request then reaches a completion, which AXI and the indirect busy flag require, and the error is reported once.

### PB-07 Role bit can change while the controller is busy or target CS is active

- Location: REQ-ARCH-002, section 5.4 item 2; `csr/m_vlsit_csr_qspi.sv:503`, `m_qspi.sv:418-422`.
- Trigger: Software writes `qspi_ctrl.role` during an indirect program command, during an XIP burst or while the external controller holds target CS low.
- Behaviour: The generated RW bit updates on the APB write. The APB FIFO windows and STS switch to the other role at once; when target CS is inactive the target latch passes the new role to the pad mux, so the controller loses the IO drive while its SCLK and CS continue and the flash receives a truncated command; during a target frame firmware is redirected to the controller queues.
- Expected: Role change accepted only when the controller is idle and target CS is inactive (REQ-ARCH-002).
- Impact: Truncated program or erase on the flash, mis-routed target data, requirement non-compliance.
- Severity: High
- Confidence: FACT
- Confirm: Start a 256-byte indirect write, write `role = 1` halfway; expect read-back 0 and a complete transfer. SVA: `$changed(role) |-> !(busy || tgt_cs_active)`.
- Verdict: fix
- Fix: Veto the role write in hardware (CSR hardware write-enable that restores the old value) when `busy`, a queued request or target CS active is seen, and define the response in the specification (F-005).
- Why: The register can then only change in the state the requirement allows, so no in-flight transfer can lose its pads.

### PB-08 CPHA=1 phase change and OE release happen on the sample edge

- Location: section 6.2 `o_spi_io_oe`, section 6.3; `m_qspi_controller_engine.sv:305`, `m_qspi_controller_engine.sv:353-403`.
- Trigger: Mode 1 or mode 3 at any phase boundary (opcode to address, address to data, read turnaround) and at the end of the data phase; QPI and quad flashes commonly run in mode 3.
- Behaviour: In CPHA=1 the FSM changes state on the last sample edge of a phase and IO/OE are combinational decodes of the state, so the next phase's first bit, or OE = 0 for a read turnaround, appears in the same `i_clk_serial` cycle that produces the SCLK sample edge. The target sees data changing at its sampling edge with only pad skew as hold time (reproduced for QPI mode 3 and a mode-1 read).
- Expected: Data and OE stable across the sample edge and changed on the shift edge (section 6.3).
- Impact: Hold violations at the flash, wrong command or address bits, bus contention or a floating last bit in modes 1 and 3.
- Severity: High
- Confidence: FACT
- Confirm: Assertion on a detected SCLK sample edge: `$stable(o_spi_io_o & o_spi_io_oe) && $stable(o_spi_io_oe)` across the edge, for all formats in modes 1 and 3.
- Verdict: fix
- Fix: Register `o_spi_io_o`/`o_spi_io_oe` and update them only on shift-edge half ticks (and on the first load for CPHA=0), keeping OE driven through the last sample edge.
- Why: Outputs then change half an SCLK period away from the sampling edge, which gives the flash a full half-period hold margin.

### PB-09 Controller word length 4-32 bits not implemented

- Location: REQ-MODE-007, FEAT-001, section 9; `m_qspi.sv:399`, `m_qspi_indirect.sv:99-117`, `m_qspi_controller_engine.sv:41-61`.
- Trigger: `qspi_frame.word_len_m1` other than 7 in controller role, for example a 12-bit ADC or a 16-bit word peripheral.
- Behaviour: The word length reaches only the target engine. The indirect snapshot and the controller engine have no word-length field and count whole bytes, so controller transfers are always multiples of 8 bits and the field is silently ignored.
- Expected: 4-32-bit controller words with MSB/LSB order (REQ-MODE-007).
- Impact: Standard SPI peripherals with non-byte words cannot be used, contrary to FEAT-001.
- Severity: High
- Confidence: FACT
- Confirm: Controller write and read with `word_len_m1 = 3, 11, 31` against a BFM; compare bit count per CS frame and bit order.
- Verdict: fix
- Fix: First define word-to-FIFO packing in the specification (F-006), then add the word length to the command bundle and a bit-counted data mode for the Standard format.
- Why: The engine then counts configured bits instead of bytes, which is what the requirement asks for.

### PB-10 RX overflow in CPHA=0 does not abort, and overflow is flagged without a push

- Location: section 6.3, ERR-004; `m_qspi_controller_engine.sv:238-240`, `m_qspi_controller_engine.sv:314-315`.
- Trigger: A read in mode 0 or mode 2 while the RX FIFO is full at a word push, or a full FIFO at the completion of any byte even when no word push is due.
- Behaviour: In CPHA=0 the abort condition is not taken in DATA, so the FSM clocks all `byte_count` bytes, pulsing `rx_err` once per byte and overwriting the same word slot. The overflow is evaluated at every byte completion while the FIFO is full, although the FIFO could drain before the word is complete (reproduced: 8 `rx_err` pulses for 8 bytes; `rx_err` after byte 1 of a 2-byte read).
- Expected: Finish the current byte, apply CS hold, deassert CS, set `rx_err`, no `done`; overflow only when a word cannot be written (ERR-004).
- Impact: Long useless transfers, false overflow errors and, for XIP, bursts that do not end early.
- Severity: High
- Confidence: FACT
- Confirm: Directed read with `rx_full` forced in each CPHA; assert the transfer ends within 8 SCLK periods of `o_rx_err` and that `rx_err` only fires on a word push.
- Verdict: fix
- Fix: Qualify the overflow with the word-push boundary and take the abort in both CPHA cases at the next shift edge.
- Why: The error is then raised once, only when data is really lost, and the transfer terminates as specified.

### PB-11 TX underflow detected half a period late, clocking a garbage bit

- Location: section 6.3 "finish the current byte", ERR-004; `m_qspi_controller_engine.sv:311-313`, `m_qspi_controller_engine.sv:322-327`.
- Trigger: The TX FIFO is empty when a new word is needed, at the start of DATA in CPHA=0 or at a 32-bit word boundary (visible once PB-04 is fixed).
- Behaviour: `reg_tx_word_valid` clears at the shift edge that consumes the last bit and the need for a new word is checked only on shift edges using the registered flag, so one sample edge carries a bit of `i_tx_data` from an empty FIFO before `tx_err` and HOLD (reproduced on the patched copy, `eng_sim_r3.log` sample 40). The lane also shows the FIFO head memory while the FIFO is empty.
- Expected: No partial byte on the line; finish the current byte then stop (section 6.3).
- Impact: The flash receives a non-byte-multiple frame; most NOR parts drop such a program but behaviour is device-specific.
- Severity: High
- Confidence: FACT
- Confirm: Assert that the number of SCLK sample edges in DATA is a multiple of `8 / lanes` whenever `o_tx_err` fires.
- Verdict: fix
- Fix: Evaluate the need for a new word on every half tick and suppress the SCLK toggle on the half tick that detects the underflow; drive a defined value when the FIFO is empty.
- Why: The underflow is then seen before the next sample edge is produced, so no undefined bit reaches the device.

### PB-12 Every XIP burst sets sticky done, and XIP aborts set error causes

- Location: section 5.3 indirect paragraph, OP-002, OP-003, ERR-003; `m_qspi.sv:526`, `m_qspi.sv:444-445`.
- Trigger: XIP enabled with `qspi_irq_en.done = 1` while firmware waits for an indirect `done`, or any XIP traffic with error interrupts enabled.
- Behaviour: `w_ctrl_event_src` carries `w_eng_done` and the engine errors whatever the arbiter owner is, so each XIP burst completion sets `irq_raw.done` and XIP aborts set `tx_err`, `rx_err` or `fl_err`. Firmware polling or waiting for the interrupt after starting a program command can take an XIP completion as its own.
- Expected: `done` marks completion of the indirect serial phase or a target frame; XIP has no dedicated interrupt cause (OP-002, ERR-003).
- Impact: False completion leading firmware to read RX data early or start the next flash command too soon, and an interrupt storm during XIP.
- Severity: High
- Confidence: FACT
- Confirm: Enable the done interrupt, clear raw, run AXI reads only; expect `irq_raw.done` to stay 0.
- Verdict: fix
- Fix: Mask the engine events with `~w_arb_owner_xip`, or drop the engine `done` and keep only the indirect response path (see PB-25).
- Why: `w_arb_owner_xip` is stable for the whole active command, so the mask removes exactly the XIP-originated events.

### PB-13 Indirect data-flow errors are also reported as fl_err

- Location: section 6.3 "sets the matching sticky error", ERR-004, section 11.3; `m_qspi_indirect.sv:145-147`, `m_qspi.sv:439`, `m_qspi.sv:427-429`.
- Trigger: An indirect write with more bytes than the TX FIFO holds (TX underflow) or a read that overflows the RX FIFO.
- Behaviour: The engine raises `tx_err` or `rx_err`, the arbiter turns any engine error into an indirect response error, and `m_qspi_indirect` ORs that response error into `o_err_event`, which sets `fl_err`. `err_code` gives `fl_err` priority and reports CMD instead of TX or RX.
- Expected: Only the matching sticky error; `fl_err` reserved for IP-detected configuration errors (section 6.3, section 11.3).
- Impact: Firmware classifies a data-flow loss as a configuration error and takes the wrong recovery path.
- Severity: High
- Confidence: FACT
- Confirm: TX underflow scenario: expect `tx_err = 1`, `fl_err = 0`, `err_code = TX`.
- Verdict: fix
- Fix: Keep only the busy-start reject term in `o_err_event`; the engine errors already reach the CSR through the event synchroniser.
- Why: Each error is then reported once, in its own class, which is what the error-code field encodes.

### PB-14 XIP configuration crosses as an incoherent multi-bit bus

- Location: section 7.2 CDC-001, REQ-MODE-008, section 11.3; `m_qspi.sv:374-392`, `m_qspi.sv:471-478`, `m_qspi_sync_bus.sv:28-37`.
- Trigger: An AXI read accepted while firmware writes CLKDIV, CS_CFG, CTRL (CPOL/CPHA/LSB) or XIP_CFG/XIP_MODE, which section 11.3 allows at any time for later commands.
- Behaviour: The 84-bit configuration bus reaches the AXI domain through independent two-flop synchronisers, and each bit resolves in one or two cycles. A snapshot taken at AR acceptance can therefore mix old and new bits of one field, for example half of a new divisor or opcode, and the burst runs with that profile and returns OKAY.
- Expected: Configuration snapshots cross as atomic bundles (CDC-001).
- Impact: Silent wrong XIP data or an out-of-spec SCLK whenever reconfiguration overlaps XIP traffic (for example a DMA reading XIP while the CPU reprograms the divisor).
- Severity: High
- Confidence: INFERENCE
- Confirm: CDC tool multi-bit reconvergence check; simulation with a metastability-injecting synchroniser model and random CSR writes against AR traffic, comparing the issued opcode and divisor.
- Verdict: fix
- Fix: Move the XIP profile through an APB-to-AXI `m_qspi_mailbox` triggered by writes to the affected registers, or snapshot it in APB when `xip_cfg.en` is set and require the registers to be static while XIP is enabled.
- Why: A mailbox transfers the whole bundle under one request/acknowledge, so the destination never sees a mixture of values.

### PB-15 Asserting one reset alone desynchronises the CDC structures

- Location: section 7.3, section 10.1 RESET, DEC-019; `m_qspi_reset_sync.sv:50-54`, `m_qspi.sv:727-768`, `m_qspi_mailbox.sv:49-84`, `m_qspi_cdc.sv:122-138`.
- Trigger: `i_rst_n_axi`, `i_rst_n_serial` or `i_rst_n_apb` asserted alone while work is in flight, for example an AXI fabric reset or a serial-domain reset.
- Behaviour: Each CDC structure has halves in different reset domains. AXI reset alone empties the XIP response FIFO read side while the serial side keeps writing, and the next burst returns stale words as OKAY. A mailbox source reset after delivery makes the destination see a new zero request, or makes a new request look delivered. Serial reset alone clears the target half of the target FIFOs, head token and toggle synchronisers while the APB half keeps its state, giving broken pointers, a stuck head slot and spurious error pulses, and leaves indirect busy set forever.
- Expected: In-flight work discarded and no request left waiting across reset (section 10.1); a coherent target reset (DEC-019).
- Impact: Silent wrong data, hangs and spurious interrupts after a partial reset.
- Severity: High
- Confidence: INFERENCE
- Confirm: RDC tool run, plus directed tests that pulse each reset alone in the middle of a burst, a command and a target frame.
- Verdict: fix
- Fix: Reset both halves of each crossing from the combined resets (for example `rst_n_axi & rst_n_serial`, synchronised per domain, and `w_rst_n_target` for the APB halves of target structures), or require in the specification that all resets assert together.
- Why: Both halves of every pointer pair and toggle pair then return to reset together, so their relationship stays valid.

### PB-16 Target error events need later SCLK edges to reach APB

- Location: REQ-MODE-009, ERR-004, CDC-002, WF-016; `m_qspi.sv:538-554`, `m_qspi_toggle_sync.sv:48-61`.
- Trigger: An RX-full drop or a TX underflow on the last word of a frame, after which SCLK stops while CS is high (allowed by section 17.1.1).
- Behaviour: `m_qspi_toggle_sync` is clocked on its source side by the generated target clocks and only presents the new toggle after another source edge, which does not exist until the next frame. Sticky `rx_err`/`tx_err` stays clear after the frame's `done` and is set during the next frame or never. If the engine toggle flips twice while the handshake is pending, the two changes cancel.
- Expected: Sticky error set when the word is dropped (REQ-MODE-009, WF-016).
- Impact: Firmware handling frame k sees `done` without its error; the error is attributed to the wrong frame or lost.
- Severity: High
- Confidence: FACT
- Confirm: Fill the RX FIFO, send a one-word frame, stop SCLK, wait N APB cycles; expect `irq_raw.rx_err = 1`.
- Verdict: fix
- Fix: Synchronise the engine toggles directly into APB with two flops and an edge detect, as is already done for the partial-word flag, and state a minimum CS-high time in APB cycles.
- Why: The APB side then samples the toggle level on its own free-running clock, so delivery no longer depends on SCLK.

### PB-17 False tx_err at the end of every exactly filled CPHA=0 target frame

- Location: ERR-004, section 5.3; `m_qspi_target_engine.sv:246-254`, `m_qspi_target_engine.sv:321-327`.
- Trigger: Target mode 0 or 2, a frame whose last word is the last queued TX word, and the external controller ends the frame at the word boundary (for example head only, one 8-bit frame).
- Behaviour: In CPHA=0 the shift edge after the last bit is a real SCLK edge while CS is still low; at that edge `w_tx_word_wrap & ~reg_tx_prefetch_valid` raises `w_tx_underflow_event`, so `tx_err` is set although no bit of a missing word was sampled. CPHA=1 is not affected.
- Expected: `tx_err` only when a missing word is actually transmitted (ERR-004).
- Impact: Spurious `tx_err` interrupts in modes 0 and 2, so firmware cannot distinguish a real underflow.
- Severity: High
- Confidence: FACT
- Confirm: Mode 0, head-only one-word frame: `qspi_irq_raw.tx_err` stays 0; repeat in mode 1 as control.
- Verdict: fix
- Fix: Count the underflow only once a ones word has been clocked past its first bit.
- Why: The event then needs an extra shift edge inside the frame, which only exists when the controller really clocks the missing word.

### PB-18 Target partial-word flag not frozen at CS rise

- Location: ERR-004, OP-005; `m_qspi_target_engine.sv:172-181`, `m_qspi_target_engine.sv:297-305`.
- Trigger: A shared SCLK bus where the controller clocks another target soon after this target's CS rises, a CPOL/CPHA change while CS is inactive, or CPHA=1 with CS rising immediately after the last sample edge.
- Behaviour: The flag is updated on every sample edge, including CS-inactive ones, and is synchronised to APB separately from CS. The APB edge detector can pair the CS rise with a value set by an edge outside the frame (false `rx_err`) or with the old mid-word value, and can miss a real partial word.
- Expected: `rx_err` only when the final word of the frame is incomplete (ERR-004).
- Impact: Spurious or missed `rx_err` interrupts on target transfers.
- Severity: High
- Confidence: INFERENCE
- Confirm: Complete 8-bit frame, CS high, then 2 SCLK edges within one APB cycle: expect `rx_err = 0`; sweep the CPHA=1 CS-rise delay from 0 to 2 APB periods.
- Verdict: fix
- Fix: Update the flag only while CS is active and specify a minimum CS-high time relative to `i_clk_apb`.
- Why: The flag then reflects only the frame that just ended and is stable when APB samples it at CS rise.

### PB-19 XIP response FIFO full aborts the burst instead of applying backpressure

- Location: section 6.3 AXI paragraph, OP-001; `m_qspi_xip_serial.sv:83`, `m_qspi_controller_engine.sv:314-315`.
- Trigger: `PARA_FIFO_DEPTH` from 2 to 8 (legal per section 8), a 16-beat word burst, and an AXI master that holds RREADY low.
- Behaviour: The response FIFO fills, `o_engine_rx_full` is reported to the engine as an RX-full condition, and the engine aborts with `rx_err`; the remaining beats return SLVERR. At the default depth 16 the FIFO holds 64 bytes, so the default configuration is safe.
- Expected: R backpressure supported without error (section 6.3, OP-001).
- Impact: Spurious bus errors to a legal AXI master in non-default configurations.
- Severity: Medium
- Confidence: INFERENCE
- Confirm: `PARA_FIFO_DEPTH = 4`, a 16-beat word burst with RREADY low for 2000 cycles; expect OKAY data.
- Verdict: fix
- Fix: Add an elaboration check `PARA_FIFO_DEPTH >= PARA_AXI_MAX_BURST * PARA_AXI_DATA_W / 32`, or stall SCLK at a byte boundary while the response FIFO is full.
- Why: Either the FIFO always holds a full burst or the serial side waits, so data is never lost.

### PB-20 CPHA=1 abort returns SCLK to idle at the same edge as CS rise

- Location: section 6.3, ERR-004; `m_qspi_controller_engine.sv:570-577`, `m_qspi_controller_engine.sv:698-701`.
- Trigger: A TX underflow in mode 1 or mode 3, detected on a leading edge at which SCLK also toggles.
- Behaviour: SCLK stays at the active level through HOLD and returns to CPOL at HOLD to DONE, in the same cycle that CS rises (reproduced). The trailing edge is a sample edge racing the CS deassertion.
- Expected: SCLK idle before CS rises.
- Impact: The target may latch an extra bit or see a protocol violation at CS rise.
- Severity: Medium
- Confidence: FACT
- Confirm: Assert that `$rose(o_spi_cs_ctrl_n[i])` implies SCLK equal to CPOL for at least `cs_hold` cycles before.
- Verdict: fix
- Fix: Do not toggle SCLK on the aborting half tick (see PB-11), or force `reg_sclk <= reg_cpol` on HOLD entry.
- Why: SCLK is then idle for the whole hold time, so no edge coincides with CS.

### PB-21 Combinational sources and a busy dip feed the status synchronisers

- Location: section 14.1 CDC rule, section 11.3; `m_qspi.sv:400-401`, `m_qspi_controller_engine.sv:410-411`, `m_qspi.sv:506-514`.
- Trigger: Software polls `qspi_sts.busy` or the FIFO status, for example before a role change, while commands end or while SCLK is idle in target role.
- Behaviour: Controller busy is an OR of FSM decodes and drops for one cycle in DONE; target `tx_empty`/`rx_full` are SCLK-domain flags that only update on SCLK edges and are combinational at the crossing. A glitch can be captured as a false idle value, and target status stays stale after APB writes until the next frame.
- Expected: Registered CDC sources and accurate status (section 14.1).
- Impact: Software can decide on a false idle or stale FIFO state, for example change role during a command.
- Severity: Medium
- Confidence: FACT
- Confirm: CDC tool combinational-before-synchroniser check; poll busy at a high APB:serial ratio across many command ends and count false idle reads.
- Verdict: fix
- Fix: Register busy in the serial domain (`busy = state != IDLE`), and compute target FIFO status from the APB-side FIFO ports.
- Why: A flop output cannot glitch, and the APB-side flags are already in the reading domain.

### PB-22 SCLK idle level follows the last command and changes at CS assertion

- Location: section 6.2 `o_clk_spi_ctrl`, section 10.1 RESET; `m_qspi_controller_engine.sv:523`, `m_qspi_arbiter.sv:89-97`.
- Trigger: A command whose CPOL differs from the previous command.
- Behaviour: In IDLE `reg_sclk <= i_cpol` from the held bundle, at the same edge that moves to SETUP and asserts CS, so SCLK changes level together with the CS falling edge; between commands the idle level reflects the last command, not the CSR.
- Expected: SCLK at the CPOL idle level before CS asserts.
- Impact: A spurious edge at CS assertion; devices that detect mode 0/3 from the SCLK level at CS fall can mis-detect the mode.
- Severity: Medium
- Confidence: FACT
- Confirm: Two commands with different CPOL; assert SCLK stable at the new CPOL for at least one cycle before CS falls.
- Verdict: fix
- Fix: Add a pre-setup cycle with CS high that loads `reg_sclk <= reg_cpol` from the accepted snapshot.
- Why: SCLK then settles to the new idle level before CS falls.

### PB-23 A CPOL/CPHA parity change makes a spurious edge on a target clock

- Location: DEC-016, section 17.1.1; `m_qspi_tgt_fifo_clock.sv:84-94`, `m_qspi_tgt_fifo_clock.sv:133-145`.
- Trigger: An APB write that changes `CPOL ^ CPHA` while target CS is inactive, or a mode change written through an intermediate value.
- Behaviour: The select latch is transparent, the mux select changes, and because the mux inputs are SCLK and its inverse the output toggles, giving a posedge on the sample or shift clock even with SCLK idle; near an SCLK edge a runt pulse is possible. The edge sets the partial-word flag (PB-18) and clocks the TX prefetch and AFIFO synchronisers.
- Expected: Glitch-free selection of the generated clocks (DEC-016).
- Impact: False `rx_err` and a timing hazard on the generated clocks.
- Severity: Medium
- Confidence: FACT
- Confirm: Toggle CPHA with SCLK idle and check that `irq_raw` is unchanged; run a glitch or CDC check on the selector path.
- Verdict: fix
- Fix: Register `cpol ^ cpha` in APB before the latch, allow reselection only while the target is disabled, and require that in the specification.
- Why: The edge produced by the reselection then occurs while every flop on the generated clock is disabled.

### PB-24 XIP is not rejected while target CS is active

- Location: section 5.4 item 4, section 10.4; `m_qspi_axi_xip.sv:195-200`, `m_qspi.sv:1048`.
- Trigger: Controller role with XIP enabled, external `i_spi_cs_tgt_n = 0` (another controller on the board), then an AXI read.
- Behaviour: The read is accepted and the flash command is issued, while an indirect start in the same state is rejected.
- Expected: Requests while target CS is active are rejected without controller pin activity (section 5.4).
- Impact: Inconsistent behaviour between XIP and indirect paths; limited hazard because the pad mux stays on the controller.
- Severity: Medium
- Confidence: FACT
- Confirm: Hold target CS low in controller role and issue an AR; expect SLVERR and no SCLK.
- Verdict: fix
- Fix: Synchronise `~i_spi_cs_tgt_n` into the AXI domain and add it to the reject conditions, or remove the rule from the specification.
- Why: The XIP adapter then applies the same blocking condition as the indirect path.

### PB-25 Indirect done can be set twice through two paths

- Location: section 6.5; `m_qspi.sv:444-445`.
- Trigger: `i_clk_serial` much slower than `i_clk_apb`, and an interrupt routine that clears `irq_raw.done` immediately.
- Behaviour: `done` is set by the engine event synchroniser and again by the indirect response mailbox about two serial cycles later; a W1C between the two lets `done` be set a second time.
- Expected: One completion per command (section 6.5).
- Impact: A duplicate interrupt that firmware may count as a second completed command.
- Severity: Medium
- Confidence: INFERENCE
- Confirm: APB:serial ratio 20:1 with an ISR clearing done at once; count done interrupts per command.
- Verdict: fix
- Fix: Use a single source for indirect `done` (the response mailbox) and mask the engine event as in PB-12.
- Why: Each command then produces exactly one set event.

### PB-26 Target frame_done is not gated by role or target enable

- Location: OP-005; `m_qspi_target_engine.sv:301-305`, `m_qspi.sv:444-445`.
- Trigger: `i_spi_cs_tgt_n` toggles while the IP is in controller role or the target is disabled.
- Behaviour: The APB edge detector raises `frame_done` on every CS rise and sets sticky `done`, and `rx_err` if a stale partial flag is set.
- Expected: Target frame completion only for target operation (OP-005).
- Impact: Spurious `done` and `rx_err` in controller role on boards where target CS is not tied high.
- Severity: Medium
- Confidence: FACT
- Confirm: Controller role, pulse target CS; expect `irq_raw.done` unchanged.
- Verdict: fix
- Fix: Qualify the edge detector with the APB-domain role and enable.
- Why: Events are then produced only when the target engine owns the frame.

### PB-27 Head window accepts writes for two or three APB cycles after CS falls

- Location: section 6.3 APB paragraph, REQ-MODE-010; `m_qspi_apb_decode.sv:114-115`, `m_qspi.sv:489-496`.
- Trigger: Firmware writes `0x1008` at the moment the external controller asserts target CS.
- Behaviour: The CS-active check uses a two-flop synchronised copy, so the write is accepted; the head becomes valid in mid-frame after TX has already loaded ones or a prefetched word, and it is then acknowledged at the first RX word without having been sent.
- Expected: PSLVERR whenever CS is active (section 6.3).
- Impact: A preloaded word is silently lost; firmware believes it was transmitted.
- Severity: Medium
- Confidence: FACT
- Confirm: Sweep the head write against CS fall over 0-4 APB cycles; check that every accepted head word appears on MISO.
- Verdict: fix
- Fix: Latch head availability in the shift domain at frame start and acknowledge only a head that was loaded, or document the race window in the specification.
- Why: The acknowledge is then tied to the word actually transmitted.

### PB-28 Parameter ranges not checked, and ADDR_W above 32 selects out of range

- Location: section 8, section 14.3; `m_qspi_axi_xip.sv:274`, `m_qspi.sv:16-50`.
- Trigger: An integrator overrides `PARA_AXI_ADDR_W = 64`, `PARA_AXI_MAX_BURST = 0` or above 16, a non-power-of-two `PARA_FIFO_DEPTH`, `PARA_NUM_CS` above 16, or a `BASE + SIZE` that wraps.
- Behaviour: Nothing in `rtl/` checks the ranges at elaboration. With 64-bit addresses `PARA_XIP_BASE_ADDR[PARA_AXI_ADDR_W-1:0]` selects outside a 32-bit parameter: some tools stop, others fill X in the upper request address bits; the other illegal values elaborate and misbehave silently.
- Expected: Legal values checked at elaboration (section 14.3).
- Impact: Wrong hardware built from a legal-looking configuration, found late in integration.
- Severity: Medium
- Confidence: FACT
- Confirm: Elaborate each illegal value and expect an error; elaborate `PARA_AXI_ADDR_W = 64` and check the request address in simulation.
- Verdict: fix
- Fix: Zero-extend the base parameter before the subtraction and add generate-time guards for every range in section 8.
- Why: Illegal configurations then fail at elaboration instead of producing silent misbehaviour.

```systemverilog
reg_req_addr <= i_axi_araddr - {{(PARA_AXI_ADDR_W-32){1'b0}}, PARA_XIP_BASE_ADDR};
if ((PARA_AXI_MAX_BURST < 1) || (PARA_AXI_MAX_BURST > 16)) begin : gen_err_burst
  $error("PARA_AXI_MAX_BURST out of range");
end
```

### PB-29 Behaviour of undefined encodings is implementation-chosen

- Location: section 6.3 lane rule, ERR-006, REQ-MODE-007; `m_qspi_controller_engine.sv:304`, `m_qspi_controller_engine.sv:586-587`, `m_qspi_target_engine.sv:279`.
- Trigger: `mode_count` not a multiple of the lane width, a target word length outside 4-32, or a controller TX lane while the FIFO is empty.
- Behaviour: Mode bits are rounded up to a full lane group so extra bits are driven; an illegal target word length leaves the shifters idle, drives ones and raises `tx_err` every frame while dropping prefetched data; the controller lane shows undefined FIFO memory when empty. None of these responses is defined by the specification.
- Expected: Each illegal encoding rejected with a defined status (ERR-006).
- Impact: Undefined pins and confusing errors in misconfigured systems; simulation X propagation.
- Severity: Low
- Confidence: FACT
- Confirm: Directed tests for each illegal encoding, checking `fl_err` and pin values against an updated ERR-006.
- Verdict: fix
- Fix: Define the illegal encodings in ERR-006, reject them with `fl_err` at acceptance, and drive a constant on an empty-FIFO lane.
- Why: Every configuration then has a specified, testable outcome.

### PB-30 Target words are not byte-reordered under the little-endian FIFO rule

- Location: section 6.3 FIFO byte order, section 11.1; `m_qspi_target_engine.sv:136-139`, `m_qspi_controller_engine.sv:322-323`.
- Trigger: A 16- or 32-bit MSB-first target word sent from a FIFO entry written by firmware.
- Behaviour: The controller reorders the 32-bit FIFO word so that `[7:0]` is sent first; the target sends the word as one serial vector (`[31:24]` first for MSB-first 32-bit). The specification states the little-endian rule globally without saying whether it applies to target words.
- Expected: One defined byte-order rule per role (section 6.3).
- Impact: Firmware written for the controller byte order gets swapped bytes in target mode.
- Severity: Low
- Confidence: INFERENCE
- Confirm: Clarify the rule; then a target test with a 32-bit MSB-first word compared with the controller output for the same FIFO word.
- Verdict: fix
- Fix: State in section 6.3 that the little-endian rule applies to byte-counted controller transfers only and that target words are serial vectors, or add the byte swap in the target engine.
- Why: Firmware then has one unambiguous rule per role.

## 4. Findings

Each finding has an assessment, a verdict and, when it can be fixed, the change and the reason it
works. Findings address the specification, the evidence and the package; the RTL behaviour defects
are the potential bugs of section 3.

**Findings register.** One row per finding and per potential bug. The AI fills the first five columns
and writes `Pending` in `Engineer Confirmation`; the engineer replaces it with one of
`Update specification`, `Fix RTL`, `Waive`, `Need more info` and fills Engineer, Date (YYYY-MM-DD) and Resolution
(commit, document revision or waiver ID).

| ID | Severity | Title | Evidence | Proposed verdict | Engineer Confirmation | Engineer | Date | Resolution |
|---|---|---|---|---|---|---|---|---|
| F-001 | Critical | No verification source set or test evidence | section 15, section 19; `verification/` | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | accepted as resolved: TEST-001..TEST-016 run in five configurations, 117 of 117 runs pass, all coverage bins hit; log `verification/sim/req_2026-12-23/summary.txt`; spec v0.12 section 15. Formal proofs, code coverage, gate-level simulation and RDC review are still open |
| F-002 | High | `filelist.f` misses 10 dependencies | `rtl/filelist.f:1`; section 14.3 | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-23 | BUG-042 |
| F-003 | High | Quoted lint and verification evidence absent | section 14.3 line 595; README.md | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.9 section 14.3, README and syn/SYN_REPORT_2026-12-23.md quote reproducible results; verification evidence is tracked by F-001 |
| F-004 | High | Normative references point to missing files | section 2.1 lines 110-116 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 2.1: sources cited by document ID and clause, no path outside the repository; research/reference/README.md and archive/README.md corrected |
| F-005 | High | REQ-ARCH-002 enforcement and "idle" undefined | section 3 line 164; section 11.2 line 510 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 5.5, REQ-ARCH-002: idle, veto and flush defined as in the RTL (BUG-007, BUG-008) |
| F-006 | High | Word length 4-32 versus byte-counted transfers | section 3 line 157; section 9 lines 408-410 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 3 REQ-MODE-007, 9 and 10.2 OP-004: byte-counted and word-counted transfers separated (BUG-010) |
| F-007 | High | XIP rejection per beat versus per burst | section 5.3 line 210; section 3 line 167 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 5.3, 6.3, 10 and 12: decision once per burst, every beat SLVERR, no flash command |
| F-008 | High | In-flight and partial reset policy undefined | section 7.3 lines 376-377 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 7.3: in-flight work dropped without response, requesters reset together |
| F-009 | High | No performance target; one command per burst | section 13; DEC-005 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 13: XIP latency and bandwidth measured in simulation at 600 MHz; 600 MHz is the clock target. Bandwidth target and prefetch are deferred to the product owner (DEC-005, DEC-021) |
| F-010 | High | No DFT plan for generated target clocks | section 16 | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-23 | BUG-043 |
| F-011 | High | No SDC for generated clocks, latches and CDC | section 17.1 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 17.1: clocks and exceptions EXC-001..006 as in constraints/m_qspi.sdc; pad budgets stay with the integrator |
| F-012 | Medium | Event sources of done and errors undefined | section 6.5 line 347; ERR-003 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 6.5: sources of the four raw causes per role |
| F-013 | Medium | Timing parameters without unit or reference | section 6.2 line 300; section 5.2 line 204 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 6.6: chip-select times with unit, edge and formula, measured in all four modes |
| F-014 | Medium | Traceability and hierarchy tables wrong | section 19 lines 744-745; section 14.2 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 6.4, 10.5, 14.2 and 19: names taken from the RTL and checked by script |
| F-015 | Medium | Interrupt formula omits injection | section 6.5 line 347 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.11 section 6.5: injection sets the raw cause, so the formula needs no separate term (BUG-046) |
| F-016 | Medium | WF-007 contradicts its caption and the RTL | section 10.3 line 452 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec/figures/waveforms/qspi_wf_007 (JSON, SVG) redrawn from a simulated frame |
| F-017 | Medium | STD_CTRL "to be confirmed" contradicts 6.3 | section 10.1 line 420 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 10.1: refers to ERR-004 |
| F-018 | Low | CSR reset value stated in the port table | section 6.2 line 294; section 2.2 line 128 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 6.2: reset values removed, the workbook is the source |
| F-019 | Medium | Latch allowance narrower than the RTL use | section 14.1 line 570 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 14.1: no latch allowed; the RTL has none since BUG-036 (TC_NO_LATCH) |
| F-020 | Medium | Security and access policy open | section 18; DEC-007, DEC-009 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 18: IP behavior, SoC duties and impact stated; the access policy itself is deferred to the SoC integrator (DEC-007) |
| F-021 | Medium | No ID/version register; busy undefined | section 11; section 3 line 158 | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-23 | BUG-044 |
| F-022 | Low | Review folder holds a report on other RTL | `review/rtl_ip_report.md` line 1 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | moved to archive/rtl_ip_report.md with a note in archive/README.md |
| F-023 | Low | ARLOCK answered with SLVERR | section 2.3 line 144; DEC-002 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | SLVERR kept as an intended deviation, spec v0.9 section 2.3 |
| F-024 | High | Shared AFIFO semantics changed without QSPI regression | `001_AsyncGrayFIFO/rtl/m_vlsit_afifo_rd.sv:201`; section 10.5 | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-23 | BUG-037: FIFO pinned in rtl/filelist.f, TC_AFIFO_PIN and TC_AFIFO_CONTRACT, spec 10.5 (branch fix/bug-037) |
| F-025 | Low | No area or power figure | section 13 PPA-002, PPA-003 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | area and leakage estimate, spec v0.9 section 13; dynamic power needs a workload |
| F-026 | Medium | Parameter ranges still "proposed" | section 8 lines 387-395 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | ranges final in spec v0.9 section 8, TC_TOP_PARAM |
| F-027 | Low | Feature gap against commercial XIP controllers | section 1.4; section 13 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 1.4: gaps and their impact listed; the market position is deferred to the product owner (DEC-021) |
| F-028 | Medium | Open-tool synthesis blocked by a simulation model | section 14.3; `000_Common/rtl_lib/m_vlsit_afifo_cell_sync.sv:186` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-23 | BUG-042: VLSIT_SYNTHESIS stated in the filelist and spec v0.9 section 14.3 |
| F-029 | Low | Draft with three unresolved decisions | front matter; section 20 DEC-005..007 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 20: DEC-002..DEC-006 closed, DEC-007 and DEC-021 deferred with owner and impact; no TBD left. The document stays Draft until phase 4 evidence exists (F-001) |
| PB-01 | Critical | Invalid command still executed | `m_qspi_controller_engine.sv:189` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-001 |
| PB-02 | Critical | Command-only operation deadlocks arbiter | `m_qspi_controller_engine.sv:693` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-002 |
| PB-03 | Critical | CPHA=0 write duplicates first bit | `m_qspi_controller_engine.sv:436` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-003 |
| PB-04 | Critical | Write byte counter, underflow undetected | `m_qspi_controller_engine.sv:613` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-004 |
| PB-05 | Critical | Target TX tail shifted by one word | `m_qspi_target_engine.sv:207` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-005 |
| PB-06 | High | Queued request hangs after role/en change | `m_qspi_arbiter.sv:59` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-007 |
| PB-07 | High | Role bit not gated | `csr/m_vlsit_csr_qspi.sv:503` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-008 |
| PB-08 | High | CPHA=1 data/OE change on sample edge | `m_qspi_controller_engine.sv:305` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-009 |
| PB-09 | High | Controller word length not implemented | `m_qspi.sv:399` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-010 |
| PB-10 | High | RX overflow handling in CPHA=0 | `m_qspi_controller_engine.sv:238` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-011 |
| PB-11 | High | Late TX underflow clocks a garbage bit | `m_qspi_controller_engine.sv:311` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-012 |
| PB-12 | High | XIP sets sticky done and errors | `m_qspi.sv:526` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-013 |
| PB-13 | High | Indirect data errors also set fl_err | `m_qspi_indirect.sv:145` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-014 |
| PB-14 | High | Incoherent XIP configuration crossing | `m_qspi.sv:471` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-015 |
| PB-15 | High | Partial reset desynchronises CDC | `m_qspi_reset_sync.sv:50` | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-016 |
| PB-16 | High | Target errors wait for SCLK edges | `m_qspi.sv:538` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-017 |
| PB-17 | High | False tx_err in CPHA=0 target frames | `m_qspi_target_engine.sv:246` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-018 |
| PB-18 | High | Partial-word flag not frozen | `m_qspi_target_engine.sv:172` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-019 |
| PB-19 | Medium | XIP FIFO full aborts instead of stalling | `m_qspi_xip_serial.sv:83` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-020 |
| PB-20 | Medium | SCLK edge coincides with CS rise | `m_qspi_controller_engine.sv:698` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-021 |
| PB-21 | Medium | Combinational sources into status sync | `m_qspi.sv:400` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-022 |
| PB-22 | Medium | SCLK idle follows last command | `m_qspi_controller_engine.sv:523` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-023 |
| PB-23 | Medium | Parity change makes a clock edge | `m_qspi_tgt_fifo_clock.sv:84` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-024 |
| PB-24 | Medium | XIP not blocked by target CS | `m_qspi_axi_xip.sv:195` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-025 |
| PB-25 | Medium | Indirect done set twice | `m_qspi.sv:444` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-026 |
| PB-26 | Medium | frame_done not gated by role | `m_qspi_target_engine.sv:301` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-027 |
| PB-27 | Medium | Head write race at CS fall | `m_qspi_apb_decode.sv:114` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-028 |
| PB-28 | Medium | Parameter ranges unchecked | `m_qspi_axi_xip.sv:274` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-029 |
| PB-29 | Low | Undefined encodings | `m_qspi_controller_engine.sv:304` | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-030 |
| PB-30 | Low | Target byte order undefined | `m_qspi_target_engine.sv:136` | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-22 | BUG-031 |

### F-001 No verification source set or test evidence

- Severity: Critical
- Evidence: section 15.2 (TEST-001..016), section 19; `verification/env`, `verification/tests`, `verification/sim` contain only `.gitkeep`.
- Assessment: FACT. No requirement of section 3 is demonstrated by an executed test, assertion or proof. The four Critical controller defects reproduced in minutes by a standalone bench show the RTL has not been simulated. This blocks any integration decision.
- Verdict: fix
- Fix: Build the planned environment (APB/AXI BFMs, SPI controller BFM for target mode, NOR flash model such as the cocotbext-qspi pack named in `verification/docs`), implement TEST-001..016 and SVA-001..003, and keep dated logs.
- Why: Only executed tests close the requirement matrix and catch regressions of the fixes proposed here.

### F-002 `filelist.f` misses 10 dependencies

- Severity: High
- Evidence: `rtl/filelist.f:1` lists 26 files; `m_vlsit_event_sync`, `m_vlsit_rst_sync`, `m_vlsit_tie`, `m_vlsit_afifo_cell_sync` and six `VLSIT_CELL_*` cells from `000_Common` are instantiated but absent; section 14.3 claims 47 files.
- Assessment: FACT. The filelist does not elaborate on its own; the reviewer had to build `data/filelist_review.f`.
- Verdict: fix
- Fix: Add the `000_Common/rtl_lib` and `000_Common/rtl_cells` dependencies to `rtl/filelist.f` with relative paths.
- Why: Every tool then elaborates the same complete source set.

### F-003 Quoted lint and verification evidence absent

- Severity: High
- Evidence: section 14.3 line 595 cites `rtl/lint_verilator_event_sync_2.log` and a v2.4 baseline; README.md claims 16 verification files.
- Assessment: FACT. `*.log` is git-ignored and no baseline or verification files exist, so the claims cannot be checked. The current lint gives 53 warnings, not 51.
- Verdict: fix
- Fix: Store lint, CDC and synthesis reports under `lint/`, `cdc/`, `syn/` with tool version and date (rename or un-ignore), and correct README and section 14.3.
- Why: Evidence that is stored and dated can be compared with the RTL date and re-checked.

### F-004 Normative references point to missing files

- Severity: High
- Evidence: section 2.1 lines 110-116: REF-001, REF-008 (`archive/legacy_qspi_dual_quad_ip_spec/...`), REF-009 and REF-010 (`../../012_HyperRAM_Controller/reference/md_doc/...`).
- Assessment: FACT. None of the four paths exists in the workspace, so the protocol clauses the specification relies on cannot be read from the package.
- Verdict: fix
- Fix: Cite each reference by document ID, revision and clause, and point to a controlled location that exists (or state "local-only, not in repository").
- Why: A reader can then reach the authority behind every requirement.

### F-005 REQ-ARCH-002 enforcement and "idle" undefined

- Severity: High
- Evidence: section 3 line 164 (hardware "shall be accepted only when"), section 11.2 line 510 (software duty), section 5.4 line 219.
- Assessment: FACT. The specification does not say whether hardware rejects a role write, what a rejected write returns, or whether queued XIP and indirect requests count as "not idle"; this gap produced PB-06 and PB-07.
- Verdict: fix
- Fix: Define idle as no active, granted or queued controller request and target CS inactive, state that hardware ignores the write and sets `fl_err`, and add the queued-request flush rule.
- Why: RTL and tests then implement one rule.

### F-006 Word length 4-32 versus byte-counted transfers

- Severity: High
- Evidence: section 3 line 157 (REQ-MODE-007), section 9 lines 408-410, OP-004 line 436.
- Assessment: FACT. The controller is required to support 4-32-bit words, but transfers are byte-counted and the packing of non-byte words into 32-bit FIFO entries is not defined.
- Verdict: fix
- Fix: Either restrict controller word length to 8 (and update FEAT-001/REQ-MODE-007), or define a word count, the FIFO packing (one word per entry, right-aligned) and the bit order.
- Why: The RTL change of PB-09 then has a defined target.

### F-007 XIP rejection per beat versus per burst

- Severity: High
- Evidence: section 5.3 line 210, section 6.3 line 307, ERR-003 line 544 ("each rejected beat", "each in-window beat") versus section 3 line 167 and DEC-002 line 768 (whole read).
- Assessment: FACT. The text allows partial acceptance of a burst; the RTL rejects the whole burst.
- Verdict: fix
- Fix: State that rejection is decided per burst and every beat of a rejected burst returns SLVERR.
- Why: One rule removes the contradiction and matches the RTL.

### F-008 In-flight and partial reset policy undefined

- Severity: High
- Evidence: section 7.3 lines 376-377 ("pending state follows the in-flight reset policy"), section 10.1 line 419.
- Assessment: FACT. The policy referenced does not exist and the specification does not say whether the four reset inputs may be asserted independently; PB-15 shows the CDC structures break when they are.
- Verdict: fix
- Fix: Either require all IP resets to assert together, or define the per-domain flush behaviour and implement it.
- Why: Integration and RDC analysis need a stated reset contract.

### F-009 No performance target; one command per burst

- Severity: High
- Evidence: section 13 PERF-001/PPA-001 all TBD; DEC-005 open; section 1.4 line 89.
- Assessment: FACT for the missing numbers; INFERENCE for the consequence: one full command sequence per AXI burst without prefetch or continuous-read reuse costs about 144 SCLK edges per 64 bytes in 1-4-4 with 8 dummy cycles, which is low for code execution from flash.
- Verdict: fix
- Fix: Set SCLK, XIP first-beat latency and sustained bandwidth targets, then decide on a prefetch buffer or continuous-read mode support.
- Why: Without a target, neither the architecture nor the FIFO sizing can be judged.

### F-010 No DFT plan for generated target clocks

- Severity: High
- Evidence: section 16 (all TBD); RTL `m_qspi_tgt_fifo_clock.sv:84-145`, `m_qspi_target_engine.sv:127-128`.
- Assessment: INFERENCE. Clocks muxed from an external pad, latches and a CS-pad asynchronous reset have no scan-mode override, so the target flops are likely not scan-controllable; the repository now has `m_vlsit_icg` and `m_vlsit_rst_sync_scan` wrappers that are not used.
- Verdict: fix
- Fix: Add a test-mode input that selects the scan clock for both target clocks and bypasses the CS reset, and record the DFT decisions.
- Why: ATPG then controls every flop and reset.

### F-011 No SDC for generated clocks, latches and CDC

- Severity: High
- Evidence: section 17.1.3 ("no exception approved"), section 17.1 "no executable SDC is issued"; no `sdc/` folder.
- Assessment: FACT. Generated clocks through `VLSIT_CELL_CKMUX2`, latch timing, the select loop and asynchronous groups are unconstrained, so timing closure cannot start.
- Verdict: fix
- Fix: Write an IP SDC with the five primary clocks, generated sample/shift clocks, clock groups, CDC max-delay constraints and the latch and loop handling, and review it with the CDC report.
- Why: STA can then check the paths the design creates.

### F-012 Event sources of done and errors undefined

- Severity: Medium
- Evidence: section 6.5 line 347, ERR-003 line 544, section 11.3 line 520.
- Assessment: FACT. The specification never lists which events set `done`, `tx_err`, `rx_err` and `fl_err` (indirect, XIP, target frame), enabling PB-12, PB-13 and PB-25.
- Verdict: fix
- Fix: Add a table of event sources per cause.
- Why: The RTL masking and the tests follow from the table.

### F-013 Timing parameters without unit or reference

- Severity: Medium
- Evidence: section 6.2 line 300 (CS setup/hold/high), section 6.2 line 299 (OE turnaround), section 5.2 line 204 and WF-018 (CS-high time against APB).
- Assessment: FACT. Units (`i_clk_serial` cycles or SCLK periods), reference edges, OE turnaround and minimum CS-high times are undefined.
- Verdict: fix
- Fix: Define each value with its unit, reference edge and minimum.
- Why: Firmware can then program and integrators can constrain the interface.

### F-014 Traceability and hierarchy tables wrong

- Severity: Medium
- Evidence: section 19 lines 744-745 (requirement text in the RTL column), section 14.2 lines 584-585 (non-existent `m_qspi_tx_fifo_ctrl` etc.), REQ-MODE-009 row mapped to `m_qspi_rx_fifo_tgt`.
- Assessment: FACT. Seven RTL modules (`m_qspi_async_fifo`, `m_qspi_mailbox`, `m_qspi_xip_serial`, `m_qspi_xip_rsp_pack`, `m_qspi_tgt_fifo_clock`, `m_qspi_toggle_sync`, `m_qspi_sync_bus`) are missing from section 14.2.
- Verdict: fix
- Fix: Regenerate sections 14.2 and 19 from the RTL hierarchy.
- Why: Traceability is only useful when it names real modules.

### F-015 Interrupt formula omits injection

- Severity: Medium
- Evidence: section 6.5 line 347; RTL `m_qspi.sv:452-455` uses `qspi_irq_inj`.
- Assessment: FACT. The specification states `|(raw & en)`, the RTL and workbook implement `|((raw | inj) & en)`.
- Verdict: fix
- Fix: Update section 6.5 with the injection term.
- Why: The documented formula then matches the hardware.

### F-016 WF-007 contradicts its caption and the RTL

- Severity: Medium
- Evidence: section 10.3 line 452; `figures/waveforms/qspi_wf_007.json`.
- Assessment: FACT. The caption describes a partial word and TX underflow, the waveform shows a complete 0xA5 in 6 cycles, target OE on IO0 (MOSI) and OE high after CS rises, with signal names not in the RTL.
- Verdict: fix
- Fix: Redraw WF-007 from the RTL ports for the described scenario.
- Why: Waveforms are used to write tests and must match the contract.

### F-017 STD_CTRL "to be confirmed" contradicts 6.3

- Severity: Medium
- Evidence: section 10.1 line 420 versus section 6.3 line 309, OP-004 line 436, ERR-004 line 545.
- Assessment: FACT. One section says the FIFO error behaviour is still open while three others define it.
- Verdict: fix
- Fix: Remove the "to be confirmed" text.
- Why: Removes a contradiction.

### F-018 CSR reset value stated in the port table

- Severity: Low
- Evidence: section 6.2 line 294 ("divisor reset is 0xFFFF") versus section 2.2 line 128.
- Assessment: FACT. The value matches `csr/m_vlsit_csr_qspi.sv:548`, but the specification's own rule reserves reset values for the workbook.
- Verdict: fix
- Fix: Refer to the workbook field instead of the value.
- Why: Keeps one source of truth.

### F-019 Latch allowance narrower than the RTL use

- Severity: Medium
- Evidence: section 14.1 line 570; RTL `m_qspi_tgt_fifo_clock.sv:57-145` (six `VLSIT_CELL_LAT_L` instances covering CPHA, LSB, word length, enable and selects).
- Assessment: FACT. The allowance covers only the CPOL/CPHA selection and describes the latch as holding while CS is inactive, the reverse of the RTL.
- Verdict: fix
- Fix: List every latched signal and state transparent-while-inactive, hold-while-active.
- Why: Rule compliance becomes checkable.

### F-020 Security and access policy open

- Severity: Medium
- Evidence: section 18 (all TBD), DEC-007, DEC-009; `PPROT` and AXI `ARPROT` ignored.
- Assessment: FACT. Flash may hold boot images, but any bus master can reprogram the controller and read XIP.
- Verdict: fix
- Fix: Decide with the SoC security owner whether privilege or secure-only access is needed, and record it.
- Why: Adding access control later changes ports and CSR.

### F-021 No ID/version register; busy undefined

- Severity: Medium
- Evidence: section 11 and the 14 registers at `csr/m_vlsit_csr_qspi.sv:24-37`; section 3 line 158 ("start while busy").
- Assessment: FACT. Drivers cannot identify the IP revision, and "busy" is not defined (indirect only, any controller activity including XIP, or STS.busy including target).
- Verdict: fix
- Fix: Add a read-only ID/version register and define busy per status bit.
- Why: Drivers can then check compatibility and poll the right condition.

### F-022 Review folder holds a report on other RTL

- Severity: Low
- Evidence: `review/rtl_ip_report.md` line 1 (LEGACY QSPI, top `m_legacy_qspi_wrap`, `legacy_rtl_v21`).
- Assessment: FACT. The file describes an RTL that is not in this package and can mislead a reader.
- Verdict: fix
- Fix: Move it to `archive/` with a note, or delete it.
- Why: The review folder then only holds reviews of this RTL.

### F-023 ARLOCK answered with SLVERR

- Severity: Low
- Evidence: section 2.3 line 144, DEC-002 line 768; RTL `m_qspi_axi_xip.sv:198`.
- Assessment: INFERENCE. AMBA AXI (IHI 0022H.c, Part A chapter A7, exclusive accesses) lets a subordinate without exclusive support return OKAY to signal failure; the specification restricts REF-010 to chapters A1-A6. SLVERR is a valid product choice but may trap masters that retry.
- Verdict: fix
- Fix: Keep SLVERR and cite the chapter and rationale in DEC-002, or return OKAY.
- Why: Documents the deliberate deviation.

### F-024 Shared AFIFO semantics changed without QSPI regression

- Severity: High
- Evidence: `001_AsyncGrayFIFO/rtl/m_vlsit_afifo_rd.sv:201` (show-ahead, AFIFO DEC-022), new `o_rd_blk` port (`rtl/m_qspi_async_fifo.sv:51`, lint PINMISSING); section 10.5 says FIFO behaviour "follows that implementation".
- Assessment: INFERENCE for the root cause: the QSPI RTL (generated 2026-11-05) assumes one-cycle read latency, and the AFIFO in the repository is show-ahead, which produces PB-05. The dependency is not pinned to a version.
- Verdict: fix
- Fix: Pin the AFIFO version in the specification and filelist, state its read latency in section 10.5, and rerun QSPI regression whenever a shared dependency changes.
- Why: Interface semantics then cannot drift silently.

### F-025 No area or power figure

- Severity: Low
- Evidence: section 13 PPA-002, PPA-003.
- Assessment: INFERENCE (structural proxy). Storage dominates: four 16 x 32 FIFOs plus the XIP response FIFO are about 2.5 kbit of flops at default depth, plus about 400 control flops; no mapped number exists.
- Verdict: fix
- Fix: Run synthesis with a named library and record area per configuration.
- Why: FIFO depth is the main area knob and needs a number.

### F-026 Parameter ranges still "proposed"

- Severity: Medium
- Evidence: section 8 lines 387-395 (`PARA_AXI_ADDR_W` "32-64 proposed", `PARA_AXI_DATA_W` "32, 64 or 128 proposed", `PARA_NUM_CS` "1-16 proposed"); `PARA_APB_ADDR_W` is not an RTL parameter.
- Assessment: FACT. Ranges are not decided, and 64/128-bit data widths are not shown to work with byte/halfword/word-only XIP.
- Verdict: fix
- Fix: Decide the supported ranges, remove `PARA_APB_ADDR_W` from the parameter table or add it, and add elaboration checks (PB-28).
- Why: Integrators need a supported configuration space.

### F-027 Feature gap against commercial XIP controllers

- Severity: Low
- Evidence: section 1.1 excluded list, section 1.4, section 13.
- Assessment: INFERENCE with dated sources (2026-12-22): Synopsys DWC_ssi lists Octal/Hex SPI, JEDEC xSPI, DDR up to 200 MHz, XIP and internal DMA; Cadence xSPI host lists Octal/xSPI/HyperFlash with XIP and DDR; Arasan QSPI lists AXI XIP, DMA and 24/32-bit addressing. This IP has SDR Quad only, no DMA, no prefetch.
- Verdict: fix
- Fix: Record the target market position (low-cost boot and firmware update) explicitly, or plan DDR/prefetch/DMA as later options.
- Why: The design decisions then match a stated product goal.

### F-028 Open-tool synthesis blocked by a simulation model

- Severity: Medium
- Evidence: section 14.3; `000_Common/rtl_lib/m_vlsit_afifo_cell_sync.sv:186` (real-time metastability model) stops the Yosys-slang frontend.
- Assessment: INFERENCE. If the model is not excluded from synthesis by a tool-neutral mechanism, every synthesis flow depends on its handling; QSPI synthesizability is not proven.
- Verdict: fix
- Fix: Guard the simulation model so synthesis frontends never see it, then run a full synthesis of `m_qspi`.
- Why: A clean synthesis is the minimum ASIC feasibility evidence.

### F-029 Draft with three unresolved decisions

- Severity: Low
- Evidence: front matter `status: "Draft"`, section 20 DEC-005, DEC-006, DEC-007.
- Assessment: FACT. Frequency, interrupt/DMA and platform decisions remain open.
- Verdict: fix
- Fix: Close or explicitly defer each decision with its impact before RTL freeze.
- Why: The open decisions block performance, DFT and SDC work.

## 5. Actions

| Action | Owner | Blocks sign-off |
|---|---|---|
| Fix PB-01..PB-05 and re-simulate the controller and target engines | RTL | yes |
| Build the verification environment and run TEST-001..016 (F-001) | Verification | yes |
| Fix PB-06..PB-18 (hangs, error classes, CDC, CPHA=1 timing) | RTL | yes |
| Resolve F-005..F-008, F-012, F-013 in the specification | Specification | yes |
| Complete `filelist.f`, store lint/CDC/synthesis evidence (F-002, F-003, F-028) | RTL | yes |
| Write the SDC and the DFT plan (F-010, F-011) | SoC / physical | yes |
| Set performance targets and decide prefetch/continuous read (F-009, F-027) | Architecture | no |
| Clean documentation items F-014..F-019, F-022, F-029 | Specification | no |

## 6. Limits

- Verification: no testbench exists; only a standalone controller-engine bench was written by the reviewer in the session folder. The target path, AXI/APB adapters and CDC were reviewed by reading only, so PB items marked INFERENCE are unconfirmed.
- CDC/RDC: no CDC or RDC tool was run; crossing findings come from structure reading.
- Synthesis, STA and area: Yosys could not complete (F-028); no library was available; no timing analysis.
- The CSR workbook `spec/qspi_CSR_Specification_RTL.xlsx` was checked by hash against the generated RTL manifest (match after line-ending normalisation), not field by field.
- Market data comes from vendor web pages fetched 2026-12-22; no datasheet was available.
- The RTL and the specification were not modified.
