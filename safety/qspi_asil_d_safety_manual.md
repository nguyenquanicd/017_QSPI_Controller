# QSPI_ASIL_D Safety Manual

For the integrator of this element. The analysis behind it is in the safety specification and the FMEDA workbook.

| Item | Value |
|---|---|
| Version / date | 0.4 / 2026-12-29 |
| Capability | ASIL D |
| Development | SEooC |
| Configuration | CFG-4 ASIL D set |
| Result | PASS (estimate, not for sign-off) |
| PMHF of the weakest goal | 0.0117 FIT |
| Share of the item target used as budget | 10.00 % |
| Operating hours | 10000 |
| Multiple-point fault detection interval | 12 h |

## 1. Safety goals and safe states

| Goal | Text | ASIL | Status | Safe state | FTTI (ms) |
|---|---|---|---|---|---|
| SG-01 | The IP shall not deliver wrong read data without an indication. | D | assumed | SLVERR or PSLVERR for the transfer, and the alarm active | 10 |
| SG-02 | The IP shall not send an unrequested or altered program or erase command to the flash without an indication. | D | assumed | chip select inactive, outputs off, alarm active | 10 |
| SG-03 | The IP shall not block a bus or a command without an indication. | D | assumed | the transfer ends with an error, alarm active | 10 |

## 2. What the integrator must do

The capability above is valid only when every row is confirmed for the target system.

| ID | Topic | Assumption of Use | How to confirm it | Status |
|---|---|---|---|---|
| AOU-01 | Goals | The integrator confirms SG-01, SG-02 and SG-03, their ASIL and the FTTI of 10 ms against the hazard analysis of the item. | compare the goals, their ASIL and the FTTI with the hazard analysis of the item; record it in the integration review | open |
| AOU-02 | Target role | The SPI target role is not used for a safety function. The role is set before the first transfer and is not changed while the IP is used. | review the start-up code: role bit written once before the first transfer; no use of the target role in the safety concept | open |
| AOU-03 | Flash content | Faults of the flash and the board are outside the IP. The SoC or the software checks the image with a CRC or ECC before it uses the data. | show the image CRC or ECC in the software or SoC concept; test with a wrong bit in the flash | open |
| AOU-04 | SoC MUST BUILD: clock monitor (SM-15) | The IP has no clock monitor. The SoC monitors i_clk_apb, i_clk_axi and i_clk_serial at the clock pins of the IP for stop and for a frequency outside the allowed range. The reference clock is independent of the three clocks. The alarm is raised within 1 ms and goes straight to the SoC fault manager, never through the IP. It covers at least 90 % of the clock faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. | read the coverage and the detection time in the SoC safety manual; stop and slow each clock in the SoC test | open |
| AOU-05 | SoC MUST BUILD: reset monitor (SM-16) | The IP has no reset monitor. The SoC monitors i_rst_n_apb, i_rst_n_axi and i_rst_n_serial and the three synchronised resets, which the IP brings out as observation outputs when PARA_ASIL_TARGET is 1 or 2. A reset that is active without a request, or stays inactive after a request, raises an alarm within 1 ms that does not pass through the IP. It covers at least 90 % of the reset faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. | read the coverage and the detection time in the SoC safety manual; force each reset in the SoC test | open |
| AOU-06 | SoC MUST BUILD: start-up test (SM-17) | The SoC runs LBIST on the IP at each power-up before the first access, with a stuck-at coverage of at least 90 % and within 100 ms. The software then injects one error into each checker and reads the alarm back (HSR-16). | LBIST report with the measured coverage; log of the start-up injection sequence | open |
| AOU-07 | SoC MUST BUILD: supply and temperature | The SoC monitors the supply and the temperature of the IP. This is not counted in the score, but the lockstep depends on it (DFI-03). | read the voltage and temperature monitor data in the SoC safety manual | open |
| AOU-08 | Software | The software reads back the configuration and command registers before it sets the start bit, reads busy as well as done before it uses the result, and verifies the flash after each program or erase command. | review of the driver: readback, busy and done, verify after program and erase | open |
| AOU-09 | Command time | The software splits long indirect commands and holds RREADY and the clock divider in a range where each command and burst ends before the watchdog limit of 5 ms at most. The largest length with a slow divider takes longer than that. A command with sclk_wait = 1 holds SCLK while its FIFO is not served, so the software or the DMA serves the FIFO early enough that this command also ends in time. | calculate the longest command and burst for the used divider and lengths; measure one in the SoC test | open |
| AOU-10 | Bus codes | For PARA_ASIL_TARGET 2 the bus managers generate the codes of address and write data and check the code of the read data (SM-11). | error injection on the bus code at the manager in both directions | open |
| AOU-11 | Alarm | The SoC connects both rails of the alarm, treats equal rails as an alarm, and reaches the safe state within the FTTI. | inject one error, measure the time to the safe state; hold both rails equal | open |
| AOU-12 | Scan | i_scan_mode is tied to 0 in the mission mode by logic that a single fault cannot switch without an alarm. | review of the tie-off logic; request the scan mode in operation | open |
| AOU-13 | Budget | The IP may use 10 % of the item target, and the lifetime is 10 000 operating hours. | compare the share and the lifetime with the budget of the item | open |
| AOU-14 | DMA | The software or the DMA controller limits the time of each DMA transfer, treats PSLVERR as a failed transfer, and gives the acknowledge only after the last access of the burst. | review of the DMA driver: time limit and bus error handling; stop the acknowledge in the SoC test | open |
| AOU-15 | Drive cycle | The start-up tests (AOU-06) run at least once in 12 operating hours. | compare with the longest operating time without a restart | open |

