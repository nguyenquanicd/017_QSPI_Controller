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
| **Weighted** | **20.5** | **1.78** | **Verdict: Conditional** |
