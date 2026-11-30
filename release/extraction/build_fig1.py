"""Figure 1 source data -> data/fig1/."""
import h5py
from common import *
from figfile import read_fig
D = out('fig1'); S = sessions()
to_csv(S, f'{DATA}/sessions.csv')
# b: task performance per imaging session (fraction correct, all trials)
perf = sio.loadmat(f'{SRC}/data/performance.mat', squeeze_me=True, struct_as_record=False)['performance']
to_csv(S.assign(pct_correct=[100 * p.correct_all for p in perf]), f'{D}/b_performance_by_session.csv')
# e: dF/F heatmaps (sorted on one half of trials, displayed with the other), as plotted
ax = read_fig(f'{SRC}/fig1/reviews/R1_5_dff_heatmap_2026-11-11/heatmaps_dff_R1_5.fig')
hm = {}
for a, ct in zip([a for a in ax if a['images'] and np.ndim(a['images'][0]['C']) == 2], ['Pyr', 'SOM', 'PV']):
    C = np.round(a['images'][0]['C'] * 1000); C[~np.isfinite(C)] = -32768
    hm[ct] = C.astype(np.int16)   # dF/F x 1000; -32768 = NaN (blank column between alignment windows)
    hm[ct + '_xlines'] = np.array([x['value'] for x in a['xlines']], float)
hm['scale'] = 1e-3
hm['note'] = 'int16 values x scale = dF/F (-32768 = NaN). Trial-averaged dF/F, neurons sorted by peak time on half of the trials and displayed with the other half (Fig. 1e). Columns: frames of the concatenated S1-S3 / turn / reward / ITI alignment windows; xlines = event onsets / window boundaries (frames).'
savemat(f'{D}/e_heatmaps_dff.mat', hm)
# f: fraction of neurons peaking in each epoch, per session and cell type
to_csv(pd.read_csv(f'{FC}/lme_main_figs_2026-11-15/fig1g_peak_fractions_by_session.csv'), f'{D}/f_peak_fractions_by_session.csv')
# g: population decoding accuracy over time (full populations), mean of 10 cross-validation splits
dec = {}
for ev in ['sound_category', 'choice', 'outcome']:
    f = h5py.File(f'{SRC}/data/Active_decoding/SVM/{ev}_svm_outputs_full.mat', 'r'); s = f['svm_outputs']
    mice = np.array(s['meta/current_mice']).ravel().astype(int); sm = s['svm_mat']
    A, Sh = [], []
    for ct in range(3):
        A.append(np.stack([np.array(f[sm[ct, j]]['accuracy']).mean(1) for j in range(len(mice))]))
        Sh.append(np.stack([np.array(f[sm[ct, j]]['shuff_accuracy']).mean(1) for j in range(len(mice))]))
    dec[ev] = dict(accuracy=np.stack(A).astype(np.float32), shuffled=np.stack(Sh).astype(np.float32), dataset=mice,
                   bin_frames=np.array(s['mdl_param/binns']).ravel(), event_onset_bins=np.array(s['event_onsets']).ravel(),
                   celltypes=np.array(['Pyr', 'SOM', 'PV'], dtype=object))
dec['note'] = 'accuracy/shuffled: celltype (Pyr,SOM,PV) x session x time bin (3-frame bins), percent correct, mean over 10 splits. event_onset_bins: S1,S2,S3,turn,reward onsets.'
savemat(f'{D}/g_decoding_timecourse.mat', dec)
# h-j left: decoding accuracy vs number of neurons (random subsets), per session
to_csv(pd.read_csv(f'{FC}/lme_main_figs_2026-11-15/fig1ln_neuron_adding_by_session.csv'), f'{D}/hij_left_neuron_adding_by_session.csv')
# h-j right: peak single-neuron information (GLM decoder), every neuron; informative = peak > 0.06 bits.
# Restricted to the 19 decoding sessions used for h-j left (datasets 3, 8, 9, 21, 22, 23 excluded for all three
# variables; the source file has 23 / 23 / 19 sessions for sound category / choice / outcome). Decision 2026-11-30.
P = pd.read_csv(f'{FC}/lme_supp_figs_2026-11-15/informative_distribution_2026-11-16/neuron_peak_info.csv')
to_csv(P[~P.dataset.isin([3, 8, 9, 21, 22, 23])], f'{D}/hij_right_peak_info_neurons.csv')
print('fig1 done')
