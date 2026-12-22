#!/bin/sh
# Run the BUG-001..BUG-005 unit testcases with Icarus Verilog (iverilog/vvp in PATH).
# usage: sh run_bug_tests.sh [TC ...] [-o <output dir>]   (default: all testcases, output ./out)
# Testcases: TC_INVALID_CMD TC_CMD_ONLY TC_WRITE_MODES TC_TX_UNDERFLOW (controller engine)
#            TC_TGT_TX_ORDER (target engine with the show-ahead TX FIFO)
HERE=$(cd "$(dirname "$0")" && pwd)
RTL=$HERE/../../rtl
WS=$HERE/../../..
OUT=$HERE/out
TCS=""
while [ $# -gt 0 ]; do
  case "$1" in -o) OUT=$2; shift 2 ;; *) TCS="$TCS $1"; shift ;; esac
done
[ -z "$TCS" ] && TCS="TC_INVALID_CMD TC_CMD_ONLY TC_WRITE_MODES TC_TX_UNDERFLOW TC_TGT_TX_ORDER"
mkdir -p "$OUT"
TGT_FILES="$WS/000_Common/rtl_lib/m_vlsit_afifo_cell_sync.sv $WS/000_Common/rtl_cells/VLSIT_CELL_SYNC_2FF_RN.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_mem.sv $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_sync.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_rd.sv $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_wr.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_top.sv $RTL/m_qspi_async_fifo.sv $RTL/m_qspi_target_engine.sv"
STATUS=0
for TC in $TCS; do
  if [ "$TC" = "TC_TGT_TX_ORDER" ]; then
    iverilog -g2012 -s tb_qspi_tgt_engine_bugs -o "$OUT/$TC.vvp" "$HERE/tb_qspi_tgt_engine_bugs.sv" $TGT_FILES > "$OUT/$TC.log" 2>&1
  else
    iverilog -g2012 -s tb_qspi_ctrl_engine_bugs -o "$OUT/$TC.vvp" "$HERE/tb_qspi_ctrl_engine_bugs.sv" "$RTL/m_qspi_controller_engine.sv" > "$OUT/$TC.log" 2>&1
  fi
  vvp -n "$OUT/$TC.vvp" +TC=$TC >> "$OUT/$TC.log" 2>&1
  R=$(grep "^TEST $TC" "$OUT/$TC.log")
  [ -z "$R" ] && R="TEST $TC FAIL (no result, see $OUT/$TC.log)"
  echo "$R"
  case "$R" in *PASS*) ;; *) STATUS=1 ;; esac
done
exit $STATUS
