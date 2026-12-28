# QSPI_ASIL_D Safety Specification

| Item | Value |
|---|---|
| Version / date | 0.3 / 2026-12-27 |
| Target | ASIL D |
| Source specification | 017_QSPI_Controller specification 0.19 and RTL with the fix of BUG-055 |
| Development | Safety Element out of Context (SEooC) |
| Selected configuration | CFG-4 ASIL D set |
| Result | PASS (estimate), score 94.2 |
| Credited mechanisms at integration | SM-15, SM-16, SM-17 |
| Evidence level | ESTIMATE |
| Diagrams | qspi_asil_d_safety.drawio |
| FMEDA workbook | qspi_asil_d_fmeda.xlsx |

> This document supports an ISO 26262:2018 safety case. It is not a certificate, a confirmation review or a functional safety assessment. Failure rates or coverages are assumptions, so the verdict compares configurations and is not sign-off evidence.

## Tóm tắt tiếng Việt (Vietnamese summary)

**Kết quả (ước tính, chưa phải bằng chứng sign-off):** RTL hiện tại không đạt ASIL B hay ASIL D: SPFM chỉ khoảng 5 % (lỗi vĩnh viễn) và 6 % (lỗi thoáng qua). Khi thêm các cơ chế đã đề xuất, cấu hình ASIL D (CFG-4) qua ngưỡng với 99,4 %. Cấu hình ASIL B (CFG-3) qua ngưỡng 90 % với 95,7 %. Báo cáo này xét mục tiêu ASIL D, tức `PARA_ASIL_TARGET` = 2.

**ASIL B đã thêm lockstep cho miền AXI (SM-10A, REC-15):** đề xuất đầu tiên (CFG-2A) chỉ đạt 90,0 % và rớt nếu thiếu phần của SoC. Với SM-10A, CFG-3 vẫn đạt khi thiếu phần của SoC hoặc khi độ bao phủ của lockstep chỉ là 95 %. Diện tích tăng thêm khoảng 18 % so với đề xuất đầu tiên. SoC không phải làm thêm gì cho SM-10A.

**Việc bắt buộc của người tích hợp SoC:** bộ giám sát clock (SM-15), bộ giám sát reset (SM-16) và LBIST khi khởi động (SM-17) **nằm ngoài IP**, nhưng được tính vào điểm của CFG-3 và CFG-4. SoC phải tự làm các phần này theo mục 2. Nếu thiếu, dùng kết quả CFG-3N hoặc CFG-4N. Hai kết quả này vẫn qua ngưỡng, nhưng độ bao phủ của lockstep không còn cơ sở vì một lỗi clock hoặc reset có thể làm sai cả hai bản.

**Lockstep:** có ba vùng (serial và AXI cho ASIL B; serial, AXI và APB cho ASIL D), mỗi vùng chỉ một miền clock, không có synchronizer bên trong. Bản phụ nhận ngõ vào trễ 2 chu kỳ. Ngõ ra bản chính được trễ 2 chu kỳ chỉ trên đường so sánh, đường chức năng không bị trễ.

**Kiểm tra khi khởi động:** phần mềm tiêm được một lỗi vào từng bộ kiểm tra mới rồi đọc lại cảnh báo. Việc tiêm lỗi cần khóa mở, chỉ chạy một lần và không đổi giá trị chức năng. Hai cơ chế có sẵn (SM-02, SM-03) chưa có đường tiêm lỗi (REC-16).

**Rủi ro chính:**

1. Tỉ lệ lỗi là số giữ chỗ, độ bao phủ lấy từ tài liệu và lập luận, kích thước là ước tính từ RTL. Cần dữ liệu của nhà máy và tiêm lỗi thật.
2. Nếu chỉ tính logic chức năng, SPFM lỗi vĩnh viễn là 92,3 % cho ASIL B (đạt ngưỡng 90 %) và 98,8 % cho ASIL D (dưới ngưỡng 99 %) (mục 8).
3. Các cơ chế SM-04 đến SM-14 và tham số `PARA_ASIL_TARGET` chưa có trong RTL.
4. Logic ngắt `u_sts_irq` chưa có cơ chế bảo vệ, nên một lỗi trong chính khối này vẫn có thể báo done sai (REC-14). Lỗi báo done sai từ khối target đã được sửa trong RTL (BUG-055).
5. Diện tích tăng khoảng 64 % cho ASIL B và 83 % cho ASIL D.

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

