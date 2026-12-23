# RDC review of m_qspi

Read-only review of the RTL and the SDC at commit `3ff4b97` on 2026-12-23. The review itself changed no RTL, SDC or spec file.
The approved changes were made afterwards on 2026-12-24 (register in section 7). All line numbers and hashes refer to commit `3ff4b97`.
Register-Transfer Level (RTL), Synopsys Design Constraints (SDC), Reset-Domain Crossing (RDC), static timing analysis (STA).

## 1. Summary

| Item | Value |
|---|---|
| Design | `m_qspi` |
| RTL | `rtl/`, 21 files, SHA-256 in the input table |
| SDC | `constraints/m_qspi.sdc`, SHA-256 in the input table |
| Tool report | absent; RTL, SDC, netlist and simulation only |
| Waiver | absent |
| Domains | 6 (five reset domains and the storage without reset) |
| Crossings | 23 (pulse 2, level 21) |
| Mechanisms | 3 used, 0 claimed |
| Violations | 0 total, 0 active, 0 waived (no tool report) |
| Groups | 7 |
| Verdicts | fix RTL 2, fix SDC 2, waive 2, not RDC 1 |
| Gate | `RESULT: PASS, 7 finding(s)` |
| Check | `RESULT: PASS (0 error(s), 0 warning(s), 9 section(s), 3 figure(s), 7 group(s), engineer confirmed 7, pending 0)` |

Main result: with all resets asserted together, the design starts correctly for every release order, provided software waits
for the last release. Two RTL problems appear when software starts earlier (G-01, G-02). G-02 also occurs without a reset.

## 2. Inputs

SHA-256 of the file with LF line ends, first 16 hex digits.

| Input | Path | SHA-256 | Present |
|---|---|---|---|
| RTL | `rtl/m_qspi_apb_decode.sv` | `f34b5e869c51255d` | yes |
| RTL | `rtl/m_qspi_arbiter.sv` | `f8657486e50ed341` | yes |
| RTL | `rtl/m_qspi_fifo_mem.sv` | `ed68571b04f9de04` | yes |
| RTL | `rtl/m_qspi_async_fifo.sv` | `56b78e85a240c730` | yes |
| RTL | `rtl/m_qspi_axi_xip.sv` | `3415af72702db840` | yes |
| RTL | `rtl/m_qspi_mailbox.sv` | `3ffc3d41d67272b8` | yes |
| RTL | `rtl/m_qspi_cdc.sv` | `a0573a2bd0b8d01d` | yes |
| RTL | `rtl/m_qspi_controller_engine.sv` | `f0d0a0a1cd2cc177` | yes |
| RTL | `rtl/m_qspi_event_sync.sv` | `285b7e268f4038c6` | yes |
| RTL | `rtl/m_qspi_indirect.sv` | `b260571c885a88e2` | yes |
| RTL | `rtl/m_qspi_pin_mux.sv` | `acb3c7f2d05cd6b4` | yes |
| RTL | `rtl/m_qspi_reset_sync.sv` | `742459e3e10e2d50` | yes |
| RTL | `rtl/m_qspi_sync_bus.sv` | `93672e4b3420503e` | yes |
| RTL | `rtl/m_qspi_target_engine.sv` | `9497d1215dec65b1` | yes |
| RTL | `rtl/m_qspi_target_tx_head.sv` | `90265e796dd1458a` | yes |
| RTL | `rtl/m_qspi_tgt_fifo_clock.sv` | `873ca217069ea8fe` | yes |
| RTL | `rtl/m_qspi_xip_rsp_pack.sv` | `4ec59167f9a9ac25` | yes |
| RTL | `rtl/m_qspi_xip_serial.sv` | `6361bd312d8c8396` | yes |
| RTL | `rtl/csr/m_vlsit_csr_sync.sv` | `cf164306f9d1c1e3` | yes |
| RTL | `rtl/csr/m_vlsit_csr_qspi.sv` | `c9812bd468b819db` | yes |
| RTL | `rtl/m_qspi.sv` | `6a68b17fa418f04d` | yes |
| SDC | `constraints/m_qspi.sdc` | `774d12826ffa830b` | yes |
| Specification | `spec/VLSIT_QSPI_CONTROLLER_HDS.md` | `995c4f858a22f54a` | yes |
| Tool report | - | - | no |
| Waiver | - | - | no |

The shared modules `m_vlsit_rst_sync`, `m_vlsit_event_sync` (000_Common) and the pointer modules of 001_AsyncGrayFIFO were read but are not reviewed here.

## 3. Reset domains

Flop counts are bits of the flattened yosys netlist with `PARA_FIFO_DEPTH = 4` and a 16 MiB XIP window; 8 more bits are the four reset synchronisers. The total is 3646.
The script `vlsit_rtl_resets.py` lists 15 reset names, because it counts module port names; the netlist resolves them to these domains.

