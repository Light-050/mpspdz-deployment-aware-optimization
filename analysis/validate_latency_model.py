"""
Out-of-sample test of the round-latency model (Equation 1) — S3 Table of the article.

Predictions use only quantities fixed before the validation runs:
  * the round law R(n, M, B) = 2(n - 1) * ceil(M / B) + c(n, M), with c(n, M) taken from
    Table 5 (B = 1 and B = 50 runs; c = 219, 371, 675 at n = 2, 3, 5 for M = 10,000);
  * the compute time T_compute at 0 ms for each party count (mean of the November 2026 0 ms runs).
Nothing is fitted to the validation runs.

Equation 1 (v1.2.0):   T = T_compute + (R / (n - 1)) * latency_ms / 1000
MP-SPDZ counts each exchange with each of the n - 1 other parties as a round; the exchanges overlap
in time, so the latency cost is that of R / (n - 1) sequential steps. The uncorrected form
T = T_compute + R * latency_ms / 1000 is shown for comparison. The two forms coincide at n = 2.

Usage:  python validate_latency_model.py     (reads ../data, writes ../data/s3_out_of_sample_validation.csv)
"""
import csv, math, os, statistics as st

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, '..', 'data')
M = 10000
C = {2: 219, 3: 371, 5: 675}           # fixed round component c(n, M = 10,000), Table 5


def rounds(n, B):
    return 2 * (n - 1) * math.ceil(M / B) + C[n]


def load(name):
    with open(os.path.join(DATA, name), newline='') as fh:
        return list(csv.DictReader(fh))


lat = load('runs_latency.csv')
val = [r for r in load('runs_validation.csv') if r['completed'] == 'yes']

# Compute time at 0 ms (November 2026 runs only, to match the session of the validation runs)
tc_runs = {
    2: [float(r['time_s']) for r in lat if r['mode'] == 'BA' and r['latency_ms'] == '0' and r['run'] != '1']
       + [float(r['time_s']) for r in val if r['experiment'] == 'algorithm3_comparison' and r['program'] == 'batched_10000'],
    3: [float(r['time_s']) for r in val if r['experiment'] == 'partycount' and r['n'] == '3' and r['latency_ms'] == '0'],
    5: [float(r['time_s']) for r in val if r['experiment'] == 'partycount' and r['n'] == '5' and r['latency_ms'] == '0'],
}
TC = {n: st.mean(v) for n, v in tc_runs.items()}

# Validation configurations: (n, B, latency_ms, experiment)
CONFIGS = [(2, 100, 25, 'heldout'), (2, 200, 75, 'heldout'),
           (3, 50, 25, 'partycount'), (3, 100, 25, 'heldout'), (3, 100, 25, 'partycount'),
           (3, 100, 50, 'partycount'), (5, 50, 25, 'partycount'), (5, 100, 25, 'partycount'),
           (5, 100, 35, 'heldout'), (5, 100, 50, 'partycount')]


def main():
    print('Compute time at 0 ms (s):', {n: round(t, 2) for n, t in TC.items()},
          ' runs:', {n: len(v) for n, v in tc_runs.items()})
    hdr = ['n', 'B', 'latency_ms', 'experiment', 'runs', 'measured_mean_s', 'measured_sd_s', 'T_compute_s',
           'rounds_R', 'steps_R_over_n_minus_1', 'measured_rounds',
           'pred_uncorrected_s', 'error_uncorrected_pct', 'pred_corrected_s', 'error_corrected_pct']
    out = []
    for n, B, L, exp in CONFIGS:
        rs = [r for r in val if r['experiment'] == exp and int(r['n']) == n and int(r['B']) == B
              and int(r['latency_ms']) == L]
        t = [float(r['time_s']) for r in rs]
        mr = sorted({int(r['rounds']) for r in rs})
        R = rounds(n, B)
        mu = st.mean(t)
        sd = st.stdev(t) if len(t) > 1 else None
        po = TC[n] + R * L / 1000
        pc = TC[n] + R / (n - 1) * L / 1000
        out.append([n, B, L, exp, len(t), round(mu, 2), '' if sd is None else round(sd, 2), round(TC[n], 2), R, round(R / (n - 1), 1),
                    '/'.join(map(str, mr)), round(po, 2), round(100 * (mu - po) / po, 1),
                    round(pc, 2), round(100 * (mu - pc) / pc, 1)])
        assert mr == [R], f'round law mismatch at n={n}, B={B}: {mr} vs {R}'
    print(f"{'n':>2} {'B':>4} {'ms':>4} {'runs':>4} {'meas':>8} {'R':>6} {'pred R':>8} {'err':>7} "
          f"{'pred R/(n-1)':>13} {'err':>7}")
    for o in out:
        print(f'{o[0]:>2} {o[1]:>4} {o[2]:>4} {o[4]:>4} {o[5]:>8.2f} {o[8]:>6} {o[11]:>8.2f} {o[12]:>+6.1f}% '
              f'{o[13]:>13.2f} {o[14]:>+6.1f}%')
    ec = sorted(o[14] for o in out)
    eu = [o[12] for o in out if o[0] > 2]
    print(f'Corrected model: errors {ec[0]:+.1f}% to {ec[-1]:+.1f}%, median {st.median(ec):+.1f}% '
          f'({len(out)} rows, {len({(o[0], o[1], o[2]) for o in out})} configurations)')
    print(f'Uncorrected model at n > 2: errors {min(eu):+.1f}% to {max(eu):+.1f}%')
    print('Every measured round count equals the round law prediction.')
    with open(os.path.join(DATA, 's3_out_of_sample_validation.csv'), 'w', newline='') as fh:
        w = csv.writer(fh); w.writerow(hdr); w.writerows(out)

    # Ten-party runs and the emulator-queue check
    ten = [r for r in load('runs_validation.csv') if r['n'] == '10']
    done = [r for r in ten if r['completed'] == 'yes']
    print(f'\nTen-party runs: {len(done)} of {len(ten)} completed ('
          + ', '.join(f"B={r['B']} {r['latency_ms']} ms: {float(r['time_s']):.1f} s" for r in done) + ')')
    for n, B, L in [(3, 100, 50), (5, 100, 25)]:
        a = [float(r['time_s']) for r in val if r['experiment'] == 'partycount' and (int(r['n']), int(r['B']), int(r['latency_ms'])) == (n, B, L)]
        b = [float(r['time_s']) for r in val if r['experiment'] == 'partycount_large_queue' and (int(r['n']), int(r['B']), int(r['latency_ms'])) == (n, B, L)]
        print(f'Large netem queue, n={n}, B={B}, {L} ms: {st.mean(b):.2f} s vs {st.mean(a):.2f} s default '
              f'({100 * (st.mean(b) - st.mean(a)) / st.mean(a):+.1f}%)')


if __name__ == '__main__':
    main()
