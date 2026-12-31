#!/bin/sh
# Run the specification tests TEST-001..TEST-032 (tb_qspi.sv) with Icarus Verilog (in PATH).
# usage: sh run_req_tests.sh [-o <output dir>] [-j <parallel runs>] [-s <seed offset>] [-r <rtl dir>]
#                            [-c "<configurations>"] [-t "<tests>"] [-a <PARA_ASIL_TARGET>]
#   -s  added to the seed of every run, so another offset gives another random regression
#   -r  take the m_qspi*.sv files from this folder (an RTL copy, for example a mutant)
#   -a  safety level of the build, default 0; 1 and 2 run the same tests as TEST-022
#   -c  subset of: def wide max min noxip big d2   -t  subset of: 1 2 ... 21, with -a 1 also 23 ... 28, 31, 32, with -a 2 also 29, 30
# Output: <out>/summary.log (date, tool, commit, seeds, one line per run, merged coverage) and one
# log per run. Exit status 0 only when every run passed and no coverage bin is empty (the bin check
# needs the full set, so it is skipped with -c or -t).
HERE=$(cd "$(dirname "$0")" && pwd); RTL=$HERE/../../rtl; RTL_ARG=; OUT=$HERE/out/req; JOBS=8; OFS=0; ASIL=0
CFGS="def wide max min noxip big d2"; TESTS=; FULL=1
while [ $# -gt 0 ]; do case "$1" in
  -o) OUT=$2 ;; -j) JOBS=$2 ;; -s) OFS=$2 ;; -r) RTL_ARG=$2 ;;
  -a) ASIL=$2 ;;
  -c) CFGS=$2; FULL=0 ;; -t) TESTS=$2; FULL=0 ;; *) echo "unknown argument $1"; exit 2 ;; esac; shift 2; done
