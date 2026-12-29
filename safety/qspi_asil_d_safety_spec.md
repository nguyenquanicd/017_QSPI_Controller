# QSPI_ASIL_D Safety Specification

| Item | Value |
|---|---|
| Version / date | 0.4 / 2026-12-29 |
| Target | ASIL D |
| Source specification | 017_QSPI_Controller specification 0.20 and RTL of commit 80dfb46 |
| Development | SEooC |
| Selected configuration | CFG-4 ASIL D set |
| Result | PASS (estimate), score 94.2 |
| Credited mechanisms at integration | SM-15, SM-16, SM-17 |
| Evidence level | ESTIMATE |
| Diagrams | qspi_asil_d_safety.drawio |
| FMEDA workbook | qspi_asil_d_fmeda.xlsx |
| Safety manual | qspi_asil_d_safety_manual.md |

> This document supports an ISO 26262:2018 safety case. It is not a certificate, a confirmation review or a functional safety assessment. Failure rates or coverages are assumptions, so the verdict compares configurations and is not sign-off evidence.

## Tóm tắt tiếng Việt (Vietnamese summary)

**Kết quả (ước tính, chưa phải bằng chứng sign-off):** RTL phiên bản 0.20 chưa đạt ASIL B hay ASIL D: SPFM chỉ khoảng 12 % (lỗi vĩnh viễn) và 13 % (lỗi thoáng qua). Khi thêm các cơ chế đã đề xuất, cấu hình ASIL D (CFG-4) qua ngưỡng 99 % với 99,4 %. Cấu hình ASIL B (CFG-3) qua ngưỡng 90 % với 95,0 %. Báo cáo này xét mục tiêu ASIL D, tức `PARA_ASIL_TARGET` = 2.

**Thay đổi so với bản 0.3:** bản này phân tích ba chức năng mới của RTL 0.20 (trễ lấy mẫu RX, lệnh không có opcode và truyền hai chiều, mức FIFO cùng yêu cầu DMA và chờ SCLK). Danh sách cơ chế và các cấu hình đã duyệt không đổi. Kết quả chính gần như giữ nguyên, nhưng bộ cũ CFG-2A nay chỉ đạt 89,6 % và rớt ASIL B.

**Việc bắt buộc của người tích hợp SoC:** bộ giám sát clock (SM-15), bộ giám sát reset (SM-16) và LBIST khi khởi động (SM-17) **nằm ngoài IP**, nhưng được tính vào điểm của CFG-3 và CFG-4. SoC phải tự làm các phần này theo mục 2. Nếu thiếu, dùng kết quả CFG-3N hoặc CFG-4N. Hai kết quả này vẫn qua ngưỡng, nhưng độ bao phủ của lockstep không còn cơ sở vì một lỗi clock hoặc reset có thể làm sai cả hai bản.

**Lockstep:** có ba vùng (serial và AXI cho ASIL B; serial, AXI và APB cho ASIL D), mỗi vùng chỉ một miền clock, không có synchronizer bên trong. Bản phụ nhận ngõ vào trễ 2 chu kỳ. Ngõ ra bản chính được trễ 2 chu kỳ chỉ trên đường so sánh, đường chức năng không bị trễ.

**Kiểm tra khi khởi động:** phần mềm tiêm được một lỗi vào từng bộ kiểm tra mới rồi đọc lại cảnh báo. Việc tiêm lỗi cần khóa mở, chỉ chạy một lần và không đổi giá trị chức năng. Hai cơ chế có sẵn (SM-02, SM-03) chưa có đường tiêm lỗi (REC-16).

**Rủi ro chính:**

1. Tỉ lệ lỗi là số giữ chỗ, độ bao phủ lấy từ tài liệu và lập luận, kích thước là ước tính từ RTL. Cần dữ liệu của nhà máy và tiêm lỗi thật.
2. Nếu chỉ tính logic chức năng, SPFM lỗi vĩnh viễn là 91,5 % cho ASIL B (đạt ngưỡng 90 %) và 98,5 % cho ASIL D (dưới ngưỡng 99 %) (mục 8).
3. Nếu không có lỗi nào được xem là an toàn, ASIL D rớt với 98,8 %. Tỉ lệ lỗi an toàn cần được tiêm lỗi xác nhận.
4. Các cơ chế SM-04 đến SM-14 và tham số `PARA_ASIL_TARGET` chưa có trong RTL.
5. Lệnh có `sclk_wait = 1` giữ SCLK không giới hạn thời gian. Watchdog SM-07 cần một đường kết thúc lệnh trong engine, hiện RTL chưa có (REC-05, OI-12).
6. Logic ngắt, khối mức FIFO và yêu cầu DMA không nằm trong lockstep, nên một lỗi báo done sai không bị phát hiện (REC-14, REC-18).
7. Diện tích tăng khoảng 64 % cho ASIL B và 82 % cho ASIL D.

## 1. Scope and element description

The element is the QSPI controller with a 16 MiB XIP window, 32-bit AXI data and one chip select. The target role is excluded (AOU-02).

Parameter `PARA_ASIL_TARGET` selects the set of mechanisms at elaboration. It is a requirement of this document; the RTL does not contain it yet.

| Value | Set | Configuration here |
|---|---|---|
| 0 (default) | no added mechanism, same behaviour as today | CFG-1 |
| 1 | ASIL B set | CFG-3 |
| 2 | ASIL D set | CFG-4 |

Mechanism numbers match the OSPI analysis. SM-01, a data strobe timeout, does not exist here because this IP has no data strobe. Shares, coverages and sizes were fixed before the first score.

This file reports target ASIL D, value 2.

### Changes since version 0.3

Version 0.3 described the RTL of version 0.19. The mechanisms, their default coverages and the sets for target 1 and 2 are the same.

| Topic | Changed claim | IDs |
|---|---|---|
| FIFO level block and DMA requests | new blocks with their failure modes; a false request is refused with PSLVERR, a missing one stops the transfer | FM-234 to FM-243 |
| FIFO pointers | one synchroniser for each pointer, used by flags and levels; new block for each FIFO and new dependent failure | FM-207 to FM-210, FM-213 to FM-216, FM-219 to FM-222; DFI-14 |
| FIFO storage | the write select is now a one-hot register with its own failure mode | FM-205 to FM-206, FM-211 to FM-212, FM-217 to FM-218 |
| FIFO level flags | the flags moved out of the shared pointer modules; the old rows FM-094, FM-095, FM-108, FM-109, FM-122, FM-123 are replaced | FM-223 to FM-233 |
| Registers | 306 flops in place of 261; own row for thresholds and DMA enable; the other shares follow the flop count | FM-203 to FM-204; FM-024 to FM-027 |
| Interrupt logic | level causes added; the other shares are scaled | FM-202; FM-017 to FM-022 |
| Engine | RX sample delay and SCLK wait belong to the sequence row; more gates and flops | FM-058, FM-059, HSR-05 |
| Bundles | 88, 143 and 151 bits in place of 84, 136 and 147; sizes of the mechanisms follow | SM-03, SM-05 |
| SCLK wait | a command can hold SCLK without limit; the watchdog has to end it in the engine | AOU-09, HSR-06, REC-05, OI-12 |
| DMA | time limit and error handling belong to the software | AOU-14, REC-18 |
| Method | class and basis of each failure mode, preservation in synthesis, systematic faults, interference, port failures, campaign sizes | all rows; AOU-15, SYS-01 to SYS-20, FFI-01 to FFI-03, FI-01 to FI-10 |
| Dependent failures | clock glitch, common configuration and latch-up added; merging by synthesis (DFI-07) is now part of each mechanism and of SYS-13 | DFI-11 to DFI-13 |
| Open issues | OI-11 is closed by this version | OI-12, OI-13 |

This analysis describes the RTL below `m_qspi` (52 files, inventory `m_qspi_rtl_inventory.json`). Blocks, sizes and mechanisms come from the RTL; CFG-1 is the design as built.

| Top parameter | Value |
|---|---|
| PARA_AXI_ADDR_W | 32 |
| PARA_AXI_DATA_W | 32 |
| PARA_AXI_ID_W | 1 |
| PARA_AXI_MAX_BURST | 16 |
| PARA_XIP_BASE_ADDR | 0 |
| PARA_XIP_SIZE_BYTES | 16777216 |
| PARA_NUM_CS | 1 |
| PARA_FIFO_DEPTH | 16 |

| Block | Name | Parent | Function | Gates | Flops | Memory bits | Safety related |
|---|---|---|---|---|---|---|---|
| HOST | SoC bus managers | - | AXI manager of the XIP window, APB manager with the driver software | - | - | - | external |
| FLASH | External serial flash | - | single, dual or quad lane flash; its own faults are outside the IP | - | - | - | external |
| SOCMON | SoC clock, reset, LBIST | - | external clock and reset monitors and LBIST; built by the SoC integrator, NOT in this IP | - | - | - | external |
| SYS | SoC fault manager | - | receives the alarms and brings the SoC to the safe state | - | - | - | external |
| IP | m_qspi | - | QSPI controller with AXI XIP and APB indirect access | - | - | - | yes |
| TOPGLUE | own logic, status synchronisers | IP | busy, CS and target error synchronisers, tie cells | 162 | 12 | 0 | yes |
| CFGSEND | u_cfg_send | IP | sends the configuration when it differs from the last sent bundle; holds commands until then | 774 | 93 | 0 | yes |
| APBDEC | u_apb_decode | IP | decodes APB into CSR, FIFO and head accesses, builds PRDATA and PSLVERR | 230 | 1 | 0 | yes |
| FRT | u_fifo_route | IP | TX data and strobe registers, selects the FIFO pair of the role | 374 | 37 | 0 | yes |
| STS | u_sts_irq | IP | busy, error code, interrupt set and output | 135 | 8 | 0 | yes |
| CSR | u_csr_qspi | IP | configuration, command, status and interrupt registers | 6384 | 306 | 0 | yes |
| IND | u_indirect | IP | snapshot of the indirect command (APB) and completion status (serial) | 1211 | 149 | 0 | yes |
| AXI | u_axi_xip | IP | checks AXI reads, builds the flash read command, drives the R and B channels | 3769 | 253 | 0 | yes |
| PACK | u_xip_rsp_pack | IP | packs FIFO words into AXI beats | 1355 | 127 | 0 | yes |
| XIPSER | u_xip_serial | IP | issues the XIP command, counts the bytes, marks a short read | 779 | 58 | 0 | yes |
| ARB | u_arb | IP | gives the engine to XIP or indirect commands | 1497 | 148 | 0 | yes |
| ENGRT | u_eng_route | IP | routes received words, stalls and errors to the owner | 29 | 1 | 0 | yes |
| ENG | u_controller_engine | IP | serial engine for 1, 2 and 4 lanes, drives SCLK, CS and IO | 8685 | 601 | 0 | yes |
| RSTSYNC | u_rst_sync | IP | reset synchronisers with scan bypass | 116 | 8 | 0 | yes |
| TGTCFG | u_tgt_cfg | IP | target settings and the enable that selects the pad drive | 131 | 10 | 0 | yes |
| PINMUX | u_pin_mux | IP | selects controller or target drive values for the IO pads | 32 | 0 | 0 | yes |
| FLVL | u_fifo_level | IP | word counts of the TX and RX FIFO and the level conditions | 564 | 32 | 0 | yes |
| DMAREQ | u_dma_tx_req, u_dma_rx_req | IP | DMA request and acknowledge of both directions | 152 | 8 | 0 | yes |
| EVT | u_ctrl_event_sync | IP | carries engine error events from serial to APB | 360 | 27 | 0 | yes |
| TXF | u_ctrl_tx_fifo | IP | indirect write data, APB to serial | - | - | - | yes |
| RXF | u_ctrl_rx_fifo | IP | indirect read data, serial to APB | - | - | - | yes |
| CDC | u_cdc | IP | command mailboxes and XIP response FIFO | - | - | - | yes |
| XF | u_xip_rsp_fifo | CDC | XIP read data, serial to AXI | - | - | - | yes |
| TXF_WR | u_afifo_wr | TXF | write pointer and full flag | 365 | 16 | 0 | yes |
| TXF_MEM | u_mem | TXF | flop storage, one-hot write and read select, read data register | 4789 | 576 | 0 | yes |
| TXF_RD | u_afifo_rd | TXF | read pointer and empty flag | 289 | 14 | 0 | yes |
| TXF_SYN | u_rd_gray_sync, u_wr_gray_sync | TXF | one synchroniser for each Gray pointer; flags and levels share its output | 270 | 20 | 0 | yes |
| TXF_LVL | own logic, level flags | TXF | occupancy and status flags | 33 | 0 | 0 | yes |
| RXF_WR | u_afifo_wr | RXF | write pointer and full flag | 365 | 16 | 0 | yes |
| RXF_MEM | u_mem | RXF | flop storage, one-hot write and read select, read data register | 4789 | 576 | 0 | yes |
| RXF_RD | u_afifo_rd | RXF | read pointer and empty flag | 289 | 14 | 0 | yes |
| RXF_SYN | u_rd_gray_sync, u_wr_gray_sync | RXF | one synchroniser for each Gray pointer; flags and levels share its output | 270 | 20 | 0 | yes |
| RXF_LVL | own logic, level flags | RXF | occupancy and status flags | 263 | 18 | 0 | yes |
| XF_WR | u_afifo_wr | XF | write pointer and full flag | 365 | 16 | 0 | yes |
| XF_MEM | u_mem | XF | flop storage, one-hot write and read select, read data register | 5336 | 644 | 0 | yes |
| XF_RD | u_afifo_rd | XF | read pointer and empty flag | 289 | 14 | 0 | yes |
| XF_SYN | u_rd_gray_sync, u_wr_gray_sync | XF | one synchroniser for each Gray pointer; flags and levels share its output | 270 | 20 | 0 | yes |
| XF_LVL | own logic, level flags | XF | occupancy and status flags | 263 | 18 | 0 | yes |
| CFGMBX | u_cfg_mailbox_axi | IP | 88-bit configuration bundle, APB to AXI | 1514 | 183 | 0 | yes |
| CTLMBX | u_ctrl_mailbox_serial | IP | enable, role and clock polarity, APB to serial | 154 | 13 | 0 | yes |
| INDMBX | u_indirect_cmd_mailbox | CDC | 143-bit indirect command, APB to serial | 2394 | 293 | 0 | yes |
| XIPMBX | u_xip_req_mailbox | CDC | 151-bit XIP request, AXI to serial | 2522 | 309 | 0 | yes |
| RSPMBX | u_indirect_rsp_mailbox | CDC | completion status, serial to APB | 138 | 11 | 0 | yes |
| TGT | target role blocks | IP | target engine, TX head, target clocks and target FIFOs | 13978 | 1456 | 0 | no: target role only, which is excluded (AOU-02). Its pad drive is gated by u_tgt_cfg and u_pin_mux, which are analysed. Its frame events are gated with the target role in u_sts_irq (BUG-055); see DFI-10 |
| CKTREE | clock and reset distribution | IP | buffers that the layout tool adds; not visible in the RTL | 1750 | 0 | 0 | yes |
| TXF_EDC | EDC bits | TXF | 8 check bits stored with each word | 1120 | 136 | 0 | yes |
| RXF_EDC | EDC bits | RXF | 8 check bits stored with each word | 1120 | 136 | 0 | yes |
| XF_EDC | EDC bits | XF | 8 check bits stored with each word | 1120 | 136 | 0 | yes |
| EDC_APB | u_edc_apb | IP | generates the code of TX words at the APB port, checks RX words | 700 | 12 | 0 | yes |
| EDC_SER | u_edc_serial | IP | checks TX words, generates the code of RX and XIP words | 700 | 12 | 0 | yes |
| EDC_AXI | u_edc_axi | IP | checks XIP words at the AXI side | 350 | 6 | 0 | yes |
| CRC_APB | u_crc_apb | IP | code of the indirect command, configuration and control bundle, periodic refresh | 1730 | 66 | 0 | yes |
| CRC_AXI | u_crc_axi | IP | checks the configuration copy all the time, generates the XIP request code | 1500 | 46 | 0 | yes |
| CRC_SER | u_crc_serial | IP | checks each command before chip select falls | 1510 | 46 | 0 | yes |
| CRC_BITS | CRC bits of the mailboxes | CDC | code bits next to the bundles in the mailboxes | 860 | 108 | 0 | yes |
| LSS_COPY | u_dcls_ser copy | IP | second copy of ARB, XIPSER, ENGRT, ENG and the serial status flops | 11030 | 811 | 0 | yes |
| LSS_DLY | u_dcls_ser input delay | IP | delays every input of the copy by 2 cycles | 4140 | 690 | 0 | yes |
| LSS_CMP | u_dcls_ser comparator | IP | delays the main outputs by 2 cycles and compares | 1590 | 205 | 0 | yes |
| WDT_AXI | u_wdt_axi | IP | limits the time of an AXI burst, ends it with SLVERR | 450 | 40 | 0 | yes |
| WDT_APB | u_wdt_apb | IP | limits the time of an indirect command and of the AXI watchdog heartbeat | 450 | 40 | 0 | yes |
| CSRPAR | CSR parity | IP | one parity bit for each byte of the registers | 1620 | 39 | 0 | yes |
| CSRSHD | CSR shadow copy | IP | inverted copy of the registers, compared every cycle | 3520 | 306 | 0 | yes |
| LSA_COPY | u_dcls_axi copy | IP | second copy of AXI and PACK | 5124 | 380 | 0 | yes |
| LSA_DLY | u_dcls_axi input delay | IP | delays every input of the copy by 2 cycles | 3520 | 586 | 0 | yes |
| LSA_CMP | u_dcls_axi comparator | IP | delays the main outputs by 2 cycles and compares | 3030 | 401 | 0 | yes |
| LSP_COPY | u_dcls_apb copy | IP | second copy of APBDEC and the APB part of IND | 1400 | 147 | 0 | yes |
| LSP_DLY | u_dcls_apb input delay | IP | delays every input of the copy by 2 cycles | 3190 | 532 | 0 | yes |
| LSP_CMP | u_dcls_apb comparator | IP | delays the main outputs by 2 cycles and compares | 4250 | 559 | 0 | yes |
| BUSEDC | u_bus_edc | IP | checks address and write data codes and the held APB address, generates read data codes | 1300 | 24 | 0 | yes |
| CAP2 | u_capture_dup | IP | first and second pad sampler, compare in i_clk_serial | 130 | 12 | 0 | yes |
| PADMON | u_pad_mon | IP | compares SCLK, CS, IO and OE behind the pad mux with the engine flops | 250 | 20 | 0 | yes |
| FAULT | u_fault | IP | latches the alarm of each checker, dual-rail alarm output | 800 | 60 | 0 | yes |
| ERRINJ | u_err_inj | IP | key, one-shot error injection for each checker, armed status | 700 | 70 | 0 | yes |

