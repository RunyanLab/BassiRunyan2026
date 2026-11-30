"""Independent re-implementation (Python/pandas) of the data handling behind every test in
stats/stats_fig1.m, stats_fig2.m, stats_fig3.m and stats_ed.m.

It does NOT fit any model. It writes, for each model, the exact rows that enter it
(tests/oracle/work/models/<id>.csv: y, g, mouse, session[, x, cov]) and one table of the tests
(tests/oracle/work/tests.csv). fit_lmer.R then fits every model with lme4 / lmerTest.
Written separately from the MATLAB code (double programming), so a data-handling bug in either
implementation shows up as a disagreement.

Usage (from the repository root):  python3 tests/oracle/build_model_inputs.py
Needs numpy, pandas, scipy.
"""
import os, sys, json
import numpy as np, pandas as pd, scipy.io as sio

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATA = os.path.join(ROOT, 'data')
WORK = os.path.join(ROOT, 'tests', 'oracle', 'work')
os.makedirs(os.path.join(WORK, 'models'), exist_ok=True)
rd = lambda *p: pd.read_csv(os.path.join(DATA, *p))
S = rd('sessions.csv')
MOUSE = dict(zip(S.dataset, S.mouse))
CT = ['Pyr', 'SOM', 'PV']

models, tests = [], []
fam_counter = [0]

def new_family():
    fam_counter[0] += 1
    return fam_counter[0]

def add_model(df, kind, session_re=None):
    """df: columns y, g, mouse, session (+ x, cov for trial models). Returns model id."""
    df = df.copy()
    df = df[np.isfinite(df.y.astype(float))]
    mid = f'm{len(models) + 1:03d}'
    if session_re is None:
        session_re = bool(df.groupby('session').size().max() > 1)
    df.to_csv(os.path.join(WORK, 'models', mid + '.csv'), index=False)
    models.append(dict(id=mid, kind=kind, session_re=session_re))
    return mid, df

def group_lme(y, g, mouse, session, levels, vs0=False, pairs=None, session_re=None, fam=None,
              figure='', panel='', rename=lambda s: s):
    d = pd.DataFrame(dict(y=np.asarray(y, float), g=list(g), mouse=list(mouse), session=list(session)))
    d = d[d.g.isin(levels)]
    mid, d = add_model(d, 'group', session_re)
    present = [l for l in levels if (d.g == l).any()]
    out = []
    if vs0:
        for l in present:
            out.append((rename(f'{l} vs 0'), l, ''))
    if pairs is None and not vs0:
        pairs = [(present[a], present[b]) for a in range(len(present)) for b in range(a + 1, len(present))]
    for a, b in (pairs or []):
        if a in present and b in present:
            out.append((rename(f'{a} - {b}'), a, b))
    for name, a, b in out:
        tests.append(dict(model=mid, family=fam, figure=figure, panel=panel, comparison=name, a=a, b=b))
    return out

def trial_lme(y, x, mouse, session, cov=None, fam=None, figure='', panel='', name=''):
    d = pd.DataFrame(dict(y=np.asarray(y, float), x=np.asarray(x, float), mouse=list(mouse), session=list(session)))
    if cov is not None:
        d['cov'] = np.asarray(cov, float)
    mid, _ = add_model(d, 'trial_cov' if cov is not None else 'trial', True)
    tests.append(dict(model=mid, family=fam, figure=figure, panel=panel, comparison=name, a='x', b=''))

def sess_means(df, val, grp):
    m = df.groupby(['session', grp], sort=False).agg(y=(val, lambda v: np.nanmean(v) if np.isfinite(v).any() else np.nan),
                                                      mouse=('mouse', 'first')).reset_index()
    return m.rename(columns={grp: 'g'})

# ======================================================================= Fig. 1
F = 'Fig. 1'
T = rd('fig1', 'f_peak_fractions_by_session.csv')
T['mouse'] = T.dataset.map(MOUSE); T['session'] = T.dataset.map(lambda d: f's{d:02d}')
fam = new_family()
for ep in ['S1', 'S2', 'S3', 'turn', 'reward', 'ITI']:
    k = T[T.epoch == ep]
    group_lme(k.fraction, k.celltype, k.mouse, k.session, CT, fam=fam, figure=F, panel='f', rename=lambda s, ep=ep: f'{ep}: {s}')