These mechanisms are outside the element, but the result counts them. Without them the element has the result PASS.

| ID | Mechanism to provide | Coverage needed | Detection and reaction (ms) | Assumption of Use |
|---|---|---|---|---|
| SM-15 | External clock monitor | 90.00 % | 2 | AOU-04 |
| SM-16 | External reset monitor | 90.00 % | 2 | AOU-05 |
| SM-17 | External start-up LBIST | 0.00 % | 101 | AOU-06 |

## 3. Alarms and reaction

Collector: u_fault in the IP; SoC fault manager for SM-15 to SM-17. Output: o_safety_alarm_p/n. Reaction: u_fault latches the alarms of SM-04 to SM-14, ends the transfer with an error and releases chip select. SM-02 and SM-03 report through SLVERR and the error flags. The alarms of SM-15, SM-16 and SM-17 go straight to the SoC fault manager and do not pass through the IP.

| ID | Mechanism | Alarm | Detection (ms) | Reaction (ms) | Corrected error visible through |
|---|---|---|---|---|---|
| SM-02 | XIP short read check | SLVERR | 0.001 | 0.01 | - |
| SM-03 | Command legality check | sticky fl_err, SLVERR for XIP | 0.001 | 0.01 | - |
| SM-04 | Word EDC with sequence | alm_edc_*, SLVERR or PSLVERR | 0.001 | 0.01 | - |
| SM-05 | Command and configuration CRC | alm_crc_*, command refused | 1.1 | 0.01 | - |
| SM-06 | Serial domain lockstep (DCLS) | alm_dcls_ser, chip select released | 0.001 | 0.01 | - |
| SM-07 | Transaction watchdogs | alm_wdt_*, SLVERR | 5 | 0.1 | - |
| SM-09 | CSR shadow copy | alm_csr_shadow | 0.001 | 0.01 | - |
| SM-10A | AXI domain lockstep (DCLS) | alm_dcls_axi, SLVERR | 0.001 | 0.01 | - |
| SM-10B | APB domain lockstep (DCLS) | alm_dcls_apb, PSLVERR | 0.001 | 0.01 | - |
| SM-11 | Bus EDC | alm_bus_edc | 0.001 | 0.01 | - |
| SM-12 | Alarm collector with self-test | o_safety_alarm_p/n | 50 | 1 | - |
| SM-13 | Duplicate capture | alm_capture, SLVERR | 0.001 | 0.01 | - |
| SM-14 | Pad output monitor | alm_pad | 0.001 | 0.01 | - |
| SM-15 | External clock monitor | SoC clock alarm, not through the IP | 1 | 1 | - |
| SM-16 | External reset monitor | SoC reset alarm, not through the IP | 1 | 1 | - |
| SM-17 | External start-up LBIST | SoC self-test result | 100 | 1 | - |

## 4. Tests that software runs

| ID | Mechanism | Runs | Longest interval (h) | Error injection | Expected reaction | Return to normal | Guard |
|---|---|---|---|---|---|---|---|
| SM-02 | XIP short read check | continuous | - | - | - | - | - |
| SM-03 | Command legality check | continuous | - | - | - | - | - |
| SM-04 | Word EDC with sequence | continuous | - | ERR_INJ.edc_apb, edc_ser, edc_axi | alm_edc_*, SLVERR or PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-05 | Command and configuration CRC | continuous | - | ERR_INJ.crc_cmd, crc_cfg, crc_xip | alm_crc_*, command refused and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-06 | Serial domain lockstep (DCLS) | continuous | - | ERR_INJ.dcls_ser | alm_dcls_ser, chip select released and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-07 | Transaction watchdogs | continuous | - | ERR_INJ.wdt_axi, wdt_apb | alm_wdt_*, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-09 | CSR shadow copy | continuous | - | ERR_INJ.csr | alm_csr_shadow and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-10A | AXI domain lockstep (DCLS) | continuous | - | ERR_INJ.dcls_axi | alm_dcls_axi, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-10B | APB domain lockstep (DCLS) | continuous | - | ERR_INJ.dcls_apb | alm_dcls_apb, PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-11 | Bus EDC | continuous | - | ERR_INJ.bus_edc | alm_bus_edc and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-12 | Alarm collector with self-test | startup | 12 | ERR_INJ.all fields, one after the other | o_safety_alarm_p/n | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-13 | Duplicate capture | continuous | - | ERR_INJ.capture | alm_capture, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-14 | Pad output monitor | continuous | - | ERR_INJ.pad | alm_pad and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |

For each row with an error injection: bring the element into the state that the guard requires, clear the status, activate the control, wait for the expected reaction, return to normal and check that no alarm is left. Treat a missing reaction as a failure of the mechanism.

## 5. Configurations

| Config | Mechanisms | Result | Area | PMHF (FIT) | Note |
|---|---|---|---|---|---|
| CFG-0 | none | FAIL | 0.00 % | 1.8919 | reference point |
| CFG-1 | SM-02, SM-03 | FAIL | 0.00 % | 1.8263 | PARA_ASIL_TARGET = 0 |
| CFG-2 | SM-02, SM-03, SM-04, SM-05, SM-07, SM-08, SM-12, SM-15, SM-16, SM-17 | FAIL | 21.84 % | 0.6210 | comparison only; shows what the serial lockstep and the duplicate capture buy |
| CFG-2A | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-12, SM-13, SM-15, SM-16, SM-17 | FAIL | 46.89 % | 0.2134 | comparison only; the first proposal of the ASIL B set, without margin (REC-15) |
| CFG-3 | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-10A, SM-12, SM-13, SM-15, SM-16, SM-17 | FAIL | 64.20 % | 0.0559 | PARA_ASIL_TARGET = 1, with the external monitors and LBIST of the SoC |
| CFG-4 (this manual) | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14, SM-15, SM-16, SM-17 | PASS | 82.42 % | 0.0117 | PARA_ASIL_TARGET = 2, with the external monitors and LBIST of the SoC |
| CFG-3N | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-10A, SM-12, SM-13 | FAIL | 64.20 % | 0.0563 | PARA_ASIL_TARGET = 1 when the integrator leaves out SM-15, SM-16 and SM-17 |
| CFG-4N | SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14 | PASS | 82.42 % | 0.0120 | PARA_ASIL_TARGET = 2 when the integrator leaves out SM-15, SM-16 and SM-17 |

## 6. Failure modes at the boundary

The rate is the total of the goals that the failure can violate. It must not be added over the rows.

| Port | Failure mode | Goals | Residual rate of these goals (FIT, upper bound) | How the integrator sees it |
|---|---|---|---|---|
| AXI read data and response | wrong data with OKAY | SG-01 | 0.0117 | safety alarm; SLVERR when found before the beat is sent |
| AXI handshake | no response | SG-03 | 0.0071 | SLVERR and alarm of the watchdog within 5 ms |
| APB read data and response | wrong data without PSLVERR | SG-01, SG-02 | 0.0117 | safety alarm; with target 1 only software readback (AOU-08) |
| o_int_qspi | missing, or done without success | SG-01, SG-02 | 0.0117 | none in the IP (REC-14); software reads busy and the error flags (AOU-08) |
| o_dma_tx_req, o_dma_rx_req | request missing | SG-03 | 0.0071 | watchdog while the command is open, afterwards only the time limit of the software (AOU-14) |
| o_dma_tx_req, o_dma_rx_req | request too early | SG-03 | 0.0071 | PSLVERR for the access that finds the FIFO full or empty |
| SCLK, CS, IO outputs | wrong or unrequested command | SG-02 | 0.0080 | safety alarm; bytes that already left cannot be recalled (OI-05) |
| o_safety_alarm_p/n | alarm not raised | SG-01, SG-02, SG-03 | 0.0117 | equal rails, or the start-up test of SM-12 |

## 7. Failure rate assumptions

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

The integrator scales the rates when the mission profile, the package or the technology differs.

## 8. Responsibilities

| Activity | Supplier of the element | Integrator |
|---|---|---|
| Safety goals, ASIL and FTTI | assumes them (SEooC) | confirms them against the item |
| Clock, reset, supply and temperature monitors | states the needed coverage and brings out the synchronised resets | implements and tests them |
| Start-up tests | delivers the hardware and the sequence | runs them at every power-up and reacts |
| DMA transfers | gives request, acknowledge and PSLVERR | limits the time and treats PSLVERR as a failed transfer |
| Failure rates | states the assumptions | supplies foundry data, scales to the mission profile, adds the package |
| Fault injection | runs the campaigns of the element | tests the reaction from the alarm to the safe state |
| Synthesis, test insertion, layout, production test | states which redundant cells must be kept | keeps them, counts them in the final netlist and signs off |

Not part of this configuration: SM-08 CSR parity.
