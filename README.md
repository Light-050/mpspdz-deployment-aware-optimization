# Deployment-aware optimization in MP-SPDZ

Code, MP-SPDZ programs, experimental data and figure scripts for the article:

> Kudzordzi L, Asante G, Asiedu W, Osei-Wusu F (2026). Deployment-aware optimization in MP-SPDZ: Compiler
> characterization, batching, and backend selection. *PLOS ONE* 21(12): e0357517.
> https://doi.org/10.1371/journal.pone.0357517

The repository reproduces every analytical table and every figure in the article, and contains the MP-SPDZ
programs and measurements behind the empirical results.

## Contents

```
mp_spdz_programs/          MP-SPDZ programs: baseline (individual multiplications) and batched (dot products),
                           M = 100, 1,000 and 10,000, batch size B = 50
  verification/            Programs for the v1.1.0 verification runs: Algorithm 3 with B separate shares,
                           B = 100 and 200, and the Government and ML Inference scenario configurations
analysis/
  daps.py                   Algorithm 5 (DAPS); Tables 11-13 and the LowGear compute-basis sensitivity analysis
  complexity_models.py     Complexity and bandwidth models for Algorithms 2 and 3 (Table 2)
  deployment_decision.py   EPPC deployment scenarios (Table 8)
  crossover_analysis.py    Sensitivity and crossover analysis (data for Figs 8-11)
  run_analysis.py          Runs all analyses (and, optionally, all figure scripts)
  validate_latency_model.py  Out-of-sample test of the round-latency model (S3 Table)
figures/
  make_figs.py             Figs 4-11 (EPS and 300 dpi TIFF)
  diagrams.py              Figs 1-3 (vector diagrams; EPS and 300 dpi TIFF)
data/
  table4_compiler_merging.csv   Default versus no-merge (-n) compilation
  runs_mascot_lowgear.csv       Every individual MASCOT and LowGear run (102 runs: time, data sent, rounds)
  runs_latency.csv              The 24 emulated-latency runs (4 levels x 2 modes x 3 runs)
  table5_mascot_results.csv     MASCOT summary: mean, sample sd and 95% CI over 3 runs (Table 5)
  table6_lowgear_results.csv    LowGear summary: mean, sample sd and 95% CI over 3 runs (Table 6)
  table7_latency_results.csv    Emulated latency 0/10/50/100 ms, MASCOT, n = 2, M = 10,000: mean, sample sd
                                and 95% CI over 3 runs, and the speedup of the means (Table 7)
  table10_hardware.csv          Observed memory requirements
  verification_rounds.csv       Rounds and data volume of the v1.1.0 verification runs (deterministic; S2 Table)
  runs_validation.csv           Every v1.2.0 validation run: out-of-sample latency runs, party-count runs at
                                n = 3, 5, 10, the larger-queue repeat, and the Algorithm 3 comparison
                                (completed or not, with the number of failed attempts)
  s3_out_of_sample_validation.csv  S3 Table, written by analysis/validate_latency_model.py
  raw_logs/                     Raw MP-SPDZ outputs (time, data sent, rounds) of all 126 measurements of the
                                article's main design; raw_logs/r2_runs/ holds the complete output files of the
                                v1.2.0 runs, including failed attempts, netem settings and compiler output
experiments/                    Shell scripts used for the v1.2.0 runs (see "Reproducing the MP-SPDZ experiments")
```

## Requirements

Python 3.8 or later. The analysis scripts use only the standard library; the figure scripts need

```
pip install -r requirements.txt
```

## Reproducing the analyses and figures

```
cd analysis
python daps.py                  # Tables 11-13 and the LowGear sensitivity (112.0 s / 123.6 s)
python validate_latency_model.py  # S3 Table: out-of-sample test of Equation 1
python deployment_decision.py  # Table 8
python crossover_analysis.py   # data behind Figs 8-11
python run_analysis.py         # everything above, plus all figures (use --no-figures to skip them)

cd ../figures
python make_figs.py            # Figs 4-11 -> figures/output/
python diagrams.py             # Figs 1-3  -> figures/output/
```

All DAPS comparison values are model-based predictions from the round-latency model (Equation 1 of the
article), combining measured round counts with measured or scaled compute times; see the note to Table 12.

### Changes in v1.2.0

**Latency term of the round-latency model.** MP-SPDZ counts each exchange with each of the n - 1 other parties
as a separate round, but these exchanges take place concurrently. An out-of-sample test on nine configurations
not used for calibration (n = 2, 3 and 5; B = 50, 100 and 200; 25-75 ms; `analysis/validate_latency_model.py`,
`data/s3_out_of_sample_validation.csv`) showed that the latency cost is that of R / (n - 1) sequential steps:

    T = T_compute + (R / (n - 1)) * latency_ms / 1000

With this form the predictions are within -1.5% to +23.6% of the measured times (median +11%); with R in place
of R / (n - 1), the predictions at n = 3 and 5 are 27.5-57.0% too high. The round law predicted every measured
round count exactly. The correction changes nothing at n = 2. The model is validated for n <= 5: at n = 10, 17 of
the 18 runs under emulated latency failed during connection setup, also with a 100 times larger netem queue.

`daps.py` uses the corrected term in `estimate_time()` and `lowgear_sensitivity()`. DAPS is predicted to
outperform Fixed-Batched in four of five scenarios (Healthcare 1.17x, Government 1.32x, ML Inference 1.28x,
IoT 1.56x) and to match it in Finance. Counting LowGear's measured totals, the Healthcare and ML Inference
predictions become 112.0 s and 123.6 s.

