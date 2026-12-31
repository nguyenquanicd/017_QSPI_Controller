#!/bin/sh
# Run the BUG-001..BUG-055 testcases with Icarus Verilog (iverilog/vvp in PATH).
# usage: sh run_bug_tests.sh [TC ...] [-o <output dir>] [-r <rtl dir> -old]
#   default: all testcases on ../../rtl, output ./out
#   -r <dir>  take the m_qspi*.sv files from <dir> (for example an unmodified copy)
#   -a <n>    safety level PARA_ASIL_TARGET of the top bench, the scan check and the timing, default 0
#   -old      build the unit benches with OLD_RTL (pre-BUG-007 port lists) for fail-before runs
# Controller engine bench: TC_INVALID_CMD TC_CMD_ONLY TC_WRITE_MODES TC_TX_UNDERFLOW TC_PHASE_EDGE
#   TC_WORD_LEN TC_RX_OVERFLOW TC_UNDERFLOW_EDGE TC_RX_STALL TC_IDLE_CPOL TC_ILLEGAL_ENC TC_CS_GLITCH
# Target engine bench: TC_TGT_TX_ORDER TC_TGT_FALSE_TXERR TC_TGT_PARTIAL TC_TGT_EVENTS
# Top bench: TC_TOP_FLUSH TC_TOP_ERR_CLASS TC_TOP_ROLE_VETO TC_TOP_XIP_EVENTS TC_TOP_XIP_STALL
#   TC_TOP_XIP_CFG TC_TOP_XIP_TGTCS TC_TOP_STATUS TC_TOP_TGT_ERR TC_TOP_TGT_EVENTS
#   TC_TOP_TGT_CLKSEL TC_TOP_HEAD_RACE TC_TOP_PARAM (expects an elaboration error)
#   TC_TOP_TGT_LATE_RST TC_TOP_CMD_ORDER TC_TOP_AXI_RST TC_TOP_APB_RST TC_TOP_TGT_FAULT
#   TC_TOP_TGT_EN_EDGE
#   TC_TOP_XIP_CDC TC_TOP_CTRL_CDC (built with cdc_jitter_cells.sv in place of VLSIT_CELL_SYNC_2FF_RN)
# Structural checks: TC_CDC_SYNC_CELLS (no plain-flop synchroniser), TC_NO_LATCH (no latch),
#   TC_TIMING_600 (syn/run_syn.sh: 600 MHz and 15 cells per path, needs yosys and Python),
#   TC_DCLS_STRUCT (dcls_check.py, only with -a 1 and 2: each lockstep region has one clock, no
#   synchroniser and no latch, and its inputs come from flops or ports of that clock),
#   TC_SDC_PERIODS (constraints/m_qspi.sdc loaded by sdc_check.tcl with tclsh),
#   TC_AFIFO_PIN (checked-out 001_AsyncGrayFIFO commit equals the pin in rtl/filelist.f)
# FIFO contract bench: TC_AFIFO_CONTRACT (m_qspi_async_fifo semantics QSPI relies on)
HERE=$(cd "$(dirname "$0")" && pwd)
RTL=$HERE/../../rtl
WS=$HERE/../../..
OUT=$HERE/out
TCS=""
DEF=""; ASIL=0
while [ $# -gt 0 ]; do
  case "$1" in
    -o) OUT=$2; shift 2 ;;
    -r) RTL=$2; shift 2 ;;
    -sdc) SDC_ARG=$2; shift 2 ;;
    -a) ASIL=$2; shift 2 ;;
    -old) DEF="-DOLD_RTL"; shift ;;
    *) TCS="$TCS $1"; shift ;;
  esac
done
ENG_TCS="TC_INVALID_CMD TC_CMD_ONLY TC_WRITE_MODES TC_TX_UNDERFLOW TC_PHASE_EDGE TC_WORD_LEN \
 TC_RX_OVERFLOW TC_UNDERFLOW_EDGE TC_RX_STALL TC_IDLE_CPOL TC_ILLEGAL_ENC TC_CS_GLITCH"
