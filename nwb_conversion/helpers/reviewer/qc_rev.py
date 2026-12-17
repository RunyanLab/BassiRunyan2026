import sys, numpy as np, pandas as pd, datetime as dt
from pynwb import NWBHDF5IO
f = sys.argv[1]
io = NWBHDF5IO(f, 'r'); nwb = io.read()
ts = nwb.intervals['tseries'].to_dataframe()
t0 = nwb.session_start_time
d = []
for _, r in ts.iterrows():
    if r.xml_start:
        x = dt.datetime.strptime(r.xml_start, "%m/%d/%Y %I:%M:%S %p").replace(tzinfo=t0.tzinfo)
        d.append((x - t0).total_seconds() - r.start_time)
print('T-series:', len(ts), dict(ts.context.value_counts()), '| start_source', ts.start_source.unique(), '| xml - sync start (s): min %.2f max %.2f' % (min(d), max(d)) if d else 'no xml')
print('  gaps between T-series (s):', np.round(ts.start_time.values[1:] - ts.stop_time.values[:-1], 1))
tr = nwb.trials.to_dataframe(); snd = nwb.intervals['sound_presentations'].to_dataframe()
print('trials', dict(tr.context.value_counts()), '| conditions', {c: dict(g.condition.value_counts().sort_index()) for c, g in tr.groupby('context')})
if 'excluded_as_spinning' in tr:
    c = tr[tr.context == 'passive_corridor']; print('  corridor trials kept', int((~c.excluded_as_spinning).sum()), 'spinning', int(c.excluded_as_spinning.sum()))
print('sounds', dict(snd.context.value_counts()), '| no trial:', dict(snd[snd.trial_index_in_context < 0].context.value_counts()) if 'trial_index_in_context' in snd else '')
a = tr[tr.context == 'active']
print('active: correct by condition', a.groupby('condition').correct.mean().round(2).to_dict(), '| left_turn', a.groupby('condition').left_turn.mean().round(2).to_dict())
ps = nwb.processing['ophys']['ImageSegmentation']['PlaneSegmentation']
print('cells', len(ps), dict(pd.Series(ps['cell_type'][:]).value_counts()))
beh = nwb.processing['behavior']
print('behavior', list(beh.data_interfaces), '| VR y finite frames by ctx:', {c: int(np.isfinite(beh['Position']['vr_position'].data[:, 1][ts_ := None] if False else 0)) for c in []})
y = beh['Position']['vr_position'].data[:, 1]
for c in ['active', 'passive_corridor', 'passive']:
    m = np.zeros(len(y), bool)
    for _, r in tr[tr.context == c].iterrows(): m[r.first_frame - 1:r.last_frame] = True
    print('   %s: trial frames %d, finite y %d' % (c, m.sum(), np.isfinite(y[m]).sum()))
print('acquisition', list(nwb.acquisition), '| intervals', list(nwb.intervals))
