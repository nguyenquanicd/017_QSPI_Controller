# Specification and RTL review — QSPI Controller and Target IP / Đánh giá đặc tả và RTL — QSPI Controller and Target IP

| Field / Trường | Value / Giá trị |
|---|---|
| IP | `m_qspi` (017_QSPI_Controller) |
| Specification reviewed | `spec/VLSIT_QSPI_CONTROLLER_HDS.md` |
| Revision and date | v0.2 Draft, 2026-11-05; repository commit `34c1201` |
| RTL reviewed | `rtl/` (21 files) plus `000_Common` and `001_AsyncGrayFIFO` dependencies |
| Reviewer | Claude (AI reviewer) |
| Review date | 2026-12-22 |
| Verdict / Kết luận | Not ready (weighted 1.78; see section 2) |
| Detailed report | `vlsit_spec_2026-12-22.md`: 25 review items RI-01..RI-25, 30 potential bugs PB-01..PB-30 with fixes |

Precedence of the review method: the skill `rule.md` overrides `SKILL.md`, which overrides its
`reference/` files. Labels: `FACT` = read in the specification or code, or reproduced in simulation;
`INFERENCE` = reviewer's reasoning.

> **Status 2026-12-25.** This report describes specification v0.2 and its RTL; the verdict "Not ready" and the scores
> are from before the fixes. The register of `vlsit_spec_2026-12-22.md` is the one to maintain; the decisions in
> section 1.2 are copied from it unchanged. Since those decisions: code coverage (specification v0.15, section 15.3) and
> the reset-domain review (section 15.4), which F-001 lists as open, are done; formal proofs and gate-level simulation
> are not. The test evidence that F-029 waits for exists; the specification stays `Draft` until the engineer changes it.
>
> **Trạng thái 2026-12-25.** Báo cáo này mô tả đặc tả v0.2 và RTL tương ứng; kết luận "Not ready" và điểm số là trước
> khi sửa. Sổ trong `vlsit_spec_2026-12-22.md` là bản cần duy trì; các quyết định ở mục 1.2 được chép nguyên từ đó. Sau
> các quyết định đó: code coverage (đặc tả v0.15, mục 15.3) và review reset domain (mục 15.4), mà F-001 ghi là còn mở,
> đã xong; formal proof và mô phỏng gate-level thì chưa. Bằng chứng kiểm thử mà F-029 chờ đã có; đặc tả giữ trạng thái
> `Draft` cho đến khi kỹ sư thay đổi.

## 1. Executive summary / Tóm tắt điều hành

**EN.** The IP is a Quad-SPI controller (1-1-1 to QPI 4-4-4) with an AXI4 read-only XIP port, an APB4
CSR and FIFO path for indirect flash commands, and a Standard SPI target role that shares the pads.
The specification is detailed on architecture, CDC intent and decisions, and the RTL matches the
top-level port list (63/63) and parameter defaults, passes Verilator lint without errors and
elaborates in slang. The behaviour, however, is not ready: five Critical RTL defects corrupt flash
writes in the default mode 0, deadlock the controller after any erase or write-enable command,
replay a stale command when the configuration is invalid, hide TX underflow, and send target TX data
shifted by one word. No verification environment exists, so none of the 21 requirements is proven.
The specification itself contradicts itself on word length, XIP rejection granularity, role-change
enforcement and reset policy, and leaves performance, DFT and SDC undefined. Verdict: Not ready. The
three actions that matter most are: fix PB-01..PB-05 and re-simulate; build the planned verification
environment; resolve F-005..F-008 in the specification.

**VI.** IP là bộ điều khiển Quad-SPI (1-1-1 đến QPI 4-4-4) có cổng AXI4 XIP chỉ đọc, đường APB4 CSR và
FIFO cho lệnh flash indirect, và role Standard SPI target dùng chung pad. Spec mô tả kỹ kiến trúc, ý đồ
CDC và các quyết định; RTL khớp danh sách port top (63/63) và giá trị mặc định của tham số, Verilator
lint không có lỗi và slang elaborate thành công. Tuy vậy hành vi chưa đạt: năm lỗi RTL mức Critical
làm hỏng dữ liệu ghi flash ở mode 0 mặc định, treo controller sau mọi lệnh erase hoặc WREN, phát lại
lệnh cũ khi cấu hình sai, che giấu TX underflow và gửi dữ liệu target TX lệch một word. Không có môi
trường verification nên chưa requirement nào được chứng minh. Bản thân spec còn mâu thuẫn về word
length, cách từ chối XIP, cơ chế đổi role và chính sách reset, và chưa định nghĩa performance, DFT,
SDC. Kết luận: Not ready. Ba việc cần làm trước: sửa PB-01..PB-05 và mô phỏng lại; xây môi trường
verification theo kế hoạch; giải quyết F-005..F-008 trong spec.

### 1.1 Top findings / Phát hiện quan trọng nhất