| Domain | Reset signal | Assertion | Flops | Clock | Source (file:line) | SDC constraint |
|---|---|---|---|---|---|---|
| APB | `w_rst_n_apb` from `i_rst_n_apb` | asynchronous, release on `i_clk_apb` | 850 | `i_clk_apb` | m_qspi_reset_sync.sv:39 | none (G-05) |
| AXI | `w_rst_n_axi` from `i_rst_n_axi` | asynchronous, release on `i_clk_axi` | 655 | `i_clk_axi` | m_qspi_reset_sync.sv:46 | none (G-05) |
| SERIAL | `w_rst_n_serial` from `i_rst_n_serial` | asynchronous, release on `i_clk_serial` | 1124 | `i_clk_serial` | m_qspi_reset_sync.sv:53 | none (G-05) |
| TARGET | `w_rst_n_target` from `i_rst_n_apb` and `i_rst_n_serial` | asynchronous, release on `i_clk_apb` | 80 | sample, shift, CS-active edge | m_qspi_reset_sync.sv:60 | none (G-05) |
| FRAME | `w_rst_n_frame` = TARGET reset and CS active | asynchronous, release at CS falling | 109 | sample, shift | m_qspi_target_engine.sv:159 | CS bound m_qspi.sdc:80 |
| NORST | none | - | 820 | write and read clocks of the FIFOs | m_qspi_fifo_mem.sv:43 | - |

The AND gate in front of the target synchroniser is safe: a glitch can only assert the reset. In scan mode every reset comes from `i_rst_n_scan` through library multiplexers.

## 4. Reset domain crossings

A crossing is a path from a flop of one reset domain to a flop of another. All pairs are asynchronous to each other, except TARGET to FRAME, whose reset includes the TARGET reset.

