"""Figure 3 source data -> data/fig3/."""
from common import *
from figfile import read_fig
D = out('fig3')
t = pd.read_csv(f'{FC}/prestim_traces_SI_sign_2026-11-21/traces_session_means.csv')
t = t[(t.trials == 'ctrl') & t.group.isin(['Spos_ctx', 'Sneg_ctx', 'P', 'B', 'U'])].copy()
t['group'] = t.group.map({'Spos_ctx': 'Sound SI>0', 'Sneg_ctx': 'Sound SI<0', 'P': 'Photostim', 'B': 'S&P', 'U': 'Unmodulated'})
to_csv(t.drop(columns='trials'), f'{D}/a_prestim_traces_by_session.csv', digits=6)
b = pd.read_csv(f'{FC}/prestim_mean_SI_sign_2026-11-21/prestim_mean_session_values.csv')
to_csv(b, f'{D}/b_prestim_mean_by_session.csv')
ax = read_fig(f'{FC}/saved_by_scripts/fig3_nature/meansplit_proj_traces_axis_context_n_24.fig')
a = [x for x in ax if x['lines']][0]
c = {'lines_y': [l['y'] for l in a['lines']], 'lines_x': [l['x'] for l in a['lines']], 'patches_y': [p['y'] for p in a['patches']],
     'patches_x': [p['x'] for p in a['patches']], 'xlim': a['xlim'], 'ylim': a['ylim'],
     'note': 'Engagement-axis projection, mean +/- s.e.m. across 24 sessions (held-out trials), Active and Passive, as plotted.'}
savemat(f'{D}/c_engagement_projection.mat', c)
W = f'{FC}/fig3e_weights_5groups_2026-11-21'
to_csv(pd.read_csv(f'{W}/weights_celltypes.csv').drop(columns='split'), f'{D}/d_weights_celltypes_neurons.csv')
w5 = pd.read_csv(f'{W}/weights_5groups.csv'); to_csv(w5[w5.split == 'thr'].drop(columns='split'), f'{D}/e_weights_5groups_neurons.csv')
to_csv(pd.read_csv(f'{FC}/lme_main_figs_2026-11-15/fig3fg_trials.csv'), f'{D}/fg_projection_trials.csv', digits=6)
to_csv(pd.read_csv(f'{FC}/lme_main_figs_2026-11-15/fig3h_trials.csv'), f'{D}/h_performance_trials.csv', digits=6)
print('fig3 done')
