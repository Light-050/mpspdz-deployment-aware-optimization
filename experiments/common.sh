# Shared helper: run one MP-SPDZ measurement with a time limit and up to 3 attempts.
# A run that already has a "Time =" line in its output file is kept and skipped.
run_one () {   # run_one <output file> <parties> <program> <time limit in s> <label>
  local F="$1" N="$2" PROG="$3" LIMIT="$4" LABEL="$5"
  if [ -f "$F" ] && grep -q 'Time =' "$F"; then
    echo "$(date '+%H:%M:%S')  ${LABEL}: already done, kept"; return 0; fi
  for TRY in 1 2 3; do
    pkill -f mascot-party 2>/dev/null; sleep 3
    echo "$(date '+%H:%M:%S')  ${LABEL}  (attempt ${TRY})"
    PLAYERS=$N timeout "$LIMIT" Scripts/mascot.sh "$PROG" > "$F" 2>&1
    pkill -f mascot-party 2>/dev/null
    if grep -q 'Time =' "$F"; then
      grep -E 'Time =|Data sent' "$F" | sed 's/^/      /'; return 0; fi
    echo "      no result (hung or stopped); retrying"
    cp "$F" "${F%.txt}_failed_attempt${TRY}.txt"
  done
  echo "      FAILED after 3 attempts: ${LABEL}"; return 1
}
