# QSPI synthesis report 2026-12-30

Pre-layout estimate of `m_qspi` with the safety mechanisms of specification 0.22: `PARA_ASIL_TARGET` 0 (default, none) and 1
(ASIL B set). It replaces the timing and area values of `SYN_REPORT_2026-12-29.md`. The report `SYN_REPORT_2026-12-28.md`
explains the method, the source list, the tools and the limits, which are unchanged. It is not a sign-off: there is no wire
load, clock tree, process corner or scan insertion. Value 2 (ASIL D set) is not in the RTL yet.

## Change of the flow

`run_syn.sh` has a new option `-a <value>` for `PARA_ASIL_TARGET`, and two changes in the ABC script: a second `if -g` balance
pass before the technology mapping, and one round of area recovery in the mapping (`&nf -F 1`) and not four. The mapper relaxes
every path to the delay of the slowest path of the whole design to save area. With the safety logic this built chains of 16 and
17 small cells on paths that need only 1000 to 1250 ps. The change costs about 0.5 % area. The limits are the same as before:
1667 ps (600 MHz) and 15 cells. The second pad sampler has a `keep` attribute, so that synthesis does not merge it with the first.

## Timing

Worst delay and largest number of cells between flops of the same clock. Paths from inputs, to outputs and from other clocks
were also checked; none is over a limit.

| `PARA_ASIL_TARGET` | Configuration | `i_clk_serial` | `i_clk_apb` | `i_clk_axi` | `i_clk_spi_tgt` | Over a limit |
|---|---|---|---|---|---|---|
| 0 | Default | 1101 ps / 13 | 1045 ps / 10 | 816 ps / 10 | 950 ps / 10 | 0 |
| 0 | XIP window 16 MiB | 1090 ps / 12 | 1233 ps / 12 | 863 ps / 12 | 996 ps / 11 | 0 |
| 0 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1065 ps / 12 | 1087 ps / 12 | 1069 ps / 12 | 1013 ps / 12 | 0 |
| 1 | Default | 1242 ps / 15 | 1071 ps / 14 | 946 ps / 12 | 1004 ps / 11 | 0 |
| 1 | XIP window 16 MiB | 1227 ps / 15 | 1076 ps / 14 | 1013 ps / 13 | 981 ps / 12 | 0 |
| 1 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1301 ps / 14 | 1073 ps / 14 | 1166 ps / 14 | 915 ps / 11 | 0 |

The worst delay and the largest number of cells can belong to different paths. With value 1 the serial domain has paths of 15
cells in two configurations, so there is no margin in the number of cells.

## Area

| `PARA_ASIL_TARGET` | Configuration | Flops | Cells | Area (µm²) | Compared with |
|---|---|---|---|---|---|
| 0 | Default | 4 373 | 21 466 | 82 501 | +0.3 % to 2026-12-29, flops +83 |
| 0 | XIP window 16 MiB | 5 968 | 29 085 | 111 940 | +0.4 % to 2026-12-29, flops +83 |
| 0 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 14 710 | 73 163 | 272 970 | -1.6 % to 2026-12-29, flops +83 |
| 1 | Default | 7 611 | 36 186 | 150 686 | **+82.6 %** to value 0 |
| 1 | XIP window 16 MiB | 9 974 | 47 415 | 199 131 | **+77.9 %** to value 0 |
| 1 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 20 595 | 100 365 | 391 766 | **+43.5 %** to value 0 |

Value 0 has 83 flops more than on 2026-12-29. 82 are the fields of the safety registers in the generated register file (key 16,
injection select 18, two watchdog limits of 24 bits). With value 0 their addresses are unmapped, so they keep their reset
value, but synthesis does not see this and keeps the flops. One flop is `reg_delay_zero` of the engine, which shortens a path.
The rest of the difference comes from the mapping script. The safety analysis 0.4 assumed +64 % for the ASIL B set. The real sizes have to go into the analysis; its scores stay estimates until then.

## Lint and rule check

| Check | Result |
|---|---|
| Verilator on `rtl/filelist.f` with `VLSIT_SYNTHESIS`, the synthesized view, values 0 and 1 | 0 errors, 4 warnings, the same as before |
| Verilator on `rtl/filelist.f`, the simulation view, values 0 and 1 | 0 errors, 21 warnings, the same as before |
| `vlsit_rtl_check.py check` on `rtl/*.sv` and `rtl/csr/*.sv` | 0 errors, 19 warnings |

16 of the 19 rule warnings are in the generated register files (15 missing comments, 1 number without a name). These files are not
edited by hand. The other 3 are R-100 for the fail-stop flags of `m_qspi_fault`: they are set and cleared only by a
reset, which section 18.2 of the specification requires.

## Proof that value 0 is unchanged

Equivalence check with Yosys of the complete `m_qspi` with `PARA_ASIL_TARGET` 0 against commit `c187146` (`357d922` before the history of `main` was rewritten; same content). Modules whose files are
unchanged are black boxes: every connection to them is compared, their content is not.

| Configuration | Compared points | Not proven |
|---|---|---|
| Default | 2 840 | 0 |
| XIP window 16 MiB | 2 840 | 0 |
| Largest | 3 519 | 0 |
