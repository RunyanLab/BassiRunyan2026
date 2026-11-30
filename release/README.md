# Bassi, Runyan et al. (2026), Nature Communications — figure and statistics code

This repository regenerates the data panels of Figures 1–3 and Extended Data Figs 2–9, and every statistical
test in Extended Data Tables 1–3, from small processed data files in `data/`. It does not depend on any other
code, and it needs no MATLAB toolboxes.

## Quick start

```matlab
cd BassiRunyan2026      % this folder
make_all_figures        % figures -> output/figures, statistics tables -> output/tables
compare_with_reference  % checks every recomputed test against the published tables (reference/)
```

Single figures: `setup; fig1`, `fig2`, `fig3`, `extended_data` (all ED figures) or `extended_data(8)`.
Statistics only: `make_statistics_tables`.

- **MATLAB** R2020a or later (vector PDF and PNG output, via `exportgraphics`).
- **GNU Octave** 8 or later also works (PNG output only). Run each figure in its own Octave session
  (`octave --eval "setup; fig2"`): Octave's Qt renderer can misplace panels when several figures are
  printed in one session.

Statistics are cached in `output/stats/` after the first run (the trial-level models take a few minutes).
Delete that folder to recompute.

## Layout

| Folder / file | Contents |
|---|---|
| `figures/` | `fig1.m`, `fig2.m`, `fig3.m`, `extended_data.m` (one function per figure) |
| `stats/` | `stats_fig1.m`, `stats_fig2.m`, `stats_fig3.m`, `stats_ed.m`: every test in Extended Data Tables 1–3. The figures take their significance stars from these results, so the stars and the tables always agree. |
| `stats/joint_model/` | Joint cell type × functional group models (Fig. 3 text, ED Fig. 8f). Needs the Statistics and Machine Learning Toolbox; see below. |
| `+bassi/` | Helpers: CSV reader, linear mixed models (REML, Satterthwaite df), exact sign-flip permutation test, Holm correction, plotting. |
| `data/` | Processed data (CSV and compressed MAT, about 9 MB). One folder per figure; file names start with the panel letter(s). |
| `reference/` | The published Extended Data statistics tables (CSV), used by `compare_with_reference`. |
| `extraction/` | Python scripts that built `data/` from the full analysis outputs (provenance only; they need the raw results, which are not in this repository). |
| `output/` | Created when you run the code (not version-controlled). |

## Statistics

All tests follow the Methods:

- **Session-level linear mixed models.** One value per session (and group), `y ~ 0 + group + (1|mouse) + (1|session)`,
  fitted by REML with a shared residual variance. Each test is a t test of one contrast with Satterthwaite
  degrees of freedom. Single-group tests (e.g. Active − Passive differences) use `y ~ 1 + (1|mouse)`.
- **Trial-level models** (Fig. 3f–h, ED Fig. 9e) add uncorrelated random slopes:
  `y ~ x + (1|mouse) + (1|session) + (0+x|mouse) + (0+x|session)`.
- **Holm correction** within each panel (the "family" column of the tables).
- **Permutation test** (sensitivity): exact paired sign-flip test across sessions, using all 2^n sign patterns.
  ED Fig. 3e uses an unpaired test with 100,000 random label permutations (fixed seed; MATLAB and Octave use
  different random generators, so this p can differ slightly between them).

`make_statistics_tables` writes `output/tables/statistics_fig1.csv`, `…_fig2.csv`, `…_fig3.csv` and `…_ed.csv`.
`compare_with_reference` matches each test to the published tables by figure, panel and comparison. In the release
version, all 253 recomputed tests agree with the published values (p, Holm p and estimate within 2%).

Not recomputed by `make_statistics_tables`:

- **Joint cell type × functional group models** (22 rows: "Fig. 3 (text) / joint model" and ED Fig. 8f).
  These are neuron-level generalized / linear mixed models with crossed random effects. Run
  `stats/joint_model/run_joint_model.m` in MATLAB with the Statistics and Machine Learning Toolbox
  (`run_joint_model()` for the asymptotic tests, a few minutes; `run_joint_model(200, 300)` adds the parametric
  bootstrap reported in the table, which takes hours). The published values were computed with R (lme4, lmerTest,
  emmeans). The MATLAB version reproduces the logistic-model tests to within 0.01% of p. For the linear models
  the F statistics agree, but MATLAB and lmerTest approximate the Satterthwaite df differently, so p can differ
  (by up to a factor of 2 for the unadjusted one-factor models; much less for the adjusted tests); the table
  reports the R values.
- Rows that quote a p value printed in a figure legend ("as printed", "not refit") — ED Figs 5l–m, 7i, 9f–g and
  the "As printed in panel" rows of Fig. 3f–h.