## 2. Assumptions and Assumptions of Use

### Work of the SoC integrator

**The clock monitor, the reset monitor and the start-up LBIST are NOT part of this IP. The score of CFG-3 and CFG-4 counts them. If one is missing, use CFG-3N or CFG-4N instead.**

The numbers of CFG-3N and CFG-4N are only a little lower. That does not make the monitors optional: the FMEDA counts the clock and reset buffers inside the IP, not a failed clock source in the SoC. The 99 % coverage of the lockstep also assumes that one clock or reset fault cannot hit both copies unseen (DFI-01, DFI-02). Without the monitors that assumption has no support.

| What the SoC builds | Signals | Requirement | Reference |
|---|---|---|---|
| Clock monitor (SM-15) | `i_clk_apb`, `i_clk_axi`, `i_clk_serial` at the pins of the IP | stop and wrong frequency, independent reference clock, alarm within 1 ms | AOU-04, HSR-11 |
| Reset monitor (SM-16) | `i_rst_n_apb`, `i_rst_n_axi`, `i_rst_n_serial`, and the three synchronised resets brought out by the IP | unexpected or missing reset, alarm within 1 ms | AOU-05, HSR-12 |
| Start-up LBIST (SM-17) | scan ports of the IP | each power-up, before the first access | AOU-06, HSR-13 |
| Supply and temperature monitor | supply domain of the IP | not in the score, needed by the lockstep | AOU-07 |
| Fault manager | both alarm rails, clock alarm, reset alarm | safe state within the FTTI | AOU-11 |

The clock and reset alarms go straight to the fault manager. A path through the IP would fail together with the clock it reports.

The monitors do not cover the target clock `i_clk_spi_tgt`; the target role is excluded.

### All assumptions

| ID | Topic | Status | Assumption |
|---|---|---|---|
| AOU-01 | Goals | open | The integrator confirms SG-01, SG-02 and SG-03, their ASIL and the FTTI of 10 ms against the hazard analysis of the item. |
| AOU-02 | Target role | open | The SPI target role is not used for a safety function. The role is set before the first transfer and is not changed while the IP is used. |
| AOU-03 | Flash content | open | Faults of the flash and the board are outside the IP. The SoC or the software checks the image with a CRC or ECC before it uses the data. |
| AOU-04 | SoC MUST BUILD: clock monitor (SM-15) | open | The IP has no clock monitor. The SoC monitors i_clk_apb, i_clk_axi and i_clk_serial at the clock pins of the IP for stop and for a frequency outside the allowed range. The reference clock is independent of the three clocks. The alarm is raised within 1 ms and goes straight to the SoC fault manager, never through the IP. It covers at least 90 % of the clock faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. |
| AOU-05 | SoC MUST BUILD: reset monitor (SM-16) | open | The IP has no reset monitor. The SoC monitors i_rst_n_apb, i_rst_n_axi and i_rst_n_serial and the three synchronised resets, which the IP brings out as observation outputs when PARA_ASIL_TARGET is 1 or 2. A reset that is active without a request, or stays inactive after a request, raises an alarm within 1 ms that does not pass through the IP. It covers at least 90 % of the reset faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. |
| AOU-06 | SoC MUST BUILD: start-up test (SM-17) | open | The SoC runs LBIST on the IP at each power-up before the first access, with a stuck-at coverage of at least 90 % and within 100 ms. The software then injects one error into each checker and reads the alarm back (HSR-16). |
| AOU-07 | SoC MUST BUILD: supply and temperature | open | The SoC monitors the supply and the temperature of the IP. This is not counted in the score, but the lockstep depends on it (DFI-03). |
| AOU-08 | Software | open | The software reads back the configuration and command registers before it sets the start bit, reads busy as well as done before it uses the result, and verifies the flash after each program or erase command. |
| AOU-09 | Command time | open | The software splits long indirect commands and holds RREADY and the clock divider in a range where each command and burst ends before the watchdog limit of 5 ms at most. The largest length with a slow divider takes longer than that. A command with sclk_wait = 1 holds SCLK while its FIFO is not served, so the software or the DMA serves the FIFO early enough that this command also ends in time. |
| AOU-10 | Bus codes | open | For PARA_ASIL_TARGET 2 the bus managers generate the codes of address and write data and check the code of the read data (SM-11). |
| AOU-11 | Alarm | open | The SoC connects both rails of the alarm, treats equal rails as an alarm, and reaches the safe state within the FTTI. |
| AOU-12 | Scan | open | i_scan_mode is tied to 0 in the mission mode by logic that a single fault cannot switch without an alarm. |
| AOU-13 | Budget | open | The IP may use 10 % of the item target, and the lifetime is 10 000 operating hours. |
| AOU-14 | DMA | open | The software or the DMA controller limits the time of each DMA transfer, treats PSLVERR as a failed transfer, and gives the acknowledge only after the last access of the burst. |
| AOU-15 | Drive cycle | open | The start-up tests (AOU-06) run at least once in 12 operating hours. |

## 3. Malfunctions

| ID | Function | Guide word | Malfunction | Effect at the element boundary |
|---|---|---|---|---|
| MF-01 | XIP and indirect read | incorrect | Read data is wrong but is reported as good. | the consumer uses wrong code or data |
| MF-02 | XIP and indirect read | other than | Data comes from a wrong address or chip, or in a wrong order or number of beats. | the consumer uses wrong code or data |
| MF-03 | Program and erase | unintended | A command is sent that was not requested, or its opcode, address or data is altered. | flash content is destroyed |
| MF-04 | Transfer completion | no / late | An AXI or APB transfer is not answered, or a command never ends. | the bus manager or the software stalls |
| MF-05 | Status and interrupt | incorrect | Done is reported without success, or an error flag or interrupt is lost. | a failed command is taken as good |

## 4. Safety goals

| ID | Safety goal | ASIL | Status | Safe state | FTTI (ms) | Malfunctions |
|---|---|---|---|---|---|---|
| SG-01 | The IP shall not deliver wrong read data without an indication. | D | assumed | SLVERR or PSLVERR for the transfer, and the alarm active | 10 | MF-01, MF-02, MF-05 |
| SG-02 | The IP shall not send an unrequested or altered program or erase command to the flash without an indication. | D | assumed | chip select inactive, outputs off, alarm active | 10 | MF-03, MF-05 |
| SG-03 | The IP shall not block a bus or a command without an indication. | D | assumed | the transfer ends with an error, alarm active | 10 | MF-04 |

## 5. Safety requirements

### Functional safety requirements (FSR)

| ID | Requirement | ASIL | Parents | Allocated to | Verification |
|---|---|---|---|---|---|
| FSR-01 | Wrong read data shall be detected and indicated within the FTTI. | D | SG-01 | - | - |
| FSR-02 | An altered or unrequested flash command shall be detected before chip select falls, or indicated within the FTTI. | D | SG-02 | - | - |
| FSR-03 | A transfer without end shall be ended with an error and indicated within the FTTI. | D | SG-03 | - | - |
| FSR-04 | Loss of a safety mechanism shall be found before the next drive cycle. | D | SG-01, SG-02, SG-03 | - | - |
| FSR-05 | The SoC shall detect a failed clock or reset of the IP and react without the help of the IP. | D | SG-01, SG-02, SG-03 | - | - |

### Technical safety requirements (TSR)

| ID | Requirement | ASIL | Parents | Allocated to | Verification |
|---|---|---|---|---|---|
| TSR-01 | Each word shall carry a code from the engine to the bus side of the IP. | D | FSR-01 | - | - |
| TSR-02 | Each command and configuration bundle shall carry a code from its register to the engine. | D | FSR-01, FSR-02 | - | - |
| TSR-03 | Control logic shall run in lockstep. Each lockstep shall hold one clock domain, no synchroniser, and only inputs and outputs of the same domain. | D | FSR-01, FSR-02 | - | - |
| TSR-04 | Each bus transfer and each command shall have a time limit below the FTTI. | D | FSR-03 | - | - |
| TSR-05 | Each checker and alarm shall be testable at start-up. | D | FSR-04 | - | - |
| TSR-06 | SoC integration: the clocks and resets of the IP shall be monitored outside the IP, with alarms that do not use the IP. | D | FSR-05 | - | - |
| TSR-07 | PARA_ASIL_TARGET shall select no mechanisms (0), the ASIL B set (1) or the ASIL D set (2) at elaboration. | D | FSR-01, FSR-02, FSR-03 | - | - |

### Hardware safety requirements (HSR)

| ID | Requirement | ASIL | Parents | Allocated to | Verification |
|---|---|---|---|---|---|
| HSR-01 | SM-04 shall be generated before and checked after each FIFO, with a sequence count on both sides that is not sent. | D | TSR-01 | SM-04 | fault injection and directed test |
| HSR-02 | SM-05 shall refuse a command with a wrong code before chip select falls. | D | TSR-02 | SM-05 | fault injection and directed test |
| HSR-03 | SM-06, SM-10A and SM-10B shall feed the copy with inputs delayed by 2 cycles and compare it with main outputs delayed by 2 cycles. The functional outputs shall not be delayed. | D | TSR-03 | SM-06, SM-10A, SM-10B | fault injection and directed test; CDC check that no path from another domain enters a lockstep |
| HSR-04 | A signal from another domain shall enter a lockstep only from a synchroniser or a capture flop of the local domain. Both copies shall use this one value. | D | TSR-03 | SM-06, SM-10A, SM-10B | CDC check and review |
| HSR-05 | Each input pad shall be sampled by two flops of i_clk_serial outside the lockstep, and the samples shall be compared. The RX sample delay of the engine shall count from this sample. | D | TSR-01 | SM-13 | fault injection and directed test |
| HSR-06 | A burst or command longer than the programmed limit, 5 ms at most, shall end with an error and free the engine. This includes a command that holds SCLK idle because of sclk_wait. | D | TSR-04 | SM-07 | fault injection and directed test |
| HSR-07 | Each register shall have parity (target 1) or a compared inverted copy (target 2). | D | TSR-02 | SM-08, SM-09 | fault injection and directed test |
| HSR-08 | The bus ports shall carry codes for address and data, and an address that is held inside the IP shall be compared with the bus address at the end of the access (target 2). | D | TSR-01, TSR-02 | SM-11 | fault injection and directed test |
| HSR-09 | The pads shall be compared with the engine flops while a command runs (target 2). | D | TSR-02 | SM-14 | fault injection and directed test |
| HSR-10 | Each alarm shall be latched in its own clock domain, cross through its own synchroniser, and leave the IP as a dual-rail signal. | D | TSR-05 | SM-12 | fault injection and directed test |
| HSR-11 | EXTERNAL, SoC: monitor i_clk_apb, i_clk_axi and i_clk_serial for stop and wrong frequency with an independent reference. Alarm within 1 ms. | D | TSR-06 | SM-15 | SoC integration review and SoC level test |
| HSR-12 | EXTERNAL, SoC: monitor i_rst_n_apb, i_rst_n_axi, i_rst_n_serial and the three synchronised resets that the IP shall bring out. Alarm within 1 ms. | D | TSR-06 | SM-16 | SoC integration review and SoC level test |
| HSR-13 | EXTERNAL, SoC: run LBIST on the IP at each power-up before the first access. | D | TSR-05 | SM-17 | SoC integration review and SoC level test |
| HSR-14 | The existing checks of command fields and read length shall stay active in every configuration. | D | TSR-02 | SM-02, SM-03 | regression tests of the IP |
| HSR-15 | With PARA_ASIL_TARGET 0 the IP shall behave cycle for cycle like the present RTL. | D | TSR-07 | IP | regression and equivalence check |
| HSR-16 | Software shall be able to inject one error before the detector of each mechanism in the IP and to read its alarm back. The injection shall be one shot, need a key, be refused while a transfer runs, and never change a functional value. | D | TSR-05 | SM-12 | fault injection and directed test |