| Id | Signal | From (flop, domain) | To (flop, domain) | Function | Pulse or level | Relationship | Mechanism | Evidence | Group |
|---|---|---|---|---|---|---|---|---|---|
| R-01 | XIP profile bundle and request toggle | `reg_src_data`, `reg_req_tgl_src` m_qspi_mailbox.sv:54, APB | `reg_dst_data` m_qspi_mailbox.sv:82, AXI | XIP profile for every AXI read | level | asynchronous | none | m_qspi.sv:584, m_qspi.sv:571, m_qspi.sdc:73 | G-03 |
| R-02 | profile acknowledge, XIP active | `reg_ack_tgl_dst` m_qspi_mailbox.sv:86 and `reg_rd_active` m_qspi_axi_xip.sv:291, AXI | library cells m_qspi_mailbox.sv:67 and m_qspi_sync_bus.sv:30, APB | mailbox acknowledge, status | level | asynchronous | crossing_flop | m_qspi.sv:664, m_qspi.sdc:73 | G-06 |
| R-03 | CTRL `{cpol, en, role}` bundle and request toggle | m_qspi_mailbox.sv:54, APB | m_qspi_mailbox.sv:82, SERIAL | enable, role and idle clock level | level | asynchronous | crossing_flop | m_qspi.sv:623, m_qspi.sv:610, m_qspi.sdc:73 | G-06 |
| R-04 | indirect command bundle and request toggle | m_qspi_mailbox.sv:54, APB | m_qspi_mailbox.sv:82, SERIAL | indirect command; needs the CTRL value of R-03 | level | asynchronous | none | m_qspi_cdc.sv:77, m_qspi_arbiter.sv:69, m_qspi.sdc:73 | G-02 |
| R-05 | acknowledge toggles of R-03 and R-04 | m_qspi_mailbox.sv:86, SERIAL | m_qspi_mailbox.sv:67, APB | mailbox acknowledge | level | asynchronous | crossing_flop | m_qspi_mailbox.sv:67, m_qspi.sdc:73 | G-06 |
| R-06 | indirect response bundle and request toggle | m_qspi_mailbox.sv:54, SERIAL | m_qspi_mailbox.sv:82, APB | done, flush and error | level | asynchronous | crossing_flop | m_qspi_cdc.sv:93, m_qspi.sdc:73 | G-06 |
| R-07 | acknowledge toggle of R-06 | m_qspi_mailbox.sv:86, APB | m_qspi_mailbox.sv:67, SERIAL | mailbox acknowledge | level | asynchronous | crossing_flop | m_qspi_cdc.sv:93, m_qspi.sdc:73 | G-06 |
| R-08 | controller event toggles and acknowledges | `reg_req_tgl` in `u_ctrl_event_sync` m_qspi.sv:678, SERIAL | library cell and edge detect, APB | error causes | pulse | asynchronous | crossing_flop | m_qspi.sv:678, m_qspi.sdc:73 | G-06 |
| R-09 | controller busy | `reg_ctrl_busy_serial` m_qspi.sv:646, SERIAL | m_qspi_sync_bus.sv:30, APB | STS.busy | level | asynchronous | crossing_flop | m_qspi.sv:655, m_qspi.sdc:73 | G-06 |
| R-10 | controller TX FIFO Gray pointers | both sides of `u_ctrl_tx_fifo` m_qspi.sv:867, APB and SERIAL | pointer synchronisers of the other side | indirect TX data | level | asynchronous | crossing_flop | m_qspi_async_fifo.sv:80, m_qspi.sdc:73 | G-06 |
| R-11 | controller RX FIFO Gray pointers | both sides of `u_ctrl_rx_fifo` m_qspi.sv:887, SERIAL and APB | pointer synchronisers of the other side | indirect RX data | level | asynchronous | crossing_flop | m_qspi_async_fifo.sv:80, m_qspi.sdc:73 | G-06 |
| R-12 | XIP request bundle, request and acknowledge toggles | `u_xip_req_mailbox` m_qspi_cdc.sv:109, AXI and SERIAL | m_qspi_mailbox.sv:82, SERIAL and AXI | XIP command | level | asynchronous | crossing_flop | m_qspi_cdc.sv:109, m_qspi.sdc:73 | G-06 |
| R-13 | XIP response FIFO Gray pointers | `u_xip_rsp_fifo` m_qspi_cdc.sv:127, SERIAL and AXI | pointer synchronisers of the other side | XIP read data | level | asynchronous | crossing_flop | m_qspi_cdc.sv:127, m_qspi.sdc:73 | G-06 |
| R-14 | target TX FIFO Gray pointers | `u_tgt_tx_fifo` m_qspi.sv:908, APB and TARGET | pointer synchronisers of the other side | target TX words | level | asynchronous | crossing_flop | m_qspi_async_fifo.sv:80, m_qspi.sdc:73 | G-06 |
| R-15 | target RX FIFO Gray pointers | `u_tgt_rx_fifo` m_qspi.sv:928, TARGET and APB | pointer synchronisers of the other side | target RX words | level | asynchronous | crossing_flop | m_qspi_async_fifo.sv:80, m_qspi.sdc:73 | G-06 |
| R-16 | head acknowledge, error toggles, partial flag | m_qspi_target_tx_head.sv:68, m_qspi_target_engine.sv:240, m_qspi_target_engine.sv:222, TARGET | library cells m_qspi_target_tx_head.sv:61 and m_qspi_target_engine.sv:348, APB | target status and errors | pulse | asynchronous | crossing_flop | m_qspi.sv:691, m_qspi.sdc:73 | G-06 |
| R-17 | target enable and CPHA | `reg_tgt_en_apb`, `reg_tgt_cpha_apb` m_qspi.sv:974, APB | RX pointer, head acknowledge, prefetch m_qspi_target_engine.sv:244, TARGET | gate of every target write | level | asynchronous | async_assert_sync_deassert | m_qspi.sv:974, m_qspi_target_engine.sv:180, m_qspi.sdc:73 | G-01 |
| R-18 | target enable, framing, decoded indices, head data | m_qspi.sv:974 and m_qspi_target_engine.sv:132, APB | frame state m_qspi_target_engine.sv:186 and m_qspi_target_engine.sv:259, FRAME | frame configuration | level | asynchronous | async_assert_sync_deassert | m_qspi_target_engine.sv:194, m_qspi.sdc:73 | G-01 |
| R-19 | TX head valid and token | m_qspi_target_tx_head.sv:53, APB | flops clocked by CS fall m_qspi_tgt_fifo_clock.sv:63, TARGET | head state of the frame | level | asynchronous | async_assert_sync_deassert | m_qspi_tgt_fifo_clock.sv:63, m_qspi.sdc:73 | G-01 |
| R-20 | head state, prefetch, FIFO flags | m_qspi_target_engine.sv:150 and m_qspi_tgt_fifo_clock.sv:63, TARGET | frame state m_qspi_target_engine.sv:259, FRAME | first word and underflow | level | included reset | crossing_flop | m_qspi_target_engine.sv:159, m_qspi.sdc:80 | - |
| R-21 | word end, frame active, commit state, and CS itself as data | m_qspi_target_engine.sv:186 and m_qspi_target_engine.sv:259, FRAME; CS pin | RX pointer and storage m_qspi_async_fifo.sv:70, partial flag, toggles m_qspi_target_engine.sv:217, TARGET | push, pop and error of the last word | level | asynchronous | none | m_qspi_target_engine.sv:179, m_qspi_target_engine.sv:159, m_qspi.sdc:82 | G-04 |
| R-22 | write enable, address and data of the FIFO storage | write side of every FIFO, all reset domains | `reg_mem` m_qspi_fifo_mem.sv:43, NORST | storage write | level | asynchronous | crossing_flop | m_qspi_fifo_mem.sv:43 | G-07 |
| R-23 | FIFO read data | `reg_rd_data` m_qspi_fifo_mem.sv:67, NORST | read side of every FIFO, all reset domains | storage read | level | asynchronous | crossing_flop | m_qspi_fifo_mem.sv:67 | G-07 |