This analysis describes the RTL below `m_qspi` (50 files, inventory `m_qspi_rtl_inventory.json`). Blocks, sizes and mechanisms come from the RTL; CFG-1 is the design as built.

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
| CFGSEND | u_cfg_send | IP | sends the configuration when it differs from the last sent bundle; holds commands until then | 742 | 89 | 0 | yes |
| APBDEC | u_apb_decode | IP | decodes APB into CSR, FIFO and head accesses, builds PRDATA and PSLVERR | 230 | 1 | 0 | yes |
| FRT | u_fifo_route | IP | TX data and strobe registers, selects the FIFO pair of the role | 374 | 37 | 0 | yes |
| STS | u_sts_irq | IP | busy, error code, interrupt set and output | 126 | 8 | 0 | yes |
| CSR | u_csr_qspi | IP | configuration, command, status and interrupt registers | 5188 | 261 | 0 | yes |
| IND | u_indirect | IP | snapshot of the indirect command (APB) and completion status (serial) | 1155 | 142 | 0 | yes |
| AXI | u_axi_xip | IP | checks AXI reads, builds the flash read command, drives the R and B channels | 3729 | 249 | 0 | yes |
| PACK | u_xip_rsp_pack | IP | packs FIFO words into AXI beats | 1355 | 127 | 0 | yes |
| XIPSER | u_xip_serial | IP | issues the XIP command, counts the bytes, marks a short read | 777 | 58 | 0 | yes |
| ARB | u_arb | IP | gives the engine to XIP or indirect commands | 1427 | 141 | 0 | yes |
| ENGRT | u_eng_route | IP | routes received words, stalls and errors to the owner | 27 | 1 | 0 | yes |
| ENG | u_controller_engine | IP | serial engine for 1, 2 and 4 lanes, drives SCLK, CS and IO | 7515 | 516 | 0 | yes |
| RSTSYNC | u_rst_sync | IP | reset synchronisers with scan bypass | 116 | 8 | 0 | yes |
| TGTCFG | u_tgt_cfg | IP | target settings and the enable that selects the pad drive | 131 | 10 | 0 | yes |
| PINMUX | u_pin_mux | IP | selects controller or target drive values for the IO pads | 32 | 0 | 0 | yes |
| EVT | u_ctrl_event_sync | IP | carries engine error events from serial to APB | 360 | 27 | 0 | yes |
| TXF | u_ctrl_tx_fifo | IP | indirect write data, APB to serial | - | - | - | yes |
| RXF | u_ctrl_rx_fifo | IP | indirect read data, serial to APB | - | - | - | yes |
| CDC | u_cdc | IP | command mailboxes and XIP response FIFO | - | - | - | yes |
| XF | u_xip_rsp_fifo | CDC | XIP read data, serial to AXI | - | - | - | yes |
| TXF_WR | u_afifo_wr | TXF | write pointer, full flag, synchroniser of the read pointer | 527 | 28 | 0 | yes |
| TXF_MEM | u_mem | TXF | flop storage, one-hot read select, read data register | 4595 | 560 | 0 | yes |
| TXF_RD | u_afifo_rd | TXF | read pointer, empty flag, synchroniser of the write pointer | 451 | 26 | 0 | yes |
| TXF_LVL | own logic, level flags | TXF | occupancy and status flags | 303 | 20 | 0 | yes |
| RXF_WR | u_afifo_wr | RXF | write pointer, full flag, synchroniser of the read pointer | 527 | 28 | 0 | yes |
| RXF_MEM | u_mem | RXF | flop storage, one-hot read select, read data register | 4595 | 560 | 0 | yes |
| RXF_RD | u_afifo_rd | RXF | read pointer, empty flag, synchroniser of the write pointer | 451 | 26 | 0 | yes |
| RXF_LVL | own logic, level flags | RXF | occupancy and status flags | 303 | 20 | 0 | yes |
| XF_WR | u_afifo_wr | XF | write pointer, full flag, synchroniser of the read pointer | 527 | 28 | 0 | yes |
| XF_MEM | u_mem | XF | flop storage, one-hot read select, read data register | 5142 | 628 | 0 | yes |
| XF_RD | u_afifo_rd | XF | read pointer, empty flag, synchroniser of the write pointer | 451 | 26 | 0 | yes |
| XF_LVL | own logic, level flags | XF | occupancy and status flags | 473 | 36 | 0 | yes |
| CFGMBX | u_cfg_mailbox_axi | IP | 84-bit configuration bundle, APB to AXI | 1450 | 175 | 0 | yes |
| CTLMBX | u_ctrl_mailbox_serial | IP | enable, role and clock polarity, APB to serial | 154 | 13 | 0 | yes |
| INDMBX | u_indirect_cmd_mailbox | CDC | 136-bit indirect command, APB to serial | 2282 | 279 | 0 | yes |
| XIPMBX | u_xip_req_mailbox | CDC | 147-bit XIP request, AXI to serial | 2458 | 301 | 0 | yes |
| RSPMBX | u_indirect_rsp_mailbox | CDC | completion status, serial to APB | 138 | 11 | 0 | yes |
| TGT | target role blocks | IP | target engine, TX head, target clocks and target FIFOs | 14265 | 1474 | 0 | no: target role only, which is excluded (AOU-02). Its pad drive is gated by u_tgt_cfg and u_pin_mux, which are analysed. Its frame events are gated with the target role in u_sts_irq (BUG-055); see DFI-10 |
| CKTREE | clock and reset distribution | IP | buffers that the layout tool adds; not visible in the RTL | 1670 | 0 | 0 | yes |
| TXF_EDC | EDC bits | TXF | 8 check bits stored with each word | 1120 | 136 | 0 | yes |
| RXF_EDC | EDC bits | RXF | 8 check bits stored with each word | 1120 | 136 | 0 | yes |
| XF_EDC | EDC bits | XF | 8 check bits stored with each word | 1120 | 136 | 0 | yes |
| EDC_APB | u_edc_apb | IP | generates the code of TX words at the APB port, checks RX words | 700 | 12 | 0 | yes |
| EDC_SER | u_edc_serial | IP | checks TX words, generates the code of RX and XIP words | 700 | 12 | 0 | yes |
| EDC_AXI | u_edc_axi | IP | checks XIP words at the AXI side | 350 | 6 | 0 | yes |
| CRC_APB | u_crc_apb | IP | code of the indirect command, configuration and control bundle, periodic refresh | 1650 | 66 | 0 | yes |
| CRC_AXI | u_crc_axi | IP | checks the configuration copy all the time, generates the XIP request code | 1450 | 46 | 0 | yes |
| CRC_SER | u_crc_serial | IP | checks each command before chip select falls | 1450 | 46 | 0 | yes |
| CRC_BITS | CRC bits of the mailboxes | CDC | code bits next to the bundles in the mailboxes | 860 | 108 | 0 | yes |
| LSS_COPY | u_dcls_ser copy | IP | second copy of ARB, XIPSER, ENGRT, ENG and the serial status flops | 9790 | 719 | 0 | yes |
| LSS_DLY | u_dcls_ser input delay | IP | delays every input of the copy by 2 cycles | 3950 | 658 | 0 | yes |
| LSS_CMP | u_dcls_ser comparator | IP | delays the main outputs by 2 cycles and compares | 1590 | 205 | 0 | yes |
| WDT_AXI | u_wdt_axi | IP | limits the time of an AXI burst, ends it with SLVERR | 450 | 40 | 0 | yes |
| WDT_APB | u_wdt_apb | IP | limits the time of an indirect command and of the AXI watchdog heartbeat | 450 | 40 | 0 | yes |
| CSRPAR | CSR parity | IP | one parity bit for each byte of the registers | 1380 | 33 | 0 | yes |
| CSRSHD | CSR shadow copy | IP | inverted copy of the registers, compared every cycle | 3000 | 261 | 0 | yes |
| LSA_COPY | u_dcls_axi copy | IP | second copy of AXI and PACK | 5084 | 376 | 0 | yes |
| LSA_DLY | u_dcls_axi input delay | IP | delays every input of the copy by 2 cycles | 3470 | 578 | 0 | yes |
| LSA_CMP | u_dcls_axi comparator | IP | delays the main outputs by 2 cycles and compares | 2970 | 393 | 0 | yes |
| LSP_COPY | u_dcls_apb copy | IP | second copy of APBDEC and the APB part of IND | 1345 | 140 | 0 | yes |
| LSP_DLY | u_dcls_apb input delay | IP | delays every input of the copy by 2 cycles | 3110 | 518 | 0 | yes |
| LSP_CMP | u_dcls_apb comparator | IP | delays the main outputs by 2 cycles and compares | 4150 | 545 | 0 | yes |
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
| AOU-09 | Command time | open | The software splits long indirect commands and holds RREADY and the clock divider in a range where each command and burst ends before the watchdog limit of 5 ms at most. The largest length with a slow divider takes longer than that. |
| AOU-10 | Bus codes | open | For PARA_ASIL_TARGET 2 the bus managers generate the codes of address and write data and check the code of the read data (SM-11). |
| AOU-11 | Alarm | open | The SoC connects both rails of the alarm, treats equal rails as an alarm, and reaches the safe state within the FTTI. |
| AOU-12 | Scan | open | i_scan_mode is tied to 0 in the mission mode by logic that a single fault cannot switch without an alarm. |
| AOU-13 | Budget | open | The IP may use 10 % of the item target, and the lifetime is 10 000 operating hours. |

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
| HSR-05 | Each input pad shall be sampled by two flops of i_clk_serial outside the lockstep, and the samples shall be compared. | D | TSR-01 | SM-13 | fault injection and directed test |
| HSR-06 | A burst or command longer than the programmed limit, 5 ms at most, shall end with an error. | D | TSR-04 | SM-07 | fault injection and directed test |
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
| SM-03 | Command legality check | plausibility check | An illegal command field is refused before chip select falls. | sticky fl_err, SLVERR for XIP | 10.00 % | 10.00 % | 0.011 | 10 | about 15 of the 136 command bits can become illegal, so 10 %; a detected fault latches an alarm or error, so it is not latent | assumed |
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
| SM-02 | XIP short read check | partial | m_qspi_xip_serial.sv:77, m_qspi_xip_serial.sv:116, m_qspi_xip_rsp_pack.sv:130, m_qspi_xip_rsp_pack.sv:164 | no check of data, address or of words lost after the FIFO; no error injection |
| SM-03 | Command legality check | partial | m_qspi_controller_engine.sv:256, m_qspi_controller_engine.sv:828 | a wrong but legal opcode or address is accepted; no error injection |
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
| m_qspi/u_ctrl_event_sync | NOT covered | - | FM-071, FM-072 |
| m_qspi/u_ctrl_tx_fifo/u_afifo_wr | covered | SM-04, SM-07 | - |
| m_qspi/u_ctrl_tx_fifo/u_mem | covered | SM-04 | - |
| m_qspi/u_ctrl_tx_fifo/u_afifo_rd | covered | SM-04, SM-07 | - |
| m_qspi/u_ctrl_tx_fifo/own logic, level flags | covered | SM-04 | - |
| m_qspi/u_ctrl_rx_fifo/u_afifo_wr | covered | SM-04, SM-07 | - |
| m_qspi/u_ctrl_rx_fifo/u_mem | covered | SM-04 | - |
| m_qspi/u_ctrl_rx_fifo/u_afifo_rd | covered | SM-04, SM-07 | - |
| m_qspi/u_ctrl_rx_fifo/own logic, level flags | covered | SM-04 | - |
| m_qspi/u_cdc/u_xip_rsp_fifo/u_afifo_wr | covered | SM-04, SM-07 | - |
| m_qspi/u_cdc/u_xip_rsp_fifo/u_mem | covered | SM-04 | - |
| m_qspi/u_cdc/u_xip_rsp_fifo/u_afifo_rd | covered | SM-04, SM-07 | - |
| m_qspi/u_cdc/u_xip_rsp_fifo/own logic, level flags | covered | SM-04 | - |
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