TGT_TCS="TC_TGT_TX_ORDER TC_TGT_FALSE_TXERR TC_TGT_PARTIAL TC_TGT_EVENTS"
TOP_TCS="TC_TOP_FLUSH TC_TOP_ERR_CLASS TC_TOP_ROLE_VETO TC_TOP_XIP_EVENTS TC_TOP_XIP_STALL \
 TC_TOP_XIP_CFG TC_TOP_XIP_TGTCS TC_TOP_STATUS TC_TOP_TGT_ERR TC_TOP_TGT_EVENTS \
 TC_TOP_TGT_CLKSEL TC_TOP_HEAD_RACE TC_TOP_PARAM TC_TOP_XIP_CDC TC_TOP_CTRL_CDC TC_TOP_SCAN \
 TC_TOP_ID TC_TOP_BUSY TC_TOP_XIP_ABYTES TC_TOP_IRQ_INJ TC_TOP_TGT_LATE_RST TC_TOP_CMD_ORDER \
 TC_TOP_AXI_RST TC_TOP_APB_RST TC_TOP_TGT_FAULT TC_TOP_TGT_EN_EDGE"
STRUCT_TCS="TC_CDC_SYNC_CELLS TC_NO_LATCH TC_SDC_PERIODS TC_AFIFO_PIN TC_FILELIST TC_SCAN_CONTROL \
 TC_TIMING_600"
FIFO_TCS="TC_AFIFO_CONTRACT"
SDC=$HERE/../../constraints/m_qspi.sdc
[ "$ASIL" = 0 ] || STRUCT_TCS="$STRUCT_TCS TC_DCLS_STRUCT"
[ -z "$TCS" ] && TCS="$ENG_TCS $TGT_TCS $TOP_TCS $FIFO_TCS $STRUCT_TCS"
[ -n "$SDC_ARG" ] && SDC=$SDC_ARG
mkdir -p "$OUT"
AFIFO="$WS/000_Common/rtl_lib/m_vlsit_afifo_cell_sync.sv $WS/000_Common/rtl_cells/VLSIT_CELL_SYNC_2FF_RN.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_mem.sv $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_sync.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_rd.sv $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_wr.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_top.sv"
# An RTL copy without scan ports (before BUG-043) is built with NO_SCAN.
grep -q i_scan_mode "$RTL/m_qspi.sv" || DEF="$DEF -DNO_SCAN"
# One whose target engine synchronizes CS itself (before 2026-12-28) is built with NO_CS_APB.
grep -q i_cs_active_apb "$RTL/m_qspi_target_engine.sv" || DEF="$DEF -DNO_CS_APB"
# An RTL copy without the RX sample delay (specification 0.19 and older) is built with NO_RX_DELAY.
grep -q i_rx_low "$RTL/m_qspi_controller_engine.sv" || DEF="$DEF -DNO_RX_DELAY"
# One without commands that have no opcode is built with NO_PLAIN_SPI.
grep -q i_cmd_no_opcode "$RTL/m_qspi_controller_engine.sv" || DEF="$DEF -DNO_PLAIN_SPI"
# One without FIFO levels, DMA requests and SCLK wait is built with NO_DMA.
grep -q o_dma_tx_req "$RTL/m_qspi.sv" || DEF="$DEF -DNO_DMA"
# One without the module m_qspi_serial_core (before 2026-12-29) is built with NO_SER_CORE.
[ -f "$RTL/m_qspi_serial_core.sv" ] || DEF="$DEF -DNO_SER_CORE"
# One without the safety parameter (specification 0.20 and older) is built with NO_ASIL.
AG=""
if grep -q PARA_ASIL_TARGET "$RTL/m_qspi.sv"; then DEF="$DEF -DASIL=$ASIL"; AG="-G PARA_ASIL_TARGET=$ASIL"
else DEF="$DEF -DNO_ASIL"; fi
CSR=$HERE/../../rtl/csr; [ -d "$RTL/csr" ] && CSR=$RTL/csr
# Top-level file set: shared cells and libraries, the AFIFO, then every m_qspi*.sv and the CSR.
TOP_FILES="$(ls "$WS"/000_Common/rtl_cells/*.sv "$WS"/000_Common/rtl_lib/*.sv) \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_mem.sv $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_sync.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_rd.sv $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_wr.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_top.sv $(ls "$RTL"/m_qspi*.sv) \
 $CSR/m_vlsit_csr_sync.sv $CSR/m_vlsit_csr_qspi.sv"