| Rank | Severity | Area | Finding (EN) | Phát hiện (VI) | Reference |
|---|---|---|---|---|---|
| 1 | Blocker | functions | PB-02: erase/WREN (byte_count 0) never completes and deadlocks the arbiter | PB-02: lệnh erase/WREN không bao giờ hoàn tất và làm treo arbiter | `m_qspi_controller_engine.sv:693` |
| 2 | Blocker | functions | PB-03/PB-04: mode-0 writes corrupted and TX underflow hidden | PB-03/PB-04: ghi ở mode 0 bị sai dữ liệu và TX underflow bị che | `m_qspi_controller_engine.sv:436`, `:613` |
| 3 | Blocker | functions | PB-05: target TX tail words shifted by one (show-ahead AFIFO) | PB-05: word target TX từ FIFO bị lệch một vị trí | `m_qspi_target_engine.sv:207` |
| 4 | Blocker | verification | F-001: no testbench, no test, no log | F-001: không có testbench, test hay log | section 15 |
| 5 | Blocker | functions | PB-01: invalid command replays the previous command on the pins | PB-01: lệnh sai cấu hình vẫn phát lại lệnh trước ra chân | `m_qspi_controller_engine.sv:189` |

### 1.2 Findings register / Sổ xác nhận phát hiện

**EN.** One row per finding of this report (rule R-027). The potential bugs PB-01..PB-30 have their
own rows in the register of `vlsit_spec_2026-12-22.md`. The reviewer fills the first five columns and
writes `Pending`; the engineer replaces it with `Update specification`, `Fix RTL`, `Waive` or
`Need more info` and fills Engineer, Date and Resolution.

**VI.** Mỗi phát hiện của báo cáo này một dòng. Các bug tiềm ẩn PB-01..PB-30 có dòng riêng trong sổ
của `vlsit_spec_2026-12-22.md`. Người review điền năm cột đầu và ghi `Pending`; kỹ sư thay bằng quyết
định của mình và điền Engineer, Date và Resolution.

| ID | Severity | Title | Evidence | Proposed verdict | Engineer Confirmation | Engineer | Date | Resolution |
|---|---|---|---|---|---|---|---|---|
| F-001 | Blocker | No verification source set or test evidence | section 15, section 19 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | accepted as resolved: TEST-001..TEST-016 run in five configurations, 117 of 117 runs pass, all coverage bins hit; log `verification/sim/req_2026-12-23/summary.txt`; spec v0.12 section 15. Formal proofs, code coverage, gate-level simulation and RDC review are still open |
| F-002 | Major | `filelist.f` misses 10 dependencies | `rtl/filelist.f`; section 14.3 | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-23 | BUG-042 |
| F-003 | Major | Quoted lint and verification evidence absent | section 14.3 line 595 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.9 section 14.3, README and syn/SYN_REPORT_2026-12-23.md quote reproducible results; verification evidence is tracked by F-001 |
| F-004 | Major | Normative references point to missing files | section 2.1 lines 110-116 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 2.1: sources cited by document ID and clause, no path outside the repository; research/reference/README.md and archive/README.md corrected |
| F-005 | Major | REQ-ARCH-002 enforcement and "idle" undefined | section 3 line 164; section 11.2 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 5.5, REQ-ARCH-002: idle, veto and flush defined as in the RTL (BUG-007, BUG-008) |
| F-006 | Major | Word length 4-32 versus byte-counted transfers | section 3 line 157; section 9 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 3 REQ-MODE-007, 9 and 10.2 OP-004: byte-counted and word-counted transfers separated (BUG-010) |
| F-007 | Major | XIP rejection per beat versus per burst | section 5.3 line 210; section 3 line 167 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 5.3, 6.3, 10 and 12: decision once per burst, every beat SLVERR, no flash command |
| F-008 | Major | In-flight and partial reset policy undefined | section 7.3 lines 376-377 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 7.3: in-flight work dropped without response, requesters reset together |
| F-009 | Major | No performance target; one command per burst | section 13; DEC-005 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 13: XIP latency and bandwidth measured in simulation at 600 MHz; 600 MHz is the clock target. Bandwidth target and prefetch are deferred to the product owner (DEC-005, DEC-021) |
| F-010 | Major | No DFT plan for generated target clocks | section 16 | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-23 | BUG-043 |
| F-011 | Major | No SDC for generated clocks, latches and CDC | section 17.1 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 17.1: clocks and exceptions EXC-001..006 as in constraints/m_qspi.sdc; pad budgets stay with the integrator |
| F-012 | Minor | Event sources of done and errors undefined | section 6.5 line 347 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 6.5: sources of the four raw causes per role |
| F-013 | Minor | Timing parameters without unit or reference | section 6.2 line 300 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 6.6: chip-select times with unit, edge and formula, measured in all four modes |
| F-014 | Minor | Traceability and hierarchy tables wrong | section 19 lines 744-745; section 14.2 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 6.4, 10.5, 14.2 and 19: names taken from the RTL and checked by script |
| F-015 | Minor | Interrupt formula omits injection | section 6.5 line 347 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.11 section 6.5: injection sets the raw cause, so the formula needs no separate term (BUG-046) |
| F-016 | Minor | WF-007 contradicts its caption and the RTL | section 10.3 line 452 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec/figures/waveforms/qspi_wf_007 (JSON, SVG) redrawn from a simulated frame |
| F-017 | Minor | STD_CTRL "to be confirmed" contradicts 6.3 | section 10.1 line 420 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 10.1: refers to ERR-004 |
| F-018 | Observation | CSR reset value stated in the port table | section 6.2 line 294 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 6.2: reset values removed, the workbook is the source |
| F-019 | Minor | Latch allowance narrower than the RTL use | section 14.1 line 570 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 14.1: no latch allowed; the RTL has none since BUG-036 (TC_NO_LATCH) |
| F-020 | Minor | Security and access policy open | section 18 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 18: IP behavior, SoC duties and impact stated; the access policy itself is deferred to the SoC integrator (DEC-007) |
| F-021 | Minor | No ID/version register; busy undefined | section 11; section 3 line 158 | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-23 | BUG-044 |
| F-022 | Observation | Review folder holds a report on other RTL | `review/rtl_ip_report.md` line 1 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | moved to archive/rtl_ip_report.md with a note in archive/README.md |
| F-023 | Observation | ARLOCK answered with SLVERR | section 2.3 line 144 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | SLVERR kept as an intended deviation, spec v0.9 section 2.3 |
| F-024 | Major | Shared AFIFO semantics changed without QSPI regression | section 10.5 | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-23 | BUG-037: FIFO pinned in rtl/filelist.f, TC_AFIFO_PIN and TC_AFIFO_CONTRACT, spec 10.5 (branch fix/bug-037) |
| F-025 | Observation | No area or power figure | section 13 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | area and leakage estimate, spec v0.9 section 13; dynamic power needs a workload |
| F-026 | Minor | Parameter ranges still "proposed" | section 8 lines 387-395 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | ranges final in spec v0.9 section 8, TC_TOP_PARAM |
| F-027 | Observation | Feature gap against commercial XIP controllers | section 1.4; section 13 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 1.4: gaps and their impact listed; the market position is deferred to the product owner (DEC-021) |
| F-028 | Minor | Open-tool synthesis blocked by a simulation model | section 14.3 | fix | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-23 | BUG-042: VLSIT_SYNTHESIS stated in the filelist and spec v0.9 section 14.3 |
| F-029 | Observation | Draft with three unresolved decisions | section 20 | fix | Update specification | Nguyen Quan (user, in chat) | 2026-12-23 | spec v0.10 section 20: DEC-002..DEC-006 closed, DEC-007 and DEC-021 deferred with owner and impact; no TBD left. The document stays Draft until phase 4 evidence exists (F-001) |

