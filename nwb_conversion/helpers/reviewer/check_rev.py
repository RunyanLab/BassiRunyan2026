"""Recompute the irrelevant-sound ('ctrl') index from a reviewer NWB and compare with Connie's noise.mod."""
import sys, os, numpy as np, pandas as pd
sys.path.insert(0, os.path.expanduser('~/conv')); from mat73load import lm_any
from pynwb import NWBHDF5IO
f, sess = sys.argv[1], sys.argv[2]          # sess like LD2-1L/2026-08-24
R = os.path.expanduser('~/mnt/Documents/Bassi et al analysis from Connie/Bassi2025/fig3/reviews/mod/updated')
SW = ['LD2-1L/2026-08-24','LD2-1L/2026-08-26','LD2-1L/2026-08-31','LD1-00/2026-08-24','LD1-00/2026-09-07','LD1-00/2026-09-08',
      'LD1-00/2026-09-09','LD1-00/2026-09-10','LD5-00/2026-08-27','LD5-00/2026-08-26','LD5-00/2026-08-25','LD5-00/2026-09-07',
      'LD5-00/2026-09-10','KW-2-1L/2026-08-04','KW-2-1L/2026-08-05','KW-2-1L/2026-08-07','KW-2-1L/2026-08-03','KN8-3L/2026-08-03',
      'KN8-3L/2026-08-05','KN8-3L/2026-08-07','KN8-3L/2026-07-28','KN8-3L/2026-07-29']
SAM = ['KN8-3L/2026-06-15','KN8-3L/2026-06-16','LD1-00/2026-09-16','LD1-00/2026-09-17','LD5-00/2026-09-16','LD5-00/2026-09-17']
if sess in SW: ref = lm_any(R + '/0thres_1000ms_sweeps_4/ctrl/separate/noise.mat', 'noise').mod[SW.index(sess)]
else: ref = lm_any(R + '/0thres_100ms_sAM/ctrl/separate/noise.mat', 'noise').mod[SAM.index(sess)]
nwb = NWBHDF5IO(f, 'r').read()
dff = nwb.processing['ophys']['DfOverF']['DfOverF'].data[:]
snd = nwb.intervals['sound_presentations'].to_dataframe()
def first_rep(ctx):
    s = snd[snd.context == ctx].sort_values('first_frame')     # first repeat of each pipeline trial_num, as in the paper
    if ctx == 'active': s = s[s.trial_index_in_context > 0]     # active: sounds inside imaging trials (fix_vr_sound_frames)
    return s.groupby('trial_num').first()
def resp(onsets):
    on = np.array([o for o in onsets if o - 60 >= 0 and o + 32 <= dff.shape[0]], int)
    return np.nanmean([dff[o + 1:o + 31].mean(0) for o in on], 0), len(on)   # frames 63:92 of a 60-before window
def idx(s, c):
    return (s - c) / (np.abs(s) + np.abs(c))
out = {}
for k, ctx in enumerate(['active', 'passive']):
    fr = first_rep(ctx); on = fr.first_frame.values - 1; cnd = fr.condition.values
    sides = []
    for st, ct in [(3, 1), (4, 2)]:
        rs, ns = resp(on[cnd == st]); rc, nc = resp(on[cnd == ct]); sides.append(idx(rs, rc))
    out[ctx] = np.nanmean(sides, 0)
fr = first_rep('passive'); on = fr.first_frame.values - 1; cnd = fr.condition.values
rs, _ = resp(on[cnd == 5]); rc, _ = resp(on[cnd == 1] + 100); out['irrelevant_alone'] = idx(rs, rc)
print(sess, '| cells NWB', dff.shape[1], 'paper', [np.size(ref[j]) for j in range(ref.shape[0])])
for j, ctx in enumerate(['active', 'passive', 'irrelevant_alone']):
    p = np.asarray(ref[j], float); m = out[ctx]; ok = np.isfinite(p) & np.isfinite(m)
    print('  %-17s r with paper index %.3f | sign agreement %.2f | median |paper| %.3f' % (ctx, np.corrcoef(m[ok], p[ok])[0, 1], np.mean(np.sign(m[ok]) == np.sign(p[ok])), np.median(np.abs(p))))