## 5. Reset mechanisms

### 5.1 `async_assert_sync_deassert`

- RTL evidence: m_qspi_reset_sync.sv:39, m_qspi_reset_sync.sv:60
- Description: Every local reset is one library synchroniser (`m_vlsit_rst_sync`, 2-FF cell) in m_qspi_reset_sync.sv: assertion is asynchronous, release is on an edge of the domain clock. The target reset is released on `i_clk_apb` (m_qspi_reset_sync.sv:60), because SCLK stops between frames. The target flops are therefore released without a relation to SCLK; this is safe only while `reg_tgt_en_apb` is 0, because then every target flop has D equal to Q.
- Figure: ![async_assert_sync_deassert](svg/02_async_assert_sync_deassert.svg)
- Crossings: R-17, R-18, R-19
- Risk if the assumption fails: A target flop could go metastable when it leaves reset at an SCLK edge.

### 5.2 `crossing_flop`

- RTL evidence: m_qspi_mailbox.sv:60, m_qspi_sync_bus.sv:30, m_qspi_async_fifo.sv:80
- Description: The receiving flop is a library synchroniser cell with the reset of its own domain, and it sees a toggle, a Gray pointer or data held by a handshake. All toggles and pointers reset to 0 on both sides, so the release order does not matter. For R-20 the source reset is included in the destination reset (m_qspi_target_engine.sv:159). For R-22 and R-23 the storage has no reset; reset pointers mark it as empty.
- Figure: ![crossing_flop](svg/04_crossing_flop.svg)
- Crossings: R-02, R-03, R-05, R-06, R-07, R-08, R-09, R-10, R-11, R-12, R-13, R-14, R-15, R-16, R-20, R-22, R-23
- Risk if the assumption fails: If one side is reset alone, toggles and pointers of the two sides no longer agree.

### 5.3 `none`

- RTL evidence: m_qspi_arbiter.sv:69, m_qspi.sv:571, m_qspi_target_engine.sv:159
- Description: R-01 and R-04 have correct synchronisers but no ordering of two messages after a release. R-21 has an asynchronous reset from the CS pin and no constraint or rule that keeps it away from the last SCLK edge.
- Figure: ![none](svg/06_no_mechanism.svg)
- Crossings: R-01, R-04, R-21
- Risk if the assumption fails: See G-02, G-03 and G-04.

## 6. Tool violation summary

No RDC tool report was supplied, so there is nothing to parse. `violations.json` is an empty list.

| Tool | Section | Rule | Severity | Count | Waived |
|---|---|---|---|---|---|
| none | - | - | - | 0 | 0 |

### 6.1 Simulation evidence

