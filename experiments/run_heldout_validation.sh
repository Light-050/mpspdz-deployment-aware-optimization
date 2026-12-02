#!/bin/bash
# Experiments B and C (version 2: time limit and automatic retry per run; finished runs are kept).
set -u
cd ~/MP-SPDZ || { echo "MP-SPDZ folder not found"; exit 1; }
source ~/r2_scripts/common.sh
OUT=~/MP-SPDZ/r2_runs/heldout; mkdir -p "$OUT"
git rev-parse --short HEAD > "$OUT/mpspdz_commit.txt" 2>/dev/null
for P in batched_B100_10000 batched_B200_10000 batched_vector_10000; do
  [ -f Programs/Source/$P.mpc ] || { echo "Missing Programs/Source/$P.mpc"; exit 1; }; done
[ -f Player-Data/P4.pem ] || Scripts/setup-ssl.sh 5
sudo -v || exit 1
( while true; do sudo -n true; sleep 50; done ) 2>/dev/null & KEEP=$!
trap 'kill $KEEP 2>/dev/null; pkill -f mascot-party 2>/dev/null; sudo tc qdisc del dev lo root 2>/dev/null; echo "Latency removed."' EXIT
for P in batched_10000 batched_B100_10000 batched_B200_10000 batched_vector_10000; do
  ./compile.py -n $P > "$OUT/compile_$P.txt" 2>&1; done
# n:program:B:latency(ms):time limit(s)
for C in 2:batched_B100_10000:100:25:120 2:batched_B200_10000:200:75:180 3:batched_B100_10000:100:25:150 5:batched_B100_10000:100:35:400; do
  IFS=: read N PROG B L LIM <<< "$C"
  sudo tc qdisc del dev lo root 2>/dev/null; sudo tc qdisc add dev lo root netem delay ${L}ms
  tc qdisc show dev lo > "$OUT/netem_setting_n${N}_B${B}_${L}ms.txt"
  for RUN in 1 2 3; do
    run_one "$OUT/heldout_mascot_n${N}_M10000_B${B}_lat${L}ms_run${RUN}.txt" $N $PROG $LIM "n=${N} B=${B} ${L} ms run ${RUN}"
  done
done
sudo tc qdisc del dev lo root 2>/dev/null
for PROG in batched_10000 batched_vector_10000; do
  for RUN in 1 2 3; do
    run_one "$OUT/expC_mascot_${PROG}_n2_lat0ms_run${RUN}.txt" 2 $PROG 120 "${PROG} 0 ms run ${RUN}"
  done
done
echo "Experiments B and C finished: $(date)"