| ID | Initiator | Elements | Coupling mechanism | Measure | Residual |
|---|---|---|---|---|---|
| DFI-01 | Common clock | each lockstep pair SM-06, SM-10A, SM-10B; both captures of SM-13 | one clock for main and copy | copy runs 2 cycles late; external clock monitor SM-15 (AOU-04) | low with SM-15, open without it |
| DFI-02 | Common reset | each lockstep pair | one synchronised reset for both | separate reset synchroniser for the copy, released 2 cycles later; external reset monitor SM-16 (AOU-05) | low with SM-16, open without it |
| DFI-03 | Common supply and temperature | each lockstep pair | one supply domain | 2 cycle offset; supply and temperature monitor in the SoC (AOU-07) | to be confirmed by the integrator |
| DFI-04 | Placement | each lockstep pair; both captures of SM-13 | adjacent cells, shared routing | separate regions in the floorplan | to be verified in layout |
| DFI-05 | Shared input value | each lockstep pair | both copies use the same synchronised value | each such value carries its own code (SM-04, SM-05) or is compared (SM-13); a separate synchroniser for each copy would cause false alarms | single control bits such as FIFO flags are covered by SM-04 and SM-07; the error event synchroniser is not covered (REC-14) |
| DFI-06 | Scan logic | all clocks and resets | i_scan_mode switches every clock and reset mux | tie-off of the integrator (AOU-12) | to be confirmed by the integrator |
| DFI-07 | Synthesis | each lockstep pair, CSR shadow copy, EDC logic | the tool can merge equal flops | keep constraints on both copies and both samplers, and a netlist check | to be verified after synthesis |
| DFI-08 | Shared alarm collector | all checkers and u_fault | one collector for all alarms | dual-rail output, start-up injection SM-12; SLVERR is a second path | low |
| DFI-09 | Shared pads | both captures of SM-13 | the same input pads | image CRC or ECC (AOU-03) | outside the IP |
| DFI-10 | Fault in the excluded target blocks | u_target_engine, u_sts_irq, u_pin_mux | the frame events of the target share the interrupt causes with the controller; the target shares the pads | u_sts_irq accepts the frame events only when the target was enabled 2 cycles before (BUG-055); the pad drive is gated by u_tgt_cfg | a false done now needs a second fault, in the gate or in the role bit; a false tx_err or rx_err from the target error toggles is still possible and leads to the safe state |

