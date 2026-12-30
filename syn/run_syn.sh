#!/bin/sh
# Map m_qspi to a standard-cell library and check delay and logic depth (BUG-038..BUG-041).
# usage: sh run_syn.sh <def|xip|max> <output dir> [-r <rtl dir>] [-a <0|1|2>]
#   def  default parameters
#   xip  XIP window of 16 MiB
#   max  XIP window, AXI 64-bit address / 128-bit data / 16-bit ID, 16 CS, FIFO depth 64
#   -r   take the RTL from <rtl dir> (default ../rtl), for example an older copy
#   -a   PARA_ASIL_TARGET: 0 none (default), 1 ASIL B set. The second sampler is kept as section 17.3 asks.
# Environment: QSPI_LIB     Liberty file (default: gscl45nm.lib of 023_USB20_Controller, read only)
#              QSPI_PERIOD  clock period limit in ps (default 1667, 600 MHz)
#              QSPI_STAGES  largest number of cells on a path (default 15)
#              PYTHON       Python 3 (default python)
# Needs yosys with the slang plugin in PATH. The result is a pre-layout estimate: cell delays from
# Liberty with pin loads, no wire load, no clock tree, no process corners.
# Exit: 0 pass, 1 over a limit, 2 the flow could not run.
HERE=$(cd "$(dirname "$0")" && pwd); WS=$HERE/../..; RTL=$HERE/../rtl
CFG=$1; OUT=$2; ASIL=; shift 2
while [ $# -gt 0 ]; do case "$1" in -r) RTL=$2; shift 2 ;; -a) ASIL=$2; shift 2 ;; *) echo "unknown option $1"; exit 2 ;; esac; done
if command -v cygpath > /dev/null 2>&1; then
  WS=$(cygpath -m "$WS"); RTL=$(cygpath -m "$RTL"); HERE=$(cygpath -m "$HERE")
fi
LIB=${QSPI_LIB:-$WS/023_USB20_Controller/syn/pdk_freepdk45/gscl45nm.lib}
XIP="-G PARA_XIP_SIZE_BYTES=32'h01000000"
case "$CFG" in
  def) GP="" ;;
  xip) GP="$XIP" ;;
  max) GP="$XIP -G PARA_AXI_ADDR_W=64 -G PARA_AXI_DATA_W=128 -G PARA_AXI_ID_W=16 -G PARA_NUM_CS=16 -G PARA_FIFO_DEPTH=64" ;;
  *) echo "unknown configuration $CFG"; exit 2 ;;
esac
command -v yosys > /dev/null 2>&1 || { echo "yosys not found in PATH"; exit 2; }
[ -f "$LIB" ] || { echo "Liberty file not found: $LIB"; exit 2; }
mkdir -p "$OUT/tmp"; rm -f "$OUT/net.json"
# Yosys on Windows cannot write to a path such as /c/out.
! command -v cygpath > /dev/null 2>&1 || OUT=$(cygpath -m "$OUT")
# The delivered filelist is the only source list; ../../ in it is the repository root.
FILES=$(tr -d '\r' < "$RTL/filelist.f" | sed '/^ *#/d;/^ *\/\//d;/\.sv/!d' | sed "s|^\.\./\.\./|$WS/|;t;s|^|$RTL/|")
# Two equal registers with equal inputs would be merged: the flops of the second sampler are kept.
KEEP=; case "$ASIL" in 1|2) KEEP="proc
flatten
setattr -set keep 1 c:*u_capture_dup* t:*dff* %i
select -assert-min 1 c:*u_capture_dup*u_rx_sampler_dup* t:*dff* %i" ;; esac
# ABC balances the logic twice (if -g): after one pass the lockstep copies still leave paths that
# are fast enough but consist of long chains of small cells. For the same reason the mapping uses one
# round of area recovery (-F 1) and not four, which costs about 0.5 % area.
cat > "$OUT/syn.ys" <<Y
plugin -i slang
read_slang --top m_qspi ${ASIL:+-G PARA_ASIL_TARGET=$ASIL} $GP -D VLSIT_SYNTHESIS --keep-hierarchy $(echo $FILES)
hierarchy -check -top m_qspi
$KEEP
synth -flatten -top m_qspi -run begin:check
opt -full
dfflibmap -liberty $LIB
abc -liberty $LIB -D ${QSPI_PERIOD:-1667} -script "+strash;&get,-n;&fraig,-x;&put;scorr;dc2;strash;if,-g,-K,6;strash;if,-g,-K,6;strash;dch;&get,-n;&nf,-F,1,{D};&put;buffer,-p,-c,-N,12;upsize,{D};dnsize,{D};stime,-p"
opt_clean -purge
stat -liberty $LIB
write_json $OUT/net.json
Y
# Each run has its own temporary folder, so parallel runs do not touch each other's ABC files.
T=$OUT/tmp; command -v cygpath > /dev/null 2>&1 && T=$(cygpath -w "$T")
TMP=$T TEMP=$T TMPDIR=$OUT/tmp yosys -Q -l "$OUT/syn.log" "$OUT/syn.ys" > /dev/null 2>&1
[ -f "$OUT/net.json" ] || { echo "synthesis failed: $(grep -m1 ERROR "$OUT/syn.log")"; exit 2; }
"${PYTHON:-python}" "$HERE/sta.py" "$OUT/net.json" "$LIB" "${QSPI_PERIOD:-1667}" "${QSPI_STAGES:-15}" -top 5 -v > "$OUT/sta.txt" 2>&1
grep "^RESULT" "$OUT/sta.txt" || { tail -2 "$OUT/sta.txt"; exit 2; }
grep -q "^RESULT: PASS" "$OUT/sta.txt"