# TC_TOP_XIP_CDC replaces the synchroniser cell with the CDC jitter model (BUG-015).
JIT_FILES="$(echo $TOP_FILES | tr ' ' '\n' | grep -v '/VLSIT_CELL_SYNC_2FF_RN.sv$' | tr '\n' ' ') $HERE/cdc_jitter_cells.sv"
STATUS=0
for TC in $TCS; do
  LOG="$OUT/$TC.log"
  case " $TGT_TCS " in *" $TC "*) BENCH=tgt ;; *)
    case " $TOP_TCS " in *" $TC "*) BENCH=top ;; *)
      case " $FIFO_TCS " in *" $TC "*) BENCH=fifo ;; *) BENCH=eng ;; esac ;; esac ;; esac
  if [ "$TC" = "TC_CDC_SYNC_CELLS" ]; then
    # BUG-033: every clock-domain synchroniser is a VLSIT_CELL_SYNC_* library cell; a flop chain
    # written as "<name>_sync_1 <= <signal>" in RTL is reported.
    grep -nE "_sync_?[12][a-z_]* *<= *[a-zA-Z~]" "$RTL"/m_qspi*.sv | grep -v "<= *1'b" > "$LOG" 2>&1
    if [ -s "$LOG" ]; then R="TEST $TC FAIL ($(wc -l < "$LOG") plain-flop synchroniser stage(s))"
    else R="TEST $TC PASS"; fi
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_NO_LATCH" ]; then
    # BUG-036: no latch cell and no always_latch in the IP RTL.
    grep -nE "VLSIT_CELL_LAT_|always_latch" "$RTL"/m_qspi*.sv > "$LOG" 2>&1
    if [ -s "$LOG" ]; then R="TEST $TC FAIL ($(wc -l < "$LOG") latch reference(s))"
    else R="TEST $TC PASS"; fi
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_AFIFO_PIN" ]; then
    # BUG-037: the shared AFIFO in use must be the commit QSPI was verified with.
    PIN=$(sed -n 's/^[#/]* DEPENDENCY 001_AsyncGrayFIFO \([0-9a-f]*\).*/\1/p' "$RTL/filelist.f" | tr -d '\r')
    CUR=$(git -C "$WS/001_AsyncGrayFIFO" rev-parse HEAD 2>/dev/null)
    { echo "pin: ${PIN:-none}"; echo "checked out: ${CUR:-unknown}"; } > "$LOG"
    if [ -z "$PIN" ]; then R="TEST $TC FAIL (no 001_AsyncGrayFIFO pin in rtl/filelist.f)"
    elif [ -z "$CUR" ]; then R="TEST $TC FAIL (001_AsyncGrayFIFO commit unknown)"
    else case "$CUR" in "$PIN"*) R="TEST $TC PASS" ;;
      *) R="TEST $TC FAIL (AFIFO $CUR differs from pin $PIN: run TC_AFIFO_CONTRACT and the full regression, then update the pin)" ;;
    esac; fi
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_TIMING_600" ]; then
    # BUG-038..BUG-041: no path over 1667 ps or 15 cells in three configurations (syn/run_syn.sh).
    for C in def xip max; do
      sh "$HERE/../../syn/run_syn.sh" $C "$OUT/$TC.$C" -r "$RTL" ${AG:+-a $ASIL} > "$OUT/$TC.$C.txt" 2>&1 &
    done
    wait
    for C in def xip max; do echo "$C: $(tail -n 1 "$OUT/$TC.$C.txt")"; done > "$LOG"
    if [ "$(grep -c 'RESULT: PASS' "$LOG")" = 3 ]; then R="TEST $TC PASS"
    else R="TEST $TC FAIL ($(tr '\n' ' ' < "$LOG"))"; fi
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_DCLS_STRUCT" ]; then
    F=$TOP_FILES; command -v cygpath > /dev/null 2>&1 && F=$(cygpath -m $TOP_FILES)
    J=$OUT/$TC; command -v cygpath > /dev/null 2>&1 && J=$(cygpath -m "$J")
    cat > "$J.ys" <<Y
