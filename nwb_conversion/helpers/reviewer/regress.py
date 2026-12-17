"""Compare a re-converted main session (no raw: T-series back to back) with the uploaded file, ignoring times."""
import sys, numpy as np, pandas as pd
from pynwb import NWBHDF5IO
a = NWBHDF5IO(sys.argv[1], 'r').read(); b = NWBHDF5IO(sys.argv[2], 'r').read()
def cmp_tab(name, ta, tb):
    da, db = ta.to_dataframe(), tb.to_dataframe()
    cols = [c for c in da.columns if c in db.columns and not c.endswith('time') and c not in ('start_time', 'stop_time', 'xml_start', 'start_is_provisional', 'start_source', 'pixel_mask')]
    extra = sorted(set(da.columns) ^ set(db.columns))
    same = len(da) == len(db) and all((da[c].values == db[c].values).all() or (pd.isna(da[c]).values == pd.isna(db[c]).values).all() and np.allclose(pd.to_numeric(da[c], errors='coerce').fillna(0), pd.to_numeric(db[c], errors='coerce').fillna(0)) for c in cols)
    print(f'{name}: rows {len(da)} vs {len(db)} | {len(cols)} columns identical: {same} | columns only in one file: {extra}')
cmp_tab('trials', a.trials, b.trials)
for k in ['sound_presentations', 'photostim_events']:
    cmp_tab(k, a.intervals[k], b.intervals[k])
cmp_tab('PlaneSegmentation', a.processing['ophys']['ImageSegmentation']['PlaneSegmentation'], b.processing['ophys']['ImageSegmentation']['PlaneSegmentation'])
da = a.processing['ophys']['DfOverF']['DfOverF'].data; db = b.processing['ophys']['DfOverF']['DfOverF'].data
print('dF/F identical:', np.array_equal(da[:20000], db[:20000], equal_nan=True) and np.array_equal(da[-20000:], db[-20000:], equal_nan=True))
print('behaviour:', sorted(a.processing['behavior'].data_interfaces) == sorted(b.processing['behavior'].data_interfaces),
      'keywords same:', list(a.keywords[:]) == list(b.keywords[:]), '| session_description same:', a.session_description == b.session_description)
print('PS description same:', a.processing['ophys']['ImageSegmentation']['PlaneSegmentation'].description == b.processing['ophys']['ImageSegmentation']['PlaneSegmentation'].description)
