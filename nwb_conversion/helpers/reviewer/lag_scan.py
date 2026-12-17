import sys, numpy as np
from pynwb import NWBHDF5IO
nwb = NWBHDF5IO(sys.argv[1], 'r').read()
dff = nwb.processing['ophys']['DfOverF']['DfOverF'].data[:]
snd = nwb.intervals['sound_presentations'].to_dataframe()
s = snd[snd.context == sys.argv[2]].sort_values('first_frame'); s = s[s.trial_num.ne(s.trial_num.shift())]
on0 = s.first_frame.values - 1
def score(on):
    on = np.array([o for o in on if o > 60 and o + 32 < dff.shape[0]])
    ev = np.array([dff[o + 1:o + 31].mean(0) - dff[o - 10:o].mean(0) for o in on])
    return np.nanmean(np.abs(np.nanmean(ev, 0) / (np.nanstd(ev, 0) / np.sqrt(len(on)))))
lags = list(range(-300, 301, 15))
sc = [score(on0 + L) for L in lags]
print(sys.argv[2], 'best lag', lags[int(np.argmax(sc))], 'score %.2f' % max(sc), '| lag 0: %.2f' % sc[lags.index(0)])
print('  ', ' '.join('%d:%.2f' % (L, x) for L, x in zip(lags, sc) if abs(L) <= 120))
