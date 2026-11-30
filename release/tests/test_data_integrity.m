function test_data_integrity()
%TEST_DATA_INTEGRITY  data/ has not changed, is internally consistent and matches the counts in the paper.
tcheck('-suite', 'data');
root = bassi.root(); dd = fullfile(root, 'data');

% ---------------- 1. every data file is byte-identical to the frozen manifest
mf = fullfile(root, 'tests', 'baseline', 'data_manifest.csv');
files = list_files(dd);
if exist(mf, 'file')
    M = bassi.read_csv(mf);
    for i = 1:numel(M.file)
        f = fullfile(dd, M.file{i});
        if ~exist(f, 'file'), tcheck(['data unchanged: ' M.file{i}], false, 'file missing'); continue; end
        h = file_sha256(f);
        tcheck(['data unchanged: ' M.file{i}], strcmp(h, M.sha256{i}), 'sha256 %s, manifest %s', h(1:12), M.sha256{i}(1:12));
    end
    extra = setdiff(files, M.file);
    tcheck('data: no files beyond the manifest', isempty(extra), 'not in manifest: %s', strjoin(extra, ', '));
else
    tcheck('data unchanged (manifest)', 'skip', 'tests/baseline/data_manifest.csv not found (run tests/make_baseline)');
end

% ---------------- 2. sessions table
S = bassi.read_csv(bassi.datafile('sessions.csv'));
tcheck('sessions: 25 sessions, datasets 1..25', isequal(S.dataset(:)', 1:25));
tcheck('sessions: unique session IDs', numel(unique(nsess(S.session))) == 25);
tcheck('sessions: 6 mice', numel(unique(S.mouse)) == 6);
tcheck('sessions: mouse = session prefix', all(strcmp(prefix(S.session), S.mouse)));

% ---------------- 3. every table: mouse = session prefix, dataset <-> session as in sessions.csv
smap = containers.Map(nsess(S.session), num2cell(S.dataset));
sep_files = {};
for i = 1:numel(files)
    if isempty(regexp(files{i}, '\.csv$', 'once')), continue; end
    T = bassi.read_csv(fullfile(dd, files{i}));
    if ~isfield(T, 'session') || ~iscell(T.session), continue; end
    if isfield(T, 'mouse')
        bad = ~strcmp(prefix(T.session), T.mouse);
        tcheck(['mouse = session prefix: ' files{i}], ~any(bad), '%d rows differ', sum(bad));
    end
    ns = nsess(T.session); in = isKey(smap, ns);
    if isfield(T, 'group') && iscell(T.group), in = in & ~strcmp(T.group, 'Control'); end   % ED3 control mice: own numbering
    if isfield(T, 'dataset') && any(in) && ~startsWith(files{i}, 'ed7')      % ED7 uses its own mice and numbering
        exp_ds = cellfun(@(s) smap(s), ns(in));
        bad = T.dataset(in) ~= exp_ds;
        tcheck(['dataset matches sessions.csv: ' files{i}], ~any(bad), '%d rows differ', sum(bad));
    end
    % separator used for the same session differs from sessions.csv?
    raw = containers.Map(nsess(S.session), S.session);
    k = find(in);
    if ~isempty(k) && any(~strcmp(T.session(k), cellfun(@(s) raw(s), ns(k), 'uni', 0))), sep_files{end + 1} = files{i}; end %#ok<AGROW>
end
if isempty(sep_files)
    tcheck('session IDs written identically in all files', true);
else
    tcheck('session IDs written identically in all files', 'warn', sprintf(['sessions.csv writes sessions 9-25 with ''\\'', ' ...
        'these files use ''/'': %s (harmless for the statistics, which never join files by session)'], strjoin(sep_files, ', ')));
end

% ---------------- 4. derived columns
for f = {'fig2/i_abs_SI_all_neurons_by_session.csv', 'fig2/k_abs_PMI_all_neurons_by_session.csv', 'fig3/b_prestim_mean_by_session.csv', ...
         'ed2/e_abs_SI_speed_matched_by_session.csv', 'ed2/f_abs_PMI_speed_matched_by_session.csv', 'ed6/d_abs_SI_sig_neurons_by_session.csv', ...
         'ed6/h_abs_PMI_sig_neurons_by_session.csv', 'ed6/j_abs_SI_repeat2_by_session.csv', 'ed6/l_abs_SI_repeat3_by_session.csv', ...
         'ed6/n_post_stim_photostim_neurons_by_session.csv', 'ed7/de_irrelevant_FM_sweep_abs_MI_by_session.csv', 'ed7/g_abs_SI_passive_corridor_by_session.csv'}
    T = bassi.read_csv(fullfile(dd, f{1})); e = abs(T.active - T.passive - T.delta); e = e(isfinite(e));
    tcheck(['delta = active - passive: ' f{1}], max([e; 0]) < 1e-6, 'max error %.2g', max(e));
end
T = bassi.read_csv(bassi.datafile('ed2', 'ij_running_glm_abs_MI_by_session.csv'));
tcheck('ED2 i/j: true_minus_pred = true - pred', max(abs(T.true_abs_mi - T.pred_abs_mi - T.true_minus_pred)) < 1e-6);

% ---------------- 5. value ranges
N = bassi.read_csv(bassi.datafile('neurons_modulation.csv'));
for c = {'SI_active', 'SI_passive', 'PMI_active', 'PMI_passive', 'PMI_spont', 'photostim_MI_spont'}
    v = N.(c{1}); tcheck(['range: |' c{1} '| <= 1'], all(abs(v(isfinite(v))) <= 1));
end
tcheck('range: significance flags are 0/1 (photostim -1 = not tested)', all(ismember(N.sig_sound_active, [0 1])) && ...
    all(ismember(N.sig_sound_passive, [0 1])) && all(ismember(N.sig_photostim, [-1 0 1])));
F = bassi.read_csv(bassi.datafile('fig1', 'f_peak_fractions_by_session.csv'));
tcheck('range: Fig 1f fractions in [0, 1]', all(F.fraction >= 0 & F.fraction <= 1));
tcheck('Fig 1f: fraction x n_neurons is a whole number of neurons', max(abs(F.fraction .* F.n_neurons - round(F.fraction .* F.n_neurons))) < 1e-3);
key = strcat(arrayfun(@num2str, F.dataset, 'uni', 0), '|', F.celltype); [u, ~, j] = unique(key); tot = accumarray(j, F.fraction);
over = u(tot > 1 + 1e-6);
if isempty(over)
    tcheck('Fig 1f: fractions over the 6 epochs sum to <= 1', true);
else
    tcheck('Fig 1f: fractions over the 6 epochs sum to <= 1', 'warn', sprintf(['%d session x cell type sets sum to > 1 (max %.3f): %s. ' ...
        'Cause (Connie''s cdf_peak_times_updated.m): adjacent epoch windows share their edge frame, so a neuron peaking on a ' ...
        'boundary counts twice; other frames fall in no window (net 373 of 7885 neurons uncounted). Pre-existing, not from the release.'], ...
        numel(over), max(tot), strjoin(over', ', ')));
end
A = bassi.read_csv(bassi.datafile('fig1', 'hij_left_neuron_adding_by_session.csv'));
tcheck('range: Fig 1h-j decoding accuracy in [0, 1]', all(A.accuracy >= 0 & A.accuracy <= 1));
H = bassi.read_csv(bassi.datafile('fig3', 'h_performance_trials.csv'));
tcheck('range: Fig 3h correct is 0/1', all(ismember(H.correct, [0 1])));
P = bassi.read_csv(bassi.datafile('fig1', 'b_performance_by_session.csv'));
tcheck('range: Fig 1b % correct in [0, 100]', all(P.pct_correct >= 0 & P.pct_correct <= 100));

% ---------------- 6. counts and summary values printed in the paper / Extended Data Table 1
tcheck('Fig 1e: Pyr 6760, SOM 361, PV 764 neurons', sum(strcmp(N.celltype, 'Pyr')) == 6760 && sum(strcmp(N.celltype, 'SOM')) == 361 && ...
    sum(strcmp(N.celltype, 'PV')) == 764 && numel(N.celltype) == 7885);
Hm = load(bassi.datafile('fig1', 'e_heatmaps_dff.mat'));
tcheck('Fig 1e heatmaps: one row per neuron (6760 / 361 / 764)', size(Hm.Pyr, 1) == 6760 && size(Hm.SOM, 1) == 361 && size(Hm.PV, 1) == 764);
tcheck('Fig 1b: 77.4 +/- 1.4 % correct (n = 25)', numel(P.pct_correct) == 25 && round(10 * mean(P.pct_correct)) == 774 && ...
    round(10 * std(P.pct_correct) / 5) == 14);
D = load(bassi.datafile('fig1', 'g_decoding_timecourse.mat'));
tcheck('Fig 1g: 23 / 23 / 19 decoding sessions', numel(D.sound_category.dataset) == 23 && numel(D.choice.dataset) == 23 && numel(D.outcome.dataset) == 19);
dec19 = setdiff(1:25, [3 8 9 21 22 23]);   % decoding session list (default_data_info.m); used for all of Fig 1h-j
HL = bassi.read_csv(bassi.datafile('fig1', 'hij_left_neuron_adding_by_session.csv'));
HR = bassi.read_csv(bassi.datafile('fig1', 'hij_right_peak_info_neurons.csv'));
ok = true;
for ev = {'sound_category', 'choice', 'outcome'}
    ok = ok && isequal(unique(HL.dataset(strcmp(HL.event, ev{1})))', dec19) && isequal(unique(HR.dataset(strcmp(HR.event, ev{1})))', dec19);
end
tcheck('Fig 1h-j left and right: the same 19 decoding sessions for all three variables', ok);
tcheck('photostim significance for sessions 1-24 only', isequal(unique(N.dataset(N.sig_photostim >= 0))', 1:24) && all(N.sig_photostim(N.dataset == 25) == -1));

% ---------------- 7. files that hold the same quantity agree with each other
for pk = {'i_abs_SI_all_neurons_by_session.csv', 'SI', N.sig_photostim > -2; 'k_abs_PMI_all_neurons_by_session.csv', 'PMI', N.sig_photostim >= 0}'
    T = bassi.read_csv(bassi.datafile('fig2', pk{1})); e = 0;
    for r = 1:numel(T.dataset)
        k = pk{3} & N.dataset == T.dataset(r) & strcmp(N.celltype, T.celltype{r});
        e = max([e, abs(mean(abs(N.([pk{2} '_active'])(k))) - T.active(r)), abs(mean(abs(N.([pk{2} '_passive'])(k))) - T.passive(r))]);
    end
    tcheck(['Fig 2' pk{1}(1) ' session means = mean |' pk{2} '| of neurons_modulation.csv'], e < 1e-6, 'max difference %.2g', e);
end
E3 = bassi.read_csv(bassi.datafile('ed3', 'e_photostim_index_neurons.csv'));
ex = strcmp(E3.group, 'Experimental'); nn = N.sig_photostim >= 0;
tcheck('ED3e experimental MI = neurons_modulation PMI_spont', sum(ex) == sum(nn) && max(abs(E3.MI(ex) - N.PMI_spont(nn))) < 1e-6);
W = bassi.read_csv(bassi.datafile('fig3', 'd_weights_celltypes_neurons.csv'));
E8 = bassi.read_csv(bassi.datafile('ed8', 'neurons_engagement.csv'));
tcheck('ED8 weights = Fig 3d weights (same neurons, same order)', isequal(W.neuron, E8.neuron) && max(abs(W.weight - E8.weight)) < 1e-6);
tcheck('ED8 cell types = Fig 3d cell types', isequal(W.celltype, E8.celltype));
nid = cellfun(@(s) str2double(regexprep(s, '^\d+_', '')), E8.neuron);
k = arrayfun(@(d, i) find(N.dataset == d & N.neuron == i, 1), E8.dataset, nid);
tcheck('ED8 cell types = neurons_modulation cell types', isequal(E8.celltype, N.celltype(k)));
W5 = bassi.read_csv(bassi.datafile('fig3', 'e_weights_5groups_neurons.csv'));
ds = @(x) arrayfun(@num2str, x, 'uni', 0);
[in, loc] = ismember(strcat(ds(W5.dataset), '|', W5.neuron), strcat(ds(E8.dataset), '|', E8.neuron));
g5 = E8.group5(loc); g3 = W5.group;
map = {'Sound SI > 0', 'Sound Pos'; 'Sound SI < 0', 'Sound Neg'; 'Photostim', 'Photostim'; 'S&P', 'S&P'; 'Unmodulated', 'Unmodulated'};
same = false(size(g3)); for q = 1:5, same = same | (strcmp(g3, map{q, 1}) & strcmp(g5, map{q, 2})); end
known = strcmp(g3, 'S&P') & strcmp(g5, 'Photostim');
tcheck('Fig 3e vs ED8 functional groups: only the 10 known S&P / Photostim neurons differ', all(in) && all(same | known) && sum(known) == 10, ...
    '%d neurons differ (%d of the known kind)', sum(~same), sum(known));
P3 = bassi.read_csv(bassi.datafile('fig3', 'fg_projection_trials.csv'));
P9 = bassi.read_csv(bassi.datafile('ed9', 'e_projection_trials_celltype_axes.csv'));
ok = true;
for c = {'Pyr', 'SOM', 'PV'}
    k = strcmp(P9.celltype, c{1});
    ok = ok && sum(k) == numel(P3.projection) && isequal(P9.proj_axis(k), P3.proj_axis) && max(abs(P9.projection(k) - P3.projection)) < 1e-9;
end
tcheck('ED9e sensory projections = Fig 3f/g projections', ok);
end

function f = list_files(d)
f = {}; L = dir(d);
for i = 1:numel(L)
    if L(i).name(1) == '.', continue; end
    if L(i).isdir
        g = list_files(fullfile(d, L(i).name)); f = [f, strcat(L(i).name, '/', g)]; %#ok<AGROW>
    else
        f{end + 1} = L(i).name; %#ok<AGROW>
    end
end
f = sort(f);
end

function s = nsess(s), s = strrep(s, '\', '/'); end
function p = prefix(s), p = regexprep(s, '[/\\].*$', ''); end