**Repeated latency runs.** Each latency level now has three runs (run 1 April 2026, runs 2-3 November 2026);
`data/table7_latency_results.csv` gives means, sample standard deviations and 95% confidence intervals, and
`figures/make_figs.py` draws Fig 5 from the means with standard-deviation error bars. The speedups of the means
are 1.57x, 20.43x, 28.05x and 29.07x at 0, 10, 50 and 100 ms (29.38x was the April run at 100 ms).

**Algorithm 3 with separate product shares.** On the experimental machine `batched_vector_10000` uses 619 rounds
and 195.15 MB, the same as the dot-product program (`runs_validation.csv`, experiment `algorithm3_comparison`).
`verification_rounds.csv` in v1.1.0 listed 621 rounds, from a compilation in a different environment; the row
now gives 619.

**Figures.** `diagrams.py`: Fig 2 shows the simulator argument for Claim 1; Fig 3 shows the three-run latency
speedups and flags the LowGear n = 7 memory requirement as an estimate.

### Changes in v1.1.0

Version 1.0.0 scaled batched round counts in proportion to B and baseline round counts with C(n,2). Round
counts measured at B = 100 and B = 200 (`data/verification_rounds.csv`) showed both assumptions to be wrong.
All 33 MASCOT round counts measured under `-n` satisfy, within one round,

    R(n, M, B) = 2(n - 1) * ceil(M / B) + c(n, M)

where c(n, M) is a fixed component that batching does not remove. `daps.py` now uses this law, takes c from
measurement where available, and costs DAPS and Fixed-Batched on the same compute basis (LowGear
preprocessing assumed offline). DAPS is predicted to outperform Fixed-Batched in four of the five scenarios
(Healthcare 1.35x, Government 1.49x, ML Inference 1.45x, IoT 1.78x) and to match it in Finance; in every case
the advantage comes from the batch-size selection. Counting LowGear's measured totals instead
(`lowgear_sensitivity()`), the Healthcare and ML Inference predictions become 210.4 s and 229.7 s.
`crossover_analysis.py` now describes the batch-size sensitivity as rising quickly and then saturating
(the factor 1 - 1/B), not as logarithmic; its numerical output is unchanged.

## Reproducing the MP-SPDZ experiments

Environment used: MP-SPDZ commit `71631ce9`; Ubuntu 24.04 under WSL 2 on Windows 10; Intel i5-6200U (2 cores,
4 threads); 16 GB RAM with WSL 2 limited to 11 GB via `.wslconfig`.

1. Copy the programs into MP-SPDZ: `cp mp_spdz_programs/*.mpc ~/MP-SPDZ/Programs/Source/`
2. Compile **with the no-merge flag**, which disables MP-SPDZ's default instruction merging and exposes
   protocol-level round counts:
   ```
   ./compile.py -n baseline_10000
   ./compile.py -n batched_10000
   ```
   Compiling without `-n` merges the baseline into its batched equivalent (about 221 instead of about 20,219
   rounds for M = 10,000), which is the compiler-merging effect characterized in the article.
3. Run with MASCOT or LowGear, for example for three parties:
   ```
   PLAYERS=3 Scripts/mascot.sh baseline_10000
   PLAYERS=3 Scripts/lowgear.sh batched_10000
   ```
   Each configuration was run three times. The time, data sent and rounds reported by MP-SPDZ are the values in
   `data/`.
4. Latency emulation (n = 2, M = 10,000):
   ```
   sudo tc qdisc add dev lo root netem delay 50ms    # 10, 50 or 100 ms
   Scripts/mascot.sh baseline_10000
   sudo tc qdisc del dev lo root netem               # always remove afterwards
   ```

5. Validation runs of v1.2.0: the scripts in `experiments/`. They expect MP-SPDZ in `~/MP-SPDZ` and the scripts in
   `~/r2_scripts/`, and the programs (including `mp_spdz_programs/verification/`) in `Programs/Source/`. `common.sh` runs each measurement with a time limit
   and up to three attempts and keeps the output of failed attempts. `run_latency_reruns.sh` repeats the
   latency runs, `run_heldout_validation.sh` runs the out-of-sample configurations and the Algorithm 3
   comparison, `run_partycount_latency.sh` the party-count runs, and `run_partycount_biglimit.sh` repeats
   selected runs with a netem queue limit of 100000. The scripts set and remove netem themselves and need sudo.

## Data

`data/raw_logs/` holds the MP-SPDZ output (time, data sent, rounds) of all 126 measurements of the main design
(72 MASCOT, 30 LowGear, 24 latency), and `runs_*.csv` tabulate every individual run. `data/raw_logs/r2_runs/`
holds the complete output files of the v1.2.0 validation runs. The summary files are computed from these runs and reproduce Tables 4-7
and 10 of the article.

## Licence

Code: MIT Licence (see `LICENSE`). Data in `data/`: Creative Commons Attribution 4.0 International (CC BY 4.0).

## Citation

If you use this repository, please cite the article:

> Kudzordzi L, Asante G, Asiedu W, Osei-Wusu F (2026). Deployment-aware optimization in MP-SPDZ: Compiler
> characterization, batching, and backend selection. *PLOS ONE* 21(12): e0357517.
> https://doi.org/10.1371/journal.pone.0357517

and, for the code and data, the archived release used in the article (version 1.2.0):
https://doi.org/10.5281/zenodo.24762584. The concept DOI https://doi.org/10.5281/zenodo.23120747 always
resolves to the latest version. `CITATION.cff` gives both in machine-readable form.
