#!/bin/bash
# Code coverage of m_qspi: line/branch, expression, toggle and FSM, measured with Verilator on the
# specification tests (tb_qspi.sv) and the bug tests (tb_qspi_*_bugs.sv).
# usage: bash run_coverage.sh -o <output dir> [-j <parallel runs>] [-s "<seed offsets>"] [-b 0]
#   -s  runs the specification tests once per seed offset (default "0")
#   -b 0  reuses the simulators already built in <output dir>
# Needs verilator_bin (or VERILATOR=<program>) with VERILATOR_ROOT set, g++ and python in PATH
# (or PYTHON=<program>); GXX_PATH=<dir> puts a compiler folder first in PATH for the C++ steps.
# Output: <out>/coverage.txt (tables with and without exclusions, uncovered points, run results).
# Exit status 0 only when every run passed and every coverage type is above 95 % in every module.
HERE=$(cd "$(dirname "$0")" && pwd); command -v cygpath > /dev/null && HERE=$(cygpath -m "$HERE")
RTL=$HERE/../../rtl; OUT=; JOBS=6; SEEDS=0; BUILD=1; VL=${VERILATOR:-verilator_bin}; PY=${PYTHON:-python}
while [ $# -gt 0 ]; do case "$1" in -o) OUT=$2 ;; -j) JOBS=$2 ;; -s) SEEDS=$2 ;; -b) BUILD=$2 ;; *) echo "unknown argument $1"; exit 2 ;; esac; shift 2; done
[ -n "$OUT" ] && [ -n "$VERILATOR_ROOT" ] || { sed -n 4,9p "$0"; exit 2; }
mkdir -p "$OUT" && cd "$OUT" || exit 2; rm -rf dat log; mkdir -p dat log rt
FILES=$(tr -d '\r' < "$RTL/filelist.f" | grep '\.sv' | sed "s|^|$RTL/|"); INC=$VERILATOR_ROOT/include
FLAGS="-std=c++20 -fcoroutines -O1 -DVL_TIME_CONTEXT -DVM_COVERAGE=1 -DVM_SC=0 -DVM_TRACE=0 -DVM_TIMING=1 -I$INC -I$INC/vltstd"
LIBS="-lpthread"; case "$(uname -s)" in MINGW*|MSYS*) LIBS="-static -lpsapi -lbcrypt" ;; esac
# Only the QSPI files count: benches and the shared cell libraries are switched off.
cat > cov.vlt <<'V'
`verilator_config
coverage_off -file "*/tb_*"
coverage_off -file "*/env/*"
coverage_off -file "*/000_Common/*"
coverage_off -file "*/001_AsyncGrayFIFO/*"
V
model() { # <name> <top> <bench file> [parameters]
  local n=$1 top=$2 tb=$3 e=; shift 3; rm -rf "o_$n"; mkdir "o_$n"; [ $top = tb_qspi ] && e=$(ls "$HERE"/../env/*.sv)
  "$VL" --cc --main --timing --coverage-line --coverage-toggle --coverage-expr --coverage-fsm -Wno-fatal -Wno-lint -Wno-style \
    --x-initial unique --output-split 6000 --top-module $top "-I$HERE/../env" "$@" --Mdir "o_$n" "$HERE/$tb" $e cov.vlt $FILES > "o_$n/verilate.log" 2>&1
  ls "o_$n"/*.cpp > /dev/null 2>&1 || { echo "BUILD FAIL $n"; grep -A2 '%Error' "o_$n/verilate.log" | head -6; return 1; }
  ( [ -n "$GXX_PATH" ] && PATH=$GXX_PATH:$PATH; export FLAGS n
    ls "o_$n"/*.cpp | xargs -P 3 -I{} sh -c 'g++ $FLAGS -I"o_$n" -c {} -o "o_$n/$(basename {} .cpp).o"' > "o_$n/gxx.log" 2>&1
    g++ "o_$n"/*.o rt/*.o -o "o_$n/sim.exe" $LIBS >> "o_$n/gxx.log" 2>&1 ) || { echo "BUILD FAIL $n"; grep -m3 error "o_$n/gxx.log"; return 1; }
}
if [ "$BUILD" = 1 ]; then
  ( [ -n "$GXX_PATH" ] && PATH=$GXX_PATH:$PATH; for m in verilated verilated_timing verilated_threads verilated_cov; do g++ $FLAGS -c "$INC/$m.cpp" -o rt/$m.o 2> rt/$m.log & done; wait )
  T=tb_qspi.sv
  ( model def tb_qspi $T; model wide tb_qspi $T -GAW=40 -GDW=64 -GIDW=4 -GNCS=4 -GDEPTH=4; model top tb_qspi_top_bugs tb_qspi_top_bugs.sv ) &
  ( model max tb_qspi $T -GAW=64 -GDW=128 -GIDW=16 -GNCS=16 -GDEPTH=64; model noxip tb_qspi $T -GXSIZE=0; model eng tb_qspi_ctrl_engine_bugs tb_qspi_ctrl_engine_bugs.sv ) &
  ( model big tb_qspi $T -GXBASE=0 -GXSIZE=32\'hFFFFF000; model min tb_qspi $T -GMAXB=1 -GDEPTH=2; model d2 tb_qspi $T -GDEPTH=2; model tgt tb_qspi_tgt_engine_bugs tb_qspi_tgt_engine_bugs.sv ) &
  wait
fi
for m in def wide max min noxip big d2 top eng tgt; do [ -s o_$m/sim.exe ] || { echo "no simulator for $m"; exit 1; }; done
# The configurations, clock sets, seeds and parts are those of run_req_tests.sh.
{ for o in $SEEDS; do for t in 1 5 6 17 18 19 20 2 3 4 7 8 9 10 11 12 13 14 15 16; do
    while read -r c k s l; do
      [ $c = big ] && [ $t != 17 ] && continue; [ $c = d2 ] && [ $t != 18 ] && [ $t != 19 ] && [ $t != 20 ] && continue; [ $c = noxip ] && case $t in 1|3|4|11|15) continue ;; esac
      P=-1; case $t.$l in 1.*|5.*|6.*|18.*|19.*|20.*|17.0) P="0 1 2 3" ;; esac; case $c.$t in wide.19|wide.20) ;; *) false ;; esac && P="0 1 2 3 4"
      for q in $P; do echo "$c s$o.t$t.p$q +TEST=$t +CLK=$k +SEED=$((s + o)) +LIGHT=$l +PART=$q"; done
    done <<< $'def 0 1 0\nwide 1 2 1\nmax 2 3 1\nmin 3 4 1\nnoxip 0 5 1\nbig 1 6 1\nd2 1 7 1'
  done; done
  for x in top:tb_qspi_top_bugs eng:tb_qspi_ctrl_engine_bugs tgt:tb_qspi_tgt_engine_bugs; do
    grep -oE '^ *"TC_[A-Z0-9_]*" *:' "$HERE/${x#*:}.sv" | grep -oE 'TC_[A-Z0-9_]*' | sort -u | sed "s/.*/${x%%:*} & +TC=&/"; done; } > jobs
xargs -P "$JOBS" -L 1 bash -c 'm=$0 n=$1; shift; timeout 1800 "o_$m/sim.exe" "$@" "+verilator+coverage+file+dat/$m.$n.dat" > "log/$m.$n.log" 2>&1 || echo "RUN ENDED WITH STATUS $?" >> "log/$m.$n.log"' < jobs
NR=$(wc -l < jobs); NP=$(grep -lE '^(RESULT|TEST) .*PASS' log/*.log | wc -l)
{ echo "Code coverage of m_qspi"; echo "date      $(date '+%Y-%m-%d %H:%M:%S %z')"; echo "tool      $("$VL" --version)"
  echo "commit    $(git -C "$HERE" rev-parse HEAD)"
  D=$(git -C "$HERE" status --porcelain -- ../../rtl | tr '\n' ' '); [ -n "$D" ] && echo "rtl       MODIFIED: $D" || echo "rtl       unchanged from the commit"
  echo "seeds     offsets $SEEDS"; echo "runs      $NP of $NR passed"; grep -LE '^(RESULT|TEST) .*PASS' log/*.log | sed 's/^/FAILED    /'
  echo; "$PY" "$HERE/cov_report.py" -x "$HERE/cov_exclusions.txt" -g 95 -l "dat/*.dat"; } > coverage.txt
cat coverage.txt; [ "$NP" = "$NR" ] && grep -q '^GOAL PASS' coverage.txt