## 2. Scorecard / Bảng điểm

| Area | Weight | Score | Justification |
|---|---:|---:|---|
| application_fit | 1.0 | 3 | QSPI XIP and indirect flash path fit a post-ROM SoC; DEC-005..007 open and status Draft (F-029). |
| features | 1.0 | 3 | Feature set coherent, but controller 4-32-bit words specified yet not implemented and contradictory (F-006, PB-09). |
| functions | 1.5 | 1 | Five Critical RTL defects: invalid command replay, command-only deadlock, CPHA=0 write corruption, undetected underflow, target TX off-by-one. |
| interfaces | 1.5 | 2 | AXI write and R stability pass; per-beat/burst contradiction (F-007), XIP sets done (PB-12), queued requests hang (PB-06). |
| clock_reset_cdc | 1.5 | 2 | Incoherent XIP config CDC (PB-14), partial reset breaks CDC (PB-15), target events need SCLK (PB-16), reset policy undefined (F-008). |
| parameters | 1.0 | 3 | Defaults match; ranges proposed and unchecked at elaboration (F-026, PB-28). |
| data_representation | 0.5 | 3 | Lane mapping and little-endian packing correct; word packing and target byte order undefined (F-006, PB-30). |
| asic_feasibility | 1.5 | 2 | Lint clean of errors, slang elaborates; clock muxes and latches on external SCLK; synthesis not demonstrated (F-028). |
| sdc_timing | 1.5 | 1 | No SDC delivered for generated clocks, latches and CDC (F-011). |
| area_power | 1.0 | 1 | No area or power number; only a structural proxy (F-025). |
| performance | 1.5 | 1 | No numeric target (DEC-005); one command per burst without prefetch (F-009). |
| software_ease | 1.0 | 2 | Workable CSR model, but role rule unenforced (F-005), wrong error classes (PB-13), no ID register (F-021). |
| dft | 1.0 | 1 | DFT entirely TBD; generated target clocks lack test-mode control (F-010). |
| security_ras | 1.0 | 2 | No access policy; PPROT/ARPROT ignored; no parity (F-020). |
| verification_quality | 1.5 | 1 | Verification set absent; no executed test for any requirement (F-001, F-003). |
| documentation | 0.5 | 2 | Broken references, wrong traceability rows, contradictory waveform and text (F-004, F-014, F-016, F-017). |
| integration_effort | 1.0 | 2 | Incomplete filelist and drifted shared AFIFO dependency (F-002, F-024). |
| market_position | 1.0 | 2 | SDR Quad without prefetch, DDR or DMA trails DWC_ssi, Cadence xSPI and Arasan QSPI (F-027). |
| **Weighted** | **20.5** | **1.78** | **Script verdict: Conditional** |

