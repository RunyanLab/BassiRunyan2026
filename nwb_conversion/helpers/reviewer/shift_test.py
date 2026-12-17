import sys, numpy as np
from pynwb import NWBHDF5IO
nwb = NWBHDF5IO(sys.argv[1], 'r').read()
dff = nwb.processing['ophys']['DfOverF']['DfOverF'].data[:]
ts = nwb.intervals['tseries'].to_dataframe(); snd = nwb.intervals['sound_presentations'].to_dataframe()
off = np.concatenate([[0], np.cumsum(ts.n_frames.values)])
s = snd[snd.context == 'active'].sort_values('first_frame'); s = s[s.trial_num.ne(s.trial_num.shift())]
pairs = [int(x) for x in sys.argv[2].split(',')]   # pipeline T-series k -> true T-series pairs[k-1]
def score(onsets):
    on = np.array([o for o in onsets if o > 60 and o + 32 < dff.shape[0]])
    ev = np.array([dff[o + 1:o + 31].mean(0) - dff[o - 10:o].mean(0) for o in on])    # trials x cells
    m = np.nanmean(ev, 0); se = np.nanstd(ev, 0) / np.sqrt(len(on))
    return np.nanmean(np.abs(m / se)), len(on)       # mean |t| across cells
pipe = s.first_frame.values - 1
k = np.searchsorted(off, s.first_frame.values, side='left')     # 1-based T-series
corr = np.array([o - off[kk - 1] + off[pairs[kk - 1] - 1] for o, kk in zip(pipe, k)])
rng = np.random.default_rng(1)
rand = [score(rng.integers(61, off[8] - 33, len(pipe)))[0] for _ in range(5)]
print('pipeline placement  mean|t| %.3f (n=%d)' % score(pipe))
print('re-paired placement mean|t| %.3f' % score(corr)[0])
print('random onsets       mean|t| %.3f +- %.3f' % (np.mean(rand), np.std(rand)))