## 8. FMEDA results

### Sensitivity of the result

| Check | CFG-3, limit 90 % | CFG-4, limit 99 % |
|---|---|---|
| SPFM as counted by the method, permanent / transient | 95.7 % / 98.8 % | 99.4 % / 99.7 % |
| Without the SoC part (CFG-3N, CFG-4N) | 95.5 % / 98.7 % | 99.2 % / 99.7 % |
| SPFM over the functional logic alone | 92.3 % / 97.7 % | **98.8 %** / 99.4 % |
| Every coverage capped at 99 % | 95.7 % / 98.5 % | 99.4 % / 99.5 % |
| Lockstep coverage 97 % in place of 99 % | 95.4 % / 98.5 % | 99.1 % / 99.5 % |
| Lockstep coverage 95 % in place of 99 % | 95.1 % / 98.3 % | **98.9 %** / 99.3 % |

Bold values miss the limit. Values are rounded down. Two weaknesses together are worse: without the SoC part and with 97 % lockstep coverage, CFG-4N reaches 98.9 % and fails ASIL D, while CFG-3N still passes ASIL B with 95.2 %.

**The ASIL B set now has a margin of 5.7 points.** The first proposal (CFG-2A) had about 0.01 points. The AXI lockstep SM-10A was added for this reason (REC-15). The steps and the next options:

| Set | SPFM permanent / transient | Without the SoC part | Functional logic alone | Area |
|---|---|---|---|---|
| CFG-2A, without SM-10A | 90.0 % / 94.3 % | **89.7 %** / 94.3 % | **84.0 %** / 91.1 % | 46 % |
| CFG-3, with SM-10A | 95.7 % / 98.8 % | 95.5 % / 98.7 % | 92.3 % / 97.7 % | 64 % |
| CFG-3 with SM-11 (not selected) | 97.5 % / 99.6 % | 97.3 % / 99.6 % | 95.5 % / 99.4 % | 66 % |
| CFG-3 with SM-10B (not selected) | 96.3 % / 98.9 % | 96.2 % / 98.9 % | 92.7 % / 97.8 % | 78 % |

The largest residual rate of CFG-3 is now an upset in the CSR access registers (FM-027). SM-11 covers it, but only target 2 has SM-11.

The method counts the hardware of the mechanisms as safety related, and that hardware has no single-point faults, so it raises the SPFM. The rows for the functional logic alone leave it out (OI-07).

Limits for ASIL D: SPFM >= 99 %, LFM >= 90 %, PMHF < 1 FIT (10 % share of the item target).

Selected configuration, failure modes ranked by residual failure rate:

| Row | Block | Type | Failure mode | Lambda (FIT) | DC RF | Residual (FIT) |
|---|---|---|---|---|---|---|
| FM-057 | ENG | transient | Opcode, address, data or lane wrong | 0.18834 | 99.00 % | 0.001883 |
| FM-025 | CSR | transient | Register bit wrong | 0.08091 | 99.00 % | 0.000809 |
| FM-018 | STS | transient | False done | 0.00080 | 0.00 % | 0.000800 |
| FM-035 | AXI | transient | Wrong address, length or command | 0.07470 | 99.00 % | 0.000747 |
| FM-072 | EVT | transient | Error event lost | 0.00675 | 0.00 % | 0.000675 |
| FM-059 | ENG | transient | Wrong phase, count or stuck state | 0.06708 | 99.00 % | 0.000671 |
| FM-049 | ARB | transient | Command bit wrong | 0.06698 | 99.00 % | 0.000670 |
| FM-041 | PACK | transient | Beat data or byte lane wrong | 0.05080 | 99.00 % | 0.000508 |
| FM-027 | CSR | transient | Address, write or read data wrong | 0.03654 | 99.00 % | 0.000365 |
| FM-037 | AXI | transient | Wrong RDATA, RID, RRESP or RLAST | 0.03112 | 99.00 % | 0.000311 |
| FM-111 | XF_MEM | transient | Stored bit wrong | 0.30458 | 99.90 % | 0.000305 |
| FM-083 | TXF_MEM | transient | Stored bit wrong | 0.27160 | 99.90 % | 0.000272 |
| FM-097 | RXF_MEM | transient | Stored bit wrong | 0.27160 | 99.90 % | 0.000272 |
| FM-045 | XIPSER | transient | Word, length tag or error tag wrong | 0.02320 | 99.00 % | 0.000232 |
| FM-006 | CFGSEND | transient | Copy of the last sent bundle wrong | 0.04316 | 90.00 % | 0.000216 |