**EN.** The weighted score is 1.78 out of 5. `vlsit_scorecard.py` prints `Conditional` because it
applies the Blocker cap after the threshold; the reviewer's verdict is **Not ready** because Blocker
RTL defects are open and no verification evidence exists. The lowest scores are functions (five
Critical RTL defects reproduced or read directly) and verification quality (no test at all);
performance, SDC, DFT and area score 1 because the specification leaves them TBD.

**VI.** Điểm có trọng số là 1.78/5. Script `vlsit_scorecard.py` in ra `Conditional` vì áp quy tắc Blocker
sau ngưỡng điểm; kết luận của người review là **Not ready** vì còn lỗi RTL mức Blocker và chưa có bằng
chứng verification. Điểm thấp nhất là functions (năm lỗi Critical đã tái hiện hoặc đọc trực tiếp từ
code) và verification quality (không có test nào); performance, SDC, DFT và area đạt 1 vì spec còn để
TBD.

## 3. Application fit / Phù hợp ứng dụng

**EN.** FACT: section 1.4 places QSPI after the Boot ROM for flash update and optional XIP across
several NOR families, with firmware owning vendor-specific sequences. The flash-agnostic indirect
path and per-transaction lane format fit that goal well. The open decisions DEC-005 (performance),
DEC-006 (interrupt/DMA) and DEC-007 (platform) leave the deployment unquantified.

**VI.** FACT: mục 1.4 đặt QSPI sau Boot ROM để cập nhật flash và XIP tùy chọn cho nhiều dòng NOR, firmware
tự lo chuỗi lệnh riêng của từng hãng. Đường indirect không phụ thuộc flash và format lane theo từng
giao dịch phù hợp mục tiêu này. Các quyết định còn mở DEC-005, DEC-006, DEC-007 khiến việc triển khai
chưa được định lượng.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-029 | Observation | section 20 DEC-005..DEC-007 | FACT: status Draft with three unresolved decisions that block performance, DFT and SDC work | FACT: spec ở trạng thái Draft với ba quyết định chưa chốt, chặn việc performance, DFT và SDC | Close or defer each decision with its impact |

## 4. Features / Tính năng

**EN.** FACT: FEAT-001..FEAT-008 each map to requirements. All features exist in the RTL except
controller word lengths other than 8 bits (PB-09), and the specification is contradictory about them.

**VI.** FACT: FEAT-001..FEAT-008 đều gắn với requirement. Mọi tính năng đều có trong RTL, trừ word length
controller khác 8 bit (PB-09), và spec tự mâu thuẫn về điểm này.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-006 | Major | section 3 line 157; section 9 lines 408-410 | FACT: REQ-MODE-007 requires 4-32-bit controller words while section 9 and OP-004 say transfers are byte-counted; FIFO packing undefined | FACT: REQ-MODE-007 yêu cầu word 4-32 bit cho controller trong khi mục 9 và OP-004 nói đếm theo byte; cách đóng gói FIFO chưa định nghĩa | Restrict to 8 bits or define word count and packing |

## 5. Functions and cycle behaviour / Chức năng và hành vi theo chu kỳ

**EN.** FACT: the RTL controller engine has five reproduced defects in its core flows: PB-01 invalid
command replay, PB-02 command-only deadlock, PB-03 duplicated first bit in modes 0/2, PB-04 hidden TX
underflow, and on the target side PB-05 off-by-one tail data. Further High items are PB-08 (CPHA=1
data change on the sample edge), PB-10 and PB-11 (abort behaviour) and PB-17/PB-18 (false target
errors). The specification contributes undefined event sources and an internal contradiction.

**VI.** FACT: controller engine có năm lỗi đã tái hiện trong luồng chính: PB-01 phát lại lệnh sai, PB-02
treo khi lệnh không có data, PB-03 bit đầu bị lặp ở mode 0/2, PB-04 che TX underflow, và phía target
PB-05 dữ liệu tail lệch một word. Các lỗi High khác: PB-08 (đổi data đúng cạnh sample khi CPHA=1),
PB-10 và PB-11 (cách abort), PB-17/PB-18 (báo lỗi target sai). Spec góp phần ở chỗ chưa định nghĩa
nguồn event và có mâu thuẫn nội bộ.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-012 | Minor | section 6.5 line 347; ERR-003 | FACT: which events set done, tx_err, rx_err and fl_err (indirect, XIP, target) is never listed | FACT: spec không liệt kê event nào set done, tx_err, rx_err, fl_err (indirect, XIP, target) | Add an event-source table |
| F-017 | Minor | section 10.1 line 420 | FACT: STD_CTRL says FIFO error behaviour "remains to be confirmed" although 6.3, OP-004 and ERR-004 define it | FACT: STD_CTRL ghi hành vi lỗi FIFO "còn chờ xác nhận" dù 6.3, OP-004 và ERR-004 đã định nghĩa | Delete the open remark |