plugin -i slang
read_slang --top m_qspi $AG -G PARA_XIP_SIZE_BYTES=32'h01000000 -D VLSIT_SYNTHESIS --keep-hierarchy $(echo $F)
hierarchy -check -top m_qspi
proc
memory_map
simplemap
flatten
write_json $J.json
Y
    { yosys -Q -q "$J.ys" && "${PYTHON:-python}" "$HERE/dcls_check.py" "$J.json" $ASIL; } > "$LOG" 2>&1
    if grep -q '^DCLS_CHECK PASS' "$LOG"; then R="TEST $TC PASS"; else R="TEST $TC FAIL (see $LOG)"; fi
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_FILELIST" ]; then
    # BUG-042: rtl/filelist.f alone elaborates m_qspi, with and without VLSIT_SYNTHESIS.
    FL=$(tr -d '\r' < "$RTL/filelist.f" | sed '/^ *#/d;/^ *\/\//d;/\.sv/!d' | sed "s|^\.\./\.\./|$WS/|;t;s|^|$RTL/|")
    : > "$LOG"; R="TEST $TC PASS"
    for D in "" "-DVLSIT_SYNTHESIS"; do
      iverilog -g2012 $D -s m_qspi -o "$OUT/$TC.vvp" $FL > "$LOG.one" 2>&1 || R="TEST $TC FAIL (${D:-no define}: \
$(grep -c 'referenced .* times' "$LOG.one") modules missing)"
      cat "$LOG.one" >> "$LOG"
    done
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_SCAN_CONTROL" ]; then
    # BUG-043: with i_scan_mode tied to 1 (0), look at the clock and reset of every flop.
    # yosys is a native Windows program there, so it gets native paths.
    F=$TOP_FILES; D=$OUT
    command -v cygpath > /dev/null 2>&1 && { F=$(cygpath -m $TOP_FILES); D=$(cygpath -m "$OUT"); }
    for M in "scan 1" "func 0"; do
      set -- $M; J=$D/$TC.$1
      cat > "$J.ys" <<Y