# With a safety level the fault tests run too. TEST-022 is the set 1 to 20 with that level.
BASE="20 19 17 18 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 21"; [ "$ASIL" = 0 ] || BASE="24 32 25 $BASE 23 26 27 28 31"
[ "$ASIL" != 2 ] || BASE="$BASE 29 30"
[ -n "$TESTS" ] || TESTS=$BASE
mkdir -p "$OUT" || exit 2; OUT=$(cd "$OUT" && pwd); rm -f "$OUT"/*.t*.log "$OUT"/*.vvp "$OUT"/jobs
FILES=$(tr -d '\r' < "$RTL/filelist.f" | grep '\.sv' | while read -r f; do
  b=$(basename "$f"); if [ -n "$RTL_ARG" ] && [ -f "$RTL_ARG/$b" ]; then echo "$RTL_ARG/$b"; else echo "$RTL/$f"; fi; done)

# An RTL copy without the safety parameter (specification 0.20 and older) is built with NO_ASIL.
DEF=; grep -q PARA_ASIL_TARGET "${RTL_ARG:-$RTL}/m_qspi.sv" || DEF=-DNO_ASIL
[ "$ASIL" = 0 ] || DEF="$DEF -DSAFE"
[ "$ASIL" != 2 ] || DEF="$DEF -DSAFE2"

# Configuration: elaboration parameters | clock set | seed | LIGHT (1 = random quarter of the matrices)
config() { case $1 in
  def)   echo "|0|1|0" ;;
  wide)  echo "-Ptb_qspi.AW=40 -Ptb_qspi.DW=64 -Ptb_qspi.IDW=4 -Ptb_qspi.NCS=4 -Ptb_qspi.DEPTH=4|1|2|1" ;;
  max)   echo "-Ptb_qspi.AW=64 -Ptb_qspi.DW=128 -Ptb_qspi.IDW=16 -Ptb_qspi.NCS=16 -Ptb_qspi.DEPTH=64|2|3|1" ;;
  min)   echo "-Ptb_qspi.MAXB=1 -Ptb_qspi.DEPTH=2|3|4|1" ;;
  noxip) echo "-Ptb_qspi.XSIZE=0|0|5|1" ;;
  big)   echo "-Ptb_qspi.XBASE=0 -Ptb_qspi.XSIZE=4294963200|1|6|1" ;;
  d2)    echo "-Ptb_qspi.DEPTH=2|1|7|1" ;; esac; }   # window 0 to 4 GiB - 4 KiB, TEST-017 only
for c in $CFGS; do
  P=$(config $c | cut -d'|' -f1)
  iverilog -g2012 $DEF -I "$HERE/../env" -I "$HERE" $P -Ptb_qspi.ASIL=$ASIL -s tb_qspi -o "$OUT/$c.vvp" "$HERE/tb_qspi.sv" "$HERE"/../env/*.sv $FILES \
    > "$OUT/$c.compile.log" 2>&1 || { echo "COMPILE FAIL $c"; head -5 "$OUT/$c.compile.log"; exit 1; } &
done; wait
for c in $CFGS; do [ -f "$OUT/$c.vvp" ] || exit 1; done
# Tests 20, 19 and 17 come first because their long transfers and slow dividers take longest.
# Tests 1, 5, 6, 18, 19 and 20 run as four parts, one per SPI mode, and tests 19 and 20 have the longest command as a
# fifth part in configuration wide; test 17 has four sections in the full (not LIGHT) set. Tests of the XIP window need XIP.
for t in $TESTS; do for c in $CFGS; do
  [ $c = noxip ] && case $t in 1|3|4|11|15) continue ;; esac
  [ $c = big ] && [ $t != 17 ] && continue
  [ $c = d2 ] && case $t in 18|19|20|23|26|32) ;; *) continue ;; esac   # shortest queue
  config $c | { IFS='|' read -r p k s l; s=$((s + OFS))
    case $t.$l in 1.*|5.*|6.*|18.*|19.*|20.*|24.*|25.*|32.*|17.0) for q in 0 1 2 3; do echo "$c $t $k $s $l $q"; done; case $c.$t in wide.19|wide.20) ;; *) false ;; esac && echo "$c $t $k $s $l 4" ;; *) echo "$c $t $k $s $l -1" ;; esac; }
done; done > "$OUT/jobs"
export OUT
xargs -P "$JOBS" -L 1 sh -c 'L="$OUT/$0.t$1.p$5.log"; timeout 7200 vvp -n "$OUT/$0.vvp" +TEST=$1 +CLK=$2 +SEED=$3 +LIGHT=$4 +PART=$5 > "$L" 2>&1 || echo "RUN ENDED WITH STATUS $?" >> "$L"' < "$OUT/jobs"

S=$OUT/summary.log; cd "$HERE"
{ echo "Specification test regression of m_qspi"
  echo "date      $(date '+%Y-%m-%d %H:%M:%S %z')"
  echo "tool      $(iverilog -V 2>/dev/null | head -1)"
  echo "commit    $(git rev-parse HEAD)"
  D=$(git status --porcelain -- ../../rtl | tr '\n' ' '); [ -n "$D" ] && D="MODIFIED: $D" || D="unchanged from the commit"
  echo "rtl       ${RTL_ARG:-rtl/, $D}"
  echo "bench     sha256 $(cat tb_qspi.sv tb_qspi_safety.svh ../env/*.sv ../env/*.svh | tr -d '\r' | sha256sum | cut -c1-16) (tb_qspi.sv, tb_qspi_safety.svh and verification/env)"
  echo "safety    PARA_ASIL_TARGET = $ASIL"
  echo "seed      offset $OFS; the seed of every run is in its line"
  echo; echo "configuration test part seed clock-set result"
} > "$S"
while read -r c t k s l q; do
  L=$OUT/$c.t$t.p$q.log; R=$(grep '^RESULT' "$L" | cut -d' ' -f3-); [ -n "$R" ] || R="FAIL no result: $(tail -1 "$L" | cut -c1-80)"
  [ $q = -1 ] && q=all
  printf '%-6s TEST-%03d %-4s seed %-3s clk %s  %s\n' $c $t $q $s $k "$R"
  case "$R" in FAIL*) grep 'CHECK FAIL\|SVA-\|TIMEOUT' "$L" | sed 's/^ *CHECK FAIL [0-9]*: //; s/ = .*//; s/ at [0-9]*//' | sort | uniq -c | sort -rn | head -5 | sed 's/^/         /' ;; esac
done < "$OUT/jobs" >> "$S"
echo >> "$S"
cat "$OUT"/*.t*.log | awk '/^COV /{n[$2]+=$3; split($2,f,":"); grp[$2]=f[1]}
  END{for(b in n){t[grp[b]]++; if(n[b]) h[grp[b]]++; else z[b]}
      for(g in t) printf "coverage %-10s %d of %d bins hit\n", g, h[g], t[g] | "sort"; close("sort")
      for(b in z){print "coverage EMPTY BIN " b | "sort"; e++} close("sort"); printf "coverage empty bins %d\n", e}' >> "$S"
NR=$(wc -l < "$OUT/jobs"); NF=$(grep -c '^[a-z]* *TEST-[0-9]* .*FAIL' "$S"); NE=$(sed -n 's/^coverage empty bins //p' "$S")
NV=$(cat "$OUT"/*.t*.log | awk '/^SVA /{a+=$3;b+=$5;c+=$7;r+=$9;p+=$13;m+=$15;d+=$19;q+=$21} END{printf "SVA-001 %d, APB protocol %d, SVA-002/003 %d violations over %d AXI read beats, %d APB transfers, %d SPI commands; SVA-004 %d violations over %d DMA requests",a,b,c,r,p,m,d,q}')
{ echo "checkers  $NV"; [ $FULL = 1 ] || NE=0
  [ "$NF" = 0 ] && [ "$NE" = 0 ] && V=PASS || V=FAIL; echo "TOTAL $V: $NR runs, $NF failed, $NE empty coverage bins"; } >> "$S"
cat "$S"; tail -1 "$S" | grep -q 'TOTAL PASS'
