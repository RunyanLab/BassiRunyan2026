"""Are sounds placed on the right imaging frames? Mean |t| across cells of the first-repeat sound-evoked dF/F change,
per context, vs the same number of random onsets in that context's T-series. Misplaced sounds sit at chance."""
import sys, numpy as np
from pynwb import NWBHDF5IO
nwb = NWBHDF5IO(sys.argv[1], 'r').read()
dff = nwb.processing['ophys']['DfOverF']['DfOverF'].data[:]
ts = nwb.intervals['tseries'].to_dataframe(); snd = nwb.intervals['sound_presentations'].to_dataframe()
off = np.concatenate([[0], np.cumsum(ts.n_frames.values)])
def score(on):
    on = np.array([o for o in on if o > 60 and o + 32 < dff.shape[0]])
    ev = np.array([dff[o + 1:o + 31].mean(0) - dff[o - 10:o].mean(0) for o in on])
    return np.nanmean(np.abs(np.nanmean(ev, 0) / (np.nanstd(ev, 0) / np.sqrt(len(on)))))
out = []
rng = np.random.default_rng(0)
for c in ['active', 'passive', 'passive_corridor']:
    s = snd[snd.context == c].sort_values('first_frame'); s = s[s.trial_num.ne(s.trial_num.shift())]
    if not len(s): continue
    ks = np.where(ts.context.values == c)[0]
    pool = np.concatenate([np.arange(off[k] + 61, off[k + 1] - 33) for k in ks])
    r = [score(rng.choice(pool, len(s))) for _ in range(3)]
    out.append('%s %.2f (rand %.2f)' % (c[:8], score(s.first_frame.values - 1), np.mean(r)))
print(sys.argv[2], ' | '.join(out), flush=True)