plugin -i slang
read_slang --top m_qspi $AG -G PARA_XIP_SIZE_BYTES=32'h01000000 -D VLSIT_SYNTHESIS $(echo $F)
hierarchy -check -top m_qspi
proc
memory_map
flatten
connect -set i_scan_mode 1'b$2
opt -full
write_json $J.json
Y
      { yosys -Q -q "$J.ys" && "${PYTHON:-python}" "$HERE/scan_check.py" "$J.json" $1; } > "$J.txt" 2>&1 &
    done
    wait
    cat "$OUT/$TC.scan.txt" "$OUT/$TC.func.txt" > "$LOG"
    if [ "$(grep -c '^SCAN_CHECK .* PASS' "$LOG")" = 2 ]; then R="TEST $TC PASS"
    else R="TEST $TC FAIL (see $LOG)"; fi
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_SDC_PERIODS" ]; then
    tclsh "$HERE/sdc_check.tcl" "$SDC" > "$LOG" 2>&1
    R=$(grep "^TEST $TC" "$LOG")
  elif [ "$TC" = "TC_TOP_PARAM" ]; then
    # Section 8 ranges: a value just outside is rejected by name, both range ends elaborate.
    # Elaborated with the slang front end of yosys: Icarus builds a 2^31-bit vector for depth 1
    # before it reports the error. Four at a time; each writes its verdict to its own file.
    F=$TOP_FILES; command -v cygpath > /dev/null 2>&1 && F=$(cygpath -m $TOP_FILES)
    F=$(echo $F)
    rm -f "$OUT/$TC".[0-9]*; I=0
    for V in "bad AXI_ADDR_W=31" "bad AXI_ADDR_W=65" "bad AXI_DATA_W=16" "bad AXI_DATA_W=48" \
      "bad AXI_DATA_W=256" "bad AXI_ID_W=0" "bad AXI_ID_W=17" "bad AXI_MAX_BURST=0" "bad AXI_MAX_BURST=17" \
      "bad NUM_CS=0" "bad NUM_CS=17" "bad FIFO_DEPTH=1" "bad FIFO_DEPTH=3" "bad FIFO_DEPTH=24" \
      "bad XIP_SIZE_BYTES=32'h80000001 XIP_BASE_ADDR=32'h80000000" \
      ${AG:+"bad ASIL_TARGET=3" "ok ASIL_TARGET=1" "ok ASIL_TARGET=2"} \
      "ok AXI_ADDR_W=32 AXI_DATA_W=32 AXI_ID_W=1 AXI_MAX_BURST=1 NUM_CS=1 FIFO_DEPTH=2" \
      "ok AXI_ADDR_W=64 AXI_DATA_W=128 AXI_ID_W=16 AXI_MAX_BURST=16 NUM_CS=16 FIFO_DEPTH=64" \
      "ok XIP_SIZE_BYTES=32'h80000000 XIP_BASE_ADDR=32'h80000000"; do
      set -- $V; KIND=$1; NAME=${2%%=*}; shift; P=""
      for X in "$@"; do P="$P -G PARA_$X"; done
      I=$((I + 1)); O=$OUT/$TC.$I
      { M=0; yosys -Q -q -m slang -p "read_slang --top m_qspi $P -D VLSIT_SYNTHESIS $F" > "$O.one" 2>&1 || M=1
        if [ $KIND = bad ]; then
          [ $M = 1 ] && grep -q "unknown module 'm_qspi_illegal_para_$(echo $NAME | tr 'A-Z' 'a-z')'" "$O.one" && M=ok
        else [ $M = 0 ] && M=ok; fi
        if [ $M = ok ]; then echo "$KIND $*: as expected"
        else echo "$KIND $*: WRONG"; head -5 "$O.one"; fi > "$O.txt"; } &
      [ $((I % 4)) = 0 ] && wait
    done
    wait
    cat "$OUT/$TC".[0-9]*.txt > "$LOG"; N=$((I - $(grep -c 'as expected$' "$LOG")))
    if [ $N = 0 ]; then R="TEST $TC PASS"; else R="TEST $TC FAIL ($N parameter sets, see $LOG)"; fi
    echo "$R" >> "$LOG"
  else
    case $BENCH in
      fifo) # The smallest, the default and the largest synthesised depth (BUG-039 local storage).
           for D in 2 64 16; do
             iverilog -g2012 -P tb_qspi_afifo_contract.DEPTH=$D -s tb_qspi_afifo_contract \
               -o "$OUT/$TC.vvp" "$HERE/tb_qspi_afifo_contract.sv" $AFIFO \
               $(ls "$RTL"/m_qspi_async_fifo.sv "$RTL"/m_qspi_fifo_mem.sv 2>/dev/null) >> "$LOG" 2>&1
             [ $D = 16 ] || vvp -n "$OUT/$TC.vvp" +TC=$TC.D$D >> "$LOG" 2>&1
           done ;;
      tgt) iverilog -g2012 $DEF -s tb_qspi_tgt_engine_bugs -o "$OUT/$TC.vvp" "$HERE/tb_qspi_tgt_engine_bugs.sv" \
             $AFIFO $WS/000_Common/rtl_cells/VLSIT_CELL_SYNC_2FF_SN.sv \
             $WS/000_Common/rtl_cells/VLSIT_CELL_MUX2.sv $(ls "$RTL"/m_qspi_async_fifo.sv "$RTL"/m_qspi_fifo_mem.sv 2>/dev/null) "$RTL/m_qspi_target_engine.sv" > "$LOG" 2>&1 ;;
      top) F="$TOP_FILES"; case "$TC" in TC_TOP_XIP_CDC|TC_TOP_CTRL_CDC) F="$JIT_FILES" ;; esac
           iverilog -g2012 $DEF -I "$HERE/../env" -s tb_qspi_top_bugs -o "$OUT/$TC.vvp" "$HERE/tb_qspi_top_bugs.sv" \
             $F > "$LOG" 2>&1 ;;
      *)   iverilog -g2012 $DEF -s tb_qspi_ctrl_engine_bugs -o "$OUT/$TC.vvp" "$HERE/tb_qspi_ctrl_engine_bugs.sv" \
             $(ls "$RTL"/m_qspi_controller_engine.sv "$RTL"/m_qspi_rx_sampler.sv 2>/dev/null) > "$LOG" 2>&1 ;;
    esac
    vvp -n "$OUT/$TC.vvp" +TC=$TC >> "$LOG" 2>&1
    R=$(grep "^TEST $TC " "$LOG")
    grep -q "^TEST $TC\.D.* FAIL" "$LOG" && R="TEST $TC FAIL (another FIFO depth, see $LOG)"
  fi
  [ -z "$R" ] && R="TEST $TC FAIL (no result, see $LOG)"
  echo "$R"
  case "$R" in *PASS*) ;; *) STATUS=1 ;; esac
done
exit $STATUS