## 6. Interfaces and protocol / Giao diện và giao thức

**EN.** FACT: AXI4 write path, R-channel stability, RLAST/RID, reset values of VALID outputs and the
APB4 decode and PSLVERR rules match AMBA AXI (IHI 0022H.c Part A chapters A3) and APB4 behaviour.
Gaps: a queued request hangs after a role or enable change (PB-06), XIP completion sets `done`
(PB-12), XIP is not blocked by target CS (PB-24), and the specification contradicts itself on
rejection granularity.

**VI.** FACT: đường ghi AXI4, độ ổn định kênh R, RLAST/RID, giá trị reset của VALID, giải mã APB4 và
PSLVERR đều khớp AMBA. Thiếu sót: request đang chờ bị treo khi đổi role hoặc enable (PB-06), XIP hoàn
tất lại set `done` (PB-12), XIP không bị chặn khi target CS active (PB-24), và spec tự mâu thuẫn về
mức từ chối.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-007 | Major | section 5.3 line 210; section 3 line 167 | FACT: "SLVERR for each rejected beat" versus whole-read rejection in REQ-IF-002/DEC-002; RTL rejects whole bursts | FACT: "SLVERR cho từng beat bị từ chối" mâu thuẫn với từ chối cả burst ở REQ-IF-002/DEC-002; RTL từ chối cả burst | State per-burst rejection |
| F-015 | Minor | section 6.5 line 347 | FACT: interrupt formula omits `qspi_irq_inj` used by the RTL | FACT: công thức ngắt thiếu `qspi_irq_inj` mà RTL dùng | Update formula |
| F-023 | Observation | section 2.3 line 144 | INFERENCE: ARLOCK=1 returns SLVERR; AXI chapter A7 lets a non-exclusive subordinate answer OKAY | INFERENCE: ARLOCK=1 trả SLVERR; AXI chương A7 cho phép trả OKAY | Record rationale or return OKAY |

## 7. Clock, reset and CDC / Clock, reset và CDC

**EN.** FACT: five clock domains, `m_vlsit_rst_sync` per domain and APB-released target reset follow
DEC-019. Defects: incoherent 84-bit XIP configuration crossing (PB-14), CDC structures split across
reset domains (PB-15), target events that need SCLK edges (PB-16), combinational CDC sources (PB-21)
and a spurious clock edge on mode change (PB-23).

**VI.** FACT: năm clock domain, `m_vlsit_rst_sync` cho từng domain và reset target nhả theo APB đúng
DEC-019. Lỗi: cấu hình XIP 84 bit qua CDC không đồng nhất (PB-14), cấu trúc CDC nằm ở nhiều reset domain
(PB-15), event target cần cạnh SCLK (PB-16), nguồn CDC có logic tổ hợp (PB-21), và cạnh clock giả khi
đổi mode (PB-23).

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-008 | Major | section 7.3 lines 376-377 | FACT: the "in-flight reset policy" is referenced but never defined; independent reset assertion not addressed | FACT: "in-flight reset policy" được nhắc nhưng không định nghĩa; chưa nói reset có được assert riêng lẻ không | Define the reset contract |
| F-013 | Minor | section 6.2 line 300; section 5.2 line 204 | FACT: CS setup/hold/high units, OE turnaround and minimum CS-high time against APB undefined | FACT: đơn vị CS setup/hold/high, điểm turnaround OE và CS-high tối thiểu so với APB chưa định nghĩa | Define unit, edge and minimum |

## 8. Parameters and data / Tham số và biểu diễn dữ liệu

**EN.** FACT: the eight RTL parameters match the section 8 defaults; lane mapping and little-endian
packing are correct. Ranges are "proposed" and nothing is checked at elaboration (PB-28); target byte
order is undefined (PB-30).

**VI.** FACT: tám tham số RTL khớp giá trị mặc định ở mục 8; ánh xạ lane và đóng gói little-endian đúng.
Phạm vi còn ghi "proposed" và không kiểm tra khi elaborate (PB-28); thứ tự byte của target chưa định
nghĩa (PB-30).

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-026 | Minor | section 8 lines 387-395 | FACT: AXI width and CS-count ranges are proposals; `PARA_APB_ADDR_W` is not an RTL parameter | FACT: phạm vi độ rộng AXI và số CS còn là đề xuất; `PARA_APB_ADDR_W` không phải tham số RTL | Decide ranges and add checks |

## 9. ASIC feasibility / Khả thi ASIC

**EN.** FACT: Verilator 5.055 lint gives 0 errors and 53 warnings; slang 12.1 elaborates `m_qspi`.
INFERENCE: the target path uses clock muxes and latches on an external clock and an asynchronous
reset from the CS pad, which is buildable but needs dedicated cells, constraints and DFT handling.
Synthesis could not be demonstrated.

