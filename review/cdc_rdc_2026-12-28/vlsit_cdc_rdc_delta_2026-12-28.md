# CDC and RDC delta review of m_qspi - 2026-12-28

Clock-domain (CDC) and reset-domain (RDC) check of specification 0.20: the three new functions and the change to one
synchronizer for each FIFO pointer. It lists only what changed since version 0.19 and adds to `review/cdc_2026-12-23_r2/` and
`review/rdc_2026-12-23/`, which stay valid for everything else. No commercial CDC or RDC tool was run.

## 1. Method

| Item | Value |
|---|---|
| Before | Commit `eea36f6`, version 0.19 |
| After | Commit `2211bd3`, version 0.20 |
| Netlist | Yosys, flattened, `VLSIT_SYNTHESIS`, `PARA_FIFO_DEPTH = 4`, XIP window 16 MiB, `i_scan_mode = 0` |
| CDC list | Every flop input traced back to flops and pins of other clocks: 185 groups before, 163 after, 0 latches |
| RDC list | Every flop input traced back to flops with another reset: 195 pairs before, 171 after; the same 35 combinations of reset and clock |
| Double synchronizers | Search for one source that enters two synchronizers of the same clock: none left |
| SDC | `constraints/m_qspi.sdc`: the exceptions cover the new paths by clock domain. The name of the removed CS synchronizer is gone, and comments explain the input timing with `rx_delay` |

## 2. New or changed clock crossings

| Signal | From → to | Mechanism | Assessment |
|---|---|---|---|
| Gray pointers of the five FIFOs, both directions (`u_rd_gray_sync`, `u_wr_gray_sync` in each `m_qspi_async_fifo`) | write clock ↔ read clock, X-14 to X-18 | Gray code, one two-flop library cell for each bit | Safe; one bit changes at a time. Replaces two parallel synchronizers for each pointer |
| Synchronizers inside `m_vlsit_afifo_wr` and `m_vlsit_afifo_rd` | none | Bypass, `PARA_AFIFO_CELL_TYPE = 0` | They receive signals that are already synchronous to their clock. The software reset handshake, also bypassed, has constant inputs |
| Target CS (X-06) | CS pin → APB | One two-flop library cell, `u_tgt_cs_sync_apb` | Safe; the second copy in the target engine is removed |
| `u_tgt_rx_fifo.u_mem.reg_wr_sel`, enabled by target enable and CS | APB and CS pin → TARGET sample | Stable data path, as X-20 and X-23 | Safe under the same condition as the other target flops (CS-to-SCLK time of specification section 6.6) |
| XIP profile bundle, 84 → 88 bits | APB → AXI | Handshake mailbox X-01 | Same mechanism, `rx_delay` added |
| Indirect command bundle, 123 → 130 bits | APB → SERIAL | Handshake mailbox X-11 | Same mechanism, new command and wait bits added |
| XIP request bundle, 144 → 148 bits | AXI → SERIAL | Handshake mailbox X-13 | Same mechanism, `rx_delay` added |
| `i_dma_tx_ack`, `i_dma_rx_ack` | pin → APB | None needed | The ports belong to `i_clk_apb` (specification section 6.3). A DMA on another clock needs a synchronizer outside the IP |

The FIFO level block uses the synchronized pointers of the FIFO wrappers. The levels, the interrupts and the DMA requests add
no other crossing.

## 3. New or changed reset crossings

| Path | Resets | Assessment |
|---|---|---|
| FIFO Gray pointers to `u_rd_gray_sync` and `u_wr_gray_sync` | As before | End in a synchronizer cell, as the pointers of the reviewed FIFOs. All resets are asserted together (section 7.3) |
| `u_tgt_rx_fifo.u_mem.reg_wr_sel` | Target reset; its enable depends on the APB reset | Same pair and condition as the write pointer of this FIFO, which moves with it |
| FIFO storage enables | APB, SERIAL, target → none | The enable now comes from a one-hot copy of the write pointer with the same reset; F-07 of the RDC review applies unchanged |

No new reset domain, and no reset used as data beyond the reviewed ones.

## 4. Finding

| ID | Severity | Title | Evidence | Proposed verdict | Engineer Confirmation | Engineer | Date | Resolution |
|---|---|---|---|---|---|---|---|---|
| F-01 (CDC review 2026-12-23, reopened) | Low | Same source synchronized twice in one domain | m_qspi_async_fifo.sv at `188b3bd` | fix RTL | Fix RTL | Nguyen Quan (user, in chat) | 2026-12-28 | fixed in `2211bd3`; the waiver of 2026-12-23 is no longer needed |

The waiver of 2026-12-23 ended "if new logic combines both copies in one decision". The SCLK wait did so: `w_rx_wait_full`
combined `i_rx_full`, from the copy inside the shared FIFO, with level flags from the second copy. The combination could only
hold SCLK too long, never release it too early, so it was not a functional error.

Fix: each pointer has one synchronizer in the wrapper, and all users of the destination domain take the same copy. The same
applies to the target CS. Two copies can then not disagree. The equality proofs of both modules and the test results are in
`syn/SYN_REPORT_2026-12-28_r4.md` and `verification/sim/req_2026-12-28_r4/summary.txt`.

F-02 of the CDC review stays waived under its condition on the CS-to-SCLK time.

## 5. Open points

| Point | Owner |
|---|---|
| Run a commercial CDC and RDC tool with this SDC before tapeout | Verification |
