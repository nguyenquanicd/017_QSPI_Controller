#!/bin/sh
# Reset-domain simulations of the RDC review (tb_rdc.sv) with Icarus Verilog (in PATH).
# usage: sh run_rdc_sim.sh <output dir> [<folder with a changed m_qspi.sv>]
# The bench environment is a copy of verification/env/tb_qspi_env.svh with one reset per domain.
HERE=$(cd "$(dirname "$0")" && pwd); IP=$HERE/../../..; [ -n "$1" ] || exit 2
mkdir -p "$1"; OUT=$(cd "$1" && pwd); FIX=$2
sed -e 's/clk_ser = 0, rst_n = 1;/clk_ser = 0; reg r_apb = 1, r_axi = 1, r_ser = 1; wire rst_n = r_apb \& r_axi \& r_ser;/' \
    -e 's/\.i_rst_n_apb(rst_n)/.i_rst_n_apb(r_apb)/; s/\.i_rst_n_axi(rst_n)/.i_rst_n_axi(r_axi)/; s/\.i_rst_n_serial(rst_n)/.i_rst_n_serial(r_ser)/' \
    -e '/task do_reset/{s/rst_n = 0;/{r_apb, r_axi, r_ser} = 0;/; s/rst_n = 1;/{r_apb, r_axi, r_ser} = 7;/;}' \
    "$IP/verification/env/tb_qspi_env.svh" > "$OUT/tb_qspi_env.svh"
FILES=$(tr -d '\r' < "$IP/rtl/filelist.f" | grep '\.sv' | while read -r f; do
  if [ -n "$FIX" ] && [ -f "$FIX/$(basename "$f")" ]; then echo "$FIX/$(basename "$f")"; else echo "$IP/rtl/$f"; fi; done)
iverilog -g2012 -I "$OUT" -s tb_rdc -o "$OUT/rdc.vvp" "$HERE/tb_rdc.sv" "$IP"/verification/env/*.sv $FILES > "$OUT/compile.txt" 2>&1 || { cat "$OUT/compile.txt"; exit 1; }
export OUT
printf '%s\n' "+SC=1 +N=6 +SEED=1" "+SC=1 +N=6 +SEED=2" "+SC=1 +N=6 +SEED=3" "+SC=1 +N=6 +SEED=4 +CLK=1" "+SC=1 +N=6 +SEED=5 +CLK=1" \
  "+SC=1 +N=6 +SEED=6 +CLK=3" "+SC=2 +W=0" "+SC=2 +W=1" "+SC=2 +W=2 +SHORT" "+SC=2 +W=3" "+SC=3 +N=40" "+SC=4 +N=40" \
  "+SC=5 +N=30 +TS=20" "+SC=5 +N=30 +TS=40" "+SC=5 +N=30 +TS=80" "+SC=5 +N=30 +TS=80 +ONE" "+SC=6 +N=60" "+SC=7 +N=30" > "$OUT/jobs"
xargs -P 8 -I{} sh -c 'a="{}"; L="$OUT/$(echo $a | tr -d "+= ").log"; timeout 300 vvp -n "$OUT/rdc.vvp" $a +LONG > "$L" 2>&1
  R=$(grep "^RESULT" "$L"); echo "$a | ${R:-NO RESULT} | failing check lines $(grep -c "FAIL" "$L")"' < "$OUT/jobs" | sort > "$OUT/results.txt"
cat "$OUT/results.txt"