## 6. Safety mechanisms

### Lockstep rules

| Lockstep | Clock | Logic inside |
|---|---|---|
| SM-06 | `i_clk_serial` | arbiter, XIP serial block, `m_qspi_eng_route`, engine without the pad sampler, serial part of `m_qspi_indirect` |
| SM-10A | `i_clk_axi` | `m_qspi_axi_xip`, `m_qspi_xip_rsp_pack` |
| SM-10B | `i_clk_apb` | `m_qspi_apb_decode`, APB part of `m_qspi_indirect` |

1. One clock domain, no synchroniser inside, and only inputs and outputs of that domain.
2. The main copy gets its inputs directly and drives the function without delay.
3. The second copy gets every input 2 cycles later.
4. The comparator delays the main outputs by 2 cycles, so both sides show the same cycle.
5. The reset of the second copy is released 2 cycles later, and the compare starts after that.
6. A word from a FIFO is compared only while its valid flag is set, because the FIFO output can still settle when the FIFO is empty.

Mailboxes, FIFOs, synchronisers, capture logic and pad muxes stay outside. They are covered by SM-04, SM-05, SM-07, SM-13 and SM-14.

SM-15, SM-16 and SM-17 are external; see section 2.

### Start-up test by software

1. Tell the SoC fault manager that a test starts, and check that no alarm is active.
2. Write the key, set one bit of `ERR_INJ`, and start a read that uses the checker.
3. Read the alarm status and both alarm rails within the sum of FDTI and FRTI.
4. Clear the status, run a good transfer, and repeat for the next checker.
5. Lock the injection again. A missing alarm means that the checker is lost.

For SM-06, SM-10A and SM-10B repeat the test for each group of compared signals. The register names are proposals; the CSR map does not contain them yet (OI-08). SM-02 and SM-03 have no injection today; REC-16 adds it.

| ID | Name | Type | Principle | Alarm | DC RF | DC latent | FDTI + FRTI (ms) | FTTI (ms) | Coverage basis | Confidence |
|---|---|---|---|---|---|---|---|---|---|---|
| SM-02 | XIP short read check | plausibility check | A read that ends with bytes missing is marked, and the burst ends with SLVERR. | SLVERR | 60.00 % | 60.00 % | 0.011 | 10 | low: sees missing bytes before the response FIFO only; a detected fault latches an alarm or error, so it is not latent | assumed |
| SM-03 | Command legality check | plausibility check | An illegal command field is refused before chip select falls. | sticky fl_err, SLVERR for XIP | 10.00 % | 10.00 % | 0.011 | 10 | about 17 of the 143 command bits can become illegal, so 10 % is claimed; a detected fault latches an alarm or error, so it is not latent | assumed |
| SM-04 | Word EDC with sequence | information redundancy | CRC-8 over each 32-bit word, its flags and a sequence count that both sides keep. It crosses the FIFO with the word. | alm_edc_*, SLVERR or PSLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, information redundancy: high; the count finds lost, repeated and swapped words; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-05 | Command and configuration CRC | information redundancy | CRC-16 with each command, configuration and status bundle. Commands are checked before chip select falls; the AXI copy of the configuration is checked all the time and sent again every millisecond. | alm_crc_*, command refused | 99.00 % | 99.00 % | 1.11 | 10 | ISO 26262-5 Annex D, information redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-06 | Serial domain lockstep (DCLS) | hardware redundancy | Second copy of the arbiter, XIP serial block, engine and serial status flops, all in i_clk_serial. Its inputs are 2 cycles late; the main outputs are delayed by 2 cycles only for the compare. | alm_dcls_ser, chip select released | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-07 | Transaction watchdogs | temporal monitoring | Ends an AXI burst or an indirect command that exceeds a programmed time, 5 ms at most. | alm_wdt_*, SLVERR | 90.00 % | 90.00 % | 5.1 | 10 | ISO 26262-5 Annex D, time monitoring: medium; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-08 | CSR parity | information redundancy | One parity bit for each register byte, checked every cycle. | alm_csr_par | 60.00 % | 60.00 % | 0.011 | 10 | ISO 26262-5 Annex D, one-bit redundancy: low; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-09 | CSR shadow copy | information redundancy | Inverted copy of each register, compared every cycle. | alm_csr_shadow | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, block replication: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-10A | AXI domain lockstep (DCLS) | hardware redundancy | Second copy of u_axi_xip and u_xip_rsp_pack, all in i_clk_axi, with the same 2 cycle offset. | alm_dcls_axi, SLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-10B | APB domain lockstep (DCLS) | hardware redundancy | Second copy of u_apb_decode and of the APB part of u_indirect, all in i_clk_apb, with the same 2 cycle offset. | alm_dcls_apb, PSLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-11 | Bus EDC | information redundancy | Codes on the AXI and APB address and data. The write code is checked behind the CSR access registers, and the held APB address is compared with the bus address; the read code is checked by the bus manager. | alm_bus_edc | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, information redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-12 | Alarm collector with self-test | self-test | Latches every alarm, drives a dual-rail output, and lets software inject one error into each checker at start-up. | o_safety_alarm_p/n | 0.00 % | 90.00 % | 51 | n/a | one injection for each checker and alarm | assumed |
| SM-13 | Duplicate capture | hardware redundancy | Two samplers take each input pad at the same edge of i_clk_serial. The first feeds both lockstep copies; the second is only compared with it. | alm_capture, SLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-14 | Pad output monitor | output monitoring | Compares SCLK, CS, IO and OE behind the pad mux with the engine flops while a command runs. | alm_pad | 90.00 % | 90.00 % | 0.011 | 10 | ISO 26262-5 Annex D, monitored outputs: medium here, because it works only while a command runs; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-15 | External clock monitor (at integration, AOU-04) | monitoring (external) | EXTERNAL: built by the SoC integrator, not part of this IP. Checks i_clk_apb, i_clk_axi and i_clk_serial for stop and frequency against an independent clock (AOU-04). | SoC clock alarm, not through the IP | 90.00 % | 90.00 % | 2 | 10 | ISO 26262-5 Annex D, clock monitoring: medium; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-16 | External reset monitor (at integration, AOU-05) | monitoring (external) | EXTERNAL: built by the SoC integrator, not part of this IP. Checks the three reset inputs and the three synchronised resets for an unexpected level (AOU-05). | SoC reset alarm, not through the IP | 90.00 % | 90.00 % | 2 | 10 | ISO 26262-5 Annex D, reset monitoring: medium; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-17 | External start-up LBIST (at integration, AOU-06) | self-test (external) | EXTERNAL: built by the SoC integrator, not part of this IP. Logic self-test of the IP at each power-up before the first access (AOU-06). | SoC self-test result | 0.00 % | 90.00 % | 101 | n/a | stuck-at coverage target of the test insertion | assumed |

> **Note:** Mechanisms under `At integration` are implemented outside this element, by the integrator, and are credited in the metrics, score and verdict. The credit is valid only when the integrator fulfils the named Assumption of Use; `Element alone` shows the result without it. Their hardware, failure rate and area are not in this FMEDA.

| ID | Mechanism at integration | Assumption of Use | Text |
|---|---|---|---|
| SM-15 | External clock monitor | AOU-04 | The IP has no clock monitor. The SoC monitors i_clk_apb, i_clk_axi and i_clk_serial at the clock pins of the IP for stop and for a frequency outside the allowed range. The reference clock is independent of the three clocks. The alarm is raised within 1 ms and goes straight to the SoC fault manager, never through the IP. It covers at least 90 % of the clock faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. |
| SM-16 | External reset monitor | AOU-05 | The IP has no reset monitor. The SoC monitors i_rst_n_apb, i_rst_n_axi and i_rst_n_serial and the three synchronised resets, which the IP brings out as observation outputs when PARA_ASIL_TARGET is 1 or 2. A reset that is active without a request, or stays inactive after a request, raises an alarm within 1 ms that does not pass through the IP. It covers at least 90 % of the reset faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. |
| SM-17 | External start-up LBIST | AOU-06 | The SoC runs LBIST on the IP at each power-up before the first access, with a stuck-at coverage of at least 90 % and within 100 ms. The software then injects one error into each checker and reads the alarm back (HSR-16). |

### Evidence of the coverage

A mechanism that runs only at start-up or on demand gets no credit for transient faults.

| ID | Name | Runs | DC permanent | DC transient | DC latent | Method | Formula or basis | Campaigns | Confidence |
|---|---|---|---|---|---|---|---|---|---|
| SM-02 | XIP short read check | continuous | 60.00 % | 60.00 % | 60.00 % | expert | low: sees missing bytes before the response FIFO only; a detected fault latches an alarm or error, so it is not latent | - | assumed |
| SM-03 | Command legality check | continuous | 10.00 % | 10.00 % | 10.00 % | expert | about 17 of the 143 command bits can become illegal, so 10 % is claimed; a detected fault latches an alarm or error, so it is not latent | - | assumed |
| SM-04 | Word EDC with sequence | continuous | 99.00 % | 99.00 % | 99.00 % | formula | CRC-8 (x^8 + x^2 + x + 1) over at most 49 bits of word, flags, count and code: every error of 1 to 3 bits is found (enumerated), other errors with 1 - 1/256 = 99.6 %; 99 % is claimed, and 99.9 % for upsets, of which at most one in ten changes more than 3 bits (assumed) | FI-01 | literature |
| SM-05 | Command and configuration CRC | continuous | 99.00 % | 99.00 % | 99.00 % | formula | CRC-16 (x^16 + x^12 + x^5 + 1) over at most 167 bits: every error of 1 to 3 bits is found (enumerated), other errors with 1 - 2^-16; 99 % is claimed, and 99.9 % for upsets | FI-02 | literature |
| SM-06 | Serial domain lockstep (DCLS) | continuous | 99.00 % | 99.00 % | 99.00 % | expert | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | FI-03 | literature |
| SM-07 | Transaction watchdogs | continuous | 90.00 % | 90.00 % | 90.00 % | expert | ISO 26262-5 Annex D, time monitoring: medium; a detected fault latches an alarm or error, so it is not latent | FI-07 | literature |
| SM-08 | CSR parity | continuous | 60.00 % | 60.00 % | 60.00 % | expert | ISO 26262-5 Annex D, one-bit redundancy: low; a detected fault latches an alarm or error, so it is not latent | - | literature |
| SM-09 | CSR shadow copy | continuous | 99.00 % | 99.00 % | 99.00 % | expert | ISO 26262-5 Annex D, block replication: high; a detected fault latches an alarm or error, so it is not latent | FI-06 | literature |
| SM-10A | AXI domain lockstep (DCLS) | continuous | 99.00 % | 99.00 % | 99.00 % | expert | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | FI-04 | literature |
| SM-10B | APB domain lockstep (DCLS) | continuous | 99.00 % | 99.00 % | 99.00 % | expert | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | FI-10 | literature |
| SM-11 | Bus EDC | continuous | 99.00 % | 99.00 % | 99.00 % | expert | ISO 26262-5 Annex D, information redundancy: high; a detected fault latches an alarm or error, so it is not latent | FI-09 | literature |
| SM-12 | Alarm collector with self-test | startup | 0.00 % | 0.00 % | 90.00 % | expert | one injection for each checker and alarm | - | assumed |
| SM-13 | Duplicate capture | continuous | 99.00 % | 99.00 % | 99.00 % | expert | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | FI-05 | literature |
| SM-14 | Pad output monitor | continuous | 90.00 % | 90.00 % | 90.00 % | expert | ISO 26262-5 Annex D, monitored outputs: medium here, because it works only while a command runs; a detected fault latches an alarm or error, so it is not latent | - | literature |
| SM-15 | External clock monitor | continuous | 90.00 % | 90.00 % | 90.00 % | expert | ISO 26262-5 Annex D, clock monitoring: medium; a detected fault latches an alarm or error, so it is not latent | FI-08 | literature |
| SM-16 | External reset monitor | continuous | 90.00 % | 90.00 % | 90.00 % | expert | ISO 26262-5 Annex D, reset monitoring: medium; a detected fault latches an alarm or error, so it is not latent | - | literature |
| SM-17 | External start-up LBIST | startup | 0.00 % | 0.00 % | 90.00 % | expert | stuck-at coverage target of the test insertion | - | assumed |

### Error injection for software tests in silicon

Software uses these controls on the real chip to prove that each mechanism still detects an error and that its alarm arrives. Scope `detector`: the error enters before the check. Scope `alarm`: only the alarm is forced, so the detector stays untested.

| ID | Mechanism | State | Scope | Software control | Injected error | Expected reaction | Return to normal | Guard against unintended use | Hardware, evidence or reason |
|---|---|---|---|---|---|---|---|---|---|
| SM-02 | XIP short read check | absent | - | - | - | - | - | - | - |
| SM-03 | Command legality check | absent | - | - | - | - | - | - | - |
| SM-04 | Word EDC with sequence | planned | detector | ERR_INJ.edc_apb, edc_ser, edc_axi | inverts one check bit after generation in the chosen direction | alm_edc_*, SLVERR or PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in the EDC blocks; controls in u_err_inj |
| SM-05 | Command and configuration CRC | planned | detector | ERR_INJ.crc_cmd, crc_cfg, crc_xip | inverts one CRC bit after generation; the command is refused, so chip select stays high | alm_crc_*, command refused and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in the CRC blocks; controls in u_err_inj |
| SM-06 | Serial domain lockstep (DCLS) | planned | detector | ERR_INJ.dcls_ser | inverts one comparator input of the chosen signal group | alm_dcls_ser, chip select released and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in u_dcls_ser comparator; controls in u_err_inj |
| SM-07 | Transaction watchdogs | planned | detector | ERR_INJ.wdt_axi, wdt_apb | loads a limit of a few cycles for the next transfer | alm_wdt_*, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | mux in the watchdogs; controls in u_err_inj |
| SM-08 | CSR parity | planned | detector | ERR_INJ.csr | inverts one stored parity bit | alm_csr_par and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in the CSR parity; controls in u_err_inj |
| SM-09 | CSR shadow copy | planned | detector | ERR_INJ.csr | inverts one bit of the shadow copy at the compare | alm_csr_shadow and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in the CSR shadow copy; controls in u_err_inj |
| SM-10A | AXI domain lockstep (DCLS) | planned | detector | ERR_INJ.dcls_axi | inverts one comparator input of the chosen signal group | alm_dcls_axi, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in u_dcls_axi comparator; controls in u_err_inj |
| SM-10B | APB domain lockstep (DCLS) | planned | detector | ERR_INJ.dcls_apb | inverts one comparator input of the chosen signal group | alm_dcls_apb, PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in u_dcls_apb comparator; controls in u_err_inj |
| SM-11 | Bus EDC | planned | detector | ERR_INJ.bus_edc | inverts one bit of the received code, of the held address at the compare, or of the read code sent to the manager | alm_bus_edc and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in u_bus_edc; controls in u_err_inj |
| SM-12 | Alarm collector with self-test | planned | detector | ERR_INJ.all fields, one after the other | an error at each checker, so that each alarm input and both rails are seen | o_safety_alarm_p/n | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | u_err_inj; controls in u_err_inj |
| SM-13 | Duplicate capture | planned | detector | ERR_INJ.capture | inverts one bit of the second sample at the compare | alm_capture, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in u_capture_dup; controls in u_err_inj |
| SM-14 | Pad output monitor | planned | detector | ERR_INJ.pad | inverts one monitored bit at the compare during a test command | alm_pad and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in u_pad_mon; controls in u_err_inj |
| SM-15 | External clock monitor | by the integrator | - | - | - | SoC clock alarm, not through the IP | - | - | AOU-04 |
| SM-16 | External reset monitor | by the integrator | - | - | - | SoC reset alarm, not through the IP | - | - | AOU-05 |
| SM-17 | External start-up LBIST | by the integrator | - | - | - | SoC self-test result | - | - | AOU-06 |

