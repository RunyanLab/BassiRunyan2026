"""Extended Data source data (session-level / neuron-level values) -> data/edN/."""
from common import *
S = f'{FC}/lme_supp_figs_2026-11-15'
cl = pd.read_csv(f'{S}/supp_connected_lines_by_session.csv')
def lines(panel, fn, d):
    to_csv(cl[cl.panel == panel].drop(columns='panel').rename(columns={'group': 'celltype'}), f'{out(d)}/{fn}')
# ED Fig 2 (running)
to_csv(pd.read_csv(f'{S}/ED4d_speed_by_session.csv'), f'{out("ed2")}/d_speed_pm2s_by_session.csv')
lines('ED4a_speed_matched_sound', 'e_abs_SI_speed_matched_by_session.csv', 'ed2')
lines('ED4b_speed_matched_photostim', 'f_abs_PMI_speed_matched_by_session.csv', 'ed2')
to_csv(pd.read_csv(f'{S}/ED4dg_onset_speed_by_session.csv'), f'{out("ed2")}/g_speed_acceleration_onset_by_session.csv')
to_csv(pd.read_csv(f'{S}/ED4ij_running_glm_mi_by_session.csv'), f'{out("ed2")}/ij_running_glm_abs_MI_by_session.csv')
# ED Fig 3 (control mice)
to_csv(pd.read_csv(f'{S}/ED3e_photostim_index_neurons.csv'), f'{out("ed3")}/e_photostim_index_neurons.csv', digits=6)
# ED Fig 4 (decoding active vs passive) and ED Fig 5 (behaviour, photostim vs no photostim)
to_csv(pd.read_csv(f'{S}/ED5e_active_passive_decoding_by_session.csv'), f'{out("ed4")}/e_decoding_active_passive_by_session.csv')
to_csv(pd.read_csv(f'{S}/ED6k_behaviour_by_session.csv'), f'{out("ed5")}/k_behaviour_by_session.csv')
# ED Fig 6 (modulation-index details)
sv = pd.read_csv(f'{FC}/lme_by_mouse_2026-11-12/session_values.csv')
to_csv(sv[sv['index'] == 'sound'].drop(columns=['index', 'mouse_id']), f'{out("ed6")}/d_abs_SI_sig_neurons_by_session.csv')
to_csv(sv[sv['index'] == 'photostim'].drop(columns=['index', 'mouse_id']), f'{out("ed6")}/h_abs_PMI_sig_neurons_by_session.csv')
lines('ED7m_sound_repeat2', 'j_abs_SI_repeat2_by_session.csv', 'ed6')
lines('ED7o_sound_repeat3', 'l_abs_SI_repeat3_by_session.csv', 'ed6')
lines('ED7k_post_sound_stim', 'n_post_stim_photostim_neurons_by_session.csv', 'ed6')
# ED Fig 7 (irrelevant sounds, passive corridor)
r = pd.read_csv(f'{S}/R3_irrelevant_all_neurons_by_session.csv')
r['version'] = r.version.map({'Pyr only (panel g)': 'all_neurons_Pyr', 'Pyr only, significant neurons (panel f)': 'significant_neurons_Pyr',
                               'Pyr, SOM, PV (labelled sessions)': 'labelled_sessions_3celltypes', 'Pyr only (panel e)': 'all_neurons_Pyr'})
to_csv(r[r.sound == '1000 ms FM sweep'].drop(columns='saved_perm_p'), f'{out("ed7")}/de_irrelevant_FM_sweep_abs_MI_by_session.csv')
lines('ED7q_passive_corridor', 'g_abs_SI_passive_corridor_by_session.csv', 'ed7')
# ED Fig 8 (engagement index), one row per neuron
to_csv(pd.read_csv(f'{FC}/joint_celltype_group_2026-11-17/neurons_joint.csv'), f'{out("ed8")}/neurons_engagement.csv', digits=6)
# ED Fig 9
to_csv(pd.read_csv(f'{S}/ED9c_engagement_by_session.csv'), f'{out("ed9")}/c_engagement_projection_by_session.csv')
to_csv(pd.read_csv(f'{S}/ED9e_trials_celltype_axes.csv'), f'{out("ed9")}/e_projection_trials_celltype_axes.csv', digits=6)
print('ed done')