The complete tables are in the workbook.

## 9. Safety score of each configuration

CFG-3 is `PARA_ASIL_TARGET` 1 and CFG-4 is `PARA_ASIL_TARGET` 2. Both count the external mechanisms SM-15, SM-16 and SM-17. **The verdict column of this table uses the limits of ASIL D for every row.**

| Config | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Verdict | Failed gates | Worst row | At integration | Element alone |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| CFG-0 | No mechanism | 2.71 % | 3.49 % | 100.00 % | 2.2453 | 0.00 % | 43.7 | FAIL (estimate) | SPFM permanent, SPFM transient, PMHF | FM-111 | - | same |
| CFG-1 | RTL as built | 5.00 % | 6.23 % | 60.69 % | 2.1820 | 0.00 % | 39.2 | FAIL (estimate) | SPFM permanent, SPFM transient, LFM, PMHF | FM-111 | - | same |
| CFG-2 | ASIL B without lockstep | 72.83 % | 80.06 % | 95.27 % | 0.5730 | 22.27 % | 71.1 | FAIL (estimate) | SPFM permanent, SPFM transient | FM-057 | SM-15, SM-16, SM-17 | FAIL (estimate), 71.1 |
| CFG-2A | ASIL B without AXI lockstep | 90.01 % | 94.36 % | 94.68 % | 0.2130 | 46.34 % | 70.6 | FAIL (estimate) | SPFM permanent, SPFM transient | FM-035 | SM-15, SM-16, SM-17 | FAIL (estimate), 70.5 |
| CFG-3 | ASIL B set | 95.79 % | 98.81 % | 94.37 % | 0.0571 | 64.29 % | 72.6 | FAIL (estimate) | SPFM permanent, SPFM transient | FM-027 | SM-15, SM-16, SM-17 | FAIL (estimate), 72.3 |
| CFG-4 | ASIL D set | 99.42 % | 99.75 % | 94.23 % | 0.0133 | 82.63 % | 94.2 | PASS (estimate) | - | FM-057 | SM-15, SM-16, SM-17 | PASS (estimate), 94.2 |
| CFG-3N | ASIL B set, SoC part missing | 95.59 % | 98.79 % | 93.57 % | 0.0583 | 64.29 % | 72.3 | FAIL (estimate) | SPFM permanent, SPFM transient | FM-027 | - | same |
| CFG-4N | ASIL D set, SoC part missing | 99.25 % | 99.73 % | 94.23 % | 0.0145 | 82.63 % | 94.2 | PASS (estimate) | - | FM-057 | - | same |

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

## 10. Verification and fault injection plan

Nothing in this plan has been run. The mechanisms do not exist in the RTL yet.

| ID | Target | Fault model | Mechanism | Pass criterion |
|---|---|---|---|---|
| FI-01 | FIFO storage, pointers, read select | bit flip and stuck-at | SM-04 | measured coverage not below the FMEDA value, alarm within the FDTI |
| FI-02 | mailbox bundles and handshakes | bit flip and stuck-at | SM-05 | no chip select edge with a wrong command |
| FI-03 | each flop of the serial main copy and of the second copy | bit flip and stuck-at | SM-06 | measured coverage at least 99 % |
| FI-04 | AXI and APB lockstep copies | bit flip and stuck-at | SM-10A | measured coverage at least 99 % |
| FI-05 | both pad samplers | bit flip and stuck-at | SM-13 | each flip found; no false alarm in the regression |
| FI-06 | registers | bit flip | SM-09 | alarm within 10 cycles |
| FI-07 | handshakes on both sides | stuck-at | SM-07 | error answer before the FTTI |
| FI-08 | SoC: each clock and reset of the IP | stop, wrong frequency, unexpected reset | SM-15 | SoC alarm within 1 ms while the IP does not run |
| FI-09 | APB, AXI and CSR access registers | bit flip between the check and the access | SM-11 | alarm at the end of the access |

## 11. Open issues

| ID | Issue | Owner | Impact |
|---|---|---|---|
| OI-01 | All failure rates are placeholders, and the coverages come from literature or argument. | foundry contact, safety manager | the verdict is an estimate and not sign-off evidence |
| OI-02 | The specification states in section 18 that the IP makes no safety decision, that it has no fault detection and no watchdog, and defers the safety target to the integrator (DEC-007). The analysis needs PARA_ASIL_TARGET, new ports and registers. | designer | the specification and the RTL need an update before this result applies |
| OI-03 | None of SM-04 to SM-14 exists in the RTL. Their sizes are estimates. | designer | area, SPFM and LFM change after the RTL is written |
| OI-04 | The clock and reset buffers are not in the RTL; their size is an estimate. | physical design | share of the failure rate that the external monitors cover |
| OI-05 | Bytes that already left the pads cannot be recalled. An engine fault in the middle of a program command is indicated, not prevented. | system engineer | SG-02 needs the verify step of AOU-08 |
| OI-06 | The command CRC adds up to 12 clock cycles before a command starts, and the pad sampler of SM-13 adds one serial cycle to the read path. | designer | first word latency of XIP; the read timing at the smallest divider needs a check |
| OI-07 | The SPFM counts the hardware of the mechanisms as safety related, as the method allows. That hardware has no single-point faults and raises the result. Counted over the functional logic alone, the permanent SPFM is below the limit for both targets (see section 8). | safety manager | the margin is small; the assessor may ask for the stricter count |
| OI-08 | The registers for the key, the injection and the alarm status have no address in the CSR map yet. | designer | HSR-10 and HSR-16 need a new version of the CSR workbook |
| OI-10 | Gate counts are text estimates of the RTL scan, not synthesis results. The synthesis of 2026-12-27 with XIP reports 5569 flops, the scan 5926. | designer | share of each block in the failure rate |
| OI-11 | This analysis describes the RTL of specification 0.19. Specification 0.20 adds the RX sample delay, data-only and full-duplex commands, FIFO levels, DMA requests and the SCLK wait, and synchronizes each FIFO pointer and the target CS once per clock domain. These parts have no failure modes, mechanisms or failure rates here yet. | safety analyst | The scores do not cover the RTL of specification 0.20. Repeat the RTL scan and update the block list and the FMEDA before the ASIL B and D mechanisms are implemented. |