Software test sequence, for each row: bring the element into the state that the guard requires, clear the status, activate the control, wait for the expected reaction within FDTI + FRTI, then return to normal and check that no alarm is left. A missing reaction is a failure of the mechanism.

| ID | Activate | Check | Return to normal |
|---|---|---|---|
| SM-04 | ERR_INJ.edc_apb, edc_ser, edc_axi | alm_edc_*, SLVERR or PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-05 | ERR_INJ.crc_cmd, crc_cfg, crc_xip | alm_crc_*, command refused and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-06 | ERR_INJ.dcls_ser | alm_dcls_ser, chip select released and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-07 | ERR_INJ.wdt_axi, wdt_apb | alm_wdt_*, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-08 | ERR_INJ.csr | alm_csr_par and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-09 | ERR_INJ.csr | alm_csr_shadow and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-10A | ERR_INJ.dcls_axi | alm_dcls_axi, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-10B | ERR_INJ.dcls_apb | alm_dcls_apb, PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-11 | ERR_INJ.bus_edc | alm_bus_edc and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-12 | ERR_INJ.all fields, one after the other | o_safety_alarm_p/n | the bit clears itself; software clears the status and runs a good transfer |
| SM-13 | ERR_INJ.capture | alm_capture, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-14 | ERR_INJ.pad | alm_pad and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |

### Mechanisms found in the RTL

| ID | Name | State in the RTL | Evidence | Note |
|---|---|---|---|---|
| SM-02 | XIP short read check | partial | m_qspi_xip_serial.sv:78, m_qspi_xip_serial.sv:120, m_qspi_xip_rsp_pack.sv:130, m_qspi_xip_rsp_pack.sv:164 | no check of data, address or of words lost after the FIFO; no error injection |
| SM-03 | Command legality check | partial | m_qspi_controller_engine.sv:322, m_qspi_controller_engine.sv:1057 | a wrong but legal opcode or address is accepted; no error injection |
| SM-04 | Word EDC with sequence | absent | - |  |
| SM-05 | Command and configuration CRC | absent | - |  |
| SM-06 | Serial domain lockstep (DCLS) | absent | - |  |
| SM-07 | Transaction watchdogs | absent | - |  |
| SM-08 | CSR parity | absent | - |  |
| SM-09 | CSR shadow copy | absent | - |  |
| SM-10A | AXI domain lockstep (DCLS) | absent | - |  |
| SM-10B | APB domain lockstep (DCLS) | absent | - |  |
| SM-11 | Bus EDC | absent | - |  |
| SM-12 | Alarm collector with self-test | absent | - |  |
| SM-13 | Duplicate capture | absent | - |  |
| SM-14 | Pad output monitor | absent | - |  |
| SM-15 | External clock monitor | external | - |  |
| SM-16 | External reset monitor | external | - |  |
| SM-17 | External start-up LBIST | external | - |  |

### Answers to the mechanism candidates of the RTL scan

| ID | Answer |
|---|---|
| SC-001 | No safety mechanism: software sets interrupt flags for a driver test; no hardware fault is injected. |
| SC-002 | No safety mechanism: refuses a role change while the IP is busy; it does not detect a hardware fault. |
| SC-003 | No safety mechanism: range and protocol check of the AXI request, a function of the IP; its own logic is not checked. |
| SC-004 | No safety mechanism: edge detection of the interrupt test in SC-001. |
| SC-005 | No safety mechanism: register bits of the interrupt test in SC-001. |

### Protection of each block (CFG-4)

| Block | State | Protected by | Failure modes without a mechanism |
|---|---|---|---|
| m_qspi/own logic, status synchronisers | covered | SM-07 | - |
| m_qspi/u_cfg_send | covered | SM-05, SM-07 | - |
| m_qspi/u_apb_decode | covered | SM-10B, SM-11 | - |
| m_qspi/u_fifo_route | covered | SM-04, SM-07 | - |
| m_qspi/u_sts_irq | partly covered | SM-07 | FM-017, FM-018, FM-019, FM-020 |
| m_qspi/u_csr_qspi | covered | SM-09, SM-11 | - |
| m_qspi/u_indirect | covered | SM-03, SM-05, SM-07, SM-10B | - |
| m_qspi/u_axi_xip | covered | SM-03, SM-07, SM-10A, SM-11 | - |
| m_qspi/u_xip_rsp_pack | covered | SM-07, SM-10A | - |
| m_qspi/u_xip_serial | covered | SM-02, SM-06 | - |
| m_qspi/u_arb | covered | SM-03, SM-06, SM-07 | - |
| m_qspi/u_eng_route | covered | SM-06 | - |
| m_qspi/u_controller_engine | covered | SM-06, SM-13 | - |
| m_qspi/u_rst_sync | covered | SM-07, SM-16 | - |
| m_qspi/u_tgt_cfg | covered | SM-14 | - |
| m_qspi/u_pin_mux | covered | SM-14 | - |
| m_qspi/u_fifo_level | covered | SM-07 | - |
| m_qspi/u_dma_tx_req, u_dma_rx_req | covered | SM-07 | - |
| m_qspi/u_ctrl_event_sync | NOT covered | - | FM-071, FM-072 |
| m_qspi/u_ctrl_tx_fifo/u_afifo_wr | covered | SM-04, SM-07 | - |
| m_qspi/u_ctrl_tx_fifo/u_mem | covered | SM-04 | - |
| m_qspi/u_ctrl_tx_fifo/u_afifo_rd | covered | SM-04, SM-07 | - |
| m_qspi/u_ctrl_tx_fifo/u_rd_gray_sync, u_wr_gray_sync | covered | SM-04, SM-07 | - |
| m_qspi/u_ctrl_tx_fifo/own logic, level flags | covered | SM-07 | - |
| m_qspi/u_ctrl_rx_fifo/u_afifo_wr | covered | SM-04, SM-07 | - |
| m_qspi/u_ctrl_rx_fifo/u_mem | covered | SM-04 | - |
| m_qspi/u_ctrl_rx_fifo/u_afifo_rd | covered | SM-04, SM-07 | - |
| m_qspi/u_ctrl_rx_fifo/u_rd_gray_sync, u_wr_gray_sync | covered | SM-04, SM-07 | - |
| m_qspi/u_ctrl_rx_fifo/own logic, level flags | covered | SM-04, SM-07 | - |
| m_qspi/u_cdc/u_xip_rsp_fifo/u_afifo_wr | covered | SM-04, SM-07 | - |
| m_qspi/u_cdc/u_xip_rsp_fifo/u_mem | covered | SM-04 | - |
| m_qspi/u_cdc/u_xip_rsp_fifo/u_afifo_rd | covered | SM-04, SM-07 | - |
| m_qspi/u_cdc/u_xip_rsp_fifo/u_rd_gray_sync, u_wr_gray_sync | covered | SM-04, SM-07 | - |
| m_qspi/u_cdc/u_xip_rsp_fifo/own logic, level flags | covered | SM-04, SM-07 | - |
| m_qspi/u_cfg_mailbox_axi | covered | SM-03, SM-05, SM-07 | - |
| m_qspi/u_ctrl_mailbox_serial | covered | SM-03, SM-05, SM-07 | - |
| m_qspi/u_cdc/u_indirect_cmd_mailbox | covered | SM-03, SM-05, SM-07 | - |
| m_qspi/u_cdc/u_xip_req_mailbox | covered | SM-03, SM-05, SM-07 | - |
| m_qspi/u_cdc/u_indirect_rsp_mailbox | covered | SM-05, SM-07 | - |
| m_qspi/target role blocks | not safety related | - | - |
| m_qspi/clock and reset distribution | covered | SM-04, SM-05, SM-06, SM-09, SM-10A, SM-15, SM-16 | - |
| m_qspi/u_ctrl_tx_fifo/EDC bits | safety mechanism | - | - |
| m_qspi/u_ctrl_rx_fifo/EDC bits | safety mechanism | - | - |
| m_qspi/u_cdc/u_xip_rsp_fifo/EDC bits | safety mechanism | - | - |
| m_qspi/u_edc_apb | safety mechanism | - | - |
| m_qspi/u_edc_serial | safety mechanism | - | - |
| m_qspi/u_edc_axi | safety mechanism | - | - |
| m_qspi/u_crc_apb | safety mechanism | - | - |
| m_qspi/u_crc_axi | safety mechanism | - | - |
| m_qspi/u_crc_serial | safety mechanism | - | - |
| m_qspi/u_cdc/CRC bits of the mailboxes | safety mechanism | - | - |
| m_qspi/u_dcls_ser copy | safety mechanism | - | - |
| m_qspi/u_dcls_ser input delay | safety mechanism | - | - |
| m_qspi/u_dcls_ser comparator | safety mechanism | - | - |
| m_qspi/u_wdt_axi | safety mechanism | - | - |
| m_qspi/u_wdt_apb | safety mechanism | - | - |
| m_qspi/CSR shadow copy | safety mechanism | - | - |
| m_qspi/u_dcls_axi copy | safety mechanism | - | - |
| m_qspi/u_dcls_axi input delay | safety mechanism | - | - |
| m_qspi/u_dcls_axi comparator | safety mechanism | - | - |
| m_qspi/u_dcls_apb copy | safety mechanism | - | - |
| m_qspi/u_dcls_apb input delay | safety mechanism | - | - |
| m_qspi/u_dcls_apb comparator | safety mechanism | - | - |
| m_qspi/u_bus_edc | safety mechanism | - | - |
| m_qspi/u_capture_dup | safety mechanism | - | - |
| m_qspi/u_pad_mon | safety mechanism | - | - |
| m_qspi/u_fault | safety mechanism | - | - |
| m_qspi/u_err_inj | safety mechanism | - | - |

### Protection of each data route (CFG-4)

**R1 XIP request to the engine**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC bus managers | u_axi_xip | SM-11 |  |
| u_axi_xip | u_xip_req_mailbox | SM-05 |  |
| u_xip_req_mailbox | u_xip_serial | SM-05 |  |
| u_xip_serial | u_arb | SM-06 |  |
| u_arb | u_controller_engine | SM-06 |  |
| u_controller_engine | u_pin_mux | SM-14 |  |
| u_pin_mux | External serial flash | UNPROTECTED | outside the IP: board, pads and flash (AOU-03, AOU-08) |

**R2 XIP read data**

| From | To | Protected by | Note |
|---|---|---|---|
| External serial flash | u_controller_engine | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03). Behind the pad, SM-13 covers the sampler inside u_controller_engine |
| u_controller_engine | u_xip_serial | SM-06 |  |
| u_xip_serial | u_afifo_wr | SM-04 |  |
| u_afifo_wr | u_mem | SM-04 |  |
| u_mem | u_afifo_rd | SM-04 |  |
| u_afifo_rd | u_xip_rsp_pack | SM-04 |  |
| u_xip_rsp_pack | u_axi_xip | SM-10A, SM-11 |  |
| u_axi_xip | SoC bus managers | SM-11 |  |

**R3 Indirect command**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC bus managers | u_apb_decode | SM-11 |  |
| u_apb_decode | u_csr_qspi | SM-11, SM-10B |  |
| u_csr_qspi | u_indirect | SM-09 |  |
| u_indirect | u_indirect_cmd_mailbox | SM-05 |  |
| u_indirect_cmd_mailbox | u_arb | SM-05 |  |
| u_arb | u_controller_engine | SM-06 |  |
| u_controller_engine | u_pin_mux | SM-14 |  |
| u_pin_mux | External serial flash | UNPROTECTED | outside the IP: board, pads and flash (AOU-03, AOU-08) |

**R4 Indirect write data**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC bus managers | u_apb_decode | SM-11 |  |
| u_apb_decode | u_fifo_route | SM-04 |  |
| u_fifo_route | u_afifo_wr | SM-04 |  |
| u_afifo_wr | u_mem | SM-04 |  |
| u_mem | u_afifo_rd | SM-04 |  |
| u_afifo_rd | u_controller_engine | SM-04 |  |
| u_controller_engine | u_pin_mux | SM-14 |  |
| u_pin_mux | External serial flash | UNPROTECTED | outside the IP: board, pads and flash (AOU-03, AOU-08) |

**R5 Indirect read data**

| From | To | Protected by | Note |
|---|---|---|---|
| External serial flash | u_controller_engine | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03). Behind the pad, SM-13 covers the sampler inside u_controller_engine |
| u_controller_engine | u_afifo_wr | SM-04 |  |
| u_afifo_wr | u_mem | SM-04 |  |
| u_mem | u_afifo_rd | SM-04 |  |
| u_afifo_rd | u_fifo_route | SM-04 |  |
| u_fifo_route | u_apb_decode | SM-04 |  |
| u_apb_decode | SoC bus managers | SM-11 |  |

**R6 Configuration to the AXI domain**

| From | To | Protected by | Note |
|---|---|---|---|
| u_csr_qspi | u_cfg_mailbox_axi | SM-05 |  |
| u_cfg_mailbox_axi | u_axi_xip | SM-05 |  |

## 7. Dependent failure analysis

