# extraction/ — how `data/` was built (provenance)

These Python scripts built the files in `../data/` from the full analysis outputs of the project
(the lab's results folder `Bassi2025/` and the re-analysis folder `figure_check_2026-11-04/`).
They are included to document where every number comes from; they are not needed to run the
figures or statistics, and they will not run without those folders.

| Script | Builds |
|---|---|
| `common.py` | paths, CSV / MAT writers (CSV text fields must not contain commas), session table |
| `figfile.py` | reads plotted data from MATLAB `.fig` files (used where a panel's values were saved only as a figure) |
| `build_neurons.py` | `data/sessions.csv`, `data/neurons_modulation.csv` (sound / photostim indices and significance per neuron) |
| `build_fig1.py` | `data/fig1/` (performance, ΔF/F heatmaps, peak fractions, decoder outputs, neuron-adding curves, peak information) |
| `build_fig2.py` | `data/fig2/` (average traces, |SI| and |PMI| per session, post-stimulus responses, correlations) |
| `build_fig3.py` | `data/fig3/` (pre-stimulus traces and means, engagement projection, axis weights, trial-level projections) |
| `build_ed.py` | `data/ed2/` … `data/ed9/` |

Run with Python 3 (numpy, pandas, scipy, h5py) from this folder, e.g. `python3 build_fig1.py`,
after editing the paths at the top of `common.py`.