D = sio.loadmat(os.path.join(DATA, 'fig1', 'g_decoding_timecourse.mat'), squeeze_me=True, struct_as_record=False)
for ev, k0 in [('sound_category', 1), ('choice', 4), ('outcome', 5)]:
    e = D[ev]; i0 = int(np.atleast_1d(e.event_onset_bins)[k0 - 1]) - 1
    win = slice(i0, i0 + 5)
    y = (e.accuracy[:, :, win].mean(axis=2) - e.shuffled[:, :, win].mean(axis=2))
    ds = np.atleast_1d(e.dataset).astype(int)
    rows = [(y[c, s], CT[c], MOUSE[ds[s]], f's{ds[s]:02d}') for c in range(3) for s in range(len(ds))]
    yy, gg, mm, ss = zip(*rows)
    group_lme(yy, gg, mm, ss, CT, vs0=True, fam=new_family(), figure=F, panel='g',
              rename=lambda s: s.replace('vs 0', 'vs shuffled labels'))
T = rd('fig1', 'hij_left_neuron_adding_by_session.csv')
for ev, pan in [('sound_category', 'h (left)'), ('choice', 'i (left)'), ('outcome', 'j (left)')]:
    fam = new_family()
    for N in list(range(1, 8)) + [10, 15, 20]:
        k = T[(T.event == ev) & (T.n_neurons == N)]
        if k.empty: continue
        lv = [c for c, mx in zip(CT, [np.inf, 10, 20]) if N <= mx and (k.celltype == c).sum() >= 6]
        if len(lv) < 2: continue
        group_lme(100 * k.accuracy, k.celltype, k.mouse, k.session, lv, fam=fam, figure=F, panel=pan,
                  rename=lambda s, N=N: f'N = {N}: {s}')
T = rd('fig1', 'hij_right_peak_info_neurons.csv')
for ev, pan in [('sound_category', 'h (right)'), ('choice', 'i (right)'), ('outcome', 'j (right)')]:
    k = T[(T.event == ev) & (T.informative == 1)].copy(); k['v'] = 1000 * k.peak_info
    m = sess_means(k, 'v', 'celltype')
    group_lme(m.y, m.g, m.mouse, m.session, CT, fam=new_family(), figure=F, panel=pan)

# ======================================================================= Fig. 2
F = 'Fig. 2'
ap = lambda s: s.replace(' vs 0', ': Active - Passive').replace('Both', 'Sound & photostim')
for pan, fn in [('i', 'i_abs_SI_all_neurons_by_session.csv'), ('k', 'k_abs_PMI_all_neurons_by_session.csv')]:
    T = rd('fig2', fn)
    group_lme(T.active - T.passive, T.celltype, T.mouse, T.session, CT, vs0=True, fam=new_family(), figure=F, panel=pan, rename=ap)
T = rd('fig2', 'o_corr_by_session.csv'); T = T[np.isfinite(T.r)]
gc = T.group + ' ' + T.context
lv = ['Sound Active', 'Sound Passive', 'Photostim Active', 'Photostim Passive', 'Both Active', 'Both Passive']
group_lme(T.r, gc, T.mouse, T.session, lv, vs0=True, fam=new_family(), figure=F, panel='o', rename=lambda s: s.replace('Both', 'Sound & photostim'))
def ctxpair(s):
    a, b = s.split(' - '); ga, ca = a.split(' '); gb, cb = b.split(' ')
    return f'{ca}: {ga} - {gb}'.replace('Both', 'Sound & photostim')
group_lme(T.r, gc, T.mouse, T.session, lv, fam=new_family(), figure=F, panel='o', rename=ctxpair,
          pairs=[('Sound Active', 'Photostim Active'), ('Sound Active', 'Both Active'), ('Photostim Active', 'Both Active'),
                 ('Sound Passive', 'Photostim Passive'), ('Sound Passive', 'Both Passive'), ('Photostim Passive', 'Both Passive')])
W = T.pivot_table(index=['session', 'mouse', 'group'], columns='context', values='r', aggfunc='first').reset_index().dropna(subset=['Active', 'Passive'])
group_lme(W.Active - W.Passive, W.group, W.mouse, W.session, ['Sound', 'Photostim', 'Both'], vs0=True, fam=new_family(), figure=F, panel='o', rename=ap)

# ======================================================================= Fig. 3
F = 'Fig. 3'
T = rd('fig3', 'b_prestim_mean_by_session.csv')
nm = {'Spos_ctx': 'Sound-modulated, SI > 0', 'Sneg_ctx': 'Sound-modulated, SI < 0', 'P': 'Photostim-modulated', 'B': 'Sound & photostim', 'U': 'Unmodulated'}
group_lme(T.delta, T.group, T.mouse, T.session, list(nm), vs0=True, fam=new_family(), figure=F, panel='b',
          rename=lambda s: nm[s.replace(' vs 0', '')] + ': Active - Passive')