| ID | Class | Initiator | Redundancy | Elements | Coupling | Avoid or control | Mechanisms | Measure checked against the same initiator | Verification | Result |
|---|---|---|---|---|---|---|---|---|---|---|
| DFI-01 | clock source and tree | Common clock | SM-06, SM-10A, SM-10B, SM-13 | each lockstep pair SM-06, SM-10A, SM-10B; both captures of SM-13 | one clock for main and copy | copy runs 2 cycles late; external clock monitor SM-15 (AOU-04) | SM-15 | the monitor runs from an independent clock, so a stopped clock of the IP does not stop it | stop and slow each clock in simulation; review of the clock tree | open until the integrator confirms AOU-04 |
| DFI-02 | reset | Common reset | SM-06, SM-10A, SM-10B | each lockstep pair | one synchronised reset for both | separate reset synchroniser for the copy, released 2 cycles later; external reset monitor SM-16 (AOU-05) | SM-16 | the monitor belongs to the SoC and does not use the resets of the IP | pull each reset branch in simulation; review of the reset tree | open until the integrator confirms AOU-05 |
| DFI-03 | supply voltage | Common supply and temperature | SM-06, SM-10A, SM-10B, SM-09, SM-13 | each lockstep pair | one supply domain | 2 cycle offset; supply and temperature monitor in the SoC (AOU-07) | - | - | review of the safety manual of the SoC | open until the integrator confirms AOU-07 |
| DFI-04 | short circuit between signals | Short circuit between adjacent cells | SM-06, SM-10A, SM-10B, SM-13 | each lockstep pair; both captures of SM-13 | adjacent cells, shared routing | separate regions in the floorplan | - | - | distance check of the two regions in the layout | open, no layout exists |
| DFI-05 | shared bus or resource | Shared input value | SM-06, SM-10A, SM-10B | each lockstep pair | both copies use the same synchronised value | each such value carries its own code (SM-04, SM-05) or is compared (SM-13); a separate synchroniser for each copy would cause false alarms | SM-05 | the code is made before the synchroniser and checked behind it | bit flip in each shared input group | covered as in the FMEDA; not measured |
| DFI-06 | test and debug logic | Scan mode active in operation | SM-06, SM-10A, SM-10B, SM-04, SM-05, SM-09, SM-13 | all clocks and resets | i_scan_mode switches every domain reset and the target clocks (m_qspi_reset_sync.sv:70) | tie-off of the integrator (AOU-12) | - | - | request the scan mode in operation in the SoC simulation | open until the integrator confirms AOU-12 |
| DFI-08 | shared bus or resource | Shared alarm collector | SM-12 | all checkers and u_fault | one collector for all alarms | dual-rail output, start-up injection SM-12; SLVERR is a second path | - | - | stuck alarm input and stuck rail in simulation | open, the collector is not in the RTL |
| DFI-09 | shared bus or resource | Shared pads | SM-13 | both captures of SM-13 | the same input pads | image CRC or ECC (AOU-03) | - | - | wrong pad value in simulation with an image CRC | open until the integrator confirms AOU-03 |
| DFI-10 | shared bus or resource | Fault in the excluded target blocks | SM-14 | u_target_engine, u_sts_irq, u_pin_mux, u_fifo_level | the target shares the interrupt causes, the pads and the inputs of u_fifo_level with the controller | u_sts_irq accepts the frame events only when the target was enabled 2 cycles before (BUG-055); the pad drive is gated by u_tgt_cfg; u_fifo_level selects the pointers by the role | - | - | TC_TOP_TGT_FAULT: faults forced in the target engine | function shown by test for BUG-055; no coverage measured |
| DFI-11 | clock glitch | Short pulse on a clock | SM-06, SM-10A, SM-10B | each lockstep pair | one pulse reaches both copies | 2 cycles between the copies, so the pulse meets different states | - | - | short clock pulse in the gate-level simulation with delays | open, no netlist with the copies exists |
| DFI-12 | common configuration | Common configuration registers | SM-06, SM-10A, SM-10B | each lockstep pair | a wrong register bit drives both copies in the same way | parity (SM-08) or inverted copy (SM-09) of each register, and the bundle code SM-05 | SM-05 | the code is made in the APB domain and checked in the other domain, outside each lockstep | flip each register bit in simulation | open, the checks are not in the RTL |
| DFI-13 | latch-up or local heating | Latch-up or local heating | SM-06, SM-10A, SM-10B | each lockstep pair | adjacent cells | distance in the floorplan (DFI-04), temperature monitor of the SoC (AOU-07) | - | - | layout review | open, no layout exists |
| DFI-14 | shared bus or resource | One pointer synchroniser for all users | SM-04 | u_rd_gray_sync, u_wr_gray_sync; FIFO flags, level flags, u_fifo_level | since version 0.20 a wrong pointer copy changes the flag and the level in the same way, so software cannot use one to check the other | the sequence count of SM-04 does not use the pointers; the code generator and the checker keep it | - | - | flip and hold each synchroniser bit in simulation (FI-01) | covered as in the FMEDA; not measured |

## 8. FMEDA results

### Sensitivity of the result

| Check | CFG-3, limit 90 % | CFG-4, limit 99 % |
|---|---|---|
| SPFM as counted by the method, permanent / transient | 95.0 % / 98.7 % | 99.4 % / 99.7 % |
| Without the SoC part (CFG-3N, CFG-4N) | 94.8 % / 98.7 % | 99.3 % / 99.7 % |
| SPFM over the functional logic alone | 91.5 % / 97.6 % | **98.5 %** / 99.2 % |
| Every coverage capped at 99 % | 95.0 % / 98.5 % | 99.4 % / 99.5 % |
| Lockstep coverage 97 % in place of 99 % | 94.8 % / 98.4 % | 99.2 % / 99.5 % |
| Lockstep coverage 95 % in place of 99 % | 94.5 % / 98.2 % | **98.9 %** / 99.3 % |
| Lockstep coverage 97 %, and without the SoC part | 94.6 % / 98.4 % | 99.0 % / 99.5 % |

Bold values miss the limit. Values are rounded down.

**The verdict of CFG-4 depends on the safe fractions.** With no safe faults at all, it reaches 98.8 % and fails ASIL D; CFG-3 still passes ASIL B. The safe fractions rest on the structure of the RTL and on an expert estimate of the shares, so fault injection has to confirm them.

**The ASIL B set has a margin of 5.0 points.** The first proposal (CFG-2A) now misses the limit; it had 90.0 % in version 0.3. The AXI lockstep SM-10A (REC-15) gives the margin. The steps and the next options:

| Set | SPFM permanent / transient | Without the SoC part | Functional logic alone | Area |
|---|---|---|---|---|
| CFG-2A, without SM-10A | **89.6 %** / 94.0 % | **89.4 %** / 94.0 % | **83.7 %** / 91.2 % | 47 % |
| CFG-3, with SM-10A | 95.0 % / 98.7 % | 94.8 % / 98.7 % | 91.5 % / 97.6 % | 64 % |
| CFG-3 with SM-11 (not selected) | 97.3 % / 99.7 % | 97.1 % / 99.7 % | 94.6 % / 99.2 % | 66 % |
| CFG-3 with SM-10B (not selected) | 95.7 % / 98.9 % | 95.6 % / 98.9 % | 91.9 % / 97.6 % | 77 % |

The largest residual rate of CFG-3 is an upset in the CSR access registers (FM-027). SM-11 covers it, but only target 2 has SM-11.

The method counts the hardware of the mechanisms as safety related, and that hardware has no single-point faults, so it raises the SPFM. The rows for the functional logic alone leave it out (OI-07).

### Transients of combinational logic

Their rate is unknown and is not in the result (OI-13). A sweep of the rate shows that CFG-3 keeps its verdict up to about 4,800 FIT for each million gates, and CFG-4 up to about 3,200 FIT. Above that the PMHF limit fails first. The sweep covers the blocks that have rows for transient faults; blocks without flops are left out, so the real limit is lower.

Limits for ASIL D: SPFM >= 99 %, LFM >= 90 %, PMHF < 1 FIT (10 % share of the item target).

Selected configuration, failure modes ranked by residual failure rate:

| Row | Block | Type | Failure mode | Lambda (FIT) | DC RF | Residual (FIT) |
|---|---|---|---|---|---|---|
| FM-057 | ENG | transient | Opcode, address, data or lane wrong | 0.21936 | 99.00 % | 0.002194 |
| FM-237 | FLVL | transient | Condition missing | 0.00432 | 60.00 % | 0.001728 |
| FM-235 | FLVL | transient | Word count wrong | 0.00736 | 60.00 % | 0.001472 |
| FM-025 | CSR | transient | Register bit wrong | 0.08415 | 99.00 % | 0.000842 |
| FM-018 | STS | transient | False done | 0.00080 | 0.00 % | 0.000800 |
| FM-241 | DMAREQ | transient | Request missing | 0.00200 | 60.00 % | 0.000800 |
| FM-059 | ENG | transient | Wrong phase, count or stuck state | 0.07813 | 99.00 % | 0.000781 |
| FM-035 | AXI | transient | Wrong address, length or command | 0.07590 | 99.00 % | 0.000759 |
| FM-049 | ARB | transient | Command bit wrong | 0.07030 | 99.00 % | 0.000703 |
| FM-072 | EVT | transient | Error event lost | 0.00675 | 0.00 % | 0.000675 |
| FM-041 | PACK | transient | Beat data or byte lane wrong | 0.05080 | 99.00 % | 0.000508 |
| FM-027 | CSR | transient | Address, write or read data wrong | 0.03672 | 99.00 % | 0.000367 |
| FM-037 | AXI | transient | Wrong RDATA, RID, RRESP or RLAST | 0.03163 | 99.00 % | 0.000316 |
| FM-111 | XF_MEM | transient | Stored bit wrong | 0.30268 | 99.90 % | 0.000303 |
| FM-083 | TXF_MEM | transient | Stored bit wrong | 0.27072 | 99.90 % | 0.000271 |

The complete tables are in the workbook.

### Result of each safety goal (CFG-4)

| Goal | Text | ASIL | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Limits (SPFM, LFM, PMHF) | Unused allowance | Own modes controlled | Verdict | Failed gates |
|---|---|---|---|---|---|---|---|---|---|---|---|
| SG-01 | The IP shall not deliver wrong read data without an indication. | D | 99.49 % | 99.77 % | 94.11 % | 0.0117 | >= 99 %, >= 90 %, < 1 FIT | 41.19 % | 99.47 % | PASS | - |
| SG-02 | The IP shall not send an unrequested or altered program or erase command to the flash without an indication. | D | 99.59 % | 99.82 % | 93.40 % | 0.0080 | >= 99 %, >= 90 %, < 1 FIT | 34.05 % | 99.57 % | PASS | - |
| SG-03 | The IP shall not block a bus or a command without an indication. | D | 99.73 % | 99.84 % | 93.78 % | 0.0071 | >= 99 %, >= 90 %, < 1 FIT | 37.86 % | 99.60 % | PASS | - |

Each safety goal is judged on its own and the weakest one decides. A goal counts all failure modes of the blocks that can violate it; modes without effect on it are safe faults. `Own modes controlled` leaves these safe faults out: a low value next to a PASS means that the logic of this goal is weak and only small compared with its blocks. `Unused allowance` is the part of the permitted uncovered failure rate that is still free.

### Result of each block (CFG-4)

A block without protection stays visible here, also when the total passes.

| Block | Name | SPFM perm. | SPFM trans. | Residual (FIT) | Part of all residual | Note |
|---|---|---|---|---|---|---|
| FLVL | u_fifo_level | 80.00 % | 80.00 % | 0.003426 | 18.51 % | below the target |
| ENG | u_controller_engine | 99.00 % | 99.00 % | 0.003179 | 17.18 % | - |
| CSR | u_csr_qspi | 99.00 % | 99.00 % | 0.001658 | 8.96 % | - |
| AXI | u_axi_xip | 99.00 % | 99.00 % | 0.001340 | 7.24 % | - |
| STS | u_sts_irq | 79.90 % | 77.00 % | 0.000974 | 5.26 % | below the target |
| DMAREQ | u_dma_tx_req, u_dma_rx_req | 80.00 % | 80.00 % | 0.000861 | 4.65 % | below the target |
| ARB | u_arb | 99.00 % | 99.00 % | 0.000770 | 4.16 % | - |
| EVT | u_ctrl_event_sync | 95.00 % | 95.00 % | 0.000711 | 3.84 % | below the target |
| PACK | u_xip_rsp_pack | 99.00 % | 99.00 % | 0.000662 | 3.57 % | - |
| XF_MEM | u_mem | 99.00 % | 99.84 % | 0.000603 | 3.25 % | - |
| TXF_MEM | u_mem | 99.00 % | 99.84 % | 0.000539 | 2.91 % | - |
| RXF_MEM | u_mem | 99.00 % | 99.84 % | 0.000539 | 2.91 % | - |
| RSTSYNC | u_rst_sync | 92.50 % | 92.50 % | 0.000317 | 1.71 % | below the target |
| CFGSEND | u_cfg_send | 95.20 % | 99.48 % | 0.000314 | 1.69 % | below the target |
| XIPSER | u_xip_serial | 99.00 % | 99.00 % | 0.000306 | 1.65 % | - |
| XIPMBX | u_xip_req_mailbox | 99.00 % | 99.86 % | 0.000261 | 1.40 % | - |
| INDMBX | u_indirect_cmd_mailbox | 99.00 % | 99.86 % | 0.000247 | 1.33 % | - |
| TOPGLUE | own logic, status synchronisers | 96.70 % | 96.70 % | 0.000209 | 1.12 % | below the target |
| CFGMBX | u_cfg_mailbox_axi | 99.00 % | 99.86 % | 0.000155 | 0.83 % | - |
| IND | u_indirect | 99.00 % | 99.86 % | 0.000126 | 0.67 % | - |
| TXF_SYN | u_rd_gray_sync, u_wr_gray_sync | 99.00 % | 99.00 % | 0.000105 | 0.56 % | - |
| RXF_SYN | u_rd_gray_sync, u_wr_gray_sync | 99.00 % | 99.00 % | 0.000105 | 0.56 % | - |
| XF_SYN | u_rd_gray_sync, u_wr_gray_sync | 99.00 % | 99.00 % | 0.000105 | 0.56 % | - |
| RXF_LVL | own logic, level flags | 99.12 % | 99.00 % | 0.000095 | 0.51 % | - |
| XF_LVL | own logic, level flags | 99.12 % | 99.00 % | 0.000095 | 0.51 % | - |
| FRT | u_fifo_route | 98.10 % | 99.60 % | 0.000088 | 0.47 % | below the target |
| TXF_WR | u_afifo_wr | 99.00 % | 99.00 % | 0.000087 | 0.47 % | - |
| RXF_WR | u_afifo_wr | 99.00 % | 99.00 % | 0.000087 | 0.47 % | - |
| XF_WR | u_afifo_wr | 99.00 % | 99.00 % | 0.000087 | 0.47 % | - |
| TXF_RD | u_afifo_rd | 99.00 % | 99.00 % | 0.000076 | 0.40 % | - |
| RXF_RD | u_afifo_rd | 99.00 % | 99.00 % | 0.000076 | 0.40 % | - |
| XF_RD | u_afifo_rd | 99.00 % | 99.00 % | 0.000076 | 0.40 % | - |
| CKTREE | clock and reset distribution | 98.10 % | - | 0.000067 | 0.35 % | below the target |
| TGTCFG | u_tgt_cfg | 99.00 % | 99.00 % | 0.000053 | 0.28 % | - |
| CTLMBX | u_ctrl_mailbox_serial | 99.00 % | 99.45 % | 0.000039 | 0.20 % | - |
| RSPMBX | u_indirect_rsp_mailbox | 99.00 % | 99.36 % | 0.000038 | 0.20 % | - |
| APBDEC | u_apb_decode | 99.00 % | 99.00 % | 0.000010 | 0.05 % | - |
| PINMUX | u_pin_mux | 90.00 % | - | 0.000006 | 0.03 % | below the target |
| ENGRT | u_eng_route | 99.00 % | 99.00 % | 0.000006 | 0.03 % | - |
| TXF_LVL | own logic, level flags | 95.00 % | - | 0.000003 | 0.01 % | below the target |
| TXF_EDC | EDC bits | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| RXF_EDC | EDC bits | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| XF_EDC | EDC bits | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| EDC_APB | u_edc_apb | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| EDC_SER | u_edc_serial | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| EDC_AXI | u_edc_axi | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| CRC_APB | u_crc_apb | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| CRC_AXI | u_crc_axi | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| CRC_SER | u_crc_serial | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| CRC_BITS | CRC bits of the mailboxes | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSS_COPY | u_dcls_ser copy | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSS_DLY | u_dcls_ser input delay | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSS_CMP | u_dcls_ser comparator | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| WDT_AXI | u_wdt_axi | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| WDT_APB | u_wdt_apb | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| CSRSHD | CSR shadow copy | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSA_COPY | u_dcls_axi copy | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSA_DLY | u_dcls_axi input delay | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSA_CMP | u_dcls_axi comparator | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSP_COPY | u_dcls_apb copy | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSP_DLY | u_dcls_apb input delay | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSP_CMP | u_dcls_apb comparator | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| BUSEDC | u_bus_edc | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| CAP2 | u_capture_dup | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| PADMON | u_pad_mon | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| FAULT | u_fault | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| ERRINJ | u_err_inj | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |

### Sensitivity of the verdict (CFG-4)

Verdict of CFG-4 with other inputs:

| Changed input | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Weakest goal | Verdict |
|---|---|---|---|---|---|---|
| As modelled | 99.49 % | 99.77 % | 93.40 % | 0.0117 | SG-02 | PASS |
| Equal shares for all failure modes of a block | 99.52 % | 99.71 % | 93.41 % | 0.0147 | SG-02 | PASS |
| No safe faults | 98.89 % | 99.21 % | 93.39 % | 0.0397 | SG-01 | FAIL |
| All base failure rates doubled | 99.49 % | 99.77 % | 93.40 % | 0.0234 | SG-02 | PASS |

Coverage of one mechanism that may be lost, as a fraction of its value, while every gate still passes. A mechanism that decides the verdict needs evidence first:

| Mechanism | Name | Coverage that may be lost | Meaning | Coverage method |
|---|---|---|---|---|
| SM-04 | Word EDC with sequence | 4.15 % | DECIDES THE VERDICT | formula |
| SM-06 | Serial domain lockstep (DCLS) | 4.61 % | DECIDES THE VERDICT | expert |
| SM-05 | Command and configuration CRC | 7.39 % | DECIDES THE VERDICT | formula |
| SM-09 | CSR shadow copy | 11.79 % | - | expert |
| SM-10A | AXI domain lockstep (DCLS) | 14.67 % | - | expert |
| SM-11 | Bus EDC | 33.39 % | - | expert |
| SM-07 | Transaction watchdogs | 41.30 % | - | expert |
| SM-02 | XIP short read check | none is needed | - | expert |
| SM-03 | Command legality check | none is needed | - | expert |
| SM-10B | APB domain lockstep (DCLS) | none is needed | - | expert |
| SM-12 | Alarm collector with self-test | none is needed | - | expert |
| SM-13 | Duplicate capture | none is needed | - | expert |
| SM-14 | Pad output monitor | none is needed | - | expert |
| SM-15 | External clock monitor | none is needed | - | expert |
| SM-16 | External reset monitor | none is needed | - | expert |
| SM-17 | External start-up LBIST | none is needed | - | expert |

### Base failure rates

| Item | Value and source |
|---|---|
| Method | placeholder values, not from a handbook or a supplier; replace them before the result is used |
| Technology | not chosen (generic CMOS, assumed) |
| Mission profile | 10 000 operating hours, assumed (AOU-13); no temperature profile given |
| Junction temperature (C) | not given; the placeholders are not scaled with the temperature |
| Confidence level | not given; the values are assumed, not measured |
| Soft error conditions | sea level assumed; no derating by altitude, shielding or operating time |
| Package | not included; the integrator adds the share of the package |
| Scaling to the target conditions | none |
| Transients of combinational logic | not counted, because no data exist. This is an open point (OI-13) and not a proof that they are small: the clocks run at up to 600 MHz. Section 8 of the safety specification shows how large the rate may be |
| logic_permanent_per_mgate = 2 FIT | placeholder, same value as the OSPI and I2C analyses; replace with foundry data (assumed) |
| memory_permanent_per_mbit = 1 FIT | placeholder, same value as the OSPI and I2C analyses; replace with foundry data (assumed) |
| flop_transient_per_mflop = 500 FIT | placeholder, same value as the OSPI and I2C analyses; replace with foundry data (assumed) |
| memory_transient_per_mbit = 700 FIT | placeholder, same value as the OSPI and I2C analyses; replace with foundry data (assumed) |

## 9. Safety score of each configuration

CFG-3 is `PARA_ASIL_TARGET` 1 and CFG-4 is `PARA_ASIL_TARGET` 2. Both count the external mechanisms SM-15, SM-16 and SM-17. The mechanisms of both sets were chosen before; smaller sets that also pass are listed below for comparison. They leave out checks that the metrics do not need, such as the watchdog for target 1 and the APB lockstep for target 2. For target 1 the bus code SM-11 can also take the place of the AXI lockstep, with less area but with codes from the bus managers (AOU-10); `extra_reason` gives the reason to keep each of them.

**The verdict column of this table uses the limits of ASIL D for every row.**

| Config | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Verdict | Failed gates | Weakest goal | Worst row | At integration | Element alone |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| CFG-0 | No mechanism | 9.58 % | 9.55 % | 100.00 % | 1.8919 | 0.00 % | 46.2 | FAIL (estimate) | SPFM permanent, SPFM transient, PMHF | SG-01 | FM-111 | - | same |
| CFG-1 | RTL as built | 12.10 % | 12.71 % | 82.08 % | 1.8263 | 0.00 % | 47.9 | FAIL (estimate) | SPFM permanent, SPFM transient, LFM, PMHF | SG-01 | FM-111 | - | same |
| CFG-2 | ASIL B without lockstep | 69.36 % | 76.43 % | 94.55 % | 0.6210 | 21.84 % | 71.0 | FAIL (estimate) | SPFM permanent, SPFM transient | SG-01 | FM-057 | SM-15, SM-16, SM-17 | FAIL (estimate), 71.0 |
| CFG-2A | ASIL B without AXI lockstep | 89.61 % | 94.08 % | 94.02 % | 0.2134 | 46.89 % | 70.4 | FAIL (estimate) | SPFM permanent, SPFM transient | SG-01 | FM-035 | SM-15, SM-16, SM-17 | FAIL (estimate), 70.3 |
| CFG-3 | ASIL B set | 95.08 % | 98.70 % | 93.38 % | 0.0559 | 64.20 % | 71.6 | FAIL (estimate) | SPFM permanent, SPFM transient | SG-02 | FM-027 | SM-15, SM-16, SM-17 | FAIL (estimate), 71.3 |
| CFG-4 | ASIL D set | 99.49 % | 99.77 % | 93.40 % | 0.0117 | 82.42 % | 94.2 | PASS (estimate) | - | SG-02 | FM-057 | SM-15, SM-16, SM-17 | PASS (estimate), 94.2 |
| CFG-3N | ASIL B set, SoC part missing | 94.88 % | 98.70 % | 92.32 % | 0.0563 | 64.20 % | 71.3 | FAIL (estimate) | SPFM permanent, SPFM transient | SG-02 | FM-027 | - | same |
| CFG-4N | ASIL D set, SoC part missing | 99.34 % | 99.77 % | 93.41 % | 0.0120 | 82.42 % | 94.2 | PASS (estimate) | - | SG-01 | FM-057 | - | same |

> **Note:** Mechanisms under `At integration` are implemented outside this element, by the integrator, and are credited in the metrics, score and verdict. The credit is valid only when the integrator fulfils the named Assumption of Use; `Element alone` shows the result without it. Their hardware, failure rate and area are not in this FMEDA.

| ID | Mechanism at integration | Assumption of Use | Text |
|---|---|---|---|
| SM-15 | External clock monitor | AOU-04 | The IP has no clock monitor. The SoC monitors i_clk_apb, i_clk_axi and i_clk_serial at the clock pins of the IP for stop and for a frequency outside the allowed range. The reference clock is independent of the three clocks. The alarm is raised within 1 ms and goes straight to the SoC fault manager, never through the IP. It covers at least 90 % of the clock faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. |
| SM-16 | External reset monitor | AOU-05 | The IP has no reset monitor. The SoC monitors i_rst_n_apb, i_rst_n_axi and i_rst_n_serial and the three synchronised resets, which the IP brings out as observation outputs when PARA_ASIL_TARGET is 1 or 2. A reset that is active without a request, or stays inactive after a request, raises an alarm within 1 ms that does not pass through the IP. It covers at least 90 % of the reset faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. |
| SM-17 | External start-up LBIST | AOU-06 | The SoC runs LBIST on the IP at each power-up before the first access, with a stuck-at coverage of at least 90 % and within 100 ms. The software then injects one error into each checker and reads the alarm back (HSR-16). |

A configuration passes only when every gate passes. The score ranks configurations and never offsets a failed gate.

| Config | Mechanisms | Note |
|---|---|---|
| CFG-0 | none | reference point |
| CFG-1 | SM-02, SM-03 | PARA_ASIL_TARGET = 0 |
| CFG-2 | SM-02, SM-03, SM-04, SM-05, SM-07, SM-08, SM-12, SM-15, SM-16, SM-17 | comparison only; shows what the serial lockstep and the duplicate capture buy |
| CFG-2A | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-12, SM-13, SM-15, SM-16, SM-17 | comparison only; the first proposal of the ASIL B set, without margin (REC-15) |
| CFG-3 | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-10A, SM-12, SM-13, SM-15, SM-16, SM-17 | PARA_ASIL_TARGET = 1, with the external monitors and LBIST of the SoC |
| CFG-4 | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14, SM-15, SM-16, SM-17 | PARA_ASIL_TARGET = 2, with the external monitors and LBIST of the SoC |
| CFG-3N | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-10A, SM-12, SM-13 | PARA_ASIL_TARGET = 1 when the integrator leaves out SM-15, SM-16 and SM-17 |
| CFG-4N | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14 | PARA_ASIL_TARGET = 2 when the integrator leaves out SM-15, SM-16 and SM-17 |

### Least hardware for ASIL D

Designs that reach every gate:

| Design | Aim | Mechanisms | Area | Latency (cycles) | Unused allowance | Weakest goal | Verdict | Proof |
|---|---|---|---|---|---|---|---|---|
| Selected: CFG-4 | choice of the user | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14, SM-15, SM-16, SM-17 | 82.42 % | 13 | 34.05 % | SG-02 | PASS | - |
| Smallest area | least added area that passes | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-11, SM-12, SM-15, SM-16 | 68.75 % | 12 | 14.35 % | SG-01 | PASS | proven minimum |
| Balanced | least added area that keeps 25 % of every allowance unused | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-11, SM-12, SM-13, SM-15, SM-16 | 68.94 % | 13 | 32.89 % | SG-01 | PASS | proven minimum |
| Largest margin | largest margin that was found | no set found | - | - | - | - | FAIL | none found |

The search obeys every gate of every goal, the fault tolerant time, the alarm path, `requires` and `excludes`, the measures against dependent failures, and the limits in `optimize`. It cannot know a reason that is missing in the model: a mechanism that serves availability, debug or a customer requirement belongs in `optimize.must`.

What each mechanism of CFG-4 buys:

| Mechanism | Name | Added kgate | Latency (cycles) | Power | Verification effort | Residual FIT it removes | FIT per kgate | What fails without it |
|---|---|---|---|---|---|---|---|---|
| SM-06 | Serial domain lockstep (DCLS) | 16.76 | 0 | - | high | 0.404235 | 0.024119 | SPFM permanent, SPFM transient |
| SM-10A | AXI domain lockstep (DCLS) | 11.67 | 0 | - | high | 0.124292 | 0.010647 | SPFM permanent, SPFM transient |
| SM-10B | APB domain lockstep (DCLS) | 8.84 | 0 | - | high | 0.000922 | 0.000104 | extra: only check of the APB command path in operation; without it ASIL D rests on software readback (AOU-08) |
| SM-05 | Command and configuration CRC | 5.60 | 12 | - | medium | 0.358986 | 0.064105 | SPFM permanent, SPFM transient, SM-06 needs it, SM-10A needs it, SM-10B needs it |
| SM-04 | Word EDC with sequence | 5.11 | 0 | - | medium | 1.005051 | 0.196683 | SPFM permanent, SPFM transient |
| SM-09 | CSR shadow copy | 3.52 | 0 | - | low | 0.125105 | 0.035541 | SPFM permanent, SPFM transient |
| SM-12 | Alarm collector with self-test | 1.50 | 0 | - | medium | 0.000000 | 0.000000 | alarm path |
| SM-11 | Bus EDC | 1.30 | 0 | - | medium | 0.039386 | 0.030297 | SPFM permanent, SPFM transient |
| SM-07 | Transaction watchdogs | 0.90 | 0 | - | medium | 0.053383 | 0.059315 | SPFM permanent, SPFM transient |
| SM-14 | Pad output monitor | 0.25 | 0 | - | low | 0.000531 | 0.002125 | extra: only check behind the pad multiplexer (routes R1, R3, R4) |
| SM-13 | Duplicate capture | 0.13 | 1 | - | low | 0.003319 | 0.025530 | extra: without it one sampler drives both copies of the serial lockstep, and its fault is not seen (DFI-05) |
| SM-02 | XIP short read check | 0.00 | 0 | - | low | 0.000000 | no gates | required by optimize.must |
| SM-03 | Command legality check | 0.00 | 0 | - | low | 0.000000 | no gates | required by optimize.must |
| SM-15 | External clock monitor | 0.00 | - | - | - | 0.000221 | no gates | SM-06 needs it, SM-10A needs it, SM-10B needs it, SM-13 needs it |
| SM-16 | External reset monitor | 0.00 | - | - | - | 0.000971 | no gates | SM-06 needs it, SM-10A needs it, SM-10B needs it |
| SM-17 | External start-up LBIST | 0.00 | - | - | - | 0.000000 | no gates | extra: finds stuck-at faults inside the checkers before the drive cycle; no hardware in the IP |

## 10. Verification and fault injection plan

Nothing in this plan has been run. The mechanisms do not exist in the RTL yet.