| Scenario | Current RTL | With the candidate change of G-01 and G-02 |
|---|---|---|
| `+SC=1 +N=6 +SEED=1` | release orders: 6 resets, 1404 checks, 0 errors | release orders: 6 resets, 1404 checks, 0 errors |
| `+SC=1 +N=6 +SEED=2` | release orders: 6 resets, 1420 checks, 0 errors | release orders: 6 resets, 1420 checks, 0 errors |
| `+SC=1 +N=6 +SEED=3` | release orders: 6 resets, 1369 checks, 0 errors | release orders: 6 resets, 1369 checks, 0 errors |
| `+SC=1 +N=6 +SEED=4 +CLK=1` | release orders: 6 resets, 1954 checks, 0 errors | release orders: 6 resets, 1954 checks, 0 errors |
| `+SC=1 +N=6 +SEED=5 +CLK=1` | release orders: 6 resets, 1979 checks, 0 errors | release orders: 6 resets, 1979 checks, 0 errors |
| `+SC=1 +N=6 +SEED=6 +CLK=3` | release orders: 6 resets, 2147 checks, 0 errors | release orders: 6 resets, 2147 checks, 0 errors |
| `+SC=2 +W=0` | APB reset alone: finished, 221 checks, 9 errors | APB reset alone: finished, 221 checks, 9 errors |
| `+SC=2 +W=1` | AXI reset alone: finished, 421 checks, 12 errors | AXI reset alone: finished, 421 checks, 12 errors |
| `+SC=2 +W=2 +SHORT` | W2 HANG or time limit at 300000000, iteration 1, errors 9 | W2 HANG or time limit at 300000000, iteration 1, errors 9 |
| `+SC=2 +W=3` | no domain (control) reset alone: finished, 221 checks, 0 errors | no domain (control) reset alone: finished, 221 checks, 0 errors |
| `+SC=3 +N=40` | late serial reset: 40 frames, no RX word 2, wrong RX words 32, only aligned words 6, IO1 enabled inside the frame 40; next frame: 1456 checks, 0 errors | late serial reset: 40 frames, no RX word 40, wrong RX words 0, only aligned words 0, IO1 enabled inside the frame 0; next frame: 1160 checks, 0 errors |
| `+SC=4 +N=40` | reset inside a frame: 40 frames, RX words from the cut frame 0; next frame: 1200 checks, 0 errors | reset inside a frame: 40 frames, RX words from the cut frame 0; next frame: 1200 checks, 0 errors |
| `+SC=5 +N=30 +TS=20` | CTRL write(s) then start, Tapb 10.0 Tser 20.0: 30 starts, done 30, flushed with fl_err 0, other 0 | CTRL write(s) then start, Tapb 10.0 Tser 20.0: 30 starts, done 30, flushed with fl_err 0, other 0 |
| `+SC=5 +N=30 +TS=40` | CTRL write(s) then start, Tapb 10.0 Tser 40.0: 30 starts, done 5, flushed with fl_err 25, other 0 | CTRL write(s) then start, Tapb 10.0 Tser 40.0: 30 starts, done 30, flushed with fl_err 0, other 0 |
| `+SC=5 +N=30 +TS=80 +ONE` | CTRL write(s) then start, Tapb 10.0 Tser 80.0: 30 starts, done 30, flushed with fl_err 0, other 0 | CTRL write(s) then start, Tapb 10.0 Tser 80.0: 30 starts, done 30, flushed with fl_err 0, other 0 |
| `+SC=5 +N=30 +TS=80` | CTRL write(s) then start, Tapb 10.0 Tser 80.0: 30 starts, done 0, flushed with fl_err 30, other 0 | CTRL write(s) then start, Tapb 10.0 Tser 80.0: 30 starts, done 30, flushed with fl_err 0, other 0 |
| `+SC=6 +N=60` | start before the serial release: 60 starts, done 0, flushed with fl_err 60, other 0 | start before the serial release: 60 starts, done 60, flushed with fl_err 0, other 0 |
| `+SC=7 +N=30` | first XIP read 4 to 30 AXI cycles after the AXI release: 30 reads, OKAY 22, SLVERR 8; second read SLVERR 0 | first XIP read 4 to 30 AXI cycles after the AXI release: 30 reads, OKAY 22, SLVERR 8; second read SLVERR 0 |

Results are from `sim/run_rdc_sim.sh` with Icarus Verilog. Expected values come from the bench, not from the RTL. "HANG or time limit" is the expected failure of a single-domain reset.

## 7. Groups by root cause

The user approved all seven proposals in chat on 2026-12-24. The file `vlsit_rdc_2026-12-23.md` has the same findings as F-01 to F-07 with the same decisions.

| ID | Severity | Title | Evidence | Proposed verdict | Engineer Confirmation | Engineer | Date | Resolution |
|---|---|---|---|---|---|---|---|---|
| G-01 | Medium | Target can start inside an external frame when the serial reset is released late | m_qspi.sv:975, m_qspi_reset_sync.sv:62, m_qspi_target_engine.sv:194 | fix RTL | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-24 | BUG-051: enable and framing flops use the target reset; branch `fix/bug-051-052` |
| G-02 | Medium | A command can overtake the CTRL value it depends on and is flushed | m_qspi.sv:610, m_qspi_arbiter.sv:69, m_qspi_cdc.sv:77 | fix RTL | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-24 | BUG-052: a command waits for the acknowledge of the newest CTRL value; branch `fix/bug-051-052` |
| G-03 | Low | First XIP read right after the AXI release can use the reset profile | m_qspi.sv:571, m_qspi.sv:584, m_qspi_axi_xip.sv:208 | waive | Waive | Nguyen Quan (user, in chat) | 2026-12-24 | accepted with the software rule of specification v0.14 sections 7.3 and 11.2 (XIP settling time) |
| G-04 | Medium | Nothing keeps CS rising away from the last target SCLK edge | m_qspi_target_engine.sv:159, m_qspi_target_engine.sv:179, m_qspi.sdc:82 | fix SDC | Fix SDC | Nguyen Quan (user, in chat) | 2026-12-24 | `set_min_delay` in `constraints/m_qspi.sdc`; half an SCLK period before CS rising in specification v0.14 section 6.6 |
| G-05 | Low | The SDC does not describe the reset paths | m_qspi_reset_sync.sv:39, m_qspi_reset_sync.sv:60, m_qspi.sdc:73 | fix SDC | Fix SDC | Nguyen Quan (user, in chat) | 2026-12-24 | two reset false paths in `constraints/m_qspi.sdc`, with the G-01 fix in place |
| G-06 | Low | Resetting one domain alone breaks the mailboxes and FIFOs | m_qspi_mailbox.sv:47, m_qspi_async_fifo.sv:70, m_qspi_reset_sync.sv:62 | waive | Waive | Nguyen Quan (user, in chat) | 2026-12-24 | accepted; specification v0.14 section 7.3 requires a common reset overlap |
| G-07 | Low | FIFO storage and read registers have no reset | m_qspi_fifo_mem.sv:43, m_qspi_fifo_mem.sv:67 | not RDC | Waive | Nguyen Quan (user, in chat) | 2026-12-24 | approved as no action: by design |