**VI.** FACT: Verilator 5.055 lint 0 lỗi, 53 warning; slang 12.1 elaborate được `m_qspi`. INFERENCE: đường
target dùng clock mux và latch trên clock ngoài, reset bất đồng bộ từ pad CS; làm được nhưng cần cell
chuyên dụng, ràng buộc và xử lý DFT. Chưa chứng minh được synthesis.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-028 | Minor | section 14.3 | INFERENCE: Yosys-slang stops at the simulation timing model in `m_vlsit_afifo_cell_sync.sv:186`; QSPI synthesizability not proven | INFERENCE: Yosys-slang dừng ở model timing mô phỏng tại `m_vlsit_afifo_cell_sync.sv:186`; chưa chứng minh QSPI tổng hợp được | Guard the model and run synthesis |

## 10. SDC and timing / SDC và timing

**EN.** FACT: section 17.1 states that no executable SDC is issued and no exception is approved. The
design creates two generated clocks through clock muxes, latch timing, a select loop and four
asynchronous groups, none constrained.

**VI.** FACT: mục 17.1 nói chưa có SDC và chưa duyệt exception nào. Thiết kế tạo hai generated clock qua
clock mux, timing của latch, vòng chọn clock và bốn nhóm bất đồng bộ, tất cả chưa được ràng buộc.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-011 | Major | section 17.1.3 | FACT: no SDC for primary clocks, generated sample/shift clocks, clock groups, CDC delays or latches | FACT: chưa có SDC cho clock chính, generated clock sample/shift, clock group, CDC hay latch | Write and review the IP SDC |

## 11. Area and power / Diện tích và công suất

**EN.** INFERENCE (proxy, not mapped): about 2.5 kbit of FIFO flops at default depth (four 16 x 32
queues plus the XIP response FIFO) and roughly 400 control flops. No power estimate.

**VI.** INFERENCE (ước lượng proxy, chưa map thư viện): khoảng 2.5 kbit flop FIFO ở độ sâu mặc định (bốn
hàng đợi 16 x 32 và FIFO phản hồi XIP) và khoảng 400 flop điều khiển. Chưa có ước lượng công suất.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-025 | Observation | section 13 PPA-002 | FACT: area and power targets TBD; no synthesis with a named library | FACT: mục tiêu diện tích và công suất TBD; chưa synthesis với thư viện cụ thể | Synthesise per configuration |

## 12. Performance and throughput / Hiệu năng và thông lượng

**EN.** FACT: no numeric SCLK, latency or bandwidth target. INFERENCE: one full command per AXI burst
(about 144 SCLK edges per 64 bytes in 1-4-4 with 8 dummy cycles), no prefetch and no continuous-read
reuse make code execution from flash slow.

**VI.** FACT: chưa có con số SCLK, latency hay bandwidth. INFERENCE: mỗi burst AXI gửi trọn một lệnh
(khoảng 144 cạnh SCLK cho 64 byte ở 1-4-4 với 8 dummy), không prefetch và không tái dùng continuous
read nên chạy code từ flash sẽ chậm.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-009 | Major | section 13 PERF-001; DEC-005 | FACT: all performance targets TBD; INFERENCE: architecture has no prefetch or continuous read | FACT: mọi mục tiêu hiệu năng TBD; INFERENCE: kiến trúc không có prefetch hay continuous read | Set targets, then size the XIP path |

## 13. Software and application ease / Dễ lập trình và ứng dụng

**EN.** FACT: 14 CSRs with sticky W1C causes, injection and per-transaction format make a simple
driver. Weak points: the role rule is not enforced in hardware (PB-07), data-flow errors show up as
`fl_err` (PB-13), XIP sets `done` (PB-12), there is no ID/version register, and "busy" is undefined.

**VI.** FACT: 14 CSR với nguyên nhân sticky W1C, injection và format theo giao dịch giúp driver đơn giản.
Điểm yếu: phần cứng không ép quy tắc đổi role (PB-07), lỗi luồng dữ liệu hiện thành `fl_err` (PB-13),
XIP set `done` (PB-12), không có thanh ghi ID/version, và "busy" chưa định nghĩa.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-005 | Major | section 3 line 164; section 11.2 line 510 | FACT: role-change rule is a hardware "shall" in one place and a software duty in another; "idle" and the rejected-write response undefined | FACT: quy tắc đổi role là "shall" của phần cứng ở chỗ này, nghĩa vụ phần mềm ở chỗ khác; "idle" và phản hồi khi từ chối chưa định nghĩa | Define idle, enforcement and response |
| F-021 | Minor | section 11; section 3 line 158 | FACT: no ID/version register; "busy" for start rejection undefined | FACT: không có thanh ghi ID/version; "busy" dùng để từ chối start chưa định nghĩa | Add ID register, define busy |

## 14. DFT / DFT

**EN.** FACT: section 16 is TBD throughout. INFERENCE: generated target clocks from an external pad,
latches and a CS-pad asynchronous reset have no test-mode override; the new `m_vlsit_icg` and
`m_vlsit_rst_sync_scan` wrappers in `000_Common` are not used.