| ID | Target | Fault model | Level | Mechanism | Faults / fault list | Faults needed | Confidence | Workload | Observation points | Diagnostic points | Window (ms) | Pass criterion | Measured coverage |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| FI-01 | FIFO storage, pointers, synchronisers, write and read select | bit flip | rtl | SM-04 | 498 / 1982 | 498 | 99 %, +/- 5 % | random XIP and indirect reads and writes in all formats, with and without DMA, sclk_wait and RX delay, with back pressure on both buses | AXI and APB read data, flash pins | alm_edc_* | 0.01 | detected share at least 99 % at the lower bound; more faults when needed | not run |
| FI-02 | mailbox bundles and handshakes | bit flip | rtl | SM-05 | 365 / 809 | 365 | 99 %, +/- 5 % | random XIP and indirect reads and writes in all formats, with and without DMA, sclk_wait and RX delay, with back pressure on both buses | flash pins | alm_crc_*, chip select | 1.2 | no chip select edge with a wrong command | not run |
| FI-03 | gates of the serial main copy and of the second copy | stuck-at 0 and 1 | netlist | SM-06 | 654 / 43960 | 654 | 99 %, +/- 5 % | random XIP and indirect reads and writes in all formats, with and without DMA, sclk_wait and RX delay, with back pressure on both buses | flash pins, FIFO write ports | alm_dcls_ser | 0.01 | detected share at least 99 % at the lower bound; more faults when needed | not run |
| FI-04 | gates of both copies of the AXI lockstep | stuck-at 0 and 1 | netlist | SM-10A | 643 / 20496 | 643 | 99 %, +/- 5 % | random XIP and indirect reads and writes in all formats, with and without DMA, sclk_wait and RX delay, with back pressure on both buses | AXI outputs, XIP request | alm_dcls_axi | 0.01 | detected share at least 99 % at the lower bound; more faults when needed | not run |
| FI-05 | both pad samplers | bit flip | rtl | SM-13 | 12 / 12 | 12 | 99 %, +/- 5 % | random XIP and indirect reads and writes in all formats, with and without DMA, sclk_wait and RX delay, with back pressure on both buses | read data | alm_capture | 0.01 | each flip found; no false alarm in the regression | not run |
| FI-06 | registers | bit flip | rtl | SM-09 | 210 / 306 | 210 | 99 %, +/- 5 % | random XIP and indirect reads and writes in all formats, with and without DMA, sclk_wait and RX delay, with back pressure on both buses | register outputs | alm_csr_shadow | 0.01 | alarm within 10 cycles | not run |
| FI-07 | handshake and flag outputs on both sides, also with SCLK held by sclk_wait | stuck-at 0 and 1 | netlist | SM-07 | 56 / 60 | 56 | 99 %, +/- 5 % | random XIP and indirect reads and writes in all formats, with and without DMA, sclk_wait and RX delay, with back pressure on both buses | bus and command completion | alm_wdt_*, SLVERR | 6 | error answer before the FTTI, and the engine accepts the next command | not run |
| FI-08 | SoC: each clock and reset of the IP | stop, wrong frequency, unexpected reset | rtl | SM-15 | 12 / 12 | 12 | 99 %, +/- 5 % | random XIP and indirect reads and writes in all formats, with and without DMA, sclk_wait and RX delay, with back pressure on both buses | all outputs of the IP | SoC clock and reset alarm | 1.1 | SoC alarm within 1 ms while the IP does not run | not run |
| FI-09 | APB, AXI and CSR access registers | bit flip between the check and the access | rtl | SM-11 | 270 / 453 | 270 | 99 %, +/- 5 % | random XIP and indirect reads and writes in all formats, with and without DMA, sclk_wait and RX delay, with back pressure on both buses | register content, read data | alm_bus_edc | 0.01 | alarm at the end of the access | not run |
| FI-10 | gates of both copies of the APB lockstep | stuck-at 0 and 1 | netlist | SM-10B | 596 / 5764 | 596 | 99 %, +/- 5 % | random XIP and indirect reads and writes in all formats, with and without DMA, sclk_wait and RX delay, with back pressure on both buses | register and FIFO accesses, command bundle | alm_dcls_apb | 0.01 | detected share at least 99 % at the lower bound; more faults when needed | not run |

The coverage counts detected faults against all dangerous faults; safe faults are left out. The model may claim at most the lower bound.

## 11. Open issues

| ID | Issue | Owner | Impact |
|---|---|---|---|
| OI-01 | All failure rates are placeholders, and the coverages come from literature or argument. | foundry contact, safety manager | the verdict is an estimate and not sign-off evidence |
| OI-02 | The specification states in section 18 that the IP makes no safety decision, that it has no fault detection and no watchdog, and defers the safety target to the integrator (DEC-007). The analysis needs PARA_ASIL_TARGET, new ports and registers. | designer | the specification and the RTL need an update before this result applies |
| OI-03 | None of SM-04 to SM-14 exists in the RTL. Their sizes are estimates. | designer | area, SPFM and LFM change after the RTL is written |
| OI-04 | The clock and reset buffers are not in the RTL; their size is an estimate. | physical design | share of the failure rate that the external monitors cover |
| OI-05 | Bytes that already left the pads cannot be recalled. An engine fault in the middle of a program command is indicated, not prevented. | system engineer | SG-02 needs the verify step of AOU-08 |
| OI-06 | The command CRC adds up to 12 clock cycles before a command starts, and the pad sampler of SM-13 adds one serial cycle to the read path. | designer | first word latency of XIP; the RX sample delay of version 0.20 can move the sample point, but its range with the added cycle needs a check |
| OI-07 | The SPFM counts the hardware of the mechanisms as safety related, as the method allows. That hardware has no single-point faults and raises the result. Counted over the functional logic alone, the permanent SPFM of the ASIL D set is 98.5 %, below 99 %; the ASIL B set stays above its limit (see section 8). | safety manager | the margin is small; the assessor may ask for the stricter count |
| OI-08 | The registers for the key, the injection and the alarm status have no address in the CSR map yet. | designer | HSR-10 and HSR-16 need a new version of the CSR workbook |
| OI-10 | Gate counts are text estimates of the RTL scan, not synthesis results. The synthesis of 2026-12-28 with XIP reports 5885 flops, the scan 6126. | designer | share of each block in the failure rate |
| OI-12 | The implementation plan of the mechanisms was written for RTL 0.19. It has no way to end a command that holds SCLK because of sclk_wait, and its lockstep has to include the RX sample delay and the wait logic. | designer | SM-06 and SM-07 need an update of the plan before the RTL is written |
| OI-13 | Transients of the combinational logic are not counted, because no rate is known. The clocks run at up to 600 MHz. | foundry or library contact | the transient SPFM is optimistic; section 8 gives the rate at which the verdict turns |

## 12. Improvement recommendations

The effect is that of the recommendation alone, added to CFG-1.

| ID | Priority | Finding | Change | Mechanisms | Blocks | Effect | Alternative | Verification | Status |
|---|---|---|---|---|---|---|---|---|---|
| REC-01 | must | Read and write words cross three FIFOs without a code. The write select (m_qspi_fifo_mem.sv:52) and the read select (m_qspi_fifo_mem.sv:70) are separate one-hot copies of the pointers; one upset returns wrong words with OKAY until the next reset. The overflow and underflow flags are open (m_qspi_async_fifo.sv:134, m_qspi_async_fifo.sv:158). | Add SM-04: CRC-8 with a sequence count around u_ctrl_tx_fifo, u_ctrl_rx_fifo and u_xip_rsp_fifo. | SM-04 | u_ctrl_tx_fifo, u_ctrl_rx_fifo, u_xip_rsp_fifo | 1.8263 -> 1.1533 FIT, score 47.9 -> 52.4, area 7.57 % | Parity for each byte: smaller, but misses a wrong entry. | Flip each storage, pointer and select bit; measure the coverage. | accepted |
| REC-02 | must | A bit of a command or configuration bundle can change in the mailboxes (m_qspi_mailbox.sv:53, m_qspi_mailbox.sv:82) and stays legal; the legality check sees about 10 % (m_qspi_controller_engine.sv:322). | Add SM-05: CRC-16 with each bundle, check before chip select falls, refresh of the AXI configuration copy each millisecond. | SM-05, SM-03 | u_cfg_mailbox_axi, u_ctrl_mailbox_serial, u_indirect_cmd_mailbox, u_xip_req_mailbox | 1.8263 -> 1.4017 FIT, score 47.9 -> 47.6, area 8.30 % | Two copies of each mailbox: more flops than the code. | Flip each bundle bit; no chip select edge may follow. | accepted |
| REC-03 | must | The engine, the arbiter and the XIP serial block have no redundancy; the engine is the largest control block of the IP. | Add SM-06 in i_clk_serial. Split the serial status part out of m_qspi_indirect (m_qspi_indirect.sv:139), because that module holds two clock domains today. Compare SCLK, CS and IO at the engine flops. | SM-06 | u_controller_engine, u_arb, u_xip_serial, u_eng_route | 1.8263 -> 1.4183 FIT, score 47.9 -> 45.5, area 24.85 % | State coding and counters with parity: smaller, but low coverage. | Fault injection on both copies; CDC check of the boundary; regression without a false alarm. | accepted |
| REC-04 | must | The engine takes the input pads straight into its receive shifter (m_qspi_controller_engine.sv:980). Two lockstep copies would sample the pads separately. | Add SM-13: move the pad sampler out of the engine, sample each pad twice in i_clk_serial, feed both copies from the first sample and compare the second. This adds one serial cycle to the read path. The RX sample delay has to count from this sample. | SM-13 | u_controller_engine | 1.8263 -> 1.8230 FIT, score 47.9 -> 47.2, area 0.19 % | Rely on the image CRC only (AOU-03): no hardware, but the detection time depends on software. | Flip each sample bit; check the read timing at the smallest divider. | accepted |
| REC-05 | must | A lost word or handshake blocks AXI or an indirect command for ever. An XIP burst with RREADY low also waits without limit and holds the engine (m_qspi_xip_serial.sv:85; specification section 18). An indirect command with sclk_wait waits in the same way for its FIFO (m_qspi_controller_engine.sv:865). The IP has no watchdog. | Add SM-07 in the AXI and APB domains with a programmable limit and an error answer. The watchdog needs a way to end the running command in the engine: today only a served FIFO or a reset ends a command that holds SCLK, because the enable and the role are read only for a new command (m_qspi_controller_engine.sv:1087). | SM-07, SM-02 | u_axi_xip, u_xip_rsp_pack, u_indirect, u_controller_engine | 1.8263 -> 1.8225 FIT, score 47.9 -> 43.8, area 1.33 % | Bus watchdog of the SoC: possible for AXI, not for the indirect command. | Hold each handshake, and leave the FIFO unserved with sclk_wait = 1; the transfer ends with an error in time, and the next command works. | accepted |
| REC-06 | must | No register is checked, so an upset changes the opcode, address or timing of later commands. | Add SM-08 for target 1 or SM-09 for target 2. The CSR file is generated, so the generator or a wrapper has to provide it. | SM-08, SM-09 | u_csr_qspi | 1.8263 -> 1.7192 FIT, score 47.9 -> 42.7, area 7.62 % | Periodic readback by software: no hardware, slower. | Flip each register bit; alarm in the next cycles. | accepted |
| REC-07 | must | There is no alarm output and no way to test a checker. | Add SM-12: alarm collector with dual-rail output, status and error injection registers. The interrupt injection of today is not a fault injection. | SM-12 | m_qspi | 1.8263 -> 1.8263 FIT, score 47.9 -> 49.1, area 2.22 % | Use the interrupt: single rail and maskable by software. | Inject into each checker; see the alarm on both rails. | accepted |
| REC-08 | must | The IP cannot see a failed clock or reset, and this function stays outside the IP by decision. | SoC integrator: build SM-15 and SM-16 as in AOU-04 and AOU-05. IP: bring out the three synchronised resets for observation. | SM-15, SM-16 | clock and reset distribution, u_rst_sync | 1.8263 -> 1.8260 FIT, score 47.9 -> 48.1, area 0.00 % | Monitors inside the IP: rejected, they need an independent clock that the IP does not have. | SoC test: stop and slow each clock, force each reset, see the alarm within 1 ms. | accepted |
| REC-09 | must | The AXI and APB logic is a single point: address, beat packing and register access. ASIL D needs both covered; ASIL B needs the AXI part for its margin (REC-15). | Add SM-10A in i_clk_axi for targets 1 and 2, and SM-10B in i_clk_apb for target 2. | SM-10A, SM-10B | u_axi_xip, u_xip_rsp_pack, u_apb_decode, u_indirect | 1.8263 -> 1.6023 FIT, score 47.9 -> 41.9, area 30.42 % | Codes through the packer instead of a second copy: smaller, but the address path stays open. | Fault injection on both copies; CDC check of the boundary. | accepted |
| REC-10 | must | For ASIL D the bus ports and the CSR access registers carry bare data, and the CSR holds the APB address in a register before it is used (reg_addr in m_vlsit_csr_qspi.sv). | Add SM-11 for target 2 with codes on the AXI and APB ports, and compare the held address with the bus address at the end of the access. | SM-11 | u_csr_qspi, u_apb_decode, u_axi_xip | 1.8263 -> 1.7534 FIT, score 47.9 -> 45.7, area 1.92 % | Readback by software (AOU-08) for registers only. | Flip each port and access register bit, also between the check and the access. | accepted |
| REC-15 | must | Without SM-10A the ASIL B set (CFG-2A) passes the SPFM limit by about 0.01 points and fails without the SoC part or with 97 % lockstep coverage. The AXI logic then holds the largest residual rates. | Add SM-10A to target 1. Decided on 2026-12-27; CFG-3 contains it. It gives 95.7 % for about 18 % more area and needs nothing from the SoC. | SM-10A | u_axi_xip, u_xip_rsp_pack | 1.8263 -> 1.6688 FIT, score 47.9 -> 41.3, area 17.31 % | SM-11 for target 1: 93.2 % for about 2 % more area, but the SoC has to generate and check bus codes (AOU-10), and the functional logic alone stays below 90 %. | Score of the extended set; fault injection as for REC-09. | accepted |
| REC-11 | should | A stuck fault in a checker stays latent without a start-up test. | SoC integrator: run LBIST on the IP at power-up (AOU-06). | SM-17 | m_qspi | 1.8263 -> 1.8263 FIT, score 47.9 -> 56.8, area 0.00 % | Error injection SM-12 alone: tests the alarm path, not the whole checker. | Measured stuck-at coverage of the LBIST. | accepted |
| REC-12 | should | The pad mux sits behind the lockstep outputs, and its select is an APB flop (m_qspi_tgt_cfg.sv:84). | Add SM-14 for target 2. | SM-14 | u_pin_mux, u_tgt_cfg | 1.8263 -> 1.8257 FIT, score 47.9 -> 46.2, area 0.37 % | Accept the gap for target 1, as done here: the logic is very small. | Force each mux output during a command. | accepted |
| REC-13 | should | The done event of the target role entered the shared interrupt without a role gate. One fault in a target flop reported a running controller command as done. | Done in the RTL as BUG-055: u_sts_irq gates the three frame events with the target enable delayed by 2 cycles. The first proposal, a gate with the undelayed enable, was wrong: it lost genuine events when qspi_ctrl was written at the end of a frame. | - | u_sts_irq, target role blocks | not visible in the metrics | Software reads busy as well as done (AOU-08). | TC_TOP_TGT_FAULT (faults forced in the target engine), TC_TOP_TGT_EN_EDGE, and an equivalence proof of the fault-free function. | done |
| REC-14 | should | In every set the interrupt logic u_sts_irq, the error event synchroniser, the FIFO level block and the DMA requests have no lockstep. A false done is not detected. | Extend SM-10B to u_sts_irq, u_fifo_level and both m_qspi_dma_req, and let software compare done with the coded completion status of SM-05. | SM-10B | u_sts_irq, u_ctrl_event_sync, u_fifo_level, u_dma_tx_req, u_dma_rx_req | 1.8263 -> 1.7597 FIT, score 47.9 -> 40.7, area 13.10 % | Software reads busy as well as done (AOU-08). | Force the done event, a level and a DMA request; see the alarm. | proposed |
| REC-16 | should | The two existing checks have no controlled test: no hardware makes a read end early. An illegal field written by software reaches the legality check, but only for the field that is used. | Add injection for SM-02 (drop the last bytes of one read) and SM-03 (mark one command as illegal at the check). | SM-02, SM-03 | u_xip_serial, u_controller_engine | not visible in the metrics | Test them in production only: a later defect stays latent, but SM-04, SM-05 and SM-06 cover the same faults. | Inject once for each check; see SLVERR or the error flag, then a good transfer. | accepted |
| REC-18 | should | The watchdog of SM-07 sees a missing DMA request only while the indirect command is open. Words that wait in the RX FIFO after the command has ended have no time limit. | Let SM-07 also supervise a level condition that stays true while the DMA direction is enabled (m_qspi_dma_req.sv:44). | SM-07 | u_dma_tx_req, u_dma_rx_req, u_fifo_level | 1.8263 -> 1.8225 FIT, score 47.9 -> 43.8, area 1.33 % | Time limit in the DMA driver (AOU-14): no hardware. | Suppress the request after the command has ended; alarm within the limit. | proposed |
| REC-17 | could | The delay flops of the lockstep inputs are large because the command bundles are wide. | Study whether the held mailbox payload can enter the copy without delay flops, with only its valid signal delayed. | - | u_dcls_ser input delay, u_dcls_apb input delay | not visible in the metrics | Keep all inputs delayed, as counted here. | Proof that the payload is stable for the whole offset. | proposed |