si = lambda s: s.replace('SI > 0', 'SI > 0.1').replace('SI < 0', 'SI < -0.1')
for pan, fn, lv in [('d', 'd_weights_celltypes_neurons.csv', CT), ('e', 'e_weights_5groups_neurons.csv', ['Sound SI > 0', 'Sound SI < 0', 'Photostim', 'S&P', 'Unmodulated'])]:
    m = sess_means(rd('fig3', fn), 'weight', 'group'); fam = new_family()
    group_lme(m.y, m.g, m.mouse, m.session, lv, vs0=True, fam=fam, figure=F, panel=pan, rename=si)
    group_lme(m.y, m.g, m.mouse, m.session, lv, fam=fam, figure=F, panel=pan, rename=si)
P = rd('fig3', 'fg_projection_trials.csv')
for pan, ax in [('f', 'Sound'), ('g', 'Stim')]:
    k = P[P.proj_axis == ax]
    trial_lme(k.projection, k.engagement, k.mouse, k.session, fam=new_family(), figure=F, panel=pan, name='Slope (Active + Passive trials, as plotted)')
    trial_lme(k.projection, k.engagement, k.mouse, k.session, cov=(k.context == 'Active').astype(float), fam=new_family(), figure=F, panel=pan,
              name='Slope within context (context as covariate)')
def session_z(df, xc, yc, split=None):
    out = []
    for s, k in df.groupby('session', sort=False):
        sp = k[split] if split else pd.Series(1, index=k.index)
        r = [np.corrcoef(k.loc[sp == q, xc], k.loc[sp == q, yc])[0, 1] for q in sorted(sp.unique())]
        out.append((np.mean(np.arctanh(r)), 'r', k.mouse.iloc[0], s))
    return zip(*out)
for pan, ax in [('f', 'Sound'), ('g', 'Stim')]:
    z, g, mo, se = session_z(P[P.proj_axis == ax], 'engagement', 'projection', 'split')
    group_lme(z, g, mo, se, ['r'], vs0=True, fam=new_family(), figure=F, panel=pan, rename=lambda s: 'Mean session r vs 0 (Fisher z)')
H = rd('fig3', 'h_performance_trials.csv')
trial_lme(H.correct, H.engagement, H.mouse, H.session, fam=new_family(), figure=F, panel='h', name='Slope (delta fraction correct per unit engagement)')
z, g, mo, se = session_z(H, 'engagement', 'correct')
group_lme(z, g, mo, se, ['r'], vs0=True, fam=new_family(), figure=F, panel='h', rename=lambda s: 'Mean session r vs 0 (Fisher z)')

# ======================================================================= Extended Data
def paired(T, col, a='Active', b='Passive'):
    W = T.pivot_table(index=['session', 'mouse'], columns='context', values=col, aggfunc='first').reset_index()
    return W[a] - W[b], W.mouse, W.session
def one_group(d, mouse, session, fam, figure, panel, name):
    group_lme(d, ['all'] * len(d), mouse, session, ['all'], vs0=True, session_re=False, fam=fam, figure=figure, panel=panel, rename=lambda s: name)
def ctx_family(T, figure, panel):
    group_lme(T.active - T.passive, T.celltype, T.mouse, T.session, CT, vs0=True, fam=new_family(), figure=figure, panel=panel,
              rename=lambda s: s.replace(' vs 0', ': Active - Passive'))
F = 'ED Fig. 2'
T = rd('ed2', 'd_speed_pm2s_by_session.csv'); fam = new_family()
for col, nmx in [('pitch', 'Pitch'), ('roll', 'Roll'), ('total', 'Total speed')]:
    one_group(*paired(T, col), fam, F, 'd', f'{nmx}: Active - Passive')
ctx_family(rd('ed2', 'e_abs_SI_speed_matched_by_session.csv'), F, 'e')
ctx_family(rd('ed2', 'f_abs_PMI_speed_matched_by_session.csv'), F, 'f')
one_group(*paired(rd('ed2', 'g_speed_acceleration_onset_by_session.csv'), 'acc'), new_family(), F, 'g', 'Acceleration: Active - Passive')
T = rd('ed2', 'ij_running_glm_abs_MI_by_session.csv')
for pan, it in [('i', 'Sound'), ('j', 'Photostim')]:
    k = T[T.index_type == it]
    group_lme(k.true_minus_pred, k.context, k.mouse, k.session, ['Active', 'Passive'], vs0=True, fam=new_family(), figure=F, panel=pan,
              rename=lambda s: s.replace(' vs 0', ': True - Running-only prediction'))
T = rd('ed3', 'e_photostim_index_neurons.csv'); T['a'] = T.MI.abs(); T['session'] = T.group + ':' + T.session
m = sess_means(T, 'a', 'group')
group_lme(m.y, m.g, m.mouse, m.session, ['Experimental', 'Control'], session_re=False, fam=new_family(), figure='ED Fig. 3', panel='e')
T = rd('ed4', 'e_decoding_active_passive_by_session.csv'); fam = new_family()
group_lme(T.accuracy - T.shuffled, T.context, T.mouse, T.session, ['Active', 'Passive'], vs0=True, fam=fam, figure='ED Fig. 4', panel='e',
          rename=lambda s: s.replace('vs 0', 'vs shuffled labels'))