## 12. Improvement recommendations

The effect is that of the recommendation alone, added to CFG-1.

| ID | Priority | Finding | Change | Mechanisms | Blocks | Effect | Alternative | Verification | Status |
|---|---|---|---|---|---|---|---|---|---|
| REC-01 | must | Read and write words cross three FIFOs without a code. The FIFO read select is a separate one-hot copy of the pointer (m_qspi_fifo_mem.sv:54); one upset returns wrong words with OKAY until the next reset. The overflow and underflow flags are open (m_qspi_async_fifo.sv:93, m_qspi_async_fifo.sv:117). | Add SM-04: CRC-8 with a sequence count around u_ctrl_tx_fifo, u_ctrl_rx_fifo and u_xip_rsp_fifo. | SM-04 | u_ctrl_tx_fifo, u_ctrl_rx_fifo, u_xip_rsp_fifo | 2.1820 -> 1.1728 FIT, score 39.2 -> 54.3, area 7.95 % | Parity for each byte: smaller, but misses a wrong entry. | Flip each storage, pointer and select bit; measure the coverage. | accepted |
| REC-02 | must | A bit of a command or configuration bundle can change in the mailboxes (m_qspi_mailbox.sv:53, m_qspi_mailbox.sv:82) and stays legal; the legality check sees about 10 % (m_qspi_controller_engine.sv:256). | Add SM-05: CRC-16 with each bundle, check before chip select falls, refresh of the AXI configuration copy each millisecond. | SM-05, SM-03 | u_cfg_mailbox_axi, u_ctrl_mailbox_serial, u_indirect_cmd_mailbox, u_xip_req_mailbox | 2.1820 -> 1.7552 FIT, score 39.2 -> 42.7, area 8.42 % | Two copies of each mailbox: more flops than the code. | Flip each bundle bit; no chip select edge may follow. | accepted |
| REC-03 | must | The engine, the arbiter and the XIP serial block have no redundancy; the engine is the largest control block of the IP. | Add SM-06 in i_clk_serial. Split the serial status part out of m_qspi_indirect (m_qspi_indirect.sv:131), because that module holds two clock domains today. Compare SCLK, CS and IO at the engine flops. | SM-06 | u_controller_engine, u_arb, u_xip_serial, u_eng_route | 2.1820 -> 1.8213 FIT, score 39.2 -> 40.4, area 23.87 % | State coding and counters with parity: smaller, but low coverage. | Fault injection on both copies; CDC check of the boundary; regression without a false alarm. | accepted |
| REC-04 | must | The engine takes the input pads straight into its receive shifter (m_qspi_controller_engine.sv:749). Two lockstep copies would sample the pads separately. | Add SM-13: move the pad sampler out of the engine, sample each pad twice in i_clk_serial, feed both copies from the first sample and compare the second. This adds one serial cycle to the read path. | SM-13 | u_controller_engine | 2.1820 -> 2.1792 FIT, score 39.2 -> 39.1, area 0.20 % | Rely on the image CRC only (AOU-03): no hardware, but the detection time depends on software. | Flip each sample bit; check the read timing at the smallest divider. | accepted |
| REC-05 | must | A lost word or handshake blocks AXI or an indirect command for ever. An XIP burst with RREADY low also waits without limit and holds the engine (m_qspi_xip_serial.sv:81; specification section 18). The IP has no watchdog. | Add SM-07 in the AXI and APB domains with a programmable limit and an error answer. | SM-07, SM-02 | u_axi_xip, u_xip_rsp_pack, u_indirect | 2.1820 -> 2.0891 FIT, score 39.2 -> 40.3, area 1.40 % | Bus watchdog of the SoC: possible for AXI, not for the indirect command. | Hold each handshake; the transfer ends with an error in time. | accepted |
| REC-06 | must | No register is checked, so an upset changes the opcode, address or timing of later commands. | Add SM-08 for target 1 or SM-09 for target 2. The CSR file is generated, so the generator or a wrapper has to provide it. | SM-08, SM-09 | u_csr_qspi | 2.1820 -> 2.0812 FIT, score 39.2 -> 38.8, area 6.82 % | Periodic readback by software: no hardware, slower. | Flip each register bit; alarm in the next cycles. | accepted |
| REC-07 | must | There is no alarm output and no way to test a checker. | Add SM-12: alarm collector with dual-rail output, status and error injection registers. The interrupt injection of today is not a fault injection. | SM-12 | m_qspi | 2.1820 -> 2.1820 FIT, score 39.2 -> 41.1, area 2.33 % | Use the interrupt: single rail and maskable by software. | Inject into each checker; see the alarm on both rails. | accepted |
| REC-08 | must | The IP cannot see a failed clock or reset, and this function stays outside the IP by decision. | SoC integrator: build SM-15 and SM-16 as in AOU-04 and AOU-05. IP: bring out the three synchronised resets for observation. | SM-15, SM-16 | clock and reset distribution, u_rst_sync | 2.1820 -> 2.1789 FIT, score 39.2 -> 39.5, area 0.00 % | Monitors inside the IP: rejected, they need an independent clock that the IP does not have. | SoC test: stop and slow each clock, force each reset, see the alarm within 1 ms. | accepted |
| REC-09 | must | The AXI and APB logic is a single point: address, beat packing and register access. ASIL D needs both covered; ASIL B needs the AXI part for its margin (REC-15). | Add SM-10A in i_clk_axi for targets 1 and 2, and SM-10B in i_clk_apb for target 2. | SM-10A, SM-10B | u_axi_xip, u_xip_rsp_pack, u_apb_decode, u_indirect | 2.1820 -> 1.9270 FIT, score 39.2 -> 38.8, area 31.34 % | Codes through the packer instead of a second copy: smaller, but the address path stays open. | Fault injection on both copies; CDC check of the boundary. | accepted |
| REC-10 | must | For ASIL D the bus ports and the CSR access registers carry bare data, and the CSR holds the APB address in a register before it is used (reg_addr in m_vlsit_csr_qspi.sv). | Add SM-11 for target 2 with codes on the AXI and APB ports, and compare the held address with the bus address at the end of the access. | SM-11 | u_csr_qspi, u_apb_decode, u_axi_xip | 2.1820 -> 2.1100 FIT, score 39.2 -> 40.0, area 2.02 % | Readback by software (AOU-08) for registers only. | Flip each port and access register bit, also between the check and the access. | accepted |
| REC-15 | must | Without SM-10A the ASIL B set (CFG-2A) passes the SPFM limit by about 0.01 points and fails without the SoC part or with 97 % lockstep coverage. The AXI logic then holds the largest residual rates. | Add SM-10A to target 1. Decided on 2026-12-27; CFG-3 contains it. It gives 95.7 % for about 18 % more area and needs nothing from the SoC. | SM-10A | u_axi_xip, u_xip_rsp_pack | 2.1820 -> 1.9935 FIT, score 39.2 -> 38.6, area 17.94 % | SM-11 for target 1: 93.2 % for about 2 % more area, but the SoC has to generate and check bus codes (AOU-10), and the functional logic alone stays below 90 %. | Score of the extended set; fault injection as for REC-09. | accepted |
| REC-11 | should | A stuck fault in a checker stays latent without a start-up test. | SoC integrator: run LBIST on the IP at power-up (AOU-06). | SM-17 | m_qspi | 2.1820 -> 2.1820 FIT, score 39.2 -> 54.1, area 0.00 % | Error injection SM-12 alone: tests the alarm path, not the whole checker. | Measured stuck-at coverage of the LBIST. | accepted |
| REC-12 | should | The pad mux sits behind the lockstep outputs, and its select is an APB flop (m_qspi_tgt_cfg.sv:84). | Add SM-14 for target 2. | SM-14 | u_pin_mux, u_tgt_cfg | 2.1820 -> 2.1815 FIT, score 39.2 -> 38.6, area 0.38 % | Accept the gap for target 1, as done here: the logic is very small. | Force each mux output during a command. | accepted |
| REC-13 | should | The done event of the target role entered the shared interrupt without a role gate. One fault in a target flop reported a running controller command as done. | Done in the RTL as BUG-055: u_sts_irq gates the three frame events with the target enable delayed by 2 cycles. The first proposal, a gate with the undelayed enable, was wrong: it lost genuine events when qspi_ctrl was written at the end of a frame. | - | u_sts_irq, target role blocks | not visible in the metrics | Software reads busy as well as done (AOU-08). | TC_TOP_TGT_FAULT (faults forced in the target engine), TC_TOP_TGT_EN_EDGE, and an equivalence proof of the fault-free function. | done |
| REC-14 | should | In every set the interrupt logic u_sts_irq and the error event synchroniser have no mechanism. A false done is not detected. | Extend SM-10B to u_sts_irq, and let software compare done with the coded completion status of SM-05. | SM-10B | u_sts_irq, u_ctrl_event_sync | 2.1820 -> 2.1155 FIT, score 39.2 -> 37.2, area 13.40 % | Software reads busy as well as done (AOU-08). | Force the done event; see the alarm. | proposed |
| REC-16 | should | The two existing checks have no controlled test: no hardware makes a read end early. An illegal field written by software reaches the legality check, but only for the field that is used. | Add injection for SM-02 (drop the last bytes of one read) and SM-03 (mark one command as illegal at the check). | SM-02, SM-03 | u_xip_serial, u_controller_engine | not visible in the metrics | Test them in production only: a later defect stays latent, but SM-04, SM-05 and SM-06 cover the same faults. | Inject once for each check; see SLVERR or the error flag, then a good transfer. | accepted |
| REC-17 | could | The delay flops of the lockstep inputs are large because the command bundles are wide. | Study whether the held mailbox payload can enter the copy without delay flops, with only its valid signal delayed. | - | u_dcls_ser input delay, u_dcls_apb input delay | not visible in the metrics | Keep all inputs delayed, as counted here. | Proof that the payload is stable for the whole offset. | proposed |

