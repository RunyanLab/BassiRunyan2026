# Regression tests

Checks that the release code reproduces the published results and keeps doing so after edits.
MATLAB R2020a+ or GNU Octave 8+, no toolboxes. Optional: Python 3 (numpy, pandas, scipy) and R
(lme4, lmerTest) to refresh the independent oracle.

```matlab
cd BassiRunyan2026          % the release folder
addpath tests
run_tests                   % everything; statistics recomputed from data/ (Octave: about 10 min)
run_tests('nofigures')      % skip drawing the figures
run_tests('suites', {'unit', 'data', 'hygiene'})   % fast checks only (< 1 min)
```

The report goes to `output/tests/test_report.txt`. Each check ends as **pass**, **FAIL** (a regression or a
defect), **warn** (a known, documented difference; see below) or **skip**.

`run_tests` deletes `output/stats/` first, because the statistics cache would otherwise hide changes to the
code. Use `run_tests('cached')` only for a quick look.

## Suites

| Suite | What it compares | Catches |
|---|---|---|
| `unit` | `+bassi` helpers vs brute force and closed forms: Holm, exact sign-flip test (all 2^n patterns), mean ± s.e.m., session means, CSV reader (quotes, BOM, CRLF), significance thresholds, the REML/Satterthwaite LME on a balanced design (df = groups − 1, ANOVA variance components) and on OLS | bugs in the statistical building blocks |
| `data` | SHA-256 of every file in `data/` vs `baseline/data_manifest.csv`; session ↔ mouse ↔ dataset in every table; `delta` = active − passive; value ranges; counts printed in the paper (6760 / 361 / 764 neurons, 77.4 ± 1.4 % correct, 23 / 23 / 19 decoding sessions in Fig 1g, the same 19 sessions in Fig 1h–j left and right); files that hold the same quantity agree (Fig 2i/k vs `neurons_modulation.csv`, ED8 vs Fig 3d weights, ED9e vs Fig 3f/g projections, ED3e vs PMI) | edited or corrupted data files |
| `reference` | all 253 tests vs `reference/Extended_Table_1..3.csv`: estimate, SE, df, t, p, Holm p, permutation p, n, sessions, mice, Holm family size, both significance labels. Agreement = equal to the printed precision, or within 0.2 % (estimate/SE/t), 1 % (df), 2 % (p) | any departure from the published tables |
| `oracle` | all 253 tests vs an independent implementation: `oracle/build_model_inputs.py` rebuilds every model's rows from `data/` in pandas (no MATLAB code reused), `oracle/fit_lmer.R` fits them with lme4 + lmerTest and applies Holm. Saved in `baseline/oracle_lmer_results.csv` | errors shared by the MATLAB port and the published tables (they came from the same Python pipeline) |
| `golden` | `output/tables/statistics_*.csv` vs `baseline/statistics_*.csv`: same tests, names, models, notes, n; numbers to 1e-6 on the baseline platform (looser across MATLAB / Octave) | any change at all to the statistics |
| `figures` | each figure runs without error or warning, writes a non-blank PNG; per panel the number of lines / patches / images, the sums of the plotted values and the significance labels match `baseline/figure_fingerprints.csv`; no text runs off the page | lost panels, changed plotted values, wrong stars, layout slips |
| `hygiene` | no absolute or personal paths, no `addpath` outside the repository, every `bassi.*` function exists, every data file is read and named in the README, no stray files | things that break on someone else's computer |

## Known differences (`warn`)

Listed in `baseline/known_differences.csv` (reviewed, with reasons); anything not listed fails.
- Extended Data Table 3, Fig. 3d–e: `n` for pair rows is given as 24 (the model has 47–48 rows), and
  "S&P vs 0" lists 24 sessions (23 have S&P neurons). Table metadata; estimates and p agree.
- Permutation p for Fig. 3h (slope row) and the six ED Fig. 9e rows are in the published table but not
  computed by the release. They are exact sign-flip tests on the per-session Fisher z(r) (mean over splits);
  the test identified the method by reproducing the published values exactly.
- Data notes: session IDs use `\` in `sessions.csv` for sessions 9–25 but `/` in three files. Fig. 1f epoch
  fractions sum to > 1 in 8 SOM/PV session sets and to < 1 in 49 sets: in Connie's `cdf_peak_times_updated.m`
  adjacent epoch windows share their edge frame (a neuron peaking on a boundary counts in both epochs) and some
  frames fall in no window (net 373 of 7885 neurons not counted). Pre-existing in the original Fig. 1g code.

## Provenance (data/ rebuilt from the analysis folders)

`python3 tests/provenance/check_provenance.py "/path/to/Bassi et al analysis from Connie"` runs the scripts in
`extraction/` unchanged into a temporary folder and compares every rebuilt file with `data/` (byte-identical, or
equal values for MAT files, whose headers carry a timestamp). Report: `tests/provenance/provenance_report.txt`.
Result 2026-11-28: 39 / 39 files match (34 byte-identical, 5 MAT files with identical contents).

## Updating the baseline

After a change has been reviewed and accepted:

```matlab
make_baseline('confirm')    % statistics, data manifest, figure fingerprints, platform
```

To refresh the oracle (needs Python and R), from the repository root:

```
python3 tests/oracle/build_model_inputs.py
Rscript tests/oracle/fit_lmer.R
cp tests/oracle/work/oracle_results.csv tests/baseline/oracle_lmer_results.csv
```

If `tests/oracle/work/oracle_results.csv` exists, the `oracle` suite uses it instead of the saved copy.

## How the suite was validated (2026-11-28)

The suite was run against deliberately broken copies of the code and data (mutation testing). Every mutation
was caught; see `baseline/mutation_results.csv`.
