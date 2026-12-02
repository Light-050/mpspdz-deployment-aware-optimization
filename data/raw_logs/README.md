# Raw MP-SPDZ run outputs

`mascot_lowgear_runs.txt` — the time, data sent and round count printed by MP-SPDZ (party 0) for all
102 MASCOT and LowGear runs (34 configurations x 3 runs), extracted from the individual output files whose
names are given in each header line (`<backend>_nomerge_<BL|BA>_n<parties>_M<multiplications>_run<k>.txt`).

`latency_runs.txt` — the same for the 24 emulated-latency runs (MASCOT, n = 2, M = 10,000; 0, 10, 50, 100 ms;
three runs per level). The first eight entries are run 1 (April 2026); the entries named `..._run2.txt` and
`..._run3.txt` are from November 2026.

`r2_runs/` — the complete output files of the November 2026 runs (version 1.2.0), as written by the scripts in
`../../experiments/`: `latency/` (latency runs 2 and 3), `heldout/` (out-of-sample configurations and the
Algorithm 3 comparison, file prefix `expC_`), `partycount/` (n = 3, 5 and 10) and `partycount_biglimit/` (repeat
with netem queue limit 100000). Files ending in `_failed_attempt<k>.txt` are attempts that produced no result
(stopped by the time limit, usually after `Timed out waiting for peer`); a run file without a `Time =` line
failed in all three attempts. Each folder also holds the MP-SPDZ commit, the compiler output and the netem
setting used. These runs are tabulated in `../runs_latency.csv` and `../runs_validation.csv`.

The same values are tabulated in `../runs_mascot_lowgear.csv` and `../runs_latency.csv`. The summary files
`../table5_mascot_results.csv` and `../table6_lowgear_results.csv` are computed from these runs (mean and sample
standard deviation over three runs; 95% confidence half-width = 4.303 x sd / sqrt(3)).

MP-SPDZ reports round counts as approximate ("~"). Two configurations show a difference of two rounds between runs
(MASCOT n = 5, M = 1,000 BA: 277-279; MASCOT n = 5, M = 10,000 BL: 80,675-80,677); the summary files give the range.