### 7.1 G-01 - Target can start inside an external frame when the serial reset is released late

- Crossings: R-17, R-18, R-19
- Root cause: The target reset needs both `i_rst_n_apb` and `i_rst_n_serial`, but the target enable flop is reset only by the APB reset. Spec 7.3 allows different release times, so software can enable the target while the target is still in reset. The external controller may already be sending a frame when the reset is released.
- Evidence: m_qspi.sv:975, m_qspi_reset_sync.sv:62, m_qspi_target_engine.sv:194. Simulation, scenario 3: late serial reset: 40 frames, no RX word 2, wrong RX words 32, only aligned words 6, IO1 enabled inside the frame 40; next frame: 1456 checks, 0 errors. In 40 of 40 frames IO1 was switched on in the middle of the frame, and 32 frames stored wrong words. Reset assertion inside a frame with all resets together (scenario 4) is safe.
- Verdict: `fix RTL`
- Mechanism of the crossing: `async_assert_sync_deassert`
- Risk if accepted: Wrong words enter the RX FIFO and IO1 starts to drive in the middle of a frame. In silicon the frame flops can also go metastable, because their enable is 1 when they leave reset next to an SCLK edge.
- Condition that invalidates the verdict: The SoC guarantees that `i_rst_n_serial` is released before software enables the target.
- Change: Reset the target enable and framing flops with the target reset. It is released on `i_clk_apb`, the clock of these flops, so no new crossing is made. The enable then becomes 1 only after the release and while the synchronised CS is inactive.
- Reason: The enable is 0 at the target release, so no target flop changes at that time and a running frame is ignored. Candidate in a private copy: late serial reset: 40 frames, no RX word 40, wrong RX words 0, only aligned words 0, IO1 enabled inside the frame 0; next frame: 1160 checks, 0 errors.
- Owner: digital design lead (to be confirmed)

```systemverilog
always_ff @(posedge i_clk_apb, negedge w_rst_n_target) begin : p_ff_tgt_frame_cfg
  if (!w_rst_n_target) begin
```

### 7.2 G-02 - A command can overtake the CTRL value it depends on and is flushed

- Crossings: R-04
- Root cause: CTRL and commands use two independent mailboxes. After reset the CTRL mailbox first sends the reset value (`en = 0`). While the serial domain is in reset this message stays open, so the later `en = 1` waits for a full round trip and the command arrives first. The arbiter sees a disabled controller and flushes the command.
- Evidence: m_qspi.sv:610, m_qspi_arbiter.sv:69, m_qspi_cdc.sv:77. Simulation, scenario 6 (start before the serial release): start before the serial release: 60 starts, done 0, flushed with fl_err 60, other 0. The same race exists without any reset when CTRL is written twice and the serial clock is slow (scenario 5): CTRL write(s) then start, Tapb 10.0 Tser 40.0: 30 starts, done 5, flushed with fl_err 25, other 0; CTRL write(s) then start, Tapb 10.0 Tser 80.0: 30 starts, done 0, flushed with fl_err 30, other 0. At a serial period of twice the APB period no start was lost, and one CTRL write before the start is safe.
- Verdict: `fix RTL`
- Mechanism of the crossing: `none`
- Risk if accepted: A legal command is dropped. Software sees `fl_err` and no `done`; it can repeat the command.
- Condition that invalidates the verdict: Software waits until all resets are released and until the CTRL value has reached the serial domain before it starts a command.
- Change: Hold the command in APB until the CTRL mailbox is idle, that is until the serial domain has acknowledged the newest CTRL value. Two gates in APB, no new crossing.
- Reason: The command leaves APB only after the serial domain holds the newest `{cpol, en, role}`. Candidate in a private copy: start before the release start before the serial release: 60 starts, done 60, flushed with fl_err 0, other 0; scenario 5 at 40 ns 30 starts, done 30, flushed with fl_err 0, other 0, at 80 ns 30 starts, done 30, flushed with fl_err 0, other 0.
- Owner: digital design lead (to be confirmed)

