# NWB conversion helpers (Claude workspace, Dec 2026)

Copied from the Claude Linux workspace on Caroline's Mac, where connected folders are mounted at `$HOME/mnt/<folder name>`.

- `run1.sh pre|conv SUBJ DATE from_Runyan5|from_Runyan4 "<drive folder>" [suite2p dir]`
  - `pre` pre-reads the big processed files into the page cache.
  - `conv` runs `convert_session.py`, then `check_mi.py`.
  - `DIRECT=1` writes straight to `Bassi NWB`.
  - `EXTRA="--dff-truncated-end"` passes extra flags to the converter.
- `check_mi.py <nwb> <MOUSE/DATE>` compares cell types and a recomputed sound index with `release/data/neurons_modulation.csv` (main sessions only).
- `rawcheck.py SUBJ DATE <src> "<drive folder>"` checks that the raw T-series, XMLs, TIFF counts and ABFs on a drive are complete for one session.
- `requirements.txt` lists the package versions used: `python -m venv ~/nwbenv && ~/nwbenv/bin/pip install -r requirements.txt`.

See the project doc `claude/dandi_nwb_plan.md` for the full history and status.