group_lme(T.accuracy, T.context, T.mouse, T.session, ['Active', 'Passive'], fam=fam, figure='ED Fig. 4', panel='e')
T = rd('ed5', 'k_behaviour_by_session.csv'); fam = new_family()
for col, lab, sc in [('correct', '% correct', 100), ('left', '% left choices', 100), ('turn', 'Time to turn onset (s)', 1)]:
    one_group(sc * (T[col + '_stim'] - T[col + '_nostim']), T.mouse, T.session, fam, 'ED Fig. 5', 'k', f'{lab}: Stim - No stim')
F = 'ED Fig. 6'
for pan, fn in [('d', 'd_abs_SI_sig_neurons_by_session.csv'), ('h', 'h_abs_PMI_sig_neurons_by_session.csv'),
                ('j', 'j_abs_SI_repeat2_by_session.csv'), ('l', 'l_abs_SI_repeat3_by_session.csv')]:
    ctx_family(rd('ed6', fn), F, pan)
T = rd('ed6', 'n_post_stim_photostim_neurons_by_session.csv')
one_group(T.active - T.passive, T.mouse, T.session, new_family(), F, 'n', 'Photostim-modulated: Active - Passive')
F = 'ED Fig. 7'
T = rd('ed7', 'de_irrelevant_FM_sweep_abs_MI_by_session.csv')
for pan, v in [('d', 'significant_neurons_Pyr'), ('e (middle)', 'all_neurons_Pyr')]:
    k = T[T.version == v]; one_group(k.delta, k.mouse, k.session, new_family(), F, pan, 'Pyr: Active - Passive')
ctx_family(T[T.version == 'labelled_sessions_3celltypes'], F, 'e (right)')
T = rd('ed7', 'g_abs_SI_passive_corridor_by_session.csv')
one_group(T.active - T.passive, T.mouse, T.session, new_family(), F, 'g', 'Pyr: Active - Passive corridor')
F = 'ED Fig. 8'
N = rd('ed8', 'neurons_engagement.csv'); sig = N.sig_engaged.astype(str) == 'True'
N['absEI'] = N.EI.abs(); N['pos'] = (sig & (N.EI > 0)).astype(float); N['neg'] = (sig & (N.EI < 0)).astype(float)
G5 = ['Sound Pos', 'Sound Neg', 'Photostim', 'S&P', 'Unmodulated']
m = sess_means(N[sig], 'absEI', 'celltype'); group_lme(m.y, m.g, m.mouse, m.session, CT, fam=new_family(), figure=F, panel='d')
mp = sess_means(N, 'pos', 'celltype'); mn = sess_means(N, 'neg', 'celltype')
group_lme(mp.y - mn.y, mp.g, mp.mouse, mp.session, CT, vs0=True, fam=new_family(), figure=F, panel='g')
group_lme(mp.y, mp.g, mp.mouse, mp.session, CT, fam=new_family(), figure=F, panel='g')
group_lme(mn.y, mn.g, mn.mouse, mn.session, CT, fam=new_family(), figure=F, panel='g')
m = sess_means(N[sig], 'absEI', 'group5'); group_lme(m.y, m.g, m.mouse, m.session, G5, fam=new_family(), figure=F, panel='h')
m = sess_means(N[sig], 'EI', 'group5'); group_lme(m.y, m.g, m.mouse, m.session, G5, fam=new_family(), figure=F, panel='j')
mp = sess_means(N, 'pos', 'group5'); mn = sess_means(N, 'neg', 'group5')
group_lme(mp.y - mn.y, mp.g, mp.mouse, mp.session, G5, vs0=True, fam=new_family(), figure=F, panel='k')
F = 'ED Fig. 9'
one_group(*paired(rd('ed9', 'c_engagement_projection_by_session.csv'), 'engagement'), new_family(), F, 'c', 'Active - Passive')
T = rd('ed9', 'e_projection_trials_celltype_axes.csv'); fam = new_family()
for ax in ['Sound', 'Stim']:
    for c in CT:
        k = T[(T.proj_axis == ax) & (T.celltype == c)]
        trial_lme(k.projection, k.engagement, k.mouse, k.session, fam=fam, figure=F, panel='e',
                  name=f"{ax.replace('Stim', 'Photostim')} projection vs {c} engagement axis")

pd.DataFrame(models).to_csv(os.path.join(WORK, 'models.csv'), index=False)
pd.DataFrame(tests).to_csv(os.path.join(WORK, 'tests.csv'), index=False)
print(f'{len(models)} models, {len(tests)} tests, {fam_counter[0]} Holm families -> {WORK}')