### Effect of further mechanisms

Start: CFG-1 RTL as built

| SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|
| 5.00 % | 6.23 % | 60.69 % | 2.1820 | 0.00 % | 39.2 | SPFM permanent, SPFM transient, LFM, PMHF |

Each further mechanism alone:

| Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|
| SM-04 | Word EDC with sequence | 46.45 % | 54.44 % | 75.47 % | 1.1728 | 7.95 % | 54.3 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-05 | Command and configuration CRC | 27.37 % | 29.00 % | 61.47 % | 1.7552 | 8.42 % | 42.7 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-06 | Serial domain lockstep (DCLS) | 41.92 % | 42.14 % | 40.56 % | 1.8213 | 23.87 % | 40.4 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-10A | AXI domain lockstep (DCLS) | 30.85 % | 34.17 % | 34.84 % | 1.9935 | 17.94 % | 38.6 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-09 | CSR shadow copy | 17.71 % | 15.37 % | 57.12 % | 2.0812 | 4.67 % | 39.4 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-08 | CSR parity | 12.14 % | 11.07 % | 46.99 % | 2.0843 | 2.14 % | 38.5 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-07 | Transaction watchdogs | 11.77 % | 11.76 % | 64.21 % | 2.0891 | 1.40 % | 40.3 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-11 | Bus EDC | 12.33 % | 9.73 % | 63.48 % | 2.1100 | 2.02 % | 40.0 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-10B | APB domain lockstep (DCLS) | 21.13 % | 28.44 % | 23.15 % | 2.1155 | 13.40 % | 37.2 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-16 | External reset monitor (at integration, AOU-05) | 5.25 % | 6.35 % | 62.07 % | 2.1791 | 0.00 % | 39.4 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-13 | Duplicate capture | 5.55 % | 6.60 % | 59.91 % | 2.1792 | 0.20 % | 39.1 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-14 | Pad output monitor | 5.56 % | 6.67 % | 55.69 % | 2.1815 | 0.38 % | 38.6 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-15 | External clock monitor (at integration, AOU-04) | 5.21 % | 6.23 % | 61.88 % | 2.1818 | 0.00 % | 39.3 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-17 | External start-up LBIST (at integration, AOU-06) | 5.00 % | 6.23 % | 95.42 % | 2.1820 | 0.00 % | 54.1 | SPFM permanent, SPFM transient, PMHF |
| SM-12 | Alarm collector with self-test | 7.77 % | 8.89 % | 71.68 % | 2.1820 | 2.33 % | 41.1 | SPFM permanent, SPFM transient, LFM, PMHF |

