#!/bin/bash
# Experiment E: repeat the multi-party latency runs with a larger emulator packet queue
# (netem limit 100000 instead of the default 1000). About 35 minutes.
set -u
cd ~/MP-SPDZ || { echo "MP-SPDZ folder not found"; exit 1; }
source ~/r2_scripts/common.sh
OUT=~/MP-SPDZ/r2_runs/partycount_biglimit; mkdir -p "$OUT"
git rev-parse --short HEAD > "$OUT/mpspdz_commit.txt" 2>/dev/null
[ -f Player-Data/P9.pem ] || Scripts/setup-ssl.sh 10
sudo -v || exit 1
( while true; do sudo -n true; sleep 50; done ) 2>/dev/null & KEEP=$!
trap 'kill $KEEP 2>/dev/null; pkill -f mascot-party 2>/dev/null; sudo tc qdisc del dev lo root 2>/dev/null; echo "Latency removed."' EXIT
for P in batched_10000 batched_B100_10000; do ./compile.py -n $P > "$OUT/compile_$P.txt" 2>&1; done
# n:B:latency(ms):time limit(s)
CONFIGS="3:100:50:400 5:100:25:600 5:100:50:800 10:50:25:1200 10:100:25:1200 10:100:50:1500"
for C in $CONFIGS; do
  IFS=: read N B L LIM <<< "$C"
  if [ "$B" = 50 ]; then PROG=batched_10000; else PROG=batched_B100_10000; fi
  sudo tc qdisc del dev lo root 2>/dev/null
  sudo tc qdisc add dev lo root netem delay ${L}ms limit 100000
  tc qdisc show dev lo > "$OUT/netem_setting_n${N}_B${B}_${L}ms.txt"
  for RUN in 1 2 3; do
    run_one "$OUT/pcbig_mascot_n${N}_M10000_B${B}_lat${L}ms_run${RUN}.txt" $N $PROG $LIM "n=${N} B=${B} ${L} ms run ${RUN}"
  done
done
echo "Experiment E finished: $(date)"
