# QSPI synthesis report 2026-12-31

Pre-layout estimate of `m_qspi` for the three values of `PARA_ASIL_TARGET`: 0 (default, none), 1 (ASIL B set) and 2 (ASIL D set),
RTL of specification 0.23. It replaces the values of `SYN_REPORT_2026-12-30.md`. The flow is unchanged; the report
`SYN_REPORT_2026-12-28.md` explains the method, the tools and the limits. It is not a sign-off: there is no wire load, clock
tree, process corner or scan insertion.

## Timing

Limits: 1667 ps (600 MHz) and 15 cells. Each cell shows the worst delay and the largest number of cells between flops of the same
clock; they can belong to different paths. Paths from inputs, to outputs and from other clocks were also checked.

| `PARA_ASIL_TARGET` | Configuration | `i_clk_serial` | `i_clk_apb` | `i_clk_axi` | `i_clk_spi_tgt` | Over a limit |
|---|---|---|---|---|---|---|
| 0 | Default | 1157 ps / 14 | 1040 ps / 10 | 730 ps / 10 | 973 ps / 11 | 0 |
| 0 | XIP window 16 MiB | 1140 ps / 12 | 1121 ps / 13 | 869 ps / 12 | 931 ps / 10 | 0 |
| 0 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1154 ps / 12 | 1036 ps / 12 | 1083 ps / 12 | 936 ps / 10 | 0 |
| 1 | Default | 1284 ps / 14 | 1103 ps / 13 | 946 ps / 11 | 1014 ps / 11 | 0 |
| 1 | XIP window 16 MiB | 1249 ps / 14 | 1130 ps / 13 | 1021 ps / 15 | 988 ps / 11 | 0 |
| 1 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1238 ps / 14 | 1085 ps / 14 | 1089 ps / 15 | 920 ps / 11 | 0 |
| 2 | Default | 1229 ps / 14 | 1103 ps / 15 | 956 ps / 12 | 988 ps / 11 | 0 |
| 2 | XIP window 16 MiB | 1290 ps / 15 | 1074 ps / 14 | 990 ps / 14 | 981 ps / 11 | 0 |
| 2 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1277 ps / 14 | 1126 ps / 14 | 1151 ps / 15 | 1030 ps / 12 | 0 |

The number of cells has no margin with values 1 and 2: several paths have 15 cells. The result also depends on the mapping. An
earlier version of this RTL passed with 15 cells, and after a change in other modules two paths of the controller engine, whose
logic was the same, had 16 cells. Both were shortened in the RTL and the limit was kept: the late events now join after the
selection of the RX delay line, and the shift of a received unit has no multiplexer behind it. After any RTL change all nine
builds have to be checked again.

## Area

| `PARA_ASIL_TARGET` | Configuration | Flops | Cells | Area (µm²) | Compared with value 0 |
|---|---|---|---|---|---|
| 0 | Default | 4 374 | 22 428 | 82 884 | reference |
| 0 | XIP window 16 MiB | 5 969 | 29 135 | 111 310 | reference |
| 0 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 14 711 | 75 668 | 272 717 | reference |
| 1 | Default | 7 613 | 36 873 | 150 474 | **+81.5 %** |
| 1 | XIP window 16 MiB | 9 976 | 48 011 | 198 803 | **+78.6 %** |
| 1 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 20 597 | 104 320 | 392 224 | **+43.8 %** |
| 2 | Default | 9 210 | 41 279 | 174 877 | **+111.0 %** |
| 2 | XIP window 16 MiB | 11 575 | 52 586 | 223 378 | **+100.7 %** |
| 2 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 22 263 | 107 378 | 418 507 | **+53.5 %** |

The safety analysis 0.4 assumed +64 % for the ASIL B set and +82 % for the ASIL D set. The real sizes have to go into the
analysis; its scores stay estimates until then.

## Lint and rule check

| Check | Result |
|---|---|
| Verilator on `rtl/filelist.f` with `VLSIT_SYNTHESIS`, the synthesized view, values 0, 1 and 2 | 0 errors, 4 warnings, the same as before |
| Verilator on `rtl/filelist.f`, the simulation view, values 0, 1 and 2 | 0 errors, 21 warnings, the same as before |
| `vlsit_rtl_check.py check` on `rtl/*.sv` and `rtl/csr/*.sv` | 0 errors, 19 warnings, the same as before |

16 rule warnings are in the generated register files, which are not edited by hand. The other 3 are R-100 for the fail-stop flags
of `m_qspi_fault`: only a reset clears them, which section 18.2 of the specification requires.

## Proof that values 0 and 1 are unchanged

Equivalence check with Yosys of the complete `m_qspi` against commit `5f43b26` (`93a5ff7` before the history of `main` was rewritten on 2026-12-30; same content). Modules whose files are unchanged are black boxes:
every connection to them is compared, their content is not. Value 2 has no reference to compare with.

| `PARA_ASIL_TARGET` | Configuration | Compared points | Not proven |
|---|---|---|---|
| 0 | Default | 2 857 | 0 |
| 0 | XIP window 16 MiB | 2 864 | 0 |
| 0 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 3 373 | 0 |
| 1 | Default | 7 301 | 0 |
| 1 | XIP window 16 MiB | 7 323 | 0 |
| 1 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 8 892 | 0 |