Step by step, largest gain first:

| Step | Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|---|
| 1 | SM-17 | External start-up LBIST (at integration, AOU-06) | 5.00 % | 6.23 % | 95.42 % | 2.1820 | 0.00 % | 54.1 | SPFM permanent, SPFM transient, PMHF |
| 2 | SM-04 | Word EDC with sequence | 46.45 % | 54.44 % | 96.85 % | 1.1728 | 7.95 % | 66.1 | SPFM permanent, SPFM transient, PMHF |
| 3 | SM-06 | Serial domain lockstep (DCLS) | 71.66 % | 76.13 % | 95.21 % | 0.8121 | 31.83 % | 71.1 | SPFM permanent, SPFM transient |
| 4 | SM-11 | Bus EDC | 75.69 % | 78.28 % | 95.26 % | 0.7400 | 33.85 % | 71.2 | SPFM permanent, SPFM transient |
| 5 | SM-07 | Transaction watchdogs | 79.28 % | 81.12 % | 94.96 % | 0.6507 | 35.26 % | 71.4 | SPFM permanent, SPFM transient |
| 6 | SM-15 | External clock monitor (at integration, AOU-04) | 79.43 % | 81.12 % | 94.95 % | 0.6505 | 35.26 % | 71.4 | SPFM permanent, SPFM transient |
| 7 | SM-16 | External reset monitor (at integration, AOU-05) | 79.52 % | 81.15 % | 94.94 % | 0.6495 | 35.26 % | 71.4 | SPFM permanent, SPFM transient |
| 8 | SM-13 | Duplicate capture | 79.76 % | 81.26 % | 94.94 % | 0.6466 | 35.46 % | 71.4 | SPFM permanent, SPFM transient |
| 9 | SM-14 | Pad output monitor | 79.89 % | 81.33 % | 94.92 % | 0.6461 | 35.85 % | 71.3 | SPFM permanent, SPFM transient |
| 10 | SM-08 | CSR parity | 83.43 % | 84.22 % | 94.62 % | 0.5484 | 38.00 % | 71.0 | SPFM permanent, SPFM transient |
| 11 | SM-05 | Command and configuration CRC | 93.23 % | 96.24 % | 94.82 % | 0.1404 | 46.42 % | 72.0 | SPFM permanent, SPFM transient |
| 12 | SM-10A | AXI domain lockstep (DCLS) | 97.58 % | 99.68 % | 94.45 % | 0.0172 | 64.37 % | 77.9 | SPFM permanent |
| 13 | SM-09 | CSR shadow copy | 99.28 % | 99.69 % | 94.61 % | 0.0142 | 69.04 % | 95.1 | none |

CFG-1+SM-17+SM-04+SM-06+SM-11+SM-07+SM-15+SM-16+SM-13+SM-14+SM-08+SM-05+SM-10A+SM-09 reaches every gate (estimate).

Largest residual failure modes that remain at the end of the path:

| Row | Block | Type | Failure mode | DC RF | Residual (FIT) |
|---|---|---|---|---|---|
| FM-057 | u_controller_engine | transient | Opcode, address, data or lane wrong | 99.00 % | 0.001883 |
| FM-025 | u_csr_qspi | transient | Register bit wrong | 99.00 % | 0.000809 |
| FM-018 | u_sts_irq | transient | False done | 0.00 % | 0.000800 |
| FM-035 | u_axi_xip | transient | Wrong address, length or command | 99.00 % | 0.000747 |
| FM-072 | u_ctrl_event_sync | transient | Error event lost | 0.00 % | 0.000675 |
| FM-059 | u_controller_engine | transient | Wrong phase, count or stuck state | 99.00 % | 0.000671 |
| FM-049 | u_arb | transient | Command bit wrong | 99.00 % | 0.000670 |
| FM-041 | u_xip_rsp_pack | transient | Beat data or byte lane wrong | 99.00 % | 0.000508 |

## 13. Abbreviations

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
