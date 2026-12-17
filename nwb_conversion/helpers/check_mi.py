import sys, os, numpy as np, pandas as pd
from pynwb import NWBHDF5IO
f, sess = sys.argv[1], sys.argv[2]
nwb = NWBHDF5IO(f, 'r').read()
dff = nwb.processing['ophys']['DfOverF']['DfOverF'].data[:]
ct = np.array(nwb.processing['ophys']['ImageSegmentation']['PlaneSegmentation']['cell_type'][:])
tr = nwb.trials.to_dataframe(); snd = nwb.intervals['sound_presentations'].to_dataframe()
ref = pd.read_csv(os.path.expanduser('~/mnt/BassiRunyan2026/release/data/neurons_modulation.csv'))
r = ref[ref.session.str.replace('\\', '/', regex=False) == sess].sort_values('neuron')
print(sess, '| cells NWB', dff.shape[1], 'paper', len(r), '| cell types identical:', bool((ct == r.celltype.values).all()) if len(r) == len(ct) else 'n/a',
      dict(pd.Series(ct).value_counts()))
for ctx, col in [('active', 'SI_active'), ('passive', 'SI_passive')]:
    s = snd[snd.context == ctx].sort_values('first_frame')
    T = tr[(tr.context == ctx) & (~tr.is_stim_trial)]
    on = []
    for _, t in T.iterrows():
        x = s[(s.first_frame >= t.first_frame) & (s.first_frame <= t.last_frame)]
        if len(x): on.append(int(x.first_frame.iloc[0]) - 1)
    on = np.array([o for o in on if o >= 60 and o + 32 < dff.shape[0]])
    pre = np.mean([dff[o-10:o].mean(0) for o in on], 0); post = np.mean([dff[o+2:o+32].mean(0) for o in on], 0)
    mi = (post - pre) / (post + pre)
    print(f'  {ctx}: {len(on)} sound-only trials | r with paper {col} = {np.corrcoef(mi, r[col].values)[0,1]:.3f} | median |diff| {np.median(np.abs(mi - r[col].values)):.4f}')
# passive variant: drop trials that contain an LED photostim event (not just is_stim_trial)
og = nwb.intervals['photostim_events'].to_dataframe()
stimf = og[og.event_type == 'photostim'][['first_frame', 'last_frame']].values
s = snd[snd.context == 'passive'].sort_values('first_frame')
T = tr[tr.context == 'passive']
on = []
for _, t in T.iterrows():
    if ((stimf[:, 0] >= t.first_frame) & (stimf[:, 0] <= t.last_frame)).any(): continue
    x = s[(s.first_frame >= t.first_frame) & (s.first_frame <= t.last_frame)]
    if len(x): on.append(int(x.first_frame.iloc[0]) - 1)
on = np.array([o for o in on if o >= 60 and o + 32 < dff.shape[0]])
pre = np.mean([dff[o-10:o].mean(0) for o in on], 0); post = np.mean([dff[o+2:o+32].mean(0) for o in on], 0)
mi = (post - pre) / (post + pre)
print(f'  passive (no LED in trial): {len(on)} trials | r = {np.corrcoef(mi, r["SI_passive"].values)[0,1]:.3f}')
print('  passive trials', len(T), 'flagged is_stim', int(T.is_stim_trial.sum()))