### Effect of further mechanisms

Start: CFG-1 RTL as built

| SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|
| 12.10 % | 12.71 % | 82.08 % | 1.8263 | 0.00 % | 47.9 | SPFM permanent, SPFM transient, LFM, PMHF |

Each further mechanism alone:

| Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|
| SM-04 | Word EDC with sequence | 43.63 % | 50.51 % | 66.10 % | 1.1533 | 7.57 % | 52.4 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-05 | Command and configuration CRC | 35.19 % | 37.41 % | 64.94 % | 1.4017 | 8.30 % | 47.6 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-06 | Serial domain lockstep (DCLS) | 52.13 % | 52.38 % | 46.05 % | 1.4183 | 24.85 % | 45.5 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-10A | AXI domain lockstep (DCLS) | 36.72 % | 40.52 % | 28.77 % | 1.6688 | 17.31 % | 41.3 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-09 | CSR shadow copy | 26.76 % | 23.50 % | 66.05 % | 1.7192 | 5.21 % | 43.7 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-08 | CSR parity | 20.40 % | 18.44 % | 62.83 % | 1.7226 | 2.40 % | 43.2 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-11 | Bus EDC | 19.88 % | 16.60 % | 75.55 % | 1.7534 | 1.92 % | 45.7 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-10B | APB domain lockstep (DCLS) | 28.19 % | 35.81 % | 37.80 % | 1.7597 | 13.10 % | 40.7 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-07 | Transaction watchdogs | 14.17 % | 14.59 % | 71.41 % | 1.8225 | 1.33 % | 43.8 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-13 | Duplicate capture | 12.70 % | 13.12 % | 80.78 % | 1.8230 | 0.19 % | 47.2 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-14 | Pad output monitor | 12.65 % | 13.17 % | 78.70 % | 1.8257 | 0.37 % | 46.2 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-15 | External clock monitor (at integration, AOU-04) | 12.33 % | 12.71 % | 82.23 % | 1.8260 | 0.00 % | 48.0 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-16 | External reset monitor (at integration, AOU-05) | 12.20 % | 12.71 % | 82.15 % | 1.8262 | 0.00 % | 48.0 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-17 | External start-up LBIST (at integration, AOU-06) | 12.10 % | 12.71 % | 97.91 % | 1.8263 | 0.00 % | 56.8 | SPFM permanent, SPFM transient, PMHF |
| SM-12 | Alarm collector with self-test | 14.82 % | 15.46 % | 83.74 % | 1.8263 | 2.22 % | 49.1 | SPFM permanent, SPFM transient, LFM, PMHF |

Step by step, the cheapest passing set that was found, most useful first:

| Step | Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|---|
| 1 | SM-04 | Word EDC with sequence | 43.63 % | 50.51 % | 66.10 % | 1.1533 | 7.57 % | 52.4 | SPFM permanent, SPFM transient, LFM, PMHF |
| 2 | SM-05 | Command and configuration CRC | 62.08 % | 70.85 % | 60.73 % | 0.7287 | 15.88 % | 55.9 | SPFM permanent, SPFM transient, LFM |
| 3 | SM-12 | Alarm collector with self-test | 63.04 % | 71.63 % | 95.03 % | 0.7287 | 18.10 % | 70.8 | SPFM permanent, SPFM transient |
| 4 | SM-06 | Serial domain lockstep (DCLS) | 85.38 % | 90.86 % | 94.42 % | 0.3207 | 42.96 % | 70.2 | SPFM permanent, SPFM transient |
| 5 | SM-10A | AXI domain lockstep (DCLS) | 91.04 % | 95.65 % | 93.66 % | 0.1632 | 60.27 % | 69.2 | SPFM permanent, SPFM transient |
| 6 | SM-09 | CSR shadow copy | 96.97 % | 98.21 % | 93.79 % | 0.0674 | 65.49 % | 75.3 | SPFM permanent, SPFM transient |
| 7 | SM-07 | Transaction watchdogs | 97.13 % | 98.74 % | 93.74 % | 0.0562 | 66.82 % | 75.7 | SPFM permanent, SPFM transient |
| 8 | SM-11 | Bus EDC | 98.97 % | 99.64 % | 93.79 % | 0.0165 | 68.75 % | 94.3 | SPFM permanent |
| 9 | SM-16 | External reset monitor (at integration, AOU-05) | 99.02 % | 99.64 % | 93.79 % | 0.0164 | 68.75 % | 95.1 | none |
| 10 | SM-15 | External clock monitor (at integration, AOU-04) | 99.14 % | 99.64 % | 93.78 % | 0.0162 | 68.75 % | 95.1 | none |

CFG-1+SM-04+SM-05+SM-12+SM-06+SM-10A+SM-09+SM-07+SM-11+SM-16+SM-15 reaches every gate (estimate).

Largest residual failure modes that remain at the end of the path:

| Row | Block | Type | Failure mode | DC RF | Residual (FIT) |
|---|---|---|---|---|---|
| FM-055 | u_controller_engine | transient | Sampled bit wrong | 0.00 % | 0.003005 |
| FM-057 | u_controller_engine | transient | Opcode, address, data or lane wrong | 99.00 % | 0.002194 |
| FM-237 | u_fifo_level | transient | Condition missing | 60.00 % | 0.001728 |
| FM-235 | u_fifo_level | transient | Word count wrong | 60.00 % | 0.001472 |
| FM-025 | u_csr_qspi | transient | Register bit wrong | 99.00 % | 0.000842 |
| FM-018 | u_sts_irq | transient | False done | 0.00 % | 0.000800 |
| FM-241 | u_dma_tx_req, u_dma_rx_req | transient | Request missing | 60.00 % | 0.000800 |
| FM-059 | u_controller_engine | transient | Wrong phase, count or stuck state | 99.00 % | 0.000781 |

## 13. Systematic faults and freedom from interference

Random hardware metrics say nothing about design errors. These activities control them:

| Activity | Status | Evidence or reason | Owner |
|---|---|---|---|
| Requirements are traced to design and tests | open | - | IP designer: HDS section 19 links each requirement to tests; the safety requirements of this document have no RTL and no tests yet |
| Robust design principles are kept: synchronous, modular, defined after reset | open | - | IP designer: one edge, no latches, defined reset values; no independent review is recorded |
| RTL coding rules are checked | open | - | IP designer: rule check of 2026-12-28 without findings for the hand-written RTL (SYN_REPORT_2026-12-28_r4.md); repeat with the mechanisms |
| Lint is clean or every finding is explained | open | - | IP designer: Verilator on 2026-12-28 without errors, 4 explained warnings in the synthesis view (SYN_REPORT_2026-12-28_r4.md); repeat with the mechanisms |
| Clock domain crossings are reviewed | open | - | IP designer: netlist-based review with a delta for version 0.20 (review/cdc_rdc_2026-12-28); no commercial tool; repeat with the mechanisms |
| Reset domain crossings are reviewed | open | - | IP designer: netlist-based review with a delta for version 0.20 (review/cdc_rdc_2026-12-28); no commercial tool; repeat with the mechanisms |
| Third-party macros are validated and used within their constraints | open | - | library owner: 000_Common cells and 001_AsyncGrayFIFO pointer modules are used unchanged; no errata list |
| Functional verification covers every requirement | open | - | verification engineer: 200 specification runs and 50 bug tests pass for version 0.20 (README); no formal proof, and no test of a safety mechanism |
| Code and functional coverage are closed | open | - | verification engineer: code coverage measured on 2026-12-29 for version 0.20 (HDS section 15); no coverage of the mechanisms |
| Timing constraints and timing are reviewed | open | - | IP designer, integrator: constraints/m_qspi.sdc and a pre-layout estimate at 600 MHz exist; no sign-off timing |
| Netlist is equivalent to the RTL, safety logic is not optimised away | open | - | integrator: no sign-off netlist exists |
| Production test and its isolation in operation are reviewed | open | - | integrator, test team: scan controls exist; no test insertion and no pattern report |
| Equivalence, timing and clock crossings are checked again after test insertion and after layout | open | - | integrator: after test insertion and after layout, with the count of the redundant cells |
| Physical independence is checked in the layout | open | - | integrator, physical design: separate regions, clock and reset branches for the copies (DFI-04, DFI-13) |
| Voltage drop, electromigration and crosstalk are signed off | open | - | integrator, physical design: voltage drop, electromigration, crosstalk |
| Design rules and layout against schematic are clean | open | - | integrator, physical design: design rules, layout against schematic |
| Manufacturing test coverage and screening of early failures are defined | open | - | integrator, test team: test coverage of the safety parts and screening of early failures |
| Characterisation, error injection and qualification are done on silicon | open | - | integrator, test team: characterisation, and each error injection on samples |
| Versions of specification, RTL, model and evidence are recorded | open | - | project lead: specification, RTL, model and tests are in one repository, and the inventory keeps a checksum for each file; no build record of tools |
| Confidence in the tools is assessed | open | - | safety manager: no assessment of the tools; the workbook formulas give a second calculation of the metrics |

### Redundancy in the netlist

An equivalence check does not find a merged copy; the cells have to be counted in the netlist.

| ID | Mechanism | Kept through synthesis, test insertion and layout by |
|---|---|---|
| SM-04 | Word EDC with sequence | kept hierarchy without boundary optimisation and without register merging; separate regions in the floorplan; generator, checker and code flops counted in the netlist after synthesis, test insertion and layout; not checked yet, neither RTL nor netlist exists |
| SM-05 | Command and configuration CRC | kept hierarchy without boundary optimisation and without register merging; separate regions in the floorplan; generator, checker and code flops counted in the netlist after synthesis, test insertion and layout; not checked yet, neither RTL nor netlist exists |
| SM-06 | Serial domain lockstep (DCLS) | kept hierarchy without boundary optimisation and without register merging; separate regions in the floorplan; flops of both copies, the input delay and the comparator counted in the netlist after synthesis, test insertion and layout; not checked yet, neither RTL nor netlist exists |
| SM-09 | CSR shadow copy | kept hierarchy without boundary optimisation and without register merging; separate regions in the floorplan; flops of the inverted copy counted in the netlist after synthesis, test insertion and layout; not checked yet, neither RTL nor netlist exists |
| SM-10A | AXI domain lockstep (DCLS) | kept hierarchy without boundary optimisation and without register merging; separate regions in the floorplan; flops of both copies, the input delay and the comparator counted in the netlist after synthesis, test insertion and layout; not checked yet, neither RTL nor netlist exists |
| SM-10B | APB domain lockstep (DCLS) | kept hierarchy without boundary optimisation and without register merging; separate regions in the floorplan; flops of both copies, the input delay and the comparator counted in the netlist after synthesis, test insertion and layout; not checked yet, neither RTL nor netlist exists |
| SM-12 | Alarm collector with self-test | kept hierarchy without boundary optimisation and without register merging; separate regions in the floorplan; both alarm rails counted in the netlist after synthesis, test insertion and layout; not checked yet, neither RTL nor netlist exists |
| SM-13 | Duplicate capture | kept hierarchy without boundary optimisation and without register merging; separate regions in the floorplan; both samplers of each pad counted in the netlist after synthesis, test insertion and layout; not checked yet, neither RTL nor netlist exists |
| SM-14 | Pad output monitor | kept hierarchy without boundary optimisation and without register merging; separate regions in the floorplan; delay flops and comparator behind the pad multiplexer counted in the netlist after synthesis, test insertion and layout; not checked yet, neither RTL nor netlist exists |

### Freedom from interference

| ID | Kind | From | To | Interference | Measure | Verification |
|---|---|---|---|---|---|---|
| FFI-01 | memory | target blocks | u_csr_qspi, controller FIFOs | the target overwrites a register or a controller FIFO | the target writes only its own FIFOs; its events reach the registers only through u_sts_irq, gated by the role (BUG-055) | connectivity check of the netlist; TC_TOP_TGT_FAULT |
| FFI-02 | time | target blocks | u_arb, u_controller_engine | the target delays or blocks a controller command | the target has no path to the arbiter; only the synchronised target CS can veto a new start, which is reported by fl_err | directed test with activity on the target CS in the controller role |
| FFI-03 | information | target blocks | u_sts_irq, u_pin_mux, u_fifo_level | target events, drive values or levels are taken as those of the controller | selection by the role; SM-14 behind the pad multiplexer for target 2 | force each target output in the controller role |

## 14. Abbreviations

| Term | Meaning |
|---|---|
| ASIL | Automotive Safety Integrity Level |
| SM | Safety Mechanism |
| SG | Safety Goal |
| FSR / TSR / HSR | Functional / Technical / Hardware Safety Requirement |
| SEooC | Safety Element out of Context |
| FTTI | Fault Tolerant Time Interval |
| FDTI / FRTI | Fault Detection / Fault Reaction Time Interval |
| DC | Diagnostic Coverage |
| SPFM / LFM | Single-Point / Latent Fault Metric |
| PMHF | Probabilistic Metric for random Hardware Failures |
| FIT | Failures In Time, 1 per 1e9 hours |
| DFA | Dependent Failure Analysis |
| FMEDA | Failure Modes, Effects and Diagnostic Analysis |
| AoU | Assumption of Use: a condition the SoC integrator must meet |
| CDC | Clock Domain Crossing |
| CS | Chip Select |
| CSR | Control and Status Register |
| DCLS | Dual-Core Lockstep: two copies of the same logic with compared outputs |
| EDC, CRC | Error Detecting Code, Cyclic Redundancy Check |
| LBIST | Logic Built-In Self-Test |
| OE | Output Enable |
| SCLK | Serial Clock of the flash |
| XIP | Execute In Place: flash reads through the AXI window |
