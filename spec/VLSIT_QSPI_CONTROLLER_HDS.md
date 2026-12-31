---
document_type: asic_ip_design_specification
document_id: "VLSIT-QSPI-SPEC"
title: "QSPI Controller and Target IP Design Specification"
ip_name: "QSPI Controller and Target IP"
version: "0.23"
status: "Draft"
language: "SystemVerilog IEEE 1800-2017"
rtl_rules: "VLSIT_RTL_Design_Rule.md"
csr_spec: "VLSIT_CSR_Specification_Template.xlsx"
---

# QSPI Controller and Target IP Design Specification

> **Purpose:** Normative design contract for architecture, RTL, verification, DFT, and physical integration of this IP.
>
> A value that this IP cannot fix is marked with its owner (SoC integrator or product owner) and the decision ID in [Assumptions, dependencies, and decisions](#20-assumptions-dependencies-and-decisions), where its impact is recorded.
>
> Requirement terms: **shall** = mandatory and testable; **should** = recommended; **may** = optional. Give every mandatory requirement a stable REQ-<AREA>-<NNN> identifier and a verification method.

## Revision history

| Version | Date | Update |
|---|---|---|
| 0.23 | 2026-12-31 | **The ASIL D set (`PARA_ASIL_TARGET` 2) is in the RTL**, so all three values can be built. Value 0 stays the default; values 0 and 1 are proven equivalent to version 0.22. New modules `m_qspi_dcls_apb`, `m_qspi_bus_code_apb`, `m_qspi_bus_code_axi` and `m_qspi_pad_mon` (14.2). Added from the RTL: what a change of the APB bus after the SETUP cycle does (6.7, ERR-010), and that the data of an empty RX FIFO is not compared by the APB lockstep (18.2). TEST-029 and TEST-030 are written and TEST-028 also flips two bits of one byte (15.2). |
| 0.22 | 2026-12-30 | **The ASIL B set (`PARA_ASIL_TARGET` 1) is in the RTL.** Value 0 is still the default and is proven equivalent to the RTL before the change. Value 2 is not in the RTL yet: it stops the elaboration with a named error. Added after fault injection: in fail-stop `qspi_sts.busy` reads 0, because a faulty flop could otherwise hold it HIGH until the reset (10.1, 12, 18.2). New modules `m_qspi_csr_map` and `m_qspi_pad_if` (14.2). TEST-021 to TEST-028, TEST-031 and TEST-032 are written; TEST-029 and TEST-030 belong to value 2 (15.2). |
| 0.21 | 2026-12-29 | **Safety mechanisms specified as a build option; not in the RTL yet.** New parameter `PARA_ASIL_TARGET`: 0 none (default, behaves as 0.20), 1 ASIL B set, 2 ASIL D set (DEC-025). New: REQ-SAFE-001 to 013, CFG-ASIL-B and CFG-ASIL-D (4), five output and three input ports for values 1 and 2 (6.2), bus codes (6.7), registers at `0x44` to `0x5C` (11.3), ERR-007 to ERR-011 (12), mechanisms, lockstep regions and duties of the integrator (18.2, 18.3), synthesis constraints (17.3), TEST-021 to 032 (15.2). A watchdog ends a transfer that takes too long, also one that waits with `sclk_wait`. The RTL has neither the parameter nor the ports and behaves as value 0. Its hierarchy is prepared since 2026-12-29: `m_qspi_serial_core`, `m_qspi_rx_sampler` and `m_qspi_indirect_rsp` are new modules, and the engine and the arbiter have an abort input that is tied to 0 (14.2). Ports, registers and behavior are those of 0.20. |
| 0.20 | 2026-12-27 | Three functions added (DEC-022 to DEC-024): RX sample delay; indirect commands without opcode, also full duplex; FIFO levels with interrupts, DMA requests and SCLK wait. New: four registers at `0x60` to `0x6C`, two fields in `qspi_cmd`, two bits in each interrupt register, four ports, REQ-MODE-012 to 014, REQ-IF-006 to 008, TEST-018 to 020. `qspi_id.ver_minor` becomes 1. With the reset values the serial pins, FIFOs and interrupt output behave as in 0.19. The text was approved by the user on 2026-12-27. Since 2026-12-28 the RTL contains all three functions, and `qspi_id` reads `0x51530101`. Each FIFO pointer and the target CS now have one synchronizer for each destination domain (7.2), which removes CDC finding F-01. The block diagram and its signal table are redrawn from the RTL (5.2, 6.4). |
| 0.19 | 2026-12-27 | BUG-055: `m_qspi_sts_irq` accepts the frame events of the target engine only when the target was enabled two `i_clk_apb` cycles before (6.5). A fault in the target engine can no longer report a running controller command as done. No change of function without a fault, and no change of ports or registers. |
| 0.18 | 2026-12-26 | Lint cleanup (14.3): no lint warning is left in the `m_qspi*.sv` files. The XIP request mailbox no longer carries the AXI address and ID, which the serial domain does not use, and the FIFO wrapper has no overflow and underflow outputs. No change of function, top-level ports or registers. |
| 0.17 | 2026-12-26 | The logic of the top module moved into five submodules, `m_qspi_cfg_send`, `m_qspi_fifo_route`, `m_qspi_sts_irq`, `m_qspi_tgt_cfg` and `m_qspi_eng_route` (6.4, 14.2). `m_qspi` holds connections and instances only. No change of function, ports or registers. |
| 0.16 | 2026-12-25 | Bus access right after reset (7.3): AXI address READY stays 0 until the internal reset is released (BUG-053), and an APB transfer that starts in that time is completed (BUG-054). An illegal parameter value now stops elaboration through a missing module instead of `$error` (8). RTL cleaned for the VLSIT rule check without another change of function (17). |
| 0.15 | 2026-12-24 | Code coverage measured with Verilator (15.1, 15.3): line, expression, FSM and toggle above 95 % in every module without the points that cannot change. TEST-017 (full value ranges) added. No RTL change. |
| 0.14 | 2026-12-24 | Reset-domain review (15.4). BUG-051: the target ignores a frame that is running when its reset is released. BUG-052: a command waits for the newest CTRL value. New integration rules: last SCLK edge to CS rising (6.6), common reset overlap and software start after reset (7.3), XIP settling time (11.2). SDC: CS-rise margin and reset exceptions (17.1.3). |
| 0.13 | 2026-12-23 | Target TX FIFO deadline added to section 6.6; CDC findings F-01 and F-02 waived (15.4). No RTL change. |
| 0.12 | 2026-12-23 | Verification evidence (review F-001): TEST-001..TEST-016, SVA-001..SVA-003 and COV-001/002 are built and run (section 15); second CDC review (15.4). BUG-048: XIP mode bits with a count below 8 follow the workbook. BUG-049: a refused partial-strobe CTRL write sets no `fl_err` (11.4). BUG-050: the workbook states that `qspi_cmd.dummy_cyc` applies to every indirect command. |
| 0.11 | 2026-12-23 | BUG-045: the RTL follows the workbook code of `qspi_xip_cfg.addr_bytes`, reserved codes reject the burst (section 9). BUG-046: interrupt injection sets the raw cause on a 0 to 1 change (6.5). BUG-047: workbook descriptions of `qspi_len.byte_count` and the interrupt causes updated (11). |
| 0.10 | 2026-12-23 | Specification fixes from the review (F-004..F-009, F-011..F-020, F-022, F-027, F-029): idle and role-change rule (section 5.5), burst-level XIP rejection (5.3, 6.3, 12), word and byte counting (9), event sources and the interrupt formula with injection (6.5), chip-select timing with units and edges (6.6), in-flight reset (7.3), module and signal tables taken from the RTL (6.4, 14.2, 19), measured XIP latency and bandwidth (13), SDC exception list (17.1.3), security impact (18), corrected references (2.1), waveform WF-007 redrawn, no-latch rule (14.1), DEC-002..DEC-007 closed or deferred with an owner (20). Open RTL/workbook mismatches: BUG-045, BUG-046. |
| 0.9 | 2026-12-23 | Integration fixes BUG-042..BUG-044 (review F-002, F-010, F-021) and review F-003, F-023, F-025, F-026, F-028: complete `rtl/filelist.f` and the synthesis define `VLSIT_SYNTHESIS` (section 14.3), scan ports `i_scan_mode`, `i_clk_scan`, `i_rst_n_scan` (sections 6.2 and 16), register `qspi_id` and the definition of each `qspi_sts` bit (section 11.3), final parameter ranges (section 8), reason for SLVERR on exclusive reads (section 2.3), area and leakage estimate (section 13). |
| 0.8 | 2026-12-23 | Timing fixes BUG-038..BUG-041: 600 MHz target for `i_clk_apb`, `i_clk_axi` and `i_clk_serial`, at most 15 cells per path, checked by `syn/run_syn.sh` (sections 13 and 17); latency changes and local FIFO storage (section 10.5). |
| 0.7 | 2026-12-23 | Bug fix BUG-037 (review F-024): the shared FIFO dependency is pinned to 001_AsyncGrayFIFO commit 68f6a48 with its read latency and the re-verification rule (section 10.5). |
| 0.6 | 2026-12-23 | CDC review fixes BUG-033..BUG-036 (review/cdc_2026-12-23 F-01..F-04): every synchroniser is a library cell, CTRL `{cpol, en, role}` crosses to the serial engine through a mailbox, the target frame latches are replaced by flops (no latch in the IP), and the block SDC `constraints/m_qspi.sdc` takes the clock periods from integrator variables (sections 7.2 and 17.1.3). |
| 0.5 | 2026-12-23 | Bug fix BUG-032: controller CS is driven from a flop decoded from the next FSM state, so it is glitch-free at the pad (section 6.3). |
| 0.4 | 2026-12-22 | Bug fixes BUG-006..BUG-031 (review PB-06..PB-30): controller word mode, CPHA=1 phase timing, LOAD state with SCLK at CPOL before CS falls, RX overflow/TX underflow at word boundaries, XIP backpressure by SCLK stall, request flush and role-change veto with `fl_err`, error classes, XIP profile mailbox and target-CS blocking, APB-side status, target frame/error event rules, target CPOL/CPHA change only while disabled, head written after CS fall used in the next frame, parameter range checks, reset-together rule and byte-order rule (sections 6.3, 6.5, 7.3, 8, 9, 10, 11.3, 12). |
| 0.3 | 2026-12-22 | Bug fixes BUG-001..BUG-005: invalid commands are rejected without pin activity (ERR-006), command-only operations end with `done` after the CS hold (OP-003), and the show-ahead read behavior of the shared FIFO is stated (section 10.5). |
| 0.2 | 2026-11-05 | Recorded the APB-CSR-Generator v3.3 refresh under `rtl/`; retained the earlier `rtl/` set as a comparison baseline. QSPI behavior and the workbook register map are unchanged. |

## Document map

1. [Purpose, scope, and product context](#1-purpose-scope-and-product-context)
2. [Normative references and precedence](#2-normative-references-and-precedence)
3. [Requirements and traceability](#3-requirements-and-traceability)
4. [Features and configurations](#4-features-and-configurations)
5. [Architecture](#5-architecture)
6. [External interfaces and ports](#6-external-interfaces-and-ports)
7. [Clock, reset, and power](#7-clock-reset-and-power)
8. [Parameters and elaboration configurations](#8-parameters-and-elaboration-configurations)
9. [Data representation and arithmetic](#9-data-representation-and-arithmetic)
10. [Detailed functional behavior](#10-detailed-functional-behavior)
11. [Register and programming model (CSR from workbook)](#11-register-and-programming-model)
12. [Error handling and recovery](#12-error-handling-and-recovery)
13. [Performance, power, and area](#13-performance-power-and-area)
14. [RTL implementation contract](#14-rtl-implementation-contract)
15. [Verification specification](#15-verification-specification)
16. [DFT and testability](#16-dft-and-testability)
17. [Physical design and timing integration](#17-physical-design-and-timing-integration)
18. [Security, safety, and reliability](#18-security-safety-and-reliability)
19. [Requirement-to-verification traceability](#19-requirement-to-verification-traceability)
20. [Assumptions, dependencies, and decisions](#20-assumptions-dependencies-and-decisions)
21. [Glossary](#21-glossary)
22. [References used to shape this template](#22-references-used-to-shape-this-template)

## 1. Purpose, scope, and product context

### 1.1 Purpose and scope

This IP provides a reconfigurable serial interface for an SoC to exchange data with external peripherals and flash devices. It shall support Standard SPI in both controller and target roles, and Dual-SPI and Quad-SPI in controller role only. Controller transaction formats shall include 1-1-2, 1-2-2, 1-1-4, 1-4-4 and QPI 4-4-4, selected by configuration registers. Separate controller and Standard SPI target timing engines shall share the external serial IO pad interface. The engines are mutually exclusive: only one role may be active at a time. The controller engine uses `i_clk_serial`. In target mode, independent sample and shift clock selectors derive `i_clk_tgt_sample` and `i_clk_tgt_shift` from `i_clk_spi_tgt` or its inverted phase. Their phase and frame settings can change only while target CS is inactive and are held in APB flops through the frame; target FIFO side effects are disabled while CS is inactive. Both target clocks use reset release synchronized to APB because external SCLK may stop while idle. Role changes require the controller engine to be idle and target CS to be inactive. The SoC shall configure the IP through APB4 CSR and access the flash XIP window through an AXI4 subordinate (slave) interface. In XIP operation, the QSPI IP is the SPI controller toward the external flash.

The SoC-side interfaces are APB4 for control/status and indirect flash operations, plus AXI4 subordinate for memory-mapped XIP reads. XIP is read-only; flash program/erase uses the APB/FIFO path. The IP is flash-agnostic: indirect commands describe a serial command/data phase, and `done` means that phase has completed. Firmware owns write-enable setup, busy/status polling, retry policy, and device-specific QPI entry/exit.

**Included:** Standard SPI controller and target roles; Dual-SPI and Quad-SPI controller operation, including the selected 1-1-2, 1-2-2, 1-1-4, 1-4-4 and QPI 4-4-4 formats; APB4 CSR and indirect flash program/erase through FIFO; read-only AXI4 subordinate XIP path; separate role-specific timing engines sharing one external pad interface, with mutually exclusive roles; indirect 1-1-1 commands without opcode, in one direction or full duplex; programmable RX sample delay; FIFO level interrupts and DMA request/acknowledge signals.

**Excluded:** Dual-SPI or Quad-SPI target operation; simultaneous controller and target transactions; DMA master interface (the IP requests, an external DMA moves the data); toggling chip select between the words of one command; SSP and Microwire frame formats; AXI writes to the XIP window; automatic flash write-enable, busy polling, retry, and vendor-specific recovery sequences. DDR/DTR, Octal, prefetch and continuous-read (command-skipping) operation are not implemented (section 1.4). XIP is read-only. Firmware controls QPI entry/exit through indirect commands; the IP does not assume vendor-specific opcodes or flash status semantics.

### 1.2 Deployment assumptions

| Item | Specification |
|---|---|
| Target SoC / product class | ASIC-integrated SPI controller/target peripheral with APB4 CSR and AXI4 subordinate XIP connection; the SoC is chosen by the integrator (DEC-007) |
| Technology / library assumptions | Standard-cell implementation; process, library, voltage and corners belong to the integrator (DEC-007); estimates in section 13 use FreePDK45 |
| Operating modes and workload | Separate controller and target engines; Standard SPI controller or target; Dual/Quad controller only; typical work is boot-image XIP reads, firmware update and register-style SPI traffic |
| Security / privilege context | The IP makes no access decision: `PPROT`, `ARPROT` and `AWPROT` are ignored. The SoC must restrict access (section 18, DEC-007) |
| External dependencies | External SPI target device(s), system bus/CSR interface, clock/reset source, and SoC pad cells; the flash device profile is programmed by firmware |

### 1.3 Feature summary

| Feature ID | Feature | Required / optional | Configuration condition | Requirements |
|---|---|---|---|---|
| FEAT-001 | Standard SPI controller role | Required | Selected when the controller engine is idle; CPOL/CPHA modes 0–3; 4–32-bit words; MSB/LSB order | REQ-MODE-001, REQ-MODE-006, REQ-MODE-007 |
| FEAT-002 | Standard SPI target role | Required | Selected when the target engine is idle and target CS is inactive; independent sample/shift clocks derived from external SCLK; CPOL/CPHA modes 0–3; 4–32-bit words; MSB/LSB order | REQ-MODE-002, REQ-MODE-006, REQ-MODE-007, REQ-MODE-011 |
| FEAT-003 | Dual-SPI controller role | Required | Selected when the controller engine is idle | REQ-MODE-003 |
| FEAT-004 | Quad-SPI controller role, including QPI 4-4-4 | Required | Selected by configuration registers when the controller engine is idle | REQ-MODE-004, REQ-MODE-005 |
| FEAT-005 | Separate role timing engines and shared pad interface | Required | Controller and target roles are mutually exclusive; target RX sample and TX shift timing use separately selected SCLK phases | REQ-ARCH-001, REQ-ARCH-002, REQ-MODE-011 |
| FEAT-006 | APB4 control/status register interface | Required | SoC software configures and monitors the IP | REQ-IF-001 |
| FEAT-007 | AXI4 subordinate memory-mapped XIP interface | Required | Parameterized bus widths; default 32-bit address/data, ID width 1, INCR reads up to 16 beats; writes return SLVERR without flash activity | REQ-IF-002 |
| FEAT-008 | Indirect flash program/erase path with FIFO | Required | Software configures/starts operations through APB4; FIFO data uses a custom APB window | REQ-IF-003 |
| FEAT-009 | RX sample delay | Required | Controller role; 0 to 15 `i_clk_serial` cycles; 0 after reset | REQ-MODE-012 |
| FEAT-010 | Data-only and full-duplex SPI commands | Required | Controller role, indirect commands, format 1-1-1; selected per command | REQ-MODE-013, REQ-MODE-014 |
| FEAT-011 | FIFO levels, level interrupts, DMA requests and SCLK wait | Required | Levels, interrupts and DMA in both roles; SCLK wait in controller role; all off after reset | REQ-IF-006, REQ-IF-007, REQ-IF-008 |
| FEAT-012 | Safety mechanisms for an ASIL B or ASIL D target | Optional | `PARA_ASIL_TARGET` 1 or 2; `qspi_safe_cap` reports the build | REQ-SAFE-001 to REQ-SAFE-013 |

### 1.4 Real-world application and numeric need

The SoC starts from its internal Boot ROM. After boot, ROM or firmware configures the optional QSPI IP for the attached NOR flash; QSPI is therefore not a prerequisite for first-stage boot. The application is to support flash access and optional XIP across multiple NOR-device command profiles without requiring a different SoC image for each flash family. Six formats are confirmed: Standard `1-1-1`, Dual `1-1-2` and `1-2-2`, Quad `1-1-4` and `1-4-4`, and QPI `4-4-4`. Firmware-controlled indirect commands handle device-specific mode entry/exit, while configuration registers select controller framing. The clock target is 600 MHz for `i_clk_apb`, `i_clk_axi` and `i_clk_serial`, which gives a 300 MHz SCLK at the IP boundary; the flash and the board normally set a lower limit. No bandwidth or latency target has been supplied, so section 13 gives measured values instead. The flash capacity is limited by 3- or 4-byte addressing and by `PARA_XIP_SIZE_BYTES` (at most 4 GiB minus one byte).

**Position against commercial controllers (compared 2026-12-22).** The IP covers SDR transfers on up to four lanes, one XIP burst at a time, with software-driven indirect transfers. The market position has not been decided; it is a product-owner decision (DEC-021). DMA requests and an RX sample delay were added in version 0.20. These functions of comparable products are absent:

| Function | Found in (public product pages) | Effect of its absence here | Adding it later changes |
|---|---|---|---|
| DDR and Octal or xSPI transfers | Synopsys DWC_ssi, Cadence xSPI host | Peak rate limited to four bits per SCLK period | Engine, pads, data-strobe input, CSR |
| Prefetch or continuous read | Not checked per product | Every XIP burst repeats opcode, address and dummy cycles (section 13) | AXI adapter, buffer area, CSR |

| Feature ID | Application | Need | Typical values / numeric target | Consequence if absent | Requirements | Source |
|---|---|---|---|---|---|---|
| FEAT-001 | Embedded SoC firmware controls a one-lane sensor, companion MCU, or serial NOR after ROM boot. | A standard controller mode is needed for widely compatible low-speed command/status traffic. | 1 lane; CPOL/CPHA modes 0–3; word lengths 4–32 bits; MSB/LSB. | Firmware cannot communicate with standard SPI peripherals through this IP. | REQ-MODE-001, REQ-MODE-006, REQ-MODE-007 | User-confirmed scope; REF-001 implementation profile. |
| FEAT-002 | A companion processor or test host controls the SoC as a one-lane SPI target. | The SoC must accept standard external-controller transactions using a dedicated target timing engine with independent sample-edge RX and shift-edge TX clocks derived from external SCLK. | 1 lane; CPOL/CPHA modes 0–3; word lengths 4–32 bits. | The SoC cannot act as an SPI target through this IP. | REQ-MODE-002, REQ-MODE-006, REQ-MODE-007, REQ-MODE-011 | User-confirmed scope; REF-007 qualified target reference. |
| FEAT-003 | An embedded SoC accesses NOR flash supporting dual-I/O read/program commands, for example the device class illustrated by REF-011. | Two data lanes can reduce transfer clocks for payload phases while retaining serial command/address phases. | Formats 1-1-2 and 1-2-2; 2 data lanes. | Dual-I/O NOR features cannot be used; transfers must use another supported mode. | REQ-MODE-003, REQ-MODE-005 | User-confirmed format set; REF-001 and REF-011. |
| FEAT-004 | An embedded SoC accesses Quad-I/O NOR flash for image storage and optional post-ROM XIP. | Four data lanes support common Quad read/program profiles while preserving one-lane command phases. | Formats 1-1-4 and 1-4-4; 4 data lanes. | Quad-I/O flash profiles cannot be used, limiting image-read options. | REQ-MODE-004, REQ-MODE-005 | User-confirmed format set; REF-001 and REF-011. |
| FEAT-005 | A resource-constrained SoC shares one serial pin group between controller and target use cases. | Shared pads support controller and target use cases; separate timing engines avoid switching the controller and target state machines onto one clock domain. Role handoff is allowed only when idle. | 2 role-specific timing engines and 1 shared pad interface; at most 1 role active. | A design without sharing would need more area/pads, or could corrupt traffic if ownership overlaps. | REQ-ARCH-001, REQ-ARCH-002 | User-confirmed pad sharing and mutual exclusion; separate timing engines approved under DEC-014. |
| FEAT-006 | Boot ROM and runtime firmware configure the controller for the attached flash and monitor program/erase completion. | APB4 provides a compact software control/status path. | APB4; one APB transaction at a time per APB protocol. | Firmware cannot select the flash profile or observe software-visible operation state. | REQ-IF-001 | User-confirmed SoC interface; REF-009. |
| FEAT-007 | After ROM boot, the CPU may read a memory-mapped external NOR image through the SoC fabric. | XIP allows optional direct CPU reads without copying the entire image into SRAM first. | AXI4 full subordinate; XIP reads only; measured latency and bandwidth in section 13, no target set (DEC-005). | CPU cannot access flash through a memory-mapped path; software must use indirect transfers/copying. | REQ-IF-002, REQ-FUNC-001 | User-confirmed XIP role; REF-010. |
| FEAT-008 | Firmware updates or erases external NOR after ROM has configured the device. | APB-controlled, flash-agnostic indirect serial command/data phases and FIFO data move payload without making XIP writable. Firmware performs write-enable, busy polling, retry and device-specific state management. | Program/erase command and data phases through APB4/FIFO; 32-bit FIFO entries and parameterized depth (default 16). | The SoC has no software-controlled flash update/erase path through this IP. | REQ-IF-003, REQ-FUNC-002 | User-confirmed operation and flash-agnostic firmware responsibility. |
| FEAT-009 | High SCLK rates with real pads, board and flash. | The flash output arrives later than half an SCLK period, 1.67 ns at 300 MHz. A later sample point accepts it. | 0–15 cycles of `i_clk_serial`, 1.67 ns each at 600 MHz. | SCLK must be lowered until the round trip fits in half a period. | REQ-MODE-012 | User-approved plan 2026-12-27. |
| FEAT-010 | Sensors, converters and companion chips that are not flash devices. | These parts have no opcode phase, and many send and receive at the same time. | 1 lane; 4–32-bit words; 1–65535 words per command. | Every command starts with an 8-bit opcode and moves data in one direction, so such parts cannot be used. | REQ-MODE-013, REQ-MODE-014 | User-approved plan 2026-12-27. |
| FEAT-011 | Long transfers without a CPU access per word. | The CPU or a DMA has to know how many words fit or wait, and a late reply must not end the command. | 1-4-4 at 300 MHz moves 150 MB/s: 16 FIFO words last 427 ns. | The CPU polls the FIFO flags for every word, and a late access ends the command with an error. | REQ-IF-006, REQ-IF-007, REQ-IF-008 | User-approved plan 2026-12-27. |
| FEAT-012 | Automotive SoC that reads program code or data from an external NOR flash. | A random hardware fault in the controller has to be reported before it does harm. | ASIL B or ASIL D of ISO 26262; assumed fault tolerant time interval 10 ms. | The SoC needs its own checks around the IP, and a damaged program or erase command is not noticed. | REQ-SAFE-001 to REQ-SAFE-013 | User-approved plan 2026-12-29; REF-012. |

## 2. Normative references and precedence

### 2.1 Normative references

Record exact title, revision, document ID, controlled location/URL, and applicable clauses. Do not cite an unspecified “latest” revision. SPI is a de-facto interface rather than a single formal protocol standard; the supplied Synopsys databook is an implementation reference, not a vendor-neutral standard.

| Ref ID | Document and revision | Applicable clauses | Authority / notes |
|---|---|---|---|
| REF-001 | Synopsys IP DW_apb_ssi Databook, Version 4.05a, February 2025; user-provided document; no copy is in this repository because redistribution is forbidden. Obtain it from the vendor under license | §§2.8.4–2.8.5, 3.5, 4.2, 5.1.1, 5.1.27, Appendix B.2 | Proprietary implementation reference only; not a formal SPI standard; redistribution forbidden |
| REF-002 | User design request and confirmed scope, 2026-11-02 | Standard SPI controller + target with CPOL/CPHA modes 0–3, 4–32-bit configurable words, selectable MSB/LSB order; Dual/Quad controller-only; separate controller/target timing engines share pads and operate mutually exclusively; APB4 CSR/FIFO indirect program/erase; read-only CPU XIP through AXI4 subordinate; QPI 4-4-4 and 1-1-2, 1-2-2, 1-1-4, 1-4-4 selected; QSPI spelling confirmed | Product behavior; remaining interface/transfer details require user decisions |
| REF-006 | lowRISC OpenTitan `spi_host`, commit `41049e9deb40e0602cd5272c40398be380ae2637` | [`HWIP specification`](https://opentitan.org/book/hw/ip/spi_host/index.html), [`DV document`](https://opentitan.org/book/hw/ip/spi_host/dv/index.html), pinned source `hw/ip/spi_host/` | Qualified controller-side architecture/verification reference; Apache-2.0; upstream reports Earl Grey 1.0.0 tapeout |
| REF-007 | lowRISC OpenTitan `spi_device`, commit `41049e9deb40e0602cd5272c40398be380ae2637` | [`HWIP specification`](https://opentitan.org/book/hw/ip/spi_device/index.html), [`DV document`](https://opentitan.org/book/hw/ip/spi_device/dv/index.html), pinned source `hw/ip/spi_device/` | Qualified Standard target reference only; not full Dual/Quad-I/O target; Apache-2.0; upstream reports Earl Grey 1.0.0 tapeout |
| REF-008 | Reference-IP research log of the earlier QSPI package | Candidate evidence, exclusions, Chinese-language source review | Not in this repository, and nothing in this specification depends on it. Kept only so that the ID is not reused |
| REF-009 | AMBA APB Protocol Specification APB4 (Issue C, v2.0), included in Arm IHI 0024 Issue D, ID041221. Published by Arm at developer.arm.com | §§2.1, 3.1–3.5, Appendix B.1 | Protocol authority for the selected APB4 CSR interface; APB5-only signals are excluded; cite by document ID and clause, no copy belongs to this IP |
| REF-010 | AMBA AXI and ACE Protocol Specification, Arm IHI 0022 Issue H.c (ID012621). Published by Arm at developer.arm.com | Part A, Chapters A1–A7 (A7 for exclusive access); Appendix G7 for revisions | Protocol authority for the selected full AXI4 subordinate interface. Cite by document ID and clause; no copy belongs to this IP. |
| REF-011 | Macronix MX25U51245G/54 Serial NOR Flash datasheet, Rev. 1.2 (July 2020), public manufacturer document | §§7-2, 8, 10-15, 10-18 | Non-normative device example for distinction between 1-1-4 and QPI 4-4-4 and vendor-specific QPI entry/exit; not the selected target flash. [Manufacturer PDF](https://www.macronix.com/Lists/Datasheet/Attachments/8736/MX25U51245G%2054%2C%201.8V%2C%20512Mb%2C%20v1.2.pdf) |
| REF-012 | Safety analysis of this IP, `safety/qspi_asil_b_safety_spec.md` and `safety/qspi_asil_d_safety_spec.md`, version 0.4; method ISO 26262:2018 | HSR-01 to HSR-16, SM-02 to SM-17, AOU-01 to AOU-15 | Source of section 18.2 and REQ-SAFE-001 to REQ-SAFE-013. The safety goals are assumptions for a Safety Element out of Context (SEooC) |
| REF-003 | VLSIT RTL Design Rules v2, `VLSIT_RTL_Design_Rule.md`; VLSIT house rule, distributed with the VLSIT RTL skills, not part of this repository | All applicable rules | Mandatory RTL coding, hierarchy, reset, CDC, and naming baseline |
| REF-004 | IEEE 1800-2017 SystemVerilog | Synthesizable subset | Subject to REF-003 and selected frontend support |
| REF-005 | VLSIT CSR workbook of this IP, [`qspi_CSR_Specification_RTL.xlsx`](qspi_CSR_Specification_RTL.xlsx), in the format of `VLSIT_CSR_Specification_Template.xlsx` | Configuration and register definition sheets for this IP | Sole authority for the register interface, register map, fields, access types, and reset values (Section 11) |

### 2.2 Source-of-truth and conflict handling

1. The selected external protocol revision defines protocol behavior for the declared interface profile.
2. Approved product requirements and decisions define product-specific behavior.
3. This specification defines the IP contract and shall remain consistent with the selected protocol and the VLSIT RTL Design Rules v2.
4. REF-003 is the mandatory RTL coding, hierarchy, reset, CDC, and naming baseline. If a proposed requirement conflicts with it, revise the specification requirement or choose a compliant implementation; do not create a local RTL exception.
5. REF-005 is the only place where CSRs are specified. Do not declare registers, fields, offsets, access types, or reset values in this specification.
6. Record the exact protocol revision, role, and optional-signal configuration. Do not include protocol signals absent from the selected revision/profile.
7. Resolve conflicts through an explicit product decision; do not guess or weaken a requirement.
8. Reference IPs inform architecture and verification choices only; their feature sets do not silently expand or reduce the requirements in REF-002.

**Naming rule:** VLSIT default naming rule from `VLSIT_RTL_Design_Rule.md`, section 2, version 2 (REF-003; user confirmed 2026-11-01). Top module name: `m_qspi`.

### 2.3 Compliance declaration

| Standard | Revision / profile | Role implemented | Options | Deviations |
|---|---|---|---|---|
| Standard SPI | No single formal SPI revision; REF-001 is an implementation reference and the endpoint profile is product-defined | Controller and target | CPOL/CPHA modes 0–3; 4–32-bit words; selectable MSB/LSB order; separate controller and target engines share the external IO pads; target frame groups complete configured words | Peripheral-specific timing remains device-defined; target partial-word and TX-underflow behavior is specified in Sections 10.1 and 10.2 |
| Dual-SPI | Enhanced SPI in REF-001 | Controller only | 1-1-2 and 1-2-2 transaction formats; software selects mode through configuration registers | Opcode/phase support depends on selected flash profile |
| Quad-SPI | Enhanced SPI in REF-001 | Controller only | 1-1-4 and 1-4-4 transaction formats; software selects mode through configuration registers | Opcode/phase support depends on selected flash profile |
| QPI | Device-specific Quad Peripheral Interface defined by the selected flash datasheet; REF-001 is only an implementation reference for configurable multi-I/O instruction/address/data phases | Controller only | 4-4-4 command/address/data format; firmware issues device-specific entry/exit/reset commands through flash-agnostic indirect phases; software-visible configuration selects controller framing only | IP does not infer flash state or status; firmware selects commands from the target datasheet (DEC-008) |
| AMBA APB | APB4 Issue C, v2.0 within REF-009 | Subordinate (Completer) | Generated CSR bank is 32-bit data/16-bit byte address with four strobes; PPROT is ignored; partial-strobe and misaligned accesses return PSLVERR | APB5-only signals not used |
| AMBA AXI | AXI4 full, Arm IHI 0022 Issue H.c (REF-010) | Subordinate | XIP subordinate; parameterized address/data/ID widths; default 32-bit address/data, ID width 1; INCR read bursts 1–16 beats; one outstanding burst; writes return SLVERR | Not AXI4-Lite; FIXED/WRAP/unsupported-size reads return SLVERR; reads while disabled or in target mode return SLVERR; round-robin XIP/indirect arbitration; XIP writes never issue flash commands. Exclusive reads (`ARLOCK = 1`) return SLVERR on every beat without a flash command, where AXI expects a subordinate without exclusive support to answer OKAY. This is an intended deviation: the window is read-only, so an exclusive sequence can never complete, and an error shows the software fault at the first access instead of a loop that never gets EXOKAY |

## 3. Requirements and traceability


| ID | Requirement using shall/should/may | Source | Applies to | Verification method |
|---|---|---|---|---|
| REQ-MODE-001 | The IP shall provide one-lane Standard SPI operation in controller role. | REF-002 §scope | CFG-STD-CTRL | Directed simulation with SPI target BFM; protocol assertions |
| REQ-MODE-002 | The IP shall provide one-lane Standard SPI operation in target role. | REF-002 §scope | CFG-STD-TGT | Directed simulation with SPI controller BFM; protocol assertions |
| REQ-MODE-003 | The IP shall provide two-lane Dual-SPI controller operation in 1-1-2 and 1-2-2 formats, using the selected MSB/LSB lane mapping in Section 6.3. | REF-002 §scope; user-confirmed lane mapping | CFG-DUAL-CTRL | Directed simulation with Dual-SPI target BFM; lane and phase checks |
| REQ-MODE-004 | The IP shall provide four-lane Quad-SPI controller operation in 1-1-4 and 1-4-4 formats, using the selected MSB/LSB lane mapping in Section 6.3. | REF-002 §scope; user-confirmed lane mapping | CFG-QUAD-CTRL | Directed simulation with Quad-SPI target BFM; lane and phase checks |
| REQ-MODE-005 | The IP shall provide configurable controller transactions in 1-1-2, 1-2-2, 1-1-4, 1-4-4 and QPI 4-4-4 formats, with software-visible format selection and the selected MSB/LSB lane mapping. | REF-002 §mode selection; user-confirmed lane mapping | CFG-DUAL-CTRL, CFG-QUAD-CTRL | Directed BFM tests for each phase/lane configuration and bit order; CSR mode-selection tests |
| REQ-MODE-006 | Standard SPI controller and target operation shall support all four CPOL/CPHA combinations, modes 0 through 3, selected by software-visible configuration fields. | REF-002 §SPI profile | CFG-STD-CTRL, CFG-STD-TGT | Controller/target BFM tests across all mode combinations and clock-edge assertions |
| REQ-MODE-007 | Standard SPI target operation and indirect Standard SPI (1-1-1) controller operation shall support software-configurable word lengths from 4 through 32 bits and selectable MSB-first or LSB-first bit order. Every other controller transfer, including XIP, shall be byte-counted (section 9). | REF-002 §SPI profile; word mode BUG-010 | CFG-STD-CTRL, CFG-STD-TGT | Directed tests at minimum, maximum and representative word lengths in both bit orders |
| REQ-MODE-008 | The active command shall use a configuration snapshot captured at acceptance; CSR writes while busy affect only later commands. A `start` request while busy shall be ignored, cleared in the CSR, and set sticky `fl_err`. | User-confirmed decision 2026-11-02 | Controller/target commands | TEST-013, WF-015 verify stable active settings and rejected busy start |
| REQ-MODE-009 | In SPI target mode, if the RX FIFO is full when a complete word arrives, the IP shall drop that newest word, set sticky `rx_err`, and continue sampling until target CS deasserts. | User-confirmed decision 2026-11-02 | CFG-STD-TGT | TEST-014, WF-016 verify no FIFO write for lost word and continued sampling |
| REQ-MODE-010 | The target shall provide an APB-written one-word TX head holding register so the first MISO word is available before the first external SCLK edge; the bundled payload and request token remain stable until the target acknowledges consumption. Firmware shall preload this head while CS is inactive; remaining words use the target TX FIFO. The target shall acknowledge each head token at most once, after the corresponding complete word has been sampled. | User-confirmed decision 2026-11-02 | APB TX_HEAD window / CFG-STD-TGT | Verify CPHA 0 first bit before first SCLK edge, CPHA 1 first shift, head full/empty and single acknowledgement per token |
| REQ-MODE-011 | Target RX shall sample IO0 on the configured sample edge and commit each completed word, including the final CPHA=1 sample, on the sample-edge clock. Target TX shall change MISO on the opposite shift edge. `sample_edge_rise = (CPOL == CPHA)` and `shift_edge_rise = (CPOL != CPHA)`; each selected clock shall be SCLK when its edge is rising and inverted SCLK otherwise. CPHA, bit order and word length shall be captured while CS is inactive and held through the CS-active frame; target FIFO side effects shall remain disabled while CS is inactive. | User-confirmed DEC-018 | CFG-STD-TGT | TEST-016, WF-018 cover all mode edge selection, first MISO bit and final CPHA=1 sample |
| REQ-MODE-012 | In controller role the IP shall sample the serial inputs `qspi_io_cfg.rx_delay` cycles of `i_clk_serial` (0 to 15) after the SCLK sample edge, for indirect commands and XIP reads. SCLK edges, transmit data and output enables shall not move. The value shall be taken with the command. CS shall stay active, and the command shall not complete, before the last delayed sample is stored. | DEC-022 | Controller configurations | TEST-018 |
| REQ-MODE-013 | An indirect command with `qspi_cmd.no_opcode = 1` shall consist of a data phase only, in 1-1-1 format and with CS active for the whole count. The IP shall reject it with sticky `fl_err` and without CS or SCLK activity when the format is not 1-1-1, an address or dummy phase is configured, or the count is 0. | DEC-023 | CFG-STD-CTRL | TEST-019 |
| REQ-MODE-014 | With `qspi_cmd.duplex = 1` and `no_opcode = 1` the IP shall send TX FIFO data on IO0 and store the data of IO1 in the RX FIFO in the same data phase, for all four CPOL/CPHA modes, 4 to 32-bit words and both bit orders. `duplex = 1` with `no_opcode = 0` shall be rejected with sticky `fl_err`. | DEC-023 | CFG-STD-CTRL | TEST-019 |
| REQ-IF-005 | AXI XIP requests shall be naturally aligned to their transfer size; a misaligned read shall return SLVERR without issuing a flash command. | User-confirmed decision 2026-11-02 | XIP configuration | TEST-015, WF-017 verify error response and idle serial pins |
| REQ-ARCH-001 | The IP shall provide separate controller timing and Standard SPI target timing engines that share the external serial IO pad interface and are mutually exclusive. The target engine shall use separate sample-edge and shift-edge clocks derived from external `i_clk_spi_tgt`. | User-approved DEC-014, DEC-018 | All configurations | RTL hierarchy review; target-edge checks in all CPOL/CPHA modes |
| REQ-ARCH-002 | Controller/target roles shall be mutually exclusive. A `qspi_ctrl` write that changes `role` shall change it only when `qspi_sts.busy` is 0 and target CS is inactive, both as seen in the APB domain. Otherwise the IP shall keep the role, apply the other written fields, set sticky `fl_err`, and complete the APB write without PSLVERR (section 5.5). | User-approved architecture; BUG-008 | All configurations | Directed role-switch tests while idle, while controller busy, and while target CS is active |
| REQ-ARCH-003 | XIP and indirect flash operations shall use the controller timing engine; requests while target role is selected shall not start controller traffic. | REF-002 §shared-engine architecture | Controller/target mode transitions | XIP read returns SLVERR; indirect start sets sticky `fl_err`; neither emits controller traffic |
| REQ-IF-001 | The IP shall expose an APB4 subordinate interface for software-visible control and status registers. | REF-002 §SoC interface | All configurations | APB protocol assertions; CSR read/write tests |
| REQ-IF-002 | The IP shall expose a parameterized AXI4 subordinate XIP interface with default 32-bit address/data, ID width 1, INCR reads of 1–16 beats and one outstanding burst. It shall accept byte, halfword and word transfers only at naturally aligned addresses, reject FIXED/WRAP, exclusive accesses and bursts crossing 4 KiB, return SLVERR for unsupported, disabled, misaligned or out-of-window reads, and return flash data through AXI R. | User selections 2026-11-02; unsupported exclusive access handling in RTL review 2026-11-03 | XIP configuration | AXI protocol assertions; alignment, burst-limit, 4 KiB boundary and error tests |
| REQ-IF-003 | The IP shall provide a software-controlled indirect flash program/erase path through APB4 and a FIFO data path. | REF-002 §flash operations | Controller configurations | Directed program/erase tests against a flash model; FIFO boundary and error checks |
| REQ-IF-004 | AXI4 write transactions targeting the read-only XIP window shall complete with BRESP=SLVERR and shall cause no flash-side effect. | REF-002 §XIP read-only decision | XIP configuration | AXI write-channel assertions and flash-pin monitor prove SLVERR response and no serial program/erase command |
| REQ-IF-006 | The IP shall report the number of words in the TX and RX FIFO of the selected role and shall raise a maskable interrupt condition while `tx_lvl <= tx_thr`, and while `rx_lvl >= rx_thr` with `rx_thr` not 0. | DEC-024 | All configurations | TEST-020 |
| REQ-IF-007 | The IP shall request DMA transfers on `o_dma_tx_req` and `o_dma_rx_req` under the same conditions when `qspi_dma` enables them. A request shall stay HIGH until its acknowledge, then be LOW for at least one cycle, and shall not rise again before the level includes the FIFO accesses made up to the acknowledge. | DEC-024 | All configurations | TEST-020; SVA-004 |
| REQ-IF-008 | With `qspi_io_cfg.sclk_wait = 1` an indirect command shall hold SCLK at its idle level, with CS active, while the next word cannot be sent or cannot be stored, and shall continue without loss when the FIFO is served. With 0 it shall end with `tx_err` or `rx_err` (ERR-004). | DEC-024 | Controller configurations | TEST-018, TEST-019, TEST-020 |
| REQ-FUNC-001 | The IP shall translate accepted AXI4 XIP reads into serial-flash read operations and return the corresponding bytes through AXI R responses. | REF-002 §XIP behavior | Controller/XIP configurations | Flash-model comparison of returned bytes; AXI protocol assertions |
| REQ-FUNC-002 | The IP shall execute software-started flash program and erase operations through the APB4/FIFO indirect path. | REF-002 §indirect operations | Controller configurations | Flash-model program/erase checks; operation completion and error checks |
| REQ-SAFE-001 | `PARA_ASIL_TARGET` shall select the mechanisms of section 18.2: 0 none, 1 the ASIL B set, 2 the ASIL D set. With value 0 no output of version 0.20 shall differ from version 0.20 in any cycle. | REF-012, HSR-14, HSR-15 | All configurations | TEST-021; equivalence check against the RTL of version 0.20; parameter check at elaboration |
| REQ-SAFE-002 | Each word of the controller TX, controller RX and XIP response FIFO shall carry a CRC-8 over the word, its flags and a count that both sides keep and that is not sent. A wrong word shall not be used as good data. | HSR-01 | CFG-ASIL-B, CFG-ASIL-D | TEST-023 |
| REQ-SAFE-003 | Indirect commands, XIP requests, the AXI configuration, the serial control bundle and the completion status shall cross with a CRC over every field, `rx_delay` and `sclk_wait` included. A command or request with a wrong code shall be refused before chip select falls. | HSR-02 | CFG-ASIL-B, CFG-ASIL-D | TEST-024 |
| REQ-SAFE-004 | The serial logic and the AXI logic (values 1 and 2) and the APB logic (value 2) shall run in lockstep. A lockstep region shall have one clock, no synchronizer inside, and only inputs and outputs of that clock. The copy shall get its inputs 2 cycles late and shall be compared with the main outputs delayed by 2 cycles; the functional outputs shall not be delayed. With value 2 the APB region shall include the interrupt logic, the FIFO levels and the DMA requests. | HSR-03, HSR-04; REC-14 of REF-012 | CFG-ASIL-B, CFG-ASIL-D | TEST-025; structure check of the netlist |
| REQ-SAFE-005 | The serial inputs shall be sampled by two separate sets of flops of `i_clk_serial` outside the lockstep, for every `rx_delay`, and the two results shall be compared. The function shall not add a cycle to the read path. | HSR-05 | CFG-ASIL-B, CFG-ASIL-D | TEST-026 |
| REQ-SAFE-006 | An XIP burst or an indirect command that runs longer than its programmed limit shall end with an error and put the IP into fail-stop. This includes a command that waits with `sclk_wait = 1`. | HSR-06 | CFG-ASIL-B, CFG-ASIL-D | TEST-027, TEST-032 |
| REQ-SAFE-007 | Every writable configuration register shall be checked in every cycle by one parity bit per byte (value 1) or by an inverted copy (value 2). | HSR-07 | CFG-ASIL-B, CFG-ASIL-D | TEST-028 |
| REQ-SAFE-008 | With value 2 the AXI read address, the AXI read beat, the APB address, the APB write data and the APB read data shall carry the codes of section 6.7. An access with a wrong code shall end with an error and change nothing. An APB address that is held inside the IP shall be compared with the bus address until the access ends; a difference shall raise the alarm and shall not keep PREADY LOW. | HSR-08 | CFG-ASIL-D | TEST-029 |
| REQ-SAFE-009 | With value 2 the signals to the pads shall be compared with the engine flops while a command runs. | HSR-09 | CFG-ASIL-D | TEST-030 |
| REQ-SAFE-010 | Each alarm shall be latched in its own clock domain, cross to APB through its own synchronizer, set its bit of `qspi_alm` and drive the dual-rail output `o_safety_alarm_p`/`o_safety_alarm_n`. | HSR-10 | CFG-ASIL-B, CFG-ASIL-D | TEST-023 to TEST-031 |
| REQ-SAFE-011 | Software shall be able to inject one error into each checker of SM-04 to SM-14 that the build contains. An injection shall need a key, act once, be refused while the IP is busy, and never change data or enter fail-stop. | HSR-16 | CFG-ASIL-B, CFG-ASIL-D | TEST-031 |
| REQ-SAFE-012 | The IP shall raise no alarm in fault-free operation. | REF-012 | CFG-ASIL-B, CFG-ASIL-D | TEST-022 |
| REQ-SAFE-013 | In fail-stop the controller engine shall leave every wait and every running command without a further SCLK edge at the output, and the command or burst shall end with an error and without `done`. Both DMA requests shall be 0 until the reset. | HSR-06; user-approved plan 2026-12-29 | CFG-ASIL-B, CFG-ASIL-D | TEST-032 |

## 4. Features and configurations

| Configuration ID | Enabled features | Disabled features | Interfaces / widths | Intended use | Verification target |
|---|---|---|---|---|---|
| CFG-STD-CTRL | Standard SPI; controller role; 1-1-1; modes 0–3; 4–32-bit words; MSB/LSB; commands with or without opcode, half or full duplex | Target role, Dual/Quad/QPI | APB4 CSR/FIFO and AXI4 XIP; widths per section 8 | Connect the SoC to a one-lane peripheral or flash | SPI modes/transactions and selected device profile |
| CFG-STD-TGT | Standard SPI; target role; 1-1-1; modes 0–3; 4–32-bit words; MSB/LSB | Controller role, Dual/Quad/QPI and XIP | APB4 CSR; AXI4 XIP disabled while target role is selected | Accept one-lane transactions from an external controller | External-clock sampling, CS framing, TX/RX response |
| CFG-DUAL-CTRL | Dual-SPI controller; 1-1-2 and 1-2-2 | Target role, Quad/QPI | APB4 CSR/FIFO and AXI4 XIP; widths per section 8 | Two-lane flash/peripheral transfers | Instruction/address/data phases, lane direction and timing |
| CFG-QUAD-CTRL | Quad-SPI controller; 1-1-4 and 1-4-4 | Target role, Dual/QPI | APB4 CSR/FIFO and AXI4 XIP; widths per section 8 | Four-lane flash/peripheral transfers with serial command | Instruction/address/data phases, lane direction and timing |
| CFG-QPI-CTRL | QPI controller; 4-4-4 | Target role, Standard/Dual/other Quad phase formats | APB4 CSR/FIFO and AXI4 XIP; firmware enters/exits flash QPI with indirect commands | Four-lane command, address and data transfers | Firmware command entry/exit, device-specific reset recovery, phase alignment and XIP reads |
| CFG-ASIL-B | A controller configuration above, with `PARA_ASIL_TARGET = 1` | SM-09, SM-10B, SM-11 and SM-14 | Adds the alarm and reset monitor outputs; the bus codes are unused | ASIL B target | TEST-021 to TEST-028, TEST-031, TEST-032 |
| CFG-ASIL-D | A controller configuration above, with `PARA_ASIL_TARGET = 2` | SM-08 (replaced by SM-09) | As CFG-ASIL-B, with bus codes on AXI and APB | ASIL D target | TEST-021 to TEST-032 |


## 5. Architecture

### 5.1 Overview and block responsibilities


| Block | Responsibility | Inputs / outputs | Clock/reset domain | State or storage |
|---|---|---|---|---|
| APB decode and custom FIFO window | Decodes generated CSRs, role-routed TX/RX FIFO windows and the target TX head window. | APB4 pins; FIFO/head requests and responses; role/target-active status | `i_clk_apb`; reset release synchronized to APB | Address decode and APB response state |
| Generated APB4 CSR and control | Holds role, CPOL/CPHA, frame, format, XIP profile, indirect command, status and interrupt state; workbook is authoritative. | APB4 CSR requests; control/status to both engines and adapters | `i_clk_apb`; control/status cross through CDC | Generated CSR state |
| AXI4 XIP subordinate | Accepts memory-mapped reads, validates the XIP profile and converts reads to flash work; writes return SLVERR without flash activity. | Five AXI4 channels; request/completion to controller path | `i_clk_axi`; asynchronous to APB and `i_clk_serial` | Address, ID, beat-count and response state |
| Indirect command controller | Executes software-programmed flash read/program/erase command phases using the controller TX/RX queues. | APB CSR/FIFO requests; controller-engine request/completion | APB control in `i_clk_apb`; engine in `i_clk_serial` | Command/address/length and operation state |
| Controller request arbiter | Round-robin grants the controller engine to one XIP burst or indirect command; no controller grant while target role is active. | XIP and indirect requests, role status; controller-engine grant | `i_clk_serial`; request/response CDC to AXI and APB | Owner/grant state |
| Controller timing engine | Generates controller SCLK/CS and serializes Standard, Dual, Quad and QPI controller transactions. | Granted work, controller TX/RX FIFO, shared IO pads | `i_clk_serial` / `i_rst_n_serial` | Controller shift, phase, divider and frame state |
| Target timing engine | Captures Standard SPI target frames on the selected sample edge and changes TX on the opposite shift edge; drives the first word from an APB-preloaded TX head, then from the target TX queue. | External target clock/CS, held frame settings, TX head, target TX/RX FIFO and shared IO pads | RX state and FIFO write pointer use `i_clk_tgt_sample`; TX state and FIFO read pointer use `i_clk_tgt_shift`. CPHA, bit order and word length are held stable for a CS-active frame. Reset release is synchronized to APB so stopped SCLK does not lose initial edges. | Target shift, phase, word and frame state |
| Role-specific TX/RX FIFOs | Isolates APB data for controller and target roles; APB FIFO windows select the active role pair. Each queue is 32 bits, depth `PARA_FIFO_DEPTH` (default 16, power of two, minimum 2). A separate APB-held target TX head supplies the first target word. | APB FIFO/head windows and the corresponding engine | Four dual-clock queues: APB↔controller and APB↔target | FIFO pointers, head payload and storage |
| FIFO level and DMA request | Counts the words of the selected FIFO pair, compares them with the thresholds, and runs the DMA request/acknowledge handshake. | FIFO pointers on the APB side, thresholds, DMA acknowledge; levels, interrupt conditions and DMA requests | `i_clk_apb` | Level registers and request state |
| Serial pin mux | Selects controller or target IO drive/enable; samples common IO inputs. Controller SCLK/CS outputs and target SCLK/CS inputs remain separate top-level signals for SoC pad mapping. | Role select, both engine IO drives/enables and external IO input | Role is APB-controlled; engine data is clock-domain local | Output-enable and lane-direction state |
| Reset/CDC support | Synchronizes reset release and transfers commands, status and events across asynchronous domains; AFIFO carries payload data. | APB, AXI, controller, target clocks and reset | Each destination clock domain | Synchronizers, mailboxes and async FIFO pointers |
| Safety section | Checks codes, compares the lockstep copies, guards the registers, limits the run time, collects the alarms and holds fail-stop (section 18.2). Built only with `PARA_ASIL_TARGET` 1 or 2. | Signals of the blocks above; alarm outputs; bus codes | One part in each of APB, AXI and `i_clk_serial` | Copies, codes, alarm latches, watchdog counters |

### 5.2 Block diagram

The SoC connects APB4 to an address decoder that selects generated CSRs or role-routed TX/RX FIFO-data windows, including a one-word target TX head window. AXI4 XIP reads and APB indirect commands use the controller timing engine; AXI4 XIP writes return SLVERR without flash-pin activity. The AXI XIP interface (`i_clk_axi`), controller engine (`i_clk_serial`) and target edge clocks (`i_clk_tgt_sample`, `i_clk_tgt_shift`) are separate asynchronous clock domains. The target selectors derive the sample and shift phases from external `i_clk_spi_tgt`; RX state and FIFO writes use the sample clock, and TX state and FIFO reads use the shift clock. The edge select is an APB flop that changes only while the target is disabled (`en = 0` or controller role). `sample_edge_rise = (CPOL == CPHA)` and `shift_edge_rise = (CPOL != CPHA)`. The APB-preloaded TX head drives the first MISO word before the first target SCLK edge. Target reset release is synchronized to APB because external SCLK may stop while idle; the SoC must keep CS inactive until reset release is complete. The two engines share the serial IO pad interface and are mutually exclusive. Controller CS count is parameterized; target mode has one external active-low CS input.

![QSPI controller block diagram](figures/block_diagram/qspi_controller_block_diagram.svg)

*Source: [draw.io file](figures/block_diagram/qspi_controller_block_diagram.drawio), whose second tab lists every block and signal, and [diagram specification](figures/block_diagram/qspi_controller_block_diagram.json).*

How to read the diagram:

- Every block is an instance of `rtl/m_qspi.sv`, with its module name in parentheses. The frame `u_cdc` shows the four instances inside `m_qspi_cdc`.
- A dashed frame holds the blocks of one clock domain. A block that uses more than one clock is outside these frames, with its clocks above it.
- In the target SCLK domain, received words use `i_clk_tgt_sample` and sent words use `i_clk_tgt_shift`. The flops of the frame events (TEVT) in `u_target_engine` use `i_clk_apb`.
- An arrow points from the block that starts the transfer to the block that answers. Section 6.4 lists the signals behind each name.
- An arc marks two lines that cross without a connection.
- Since 2026-12-29 `u_xip_serial`, `u_arb`, `u_controller_engine` and `u_eng_route` are inside `u_serial_core`, and the serial half of `u_indirect` is `u_serial_core/u_indirect_rsp`. The drawing still shows them one level higher; their connections are the same. `u_rx_sampler`, which collects the received bits for the engine, is not drawn. The drawing is renewed together with the safety blocks.

The diagram shows a build with `PARA_ASIL_TARGET = 0`; the safety section is not drawn. To keep the diagram readable, it also leaves out four one-bit status synchronizers, two tie cells and a few status signals. Section 6.4 lists them.

### 5.3 Transaction and dataflow

**XIP read:** The AXI4 subordinate accepts one outstanding INCR read burst, checks the configured profile and range, and translates it to one flash command that starts at byte address `ARADDR - PARA_XIP_BASE_ADDR`. Default bus settings are 32-bit address/data, ID width 1 and at most 16 beats; widths and the burst limit are parameters. Byte, halfword and word reads are supported on a 32-bit data bus. The accept decision is made once per burst, from its start address, length, size and type and the XIP profile. A burst with a FIXED/WRAP type, an unsupported size or profile, XIP disabled, or any byte outside the window is rejected as a whole: every beat returns RRESP=SLVERR and no flash command is issued, also for the bytes that are inside the window. For an accepted burst, the engine sends the configured opcode, address, optional mode bits and dummy cycles once, then samples the data of all beats in the selected lane format. R data, ID, RRESP and RLAST obey AXI backpressure. Firmware configures the device-specific read profile; flash busy/status remains firmware-managed.

**Indirect command/data phase:** Firmware configures opcode, address length/value, lane format, dummy cycles, direction and transfer count through APB4 CSRs; it writes TX payload through the TX FIFO-data window and reads RX payload through the RX FIFO-data window. Byte offsets are `0x1000` (TX push) and `0x1004` (RX pop). The serial engine executes only the requested command/data phase. `done` indicates completion of that phase, not completion of the flash's internal program/erase cycle. Firmware must separately issue write-enable, poll flash status/busy, perform retries and manage device-specific QPI entry/exit. The IP does not interpret vendor status bits or claim that a flash program/erase operation succeeded.

**Standard SPI target:** APB flops in `m_qspi_tgt_cfg` hold CPHA, bit order and word length for the frame, and `m_qspi_tgt_fifo_clock` selects separate sample and shift clocks from external `i_clk_spi_tgt` or its inverted phase. `m_qspi_target_engine` samples RX and commits complete words on the selected sample edge, including the final CPHA=1 sample; TX changes on the opposite shift edge. The APB-written target TX head is preloaded before CS assertion and supplies the first MISO word without waiting for a target clock; a request token ensures that this word is acknowledged at most once after the complete word has been sampled. Subsequent words come from the target TX FIFO, whose read pointer is clocked on the selected shift edge. Firmware must not write the head while target CS is active. Target reset is released through the APB clock domain before CS assertion. An incomplete final RX word is discarded with sticky `rx_err`, and TX underflow transmits ones with sticky `tx_err`. A full RX FIFO drops the newest completed word, sets sticky `rx_err`, and continues sampling until CS deasserts. XIP and indirect controller operations are blocked while target role is selected or target CS is active.

**Data-only command.** With `qspi_cmd.no_opcode = 1` the indirect path sends no opcode, address or dummy cycles; CS falls, the words move, CS rises. Section 10.1 gives the three directions.

### 5.4 Invariants

1. The controller and target engines have independent state and clocks but share a pin mux; only one role can own the external IO pads at a time.
2. Controller/target role changes are accepted only when the IP is idle and `i_spi_cs_tgt_n` is inactive (REQ-ARCH-002, section 5.5).
3. XIP and indirect operations use only the controller engine. Requests while target role is selected or target CS is active are rejected without controller pin activity.
4. XIP supports one outstanding burst; accepted bursts are atomic under round-robin arbitration with indirect work.
5. Each role has separate TX/RX queues. The APB FIFO data window accesses only the queue pair selected by `qspi_ctrl.role`.
6. In fail-stop (values 1 and 2 of `PARA_ASIL_TARGET`) all controller chip selects are HIGH and all output enables are 0 until the IP is reset.

### 5.5 Idle and role change

The IP is **idle** when `qspi_sts.busy` reads 0. Section 11.3 lists what sets `busy`: an indirect command from its `start` until its result is back in APB, the serial engine or its arbiter, an open XIP burst, or an active target CS in target role.

| `qspi_ctrl` write | Condition in the APB domain | Result |
|---|---|---|
| `role` unchanged | Any | All fields are written. A running command keeps its snapshot |
| `role` changed | `busy = 0` and target CS inactive | All fields are written; the new role applies |
| `role` changed | `busy = 1` or target CS active | `role` keeps its value, the other fields are written, sticky `fl_err` is set, PSLVERR stays 0 |

`en = 0` is always accepted and does not stop a command that the engine has started. A request that is still queued when the controller is disabled is flushed: an indirect command ends with `fl_err` and without `done`, an XIP burst ends with SLVERR on every beat, and neither activates CS (BUG-007).

`busy` follows events of other clock domains through synchronizers. An XIP read that arrives within a few `i_clk_apb` cycles of an accepted role change therefore completes with SLVERR by the flush rule. Software stops XIP masters, waits for `busy = 0`, writes the role, and reads it back.

## 6. External interfaces and ports

### 6.1 Interface inventory

| Interface ID | Type and revision | Role | Direction at IP boundary | Clock domain | Required / optional | Configurations |
|---|---|---|---|---|---|---|
| IF-001 | AMBA APB4 (APB Issue C, v2.0; Arm IHI 0024D) | Subordinate (slave/Completer) | Receives CSR and custom FIFO-window accesses; returns read data/response | `i_clk_apb`; asynchronous to AXI and controller engine | Required | All |
| IF-002 | AMBA AXI4 full memory-mapped XIP (Arm IHI 0022H.c) | Subordinate (slave) | Accepts XIP reads and responds SLVERR to writes; default 32-bit address/data, ID width 1, INCR bursts up to 16 beats | `i_clk_axi`; separate asynchronous domain from controller engine | Required | XIP configurations |
| IF-003 | Standard/Dual/Quad SPI serial pin interface; de-facto profile | Controller or target, selected by mode | Shared bidirectional IO[3:0]; controller SCLK output or target external SCLK input; parameterized controller CS count and one target CS input | Controller engine clock `i_clk_serial`; target SCLK is an external asynchronous clock domain | Required | All, with Dual/Quad controller-only |
| IF-004 | DMA request/acknowledge, one pair per direction (VLSIT, as in 026_I2C_Controller) | Requester | Requests one burst; an external DMA moves the words through the APB FIFO windows | `i_clk_apb` | Optional: tie the acknowledges to 0 when unused | All |

### 6.2 Complete port list


| Port | Direction | Width | Meaning (function) | Clock domain | Signal type | Reset / idle value | Timing / sampling | Configurations |
|---|---|---:|---|---|---|---|---|---|
| `i_clk_apb` | Input | 1 | APB4 and generated CSR clock | CLK-APB | clock | Stopped/unspecified during reset | Rising-edge APB sampling | All |
| `i_rst_n_apb` | Input | 1 | Active-low reset for APB decode, CSR and APB-side FIFO interface | CLK-APB reset domain | reset | Asserted LOW | Asynchronous assertion; synchronous release to `i_clk_apb` | All |
| `i_clk_axi` | Input | 1 | AXI4 XIP interface clock, separate from controller-engine clock | CLK-AXI | clock | Stopped/unspecified during reset | Rising-edge AXI sampling | XIP |
| `i_rst_n_axi` | Input | 1 | Active-low reset for AXI XIP adapter | CLK-AXI reset domain | reset | Asserted LOW | Asynchronous assertion; synchronous release to `i_clk_axi` | XIP |
| `i_clk_serial` | Input | 1 | Controller serial-engine reference clock | CLK-SERIAL | clock | Stopped/unspecified during reset | Rising-edge internal engine sampling | Controller modes |
| `i_rst_n_serial` | Input | 1 | Active-low controller reset source | CLK-SERIAL reset domain; source for APB-synchronized target reset copies | reset | Asserted LOW | Controller release synchronized to `i_clk_serial`; target reset copies release synchronized to `i_clk_apb` before CS assertion | All serial modes |
| `i_scan_mode` | Input | 1 | Scan mode select: 1 = every flop is clocked and reset from pins (section 16) | Static; no clock domain | test control | Tie to 0 in functional use | Changes only while every reset is asserted and the clocks are stopped | All |
| `i_clk_scan` | Input | 1 | Scan clock of the flops that use a target clock in functional mode | Scan | clock | Any value when `i_scan_mode = 0` | Rising edge in scan mode; ignored in functional mode | All |
| `i_rst_n_scan` | Input | 1 | Active-low reset of all domains and of the target frame state in scan mode | Scan | reset | Any value when `i_scan_mode = 0` | Asynchronous in scan mode; ignored in functional mode | All |
| `i_apb_psel` | Input | 1 | APB4 select | CLK-APB | level | 0 | Sample with PENABLE/PREADY at rising edge | All |
| `i_apb_penable` | Input | 1 | APB4 access phase | CLK-APB | level | 0 | Rising-edge APB handshake | All |
| `i_apb_paddr` | Input | 16 | Byte address for CSR and FIFO windows | CLK-APB | data | 0 | Stable through ACCESS completion | All |
| `i_apb_pwrite` | Input | 1 | APB4 write direction | CLK-APB | level | 0 | Stable through ACCESS completion | All |
| `i_apb_pwdata` | Input | 32 | APB4 write data | CLK-APB | data | 0 | Sample on completed write | All |
| `i_apb_pstrb` | Input | 4 | APB4 byte write strobes | CLK-APB | data | 0 | CSR partial-strobe writes and FIFO writes without all four strobes return PSLVERR | All |
| `i_apb_pprot` | Input | 3 | APB4 protection attributes; not used for access control | CLK-APB | data | 0 | Ignored; CSR generator protection check is disabled (`i_protect_en=0`) | All |
| `o_apb_pready` | Output | 1 | APB4 transfer completion / wait-state control | CLK-APB | level | 0 | Asserted during ACCESS when selected target completes | All |
| `o_apb_prdata` | Output | 32 | APB4 read data for CSR or FIFO window | CLK-APB | data | 0 | Valid when PREADY completes a read | All |
| `o_apb_pslverr` | Output | 1 | APB4 error response | CLK-APB | level | 0 | Meaningful with PREADY in ACCESS | All |
| `i_axi_awaddr` | Input | `PARA_AXI_ADDR_W` (32 default) | AXI write address; writes to XIP are rejected | CLK-AXI | data | 0 | AXI AW handshake | XIP |
| `i_axi_awid` | Input | `PARA_AXI_ID_W` (1 default) | AXI write transaction ID | CLK-AXI | data | 0 | Captured on AW handshake | XIP |
| `i_axi_awlen` | Input | 8 | AXI write burst length, beats minus one | CLK-AXI | data | 0 | AXI4 fixed-width sideband | XIP |
| `i_axi_awsize` | Input | 3 | AXI write beat size | CLK-AXI | data | 0 | Captured on AW handshake | XIP |
| `i_axi_awburst` | Input | 2 | AXI write burst type | CLK-AXI | data | 0 | Captured on AW handshake | XIP |
| `i_axi_awlock` | Input | 1 | AXI write lock attribute | CLK-AXI | level | 0 | Captured on AW handshake | XIP |
| `i_axi_awcache` | Input | 4 | AXI write cache attributes | CLK-AXI | data | 0 | Captured on AW handshake | XIP |
| `i_axi_awprot` | Input | 3 | AXI write protection attributes | CLK-AXI | data | 0 | Captured on AW handshake | XIP |
| `i_axi_awqos` | Input | 4 | AXI write QoS attribute | CLK-AXI | data | 0 | Captured on AW handshake | XIP |
| `i_axi_awregion` | Input | 4 | AXI write region attribute | CLK-AXI | data | 0 | Captured on AW handshake | XIP |
| `i_axi_awvalid` | Input | 1 | AXI write-address valid | CLK-AXI | level | 0 | Held until AWREADY | XIP |
| `o_axi_awready` | Output | 1 | AXI write-address ready | CLK-AXI | level | 0 | Handshake when AWVALID and AWREADY are HIGH | XIP |
| `i_axi_wdata` | Input | `PARA_AXI_DATA_W` (32 default) | AXI write data; no flash side effect | CLK-AXI | data | 0 | Captured on W handshake | XIP |
| `i_axi_wstrb` | Input | `PARA_AXI_DATA_W/8` | AXI write byte strobes | CLK-AXI | data | 0 | Captured on W handshake | XIP |
| `i_axi_wlast` | Input | 1 | AXI final write-data beat marker | CLK-AXI | level | 0 | Captured on W handshake | XIP |
| `i_axi_wvalid` | Input | 1 | AXI write-data valid | CLK-AXI | level | 0 | Held until WREADY | XIP |
| `o_axi_wready` | Output | 1 | AXI write-data ready | CLK-AXI | level | 0 | Handshake when WVALID and WREADY are HIGH | XIP |
| `o_axi_bid` | Output | `PARA_AXI_ID_W` (1 default) | AXI write response ID | CLK-AXI | data | 0 | Stable while BVALID and not BREADY | XIP |
| `o_axi_bresp` | Output | 2 | AXI write response; SLVERR for any write to read-only XIP | CLK-AXI | data | 0 | Stable while BVALID and not BREADY | XIP |
| `o_axi_bvalid` | Output | 1 | AXI write response valid | CLK-AXI | level | 0 | Held until BREADY | XIP |
| `i_axi_bready` | Input | 1 | AXI write response ready | CLK-AXI | level | 0 | Sampled on rising edge | XIP |
| `i_axi_araddr` | Input | `PARA_AXI_ADDR_W` (32 default) | AXI read address into XIP window | CLK-AXI | data | 0 | AXI AR handshake | XIP |
| `i_axi_arid` | Input | `PARA_AXI_ID_W` (1 default) | AXI read transaction ID | CLK-AXI | data | 0 | Captured on AR handshake | XIP |
| `i_axi_arlen` | Input | 8 | AXI read burst length, beats minus one; default acceptance max is 16 beats | CLK-AXI | data | 0 | Captured on AR handshake | XIP |
| `i_axi_arsize` | Input | 3 | AXI read beat size | CLK-AXI | data | 0 | Captured on AR handshake | XIP |
| `i_axi_arburst` | Input | 2 | AXI read burst type; INCR supported by default profile | CLK-AXI | data | 0 | Captured on AR handshake | XIP |
| `i_axi_arlock` | Input | 1 | AXI read lock attribute | CLK-AXI | level | 0 | Captured on AR handshake | XIP |
| `i_axi_arcache` | Input | 4 | AXI read cache attributes | CLK-AXI | data | 0 | Captured on AR handshake | XIP |
| `i_axi_arprot` | Input | 3 | AXI read protection attributes | CLK-AXI | data | 0 | Captured on AR handshake | XIP |
| `i_axi_arqos` | Input | 4 | AXI read QoS attribute | CLK-AXI | data | 0 | Captured on AR handshake | XIP |
| `i_axi_arregion` | Input | 4 | AXI read region attribute | CLK-AXI | data | 0 | Captured on AR handshake | XIP |
| `i_axi_arvalid` | Input | 1 | AXI read-address valid | CLK-AXI | level | 0 | Held until ARREADY | XIP |
| `o_axi_arready` | Output | 1 | AXI read-address ready | CLK-AXI | level | 0 | Handshake when ARVALID and ARREADY are HIGH | XIP |
| `o_axi_rid` | Output | `PARA_AXI_ID_W` (1 default) | AXI read response ID | CLK-AXI | data | 0 | Stable while RVALID and not RREADY | XIP |
| `o_axi_rdata` | Output | `PARA_AXI_DATA_W` (32 default) | AXI XIP read data | CLK-AXI | data | 0 | Stable while RVALID and not RREADY | XIP |
| `o_axi_rresp` | Output | 2 | AXI read response; SLVERR for unsupported read profile or unavailable XIP | CLK-AXI | data | 0 | Stable with RVALID | XIP |
| `o_axi_rlast` | Output | 1 | AXI final read-beat marker | CLK-AXI | level | 0 | Asserted on final beat of accepted burst | XIP |
| `o_axi_rvalid` | Output | 1 | AXI read response valid | CLK-AXI | level | 0 | Held with payload until RREADY | XIP |
| `i_axi_rready` | Input | 1 | AXI read response ready | CLK-AXI | level | 0 | Sampled on rising edge | XIP |
| `o_clk_spi_ctrl` | Output | 1 | Controller-generated serial clock | Divider from CLK-SERIAL; `f_sclk = f_ref / (2 x (divisor + 1))` | clock | Idle level selected by `qspi_ctrl.cpol`; reset values of `cpol` and `divisor` are in the CSR workbook | Divider-defined active edges | Controller modes |
| `i_clk_spi_tgt` | Input | 1 | External SCLK input for Standard SPI target mode and source of selected sample/shift clocks | CLK-TARGET | clock | External idle level follows CPOL | Phase selectors produce sample and shift clocks; phase/frame settings are held while CS is active; reset release is APB-synchronized before CS assertion | Standard target |
| `i_spi_cs_tgt_n` | Input | 1 | Active-low external target select | Target SCLK domain | level | Inactive HIGH | Frame boundary: resets the frame state asynchronously and is synchronized into APB and AXI; minimum times in section 6.6 | Standard target |
| `i_spi_io_i` | Input | 4 | Samples external IO0–IO3 | Selected controller/target sampling domain | data | 0 | Lane/edge selected by transfer phase | All serial modes |
| `o_spi_io_o` | Output | 4 | Drives external IO0–IO3 | Selected controller/target domain | data | 0 | Valid with matching output enable | All serial modes |
| `o_spi_io_oe` | Output | 4 | Per-lane output enable; deassert to release flash-driven lanes | Selected controller/target domain | level | 0 (all lanes released) | Controller: changes only on a shift edge of SCLK at a phase end, and all lanes are released in dummy cycles and read data. Target: IO1 follows CS (section 6.6) | All serial modes |
| `o_spi_cs_ctrl_n` | Output | `PARA_NUM_CS` (default 1) | Active-low controller chip-select outputs | CLK-SERIAL | level | All HIGH | Setup, hold and high time in `i_clk_serial` cycles, section 6.6 | Controller modes |
| `o_int_qspi` | Output | 1 | Combined QSPI interrupt output for enabled pending CSR event causes | `i_clk_apb` domain | level | 0 | Level asserted while any enabled sticky event is pending; sources and W1C clear behavior follow `qspi_irq_raw`, `qspi_irq_en`, and `qspi_irq_sts` in the CSR workbook | All |
| `o_dma_tx_req` | Output | 1 | Requests a DMA burst into the TX FIFO of the selected role | CLK-APB | level | 0 | HIGH until `i_dma_tx_ack` is sampled HIGH (section 6.3) | All |
| `i_dma_tx_ack` | Input | 1 | Acknowledges the TX burst | CLK-APB | pulse | 0 | One cycle, with or after the last FIFO access of the burst; ignored without a request | All |
| `o_dma_rx_req` | Output | 1 | Requests a DMA burst out of the RX FIFO of the selected role | CLK-APB | level | 0 | HIGH until `i_dma_rx_ack` is sampled HIGH (section 6.3) | All |
| `i_dma_rx_ack` | Input | 1 | Acknowledges the RX burst | CLK-APB | pulse | 0 | As `i_dma_tx_ack` | All |
| `o_safety_alarm_p`, `o_safety_alarm_n` | Output | 1 each | Dual-rail safety alarm: 1/0 alarm, 0/1 no alarm, equal rails are a fault of the output | CLK-APB | level | 0/1; constant with `PARA_ASIL_TARGET` 0 | Active while any alarm bit of `qspi_alm` is 1 or the IP is in fail-stop; each rail is a flop | CFG-ASIL-B, CFG-ASIL-D |
| `o_rst_n_apb_mon`, `o_rst_n_axi_mon`, `o_rst_n_serial_mon` | Output | 1 each | Synchronized internal resets, for the reset monitor of the SoC (section 18.3) | Domain of the reset | reset observation | 0 in reset; constant 0 with `PARA_ASIL_TARGET` 0 | Not for use as a functional reset | CFG-ASIL-B, CFG-ASIL-D |
| `i_axi_ar_code` | Input | 8 | Code of the AXI read address channel (section 6.7) | CLK-AXI | data | Any value without ARVALID | Valid with ARVALID and stable until ARREADY. Unused, tie to 0, with `PARA_ASIL_TARGET` 0 or 1 | CFG-ASIL-D |
| `o_axi_r_code` | Output | `PARA_AXI_DATA_W / 4` | One code for each 32-bit lane of the AXI read beat (section 6.7) | CLK-AXI | data | 0 with `PARA_ASIL_TARGET` 0 or 1 | Valid with RVALID; combinational from the R outputs | CFG-ASIL-D |
| `i_apb_a_code` | Input | 8 | Code of the APB address and control (section 6.7) | CLK-APB | data | Any value without PSEL | From SETUP to the end of the transfer, like PADDR. Unused, tie to 0, with `PARA_ASIL_TARGET` 0 or 1 | CFG-ASIL-D |
| `i_apb_w_code` | Input | 8 | Code of the APB write data and strobes (section 6.7) | CLK-APB | data | Any value without a write | As `i_apb_a_code`; ignored for a read | CFG-ASIL-D |
| `o_apb_r_code` | Output | 8 | Code of PRDATA and PSLVERR (section 6.7) | CLK-APB | data | 0 with `PARA_ASIL_TARGET` 0 or 1 | Valid when PREADY ends a transfer, for writes too | CFG-ASIL-D |

The last seven rows are new in version 0.21. They exist for every value of `PARA_ASIL_TARGET`; the bus codes have a function only with value 2. In the other builds the code inputs are ignored and the code outputs are 0.

### 6.3 Protocol behavior

**APB4 CSR and indirect path — REF-009, APB4 Issue C v2.0:** APB signals are sampled on rising edges of `i_clk_apb`; a transfer completes when PSEL, PENABLE and PREADY are HIGH. The generated CSR uses 32-bit data, 16-bit byte addresses and four PSTRB bits. The decoder selects the CSR aperture `0x0000–0x0FFF`, TX push at `0x1000`, RX pop at `0x1004`, or target TX head at `0x1008`. The head window accepts writes only in target role, while CS is inactive, and while the one-word slot is empty; a read returns its full/valid status in bit 0. `PPROT` is ignored (`i_protect_en=0`) and `i_slverr_en=1`. Misaligned accesses, partial writes, TX-full writes, RX-empty reads, head-full writes, and writes to the head while CS is active return PSLVERR without changing queue/head state. A head write that completes inside the CS synchroniser window (CS fell, APB not yet aware) is accepted but is neither sent nor acknowledged in that frame: the head state is frozen at CS fall, and the word is sent in the next frame (BUG-028). A CTRL write that changes `role` while `qspi_sts.busy` is set or target CS is active keeps the current role, applies the other fields and sets sticky `fl_err` (REQ-ARCH-002, BUG-008). Aligned unmapped offsets inside the CSR aperture read zero and ignore writes. FIFO data is little-endian for byte-counted controller transfers (indirect with `word_len_m1 = 7`, and XIP): TX sends `[7:0]`, `[15:8]`, `[23:16]`, `[31:24]`; RX stores the first received byte in `[7:0]`. Target words and controller word-mode words are serial vectors: one FIFO entry holds one word right-aligned in `[W-1:0]`, sent in the selected MSB/LSB order (BUG-031). CSR state is APB-clocked; command/status crossings use explicit CDC.

**AXI4 XIP subordinate — REF-010, Part A, Chapters A1–A7:** The interface uses independent AW, W, B, AR and R channels clocked by `i_clk_axi`. A transfer occurs when VALID and READY are HIGH at a rising edge; sources hold VALID and payload stable until handshake. Defaults are 32-bit address/data, ID width 1 and maximum 16-beat INCR reads; widths and maximum beats are overridable parameters. Only one XIP burst may be outstanding. The profile accepts byte, halfword and word transfers only at naturally aligned addresses. FIXED/WRAP bursts, bursts crossing a 4 KiB boundary, sizes greater than 4 bytes, misaligned addresses, disabled XIP, target-role selection, target CS active (BUG-025), and bursts with any byte outside the configured XIP window are rejected as a whole: every beat returns SLVERR and no flash command is issued. Flash address is `ARADDR - PARA_XIP_BASE_ADDR`. XIP and indirect requests use round-robin arbitration when the controller engine becomes idle; a granted burst is atomic. Every XIP write completes with BRESP=SLVERR and causes no flash-side effect. The XIP profile (CTRL, CLKDIV, CS_CFG, XIP_CFG, XIP_MODE) crosses from APB to AXI as one bundle through a mailbox that is re-sent whenever a field changes; a change applies to bursts accepted after the crossing, so firmware programs the profile and waits a few AXI cycles before the next read that needs it (BUG-015). When the XIP response queue is almost full the controller holds SCLK at its idle level before the next word and continues when space returns, so RREADY backpressure never aborts a burst (BUG-020). XIP reads raise no sticky interrupt cause; their result is the AXI response (BUG-013). REF-010 requires response VALID signals LOW during reset and prohibits combinational paths between interface inputs and outputs.

**SPI-family serial interface — REF-001 plus the selected endpoint datasheet:** Standard SPI supports CPOL/CPHA modes 0–3 and 4–32-bit words with selectable bit order. Controller formats are 1-1-1, 1-1-2, 1-2-2, 1-1-4, 1-4-4 and QPI 4-4-4. In each simultaneous multi-lane group, MSB-first maps the next highest-order bit to the highest active IO lane and then descends (IO1→IO0 for two lanes; IO3→IO0 for four); LSB-first maps the next lowest-order bit to IO0 and then ascends. This rule also applies within each byte. The CSR command fields select opcode, address-byte count, lane format, dummy cycles, direction and payload byte count. An accepted command snapshots configuration; CSR writes while busy stage values for later commands. A busy `start` is ignored and hardware-cleared so it cannot launch later, and sets sticky `fl_err`. Indirect commands take their word length from `qspi_frame.word_len_m1`: 7 gives byte-counted transfers; any other value from 3 to 31 selects controller word mode, legal with the 1-1-1 format only, in which `qspi_len.byte_count` counts words and each FIFO entry carries one word (BUG-010). In CPHA=1 every phase ends on a shift edge, so IO and OE never change on a sample edge, and SCLK is back at its idle level before the CS hold starts (BUG-009, BUG-021). Controller CS, like SCLK, is driven directly from a flop and changes once per transition, so it never pulses between phases or between commands (BUG-032). SCLK idles at `qspi_ctrl.cpol` between commands; a new command first sets SCLK to its CPOL with CS still high, then asserts CS (BUG-023). Controller TX underflow is detected at the word boundary where a new word is needed (no extra bit is driven); RX overflow is detected when a completed word cannot be stored. Both stop the transfer at the next shift edge, apply CS hold, deassert CS and set the matching sticky error without setting `done` (BUG-011, BUG-012). In target mode, a full RX FIFO drops the newest completed word, sets sticky `rx_err`, and continues sampling until `i_spi_cs_tgt_n` deasserts. The IP executes only configured phases; it does not perform implicit WREN, busy polling, retry or flash-status interpretation. Firmware controls QPI state through explicit indirect commands. Device electrical timing remains subject to the selected endpoint datasheet.

**Data-only and full-duplex commands (REQ-MODE-013, REQ-MODE-014).** The first TX word is read before CS falls. Its first bit is on IO0 from the falling edge of CS until the first sample edge, with CPHA = 0 and with CPHA = 1; with CPHA = 1 the first SCLK edge is a shift edge and does not move the word on. IO0 is driven from the falling edge of CS until the CS hold time begins, and is released with the last SCLK edge as for every other command. IO1 is always an input, and IO2 and IO3 are released. CS does not rise between words. The opcode field is ignored.

Errors of these commands follow ERR-004. When the TX FIFO is empty at the start, CS falls and rises without an SCLK edge and `tx_err` is set. When it runs empty later in full duplex, every word received up to then is stored. When the RX FIFO is full in full duplex, the command ends after the word that cannot be stored. A TX word that the engine has already read is lost; the words after it stay in the TX FIFO.

**DMA handshake (REQ-IF-007).** All four signals belong to `i_clk_apb`.

1. The request rises when its enable is 1 and its level condition is true.
2. It stays HIGH, also when the level changes, until the acknowledge is sampled HIGH, the enable is cleared or the IP enters fail-stop (section 18.2).
3. The DMA makes the FIFO accesses of the burst and pulses the acknowledge for one cycle, with or after the last access.
4. The request is LOW in the next cycle and stays LOW until the level includes all accesses up to the acknowledge. Then rule 1 applies again.

A burst never meets a full or empty FIFO when `tx_thr <= PARA_FIFO_DEPTH - burst` and `rx_thr >= burst`, in 32-bit words, and nothing else accesses the same FIFO window. Software clears both enables before it changes the role.

| Case | Legal behavior | Illegal / unsupported case | IP response | Requirement IDs |
|---|---|---|---|---|
| APB4 CSR access | APB4 SETUP/ACCESS handshake; complete when PREADY is HIGH in ACCESS | Misaligned address, partial-strobe write, or address outside implemented windows | PSLVERR; `PPROT` ignored; aligned unmapped CSR offsets inside `0x0000–0x0FFF` read zero/write ignored | REQ-IF-001 |
| APB4 indirect flash data | Software configures operations and uses TX/RX FIFO windows at byte offsets `0x1000`/`0x1004` | TX FIFO full on write, RX FIFO empty on read, partial write strobe | PSLVERR with no pointer movement; successful TX writes enqueue one 32-bit word and RX reads pop one word | REQ-IF-003 |
| APB4 target TX head | Software preloads the first target word at byte offset `0x1008` before CS assertion | Head slot full, wrong role, active CS or partial write | PSLVERR; successful write holds one 32-bit word until target acknowledges its consumption; read returns full/valid at bit 0 | REQ-MODE-010 |
| AXI4 XIP read | INCR burst (default maximum 16 beats); byte/halfword/word at naturally aligned address; R backpressure supported | FIXED/WRAP, >4-byte size, misaligned address, 4 KiB crossing, disabled/out-of-window XIP, or target role selected | Whole burst rejected: RRESP=SLVERR on every beat and no flash command | REQ-IF-002, REQ-IF-005, REQ-ARCH-003 |
| AXI4 write to XIP | No flash program/erase through AXI XIP path | Any write request to the XIP region | Complete the AXI write response with BRESP=SLVERR and no flash-side effect | REQ-IF-004 |
| Standard SPI transaction | Controller or target role, CPOL/CPHA mode 0–3, 4–32-bit word, selectable bit order | Controller/target overlap, reserved/invalid mode encoding, or target CPOL/CPHA change while enabled (applies only after `en=0`) | Snapshot configuration at acceptance; CSR writes while busy stage for later commands; busy `start` is ignored and cleared and sets sticky `fl_err` | REQ-MODE-001, REQ-MODE-002, REQ-MODE-006, REQ-MODE-007, REQ-MODE-008 |
| Data-only or full-duplex SPI command | `no_opcode = 1`, format 1-1-1, no address or dummy cycles, count 1–65535, 4–32-bit words | Another format, an address or dummy phase, count 0, or `duplex = 1` with `no_opcode = 0` | Rejected before CS/SCLK with sticky `fl_err` | REQ-MODE-013, REQ-MODE-014 |
| DMA burst | One burst per request, acknowledged once | Acknowledge without a request | Ignored | REQ-IF-007 |
| Dual/Quad/QPI controller transaction | Mode register selects 1-1-2, 1-2-2, 1-1-4, 1-4-4 or 4-4-4; firmware enters/exits QPI through indirect commands | Dual/Quad/QPI target operation, reserved mode/format, a mode-bit count that is not a multiple of the mode-phase lane count, or controller word mode with a non-1-1-1 format (BUG-030) | Reject invalid format before CS/SCLK and set sticky `fl_err`; external flash QPI state is firmware-owned; lane ordering follows Section 6.3 | REQ-MODE-003, REQ-MODE-004, REQ-MODE-005 |

### 6.4 Internal block-level connections

These are the wires of `m_qspi.sv` behind each connection of the diagram in section 5.2. "back" marks signals that run against the arrow. Register and field details stay in the CSR workbook. The rows ARBR, GRNT, OWN, ESTS, XRX, XLOW and INDD are inside `m_qspi_serial_core.sv`; the short instance names `u_xip_serial`, `u_arb`, `u_controller_engine`, `u_eng_route` and `u_indirect_rsp` mean the instances in `u_serial_core`.

| Diagram interface | Source → destination | Signal names in `m_qspi.sv` | Clock domain / CDC |
|---|---|---|---|
| APBC | `u_apb_decode` → `u_csr_qspi` | `w_csr_psel`, `w_csr_penable`, `w_csr_pwrite`, `w_csr_paddr`, `w_csr_pwdata`, `w_csr_pstrb`, `w_csr_pprot`; back: `w_csr_pready`, `w_csr_prdata`, `w_csr_pslverr` | `i_clk_apb` |
| FWIN | `u_apb_decode` → `u_fifo_route` | `w_apb_tx_push`, `w_apb_tx_data`, `w_apb_rx_pop`, `w_role_veto`; back: `w_apb_tx_full`, `w_apb_rx_empty`, `w_apb_rx_data` | `i_clk_apb` |
| HWIN | `u_apb_decode` → `u_target_tx_head` | `w_apb_tgt_head_push`, `w_apb_tgt_head_data`; back: `w_tgt_head_full` | `i_clk_apb` |
| FSTS | `u_fifo_route` → `u_csr_qspi` | `w_qspi_sts_tx_empty`, `w_qspi_sts_rx_full`, `w_apb_tx_full`, `w_apb_rx_empty` | `i_clk_apb` |
| CTXW | `u_fifo_route` → `u_ctrl_tx_fifo` | `w_ctrl_tx_push`, `w_tx_push_data`; back: `w_ctrl_tx_full`, `w_ctrl_tx_nonempty_apb` | `i_clk_apb` |
| CRXR | `u_fifo_route` → `u_ctrl_rx_fifo` | `w_ctrl_rx_pop`; back: `w_ctrl_rx_data`, `w_ctrl_rx_empty`, `w_ctrl_rx_full_apb` | `i_clk_apb` |
| TTXW | `u_fifo_route` → `u_tgt_tx_fifo` | `w_tgt_tx_push`, `w_tx_push_data`; back: `w_tgt_tx_full`, `w_tgt_tx_nonempty_apb` | `i_clk_apb` |
| TRXR | `u_fifo_route` → `u_tgt_rx_fifo` | `w_tgt_rx_pop`; back: `w_tgt_rx_data`, `w_tgt_rx_empty`, `w_tgt_rx_full_apb` | `i_clk_apb` |
| CFG | `u_csr_qspi` → `u_cfg_send` | `w_cfg_csr_bus`, `w_cfg_serial_bus` (register fields joined in `m_qspi`) | `i_clk_apb` |
| CFGV | `u_cfg_send` → `u_cfg_mailbox_axi` | `w_cfg_mbx_valid`; back: `w_cfg_mbx_ready`. The data `w_cfg_csr_bus` comes directly from the register fields | `i_clk_apb`; `u_cfg_mailbox_axi` crosses to `i_clk_axi` |
| CFGX | `u_cfg_mailbox_axi` → `u_axi_xip` | `w_cfg_axi_bus` | `i_clk_axi` |
| CFGS | `u_cfg_send` → `u_ctrl_mailbox_serial` | `w_ctrl_mbx_valid`; back: `w_ctrl_mbx_ready`. The data `w_cfg_serial_bus` comes directly from the register fields | `i_clk_apb`; `u_ctrl_mailbox_serial` crosses to `i_clk_serial` |
| CEN | `u_ctrl_mailbox_serial` → `u_arb`, `u_controller_engine` | `w_cfg_serial_bus_sync` as `w_ctrl_en_serial`, `w_ctrl_role_serial` and, for the engine, `w_ctrl_cpol_serial` | `i_clk_serial` |
| CMD | `u_csr_qspi` → `u_indirect` | `w_qspi_cmd_start`, `w_qspi_cmd_rd`, `w_qspi_cmd_format`, `w_qspi_cmd_opcode`, `w_qspi_cmd_addr_bytes`, `w_qspi_cmd_dummy_cyc`, `w_qspi_cmd_no_opcode`, `w_qspi_cmd_duplex`, `w_qspi_addr_addr`, `w_qspi_len_byte_count`, `w_qspi_frame_word_len_m1`, `w_io_cfg_rx_delay`, `w_io_cfg_sclk_wait`, `w_qspi_clkdiv_divisor`, `w_cs_cfg_cs_setup`, `w_cs_cfg_cs_hold`, `w_cs_cfg_cs_high`, `w_cs_cfg_cs_sel`, `w_qspi_ctrl_en`, `w_qspi_ctrl_role`, `w_qspi_ctrl_cpol`, `w_qspi_ctrl_cpha`, `w_qspi_ctrl_lsb_first`; back: `w_ind_cmd_start_hw_we`, `w_ind_cmd_start_hw_data` | `i_clk_apb` |
| HOLD | `u_indirect` → `u_cfg_send` | `w_ind_cmd_valid_apb`; back: `w_ind_cmd_ready_apb` | `i_clk_apb` |
| INDQ | `u_indirect` → `u_indirect_cmd_mailbox` | `w_ind_cmd_data_apb`; `w_ind_mbx_valid_apb` and `w_ind_mbx_ready_apb` pass through `u_cfg_send` | `i_clk_apb` |
| INDA | `u_indirect_cmd_mailbox` → `u_arb` | `w_ind_cmd_valid_serial`, `w_ind_cmd_data_serial`; back: `w_ind_cmd_ready_serial` | `i_clk_serial` |
| INDD | `u_arb` → `u_indirect_rsp` | `w_arb_done_ind`, `w_arb_err_ind`, `w_arb_flush_ind` | `i_clk_serial` |
| RSPQ | `u_indirect_rsp` → `u_indirect_rsp_mailbox` | `w_ind_rsp_valid_serial`, `w_ind_rsp_data_serial`; back: `w_ind_rsp_ready_serial` | `i_clk_serial` |
| RSPA | `u_indirect_rsp_mailbox` → `u_indirect` | `w_ind_rsp_valid_apb`, `w_ind_rsp_data_apb`; back: `w_ind_rsp_ready_apb` | `i_clk_apb` |
| INDS | `u_indirect` → `u_sts_irq` | `w_ind_busy_apb`, `w_ind_done_event_apb`, `w_ind_err_event_apb` | `i_clk_apb` |
| XIPQ | `u_axi_xip` → `u_xip_req_mailbox` | `w_xip_req_valid_axi`, `w_xip_req_bundle_axi`; back: `w_xip_req_ready_axi` | `i_clk_axi` |
| XREQ | `u_xip_req_mailbox` → `u_xip_serial` | `w_xip_req_valid_serial`, `w_xip_req_bundle_serial`; back: `w_xip_req_ready_serial` | `i_clk_serial` |
| XIPR | `u_xip_serial` → `u_xip_rsp_fifo` | `w_xip_rsp_push_serial`, `w_xip_rsp_data_serial`; back: `w_xip_rsp_full_serial`, `w_xip_rsp_afull_serial`, `w_xip_rsp_low_serial` | `i_clk_serial` |
| XPOP | `u_xip_rsp_pack` → `u_xip_rsp_fifo` | `w_xip_rsp_fifo_pop_axi`; back: `w_xip_rsp_fifo_data_axi`, `w_xip_rsp_empty_axi` | `i_clk_axi` |
| XRSP | `u_xip_rsp_pack` → `u_axi_xip` | `w_xip_rsp_valid_axi`, `w_xip_rsp_data_axi`, `w_xip_rsp_resp_axi`, `w_xip_rsp_last_axi`; back: `w_xip_rsp_ready_axi`, `w_xip_rsp_active_axi`, `w_xip_rsp_lane_axi`, `w_xip_rsp_len_axi`, `w_xip_rsp_size_axi` | `i_clk_axi` |
| ARBR | `u_xip_serial` → `u_arb` | `w_arb_xip_valid`, `w_arb_xip_data`; back: `w_arb_xip_ready`, `w_arb_done_xip`, `w_arb_err_xip` | `i_clk_serial` |
| GRNT | `u_arb` → `u_controller_engine` | `w_arb_cmd_valid`, `w_arb_cmd_data`; back: `w_arb_cmd_ready`, `w_eng_done` | `i_clk_serial` |
| OWN | `u_arb` → `u_eng_route` | `w_arb_owner_xip`, `w_arb_busy`; back: `w_eng_err` | `i_clk_serial` |
| ESTS | `u_controller_engine` → `u_eng_route` | `w_eng_busy`, `w_eng_fl_err`, `w_eng_tx_err`, `w_eng_rx_err`, `w_eng_rx_push`; back: `w_eng_rx_full`, `w_eng_rx_low` | `i_clk_serial` |
| XRX | `u_controller_engine` → `u_xip_serial` | `w_eng_rx_push`, `w_eng_rx_data` | `i_clk_serial` |
| XLOW | `u_xip_serial` → `u_eng_route` | `w_xip_engine_rx_low` | `i_clk_serial` |
| CTX | `u_controller_engine` → `u_ctrl_tx_fifo` | `w_ctrl_tx_pop`; back: `w_ctrl_tx_data`, `w_ctrl_tx_empty` | `i_clk_serial` |
| CRX | `u_controller_engine` → `u_ctrl_rx_fifo` | `w_eng_rx_data` | `i_clk_serial` |
| CPSH | `u_eng_route` → `u_ctrl_rx_fifo` | `w_ctrl_rx_push`; back: `w_ctrl_rx_full` | `i_clk_serial` |
| ROOM | `u_ctrl_rx_fifo` → `u_controller_engine` | `w_ctrl_rx_wr_low`, `w_ctrl_rx_wr_thr` | `i_clk_serial` |
| EVT | `u_eng_route` → `u_ctrl_event_sync` | `w_ctrl_event_src` | `i_clk_serial`; `u_ctrl_event_sync` crosses to `i_clk_apb` |
| EVTA | `u_ctrl_event_sync` → `u_sts_irq` | `w_ctrl_event_apb` | `i_clk_apb` |
| SMPL | `u_controller_engine` → `u_rx_sampler` (not drawn) | `w_smp_clr`, `w_smp_en`, `w_smp_lanes`, `w_smp_lsb_first`; back: `w_rx_acc` | `i_clk_serial` |
| CPIN | `u_controller_engine` → `u_pin_mux` | `w_ctrl_io_o`, `w_ctrl_io_oe` | `i_clk_serial` |
| TPIN | `u_target_engine` → `u_pin_mux` | `w_tgt_io_o`, `w_tgt_io_oe` | Target clocks, target CS |
| TEVT | `u_target_engine` → `u_sts_irq` | `w_tgt_frame_done`, `w_tgt_frame_cfg_err`, `w_tgt_rx_partial_err` | `i_clk_apb` |
| TERR | `u_target_engine` → `u_tgt_err_sync_apb` | `w_tgt_tx_err_tgl`, `w_tgt_rx_err_tgl` | `i_clk_tgt_sample`, `i_clk_tgt_shift`; synchronized by `u_tgt_err_sync_apb` |
| TERA | `u_tgt_err_sync_apb` → `u_sts_irq` | `w_tgt_err_tgl_apb` | `i_clk_apb` |
| ISTS | `u_sts_irq` → `u_csr_qspi` | `w_irq_set`, `w_irq_sts`, `w_irq_lvl_raw`, `w_irq_lvl_sts`, `w_qspi_sts_busy`, `w_qspi_sts_err_code`; back: `w_irq_raw_done`, `w_irq_raw_tx_err`, `w_irq_raw_rx_err`, `w_irq_raw_fl_err`, `w_irq_en_done`, `w_irq_en_tx_err`, `w_irq_en_rx_err`, `w_irq_en_fl_err`, `w_irq_en_tx_lvl`, `w_irq_en_rx_lvl`, `w_irq_inj_done`, `w_irq_inj_tx_err`, `w_irq_inj_rx_err`, `w_irq_inj_fl_err`, `w_irq_inj_tx_lvl`, `w_irq_inj_rx_lvl` | `i_clk_apb` |
| LVL | `u_csr_qspi` → `u_fifo_level` | `w_fifo_thr_tx_thr`, `w_fifo_thr_rx_thr`, `w_qspi_ctrl_role`; back: `w_fifo_lvl_tx_lvl`, `w_fifo_lvl_rx_lvl` | `i_clk_apb` |
| COND | `u_fifo_level` → `u_dma_tx_req`, `u_dma_rx_req`, `u_sts_irq` | `w_tx_lvl_cond` (not to `u_dma_rx_req`), `w_rx_lvl_cond` (not to `u_dma_tx_req`) | `i_clk_apb` |
| DMAE | `u_csr_qspi` → `u_dma_tx_req`, `u_dma_rx_req` | `w_dma_tx_en` to `u_dma_tx_req`, `w_dma_rx_en` to `u_dma_rx_req` | `i_clk_apb` |
| GCTX | `u_ctrl_tx_fifo` → `u_fifo_level` | `w_ctrl_tx_apb_own`, `w_ctrl_tx_apb_peer` | `i_clk_apb`, after the pointer synchronizers of the FIFO (CDC-006) |
| GCRX | `u_ctrl_rx_fifo` → `u_fifo_level` | `w_ctrl_rx_apb_own`, `w_ctrl_rx_apb_peer` | `i_clk_apb`, after the pointer synchronizers of the FIFO (CDC-006) |
| GTTX | `u_tgt_tx_fifo` → `u_fifo_level` | `w_tgt_tx_apb_own`, `w_tgt_tx_apb_peer` | `i_clk_apb`, after the pointer synchronizers of the FIFO (CDC-006) |
| GTRX | `u_tgt_rx_fifo` → `u_fifo_level` | `w_tgt_rx_apb_own`, `w_tgt_rx_apb_peer` | `i_clk_apb`, after the pointer synchronizers of the FIFO (CDC-006) |
| TCTL | `u_csr_qspi` → `u_tgt_cfg` | `w_qspi_ctrl_en`, `w_qspi_ctrl_role`, `w_qspi_ctrl_cpol`, `w_qspi_ctrl_cpha`, `w_qspi_ctrl_lsb_first`, `w_qspi_frame_word_len_m1` | `i_clk_apb` |
| TCFG | `u_tgt_cfg` → `u_target_engine`, `u_tgt_fifo_clk`, `u_pin_mux` | to `u_target_engine`: `w_tgt_en_cfg`, `w_tgt_cpha_cfg`, `w_tgt_lsb_first_cfg`, `w_tgt_word_bits_cfg`, `w_target_apb`, `w_tgt_word_len_ok_apb`; to `u_tgt_fifo_clk`: `w_tgt_shift_rise_cfg`; to `u_pin_mux`: `w_tgt_en_cfg` | Quasi-static `i_clk_apb` flops (CDC-005); `w_target_apb` and `w_tgt_word_len_ok_apb` are used in `i_clk_apb` |
| TTX | `u_target_engine` → `u_tgt_tx_fifo` | `w_tgt_tx_pop`; back: `w_tgt_tx_data`, `w_tgt_tx_empty` | `i_clk_tgt_shift` |
| TRX | `u_target_engine` → `u_tgt_rx_fifo` | `w_tgt_rx_push`, `w_tgt_rx_push_data`; back: `w_tgt_rx_full` | `i_clk_tgt_sample` |
| HEAD | `u_target_engine` → `u_target_tx_head` | `w_tgt_head_pop`; back: `w_tgt_head_data` | `i_clk_tgt_sample`; the data is held in `i_clk_apb` flops (CDC-002) |
| HSEL | `u_target_tx_head` → `u_tgt_fifo_clk` | `w_tgt_head_full`, `w_tgt_head_token` | `i_clk_apb` to flops clocked by the fall of target CS (CDC-005) |
| TCLK | `u_tgt_fifo_clk` → `u_target_engine` | `w_clk_tgt_sample`, `w_clk_tgt_shift`, `w_tgt_head_valid_cfg`, `w_tgt_head_token_cfg`. `w_clk_tgt_shift` also clocks the read side of `u_tgt_tx_fifo`; `w_clk_tgt_sample` also clocks the write side of `u_tgt_rx_fifo` and the acknowledge flop of `u_target_tx_head` | Selected phases of external SCLK |

Connections that the diagram leaves out:

| Function | Source → destination | Signal names in `m_qspi.sv` | Clock domain / CDC |
|---|---|---|---|
| Resets | `u_rst_sync` → all blocks | `w_rst_n_apb`, `w_rst_n_axi`, `w_rst_n_serial`, `w_rst_n_target` | Section 7.3 |
| Target CS status | `u_tgt_cfg` → `u_tgt_cs_sync_apb` → `u_apb_decode`, `u_sts_irq`, `u_tgt_cfg`, `u_target_engine`, `u_indirect` | `w_tgt_cs_active_pad` → `w_tgt_cs_active_apb` | Target CS to `i_clk_apb`, two-flop synchronizer |
| Target CS status | `u_tgt_cfg` → `u_tgt_cs_sync_axi` → `u_axi_xip` | `w_tgt_cs_active_pad` → `w_tgt_cs_active_axi` | Target CS to `i_clk_axi`, two-flop synchronizer |
| Controller busy | `u_eng_route` → `u_ctrl_sts_sync_apb` → `u_sts_irq` | `w_ctrl_busy_serial` → `w_ctrl_busy_apb` | `i_clk_serial` to `i_clk_apb`, two-flop synchronizer |
| XIP busy | `u_axi_xip` → `u_xip_sts_sync_apb` → `u_sts_irq` | `w_xip_rsp_active_axi` → `w_xip_active_apb` | `i_clk_axi` to `i_clk_apb`, two-flop synchronizer |
| Role | `u_csr_qspi` → `u_apb_decode`, `u_fifo_route` | `w_qspi_ctrl_role` | `i_clk_apb` |
| Role change | `u_sts_irq` → `u_apb_decode`; `u_fifo_route` → `u_sts_irq` | `w_role_lock`; `w_role_veto_event` | `i_clk_apb` |
| Target enable | `u_tgt_cfg` → `u_sts_irq` | `w_target_apb` | `i_clk_apb` |
| Constants | `u_tie_protect_en`, `u_tie_slverr_en` → `u_csr_qspi` | `w_tie_protect_en`, `w_tie_slverr_en` | Static |
| Safety signals (`PARA_ASIL_TARGET` 1 or 2) | Checkers → alarm collector → `u_csr_qspi`, alarm pins, pin mux, engine, bus blocks; `u_csr_qspi` → checkers for the injection | `w_alarm_*`, `w_fail_*`, `w_inj_*` in `m_qspi` | Alarms, fail-stop levels and injection requests: CDC-007 |

Target sample/shift clock structure: [draw.io source](figures/block_diagram/qspi_target_split_clock.drawio) and [diagram specification](figures/block_diagram/qspi_target_split_clock.json).

### 6.5 Interrupts and events

| Signal/event | Polarity | Assert condition | Clear/deassert condition | Mask/priority | Crossing | Reset state |
|---|---|---|---|---|---|---|
| `o_int_qspi` combined level | Active HIGH | `|(qspi_irq_raw & qspi_irq_en)`; `qspi_irq_sts` is the same term before the OR. The raw causes `done`, `tx_err`, `rx_err` and `fl_err` are sticky and W1C; `tx_lvl` and `rx_lvl` are level conditions, described below | Software writes one to the matching `qspi_irq_raw` bit, for hardware and injected causes alike | One combined level; no priority encoding; CSR provides `done`, `tx_err`, `rx_err` and `fl_err`. `fl_err` reports IP-detected configuration errors only: a rejected or busy `start`, an invalid command, a command flushed by a role/enable change, a vetoed role write and an illegal target word length; TX/RX data errors set only `tx_err`/`rx_err` (BUG-014). Indirect `done` is raised once, when the completion crosses back to APB, together with busy clearing (BUG-026). Target frame events exist only in target role with `en=1` (BUG-027); the interrupt logic checks this again with the target enable delayed by two `i_clk_apb` cycles, the time from the check in the target engine to its event, so an event that belongs to a frame is kept when `qspi_ctrl` is written at the end of that frame (BUG-055); target error events reach APB without later target SCLK edges (BUG-017). XIP raises no sticky cause (BUG-013) | Event/status synchronizers into APB domain; output is APB-domain level | LOW after reset |

**Sources of each raw cause.** A hardware event in the same cycle as a W1C write wins, so no event is lost.

| Cause | Controller role | Target role | Never set by |
|---|---|---|---|
| `done` | An indirect command completed all its phases and its CS hold time; set when the result reaches APB, together with `busy` clearing | CS rose after a frame with a legal word length, also when that frame set `tx_err` or `rx_err` | An aborted, rejected or flushed command; an XIP read |
| `tx_err` | Indirect write: a TX word was due and the TX FIFO was empty | A TX word was due and neither the head nor the TX FIFO had one; at most once per frame | An XIP read |
| `rx_err` | Indirect read: a received word was due and the RX FIFO was full | A complete word met a full RX FIFO (at most once per frame), or CS rose in the middle of a word | An XIP read |
| `fl_err` | `start` while a command is pending or running, while `en = 0`, in target role, or with target CS active; an invalid command (format, address-byte code, mode-bit count, word length or `cs_sel`); a queued command flushed because `en` or `role` changed | A frame ended with an illegal `word_len_m1` | An XIP read; the state of the external flash |
| `fl_err` | A `role` change while busy or with target CS active (either role) | Same | — |

**Level conditions.** `tx_lvl` and `rx_lvl` in `qspi_irq_raw` show a present state and are not stored: writing 1 does not clear them. They end when software or the DMA moves data or when the threshold changes.

| Condition | True while | After reset |
|---|---|---|
| `tx_lvl` | `qspi_fifo_lvl.tx_lvl <= qspi_fifo_thr.tx_thr` | 1, because the FIFO is empty; masked, because the enable is 0 |
| `rx_lvl` | `qspi_fifo_lvl.rx_lvl >= qspi_fifo_thr.rx_thr` and `rx_thr` is not 0 | 0 |

An interrupt handler for `tx_lvl` clears its enable when it has no more data to send. The last words of a receive command may stay below `rx_thr`: software reads them after `done`, or it chooses a length that is a multiple of the burst.

**Added sources with `PARA_ASIL_TARGET` 1 or 2.** `tx_err`: a TX FIFO word had a wrong code. `rx_err`: the two samples of the serial inputs differed in an indirect read. `fl_err`: a command or its completion had a wrong code, a watchdog ended the command, or the IP was or went into fail-stop. `done` is not set in any of these cases. The alarms themselves have no interrupt cause; they use the alarm pins and `qspi_alm`.

APB accesses that return PSLVERR set no cause.

**Injection.** A 0 to 1 change of a `qspi_irq_inj` bit sets the matching `qspi_irq_raw` bit one `i_clk_apb` cycle after the injection bit changes. From there an injected cause behaves like a hardware cause: the enable masks it, and W1C clears it even while the injection bit is still 1. To inject again, write 0 and then 1. Writing 1 over 1 or returning to 0 has no effect (BUG-046). The bits `tx_lvl` and `rx_lvl` are different: the raw bit reads 1 for as long as the injection bit is 1, and the injection does not raise a DMA request.

### 6.6 Chip-select and output-enable timing

Controller times count `i_clk_serial` cycles (`T`). `H = divisor + 1` is half an SCLK period in the same unit. The values were measured in simulation in all four CPOL/CPHA modes with divisors 0, 1 and 3.

| Interval | Value | Field |
|---|---|---|
| CS falling to the first SCLK edge | `cs_setup + 1 + H` | `qspi_cs_cfg.cs_setup` |
| Last SCLK edge to CS rising, CPHA = 0 | `cs_hold + 1` | `qspi_cs_cfg.cs_hold` |
| Last SCLK edge to CS rising, CPHA = 1 | `cs_hold + 1 + H` | `qspi_cs_cfg.cs_hold` |
| CS high between two commands | At least `cs_high + 5`; longer when the next command is not waiting | `qspi_cs_cfg.cs_high` |

Example: at 600 MHz with `cs_high = 0`, CS stays high for at least 5 cycles, 8.3 ns. A flash that needs 50 ns needs `cs_high = 25`.

- SCLK takes the CPOL level of the command at least one cycle before CS falls.
- Output enables and data change only on shift edges. In CPHA = 0 the first bit is driven when CS falls. At the end of the last driven phase, the shift edge that starts dummy cycles or read data releases all lanes, so the flash may drive from the next half period.
- An aborted command (TX underflow, RX overflow) uses the same hold and high times.
- With an RX sample delay a read uses the larger of `cs_hold` and `rx_delay` in place of `cs_hold` in this table, so that CS rises after the last delayed sample is stored. Commands without read data use `cs_hold`.
- While SCLK waits (`sclk_wait`, or a full XIP response queue) SCLK is at its idle level and CS stays LOW without a time limit, except for the watchdogs of `PARA_ASIL_TARGET` 1 and 2 (section 18.2). When a late TX word ends the wait, its first bit is on the lines at least `H` cycles before the next SCLK sample edge.

**RX sample delay.** With `D = rx_delay` the serial inputs are sampled `D` cycles after the SCLK sample edge. `T` is the period of `i_clk_serial`; the round trip runs from the SCLK shift edge at the IP output through pad, board, flash output delay, board and pad to the IP input.

| Limit | Condition |
|---|---|
| Longest round trip | `(H + D) x T - input setup` |
| Shortest round trip | `(D - H) x T + input hold`; it only limits when `D >= H` |

Example: at 600 MHz and divisor 0, `H = 1`. `D = 0` accepts a round trip of up to 1.67 ns, `D = 3` one between 3.33 ns and 6.67 ns, both before setup and hold. Software finds `D` by reading a known pattern with every value and takes the middle of the passing range. The step is one cycle of `i_clk_serial`, so at divisor 0 it is half an SCLK period.

Target times count `i_clk_apb` cycles, because CS passes APB synchronizers. The external controller shall keep:

| Interval | Minimum | Consequence when shorter |
|---|---|---|
| CS falling to the first SCLK edge | 3 cycles plus the flop resolution time (CDC-005) | The TX head may be read before it has settled |
| CS high between frames | 2 cycles | APB may miss the frame end: `done` and a partial-word `rx_err` are lost. RX words are still stored |
| Last SCLK edge to CS rising | Half an SCLK period | CS rising clears the frame flops while the last word is being stored: the word can be lost or the RX FIFO pointer can become metastable |

In simulation, 400 of 400 frame ends were seen with 1 cycle of CS high and 260 of 400 with 0.6 to 0.7 cycle; the second cycle covers setup and jitter. The target drives IO1 from CS falling until CS rising and never drives IO0, IO2 or IO3.

When the external controller is this IP in controller role with CPHA = 0, the last interval is `cs_hold + 1` serial cycles, so it needs `cs_hold` of at least `divisor`. With CPHA = 1 every `cs_hold` value is long enough.

**Target TX FIFO deadline.** The target reads its TX FIFO with the external SCLK, so a new word needs SCLK edges to become visible. If the FIFO is empty, software shall complete the TX FIFO write at least four SCLK periods plus two `i_clk_apb` cycles before the first bit of that word. The second word of a frame with 4-bit words shall therefore be in the FIFO before the first SCLK edge. The simplest safe rule is to write all words of a frame before CS falls, up to the FIFO depth. A late word is not lost: the target sends ones in its place, sets `tx_err`, and sends the word later, so the data that follows is shifted by one word.

In simulation (all four modes; 4, 5, 8 and 16 bits) three shift edges between the FIFO write and the first bit of the word were enough. The fourth period covers a write that arrives close to an SCLK edge.

### 6.7 Bus codes of the ASIL D build

With `PARA_ASIL_TARGET = 2` the bus managers send and check an 8-bit code (SM-11). The code is a CRC with polynomial `0x07`, start value `0x00`, most significant bit first, and all bits inverted at the end; the code of an all-zero word is therefore not zero. The covered bits are listed from the most significant bit.

| Code | Covered bits, first bit on the left | Checked by |
|---|---|---|
| `i_axi_ar_code` | ARADDR, ARID, ARLEN, ARSIZE, ARBURST, ARLOCK | IP |
| `o_axi_r_code[8n+7:8n]` | RID, RLAST, RRESP, RDATA`[32n+31:32n]` | AXI manager, while RVALID is 1 |
| `i_apb_a_code` | PPROT, PWRITE, PADDR | IP |
| `i_apb_w_code` | PSTRB, PWDATA | IP, for a write |
| `o_apb_r_code` | PSLVERR, PRDATA | APB manager, at the end of each transfer |

- A read burst with a wrong address code gets SLVERR on every beat and starts no flash command.
- An APB transfer with a wrong code ends with PSLVERR. It writes no register, starts nothing and moves no FIFO pointer.
- The APB code is checked in the SETUP cycle and the result is registered. The decode then starts one cycle later, so **every APB transfer of this build has one more wait state** than in the other builds. A DMA controller that uses the FIFO windows sees it too, and it has to send and check the codes like every other manager.
- The IP holds the APB address in flops from the SETUP cycle on and compares it with the bus in every ACCESS cycle in which the decode uses it. A difference sets `qspi_alm.bus_apb`, and the transfer still ends. The access itself is not corrected: a wrong register may already have been read or written.
- The codes are also checked in the ACCESS cycles. A bus that changes after the SETUP cycle sets `qspi_alm.bus_apb`. If the change moves a register write, the register guard sees it too: then `qspi_alm.csr` is set and the IP is in fail-stop.
- The AXI write channels have no code, because the IP uses none of their data and answers every write with SLVERR. The attribute signals ARCACHE, ARPROT, ARQOS and ARREGION are ignored and not covered.
- READY and VALID signals and the four DMA signals have no code. A fault on a handshake ends in a protocol error or a timeout: the watchdogs of the IP cover its own side, and the SoC needs its own bus timeout.

## 7. Clock, reset, and power

### 7.1 Clock domains

| Domain | Clock port | Edge | Frequency range | Source | Relationship to other clocks | Gating policy |
|---|---|---|---|---|---|---|
| CLK-APB | `i_clk_apb` | Rising | Up to 600 MHz (section 13) | SoC APB clock source | Asynchronous to `i_clk_axi` | Do not gate during APB access; SoC controls idle clock policy |
| CLK-AXI | `i_clk_axi` | Rising | Up to 600 MHz (section 13) | SoC AXI clock source | Asynchronous to APB, controller engine and target SCLK | Do not gate during accepted AXI transaction |
| CLK-SERIAL | `i_clk_serial` | Rising | Up to 600 MHz (section 13) | SoC serial-engine clock source | Asynchronous to APB and AXI; controller engine timing reference | Do not gate during controller transfer |
| CLK-TARGET | `i_clk_spi_tgt` | External target-provided clock | Set by the external controller, the pads and board; the IP limit is at most 15 cells per path (section 13) | External controller | Source clock for both target phase selectors; asynchronous to APB, AXI and controller engine | SoC SDC plus target timing constraints |
| CLK-SCLK-OUT | `o_clk_spi_ctrl` | CPOL/CPHA-selected edges | `f_ref / (2 x (divisor + 1))`; SoC clock and flash limit determine legal range | Internal divider | Controller engine clock output; target engine uses `i_clk_spi_tgt` directly | No divider/CS change during active transfer |

### 7.2 CDC and RDC


| Crossing ID | From → to | Signals | Structure | Reset handling | Constraints / verification |
|---|---|---|---|---|---|
| CDC-001 | APB to controller engine | Commands, configuration snapshots and completion/status | Request/acknowledge mailboxes (`m_qspi_mailbox`) for command, response and `{cpol, en, role}` bundles | Reuse `m_vlsit_rst_sync` in each clock domain | CDC/RDC analysis and asynchronous-clock simulations |
| CDC-002 | Target sample/shift clocks to APB | Target RX/TX FIFO payloads, frame events and TX-head acknowledge | `m_qspi_async_fifo` for target RX/TX tails; RX writes on `i_clk_tgt_sample`; TX reads on `i_clk_tgt_shift`; synchronize TX-head acknowledge to APB | Target reset asserts asynchronously and releases synchronized to APB before CS assertion; keep each FIFO operation disabled while its selector changes; target TX-head payload remains stable until acknowledged | CDC/RDC analysis, generated-clock STA constraints, bundled-data stability check and target frequency-ratio checks |
| CDC-003 | AXI XIP to serial engine | XIP request/address, response/data and ownership | One request mailbox and one dual-clock response FIFO (`m_qspi_cdc`); one outstanding burst | Reuse `m_vlsit_rst_sync` in AXI and serial domains | CDC/RDC analysis and AXI ordering/backpressure assertions |
| CDC-004 | APB control/FIFO to serial engine | Configuration snapshots, indirect commands, completion/status and TX/RX FIFO data | Request/acknowledge mailbox plus `m_qspi_async_fifo` dual-clock FIFOs; source dependencies listed in `rtl/filelist.f` | Reuse `m_vlsit_rst_sync` in APB and serial domains | CDC/RDC analysis, FIFO pointer checks and command ordering tests (TC_TOP_CMD_ORDER) |
| CDC-006 | FIFO pointers to the APB level counters | Gray pointers of the four TX/RX FIFOs | The synchronizers that `m_qspi_async_fifo` already has; no new crossing | As CDC-002 and CDC-004 | CDC/RDC analysis; TEST-020 compares the levels with a scoreboard |
| CDC-007 | Between APB, AXI and `i_clk_serial`: safety signals (`PARA_ASIL_TARGET` 1 or 2) | Alarms and their acknowledge, fail-stop levels, injection requests | Levels from flops, one two-flop library synchronizer (`m_qspi_sync_bus`) for each bit, outside every lockstep region. The bits are independent: each is held until its receiver has answered or, for fail-stop, until reset. No receiver combines two of them into one value | Reset of the receiving domain | CDC review; TEST-023 to TEST-032 with jitter in every synchronizer |
| CDC-005 | APB and target CS to target sample/shift clocks | Target enable, CPHA, bit order, word length, edge selector; TX-head valid/token | Quasi-static APB flops: the edge selector and CPHA change only while the target is disabled, enable and framing only while the synchronised target CS is inactive. The TX-head valid/token are held by two flops clocked by the CS-active edge; any mixture of the two reads as no head (BUG-036) | Target reset | `constraints/m_qspi.sdc` bounds CS-to-SCLK paths to half an SCLK period; integration keeps CS-active to the first SCLK edge long enough for the CS flops to resolve and the APB framing to settle (three `i_clk_apb` periods plus the flop resolution time) |

Every synchroniser in the IP is a library cell, `VLSIT_CELL_SYNC_2FF_RN`. Each FIFO Gray pointer and the target CS have one synchroniser for each destination domain, and all users in that domain take the same copy, so two copies can never disagree in one decision (CDC review finding F-01). This covers the mailbox request and acknowledge toggles, the TX-head acknowledge, and the target CS and partial-word flag into APB (BUG-033). `rx_delay`, `no_opcode`, `duplex` and `sclk_wait` cross inside the existing command and XIP profile bundles. A multi-bit value never crosses as independent bits: CTRL `{cpol, en, role}` goes to the serial engine as one mailbox bundle, re-sent whenever it changes, like the XIP profile (BUG-034, BUG-015). An indirect command stays in APB until the serial domain has acknowledged the newest CTRL value, so it never overtakes the CTRL write before it (BUG-052). The IP contains no latch (BUG-036).

With `PARA_ASIL_TARGET` 1 or 2 the payloads of the mailboxes and FIFOs of CDC-001, CDC-003 and CDC-004 carry their code beside the data in the same bundle, so the structure of these crossings does not change. Both configuration mailboxes are also sent again every 32768 `i_clk_apb` cycles.

### 7.3 Reset domains and sequencing

| Reset ID | Port | Polarity / assertion | Sync or async | Scope | Deassertion | Reset value |
|---|---|---|---|---|---|---|
| RST-APB | `i_rst_n_apb` | Active-low | Asynchronous assertion; synchronous release to APB domain | APB decoder, generated CSR and APB-side FIFO logic | Synchronized to `i_clk_apb` | APB response inactive, PREADY 0; CSR resets per workbook |
| RST-AXI | `i_rst_n_axi` | Active-low | Asynchronous assertion; synchronous release to AXI domain | AXI adapter and AXI-side request/response queues | Synchronized to `i_clk_axi` | AXI VALID outputs inactive; an open burst or write is dropped without a response (in-flight rule below) |
| RST-ALL | all reset inputs | Integration rule (BUG-016) | — | Whole IP | The SoC asserts `i_rst_n_apb`, `i_rst_n_axi` and `i_rst_n_serial` together: all three are LOW at the same time for at least the minimum reset pulse width of the cell library. Releases may differ, in any order. Resetting one domain alone while the others run is not supported, because mailboxes and FIFOs that cross domains would keep half of a transfer | — |
| RST-SERIAL/TARGET | `i_rst_n_serial` and `i_rst_n_apb` | Active-low | Asynchronous assertion; controller release synchronized to `i_clk_serial`; target release synchronized to `i_clk_apb` and shared by target sample/shift and FIFO domains | Controller engine and controller-side queues; target engine and target-side queues | Target reset is released by `m_vlsit_rst_sync` clocked from APB; it does not wait for external SCLK edges | Controller idle; CS inactive; IO output enables disabled; target outputs released; FIFO contents invalid |

**In-flight rule.** Reset drops all work in progress: queued and running commands, open AXI bursts and writes, target frames, FIFO contents and sticky causes. The IP gives no response or event for dropped work after reset, so the SoC resets the APB and AXI requesters together with the IP (RST-ALL). CS goes inactive and all output enables go to 0 immediately, without the programmed CS hold time. The external flash is not reset: a program or erase operation it has already started continues, and firmware checks or resets the flash before the first command.

**Bus access after reset.** Each internal reset ends a few clock cycles after its reset pin rises. A requester may start in that time:

- `o_axi_arready` and `o_axi_awready` stay 0 until the internal AXI reset is released, so no request is accepted and lost (BUG-053). The settling rule for XIP reads still applies.
- An APB transfer waits with PREADY 0 until the internal APB reset is released and then completes normally, with a few extra ACCESS cycles (BUG-054).

**Start after reset.** Software may write CTRL and start an indirect command, or enable the target, before all resets are released:

- An indirect command waits in APB until the serial domain is released and holds the newest CTRL value (BUG-052).
- The target stays disabled until its reset is released and the synchronized CS is inactive. A frame that is already running is ignored: IO1 stays released and no word is stored (BUG-051).
- XIP reads shall start only after all resets are released and the settings have settled (section 11.2). An AXI manager that boots from the XIP window shall be held until then.

**Clock and reset supervision.** The IP contains no clock monitor and no reset monitor. A stopped clock also stops the checkers of that domain. For an ASIL target the SoC shall add both monitors as section 18.3 defines them.

### 7.4 Power intent (if applicable)

No internal power-domain sequencing, retention, isolation, or power-state control is selected for this IP. SoC-level power intent is owned by the integrator. If the block or its pads can be powered down independently, the integrator adds isolation around the IP and resets it after power-up (DEC-007). The IP needs no change for this.

## 8. Parameters and elaboration configurations

| Parameter | Purpose | Default | Legal values / range | Dependencies / invalid combinations | Effect |
|---|---|---|---|---|---|
| `PARA_AXI_ADDR_W` | AXI4 byte-address width | 32 (user-selected default) | 32–64 | Must cover configured XIP window and selected flash address range | AXI AW/AR address ports and XIP translation |
| `PARA_AXI_DATA_W` | AXI4 data width | 32 (user-selected default) | 32, 64 or 128 | Byte-aligned power-of-two width; beat size cannot exceed data width | AXI W/R data and strobes |
| `PARA_AXI_ID_W` | AXI4 transaction ID width | 1 (user-selected default) | 1–16 | IDs are preserved; outstanding depth is implementation-bounded | AXI AW/AR and B/R ID ports |
| `PARA_AXI_MAX_BURST` | Maximum accepted XIP INCR read beats | 16 (user-selected default) | 1–16 | `ARLEN + 1` must not exceed this value; AXI LEN stays 8 bits | XIP buffering and serial burst segmentation |
| `PARA_XIP_BASE_ADDR` | Base address of the AXI XIP window | `0x00000000` | 32-bit byte address | Window must not wrap the supported 32-bit address space | AXI-to-flash address translation |
| `PARA_XIP_SIZE_BYTES` | Size of the AXI XIP window in bytes | `0x00000000` (disabled until overridden) | 0–`0xFFFFFFFF`; zero disables the window | `base + size` must be within the 32-bit XIP aperture; upper AXI address bits must be zero when `PARA_AXI_ADDR_W > 32` | Range checking and flash address translation |
| `PARA_NUM_CS` | Controller chip-select output count | 1 | 1–16 (4-bit field `qspi_cs_cfg.cs_sel`) | Target role has exactly one external target CS input; SoC pads constrain count | Width of `o_spi_cs_ctrl_n` |
| `PARA_FIFO_DEPTH` | Entries in each TX/RX/XIP asynchronous queue | 16 | Power of two, minimum 2; timing and area are checked up to 64 (section 13); a larger value elaborates but needs its own timing check | CDC and latency/burst tolerance (DEC-004/005/010) | Storage, backpressure and area |
| `PARA_ASIL_TARGET` | Set of safety mechanisms (section 18.2) | 0 | 0 = none, 1 = ASIL B set, 2 = ASIL D set | Every combination with the other parameters is legal. With 1 and 2 the duties of section 18.3 apply | Adds logic, alarm outputs and the registers `0x44` to `0x5C`; 2 also uses the bus codes and adds one APB wait state |

| Configuration | Parameter overrides | Features/interfaces | Expected hierarchy | Elaboration/lint/synthesis target |
|---|---|---|---|---|
| CFG-BASE | Defaults from rows above; AXI widths/max burst and controller CS count may be overridden | APB4, AXI4 XIP, separate controller/target engines sharing serial pads, TX/RX buffering | `m_qspi` and submodules in Section 14.2 | Elaborate Standard controller/target, Dual, Quad and QPI; validate each parameter set for address, data, FIFO and CDC constraints |


Every parameter range above is checked during elaboration: an out-of-range value instantiates a module that does not exist on purpose, `m_qspi_illegal_<parameter>`, so elaboration stops with an unknown-module error that names the parameter. These modules shall not be added to a filelist, and the synthesis script shall treat an unresolved reference as an error; `TC_TOP_PARAM` checks a value just outside every range and both range ends. `PARA_XIP_BASE_ADDR` is zero-extended to `PARA_AXI_ADDR_W` (BUG-029).

## 9. Data representation and arithmetic


| Quantity | Width | Encoding / range | Extension / truncation | Overflow / invalid behavior |
|---|---:|---|---|---|
| Standard SPI transfer word (target frames, and indirect 1-1-1 commands with `word_len_m1` other than 7) | 4–32 bits, selected by software | Unsigned serial bit vector; MSB-first or LSB-first selected by software; one FIFO entry per word, right-aligned in `[W-1:0]` | No arithmetic extension; word framing follows `qspi_frame.word_len_m1`. For an indirect command, `qspi_len.byte_count` then counts words, not bytes | Encodings for 4–32 bits are legal. An illegal controller value rejects the command with `fl_err`; an illegal target value gives `fl_err` at frame end instead of `done`, and no `tx_err` |
| Byte-counted transfer (indirect with `word_len_m1 = 7`, all multi-lane formats, XIP) | 8-bit units | Four bytes per FIFO entry, little-endian; the last entry may be partly used | `qspi_len.byte_count` counts bytes. Unused high bytes of the last TX entry are ignored; unused high bytes of the last RX entry read 0 | A multi-lane command with another `word_len_m1` is rejected with `fl_err` |
| Data-only and full-duplex transfer | 8-bit units, or one word of 4–32 bits | As the two rows above, selected by `word_len_m1`. In full duplex the TX and RX FIFO entries have the same layout | `qspi_len.byte_count` counts the units of one direction; full duplex sends and receives that number | As the two rows above; count 0 is rejected with `fl_err` |
| Dual-SPI data beat | 2 serial data lanes | Two bits transferred per SDR sampling edge when selected | MSB-first: next highest-order bit on IO1, next on IO0; LSB-first: next lowest-order bit on IO0, next on IO1 | Transfers are byte-counted; unused tail bits are not sent beyond `qspi_len.byte_count` |
| Quad-SPI/QPI data beat | 4 serial data lanes | Four bits transferred per SDR sampling edge when selected | MSB-first: next highest-order bit on IO3, then IO2, IO1, IO0; LSB-first: next lowest-order bit on IO0, then IO1, IO2, IO3 | Transfers are byte-counted; unused tail bits are not sent beyond `qspi_len.byte_count` |
| AXI XIP address/data | `PARA_AXI_ADDR_W` / `PARA_AXI_DATA_W`; defaults 32/32 | Byte-addressed XIP; flash address is `ARADDR - PARA_XIP_BASE_ADDR`; supported read sizes are byte, halfword and word on a 32-bit bus | `qspi_xip_cfg.addr_bytes` selects 3- or 4-byte flash addresses; the first and the last byte of the burst are checked against `PARA_XIP_BASE_ADDR` and `PARA_XIP_SIZE_BYTES`; a burst that leaves the window returns SLVERR on every beat | FIXED/WRAP, sizes above 4 bytes, or disabled/out-of-range accesses return SLVERR on every beat (DEC-002) |

**Address length.** The two address-size fields have different codes, as the CSR workbook defines them. The XIP path translates its code before it sends the command (BUG-045).

| Value | `qspi_cmd.addr_bytes` (indirect) | `qspi_xip_cfg.addr_bytes` (XIP) |
|---|---|---|
| 0 (reset value) | No address phase | Three address bytes |
| 1 | Three address bytes | Four address bytes |
| 2 | Four address bytes | Reserved: every beat returns SLVERR, no flash command |
| 3 | Reserved: `fl_err`, no flash command | Reserved: as 2 |

## 10. Detailed functional behavior

### 10.1 Modes and state transitions

| Mode/state | Entry condition | Behavior | Exit condition | Outputs / side effects |
|---|---|---|---|---|
| RESET | Reset assertion in each domain | Clear local state and FIFO pointers; discard in-flight IP work; drive controller CS inactive, SCLK to reset CPOL level, IO output enables low, and AXI response VALID low | Reset deassertion synchronized locally by `m_vlsit_rst_sync`; SoC resets requesters with the IP so no accepted request waits for a response across reset | External flash state is not reset by the IP; firmware performs device-specific recovery if required |
| STD_CTRL | Software selects controller role while idle | Generate SCLK/CS and transfer one-lane words with modes 0–3, 4–32-bit word length and selected bit order; divider is `f_ref / (2 x (divisor + 1))` | Transfer complete or abort/error condition | `qspi_cs_cfg` selects CS and setup/hold/inactive delays (section 6.6); TX underflow and RX overflow abort the command as in ERR-004 |
| STD_TARGET | Software selects target role while idle | Group external CS frames into configured 4–32-bit words; sample RX on the selected sample edge and shift TX on the opposite edge; commit each complete RX word, including the final CPHA=1 sample, on the sample edge | External CS deassertion ends the frame | Two phase selectors derive the sample and shift clocks; CPOL/CPHA written while the target is enabled take effect only after `en` is cleared, so the live clock selection never changes while enabled (BUG-024). In CPHA=0 the word loaded on the last trailing edge of a frame is committed (prefetch retired or underflow counted) only at the next shift edge inside the frame (BUG-006, BUG-018). The partial-word flag changes only while CS is active (BUG-019) |
| DUAL_CTRL | Software selects Dual-SPI controller format while idle | Execute 1-1-2 or 1-2-2 command/address/data phases | Serial command/data phase completion | Opcode, address length, dummy cycles and direction are software-configured |
| QUAD_CTRL | Software selects Quad-SPI controller format while idle | Execute 1-1-4 or 1-4-4 command/address/data phases | Serial command/data phase completion | Opcode, address length, dummy cycles and direction are software-configured |
| QPI_CTRL | Software selects QPI 4-4-4 while idle after firmware has placed the flash in QPI state using an indirect command | Send command, address and data over four lanes | Serial command/data phase completion | Firmware controls entry/exit; the IP does not infer or verify external flash QPI state |
| XIP_READ | AXI4 INCR read accepted while XIP is enabled and controller role is selected | CDC request to serial engine; serialize configured opcode/address/mode/dummy/data phases in the selected 1-1-1/dual/quad/QPI format; flash address is `ARADDR - PARA_XIP_BASE_ADDR`; one outstanding burst, default maximum 16 beats | Last R beat accepted; an unsupported or out-of-window burst returns SLVERR on every beat without a flash command | Read sizes are byte/halfword/word on the default 32-bit bus; flash internal status is firmware-managed |
| INDIRECT_CMD | Software programs command/address/length/direction and starts through APB4/FIFO path | Execute exactly the configured serial phases, consume TX FIFO or produce RX FIFO bytes as selected; firmware sequences WREN/status/retry commands separately | `done` marks completion of this serial command/data phase | No device-specific busy polling; XIP and indirect arbitration is round-robin, burst is atomic after grant |
| DATA_ONLY_CMD | As INDIRECT_CMD with `no_opcode = 1` | CS falls, `byte_count` units move, CS rises. `duplex = 1`: send and receive. `duplex = 0`, `rd = 0`: send only, IO1 is ignored. `duplex = 0`, `rd = 1`: receive only, IO0 is driven HIGH and the TX FIFO is not used | `done` after the last unit is stored and the CS hold time; abort as in ERR-004 | Uses the CPOL/CPHA, bit order and word length of STD_CTRL |
| SCLK_WAIT | Indirect command with `sclk_wait = 1`, at a word boundary: the TX FIFO is empty and a word is due, or the RX FIFO has no guaranteed room for the next word | SCLK stays at its idle level, CS and the output enables keep their value | A TX word is available and RX room is guaranteed; no time limit with `PARA_ASIL_TARGET` 0, otherwise at the latest the watchdog limit, which leads to FAIL_STOP | `busy` stays 1; no error cause is set |
| FAIL_STOP | `PARA_ASIL_TARGET` 1 or 2: a lockstep, register, pad or watchdog alarm (ERR-011) | All controller chip selects HIGH, all output enables 0, both DMA requests 0; the engine leaves its wait or command. New commands and XIP bursts are refused; APB registers and FIFO windows stay accessible and `busy` reads 0 | Reset of all domains together (RST-ALL) | Open burst ends with SLVERR, running command with `fl_err`; alarm pins active |

### 10.2 Operations


| Operation ID | Inputs / preconditions | Processing semantics | Result / completion | Latency / ordering |
|---|---|---|---|---|
| OP-001 | AXI4 XIP INCR read request while XIP is enabled and controller role is selected | Accept one burst up to `PARA_AXI_MAX_BURST` beats; translate each byte address by subtracting `PARA_XIP_BASE_ADDR`; cross request to `i_clk_serial`; issue configured read phases in the selected serial format and assemble bus-width beats | AXI R beats with matching ID and RLAST; stable under R backpressure; a burst with an invalid profile or any byte out of the window responds SLVERR on every beat without a flash command | Section 13 gives the measured latency and bandwidth |
| OP-002 | APB4 indirect command whose firmware-selected opcode writes data; TX data supplied through FIFO | Send configured opcode/address and consume the requested number of TX payload bytes; do not issue implicit WREN or poll status | `done` indicates serial data phase ended; this does not imply flash program completion | Firmware issues separate WREN/status/retry commands according to device datasheet |
| OP-003 | APB4 indirect command whose opcode performs an erase; address and opcode programmed in CSR | Send only configured opcode/address phases; do not wait for flash internal erase completion | `done` indicates the command phase ended, after the programmed CS hold, also when no address or data phase is configured; firmware polls device status with a separate indirect read | Erase granularity, timeout and retry are firmware/device policy |
| OP-004 | Standard SPI controller transaction configured while engine idle | Snapshot role/format/timing/command settings at acceptance; shift `qspi_len.byte_count` units over one data lane using selected CPOL/CPHA and bit order. A unit is a byte when `word_len_m1 = 7` (four bytes per FIFO entry, little-endian) and otherwise one word of `word_len_m1 + 1` bits (one right-aligned word per FIFO entry); `qspi_cs_cfg` controls CS select/setup/hold/inactive delays. CSR writes while busy stage values for later commands; `start` while busy is ignored and sets `fl_err`. | RX data and `done` at normal serial command/data phase completion; on TX underflow or RX overflow, finish the current unit, deassert CS after the configured hold time, set the matching sticky error, and do not set `done` | Byte-counted: first TX byte is `[7:0]`, first RX byte is placed in `[7:0]`. Each byte or word uses the configured serial MSB/LSB order |
| OP-005 | Standard SPI target selected while engine idle; external CS/SCLK received | Select sample and shift clocks while CS is inactive. `sample_edge_rise = (CPOL == CPHA)` and `shift_edge_rise = (CPOL != CPHA)`; select SCLK for rising and inverted SCLK for falling. The sample clock assembles and commits RX words; the shift clock advances TX. The APB TX head supplies the first MISO word and the tail FIFO supplies later words. A full RX FIFO drops the newest word and sets `rx_err`; an incomplete final word is discarded with `rx_err`; TX underflow sends ones and sets `tx_err`. | RX data / target frame completion | Example T1 (mode 1): CPOL=0, CPHA=1 gives sample falling and shift rising. For an 8-bit frame, the eighth falling edge commits the final RX bit and writes the completed byte; no ninth edge is needed. First MISO is driven from the held TX head before the first SCLK edge. |
| OP-006 | Dual/Quad/QPI controller transaction selected while engine idle | Send configured command/address/dummy/data phases in 1-1-2, 1-2-2, 1-1-4, 1-4-4 or QPI 4-4-4 format; multi-lane order follows the MSB/LSB mapping in Section 6.3 | RX data / command-phase completion | Firmware configures device-specific opcodes and QPI state; the flash must already be in QPI when 4-4-4 is selected |
| OP-007 | Data-only or full-duplex indirect command (REQ-MODE-013, REQ-MODE-014) | Check the command, assert CS, move `byte_count` units over IO0 and IO1, deassert CS | `done`, or `fl_err`, `tx_err` or `rx_err` as in OP-004 | The first SCLK edge follows CS as in section 6.6; no opcode time |
| OP-008 | DMA burst (REQ-IF-007) | Request, FIFO accesses by the DMA, acknowledge | The FIFO holds the burst, or the DMA has read it | Handshake of section 6.3 |

### 10.3 Cycle-level behavior

**User-approved waveform plan (2026-11-02).** The 17-case set covers XIP, indirect command phases, Standard SPI controller/target, multi-lane formats, FIFO errors, arbitration, APB/AXI errors, reset and the three later-confirmed corner cases. WF-018 was added on 2026-11-03, and WF-007 was redrawn from simulation on 2026-12-23. The figures are illustrations: names and cycle counts in them may be simplified, and the text of this specification decides in a conflict.

| Waveform ID | Function / operation | Scenario (success / error / corner) | Signals shown | Figure | Confirmed behavior |
|---|---|---|---|---|---|
| WF-001 | OP-001: AXI XIP read | Successful INCR burst with R-channel backpressure | AR/R channels, CDC request/response, serial flash phases | [SVG](figures/waveforms/qspi_wf_001.svg) / [WaveJSON](figures/waveforms/qspi_wf_001.json) | One outstanding burst; R payload stable under backpressure |
| WF-002 | OP-001: AXI XIP read | Unsupported profile, size, burst, address or XIP-disabled request | AR/R channels, error response, serial pins | [SVG](figures/waveforms/qspi_wf_002.svg) / [WaveJSON](figures/waveforms/qspi_wf_002.json) | SLVERR; no flash command for rejected request |
| WF-003 | OP-002: Indirect program-data phase | APB command setup and TX FIFO payload | APB, TX FIFO, command engine, serial pins, `done` | [SVG](figures/waveforms/qspi_wf_003.svg) / [WaveJSON](figures/waveforms/qspi_wf_003.json) | `done` ends serial phase; firmware owns flash status polling |
| WF-004 | OP-003: Indirect erase/status sequence | Erase command phase, then a distinct firmware-issued status-read command | APB, serial command phases, `done`, firmware status poll | [SVG](figures/waveforms/qspi_wf_004.svg) / [WaveJSON](figures/waveforms/qspi_wf_004.json) | No internal WIP polling or implicit flash wait |
| WF-005 | OP-004: Standard SPI controller | CPOL=0/CPHA=0, 8-bit MSB-first transfer | `o_clk_spi_ctrl`, CS, IO0, TX/RX word | [SVG](figures/waveforms/qspi_wf_005.svg) / [WaveJSON](figures/waveforms/qspi_wf_005.json) | Example only; all four modes are required |
| WF-006 | OP-004: Configuration while active | CSR config writes and `start` while transfer is busy | APB, busy, active/shadow config, CS/SCLK, `fl_err` | [SVG](figures/waveforms/qspi_wf_006.svg) / [WaveJSON](figures/waveforms/qspi_wf_006.json) | Active snapshot unchanged; busy start is cleared and sets `fl_err` |
| WF-007 | OP-005: Standard SPI target | Mode 0, 8-bit words, 12-bit frame: one complete word, then a partial word and TX underflow | `i_spi_cs_tgt_n`, `i_clk_spi_tgt`, IO0 in, IO1 out and enable, RX FIFO push, raw causes | [SVG](figures/waveforms/qspi_wf_007.svg) / [WaveJSON](figures/waveforms/qspi_wf_007.json) | Partial RX word discarded with `rx_err`; TX underflow transmits ones with `tx_err`; `done` is still set |
| WF-008 | OP-006: Dual/Quad controller | 1-1-2, 1-2-2, 1-1-4, 1-4-4 phase transitions | SCLK, CS, IO[3:0], output enables | [SVG](figures/waveforms/qspi_wf_008.svg) / [WaveJSON](figures/waveforms/qspi_wf_008.json) | Lane groups use the confirmed MSB/LSB lane mapping in Section 6.3 |
| WF-009 | OP-006: QPI entry | Firmware indirect entry command before selecting 4-4-4 | APB command, serial lanes, mode selection | [SVG](figures/waveforms/qspi_wf_009.svg) / [WaveJSON](figures/waveforms/qspi_wf_009.json) | Firmware supplies device-specific opcode/state change |
| WF-010 | OP-006: QPI exit | Firmware indirect exit/reset command before another format | APB command, serial lanes, mode selection | [SVG](figures/waveforms/qspi_wf_010.svg) / [WaveJSON](figures/waveforms/qspi_wf_010.json) | IP does not track flash QPI state |
| WF-011 | APB CSR/FIFO access | Successful access and FIFO full/empty/partial-strobe errors | APB4, FIFO full/empty, push/pop, PSLVERR | [SVG](figures/waveforms/qspi_wf_011.svg) / [WaveJSON](figures/waveforms/qspi_wf_011.json) | Full-word FIFO strobes; errors do not move pointers |
| WF-012 | AXI write to XIP | BRESP=SLVERR with no flash-side activity | AW/W/B channels, serial pins | [SVG](figures/waveforms/qspi_wf_012.svg) / [WaveJSON](figures/waveforms/qspi_wf_012.json) | Read-only XIP |
| WF-013 | XIP/indirect arbitration | Both requesters pending; round-robin grant and atomic XIP burst | AXI AR/R, APB command, grant/owner, engine | [SVG](figures/waveforms/qspi_wf_013.svg) / [WaveJSON](figures/waveforms/qspi_wf_013.json) | Round robin between bursts/commands |
| WF-014 | Reset during transfer | Reset clears local state and discards in-flight work | reset domains, APB/AXI valid-ready, busy, CS/SCLK, IO enable | [SVG](figures/waveforms/qspi_wf_014.svg) / [WaveJSON](figures/waveforms/qspi_wf_014.json) | SoC resets related requesters; serial pins safe during reset |
| WF-015 | Configuration snapshot | CSR writes and busy `start` during active command | APB, busy, active/shadow config, CS/SCLK, `fl_err` | [SVG](figures/waveforms/qspi_wf_015.svg) / [WaveJSON](figures/waveforms/qspi_wf_015.json) | Confirmed 2026-11-02 |
| WF-016 | Target RX overflow | Drop newest complete word; continue sampling the frame | target SCLK/CS, IO0, FIFO full/write/drop, `rx_err` | [SVG](figures/waveforms/qspi_wf_016.svg) / [WaveJSON](figures/waveforms/qspi_wf_016.json) | Confirmed 2026-11-02 |
| WF-017 | XIP alignment error | Misaligned halfword read returns SLVERR without flash request | ARVALID/READY, ARADDR/ARSIZE, RRESP/RLAST, engine request | [SVG](figures/waveforms/qspi_wf_017.svg) / [WaveJSON](figures/waveforms/qspi_wf_017.json) | Confirmed 2026-11-02 |
| WF-018 | Target split sample/shift clocks | CPHA=1 final RX bit and first MISO setup | `i_clk_spi_tgt`, `i_clk_tgt_sample`, `i_clk_tgt_shift`, CS, IO0, `o_spi_io_o`, RX push | [SVG](figures/waveforms/qspi_wf_018.svg) / [WaveJSON](figures/waveforms/qspi_wf_018.json) | Eighth falling sample edge commits the final bit; no ninth edge is required |

The waveform files provide edge-by-edge visual timing for these scenarios. Section 15 defines the pass criteria and says which checks exist today.

### 10.4 Arbitration, buffering, and throughput

The controller engine performs one controller transfer at a time; the target engine captures external frames in its own clock domain. Role control and the pin mux ensure only one engine owns pads at a time. AXI XIP requests cross from `i_clk_axi` to the controller timing domain; APB indirect commands cross from `i_clk_apb`; the controller arbiter grants XIP and indirect requests round-robin when idle, with one XIP burst outstanding and served atomically once granted. Firmware must avoid issuing XIP reads when the attached flash is internally busy or otherwise unavailable; the IP does not poll flash status or gate XIP based on vendor-specific busy state. Target role excludes controller operations while selected or while target CS is active. A request that reaches the arbiter when the controller is disabled or in target role is accepted and completed with an error instead of waiting: an indirect command ends with `fl_err` and no `done`, an XIP burst with SLVERR (BUG-007). Controller and target TX/RX FIFOs are separate dual-clock queues; depth and APB byte-strobe behavior follow DEC-010: FIFO-window writes require all four strobes; TX-full writes and RX-empty reads return PSLVERR without pointer movement.

**Room for received words.** Before the first bit of a word the engine checks that the RX FIFO, or the XIP response queue, has room for it. Words whose samples are still delayed by `rx_delay` and words on their way into the queue count as stored. The rule holds for every legal `PARA_FIFO_DEPTH`, including 2, and never stops SCLK while the queue is empty and no word is on its way. With `rx_delay = 0` an XIP read stops at the same point as in version 0.19. XIP reads always wait; indirect commands wait with `sclk_wait = 1` and otherwise end with `rx_err` when a completed word finds no room. With a sample delay that overflow is seen `rx_delay` cycles later, and the units clocked in the meantime are discarded.

**FIFO levels.** `tx_lvl` and `rx_lvl` are counted in `i_clk_apb` from the APB-side pointer and the synchronized pointer of the other side. A word taken or stored by an engine shows a few cycles late, so `tx_lvl` may read too high and `rx_lvl` too low; both are safe. After an own FIFO access software waits 8 `i_clk_apb` cycles before it relies on the level. In target role the engine side moves only with the external SCLK. The target TX head is not counted and is always written by software.

Each XIP burst is a complete flash command; there is no prefetch and no merging of consecutive bursts. Section 13 gives the resulting latency and bandwidth.

### 10.5 Memories and storage

| Storage ID | Kind | Depth × width | Ports | Read latency | Write mask | Reset/init | ECC/parity | Implementation |
|---|---|---|---|---|---|---|---|---|
| MEM-001 | Controller TX FIFO | `PARA_FIFO_DEPTH` × 32 bits; default depth 16, power-of-two and minimum 2 | APB write / controller engine read; asynchronous clocks | Show-ahead: 0 read-clock cycles after the word is visible | No byte mask; APB FIFO window requires full-word writes | Reset pointers only; payload contents invalid after reset | No ECC/parity requirement selected | `m_qspi_async_fifo` |
| MEM-002 | Controller RX FIFO | `PARA_FIFO_DEPTH` × 32 bits; default depth 16, power-of-two and minimum 2 | Controller engine write / APB read; asynchronous clocks | Show-ahead: 0 read-clock cycles after the word is visible | None | Reset pointers only; payload contents invalid after reset | No ECC/parity requirement selected | `m_qspi_async_fifo` |
| MEM-003 | Target TX FIFO | `PARA_FIFO_DEPTH` × 32 bits; default depth 16, power-of-two and minimum 2 | APB write / target engine read; APB and selected shift-edge clocks | Show-ahead: 0 read-clock cycles after the word is visible; first word bypasses through APB-held head | No byte mask; APB FIFO window requires full-word writes | Reset pointers only; payload contents invalid after reset | No ECC/parity requirement selected | `m_qspi_async_fifo` for tail words; `m_qspi_target_tx_head` for the first word |
| MEM-004 | Target RX FIFO | `PARA_FIFO_DEPTH` × 32 bits; default depth 16, power-of-two and minimum 2 | Target engine write / APB read; selected sample-edge and APB clocks | Show-ahead: 0 read-clock cycles after the word is visible | None | Reset pointers only; payload contents invalid after reset | No ECC/parity requirement selected | `m_qspi_async_fifo` |
| MEM-005 | AXI XIP response FIFO | `PARA_FIFO_DEPTH` × 36 bits: error flag, byte count, 32 data bits | Controller engine write / AXI read; `i_clk_serial` and `i_clk_axi` | Show-ahead: 0 read-clock cycles after the word is visible | None | Reset clears pointers and discards in-flight work; requesters are reset with the IP | No ECC/parity requirement selected | `m_qspi_async_fifo` in `m_qspi_cdc`; the XIP request uses a one-entry `m_qspi_mailbox`, not a FIFO |

The FIFO wrapper `m_qspi_async_fifo` uses the pointer and flag modules `m_vlsit_afifo_wr` and `m_vlsit_afifo_rd` of the shared FIFO unchanged; full/empty, overflow/underflow and pointer reset follow that implementation. The wrapper synchronizes each Gray pointer once with `m_vlsit_afifo_sync` (two-flop cell) and gives that copy to the shared modules and to its own flags and level outputs. The synchronizers inside the shared modules are therefore set to bypass (`PARA_AFIFO_CELL_TYPE = 0`), and the inputs of the software reset handshake, which the bypass also covers, are tied to 0. The storage is `m_qspi_fifo_mem`, a flop array written through a registered one-hot write pointer and read through a registered one-hot read pointer that selects the current and the next entry (BUG-039); it behaves like the storage of `m_vlsit_afifo_top`. The outputs `o_full_thr`, `o_empty_thr`, `o_mem_wr_addr` and `o_mem_rd_addr` of the shared modules are left open because the wrapper derives the write level, the read-side full flag and both selects itself. A write threshold above one follows the FIFO after four write clocks; its only user, the XIP response FIFO, writes full words at least 16 `i_clk_serial` cycles apart. The FIFO is show-ahead (001_AsyncGrayFIFO DEC-022): while it is not empty the read data already shows the oldest entry, so every consumer takes the word on the same read-clock edge that asserts the pop; the read latency is 0 read-clock cycles. The IP is verified with 001_AsyncGrayFIFO commit `2bac4392cb94` (its RTL equals that of the earlier pin `68f6a485c0f8`), pinned by the `// DEPENDENCY` line of `rtl/filelist.f` (BUG-037). The FIFO's `o_rd_blk` output is left open because the FIFO software reset is tied off. A different FIFO commit is not supported until `TC_AFIFO_CONTRACT` and the full bug regression pass on it; `TC_AFIFO_PIN` fails while the checked-out commit differs from the pin. FIFO payload is not reset; reset clears validity/pointers and discards in-flight transfers. AXI XIP response ordering follows the single outstanding burst and AXI R-channel backpressure rules in DEC-002.

With `PARA_ASIL_TARGET` 1 or 2 the entries of MEM-001, MEM-002 and MEM-005 are 8 bits wider for their code (SM-04). The target FIFOs have no code.

## 11. Register and programming model


The workbook is the authority for addresses, access types, reset values and encodings. Sections 6.5 and 9 give the behavior behind the interrupt causes and the transfer length.

### 11.1 CSR specification source


| Item | Specification |
|---|---|
| CSR workbook file | [`qspi_CSR_Specification_RTL.xlsx`](qspi_CSR_Specification_RTL.xlsx) beside this specification |
| Sheet used for this IP | `CSR` |
| Workbook revision / date | Updated 2026-12-29 for version 0.21 (seven safety registers at `0x44` to `0x5C` added; the description of `sclk_wait` names the watchdog). Before that 2026-12-27 for version 0.20 (`qspi_io_cfg`, `qspi_fifo_thr`, `qspi_fifo_lvl` and `qspi_dma` added; `no_opcode`, `duplex`, `tx_lvl` and `rx_lvl` added; `ver_minor` 1). Before that 2026-12-23 (`qspi_id` added, `qspi_sts.busy` defined, descriptions of `qspi_len.byte_count` and the interrupt causes updated); `qspi_ctrl` lane-format bits are reserved, indirect and XIP formats are transaction-specific, and `fl_err` follows the flash-agnostic behavior |
| CSR generator | APB-CSR-Generator v3.3 local source tree based on commit `6a39186` (committed later as `2d651c0`, which reproduces the output); output is in `rtl/csr/`, manifest in `spec/csr/CSR_GENERATED.md`. Regenerated on 2026-12-28 from the version 0.20 workbook: 19 registers, 95 ports. The version 0.21 workbook gives 26 registers and 162 ports and is generated into `rtl/csr/` together with the safety RTL |
| CSR module name | `m_vlsit_csr_qspi` (generated CSR module) |
| Register prefix | `qspi`, selected by user |
| Asynchronous | `0`: generated CSR bank is synchronous to APB; bus-to-engine CDC is outside the generated CSR logic |
| APB clock and register clock | `i_clk_apb` clocks both APB4 and the generated CSR bank; the serial engine is a separate `i_clk_serial` domain |
| Source of `i_protect_en` and `i_slverr_en` | Constant tie-offs: `i_protect_en=0`, `i_slverr_en=1` |

Workbook requirements:

- Register names use the selected `qspi_` prefix and stay within the CSR-generator name limit. The workbook is authoritative for register/field definitions, reset values and access behavior.
- Generated CSRs are separate from custom FIFO data accesses because the generator does not implement FIFO enqueue/dequeue side effects.
- Custom APB byte offsets are TX FIFO push `0x1000`, RX FIFO pop `0x1004`, and target TX head `0x1008`; writes require all four PSTRB bits. The head write is allowed only in target role, with CS inactive and an empty head slot.
- FIFO byte order is little-endian: TX sends `[7:0]` first and RX stores the first byte in `[7:0]`; each byte's serial bit order follows the selected Standard SPI MSB/LSB setting.

### 11.2 Software sequences

Software uses the names from the CSR workbook. Startup loads the chosen flash profile before enabling XIP; indirect program/erase uses the FIFO windows and command controls; role changes follow section 5.5. Firmware enters/exits QPI through indirect commands before selecting 4-4-4 framing. Detailed command sequences depend on the selected flash part.

**New offsets in version 0.20.** The workbook defines the fields. Offsets `0x3C` and `0x40` stay free because 033_OSPI_Controller uses them, and `0x44` to `0x5C` hold the safety registers (section 11.3).

| Offset | Register | Fields |
|---|---|---|
| `0x0060` | `qspi_io_cfg` | `sclk_wait` `[8]`, `rx_delay` `[3:0]` |
| `0x0064` | `qspi_fifo_thr` | `rx_thr` `[31:16]`, `tx_thr` `[15:0]` |
| `0x0068` | `qspi_fifo_lvl` | `rx_lvl` `[31:16]`, `tx_lvl` `[15:0]`, read-only |
| `0x006C` | `qspi_dma` | `rx_en` `[1]`, `tx_en` `[0]` |

**Full-duplex command with DMA.** For `N` words and a burst of `B` words, with `N` a multiple of `B`:

1. Wait for `busy = 0`; set the frame, clock divider and CS timing.
2. Write `tx_thr = PARA_FIFO_DEPTH - B`, `rx_thr = B` and `sclk_wait = 1`.
3. Program one DMA channel to write `N` words to `0x1000` and one to read `N` words from `0x1004`, `B` words per request.
4. Write `qspi_dma = 3`, then `byte_count` and `qspi_cmd` with `no_opcode`, `duplex` and `start`.
5. Wait for `done` and for the end of the RX channel, then write `qspi_dma = 0`.

With the 8-bit word length four bytes share one FIFO word, and `byte_count = 4 x N`.

**XIP settling time.** CTRL and the XIP profile reach the AXI and serial domains through mailboxes, and an AXI read does not wait for them. After the last reset release and after each write to `qspi_ctrl`, `qspi_clkdiv`, `qspi_cs_cfg` `qspi_io_cfg` or the XIP registers, software shall wait 12 `i_clk_apb` cycles plus 12 cycles of the slower of `i_clk_axi` and `i_clk_serial` before the next XIP read. An earlier read uses the previous profile, or returns SLVERR without a flash access when XIP is not yet enabled in both domains; such a read may be repeated. In simulation 8 cycles of each clock were always enough with a serial period of 0.6 to 8 times the APB period; the rest is margin for the synchronizers. Indirect commands need no wait (BUG-052).

**Start-up of a safety build** (`PARA_ASIL_TARGET` 1 or 2). The present sequences work unchanged. Software adds these steps after each reset and before the first safety-relevant transfer:

1. Read `qspi_safe_cap` and compare it with the expected build.
2. Set `qspi_wdt_axi` and `qspi_wdt_apb` for the real clock frequencies. The reset values do not fit every clock. Each limit shall be 5 ms at most and longer than the longest legal transfer. A command also counts the time in which it waits for an XIP burst or, with `sclk_wait = 1`, for its FIFO. An XIP read waits while an indirect command owns the serial engine, so the AXI limit shall also exceed the longest indirect command that can run at the same time as XIP reads. A transfer that reaches its limit puts the IP into fail-stop.
3. Test each checker that the build contains: write `0xA55C` to `qspi_err_key`, set one bit of `qspi_err_inj`, check that `refused` is 0, run one transfer that uses the checker, check that the matching bit of `qspi_alm` and the alarm pins are active, and clear the bit. A request with a wrong key, with more than one bit, for a checker that is not built, or while `qspi_sts.busy` is 1 is refused; a request while another one is pending is refused and cancels the pending one.
4. Check that `qspi_alm` reads 0 and that the alarm pins are 0/1.

An injected error changes only the compare input of its checker. The checkers whose real errors are recoverable then react as usual: for example, an injected `edc_xip` error ends its burst with SLVERR and an injected `crc_cmd` error refuses the command. An injected error never enters fail-stop. The request crosses into the clock of its checker: software waits at least 4 cycles of `i_clk_axi` and of `i_clk_serial` after the write before it starts the access that the checker shall find.

**Longest command.** Software splits long commands so that each one ends before the limit. The largest legal command, 65535 words of 32 bits on one lane, takes 7.0 ms even at 300 MHz SCLK and therefore never fits into 5 ms.

### 11.3 CSR connection to the design


| Workbook register.field group | Direction at the CSR | Design signal | Clock domain of the signal | Behavior notes |
|---|---|---|---|---|
| Controller/target configuration | CSR to engine | Role, CPOL/CPHA, word frame, bit order, divider and selected CS | APB to controller/target engines by role-selected CDC | Snapshot at operation acceptance; CSR writes while busy apply only to later operations; target/controller clock selection changes only while idle |
| XIP profile configuration | CSR to XIP adapter/engine | Enable, opcode, address-byte count, XIP format, dummy cycles and optional mode value | APB to AXI/controller domains by CDC | `qspi_xip_cfg.format` configures the XIP read profile; firmware configures before enabling XIP |
| Indirect command configuration | CSR to indirect sequencer | Opcode, indirect format, address-byte count, dummy cycles, direction, start, address and byte count | APB to controller/target engines by role-selected CDC | `qspi_cmd.format` selects the lane profile per indirect command; command executes only when controller role owns the engine |
| Status and interrupt state | Engine to CSR / CSR to interrupt output | Busy, FIFO state, completion/error causes, enable and W1C clear state | Engine/target to APB by CDC | Section 6.5 lists the sources of every cause; no cause reports flash-internal status. `tx_empty`/`rx_full` come from the APB-side FIFO pointers and reflect an APB push or pop at once; `busy` is registered at its source before it crosses (BUG-022) |
| FIFO data window | APB to TX FIFO; RX FIFO to APB | TX push `0x1000`; RX pop `0x1004`; target TX head `0x1008` | APB/serial crossings use dual-clock FIFO; target head payload is held stable until acknowledged | Custom APB logic, not generated CSR; 32-bit little-endian words |
| Input and flow configuration (`qspi_io_cfg`) | CSR to engine | RX sample delay, SCLK wait enable | APB to controller engine with the command and the XIP profile | Snapshot at acceptance, as every other command setting |
| FIFO threshold, level and DMA enable | CSR to level and DMA logic; level to CSR | Thresholds, levels, level conditions, DMA requests | `i_clk_apb` | Not part of the command snapshot: a write acts at once |
| Safety status and control (`PARA_ASIL_TARGET` 1 or 2) | Checkers to CSR; CSR to watchdogs and injection | Alarm bits, fail-stop, injection key and select, two time limits | `i_clk_apb`; the AXI limit crosses with the XIP profile | Section 18.2; a hardware set in the same cycle as a W1C write wins |


**Identification register.** `qspi_id` at offset `0x0038` is read-only and reads `0x51530101`: `ip_id` `[31:16]` = `0x5153` (ASCII "QS"), `ver_major` `[15:8]` = 1, `ver_minor` `[7:0]` = 1. `ver_minor` 0 marks an IP without the functions of version 0.20. The major version changes when existing software may stop working, the minor version for a compatible update. The values are constants of `m_qspi.sv`; writes are ignored. The register is not at offset `0x0000`, because `qspi_ctrl` is there and moving it would break existing software (BUG-044).

**Safety registers.** They exist only with `PARA_ASIL_TARGET` 1 or 2. With value 0 the addresses `0x44` to `0x5C` are unmapped: they read 0 and ignore writes, so software reads `qspi_safe_cap` to detect the build. An access to them shall then have no effect on any other register, in particular not on `0x60` to `0x6C`. `qspi_id` is the same for all values.

| Offset | Register | Fields | Use |
|---|---|---|---|
| `0x0044` | `qspi_safe_cap` | `mechanisms` `[27:16]`, `asil_target` `[1:0]` | One bit for each mechanism, and the target; reads `0x065F0001` for value 1 and `0x0FEF0002` for value 2 |
| `0x0048` | `qspi_alm` | `fail_stop` `[31]`, `pad` `[17]`, `capture` `[16]`, `bus_apb` `[15]`, `bus_axi` `[14]`, `csr` `[13]`, `wdt_apb` `[12]`, `wdt_axi` `[11]`, `dcls_apb` `[10]`, `dcls_axi` `[9]`, `dcls_ser` `[8]`, `crc_rsp` `[7]`, `crc_ctrl` `[6]`, `crc_cfg` `[5]`, `crc_req` `[4]`, `crc_cmd` `[3]`, `edc_xip` `[2]`, `edc_rx` `[1]`, `edc_tx` `[0]` | One sticky bit for each checker, write one to clear. While the error is still present the bit is set again. `fail_stop` is read-only and ends only with a reset |
| `0x004C` | `qspi_err_key` | `key` `[15:0]` | Key `0xA55C`; hardware clears it after each injection request |
| `0x0050` | `qspi_err_inj` | `sel` `[17:0]` | One bit for each checker, in the bit order of `qspi_alm`; hardware clears it |
| `0x0054` | `qspi_err_inj_sts` | `refused` `[1]`, `armed` `[0]` | `armed`: the checker has not reported yet; `refused`: the last request was not accepted |
| `0x0058` | `qspi_wdt_axi` | `limit` `[23:0]` | Limit of one XIP burst in `i_clk_axi` cycles; reset value 1 000 000, which is 5 ms at 200 MHz and 1.67 ms at 600 MHz |
| `0x005C` | `qspi_wdt_apb` | `limit` `[23:0]` | Limit of one indirect command in `i_clk_apb` cycles; reset value 500 000, which is 5 ms at 100 MHz and 0.83 ms at 600 MHz |

`qspi_alm` raises no interrupt cause. The SoC uses the alarm pins, or software reads the register.

**Status register.** No bit of `qspi_sts` is stored or needs clearing; each one shows a current state, and `err_code` follows the sticky causes in `qspi_irq_raw`:

| Bit | Reads 1 when |
|---|---|
| `busy` | At least one source is active: an indirect command is pending or running (from the `start` write until its result is back in APB); the serial engine or its arbiter is active; an XIP read burst is open, including while only RREADY holds it; or the IP is in target role and the target chip select is active. In controller role the target chip select does not count. |
| `tx_full`, `tx_empty` | State of the TX FIFO of the selected role, seen from the APB side |
| `rx_full`, `rx_empty` | State of the RX FIFO of the selected role; `rx_empty` is seen from the APB side |
| `err_code` | Highest-priority pending raw error: 1 = `fl_err`, 2 = `tx_err`, 3 = `rx_err`, 0 = none |

Sources in other clock domains reach APB through synchronizers, so `busy` follows an event there a few `i_clk_apb` cycles later. Section 5.5 gives the role-change rule that uses `busy`.

### 11.4 APB access behavior of the CSR


| Case | Behavior |
|---|---|
| Normal CSR read or write | Generated CSR baseline, synchronous to `i_clk_apb`; PREADY/PSLVERR behavior follows the generated workbook configuration |
| Write with PSTRB not all ones | Return PSLVERR; do not update CSR or enqueue FIFO data |
| Address not word aligned | Return PSLVERR |
| Aligned unmapped CSR offset in `0x0000–0x0FFF` | Read returns zero; write is ignored |
| Address outside CSR `0x0000–0x0FFF` and data/head windows `0x1000`/`0x1004`/`0x1008` | Return PSLVERR |
| `PPROT` attributes | Ignored; `i_protect_en=0` |
| FIFO TX push / RX pop | TX write enqueues one 32-bit word if not full; RX read dequeues one word if not empty; full/empty returns PSLVERR and does not move pointers |
| Transfer with a wrong bus code, `PARA_ASIL_TARGET = 2` | Return PSLVERR; no register, FIFO or command changes |
| Wait states of `PARA_ASIL_TARGET = 2` | One more than in the other builds for every transfer (section 6.7) |
| Reset | CSR reset values follow the workbook; local state/FIFO pointers clear and in-flight work is discarded; SoC resets requesters with the IP |

## 12. Error handling and recovery

| Error ID | Detection condition | Observable response/status | Interrupt | Clear/recovery | Reset behavior |
|---|---|---|---|---|---|
| ERR-001 | Unsupported or malformed APB CSR access | PSLVERR for a misaligned, partial-strobe or out-of-aperture access; an aligned unmapped CSR offset reads 0 and ignores writes (section 11.4) | None | Software corrects the address or access; there is no sticky cause to clear | CSR state resets per workbook; FIFO contents invalid |
| ERR-002 | AXI write access to the read-only XIP region | Complete with BRESP=SLVERR and no flash-side effect | None | No flash operation is launched | An unfinished write is dropped (section 7.3) |
| ERR-003 | FIXED/WRAP burst, burst crossing 4 KiB, size greater than 4 bytes, misaligned ARADDR, disabled XIP, target role selected, target CS active, or any byte of the burst outside `[PARA_XIP_BASE_ADDR, PARA_XIP_BASE_ADDR + PARA_XIP_SIZE_BYTES)` | Reject the whole burst: RRESP=SLVERR on every beat, no flash command | No dedicated interrupt cause; `fl_err` is reserved for locally detected command/configuration errors | Software/interconnect corrects the address/profile; the IP does not retry | Reset clears pending AXI state and discards in-flight work |
| ERR-004 | TX FIFO underflow or RX FIFO overflow during a controller operation; target RX FIFO full at a completed word; target TX underflow or partial RX word; invalid FIFO-window access | Controller stops at the next shift edge after the word boundary (underflow) or after the word that cannot be stored (overflow), applies CS hold, deasserts CS and aborts without `done`; sticky `tx_err`/`rx_err` reports loss and `fl_err` is not set. XIP never overflows: the response queue stalls SCLK. An indirect command with `sclk_wait = 1` waits in the same way and sets neither `tx_err` nor `rx_err`. Target drops newest complete word when full, sets sticky `rx_err`, and continues until CS deassertion; target TX underflow transmits ones; partial final RX word is discarded with sticky `rx_err`. APB full/empty accesses return PSLVERR without pointer movement. | Sticky TX/RX error events; level interrupt follows `qspi_irq_en` | Software checks status, refills/drains FIFO, clears raw event with W1C, then restarts or handles target-frame loss | Reset clears FIFO pointers and sticky causes; contents are invalid |
| ERR-005 | External flash reports busy, rejects an opcode, or fails a program/erase operation | Not detected or interpreted by this flash-agnostic IP; indirect `done` only reports completion of the serial command/data phase | No IP interrupt is generated for flash-internal status | Firmware reads the device status with an indirect command and applies device-specific timeout/retry/recovery policy | Flash state and recovery are firmware/device responsibilities |
| ERR-006 | `start` written while busy, invalid/reserved mode/format or an illegal data-only or full-duplex setting (REQ-MODE-013, REQ-MODE-014) at command acceptance, a command flushed because the controller was disabled or switched to target role, or a `role` write while busy or target CS active | Busy operation continues using its configuration snapshot. CSR writes stage values for later commands. Busy `start` is ignored and hardware-cleared; invalid operation is rejected before CS/SCLK: the command is consumed, no CS, SCLK or IO activity occurs and no `done` is raised. A flushed command ends without CS activity and without `done`; a vetoed role write keeps the role. All set sticky `fl_err`; APB write completes without PSLVERR. | `fl_err` contributes to `o_int_qspi` when enabled | Software waits for idle, selects a legal configuration, then starts again; clear `fl_err` by W1C | Reset clears local busy/config snapshot state; external flash mode is unchanged. Example B1: accept mode 0/8-bit, write mode 3/16-bit and `start` while busy; active frame remains mode 0/8-bit, rejected start is cleared and `fl_err=1`; next command uses mode 3/16-bit. |
| ERR-007 | Wrong word of a FIFO, `PARA_ASIL_TARGET` 1 or 2 | XIP: SLVERR for this beat and the rest of the burst; the next burst is not affected. RX window: the word is removed and the read ends with PSLVERR. TX: the word is not sent and the command ends with `tx_err` and without `done`, also with `sclk_wait = 1` | Alarm bit `edc_xip`, `edc_rx` or `edc_tx`; `tx_err` | XIP: read again. RX: discard the transfer. TX: the damaged word stays at the head of the FIFO, so every later write command fails too: reset the IP | As ERR-004 |
| ERR-008 | Wrong code of a command, XIP request, configuration copy, control bundle or completion | Command or request refused before CS falls, with `fl_err` or SLVERR. While a configuration copy is wrong, XIP reads (AXI copy) or all commands (serial copy) are refused. An XIP request that was already on its way when the AXI copy became wrong is sent with a wrong code, so it is refused too and `crc_req` can be set together with `crc_cfg`. A damaged completion ends the command with `fl_err` and without `done` | Alarm bit `crc_cmd`, `crc_req`, `crc_cfg`, `crc_ctrl` or `crc_rsp`; `fl_err` | Clear the alarm and start again. A damaged configuration copy repairs itself at the next refresh, within 32768 `i_clk_apb` cycles | As ERR-004 |
| ERR-009 | The two samples of the serial inputs differ | XIP: SLVERR for the rest of the burst. Indirect read or full duplex: `rx_err` | Alarm bit `capture`; `rx_err` | Discard the data and read again | As ERR-004 |
| ERR-010 | Wrong code on an AXI read address or an APB transfer, or a wrong held APB address, `PARA_ASIL_TARGET = 2` | Wrong code: SLVERR on every beat, or PSLVERR; nothing changes. Wrong held address, or a bus that changes after the SETUP cycle: the transfer ends, but it may have used the wrong register; when a register write is affected, `csr` is set as well and the IP is in fail-stop (ERR-011) | Alarm bit `bus_axi` or `bus_apb` | Clear the alarm. After a wrong code repeat the access. The alarm bit does not tell the two APB cases apart, so without PSLVERR check the configuration or reset the IP | — |
| ERR-011 | Lockstep difference, register guard, pad monitor or watchdog | **Fail-stop** (section 18.2): chip selects HIGH, all output enables 0, DMA requests 0. An open XIP burst ends with SLVERR and every later one gets SLVERR; a running command ends with `fl_err` and new ones are refused with `fl_err`. APB registers stay accessible; `busy` reads 0 | Alarm bit `dcls_ser`, `dcls_axi`, `dcls_apb`, `csr`, `pad`, `wdt_axi` or `wdt_apb`; `fail_stop` | Read `qspi_alm`, then reset the IP with all resets together (RST-ALL). Clearing the alarm bit does not leave fail-stop. The flash may have received part of a command: check or reset it | Leaves fail-stop |

**A wait without end.** With `sclk_wait = 1` a command whose FIFO is never served keeps `busy = 1` and CS LOW. Software ends it by writing the missing TX words or reading the RX FIFO; `en = 0` does not stop a started command (section 5.5). A driver that uses the function needs its own time limit. With `PARA_ASIL_TARGET` 1 or 2 the APB watchdog ends the wait, but with fail-stop: the IP cannot tell a hardware fault from a FIFO that is served too late.

## 13. Performance, power, and area


| Metric ID | Metric | Target / limit | Conditions | Measurement method | Hard / goal |
|---|---|---|---|---|---|
| PPA-001 | Maximum AXI/APB/core frequency and maximum generated SCLK | 600 MHz for `i_clk_apb`, `i_clk_axi` and `i_clk_serial`; SCLK `f_serial / 2` = 300 MHz at divisor 0 (IP side) | FreePDK45 `gscl45nm.lib` (1.1 V), pre-layout | `syn/run_syn.sh`, `TC_TIMING_600`; sign-off STA with `constraints/m_qspi.sdc` by the integrator | Estimate: met with at most 15 cells per path; flash profile limits SCLK (DEC-005) |
| PPA-002 | Standard-cell area | No limit set (DEC-005) | FreePDK45, cells only, no utilization; FIFO storage in flops | `syn/run_syn.sh` | Estimate: default 82 240 µm², XIP window on 111 527 µm², largest configuration 277 477 µm² |
| PPA-003 | Dynamic and leakage power | No limit set (DEC-005) | Leakage: FreePDK45 `gscl45nm.lib` (1.1 V). Dynamic: needs a workload and a target library | Sum of Liberty leakage values; dynamic power by the integrator with a documented activity file | Leakage estimate: default 0.44 mW, XIP window on 0.63 mW, largest configuration 1.41 mW. Dynamic power not estimated |
| PERF-001 | XIP first-beat latency and sustained read bandwidth | No target set (DEC-005) | Table below | RTL simulation; no wire, pad or flash delay | Measured: 1-4-4 at 300 MHz SCLK, 16-beat bursts: 135 ns to the first beat, 119 MB/s |


The timing and area numbers in this section are from the RTL of 2026-12-29, with all functions of version 0.20 (`syn/SYN_REPORT_2026-12-29.md`). The numbers of the present RTL for all three values of `PARA_ASIL_TARGET` are in `syn/SYN_REPORT_2026-12-31.md`. The leakage values are from 2026-12-23 and were not calculated again.

**Cost of the safety mechanisms.** All limits of this section, 600 MHz and 15 cells included, also apply to `PARA_ASIL_TARGET` 1 and 2. All limits are met by `PARA_ASIL_TARGET` 0, 1 and 2 in the default, XIP and largest configurations. Measured additional area against value 0: 82 %, 79 % and 44 % for value 1, and 111 %, 101 % and 53 % for value 2 (`syn/SYN_REPORT_2026-12-31.md`). This is more than the safety analysis assumed, 64 % and 82 %, so the real sizes have to go into the analysis. Paths of 15 cells exist with values 1 and 2, so the number of cells has no margin there. Extra time by design, not yet measured: 2 to 3 `i_clk_serial` cycles before each command for its check; one read-clock cycle after each word of the controller TX FIFO and of the XIP response FIFO; and with value 2 one wait state per APB transfer (this one is measured, `TC_TOP_APB_RST`) and one `i_clk_apb` cycle before a word of the controller RX FIFO becomes visible.

**Frequency and logic depth.** `i_clk_apb`, `i_clk_axi` and `i_clk_serial` shall run at up to 600 MHz (1667 ps), and no register-to-register, input or output path shall have more than 15 cells, buffers and inverters included. The external target SCLK has only the depth limit. `syn/run_syn.sh` maps the IP to the FreePDK45 library and checks both limits in the default, XIP and largest configuration; `TC_TIMING_600` runs it. The check is a pre-layout estimate without wire load, clock tree or process corners, so the final process still needs its own timing sign-off. At divisor 0 the controller SCLK is 300 MHz; the usable SCLK also depends on the flash and board delays and on `rx_delay` (section 6.6).

| Configuration | Before (worst delay / cells / endpoints over a limit) | After (worst delay / cells) |
|---|---|---|
| Default | 2237 ps / 26 / 59 | 1068 ps / 13 |
| XIP window on | 2120 ps / 29 / 68 | 1155 ps / 13 |
| Largest | 2782 ps / 40 / 200 | 1305 ps / 14 |

Latency from these fixes: a controller command starts at most two `i_clk_serial` cycles later, an AXI read burst is accepted or rejected three `i_clk_axi` cycles later, a target frame configuration write takes effect one `i_clk_apb` cycle later, and an APB FIFO access acts one `i_clk_apb` cycle after it completes, without a wait state.

**XIP latency and bandwidth.** Measured 2026-12-23 in RTL simulation with all three clocks at 600 MHz and unrelated phases, 32-bit AXI data, RREADY high, three address bytes, 8 dummy cycles, and CS setup, hold and high fields 0. Latency runs from ARVALID to the first R beat. Bandwidth is for back-to-back bursts; 1 MB is 10^6 bytes.

| Format | SCLK | Burst | SCLK cycles | First beat | Last beat | Bandwidth |
|---|---|---|---|---|---|---|
| 1-1-1 | 300 MHz | 4 bytes | 72 | 275 ns | 275 ns | 14 MB/s |
| 1-1-1 | 300 MHz | 64 bytes | 552 | 275 ns | 1877 ns | 34 MB/s |
| 1-1-4 | 300 MHz | 64 bytes | 168 | 195 ns | 595 ns | 107 MB/s |
| 1-4-4 | 300 MHz | 4 bytes | 30 | 135 ns | 135 ns | 29 MB/s |
| 1-4-4 | 300 MHz | 64 bytes | 150 | 135 ns | 535 ns | 119 MB/s |
| 4-4-4 | 300 MHz | 64 bytes | 144 | 115 ns | 515 ns | 124 MB/s |
| 1-4-4 | 150 MHz | 64 bytes | 150 | 234 ns | 1034 ns | 62 MB/s |
| 1-4-4 | 100 MHz | 64 bytes | 150 | 332 ns | 1533 ns | 42 MB/s |
| 1-4-4 | 75 MHz | 64 bytes | 150 | 430 ns | 2032 ns | 32 MB/s |

For other settings, count the SCLK cycles of the opcode, address, mode, dummy and data phases. The first beat needs the cycles up to the fourth data byte plus about 35 ns (21 cycles at 600 MHz) for clock crossings, checks and CS setup. Consecutive bursts add about 37 ns each. Real flash parts need a longer CS high time, which adds directly to each burst (section 6.6).

Every burst repeats opcode, address and dummy cycles, so short bursts are slow: a 4-byte read in 1-4-4 uses 8 of 30 SCLK cycles for data. Prefetch or continuous read would reduce this and are not implemented (section 1.4). In target role the rate is the external SCLK rate, one bit per cycle; program and erase time is set by the flash.

## 14. RTL implementation contract

### 14.1 Required coding baseline

The VLSIT RTL Design Rules v2 (REF-003) is the mandatory RTL coding authority. Specifications and RTL deliverables shall comply with it; do not add project-local RTL exceptions.

At minimum: use one synthesizable module per .sv file with matching module/filename; keep each top a structural wrapper containing the interface, parameters, interconnect declarations, and named submodule instances only; use ANSI ports with input wire and output logic; end every active-low non-reset signal name in _n; use unsigned four-state logic vectors; and keep SVA/testbench/UVM code outside synthesis RTL. Use always_comb or continuous assignments for combinational logic, with defaults and explicit case defaults, and always_ff for state with one clock per process and separate next-state logic.

Declare overridable parameters as `parameter logic [31:0] PARA_PARAMETER_NAME` and derived values as `localparam logic [31:0] LPARA_DERIVED_NAME` after the overridable parameters, following REF-003. Use dedicated reset-synchronizer and CDC modules; reset release is synchronous to each receiving domain. Test reset override/mux logic belongs in a wrapper/reset controller, not a functional leaf. CDC source values are registered with no combinational logic before the first synchronizer stage or between stages.

Use statically bounded, zero-based generate loops and declare genvar in the generate-for header. Use named port and parameter connections. Prefer clock enables; any ICG must use an approved dedicated module with a scan test-enable. Do not use signed/two-state hardware types, packages/imports, interfaces, RTL macros, initial blocks, simulation delays, casex, plain always, inferred latches, multiple drivers, positional/wildcard connections, or unsupported constructs. The IP uses no latch, neither inferred nor instantiated (BUG-036, checked by `TC_NO_LATCH`): target clock selection and framing are held in APB flops, and the TX-head state in flops clocked by the CS-active edge. Each RTL file header shall identify the project, human RTL owner, AI flow, design page, date, and description. Indent with spaces only, do not use the default_nettype directive (lint/elaboration checking finds undeclared identifiers), comment each logic section, and keep RTL comment lines at or below 100 characters. REF-003 is the detailed authority.
### 14.2 RTL hierarchy

Module and instance names are those of the RTL. Cells of `000_Common` (synchronizers, clock multiplexers, ties) are listed only where they define the structure.

| Module | Responsibility | Parent / instance | Clock/reset domains |
|---|---|---|---|
| `m_qspi` | Top: connections and instances only | Top | All |
| `m_qspi_cfg_send` | Sends the AXI and serial configuration through their mailboxes when it changes; holds a command until the newest CTRL value has arrived | `m_qspi/u_cfg_send` | `i_clk_apb` |
| `m_qspi_fifo_route` | Role selection of FIFO status, read data and registered push and pop strobes | `m_qspi/u_fifo_route` | `i_clk_apb` |
| `m_qspi_sts_irq` | Busy, role lock, error code, sticky interrupt causes and the interrupt output | `m_qspi/u_sts_irq` | `i_clk_apb` |
| `m_qspi_fifo_level` | FIFO word counts and level conditions of the selected role | `m_qspi/u_fifo_level` | `i_clk_apb` |
| `m_qspi_dma_req` | DMA request/acknowledge handshake, one per direction | `m_qspi/u_dma_tx_req`, `u_dma_rx_req` | `i_clk_apb` |
| `m_qspi_tgt_cfg` | Target enable and word-length decode; target settings held while a frame can run | `m_qspi/u_tgt_cfg` | `i_clk_apb`; APB reset and target reset |
| `m_qspi_serial_core` | Serial domain of the controller role: the five blocks below it and the decode of the command fields. One clock, no synchronizer, no FIFO and no pad sampler | `m_qspi/u_serial_core` | `i_clk_serial` |
| `m_qspi_rx_sampler` | Shift register that collects the received bits; the only flops of the controller role that sample the IO pads | `m_qspi/u_rx_sampler` | `i_clk_serial` |
| `m_qspi_eng_route` | Returns engine results to the command owner, XIP or indirect; registered controller busy | `m_qspi_serial_core/u_eng_route` | `i_clk_serial` |
| `m_qspi_reset_sync` | Reset-release synchronization per domain, scan reset multiplexers | `m_qspi/u_rst_sync` | APB, AXI, serial; the target copy releases through APB |
| `m_qspi_apb_decode` | APB address decode, response mux, role-routed FIFO windows, role-change veto | `m_qspi/u_apb_decode` | `i_clk_apb` |
| `m_vlsit_csr_qspi` | Generated CSR register set | `m_qspi/u_csr_qspi` | `i_clk_apb` |
| `m_qspi_indirect` | Indirect command snapshot, start check and completion | `m_qspi/u_indirect` | `i_clk_apb` |
| `m_qspi_indirect_rsp` | Holds the result of an indirect command for the response mailbox | `m_qspi_serial_core/u_indirect_rsp` | `i_clk_serial` |
| `m_qspi_axi_xip` | AXI4 XIP subordinate: burst check, request, error responses, write rejection | `m_qspi/u_axi_xip` | `i_clk_axi` |
| `m_qspi_xip_rsp_pack` | Packs response bytes into AXI beats | `m_qspi/u_xip_rsp_pack` | `i_clk_axi` |
| `m_qspi_cdc` | Indirect command and response mailboxes, XIP request mailbox, XIP response FIFO | `m_qspi/u_cdc` | APB, AXI, serial |
| `m_qspi_xip_serial` | Serial side of one XIP burst: command, byte count, SCLK stall, error marker | `m_qspi_serial_core/u_xip_serial` | `i_clk_serial` |
| `m_qspi_arbiter` | Round-robin between XIP and indirect requests, flush of requests that cannot run | `m_qspi_serial_core/u_arb` | `i_clk_serial` |
| `m_qspi_controller_engine` | Standard/Dual/Quad/QPI controller timing, shifting and framing; ends every phase and wait on the abort level | `m_qspi_serial_core/u_controller_engine` | `i_clk_serial` |
| `m_qspi_target_engine` | Standard SPI target RX sampling, TX shifting and frame events | `m_qspi/u_target_engine` | Target sample and shift clocks, `i_clk_apb` |
| `m_qspi_tgt_fifo_clock` | Target sample and shift clock selection, TX-head state at CS fall, scan clock multiplexers | `m_qspi/u_tgt_fifo_clk` | External SCLK, target CS |
| `m_qspi_target_tx_head` | One-word APB-written head for the first target word | `m_qspi/u_target_tx_head` | `i_clk_apb`, target sample clock |
| `m_qspi_pin_mux` | Controller or target drive of the shared IO pads | `m_qspi/u_pin_mux` | Combinational; select held in APB |
| `m_qspi_async_fifo` | Dual-clock FIFO: `m_vlsit_afifo_wr`, `m_vlsit_afifo_rd` and `m_vlsit_afifo_sync` of 001_AsyncGrayFIFO plus local storage | `m_qspi/u_ctrl_tx_fifo`, `u_ctrl_rx_fifo`, `u_tgt_tx_fifo`, `u_tgt_rx_fifo`; `m_qspi_cdc/u_xip_rsp_fifo` | Two per instance |
| `m_qspi_fifo_mem` | FIFO storage in flops with registered write and read selects | `m_qspi_async_fifo/u_mem` | Write clock and read clock |
| `m_qspi_mailbox` | One-entry request/acknowledge crossing for a data bundle | `m_qspi/u_cfg_mailbox_axi`, `u_ctrl_mailbox_serial`; `m_qspi_cdc/u_indirect_cmd_mailbox`, `u_indirect_rsp_mailbox`, `u_xip_req_mailbox` | Two per instance |
| `m_qspi_event_sync` | Pulse crossing for the three controller error events (`m_vlsit_event_sync`) | `m_qspi/u_ctrl_event_sync` | `i_clk_serial` to `i_clk_apb` |
| `m_qspi_sync_bus` | Two-flop synchronizers for independent level bits | `m_qspi/u_tgt_cs_sync_axi`, `u_tgt_cs_sync_apb`, `u_ctrl_sts_sync_apb`, `u_xip_sts_sync_apb`, `u_tgt_err_sync_apb` | Destination clock |

**Modules of the safety section** (`PARA_ASIL_TARGET` 1 or 2). `m_qspi_csr_map` and `m_qspi_pad_if` exist in every build; with value 0 `m_qspi_pad_if` is only wires.

| Module | Responsibility | Built with | Clock/reset domains |
|---|---|---|---|
| `m_qspi_crc` | CRC generator of all codes | 1, 2 | Combinational |
| `m_qspi_edc_seq` | Word code with sequence count, one side of a FIFO (SM-04) | 1, 2 | One per instance |
| `m_qspi_code_apb`, `m_qspi_code_axi`, `m_qspi_code_serial` | Codes of the crossing bundles, their check, refresh timer (SM-05) | 1, 2 | The domain in the name |
| `m_qspi_xip_guard` | Removes the rest of a burst after a wrong word, holds the next request, starts the AXI time limit (SM-04, SM-07) | 1, 2 | `i_clk_axi` |
| `m_qspi_dcls_cmp` | Input delay, output delay, compare and reset release of one lockstep region | 1, 2 | One per instance |
| `m_qspi_dcls_serial`, `m_qspi_dcls_axi` | Copies of the serial and AXI logic (SM-06, SM-10A) | 1, 2 | `i_clk_serial` only; `i_clk_axi` only |
| `m_qspi_dcls_apb` | Copy of the APB logic (SM-10B) | 2 | `i_clk_apb` only |
| `m_qspi_capture_dup` | Second sampler of the serial inputs with compare (SM-13) | 1, 2 | `i_clk_serial` |
| `m_qspi_csr_guard` | Parity or inverted copy of the writable registers (SM-08, SM-09) | 1, 2 | `i_clk_apb` |
| `m_qspi_watchdog` | Time limit of a burst or a command (SM-07) | 1, 2 | One per instance |
| `m_qspi_bus_code_axi`, `m_qspi_bus_code_apb` | Bus codes, compare of the held APB address (SM-11) | 2 | `i_clk_axi`; `i_clk_apb` |
| `m_qspi_pad_mon` | Compare of the pad signals with the engine flops (SM-14) | 2 | `i_clk_serial` |
| `m_qspi_fault` | Alarm latches, fail-stop and dual-rail output (SM-12) | 1, 2 | APB, AXI, serial |
| `m_qspi_csr_map` | Moves the addresses `0x44` to `0x5C` to an unmapped place in a build without mechanisms | 0, 1, 2 | Combinational |
| `m_qspi_pad_if` | Forces chip selects HIGH and output enables to 0 in fail-stop | 0, 1, 2 | Combinational |
| `m_qspi_err_inj` | Key, one-shot control and transfer of the error injection (SM-12) | 1, 2 | APB, AXI, serial |

`m_qspi_serial_core` holds exactly the logic of the serial lockstep region, and the serial half of the indirect command and the receive sampler are modules of their own. The abort level of `m_qspi_serial_core` is the fail-stop level of the serial domain; it is 0 with value 0.

`m_qspi` is a pure structural wrapper: every flop and gate is in a submodule.

### 14.3 Synthesis assumptions

| Item | Value / source |
|---|---|
| Top / source file list | Top module `m_qspi`; `rtl/filelist.f` is complete: it lists every shared cell and library module, so it elaborates alone (BUG-042, `TC_FILELIST`). |
| Frontend version and options | SystemVerilog IEEE 1800-2017. Synthesis shall define `VLSIT_SYNTHESIS`: the shared synchronizers then use library cells instead of their simulation model with delays and random metastability. Simulation leaves it undefined. |
| Parameters/configuration | AXI address/data/ID widths and maximum XIP burst are parameters with user-selected defaults; controller CS count is parameterized; legal values are checked at elaboration |
| Libraries/corners | No library-specific RTL constructs; SoC integration supplies target library, corners and RC. The reproducible estimate uses `syn/run_syn.sh` with FreePDK45 (`syn/SYN_REPORT_2026-12-29.md`). |
| Memory flow | All FIFO storage is flops in `m_qspi_fifo_mem`; no memory macro is used or inferred |
| Lint and rule check | Verilator on `rtl/filelist.f`: 0 errors and 4 warnings with `VLSIT_SYNTHESIS`: two in the generated register file, and two in the shared cell `m_vlsit_afifo_cell_sync`, whose bypass uses no clock and reset. The simulation view adds 17 warnings in the models of `000_Common`. VLSIT rule check (`vlsit_rtl_check.py`) of `rtl/*.sv` and `rtl/csr/*.sv`: 0 errors and 19 warnings, 16 in the generated register files and 3 for the fail-stop flags, which only a reset may clear (section 18.2); see `syn/SYN_REPORT_2026-12-31.md`. |

## 15. Verification specification

### 15.1 Scope and strategy

**Evidence today.** Tests of 2026-12-31 on the RTL of version 0.23: 205 runs with `PARA_ASIL_TARGET` 0 and 296 runs with value 1, all passed. With value 2, 304 of 306 runs passed in the first pass. The two failures came from the bench: after a pad fault TEST-030 restored an old pad value although the engine had changed it in the meantime, and TEST-025 flipped a settle counter while a full FIFO of two words hid it. The bench was corrected, the RTL was not changed, and TEST-025 and TEST-030 passed again in all configurations. No bin of the functional coverage is empty with any value. The 50 bug tests, including timing and scan, pass with all three values, and the check of the lockstep structure passes with values 1 and 2. The RTL with values 0 and 1 is proven equivalent to version 0.22. The `sclk_wait` runs of TEST-018 and TEST-019 are part of the TEST-020 program, which uses the same device models with random RX sample delays. The code coverage was measured on 2026-12-29 before the hierarchy was changed and the mechanisms were added, and not again since. Two suites run with Icarus Verilog; Verilator runs the simulation tests of both for code coverage.

- Specification tests: `verification/tests/run_req_tests.sh` runs TEST-001..TEST-020 of section 15.2 with the checkers and coverage of section 15.3 in five configurations, TEST-017 also with an XIP window of 4 GiB - 4 KiB and TEST-018 to TEST-020 also with a FIFO depth of 2. The run of 2026-12-28 passed all 200 runs. Earlier runs found BUG-048 (XIP mode bits, TEST-001) and BUG-049 (false `fl_err`, TEST-009), which are fixed. Verification found three errors in the new RX sample delay before its first commit: CS rose too early when the data phase was shorter than the delay; SCLK stopped one word too late with CPHA = 1, divisor 0 and a full queue of depth 2; and a command with a longer delay than the one directly before it stored a word of that command again. TEST-018 covers all three and they are fixed. The checkers found no violation in 51,110 AXI read beats, 2,278,705 APB transfers, 24,501 serial commands and 20,741 DMA requests. 1770 of 1770 coverage bins were hit. The log with date, seeds, tool version and commit is `verification/sim/req_2026-12-28_r4/summary.txt`.
- Bug tests: `verification/tests/run_bug_tests.sh` runs 50 testcases for the fixed defects, with structural checks for CDC cells, latches, scan control, SDC and timing. All 50 pass.
- Code coverage: `verification/tests/run_coverage.sh` runs the specification tests with two seed sets and the simulation testcases of the bug benches in Verilator. All 441 runs of 2026-12-29 passed. The result is in section 15.3.

Not done: formal proofs of properties (the comparison with the version 0.19 RTL at `rx_delay = 0` is in `syn/SYN_REPORT_2026-12-28.md` and its revisions 2 to 4), a run with a commercial simulator, code coverage with a commercial tool and gate-level simulation.

**Method.** The bench is written from this specification: APB4 and AXI4 drivers, a generic serial device for every format and word length, a NOR-flash model with 24-bit and 32-bit addresses and QPI, and an external controller for target role. Random stimulus uses a seed argument. The five configurations vary the bus widths, FIFO depth, chip selects, burst limit and XIP window, and the clock ratios, including all three clocks near 600 MHz with drifting phases. Emulation and silicon validation depend on the SoC project. Every random test shall log its seed and accept it as an argument; the log shall name the tool version and the commit.


### 15.2 Requirement-based test plan

| Test ID | Requirements | Scenario / stimulus | Expected result | Test type | Configuration |
|---|---|---|---|---|---|
| TEST-001 | REQ-IF-002, REQ-FUNC-001 | Read XIP image through AXI4, including RREADY stalls | Correct flash bytes, stable R payload while stalled, ordered response and correct RLAST | Directed + protocol assertions | XIP configurations |
| TEST-002 | REQ-IF-002, REQ-FUNC-001 | Unsupported XIP burst/size/address and target-role access | Selected AXI error response; no spurious flash transaction | Directed + assertions | XIP configurations |
| TEST-003 | REQ-IF-003, REQ-FUNC-002 | Program flash through APB command and TX data path | Selected flash model stores requested payload and completion/error status is correct | Directed | Controller configurations |
| TEST-004 | REQ-IF-003, REQ-FUNC-002 | Erase selected flash sector/block through APB path | Flash model reflects erase and busy/completion handling matches selected profile | Directed | Controller configurations |
| TEST-005 | REQ-MODE-001, REQ-MODE-006, REQ-MODE-007 | Standard SPI controller across modes 0–3, 4–32-bit limits and both bit orders | Serial edges, word framing and captured/transmitted bit order match configuration | Directed + constrained random | CFG-STD-CTRL |
| TEST-006 | REQ-MODE-002, REQ-MODE-006, REQ-MODE-007 | Standard SPI target with external controller BFM | Correct target sampling/driving for modes 0–3, word sizes and both bit orders | Directed + constrained random | CFG-STD-TGT |
| TEST-007 | REQ-MODE-003, REQ-MODE-004, REQ-MODE-005 | Exercise 1-1-2, 1-2-2, 1-1-4, 1-4-4 and QPI 4-4-4 | Lane count, phase changes and output enables match selected format | Directed with flash BFM | CFG-DUAL-CTRL, CFG-QUAD-CTRL, CFG-QPI-CTRL |
| TEST-008 | REQ-ARCH-001, REQ-ARCH-002, REQ-MODE-005 | Role change while idle and busy; attempt controller/target overlap | Separate clock-domain engines share pads; mutual exclusion and no illegal role change | Directed + structural review | All configurations |
| TEST-009 | REQ-IF-001 | APB4 CSR normal, malformed, partial-strobe and unmapped transactions | PREADY/PSLVERR and state updates match selected generator profile | Directed + APB assertions | All configurations |
| TEST-010 | REQ-IF-003 | TX/RX FIFO boundary, empty/full, simultaneous transfer and reset | No data duplication/loss; flags and errors follow approved FIFO policy | Directed + constrained random | Controller/target configurations |
| TEST-011 | REQ-ARCH-003 | Concurrent AXI XIP and APB indirect requests; target role selected | Requests serialize per approved policy; no controller transfer occurs in target role | Directed + constrained random | All configurations |
| TEST-012 | REQ-IF-004 | AXI write to read-only XIP window | Completed BRESP=SLVERR; flash pins show no program/erase side effect | Directed + AXI assertions | XIP configurations |
| TEST-013 | REQ-MODE-008 | Accept mode 0/8-bit; write mode 3/16-bit and another start while busy (WF-015) | Active operation remains mode 0/8-bit; busy start is cleared and sets sticky `fl_err`; next operation uses mode 3/16-bit | Directed | Controller/target |
| TEST-014 | REQ-MODE-009 | Fill target RX FIFO; receive 8-bit `0xA5` and more frame data before CS rises (WF-016) | `0xA5` is dropped, no FIFO write occurs, `rx_err` sets, and sampling continues until CS rises | Directed | CFG-STD-TGT |
| TEST-015 | REQ-IF-002, REQ-IF-005 | Issue 2-byte AXI XIP read at `ARADDR=0x6000_0101`, `ARSIZE=1` (WF-017) | RRESP=SLVERR, RLAST=1, no flash request and controller CS remains inactive | Directed + AXI assertions | XIP configurations |
| TEST-016 | REQ-MODE-011, REQ-MODE-010 | Exercise all CPOL/CPHA combinations; for mode 1, transfer 8 bits and deassert CS immediately after the eighth falling sample edge (WF-018) | Sample/shift selectors choose correct opposite edges; RX contains the final bit without a ninth edge; first MISO is valid before the first SCLK edge; target head is acknowledged only after a full word is sampled | Directed + generated-clock checks | CFG-STD-TGT |
| TEST-017 | REQ-IF-001, REQ-IF-002, REQ-IF-004, REQ-MODE-003, REQ-MODE-004, REQ-MODE-005 | Full value ranges: chip-select timing, dummy counts, addresses, opcodes and clock divisors with every bit set and cleared; reads longer than 32 KiB; bursts up to 256 beats; addresses above 4 GiB and at the end of the address space; unmapped APB addresses; AXI writes of any kind; a reset after traffic | Data and pin timing are correct for legal values; illegal bursts, writes and addresses get an error response without a flash command; registers return to their reset values | Random + directed | All configurations and an XIP window of 4 GiB - 4 KiB |
| TEST-018 | REQ-MODE-012, REQ-IF-008 | Flash model with an output delay that is independent of the IP; `rx_delay` 0–15; divisors 0, 1 and 3; all formats and SPI modes; indirect and XIP reads; RREADY stalls; RX FIFO full with and without `sclk_wait`; FIFO depth 2 | Data is correct inside the window of section 6.6 and wrong outside it; SCLK edges and transmit data do not move with `rx_delay`; CS rises after the last sample; no word is lost in a stall | Directed + constrained random | Controller and XIP configurations |
| TEST-019 | REQ-MODE-013, REQ-MODE-014, REQ-IF-008 | Independent full-duplex peripheral model; four modes; 4–32 bits; both bit orders; 1 word, many words and 65535 words; send only and receive only; empty TX and full RX FIFO with and without `sclk_wait`; every illegal setting | Both directions carry the right words from the first bit; CS stays LOW for the whole command; illegal commands set `fl_err` without CS or SCLK activity | Directed + constrained random | CFG-STD-CTRL |
| TEST-020 | REQ-IF-006, REQ-IF-007, REQ-IF-008 | DMA model with random latency; thresholds at their limits; both roles; FIFO depths 2 to 64; enables cleared and reset during a request; level injection; slow DMA with `sclk_wait` | Levels agree with a scoreboard after the settling time and err only to the safe side; every request gets one burst; no PSLVERR, lost or repeated word; interrupt follows the level | Directed + constrained random | All configurations |
| TEST-021 | REQ-SAFE-001 | Capability, reset values and access of `0x44` to `0x5C` and the alarm pins for each parameter value; with 0 write every pattern to these addresses; illegal parameter values | Values of section 11.3; with 0 the addresses are unmapped and no other register changes; an illegal value stops the elaboration | Directed | Each `PARA_ASIL_TARGET` |
| TEST-022 | REQ-SAFE-012 | TEST-001 to TEST-020 with values 1 and 2 | Same results as with value 0, and no alarm | Directed + constrained random | CFG-ASIL-B, CFG-ASIL-D |
| TEST-023 | REQ-SAFE-002, REQ-SAFE-010 | Bit flips, lost, repeated and swapped words forced in each of the three FIFOs | No wrong word is used as good data; reaction ERR-007 | Fault injection | CFG-ASIL-B, CFG-ASIL-D |
| TEST-024 | REQ-SAFE-003, REQ-SAFE-010 | Flips in each field of each mailbox payload and in the stored configuration copies, also in every AXI cycle around the acceptance of a burst | CS stays high for a refused command; reaction ERR-008; repair by the refresh | Fault injection | CFG-ASIL-B, CFG-ASIL-D |
| TEST-025 | REQ-SAFE-004, REQ-SAFE-010 | Each compared output bit forced once; state flops of main logic and copy flipped during a read, a write, a wait and, with value 2, a DMA transfer | Alarm of the region, fail-stop, pads released within the time of section 18.2 | Fault injection | CFG-ASIL-B, CFG-ASIL-D |
| TEST-026 | REQ-SAFE-005, REQ-SAFE-010 | Faults in one of the two samplers; sweep of `rx_delay` and flash output delay without a fault | Reaction ERR-009; no false alarm inside the window of section 6.6 | Fault injection | CFG-ASIL-B, CFG-ASIL-D |
| TEST-027 | REQ-SAFE-006, REQ-SAFE-010 | Stalled burst and stalled command; command that waits for an XIP burst; limits near the end of a transfer; limit 0; RREADY LOW for longer than the limit | End with an error at the limit, fail-stop; none before the limit and none for RREADY alone | Fault injection | CFG-ASIL-B, CFG-ASIL-D |
| TEST-028 | REQ-SAFE-007, REQ-SAFE-010 | Each writable register bit flipped once; with value 2 also two bits of one byte, which parity cannot see | Alarm `csr` and fail-stop | Fault injection | CFG-ASIL-B, CFG-ASIL-D |
| TEST-029 | REQ-SAFE-008, REQ-SAFE-010 | Wrong codes on AR, APB address and APB write data; held address changed in SETUP and ACCESS; read codes against an independent model | Reaction ERR-010; every read code is right; every APB transfer ends | Fault injection | CFG-ASIL-D (unused codes with CFG-ASIL-B) |
| TEST-030 | REQ-SAFE-009, REQ-SAFE-010 | Faults on SCLK, CS, data and output enables behind the pin multiplexer | Alarm `pad` and fail-stop | Fault injection | CFG-ASIL-D |
| TEST-031 | REQ-SAFE-010, REQ-SAFE-011 | Each checker by software injection; wrong key, two bits, checker that is not built, busy IP, second request | One alarm for each request, data unchanged, no fail-stop, dual-rail output | Directed | CFG-ASIL-B, CFG-ASIL-D |
| TEST-032 | REQ-SAFE-006, REQ-SAFE-013 | Fail-stop while SCLK waits for a TX word, for RX FIFO room and for the XIP response queue, and in every phase of a command; CPHA 0 and 1; `rx_delay` 0 and 15; with a DMA request pending. Cause: watchdog, or a fault of another checker where no watchdog runs | No further SCLK edge with CS LOW; command ends with `fl_err`, burst with SLVERR, no `done`; engine idle; DMA requests 0; both lockstep copies equal | Directed + fault injection | CFG-ASIL-B, CFG-ASIL-D |


### 15.3 Assertions and coverage


| Property / coverage ID | Intent | Requirements | Checker / source set | Acceptance criterion |
|---|---|---|---|---|
| SVA-001 | AXI VALID and payload remain stable until READY; no response without an accepted request | REQ-IF-002 | `axi_checker` in `verification/env/qspi_checkers.sv` | No assertion failures across directed/random AXI tests |
| SVA-002 | Controller and target timing engines never drive shared IO pads simultaneously | REQ-ARCH-001, REQ-ARCH-002 | `pad_checker` in `verification/env/qspi_checkers.sv` | Mutual-exclusion assertion holds in all configurations |
| SVA-003 | SPI output lane enables match the selected phase width; unused lanes are not driven | REQ-MODE-003, REQ-MODE-004, REQ-MODE-005 | `pad_checker` in `verification/env/qspi_checkers.sv` | All legal phase/mode crosses covered; no illegal drive |
| SVA-004 | A DMA request stays HIGH until its acknowledge, the clearing of its enable or fail-stop, and is LOW for at least one cycle after it | REQ-IF-007 | `dma_checker` in `verification/env/qspi_checkers.sv` | No assertion failures in both roles |
| COV-001 | Cross role, lane format, CPOL/CPHA, word length and bit order | REQ-MODE-001 through REQ-MODE-007 | Counters in `verification/env/tb_qspi_env.svh` | Every legal configured cross covered or excluded with rationale |
| COV-002 | AXI backpressure, APB errors, FIFO full/empty and overlapping requests | REQ-IF-001 through REQ-IF-003, REQ-ARCH-003 | Counters in `verification/env/tb_qspi_env.svh` | Success/error and stall bins hit for each enabled interface |
| COV-003 | Line (with branches), expression, FSM and toggle coverage of the RTL files of this IP | All | Verilator, `verification/tests/run_coverage.sh` | Every type above 95 % in every module without the points of `verification/tests/cov_exclusions.txt` |

**Code coverage, 2026-12-29** (`verification/sim/cov_2026-12-29/coverage.txt`). A point is one place in the RTL; its count is summed over instances, configurations, benches and seeds. The shared cells of `000_Common` and `001_AsyncGrayFIFO` are not counted.

| Type | Nothing excluded | Without points that cannot change | Lowest module |
|---|---|---|---|
| Line, with branches | 663 of 665 (99.7 %) | 663 of 665 (99.7 %) | 98.8 % |
| Expression | 1,765 of 1,779 (99.2 %) | 1,765 of 1,777 (99.3 %) | 97.7 % |
| FSM states / transitions | 12 of 12 / 7 of 7 (100 %) | 12 of 12 / 7 of 7 (100 %) | 100 % |
| Toggle | 24,838 of 26,632 (93.3 %) | 24,783 of 24,878 (99.6 %) | 97.6 % |

The goal is met only with the exclusions; without them seven modules are below 95 % for toggle, the lowest being the register block (74.7 %) and the pin multiplexer (76.0 %), and `m_qspi_indirect` has exactly 95.0 % for expressions. The exclusion list names 1,754 toggle and 2 expression points with a reason each: reserved register bits, constants, tied inputs and bits that the parameter limits hold at 0. Nguyen Quan (user, in chat) approved the list on 2026-12-25 and, on 2026-12-26, the deletion of one entry that tests now reach and of 41 entries for XIP request bits that the RTL no longer has. On 2026-12-29 the same person approved the changes for version 0.20: entries for reserved bits of the new registers, narrowed, renamed and deleted entries where the RTL changed, and eight entries for the upper bits of the FIFO word counts. Those eight hold only for FIFO depths up to 64, the largest depth that is checked; a larger FIFO needs a new review of them. The report fails when a test changes an excluded point; for constants the step from the simulator's initial value at time 0 is allowed. The points still uncovered, such as default branches, XIP request length bits 7:4 and size bit 2, unused FIFO outputs and generator options that are off, stay counted and are listed in the report.

The SVA properties are clocked checks in plain SystemVerilog, because Icarus Verilog does not support concurrent assertions.

### 15.4 Formal, CDC, and RDC

| Analysis | Scope | Assumptions / constraints | Evaluation method |
|---|---|---|---|
| Formal | AXI/APB handshakes, response ordering, engine ownership and FIFO pointer safety | Protocol-compliant requesters; implementation assumptions tied to selected bus profile | Property proof with bounded/unbounded methods selected by the SoC verification flow |
| CDC / RDC | Every APB/AXI/serial/target clock crossing and every reset release path | Clock/reset relationships from sections 7.1 to 7.3; no unmodeled asynchronous crossing | CDC/RDC tool reports reviewed and waived only with documented structural evidence |

Status 2026-12-23: the CDC review `review/cdc_2026-12-23_r2/` lists every crossing found in the netlist and has two findings, both waived by the engineer: F-01 (status bits synchronised twice) and F-02, on the condition that the external controller keeps the CS-to-SCLK time of section 6.6. No commercial CDC tool was run. Formal proofs are not done.

Status 2026-12-24: the RDC review `review/rdc_2026-12-23/` lists 23 reset-domain crossings and has seven findings, all decided by the engineer. F-01 and F-02 are fixed in the RTL (BUG-051, BUG-052), F-04 and F-05 in the SDC. F-03 and F-06 are waived on the conditions of section 7.3. F-07 (FIFO storage without reset) needs no action. No commercial RDC tool was run, and recovery and removal need layout STA.

Status 2026-12-28: the delta review `review/cdc_rdc_2026-12-28/` covers the functions of version 0.20. CDC finding F-01 is closed by an RTL change: no signal enters two synchronizers of the same domain any more. F-02 stays waived on its condition. There is no new reset domain.

The functional safety analysis in `safety/` (version 0.4, 2026-12-29) describes the RTL of version 0.20. The ASIL B set of section 18.2 is in the RTL since version 0.22 and the ASIL D set since version 0.23. The scores are still estimates made before that RTL. CDC, RDC and the analysis have to be repeated for the present RTL.

## 16. DFT and testability

The IP provides the controls that make every flop testable; scan insertion, chain order, compression and ATPG belong to the SoC DFT flow. In functional use `i_scan_mode` is tied to 0 and the other two scan pins have no effect.

With `i_scan_mode = 1` (BUG-043):

- The target sample clock, shift clock and CS-active clock are `i_clk_scan`. The multiplexers sit after the edge selection, because the selector is itself a scan flop.
- The APB, AXI, serial and target domain resets and the target frame reset are `i_rst_n_scan`, so neither a synchronizer flop nor the chip-select pad can reset a flop.
- The input flops of the four reset synchronizers keep `i_rst_n_apb`, `i_rst_n_axi` and `i_rst_n_serial`, which are pins.
- The APB, AXI and serial domains keep their own clock pins.

`TC_SCAN_CONTROL` traces the clock and reset of every flop to a pin in scan mode, and shows that no scan pin reaches a clock or reset in functional mode. `TC_TOP_SCAN` checks the same in simulation.

| Topic | Requirement / decision |
|---|---|
| Scan architecture and scan eligibility | Multiplexed-D scan; every flop is eligible. The synchronizer library cells may be kept off the chains if the SoC flow requires it (DEC-007) |
| Scan/test clocks, controls, reset behavior | `i_scan_mode`, `i_clk_scan`, `i_rst_n_scan` as above; scan-enable is added by scan insertion |
| Test-mode entry/exit and safe state | Change `i_scan_mode` only with every reset asserted and the clocks stopped, and reset the IP after leaving scan mode. The serial outputs follow the flops during shift: the SoC pad multiplexer shall hold CS inactive and the IO output enables off if a flash is connected during test |
| MBIST, memory repair, LBIST | No memory macro, repair, or LBIST block is selected for the current RTL baseline; reassess if macros or a safety requirement is selected |
| Test access, wrappers, test points | None in the IP; the SoC DFT flow owns wrapper and access mechanism |
| Clock-gating test enable | Not applicable: the IP has no clock gate. If synthesis inserts clock gates, use the SoC cell with its test enable |
| ATPG constraints and exclusions | `i_scan_mode = 1`; hold the functional reset pins inactive during shift. The rest is in the SoC DFT constraints package (DEC-007) |
| DFT insertion architecture and generated test artifacts | Owned by the SoC DFT flow, with its versions and deliverables (DEC-007) |


## 17. Physical design and timing integration

### 17.1 Timing constraints and budgets


#### 17.1.1 Clock and analysis scenarios


| Clock ID | Port / source object | Primary/generated and master | Period, waveform, phase / ratio | Latency / uncertainty / transition | Clock group / mode | Constraint source |
|---|---|---|---|---|---|---|
| CLK-APB | `i_clk_apb` | Primary; external SoC source | Period 1.667 ns minimum (600 MHz, DEC-005); every flop uses the rising edge, so duty cycle only has to meet the cell pulse width | Source latency, uncertainty and transition supplied by SoC | Asynchronous group to AXI/serial/target clocks | SoC SDC plus IP integration constraints |
| CLK-AXI | `i_clk_axi` | Primary; external SoC source | Period 1.667 ns minimum (600 MHz, DEC-005); every flop uses the rising edge, so duty cycle only has to meet the cell pulse width | Source latency, uncertainty and transition supplied by SoC | Separate asynchronous clock group from serial engine | SoC SDC plus CDC constraints |
| CLK-SERIAL | `i_clk_serial` | Primary; external SoC source | Period 1.667 ns minimum (600 MHz, DEC-005); every flop uses the rising edge, so duty cycle only has to meet the cell pulse width | Source latency, uncertainty and transition supplied by SoC | Controller-engine clock; asynchronous to APB, AXI and target SCLK | SoC SDC plus CDC constraints |
| CLK-TARGET | `i_clk_spi_tgt` | Primary; external controller | `QSPI_TGT_PERIOD`, set by the integrator. Both edges are used, so the high and low times each count as half a period | From the external controller, pads and board | Asynchronous to APB, AXI and serial clocks; may stop between frames, so no reset release depends on it | `constraints/m_qspi.sdc` (`CLK_TGT`, `CLK_TGT_N`) |
| CLK-SCLK | `o_clk_spi_ctrl`, generated by serial divider | Generated from `i_clk_serial` | `2 × (divisor + 1)` × serial period, at least 3.333 ns; 50 % duty cycle | Output load and flash timing from the selected device | Inactive in target role; target role uses external SCLK | `constraints/m_qspi.sdc` (`CLK_SCLK`, divide by 2) and the flash datasheet |
| CLK-TGT-SAMPLE | `u_tgt_fifo_clk/u_dont_touch_sam_clk_mux/Z` | Generated from external SCLK (CPOL = CPHA) or from inverted SCLK | Same period as external SCLK | From CLK-TARGET | Rising and falling versions are logically exclusive; the selector changes only while the target is disabled | `CLK_TGT_SAMPLE_R`, `CLK_TGT_SAMPLE_F`: target RX state and RX FIFO write side |
| CLK-TGT-SHIFT | `u_tgt_fifo_clk/u_dont_touch_tgt_clk_mux/Z` | Generated from external SCLK (CPOL differs from CPHA) or from inverted SCLK | Same period as external SCLK | From CLK-TARGET | As CLK-TGT-SAMPLE; always the opposite phase | `CLK_TGT_SHIFT_R`, `CLK_TGT_SHIFT_F`: target TX state and TX FIFO read side |
| CLK-TGT-CS | `i_spi_cs_tgt_n` | Primary; the CS-active edge clocks two TX-head flops | Bounded by `QSPI_TGT_PERIOD`; one edge per frame | From the external controller and pads | No fixed phase to SCLK (EXC-003) | `CLK_TGT_CS` |

#### 17.1.2 Interface timing budgets


| Interface / port group | Direction | Reference clock | External min / max delay | Input transition / output load | IP timing budget | Mode / condition | Constraint source |
|---|---|---|---|---|---|---|---|
| APB4 pins | Input/output | `i_clk_apb` | SoC | SoC | Whole path at most 1667 ps and 15 cells inside the IP before external delays | All configurations | SoC SDC |
| AXI4 XIP pins | Input/output | `i_clk_axi` | SoC | SoC | As APB4 pins | XIP configurations | SoC SDC |
| SPI controller pins | Output/input | `CLK_SCLK` and the sampling edge | Flash setup, hold and output delay from its datasheet, plus board | SoC pads and board | SCLK, CS, data and output enables leave flops through output logic only. Read data must arrive inside the window of section 6.6 for the programmed `rx_delay`; with `rx_delay = 0` this is half an SCLK period | Controller configurations | Integrator, from the flash datasheet |
| SPI target pins | Input/output | External SCLK and CS | External controller and board | SoC pads and board | Input data is sampled half a period after the shift edge; IO1 changes after the shift edge, or after CS falls for the first bit | CFG-STD-TGT | SoC integration SDC |
| Scan pins | Input | `i_clk_scan` in scan mode | SoC DFT | SoC DFT | Static in functional mode | Scan mode | SoC DFT mode file |


#### 17.1.3 Timing exception inventory

All exceptions are in `constraints/m_qspi.sdc`. The clock sets are APB, AXI, SERIAL (with CLK_SCLK) and TARGET (every SCLK-based clock and CLK_TGT_CS).

| Exception ID | SDC command | From → to | Value | Technical rationale |
|---|---|---|---|---|
| EXC-001 | `set_max_delay -datapath_only` | Each clock set → each other set (12 pairs) | One destination period; half an SCLK period into TARGET | The crossings use synchronizers, mailboxes and gray pointers (section 7.2). The bound limits the skew of bundled data and gray bits, which a plain asynchronous clock group would not |
| EXC-002 | `set_false_path -hold` | The same 12 pairs | No hold check | The clocks have no phase relation |
| EXC-003 | `set_max_delay -datapath_only` | CLK_TGT_CS → sample and shift clocks | Half an SCLK period | The TX-head flops change at CS fall and are read from the first SCLK edge (CDC-005) |
| EXC-004 | `set_min_delay` | The same paths as EXC-003 | Minus half an SCLK period | At CS rising the frame flops are cleared while the target clocks sample them. The external controller keeps half an SCLK period (section 6.6), so the CS path may be faster than the SCLK tree by at most that time. The path uses the asynchronous clear arc, which the STA tool has to enable |
| EXC-005 | `set_false_path` | `i_spi_cs_tgt_n` → D pin of its synchronizer cells (`u_tgt_cs_sync_apb`, `u_tgt_cs_sync_axi`) | Not timed | Asynchronous input of a two-flop synchronizer (BUG-033) |
| EXC-006 | `set_clock_groups -logically_exclusive` | Rising versus falling version of CLK-TGT-SAMPLE, and of CLK-TGT-SHIFT | — | Only one multiplexer input is selected, and the selection is static while the target is enabled |
| EXC-007 | `set_false_path` | `i_rst_n_apb`, `i_rst_n_axi`, `i_rst_n_serial` → all | Not timed | The raw pins drive only the asynchronous pins of the reset synchronizers |
| EXC-008 | `set_false_path -through` | Target reset → TARGET clocks | Not timed | The release is on `i_clk_apb` while the target enable is 0, so no SCLK-clocked flop changes (BUG-051); the two CS-clocked flops settle before the first SCLK edge (CDC-005) |

`set_case_analysis 0` on `i_scan_mode` selects functional mode; it is a mode setting, not an exception. The block has no internal multicycle path; the flash inputs get one that follows `rx_delay` and the divisor (template in `constraints/m_qspi.sdc`). An integrator who adds an exception shall record its rationale and review it against the CDC/RDC analysis.

The block SDC is `constraints/m_qspi.sdc` (BUG-035). The integrator sets `QSPI_APB_PERIOD`, `QSPI_AXI_PERIOD`, `QSPI_SERIAL_PERIOD` and `QSPI_TGT_PERIOD` in ns before sourcing it; an unset variable falls back to a default with a warning, which is not valid for sign-off. Every inter-domain path is bounded with `set_max_delay -datapath_only` to one destination period (half an SCLK period into the target domain) and its hold check is removed; target CS is also a clock (`CLK_TGT_CS`) for the TX-head flops. Flash I/O delays depend on the datasheet and the SoC pads and stay with the integrator; the input constraint of the data pins shall use the `rx_delay` that firmware will program (section 6.6); the file contains a template as a comment. Review every exception against the CDC/RDC analysis. The file describes functional mode and sets `i_scan_mode` to 0; scan shift and capture need a mode file from the SoC DFT flow.

### 17.2 Physical assumptions

| Topic | Requirement / assumption |
|---|---|
| Hard/memory macros and views | None: FIFO storage is flops (section 14.3) |
| Floorplan, placement region, pin placement | SoC integration owns floorplan and pad placement (DEC-007) |
| Utilization/congestion target | Set by the SoC implementation (DEC-007) |
| Power intent, clock/reset trees | SoC owns UPF/CPF and CTS; IP reset/clock contract follows DEC-004/007 |
| High-fanout controls, physical-only cells | Implementer handles buffering and physical-only cells per SoC flow |
| ECO/spare cells | Set by the SoC implementation (DEC-007) |
| Extraction and timing-analysis corners | Set by the SoC implementation (DEC-007); only typical FreePDK45 has been checked |
| Delivery form: RTL/netlist/hardened layout | Synthesizable RTL IP; netlist/layout delivery is outside this IP specification scope |


### 17.3 Synthesis constraints of a safety build

Redundant logic only helps if it is still there after synthesis and layout. With `PARA_ASIL_TARGET` 1 or 2 the implementer shall:

- keep the second sampler of the serial inputs (`m_qspi_capture_dup`) separate from the first: its flops have the same inputs, clock and reset, and a tool that merges equal registers removes them without a message;
- disable the merge of equal registers, sequential optimization across hierarchy and retiming for the lockstep copies, the register guard and the alarm collector;
- keep every instance whose name starts with `u_dont_touch_`;
- check in the final netlist that these instances and their flops exist;
- place each copy apart from its original as far as the floorplan allows, so that one local defect does not reach both.

## 18. Security, safety, and reliability

### 18.1 Security and general reliability

The IP makes no security decision. The policy belongs to the SoC security owner and is deferred under DEC-007 with the impact below. The safety mechanisms are in section 18.2.

| Topic | What the IP does | What the SoC shall do / impact |
|---|---|---|
| Access control | Ignores `PPROT`, `ARPROT` and `AWPROT`. Any APB master can start a flash program or erase, change the XIP profile and read the RX FIFO; any AXI master can read the whole XIP window | Restrict the APB aperture and the XIP window in the interconnect or firewall to trusted masters. If the IP itself must check privilege or secure state, ports are unchanged but the CSR, the APB decode and the XIP check change, and CSR policy bits are needed |
| Boot image protection | Does not authenticate or encrypt flash contents. Firmware that controls the APB port can also change flash protection bits | Verify the image before execution, and use the flash write-protect function where needed |
| Change of XIP content under execution | An accepted profile write changes the next XIP burst; indirect program or erase of the image being executed is not blocked | Firmware runs such code from other memory |
| Clearing of data | Reset invalidates FIFO contents but does not clear the storage flops. Old data cannot be read through the FIFO windows, because empty FIFOs return PSLVERR | If flash data is secret, include the IP in the SoC clearing or scan-access policy |
| Scan access | Scan gives access to every flop, including FIFO data | Protect the scan mode at SoC level |
| Leakage through timing | XIP timing and the serial pins show addresses, commands and data | Accept, or use encrypted images |
| ECC, parity, fault detection | None with `PARA_ASIL_TARGET = 0`; section 18.2 for 1 and 2 | Select the value for the safety target of the SoC and fulfil section 18.3 |
| Safe state | Reset forces CS inactive and all output enables to 0; errors are reported as in sections 6.5 and 12. With `PARA_ASIL_TARGET = 0` there is no watchdog: an indirect command with `sclk_wait = 1` whose FIFO is not served waits without limit. With every value an open XIP burst waits without limit while RREADY is held low | Add a bus timeout if a hung master is a concern |

### 18.2 Safety mechanisms in the IP

**Status: value 1 is in the RTL since version 0.22 and value 2 since version 0.23.** `PARA_ASIL_TARGET` selects the mechanisms. The safety goals, the failure rates and the scores are in `safety/`; they are assumptions for a Safety Element out of Context and need the confirmation of the SoC safety owner. The target role is not covered by any mechanism and shall not be used for a safety function.

| Mechanism | 0 | 1 | 2 | What it does | Reaction |
|---|---|---|---|---|---|
| SM-02, SM-03 | ✓ | ✓ | ✓ | Short-read check of an XIP burst and legality check of each command: functions of version 0.20 | SLVERR; ERR-006 |
| SM-04 | | ✓ | ✓ | CRC-8 with sequence count on each FIFO word | ERR-007 |
| SM-05 | | ✓ | ✓ | CRC on commands, requests, configuration and completion; refresh of the configuration | ERR-008 |
| SM-06 | | ✓ | ✓ | Lockstep of the serial logic | Fail-stop |
| SM-07 | | ✓ | ✓ | Watchdogs of XIP bursts and indirect commands | Fail-stop |
| SM-08 | | ✓ | | Parity of the registers | Fail-stop |
| SM-09 | | | ✓ | Inverted copy of the registers | Fail-stop |
| SM-10A | | ✓ | ✓ | Lockstep of the AXI logic | Fail-stop |
| SM-10B | | | ✓ | Lockstep of the APB logic | Fail-stop |
| SM-11 | | | ✓ | Bus codes and compare of the held APB address (section 6.7) | ERR-010 |
| SM-12 | | ✓ | ✓ | Alarm collector, dual-rail output, error injection | — |
| SM-13 | | ✓ | ✓ | Second sampler of the serial inputs | ERR-009 |
| SM-14 | | | ✓ | Pad monitor | Fail-stop |

The numbers are those of the safety analysis. There is no SM-01 in this IP; the name belongs to 033_OSPI_Controller.

**Lockstep regions.** Each region has one clock and contains no synchronizer. A signal from another domain enters a region only from the synchronizer or capture flop of the region's own clock, and both the main logic and the copy use that one value. The copy gets every input 2 cycles after the main logic and leaves reset 2 cycles later. The compare delays the main outputs by the same 2 cycles; the functional outputs are not delayed. A fault that hits both at one time therefore meets them in different states. One value is left out of the compare: the APB read data of the FIFO windows while the RX FIFO is empty, because an empty FIFO has no defined word and the access ends with PSLVERR.

| Region | Clock | Main blocks | Outside the region |
|---|---|---|---|
| SM-06 | `i_clk_serial` | `m_qspi_serial_core`: `u_arb`, `u_xip_serial`, `u_eng_route`, `u_indirect_rsp`, `u_controller_engine`. The RX delay line, the count of words that are still on their way and the SCLK wait are inside | Mailboxes, FIFOs, both samplers |
| SM-10A | `i_clk_axi` | `u_axi_xip`, `u_xip_rsp_pack` | Mailboxes, FIFO, target-CS synchronizer |
| SM-10B | `i_clk_apb` | `u_apb_decode`, `u_indirect`, `u_sts_irq`, `u_fifo_level`, `u_dma_tx_req`, `u_dma_rx_req` | Generated CSR (SM-09), mailboxes, FIFOs, pointer and status synchronizers |

**Fail-stop.** A lockstep difference, a register or pad error and a watchdog timeout are fatal. The IP then stays in fail-stop until all domains are reset together:

- All controller chip selects go HIGH and all output enables go to 0, those of the target role included. Both DMA requests go to 0.
- The fail-stop level reaches each clock domain through one library synchronizer outside the lockstep. In the serial domain it ends every wait and every phase of the engine, stops SCLK at its idle level and leads the engine to its normal end with an error.
- An open XIP burst ends with SLVERR on its remaining beats, and a beat that is already offered stays unchanged until RREADY. A running command ends with `fl_err`. If the serial clock or the engine is stuck, the AXI and APB sides end the transfer alone.
- Later commands are refused with `fl_err` and later XIP bursts with SLVERR. APB registers and FIFO windows stay accessible, so software can read the cause. `busy` of `qspi_sts` reads 0 in fail-stop, from the APB fail-stop level and not from the logic that may be faulty, so a driver that waits for `busy = 0` always ends.

**Watchdogs.** The APB watchdog counts from the accepted `start` until the result is back in APB. The AXI watchdog counts from the accepted read address until the last beat, and stops while RVALID is HIGH and RREADY is LOW, because a slow master is not a fault of this IP. An indirect command that waits behind such a burst is still limited by the APB watchdog.

**Reaction time.** A lockstep difference reaches the alarm flop of its region 3 cycles after it appears at an output of the main logic. Limit for the RTL: chip select HIGH and output enables 0 within 12 `i_clk_serial` cycles plus 6 cycles each of `i_clk_apb` and `i_clk_axi` after that output differs. The alarm pins follow after the synchronizer into APB. A fault that never reaches a compared output is found by the start-up test.

**Not covered by the IP.** Stopped or wrong clocks, missing or unexpected resets, supply faults, faults in the pads, on the board or in the flash, and wrong data that the flash itself sends. Bytes that have left the pads before the reaction cannot be recalled. An end-to-end check of the image, for example a signature or a CRC in software, is still needed for flash contents. The existing checks SM-02 and SM-03 have no error injection.

### 18.3 Safety duties of the integrator

> **The clock monitor, the reset monitor and the start-up LBIST are not part of this IP.** The safety scores count them, so an SoC that claims `PARA_ASIL_TARGET` 1 or 2 shall implement them. Without them the scores of `safety/` for the build with external monitors shall not be used.

| Duty | Mechanism | What the SoC shall implement | IP signals |
|---|---|---|---|
| Clock monitor | SM-15, AOU-04 | Detect a stopped clock and a frequency outside the allowed range on `i_clk_apb`, `i_clk_axi` and `i_clk_serial`, at the clock pins of the IP, with a reference clock that is independent of all three. Alarm within 1 ms, directly to the SoC fault manager and not through this IP. At least 90 % coverage of clock faults; tested at each power-up | The three clock inputs |
| Reset monitor | SM-16, AOU-05 | Detect a reset that is active without a request and one that stays inactive after a request, on the three reset pins and the three observation outputs. Alarm within 1 ms, not through this IP. At least 90 % coverage of reset faults; tested at each power-up | `i_rst_n_apb`, `i_rst_n_axi`, `i_rst_n_serial`, `o_rst_n_apb_mon`, `o_rst_n_axi_mon`, `o_rst_n_serial_mon` |
| Start-up test | SM-17, AOU-06 | LBIST of the IP at each power-up before the first access, within 100 ms, with at least 90 % stuck-at coverage; then the self-test of section 11.2 | Scan controls (section 16) |
| Alarm handling | SM-12, AOU-11 | Read both rails; treat equal rails as an alarm; reset the IP after fail-stop | `o_safety_alarm_p`, `o_safety_alarm_n` |
| Bus codes | SM-11, AOU-10 | With value 2, generate and check the codes of section 6.7 in the managers, a DMA controller included, and not in a bridge next to the IP | Code ports |
| Watchdog limits | SM-07, AOU-09 | Rules of section 11.2: limits for the real clocks, split long commands, serve the FIFO in time | `qspi_wdt_axi`, `qspi_wdt_apb` |
| Bus and DMA timeout | AOU-14 | Limit the time in which RREADY may stay LOW and the time of each DMA transfer; treat PSLVERR as a failed transfer | AXI, APB and DMA signals |
| Implementation | all | Constraints of section 17.3 | — |

## 19. Requirement-to-verification traceability

| Requirement ID | RTL module/location | Test/property | Verification method / analysis | Configuration |
|---|---|---|---|---|
| REQ-MODE-001 | m_qspi_controller_engine | TEST-005, WF-005 | SPI controller BFM; all CPOL/CPHA modes and representative word lengths | CFG-STD-CTRL |
| REQ-MODE-002 | m_qspi_target_engine | TEST-006, WF-007 | Standard SPI controller BFM drives external SCLK/CS; verify target sampling and response | CFG-STD-TGT |
| REQ-MODE-003 | m_qspi_controller_engine | TEST-007, WF-008 | Two-lane flash BFM checks 1-1-2 and 1-2-2 phase and lane ordering | CFG-DUAL-CTRL |
| REQ-MODE-004 | m_qspi_controller_engine | TEST-007, WF-008 | Four-lane flash BFM checks 1-1-4 and 1-4-4 phase and lane ordering | CFG-QUAD-CTRL |
| REQ-MODE-005 | m_qspi_controller_engine, m_vlsit_csr_qspi | TEST-007, TEST-008, WF-008, WF-009 | Mode field write/readback plus flash-BFM checks for all five selected formats | CFG-DUAL-CTRL, CFG-QUAD-CTRL, CFG-QPI-CTRL |
| REQ-MODE-006 | m_qspi_controller_engine, m_qspi_target_engine, m_vlsit_csr_qspi | TEST-005, TEST-006 | BFM phase/edge checks for all four CPOL/CPHA combinations | CFG-STD-CTRL, CFG-STD-TGT |
| REQ-MODE-007 | m_qspi_controller_engine, m_qspi_target_engine, m_vlsit_csr_qspi | TEST-005, TEST-006 | Directed minimum/maximum and representative word lengths in MSB/LSB order | CFG-STD-CTRL, CFG-STD-TGT |
| REQ-ARCH-001 | m_qspi_controller_engine, m_qspi_target_engine, m_qspi_tgt_fifo_clock, m_qspi_pin_mux | TEST-008, TEST-016, SVA-002, WF-018 | RTL hierarchy review; target-edge checks in all CPOL/CPHA modes | All configurations |
| REQ-ARCH-002 | m_qspi_apb_decode (veto), m_qspi (`w_role_lock`) | TEST-008, SVA-002; existing check TC_TOP_ROLE_VETO | Directed role-switch tests while idle, while controller busy, and while target CS is active | All configurations |
| REQ-ARCH-003 | m_qspi_arbiter, m_qspi_axi_xip, m_qspi_indirect | TEST-011, WF-013 | Concurrent request tests verify serialization and no controller operation while target role owns engine | All configurations |
| REQ-IF-001 | m_qspi_apb_decode, m_vlsit_csr_qspi | TEST-009, WF-011 | APB4 protocol assertions and CSR access tests | All configurations |
| REQ-IF-002 | m_qspi_axi_xip, m_qspi_cdc, m_qspi_xip_serial, m_qspi_xip_rsp_pack | TEST-001, TEST-002, WF-001, WF-002 | AXI4 protocol/CDC assertions; flash-model comparison; R backpressure and INCR burst-limit/unsupported type tests | XIP configurations |
| REQ-IF-003 | m_qspi_indirect, m_qspi_apb_decode, m_qspi (`u_ctrl_tx_fifo`, `u_ctrl_rx_fifo`) | TEST-003, TEST-004, TEST-010, WF-003, WF-004, WF-011 | Flash-model program/erase checks; FIFO boundary and error tests | Controller configurations |
| REQ-IF-004 | m_qspi_axi_xip | TEST-012, WF-012 | AXI write-channel assertions and flash-pin monitor; BRESP is SLVERR with no serial write/program/erase command | XIP configurations |
| REQ-FUNC-001 | m_qspi_axi_xip, m_qspi_cdc, m_qspi_xip_serial, m_qspi_controller_engine, m_qspi_xip_rsp_pack | TEST-001, TEST-002 | Flash-model data comparison, CDC ordering, AXI response ordering and protocol assertions | XIP configurations |
| REQ-FUNC-002 | m_qspi_indirect, m_qspi_controller_engine | TEST-003, TEST-004 | Flash-model program/erase checks and completion/error-status checks | Controller configurations |
| REQ-MODE-008 | m_qspi_indirect, m_qspi_controller_engine | TEST-013, WF-015 | Active snapshot remains stable; busy start is cleared and sets `fl_err` | Controller/target |
| REQ-MODE-009 | m_qspi_target_engine, m_qspi (`u_tgt_rx_fifo`) | TEST-014, WF-016 | Full target RX FIFO drops newest word and continues until CS deassertion | CFG-STD-TGT |
| REQ-MODE-010 | `m_qspi_target_engine`, `m_qspi_target_tx_head` | TEST-010, WF-007 | First MISO word is valid before the first target SCLK edge; APB head remains stable until the sample engine confirms the complete word | CFG-STD-TGT |
| REQ-MODE-011 | `m_qspi_tgt_fifo_clock`, `m_qspi_target_engine` | TEST-016, WF-018 | Verify sample/shift edge selection, first MISO setup, final CPHA=1 sample commit, and sample-domain head acknowledgement | CFG-STD-TGT |
| REQ-IF-005 | m_qspi_axi_xip | TEST-015, WF-017 | Misaligned AXI read returns SLVERR without a serial command | XIP configurations |
| REQ-MODE-012 | `m_qspi_controller_engine`, `m_qspi_indirect`, `m_qspi_axi_xip`, `m_qspi_xip_serial`, `m_qspi_eng_route`, `m_qspi_async_fifo` | TEST-018 | Flash model with an independent output delay; pass and fail window for every delay | Controller and XIP configurations |
| REQ-MODE-013 | `m_qspi_indirect`, `m_qspi_controller_engine` | TEST-019 | Peripheral model without opcode; illegal settings | CFG-STD-CTRL |
| REQ-MODE-014 | `m_qspi_indirect`, `m_qspi_controller_engine` | TEST-019 | Full-duplex peripheral model compares both directions | CFG-STD-CTRL |
| REQ-IF-006 | `m_qspi_fifo_level`, `m_qspi_sts_irq` | TEST-020 | Scoreboard of FIFO words against levels and conditions | All configurations |
| REQ-IF-007 | `m_qspi_dma_req`, `m_qspi_fifo_level` | TEST-020, SVA-004 | DMA model with random latency; handshake checker | All configurations |
| REQ-IF-008 | `m_qspi_controller_engine`, `m_qspi_xip_serial` | TEST-018, TEST-019, TEST-020 | FIFO service delayed at every word position | Controller configurations |
| REQ-SAFE-001 | m_qspi | TEST-021 | Equivalence with the RTL of version 0.20 for value 0 | All configurations |
| REQ-SAFE-002 | m_qspi_edc_seq, m_qspi_crc | TEST-023 | Fault injection | CFG-ASIL-B, CFG-ASIL-D |
| REQ-SAFE-003 | m_qspi_code_apb, m_qspi_code_axi, m_qspi_code_serial, m_qspi_crc | TEST-024 | Fault injection | CFG-ASIL-B, CFG-ASIL-D |
| REQ-SAFE-004 | m_qspi_dcls_serial, m_qspi_dcls_axi, m_qspi_dcls_apb, m_qspi_dcls_cmp | TEST-025 | Fault injection; clock and source of every flop and input in the netlist | CFG-ASIL-B, CFG-ASIL-D |
| REQ-SAFE-005 | m_qspi_capture_dup | TEST-026 | Fault injection; delay sweep | CFG-ASIL-B, CFG-ASIL-D |
| REQ-SAFE-006 | m_qspi_watchdog, m_qspi_xip_guard | TEST-027, TEST-032 | Fault injection | CFG-ASIL-B, CFG-ASIL-D |
| REQ-SAFE-007 | m_qspi_csr_guard | TEST-028 | Fault injection | CFG-ASIL-B, CFG-ASIL-D |
| REQ-SAFE-008 | m_qspi_bus_code_axi, m_qspi_bus_code_apb, m_qspi_crc | TEST-029 | Independent code model on every access | CFG-ASIL-D |
| REQ-SAFE-009 | m_qspi_pad_mon | TEST-030 | Fault injection | CFG-ASIL-D |
| REQ-SAFE-010 | m_qspi_fault | TEST-023 to TEST-031 | Status register and both rails in every fault test | CFG-ASIL-B, CFG-ASIL-D |
| REQ-SAFE-011 | m_qspi_err_inj | TEST-031 | Injection into each checker | CFG-ASIL-B, CFG-ASIL-D |
| REQ-SAFE-012 | All checkers | TEST-022 | Regression with an alarm check in every run | CFG-ASIL-B, CFG-ASIL-D |
| REQ-SAFE-013 | m_qspi_fault, m_qspi_controller_engine, m_qspi_dma_req, m_qspi_sts_irq, m_qspi_pad_if | TEST-032 | Fail-stop in every wait and phase | CFG-ASIL-B, CFG-ASIL-D |

## 20. Assumptions, dependencies, and decisions

No IP value is left open. A deferred row names the owner of the decision and what a later decision would change.


| ID | Type | Assumption / dependency / unresolved decision | Technical impact / version / configuration | Resolution / status |
|---|---|---|---|---|
| ASM-001 | Confirmed terminology | The request term “Qual-SPI” means Quad-SPI (four data lanes); QPI is the separate 4-4-4 mode. | Distinguishes Quad I/O command formats from QPI operation. | Confirmed by user on 2026-11-02 when selecting 1-1-2, 1-2-2, 1-1-4, 1-4-4 and QPI 4-4-4. |
| DEC-001 | Resolved decision | SoC control and XIP interfaces. | APB4 CSR/FIFO subordinate plus full AXI4 subordinate XIP; AXI interface and serial engine use separate clocks. | User confirmed CPU XIP reads through AXI4 subordinate; APB controls operation; `i_clk_axi` and `i_clk_serial` are separate asynchronous domains. AXI widths/burst default are defined in DEC-002. |
| DEC-002 | Resolved | Define XIP opcode/dummy-cycle profile and accepted-read response handling. | Defines flash sequencing, serialization, bus response and multi-NOR compatibility. | User selected parameterized AXI defaults: 32-bit address/data, ID width 1, INCR bursts up to 16 beats, one outstanding burst. `PARA_XIP_BASE_ADDR` and `PARA_XIP_SIZE_BYTES` define the window; flash address is `ARADDR - BASE`; byte/halfword/word reads must be naturally aligned to ARSIZE; misaligned, out-of-window and unsupported reads return SLVERR without the rejected flash command. FIXED/WRAP, exclusive accesses and 4 KiB-crossing bursts are rejected; SLVERR on an exclusive read is an intended deviation (section 2.3). XIP and indirect requests use round-robin arbitration; a granted burst is atomic. AXI writes return BRESP=SLVERR with no flash side effect. Firmware configures the device-specific read profile. |
| DEC-003 | Resolved | Define Standard SPI electrical timing and controller CS delays. | Affects controller/target timing, transfer framing and endpoint constraints. | User selected CPOL/CPHA modes 0–3 and 4–32-bit words with MSB/LSB order; multi-lane mapping is confirmed in Section 6.3. Target frames group bits into words; partial RX tail is discarded with sticky `rx_err`; target TX underflow sends ones; when target RX FIFO is full, drop the newest complete word, set sticky `rx_err` and continue until CS deasserts. Controller CS timing uses `qspi_cs_cfg`. Controller TX underflow/RX overflow finishes the current byte or word, applies CS hold, deasserts CS, sets sticky error and does not set `done`. Active config snapshots at acceptance; busy CSR writes stage future values; busy `start` is ignored, cleared and sets `fl_err`. Firmware submits explicit phases; IP performs no WREN, busy polling, retry or status interpretation. Units and edges of the CS times are in section 6.6. |
| DEC-004 | Resolved | Define clock frequency constraints and target-mode CDC. | APB, AXI, controller serial, external target SCLK, selected sample clock and selected shift clock are asynchronous domains. | User selected separate XIP and controller serial clocks, separate target sample/shift clocks (DEC-018), `m_vlsit_rst_sync`, and APB-synchronized target reset release (DEC-019). Target RX state/FIFO writes use the sample clock; target TX state/FIFO reads use the shift clock. Clock limits are in section 13 and the constraints in section 17.1. |
| DEC-005 | Resolved for frequency; the rest deferred to the product owner | Set maximum SCLK, clock frequency, throughput/latency, area and power targets. | Without targets, sections 13 values are measurements, not pass limits. A later bandwidth target above section 13 needs prefetch or continuous read; an SCLK target is also limited by the flash and board delays (section 6.6). | Decided by the designer (2026-12-23): 600 MHz for APB, AXI and serial clocks and at most 15 cells per path. Throughput, area and power targets: deferred, no value set. |
| DEC-006 | Resolved | Select DMA request/acknowledge, interrupts, error reporting and recovery behavior. | DMA changes ports, CSR and interrupts. | Interrupt causes and their sources are defined in section 6.5 and error recovery in section 12, as implemented and as decided for BUG-007, BUG-008, BUG-013, BUG-014, BUG-026 and BUG-027. DMA requests are part of the IP since version 0.20 (DEC-024). |
| DEC-007 | Deferred to the SoC integrator | Identify target SoC, process/library/corners, security/privilege policy, safety target and DFT/physical-design ownership. | Security and safety impact: section 18. The IP offers the ASIL B and ASIL D sets of DEC-025; the choice and the safety goals stay with the SoC. Timing and power need sign-off in the target library (sections 13 and 17). | The IP side is fixed: it ignores protection attributes, provides scan controls (section 16) and an SDC template (section 17.1). The rest is an integration decision and does not block the RTL. |
| DEC-008 | Resolved | Firmware controls flash QPI entry, exit, and reset using indirect commands. The QSPI mode register selects the controller's 4-4-4 framing only; it does not automatically change flash state. The IP is flash-agnostic: `done` marks the end of the serial command/data phase; firmware handles WREN, busy/status polling, retry, and device-specific recovery. | Flash command codes, status bits and reset state are device-specific; a controller/flash state mismatch can prevent XIP and command decoding. | User confirmed 2026-11-02: do not embed vendor-specific flash policy. Firmware owns write-enable setup, status polling, retries and QPI entry/exit. |
| DEC-009 | Resolved | APB4 CSR geometry and protection/error policy. | Generated CSR APB data width 32 bits, byte-address width 16 bits, four write strobes, word-aligned offsets; synchronous CSR (`async=0`). CSR aperture is `0x0000–0x0FFF`; TX/RX FIFO and target TX head windows are at `0x1000`/`0x1004`/`0x1008`. | User selected VLSIT CSR generator; `i_protect_en=0` ignores PPROT and `i_slverr_en=1`; partial and misaligned accesses return PSLVERR; aligned unmapped offsets inside the CSR aperture read as zero and ignore writes; addresses outside implemented windows return PSLVERR. |
| DEC-010 | Resolved | Separate generated CSR registers from FIFO data push/pop behavior and define queue sizing. | Generator produces CSR state only; custom APB windows handle TX enqueue, RX dequeue and target TX head at `0x1000`/`0x1004`/`0x1008`. | User approved the shared AsyncGrayFIFO for dual-clock TX/RX/XIP queues; since BUG-039 its pointer modules are used with local storage (section 10.5). TX/RX entries are 32-bit; `PARA_FIFO_DEPTH` is overridable, default 16, power of two and at least 2. TX-full writes, RX-empty reads, and head-full/active-CS head writes return PSLVERR without changing queue/head state; FIFO/head writes require all four PSTRB bits. Bytes are little-endian; first TX byte is `[7:0]`, first RX byte is stored in `[7:0]`. |
| DEC-011 | Confirmed by designer | XIP read alignment. | AXI `ARSIZE` selects 1-, 2- or 4-byte transfer; `ARADDR` must be naturally aligned to that size. | User confirmed 2026-11-02: accept aligned reads; misaligned reads return SLVERR without a flash command. |
| DEC-012 | Confirmed by designer | Configuration snapshot and `start` while busy. | Preserves active operation settings across APB writes. | User confirmed 2026-11-02: snapshot configuration when a command is accepted; writes while busy stage later values; busy `start` is ignored, cleared in the CSR and sets sticky `fl_err`. |
| DEC-013 | Confirmed by designer | SPI target RX FIFO overflow. | External SCLK cannot be stalled; defines behavior when a complete word arrives to a full FIFO. | User confirmed 2026-11-02: drop newest word, set sticky `rx_err`, and continue sampling until target CS deasserts. |
| DEC-014 | Resolved by designer | Share serial pads while keeping controller and target timing engines separate. | A single timing engine would need a role-dependent clock architecture and could compromise the first target edge. | User approved separate controller and Standard SPI target timing engines. They share the pad interface, are mutually exclusive, and role handoff is allowed only while the controller is idle and target CS is inactive. Target sample/shift edge selection is separately defined by DEC-018. |
| DEC-015 | Superseded by DEC-018 | Initial proposal: use positive- and negative-edge capture banks for target RX. | Capturing both edges and selecting data afterward can mishandle the last CPHA=1 sample at frame termination. | Replaced by user-approved independent sample-edge and shift-edge clocks; see DEC-018. |
| DEC-016 | Confirmed by designer | Align target FIFO operations to their protocol events. | The Gray FIFO pointer advances on the rising edge of its local clock; target RX samples and target TX shifts on opposite external SCLK edges. | User approved edge-selected FIFO clocks. RX writes and its FIFO write pointer use `i_clk_tgt_sample`; TX reads and its FIFO read pointer use `i_clk_tgt_shift`. The selector was first held in latches; since BUG-036 it is an APB flop that changes only while the target is disabled; STA must constrain both generated clocks. |
| DEC-017 | Resolved by designer | Make the first target MISO word available before the first SCLK edge despite synchronous AFIFO read latency. | CPHA=0 samples the first bit on the first external edge, before the target TX FIFO read clock necessarily has a prior edge. | User selected an APB-preloaded one-word holding register. Hold its payload stable until target acknowledgement; use the target TX AFIFO for later words. Preload while CS is inactive. |
| DEC-018 | Confirmed by designer (2026-11-03) | Separate target sample and shift timing to support all four CPOL/CPHA modes and capture the final CPHA=1 bit. | A single both-edge state process can miss the final sample when CS rises before another shift edge; capturing in separate clocks makes RX completion coincide with the sample edge and TX changes coincide with the shift edge. | Use `sample_edge_rise = (CPOL == CPHA)` and `shift_edge_rise = (CPOL != CPHA)`. Each phase selector chooses direct SCLK for rising-edge events and inverted SCLK for falling-edge events; the selector and CPHA change only while the target is disabled, and bit order and word length only while CS is inactive, so all are held for the full frame. FIFO side effects are disabled while CS is inactive. Example: mode 1 (`CPOL=0`, `CPHA=1`) samples on falling edges and shifts on rising edges; the eighth falling edge completes an 8-bit RX word without a ninth edge. See REQ-MODE-011, OP-005, TEST-016, WF-018. Architecture: `figures/block_diagram/qspi_target_split_clock.drawio`; timing: WF-018. |
| DEC-019 | Confirmed by designer (2026-11-03) | Reset release for target logic when external SCLK may stop while CS is inactive. | Synchronous reset release to external SCLK cannot complete until a target clock edge occurs, so the first frame might start with target state held in reset. | Reuse `m_vlsit_rst_sync` with `i_clk_apb` as the target reset release clock. Asynchronous assertion remains immediate; release is APB-synchronized and shared by target sample/shift state and target FIFOs. The SoC keeps CS inactive until APB reset release is complete. |
| DEC-020 | Resolved RTL integration decision | Avoid conflicting global and per-transaction lane-format controls. | A global controller format would be unused and cannot describe commands that use different flash lane profiles. | Reserve `qspi_ctrl` bits `[7:5]` as read-as-zero/write-ignored; indirect transactions use `qspi_cmd.format`, and XIP reads use `qspi_xip_cfg.format`. CSR RTL is regenerated from the updated workbook. |
| DEC-021 | Deferred to the product owner | Market position: low-cost boot and firmware-update controller, or a performance XIP controller. | A performance position needs prefetch or continuous read and DDR/Octal (section 1.4), which change ports, CSR and the engines. | Not decided. This version is specified without these functions; DMA requests and the RX sample delay were added in version 0.20 by separate decisions. |
| DEC-022 | Approved by the user (2026-12-27); in the RTL since 2026-12-28 | Add an RX sample delay of 0 to 15 `i_clk_serial` cycles. | Round trips longer than half an SCLK period become usable. CSR and SDC change; no port changes. | Delay the sample enable, not the data; rising-edge flops only, so the step is one cycle. A finer step would need a falling-edge flop or a delay line and is not planned. |
| DEC-023 | Approved by the user (2026-12-27); in the RTL since 2026-12-28 | Add indirect commands without opcode, in one direction or full duplex. | Peripherals that are not flash devices become usable. CSR and engine change. | Format 1-1-1 only; CS stays active for the whole count; illegal settings give `fl_err`. No CS toggle between words, no SSP and no Microwire. |
| DEC-024 | Approved by the user (2026-12-27); in the RTL since 2026-12-28 | Add FIFO levels, level interrupts, DMA requests and SCLK wait. | Four ports and four registers. The interrupt registers get two level bits, and `qspi_irq_raw.tx_lvl` reads 1 after reset. | One request/acknowledge pair per direction serves both roles, with the handshake of 026_I2C_Controller. Two points were added while the text was written: `rx_thr = 0` switches the RX condition off, because `rx_lvl >= 0` is always true; and the room rule of section 10.4 counts words instead of using a fixed margin, because a margin of two words would block a FIFO of depth 2. With `sclk_wait = 1` an indirect command therefore fills the RX FIFO to its last entry, so `rx_thr = PARA_FIFO_DEPTH` is allowed. |
| DEC-025 | Plan approved by the user (2026-12-29); value 1 in the RTL since 2026-12-30, value 2 since 2026-12-31 | Safety mechanisms as a build option `PARA_ASIL_TARGET`, in the sets of `safety/`. Value 2 also has the interrupt logic, FIFO levels and DMA requests in the APB lockstep (REC-14). Clock and reset monitors and LBIST are duties of the integrator. | New parameter, ports, registers and modules; about 64 % and 82 % more area by estimate. | Lockstep regions have one clock and no synchronizer inside. A watchdog timeout is always fail-stop, also for a command with `sclk_wait = 1`, because an exception could hide a fault of the engine. The limit of 15 cells per path stays. Not included: injection for SM-02 and SM-03 and protection of the target role. |
| DEP-001 | Dependency | External SPI peripheral/flash and its datasheet; system clock/reset controller; SoC pad cells. | Exact command set, SCLK/CS timing, pin muxing and voltage/timing limits depend on the selected platform/device. | Chosen by the integrator. The IP takes the device profile from firmware, so no choice is needed for the RTL. |

## 21. Glossary

| Term / acronym | Definition |
|---|---|
| Controller | The SPI-side agent that supplies SCLK and chip select and initiates serial transactions. |
| Target | The SPI-side agent that receives SCLK and chip select from an external controller and responds to its transaction. |
| CPOL | Clock polarity; selects the idle level of SCLK for Standard SPI modes 0–3. |
| CPHA | Clock phase; selects which SCLK edge samples and changes data for Standard SPI modes 0–3. |
| XIP | Execute in place; CPU reads an external flash through a memory-mapped AXI4 subordinate interface. |
| 1-1-2 / 1-2-2 / 1-1-4 / 1-4-4 | Command/address/data phase lane counts, in that order. |
| QPI 4-4-4 | Device-specific Quad Peripheral Interface operation using four serial data lanes for command, address and data phases. |
| AXI4 subordinate | AXI endpoint that receives requests from a Manager and returns read/write responses; traditional term: AXI slave. |
| APB4 Completer | APB endpoint that accepts transfers from a Requester and provides response/data; traditional term: APB slave. |
| DMA | Direct memory access; an SoC block that moves data between memory and the FIFO windows without the CPU. |
| Full duplex | Sending and receiving in the same SCLK cycles, on separate lines. |
| ASIL | Automotive Safety Integrity Level of ISO 26262, from A to D. |
| Lockstep (DCLS) | Dual-core lockstep: a second copy of the logic runs on the same inputs and its outputs are compared in every cycle. |
| Fail-stop | State after a fatal alarm: the serial pins are released and every access to the flash is refused until a reset. |
| SM, HSR, AOU, REC | Safety mechanism, hardware safety requirement, assumption of use and recommendation of the safety analysis in `safety/`. |
| SEooC | Safety Element out of Context: a part developed with assumed safety goals. |
| LBIST | Logic built-in self-test. |

## 22. References used to shape this template

These sources informed document organization and requirement traceability. Protocol sources and product behavior are listed in Section 2.1 and Section 20; this template does not replace the protocol specifications.

| Reference | Use in this specification |
|---|---|
| VLSIT ASIC IP Design Specification Template and VLSIT RTL Design Rule v2 | Section structure, requirement IDs, naming, signal typing, and RTL contract |
| VLSIT APB-CSR-Generator workbook and generator notes | APB CSR workbook structure and generated register behavior; FIFO side effects are not generated |
| AMBA APB4 and AMBA AXI4 protocol specifications (REF-009, REF-010) | Bus interface behavior and handshake/response requirements |
| Synopsys DW_apb_ssi databook (REF-001) | Non-normative enhanced SPI implementation patterns and test ideas; not copied into the specification |
| Macronix MX25U51245G/54 datasheet (REF-011) | Illustrates QPI 4-4-4 and vendor-specific QPI state transition; not selected as the target device |
| lowRISC OpenTitan SPI host and SPI device documentation (REF-006, REF-007) | Qualified controller/target architecture and verification references |

1. Arm, *Introducing the Arm architecture*: distinguishes architecture specifications, product-specific Technical Reference Manuals (TRMs), and Configuration/Integration Manuals (CIMs), with CIMs aimed at SoC integration.  
   [Source link](https://developer.arm.com/-/media/Arm%20Developer%20Community/PDF/Learn%20the%20Architecture/Introducing%20the%20Arm%20architecture.pdf)
2. Arm, *CoreLink SIE-200 System IP for Embedded Technical Reference Manual*, DDI 0571: functional-description example includes function, port list, bus properties, and read/write timing.  
   [Source link](https://developer.arm.com/documentation/ddi0571/latest/functional-description/ahb5-to-internal-sram-interface-module)
 3. Synopsys, *DesignWare DW_axi IP Directory*: background only; the QSPI design does not depend on a DesignWare AXI implementation. [Product directory](https://www.synopsys.com/dw/ipdir.php?c=DW_axi)
4. Synopsys, *Using DW_ahb_dmac in an AXI Subsystem*: references Databook functional-description and integration-considerations chapters; discusses configuration, interface propagation, subsystem connections, clock assumptions, performance/area trade-offs, and integration.  
   [Source link](https://www.synopsys.com/dw/dwtb/ahb_dmac/ahb_dmac.html)
5. Synopsys, *What Is Static Timing Analysis?*: overview of static timing analysis and definitions of false-path and multicycle-path concepts.  
   [Source link](https://www.synopsys.com/glossary/what-is-static-timing-analysis.html)

