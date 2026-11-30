"""One row per neuron (25 sessions): cell type, sound and photostim modulation indices and significance.
Used by Fig. 2h-l, ED Figs 4-6 (pies, heatmaps of significant neurons)."""
from common import *
S = sessions()
L = lambda fn, k: sio.loadmat(f'{SRC}/data/{fn}', squeeze_me=True, struct_as_record=False)[k]
snd, opt, cts = L('sound.mat', 'sound'), L('opto.mat', 'opto'), L('all_celltypes.mat', 'all_celltypes')
vec = lambda x: np.atleast_1d(np.asarray(x, float)).ravel()
idx = lambda x: set(np.atleast_1d(np.asarray(x)).ravel().astype(int).tolist()) if np.size(x) else set()
rows = []
for d in range(25):
    ct = {}
    for f, name in [('pyr_cells', 'Pyr'), ('som_cells', 'SOM'), ('pv_cells', 'PV')]:
        for i in idx(getattr(cts[d], f)): ct[i] = name
    si = [vec(snd.mod[d, c]) for c in range(2)]
    n = len(si[0])
    ss = [idx(snd.sig_mod_boot_thr[d, c]) for c in range(2)]
    has_opto = d < opt.sig_mod_boot_thr.shape[0]
    pm = [vec(opt.mod[d, c]) for c in range(3)]
    pp = [vec(opt.mod_prepost[d, c]) for c in range(3)]
    ps = idx(opt.sig_mod_boot_thr[d, 2]) if has_opto else set()
    for i in range(1, n + 1):
        g = lambda v: v[i - 1] if len(v) >= i else np.nan
        rows.append(dict(dataset=d + 1, neuron=i, celltype=ct.get(i, ''),
                         SI_active=g(si[0]), SI_passive=g(si[1]), sig_sound_active=int(i in ss[0]), sig_sound_passive=int(i in ss[1]),
                         PMI_active=g(pm[0]), PMI_passive=g(pm[1]), PMI_spont=g(pm[2]), photostim_MI_spont=g(pp[2]),
                         sig_photostim=int(i in ps) if has_opto else -1))
N = pd.DataFrame(rows).merge(S, on='dataset')
to_csv(N, f'{DATA}/neurons_modulation.csv', digits=6)
print(N.shape, N.groupby('celltype').size().to_dict())
print('sound sig', ((N.sig_sound_active | N.sig_sound_passive) > 0).sum(), 'photostim sig', (N.sig_photostim == 1).sum())
