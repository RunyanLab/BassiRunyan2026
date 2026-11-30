"""Figure 2 source data -> data/fig2/ (h, j, l use data/neurons_modulation.csv)."""
from common import *
from figfile import read_fig
D = out('fig2'); S = sessions()
def traces(fn):
    """mean and s.e.m. across sessions (Active, Passive) for Pyr/SOM/PV, as plotted (shadedErrorBar lines)."""
    o = {}
    for a, ct in zip(read_fig(fn), ['Pyr', 'SOM', 'PV']):
        L = [l['y'] for l in a['lines']]          # [lo, hi, mean] Active, then [lo, hi, mean] Passive
        o[ct] = dict(active_mean=L[2], active_sem=(L[1] - L[0]) / 2, passive_mean=L[5], passive_sem=(L[4] - L[3]) / 2,
                     ylim=np.asarray(a['ylim'], float))
    o['frames'] = np.arange(1, len(L[0]) + 1); o['onset_frame'] = 61; o['frame_rate'] = 30.0; o['xlim_frames'] = np.array([31, 91])
    return o
A = f'{FC}/saved_by_scripts/fig2_nature/avg_traces'
d = traces(f'{A}/avg_traces_raw_ctrl_ylims_sound_dff_positive_modulated.fig')
d['note'] = 'Sound-only trials; significantly sound-modulated neurons with SI > 0.1; raw dF/F; mean +/- s.e.m. across sessions (Pyr 25, SOM 16, PV 15).'
savemat(f'{D}/d_sound_traces.mat', d)
g = traces(f'{A}/avg_traces_raw_stim_opto_dff_positive_modulated.fig')
g['note'] = 'Sound + photostim trials; photostim-modulated neurons with positive PMI; mean +/- s.e.m. across sessions (Pyr 24, SOM 11, PV 12).'
savemat(f'{D}/g_photostim_traces.mat', g)
c = pd.read_csv(f'{FC}/lme_supp_figs_2026-11-15/supp_connected_lines_by_session.csv')
to_csv(c[c.panel == 'ED7d_sound_all_neurons'].drop(columns='panel').rename(columns={'group': 'celltype'}), f'{D}/i_abs_SI_all_neurons_by_session.csv')
to_csv(c[c.panel == 'ED7h_photostim_all_neurons'].drop(columns='panel').rename(columns={'group': 'celltype'}), f'{D}/k_abs_PMI_all_neurons_by_session.csv')
O = f'{FC}/fig2o_original_2026-11-15'
to_csv(pd.read_csv(f'{O}/fig2o_neurons.csv'), f'{D}/mn_post_responses_neurons.csv', digits=6)
s = pd.read_csv(f'{O}/fig2o_sessions.csv')
to_csv(s[['dataset', 'session', 'mouse', 'group', 'context', 'n_neurons', 'r_in_Connie_figure', 'two_neuron_r_pm1']].rename(
    columns={'r_in_Connie_figure': 'r'}), f'{D}/o_corr_by_session.csv')
print('fig2 done')