**VI.** FACT: mục 16 toàn TBD. INFERENCE: generated clock target từ pad ngoài, latch và reset bất đồng bộ từ
pad CS không có override cho test mode; các wrapper `m_vlsit_icg` và `m_vlsit_rst_sync_scan` mới trong
`000_Common` chưa được dùng.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-010 | Major | section 16 | INFERENCE: target flops likely not scan-controllable; no DFT decision recorded | INFERENCE: flop target có thể không điều khiển được bằng scan; chưa ghi quyết định DFT | Add test-mode clock/reset control |

## 15. Security and RAS / An toàn và độ tin cậy

**EN.** FACT: section 18 is TBD; PPROT and ARPROT are ignored and FIFOs have no parity. Any master can
reprogram the controller that reaches the boot flash.

**VI.** FACT: mục 18 TBD; PPROT và ARPROT bị bỏ qua, FIFO không có parity. Master nào cũng có thể lập
trình lại controller đang nối với flash boot.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-020 | Minor | section 18; DEC-007, DEC-009 | FACT: no access-control or integrity policy for a block that reaches boot flash | FACT: chưa có chính sách kiểm soát truy cập hay toàn vẹn cho khối nối flash boot | Decide with the SoC security owner |

## 16. Verification quality / Chất lượng kiểm chứng

**EN.** FACT: section 15 plans 16 tests, 3 assertions and 2 coverage models, but the verification
folder holds no source, model or log. The reviewer's standalone bench reproduced four Critical
controller defects quickly, which confirms the RTL was never simulated.

**VI.** FACT: mục 15 lên kế hoạch 16 test, 3 assertion và 2 coverage model nhưng thư mục verification
không có mã nguồn, model hay log nào. Bench riêng của người review tái hiện nhanh bốn lỗi Critical,
xác nhận RTL chưa từng được mô phỏng.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-001 | Blocker | section 15; section 19 | FACT: no testbench, BFM, flash model, test or log exists; no requirement is proven | FACT: không có testbench, BFM, flash model, test hay log; không requirement nào được chứng minh | Build the planned environment |
| F-003 | Major | section 14.3 line 595 | FACT: quoted lint logs and baseline are absent; README claims 16 verification files that do not exist | FACT: log lint và baseline được trích dẫn không tồn tại; README nói có 16 file verification nhưng không có | Store dated evidence; fix README |

## 17. Documentation and traceability / Tài liệu và truy vết

**EN.** FACT: the requirement table and decision log are well structured, but references, the
hierarchy table, traceability rows, one waveform and a few rules disagree with the package and the
RTL.

**VI.** FACT: bảng requirement và nhật ký quyết định có cấu trúc tốt, nhưng tham chiếu, bảng hierarchy,
dòng truy vết, một waveform và vài quy tắc không khớp với package và RTL.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-004 | Major | section 2.1 lines 110-116 | FACT: REF-001, REF-008, REF-009, REF-010 paths do not exist | FACT: đường dẫn REF-001, REF-008, REF-009, REF-010 không tồn tại | Cite by ID and reachable location |
| F-014 | Minor | section 19 lines 744-745; section 14.2 | FACT: two traceability rows hold requirement text; 14.2 lists four non-existent modules and omits seven real ones | FACT: hai dòng truy vết chứa nhầm nội dung requirement; 14.2 liệt kê bốn module không có và thiếu bảy module thật | Regenerate from RTL |
| F-016 | Minor | section 10.3 line 452 | FACT: WF-007 shows a complete word, target OE on MOSI and OE after CS rise, unlike its caption | FACT: WF-007 vẽ word đầy đủ, OE target trên MOSI và OE sau khi CS lên, trái với chú thích | Redraw from RTL ports |
| F-018 | Observation | section 6.2 line 294 | FACT: a CSR reset value appears in the port table against rule 2.2 item 5 | FACT: giá trị reset CSR nằm trong bảng port, trái quy tắc 2.2 mục 5 | Refer to the workbook |
| F-019 | Minor | section 14.1 line 570 | FACT: latch allowance covers only CPOL/CPHA and states the hold phase inverted; RTL latches five settings | FACT: cho phép latch chỉ cho CPOL/CPHA và ghi ngược pha giữ; RTL latch năm thiết lập | Extend and correct the allowance |
| F-022 | Observation | `review/rtl_ip_report.md` line 1 | FACT: the review folder holds a report on another RTL (LEGACY `m_legacy_qspi_wrap`) | FACT: thư mục review chứa báo cáo của RTL khác (LEGACY `m_legacy_qspi_wrap`) | Archive or delete |

## 18. Integration effort and bring-up / Công sức tích hợp và bring-up

**EN.** FACT: the integrator must find ten dependency files that the filelist omits, and the shared
AFIFO has changed its read semantics since the QSPI RTL was generated. INFERENCE: these two gaps are
the reason the target TX path is broken today.