```systemverilog
assign w_ctrl_mbx_idle      = w_ctrl_mbx_ready & ~w_ctrl_mbx_valid;
// command mailbox: valid = w_ind_cmd_valid_apb & w_ctrl_mbx_idle
assign w_ind_cmd_ready_apb = w_ind_mbx_ready_apb & w_ctrl_mbx_idle;
```

### 7.3 G-03 - First XIP read right after the AXI release can use the reset profile

- Crossings: R-01
- Root cause: The profile mailbox also sends its reset value first. When AXI leaves reset later than APB, the programmed profile arrives one round trip after the release.
- Evidence: m_qspi.sv:571, m_qspi.sv:584, m_qspi_axi_xip.sv:208. Simulation, scenario 7: first XIP read 4 to 30 AXI cycles after the AXI release: 30 reads, OKAY 22, SLVERR 8; second read SLVERR 0.
- Verdict: `waive`
- Mechanism of the crossing: `none`
- Risk if accepted: An AXI read in this window gets SLVERR. No flash command is issued and no wrong data is returned.
- Condition that invalidates the verdict: An AXI manager reads the XIP window without waiting for software, for example a processor that boots from XIP.
- Change: No RTL change proposed. Add to spec 7.3: software starts XIP reads only after all resets are released and the profile has settled (one mailbox round trip between APB and AXI).
- Reason: The access is rejected safely and the rule is easy to keep, because software has to program the profile first.
- Owner: digital design lead (to be confirmed)

### 7.4 G-04 - Nothing keeps CS rising away from the last target SCLK edge

- Crossings: R-21
- Root cause: CS rising clears the frame flops asynchronously. The FIFO pointer, the storage, the acknowledge toggle and the partial flag take their inputs from these flops, and from CS directly, at the last SCLK edge. Spec 6.6 gives no minimum time from the last SCLK edge to CS rising, and the SDC removes the hold check from CS to the target clocks.
- Evidence: m_qspi_target_engine.sv:159, m_qspi_target_engine.sv:179, m_qspi.sdc:82. Structural: read from the RTL, the netlist and the SDC. Not simulated, because the zero-delay RTL has no hold time.
- Verdict: `fix SDC`
- Mechanism of the crossing: `none`
- Risk if accepted: If CS rises too early, or the CS path is faster than the SCLK tree, the last word can be lost or the RX pointer can go metastable.
- Condition that invalidates the verdict: The external controller guarantees the hold time and layout STA checks it in another way.
- Change: Spec 6.6: add the row "last SCLK edge to CS rising: at least half an SCLK period". SDC: replace lines 82 and 83 by a minimum-delay check with that margin.
- Reason: Usual SPI controllers already keep half a period. With the rule in the spec, the check proves that the difference between the CS path and the SCLK tree stays inside the margin. STA tools often do not time through the asynchronous clear pin by default; the integrator enables that arc or adds the clear-to-output delay to the margin. The command was not run in an STA tool.
- Owner: digital design lead (to be confirmed)
- SDC command:

```tcl
set_min_delay [expr {-$QSPI_PER(TGT)}] -from [get_clocks CLK_TGT_CS] -to [get_clocks {CLK_TGT_SAMPLE_R CLK_TGT_SAMPLE_F CLK_TGT_SHIFT_R CLK_TGT_SHIFT_F}]
```

### 7.5 G-05 - The SDC does not describe the reset paths

- Crossings: R-17, R-18, R-19
- Root cause: No command names a reset. The raw reset pins are unconstrained. The target reset is launched by `CLK_APB` and falls under the general APB-to-target bound of half an SCLK period, which is a recovery requirement the design does not need.
- Evidence: m_qspi_reset_sync.sv:39, m_qspi_reset_sync.sv:60, m_qspi.sdc:73. The SDC pass found 0 reset references; the cross-check lists every reset as unconstrained.
- Verdict: `fix SDC`
- Mechanism of the crossing: `async_assert_sync_deassert`
- Risk if accepted: Unconstrained-path reports hide real gaps, and the tool spends effort on a target reset tree that has no timing requirement.
- Condition that invalidates the verdict: The second command is valid only after G-01 is fixed, because it relies on `reg_tgt_en_apb` being 0 at the target release.
- Change: Add two false paths: from the raw reset pins, which drive only the asynchronous pins of the reset synchronisers, and through the target reset to the target clocks. Recovery and removal inside APB, AXI and SERIAL stay timed.
- Reason: The synchronisers absorb the raw release. The target flops hold their value at the release because the enable is 0. The commands were not run in an STA tool.
- Owner: digital design lead (to be confirmed)
- SDC command:

```tcl
set_false_path -from [get_ports {i_rst_n_apb i_rst_n_axi i_rst_n_serial}]
set_false_path -through [get_pins u_rst_sync/u_dont_touch_scan_rst_target/Z] -to $QSPI_DOM(TGT)
```

### 7.6 G-06 - Resetting one domain alone breaks the mailboxes and FIFOs

- Crossings: R-02, R-03, R-05 to R-16
- Root cause: Toggles and pointers have one half in each domain. A reset of one domain clears only its half.
- Evidence: m_qspi_mailbox.sv:47, m_qspi_async_fifo.sv:70, m_qspi_reset_sync.sv:62. Simulation, scenario 2, one domain reset while idle: APB reset alone: finished, 221 checks, 9 errors; AXI reset alone: finished, 421 checks, 12 errors; SERIAL alone: 9 errors, then the test does not finish. The control run without a reset has 0 errors. Scenario 1, all resets asserted with a random skew up to 40 ns and released in all six orders: 36 resets, 10273 checks, 0 errors.
- Verdict: `waive`
- Mechanism of the crossing: `crossing_flop`
- Risk if accepted: Wrong data, lost commands or a blocked controller until the next full reset.
- Condition that invalidates the verdict: The SoC can assert one of the three resets alone, or the three assertions do not overlap.
- Change: No RTL change proposed: the reset-together rule of spec 7.3 (BUG-016) covers it. Make the rule testable by adding: all three resets are LOW at the same time for at least one minimum reset pulse of the cell library.
- Reason: With a common overlap every toggle and pointer is 0 in both domains, and scenario 1 shows that the release order then does not matter.
- Owner: digital design lead (to be confirmed)

### 7.7 G-07 - FIFO storage and read registers have no reset

- Crossings: R-22, R-23
- Root cause: 820 data bits have no reset by design (spec section 10, "Reset pointers only").
- Evidence: m_qspi_fifo_mem.sv:43, m_qspi_fifo_mem.sv:67. Netlist: these bits are only FIFO storage and FIFO read data. They reach reset flops only together with a FIFO flag from reset pointers.
- Verdict: `not RDC`
- Mechanism of the crossing: `crossing_flop`
- Risk if accepted: None in function. Gate-level simulation shows X in unused entries.
- Condition that invalidates the verdict: A user reads the FIFO data without its empty flag.
- Change: None.
- Reason: The data is used only after a write, so its value after reset has no effect.
- Owner: digital design lead (to be confirmed)

## 8. SDC gaps

| Gap | What is missing | Where it should be added | Effect on the review |
|---|---|---|---|
| Raw reset pins | false path to the reset synchronisers | after m_qspi.sdc:76 | G-05 |
| Target reset release | exception for the quiet release | after m_qspi.sdc:76, only with the G-01 fix | G-05 |
| CS rising after the last SCLK edge | minimum-delay check instead of the hold false path | m_qspi.sdc:82 | G-04 |
| `-datapath_only` | not every STA tool accepts this option of `set_max_delay` | m_qspi.sdc:73 | open point; to be tried in the sign-off tool |

## 9. Open questions and limits

- Not run: commercial RDC tool, STA of recovery and removal, gate-level simulation. The SERIAL reset drives 1124 flops in this configuration and has to meet recovery in one 1.67 ns cycle at 600 MHz; only layout STA can prove it.
- Not proven by simulation: metastability of G-01 and G-04. RTL simulation shows only the functional effect.
- During the review the candidate changes of G-01 and G-02 were run only in the reset bench. The final changes passed the full checks; see BUG-051 and BUG-052 in `verification/sim/docs/bug_report.md`.
- Follow-up of G-02: XIP reads have the same ordering between CTRL and the read when the serial clock is slow, also without a reset. The effect is one SLVERR, as in G-03. Holding the profile until CTRL has arrived was tried and does not help, because the AXI side then rejects the read. The settling rule of specification v0.14 section 11.2 covers it.
- The six release orders were tested with default parameters and three clock sets.
- Two runs at the 600 MHz clock set print one checker line at 2 ns, before the first reset. It is a start-up X of the bench and not a design error.
- Depth: all 7 groups were traced to the RTL; no finding is aggregated or left out.
- Audit sample: G-01 judged `tp` by the same reviewer (evidence re-read)
- The audit found 0 false positives and 0 false negatives in the sample. It is a self-check, not an independent review.