## Panels

Panels marked "placeholder" are schematics, example images or example neurons; the scripts draw a labelled empty box
in their place. Extended Data figures contain only the panels listed here, at their paper letters.

| Panel | Data file(s) | Script |
|---|---|---|
| Fig. 1a, c, d | placeholder (task schematic, labelling strategy, example field of view) | `fig1.m` |
| Fig. 1b | `fig1/b_performance_by_session.csv` | `fig1.m` |
| Fig. 1e | `fig1/e_heatmaps_dff.mat` (ΔF/F × 1000 as int16; −32768 = NaN) | `fig1.m` |
| Fig. 1f | `fig1/f_peak_fractions_by_session.csv` | `fig1.m` |
| Fig. 1g | `fig1/g_decoding_timecourse.mat` (accuracy and shuffled-label accuracy, cell type × session × time bin) | `fig1.m` |
| Fig. 1h–j (left) | `fig1/hij_left_neuron_adding_by_session.csv` (19 sessions: datasets 3, 8, 9, 21, 22, 23 excluded) | `fig1.m` |
| Fig. 1h–j (right) | `fig1/hij_right_peak_info_neurons.csv` (the same 19 decoding sessions as the left panels, for all three variables) | `fig1.m` |
| Fig. 2a, b, c, e, f | placeholder (schematics, index definitions) | `fig2.m` |
| Fig. 2d, g | `fig2/d_sound_traces.mat`, `fig2/g_photostim_traces.mat` | `fig2.m` |
| Fig. 2h, j, l | `neurons_modulation.csv` (one row per neuron: cell type, sound and photostim indices, significance) | `fig2.m` |
| Fig. 2i, k | `fig2/i_abs_SI_all_neurons_by_session.csv`, `fig2/k_abs_PMI_all_neurons_by_session.csv` | `fig2.m` |
| Fig. 2m, n | `fig2/mn_post_responses_neurons.csv` | `fig2.m` |
| Fig. 2o | `fig2/o_corr_by_session.csv` | `fig2.m` |
| Fig. 3a | `fig3/a_prestim_traces_by_session.csv` | `fig3.m` |
| Fig. 3b | `fig3/b_prestim_mean_by_session.csv` | `fig3.m` |
| Fig. 3c | `fig3/c_engagement_projection.mat` (axis schematic: placeholder) | `fig3.m` |
| Fig. 3d, e | `fig3/d_weights_celltypes_neurons.csv`, `fig3/e_weights_5groups_neurons.csv` | `fig3.m` |
| Fig. 3f, g | `fig3/fg_projection_trials.csv` | `fig3.m` |
| Fig. 3h | `fig3/h_performance_trials.csv` | `fig3.m` |
| ED Fig. 2d–g, i, j | `ed2/*.csv` (running speed, speed-matched indices, onset speed and acceleration, running GLM) | `extended_data.m` |
| ED Fig. 3e | `ed3/e_photostim_index_neurons.csv` | `extended_data.m` |
| ED Fig. 4e | `ed4/e_decoding_active_passive_by_session.csv` | `extended_data.m` |
| ED Fig. 5k | `ed5/k_behaviour_by_session.csv` | `extended_data.m` |
| ED Fig. 6d, h, j, l, n | `ed6/*.csv` | `extended_data.m` |
| ED Fig. 7d, e, g | `ed7/de_irrelevant_FM_sweep_abs_MI_by_session.csv`, `ed7/g_abs_SI_passive_corridor_by_session.csv` | `extended_data.m` |
| ED Fig. 8d, g, h, j, k | `ed8/neurons_engagement.csv` (one row per neuron) | `extended_data.m` |
| ED Fig. 9c, e | `ed9/c_engagement_projection_by_session.csv`, `ed9/e_projection_trials_celltype_axes.csv` | `extended_data.m` |

Not included in this release: the Extended Data panels not listed above (example fields of view, example
neurons, trace and heatmap panels drawn from the raw imaging data, and ED Fig. 1), and the network model
(Fig. 4, ED Fig. 10), which has its own repository.

## Data conventions

- `sessions.csv` lists the imaging sessions (dataset number, session = `mouse/date`, mouse). Session- and
  neuron-level files carry `session` and `mouse` columns, which define the random effects.
- CSV files have one header row; text fields contain no commas. MAT files are compressed (v7) and load in MATLAB
  and Octave.
- Modulation indices (SI: sound index, PMI: photostim index) are defined in the Methods; "|SI|" files hold the
  session mean of the absolute index over the neurons in each group.

## Citation

Bassi et al. (2026). *Nature Communications* (in revision). Please cite the paper if you use this code or data.