**VI.** FACT: người tích hợp phải tự tìm mười file phụ thuộc mà filelist bỏ sót, và AFIFO dùng chung đã đổi
ngữ nghĩa đọc kể từ khi RTL QSPI được sinh. INFERENCE: hai thiếu sót này là lý do đường target TX hỏng.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-002 | Major | section 14.3; `rtl/filelist.f` line 1 | FACT: filelist omits ten `000_Common` dependencies and does not elaborate alone | FACT: filelist thiếu mười file phụ thuộc trong `000_Common` nên không tự elaborate được | Complete the filelist |
| F-024 | Major | section 10.5 | INFERENCE: AFIFO became show-ahead (AFIFO DEC-022) and gained `o_rd_blk`; QSPI was not re-verified, producing PB-05 | INFERENCE: AFIFO chuyển sang show-ahead (DEC-022) và thêm `o_rd_blk`; QSPI không được kiểm lại, gây PB-05 | Pin dependency versions and rerun regression |

## 19. Market position / Vị thế thị trường

**EN.** INFERENCE with sources fetched 2026-12-22: Synopsys DWC_ssi (Octal/Hex, JEDEC xSPI, 200 MHz
DDR, XIP, internal DMA), Cadence xSPI host (Octal, xSPI, HyperFlash, XIP, DDR) and Arasan QSPI (AXI
XIP, DMA, 24/32-bit addressing) all go beyond SDR Quad without prefetch or DMA. The IP is positioned
as a low-cost boot and update controller.

**VI.** INFERENCE với nguồn lấy ngày 2026-12-22: Synopsys DWC_ssi (Octal/Hex, JEDEC xSPI, DDR 200 MHz, XIP,
DMA nội), Cadence xSPI host (Octal, xSPI, HyperFlash, XIP, DDR) và Arasan QSPI (AXI XIP, DMA, địa chỉ
24/32 bit) đều vượt SDR Quad không prefetch, không DMA. IP này phù hợp vai trò controller boot và cập
nhật chi phí thấp.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-027 | Observation | section 1.4; section 13 | INFERENCE: no DDR, Octal, prefetch or DMA compared with three commercial controllers | INFERENCE: không có DDR, Octal, prefetch hay DMA so với ba controller thương mại | State the target segment |

Sources: [Synopsys DesignWare SSI](https://www.synopsys.com/designware-ip/soc-infrastructure-ip/amba/amba-ssi.html),
[Cadence xSPI](https://www.cadence.com/en_US/home/tools/silicon-solutions/design-ip/memory-interface-and-storage-ip/storage-ip/xspi.html),
[Arasan QSPI controller](https://www.arasan.com/product/qspi-controller/).

## 20. Actions / Hành động

**EN.** Priorities follow the severity and the dependency order: the RTL Critical defects and the
verification environment come first because every other result depends on them.

**VI.** Thứ tự ưu tiên theo mức độ và phụ thuộc: các lỗi Critical của RTL và môi trường verification đi
trước vì mọi kết quả khác phụ thuộc vào chúng.

| Priority | Action | Owner | Evidence |
|---|---|---|---|
| P0 | Fix PB-01..PB-05 and re-simulate | RTL | `vlsit_spec_2026-12-22.md` section 3 |
| P0 | Build the verification environment, run TEST-001..016 | Verification | F-001, F-003 |
| P0 | Resolve role, word length, rejection and reset rules in the specification | Specification | F-005..F-008 |
| P1 | Fix PB-06..PB-18 | RTL | `vlsit_spec_2026-12-22.md` section 3 |
| P1 | Complete filelist, pin AFIFO version, store lint/CDC/synthesis evidence | RTL | F-002, F-024, F-028 |
| P1 | Write SDC and DFT plan | SoC | F-010, F-011 |
| P2 | Set performance targets; decide prefetch/continuous read | Architecture | F-009, F-027 |
| P2 | Documentation clean-up | Specification | F-014..F-019, F-022 |

## 21. Evidence appendix / Phụ lục bằng chứng

**EN.** Inventory of the reviewed folder, tools and what could not be assessed.

**VI.** Danh mục thư mục đã review, công cụ đã dùng và những gì chưa đánh giá được.

- Specification: `spec/VLSIT_QSPI_CONTROLLER_HDS.md` (826 lines, 62 sections, 21 requirements, 16 tests, 5 properties, 2 open items ASM-001/DEP-001 by the inventory script), CSR workbook `spec/qspi_CSR_Specification_RTL.xlsx` (SHA-256 `7ee61d2e...`, matches the generated CSR manifest), 18 waveforms, 2 block diagrams.
- RTL: 21 files in `rtl/` and `rtl/csr/`; generated CSR hash matches its manifest after line-ending normalisation.
- Verification: `verification/docs` holds 7 README files; `env`, `tests`, `sim` are empty.
- Lint, CDC, RDC, SDC, synthesis folders: absent.
- Tools run by the reviewer: Verilator 5.055 (0 errors, 53 warnings), slang 12.1.0 (elaboration pass), Yosys-slang (stopped, F-028), Icarus Verilog standalone engine bench (reproduced PB-01..PB-04, PB-08, PB-10, PB-11, PB-20). Logs are in `C:\AIUsage\sessions\2026-12-22_qspi-spec-rtl-review\logs`.
- Not assessed: CDC/RDC tool sign-off, STA, mapped area and power, system simulation of the AXI, APB and target paths, CSR workbook field-by-field check.
- The repository RTL and specification were not modified by this review.
