#!/bin/bash
# Experiment A (version 2: time limit and automatic retry per run; finished runs are kept).
set -u
cd ~/MP-SPDZ || { echo "MP-SPDZ folder not found"; exit 1; }
source ~/r2_scripts/common.sh
OUT=~/MP-SPDZ/r2_runs/latency; mkdir -p "$OUT"
git rev-parse --short HEAD > "$OUT/mpspdz_commit.txt" 2>/dev/null
echo "MP-SPDZ commit: $(cat "$OUT/mpspdz_commit.txt")"
sudo -v || exit 1
( while true; do sudo -n true; sleep 50; done ) 2>/dev/null & KEEP=$!
trap 'kill $KEEP 2>/dev/null; pkill -f mascot-party 2>/dev/null; sudo tc qdisc del dev lo root 2>/dev/null; echo "Latency removed."' EXIT
./compile.py -n baseline_10000 > "$OUT/compile_baseline_10000.txt" 2>&1
./compile.py -n batched_10000  > "$OUT/compile_batched_10000.txt" 2>&1
# latency(ms):limit baseline(s):limit batched(s)
for C in 0:60:60 10:500:120 50:2000:180 100:3600:300; do
  IFS=: read L LBL LBA <<< "$C"
  sudo tc qdisc del dev lo root 2>/dev/null
  [ "$L" -gt 0 ] && sudo tc qdisc add dev lo root netem delay ${L}ms
  tc qdisc show dev lo > "$OUT/netem_setting_${L}ms.txt"
  for RUN in 2 3; do
    run_one "$OUT/mascot_nomerge_BL_n2_M10000_lat${L}ms_run${RUN}.txt" 2 baseline_10000 $LBL "BL ${L} ms run ${RUN}"
    run_one "$OUT/mascot_nomerge_BA_n2_M10000_lat${L}ms_run${RUN}.txt" 2 batched_10000 $LBA "BA ${L} ms run ${RUN}"
  done
done
echo "Experiment A finished: $(date)"
