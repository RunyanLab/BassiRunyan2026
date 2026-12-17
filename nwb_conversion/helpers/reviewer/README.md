# Reviewer-session (irrelevant-sound) NWB helpers (Dec 15, 2026)

Run from the Claude Linux workspace on Caroline's Mac (folders mounted at `$HOME/mnt/<name>`; converter + helpers copied to `~/conv`).

- `one.sh SUBJ DATE` converts one reviewer session with `run_rev.sh` (writes `Bassi NWB/sub-<S>/sub-<S>_ses-<YYYYMMDD>_behavior+ophys.nwb`), then runs `qc_rev.py` and `check_rev.py`; log in `~/conv/logs`. Raw/sync/Suite2p locations per mouse are set inside it:
  - LD1-00, LD2-1L, LD5-00: raw `/Volumes/Akhil Data/Connie_data/<M>` (WaveSurfer ABFs)
  - KN8-3L: raw `RunyanLab/Connie/RawData/KN8-3L`
  - KW-2-1L: raw `/Volumes/Alex Data/Alex/RawData/KW-2-1L`, sync `ClampX/<DATE>` (multi-sweep Clampex), Suite2p `/Volumes/Alex Data/Alex/ProcessedData/KW-2-1L/<DATE>/suite2p/plane0`
  - processed data for all: `RunyanLab/Connie/from_Runyan4/ProcessedData`
  - extra converter flags via `EXTRA=...` (KN8-3L 2026-07-29 needs `EXTRA="--passive-frame-offset 20000"`)
- `xmlcache.py <raw date dir>`: when T-series folder names differ from their XML names on a slow share, build `~/conv/xmlcache.json` first (rerun until DONE); `one.sh` passes it as `XML_CACHE`.
- `warm2.sh`: pre-read inputs from the share in <150 s steps.
- `qc_rev.py`: XML-vs-sync start offsets, gaps, trials/sounds per context, corridor spinning trials, cell types.
- `check_rev.py NWB MOUSE/DATE`: recomputes the irrelevant-sound index and correlates it with Connie's `noise.mod` (sweeps: `0thres_1000ms_sweeps_4/ctrl/separate/noise.mat`; sAM: `0thres_100ms_sAM/...`).
- `place_test.py`, `lag_scan.py`, `shift_test.py`: is each context's sound placement above chance / peaked at lag 0 / would re-pairing T-series fix it.
- `regress.py`: compares a re-converted main session with the uploaded file (all non-time content).
