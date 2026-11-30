function rows = stats_ed()
%STATS_ED  Statistics for the Extended Data figures (rows of Extended Tables 2 and 3).
rows = []; ct = {'Pyr', 'SOM', 'PV'};
% ---------------- ED Fig 2: running
T = bassi.read_csv(bassi.datafile('ed2', 'd_speed_pm2s_by_session.csv'));
R = [];
for ax = {'pitch', 'roll', 'total'}
    r = one_group(paired(T, ax{1}, 'Active', 'Passive'));
    nm = struct('pitch', 'Pitch', 'roll', 'Roll', 'total', 'Total speed'); r.comparison = [nm.(ax{1}) ': Active - Passive']; R = [R r]; %#ok<AGROW>
end
rows = bassi.add_family(rows, R, 'ED Fig. 2', 'd', 'Running speed, mean over +/-2 s around sound onset (cm/s)', '(Active - Passive) ~ 1 + (1|mouse)', 'table', 2);
for pk = {'e', 'e_abs_SI_speed_matched_by_session.csv', '|Sound modulation index|, speed-matched trials'; ...
          'f', 'f_abs_PMI_speed_matched_by_session.csv', '|Photostim modulation index|, speed-matched trials'}'
    rows = ctx_family(rows, bassi.read_csv(bassi.datafile('ed2', pk{2})), ct, 'ED Fig. 2', pk{1}, pk{3});
end
T = bassi.read_csv(bassi.datafile('ed2', 'g_speed_acceleration_onset_by_session.csv'));
r = one_group(paired(T, 'acc', 'Active', 'Passive')); r.comparison = 'Acceleration: Active - Passive';
rows = bassi.add_family(rows, r, 'ED Fig. 2', 'g', '|Acceleration| at stimulus onset (cm/s^2)', '(Active - Passive) ~ 1 + (1|mouse)', 'table', 2);
T = bassi.read_csv(bassi.datafile('ed2', 'ij_running_glm_abs_MI_by_session.csv'));
for pk = {'i', 'Sound'; 'j', 'Photostim'}'
    k = strcmp(T.index_type, pk{2});
    R = bassi.group_lme(T.true_minus_pred(k), T.context(k), T.mouse(k), T.session(k), {'Active', 'Passive'}, 'vs0', true);
    for i = 1:numel(R), R(i).comparison = strrep(R(i).comparison, ' vs 0', ': True - Running-only prediction'); end
    rows = bassi.add_family(rows, R, 'ED Fig. 2', pk{1}, ['|' pk{2} ' modulation index|: true activity - running-only GLM prediction'], ...
        '(true - predicted |MI|) ~ 0 + context + (1|mouse) + (1|session)', 'table', 2);
end
% ---------------- ED Fig 3: control mice (session-mean |photostim index|, spontaneous context)
T = bassi.read_csv(bassi.datafile('ed3', 'e_photostim_index_neurons.csv'));
[y, g, mo, se] = bassi.session_means(abs(T.MI), T.group, T.mouse, strcat(T.group, ':', T.session));
R = bassi.group_lme(y, g, mo, se, {'Experimental', 'Control'}, 'session_re', false);
R.perm_p = perm_unpaired(y(strcmp(g, 'Experimental')), y(strcmp(g, 'Control')), 1e5);
rows = bassi.add_family(rows, R, 'ED Fig. 3', 'e', '|Photostim index|, spontaneous context, session means', ...
    'session-mean |MI| ~ 0 + group + (1|mouse)', 'table', 2, 'note', 'Permutation: unpaired, 100,000 random label permutations.');
% ---------------- ED Fig 4: decoding of sound category, Active vs Passive (all neurons)
T = bassi.read_csv(bassi.datafile('ed4', 'e_decoding_active_passive_by_session.csv'));
R = bassi.group_lme(T.accuracy - T.shuffled, T.context, T.mouse, T.session, {'Active', 'Passive'}, 'vs0', true);
for i = 1:2, R(i).comparison = strrep(R(i).comparison, 'vs 0', 'vs shuffled labels'); end
R(3) = bassi.group_lme(T.accuracy, T.context, T.mouse, T.session, {'Active', 'Passive'});
rows = bassi.add_family(rows, R, 'ED Fig. 4', 'e', 'Sound-category decoding accuracy (%), all neurons', ...
    '(accuracy - shuffled) ~ 0 + context + RE (vs chance); accuracy ~ 0 + context + RE (Active - Passive)', 'table', 2);
% ---------------- ED Fig 5: behaviour on photostim vs no-photostim trials
T = bassi.read_csv(bassi.datafile('ed5', 'k_behaviour_by_session.csv'));
R = [];
for pk = {'correct', '% correct', 100; 'left', '% left choices', 100; 'turn', 'Time to turn onset (s)', 1}'
    r = one_group(struct('d', pk{3} * (T.([pk{1} '_stim']) - T.([pk{1} '_nostim'])), 'mouse', {T.mouse}, 'session', {T.session}));
    r.comparison = [pk{2} ': Stim - No stim']; R = [R r]; %#ok<AGROW>
end
rows = bassi.add_family(rows, R, 'ED Fig. 5', 'k', 'Behaviour, photostim vs no-stim trials', '(Stim - No stim) ~ 1 + (1|mouse)', 'table', 2);
% ---------------- ED Fig 6: modulation-index details
rows = ctx_family(rows, bassi.read_csv(bassi.datafile('ed6', 'd_abs_SI_sig_neurons_by_session.csv')), ct, 'ED Fig. 6', 'd', '|Sound modulation index|, significantly sound-modulated neurons');
rows = ctx_family(rows, bassi.read_csv(bassi.datafile('ed6', 'h_abs_PMI_sig_neurons_by_session.csv')), ct, 'ED Fig. 6', 'h', '|Photostim modulation index|, significantly photostim-modulated neurons');
rows = ctx_family(rows, bassi.read_csv(bassi.datafile('ed6', 'j_abs_SI_repeat2_by_session.csv')), ct, 'ED Fig. 6', 'j', '|Sound modulation index|, 2nd sound repeat');
rows = ctx_family(rows, bassi.read_csv(bassi.datafile('ed6', 'l_abs_SI_repeat3_by_session.csv')), ct, 'ED Fig. 6', 'l', '|Sound modulation index|, 3rd sound repeat');
T = bassi.read_csv(bassi.datafile('ed6', 'n_post_stim_photostim_neurons_by_session.csv'));
r = one_group(struct('d', T.active - T.passive, 'mouse', {T.mouse}, 'session', {T.session})); r.comparison = 'Photostim-modulated: Active - Passive';
rows = bassi.add_family(rows, r, 'ED Fig. 6', 'n', 'Post-stimulus dF/F, sound + photostim trials, photostim-modulated neurons', '(Active - Passive) ~ 1 + (1|mouse)', 'table', 2);
% ---------------- ED Fig 7: irrelevant sounds (FM sweeps) and passive corridor
T = bassi.read_csv(bassi.datafile('ed7', 'de_irrelevant_FM_sweep_abs_MI_by_session.csv'));
for pk = {'d', 'significant_neurons_Pyr', '|Irrelevant-sound MI|, FM sweep, significant neurons (Pyr)'; ...
          'e (middle)', 'all_neurons_Pyr', '|Irrelevant-sound MI|, FM sweep, all neurons (Pyr)'}'
    k = strcmp(T.version, pk{2});
    r = one_group(struct('d', T.delta(k), 'mouse', {T.mouse(k)}, 'session', {T.session(k)})); r.comparison = 'Pyr: Active - Passive';
    rows = bassi.add_family(rows, r, 'ED Fig. 7', pk{1}, pk{3}, '(Active - Passive) ~ 1 + (1|mouse)', 'table', 2);
end
k = strcmp(T.version, 'labelled_sessions_3celltypes');
rows = ctx_family(rows, bassi.subset(T, k), ct, 'ED Fig. 7', 'e (right)', '|Irrelevant-sound MI|, FM sweep, labelled sessions (Pyr, SOM, PV)');
T = bassi.read_csv(bassi.datafile('ed7', 'g_abs_SI_passive_corridor_by_session.csv'));
r = one_group(struct('d', T.active - T.passive, 'mouse', {T.mouse}, 'session', {T.session})); r.comparison = 'Pyr: Active - Passive corridor';
rows = bassi.add_family(rows, r, 'ED Fig. 7', 'g', '|Sound modulation index|, Active vs Passive corridor', '(Active - Passive corridor) ~ 1 + (1|mouse)', 'table', 2);
% ---------------- ED Fig 8: engagement index (one row per neuron)
N = bassi.read_csv(bassi.datafile('ed8', 'neurons_engagement.csv'));
sig = strcmp(N.sig_engaged, 'True'); G5 = {'Sound Pos', 'Sound Neg', 'Photostim', 'S&P', 'Unmodulated'};
[y, g, mo, se] = bassi.session_means(abs(N.EI(sig)), N.celltype(sig), N.mouse(sig), N.session(sig));
rows = bassi.add_family(rows, bassi.group_lme(y, g, mo, se, ct), 'ED Fig. 8', 'd', '|Engagement index|, significantly engaged neurons, session means', ...
    'session-mean |EI| ~ 0 + celltype + (1|mouse) + (1|session)', 'table', 3);
pos = double(sig & N.EI > 0); neg = double(sig & N.EI < 0);
[fp, g, mo, se] = bassi.session_means(pos, N.celltype, N.mouse, N.session); fn = bassi.session_means(neg, N.celltype, N.mouse, N.session);
R = bassi.group_lme(fp - fn, g, mo, se, ct, 'vs0', true);
rows = bassi.add_family(rows, R, 'ED Fig. 8', 'g', 'Fraction of neurons positively - negatively engaged, within cell type', '(frac pos - frac neg) ~ 0 + celltype + RE', 'table', 3);
rows = bassi.add_family(rows, bassi.group_lme(fp, g, mo, se, ct), 'ED Fig. 8', 'g', 'Fraction of neurons positively engaged, between cell types', 'frac pos ~ 0 + celltype + RE', 'table', 3);
rows = bassi.add_family(rows, bassi.group_lme(fn, g, mo, se, ct), 'ED Fig. 8', 'g', 'Fraction of neurons negatively engaged, between cell types', 'frac neg ~ 0 + celltype + RE', 'table', 3);
[y, g, mo, se] = bassi.session_means(abs(N.EI(sig)), N.group5(sig), N.mouse(sig), N.session(sig));
rows = bassi.add_family(rows, bassi.group_lme(y, g, mo, se, G5), 'ED Fig. 8', 'h', '|Engagement index|, significantly engaged neurons, session means (5 groups)', ...
    'session-mean |EI| ~ 0 + group + (1|mouse) + (1|session)', 'table', 3);
[y, g, mo, se] = bassi.session_means(N.EI(sig), N.group5(sig), N.mouse(sig), N.session(sig));
rows = bassi.add_family(rows, bassi.group_lme(y, g, mo, se, G5), 'ED Fig. 8', 'j', 'Engagement index (signed), significantly engaged neurons, session means (5 groups)', ...
    'session-mean EI ~ 0 + group + (1|mouse) + (1|session)', 'table', 3);
[fp, g, mo, se] = bassi.session_means(pos, N.group5, N.mouse, N.session); fn = bassi.session_means(neg, N.group5, N.mouse, N.session);
R = bassi.group_lme(fp - fn, g, mo, se, G5, 'vs0', true);
rows = bassi.add_family(rows, R, 'ED Fig. 8', 'k', 'Fraction of neurons positively - negatively engaged, within functional group', '(frac pos - frac neg) ~ 0 + group + RE', 'table', 3);
% ---------------- ED Fig 9
T = bassi.read_csv(bassi.datafile('ed9', 'c_engagement_projection_by_session.csv'));
r = one_group(paired(T, 'engagement', 'Active', 'Passive')); r.comparison = 'Active - Passive';
rows = bassi.add_family(rows, r, 'ED Fig. 9', 'c', 'Pre-stimulus engagement projection', '(Active - Passive) ~ 1 + (1|mouse)', 'table', 3);
T = bassi.read_csv(bassi.datafile('ed9', 'e_projection_trials_celltype_axes.csv'));
R = [];
for ax = {'Sound', 'Stim'}
    for c = 1:3
        k = strcmp(T.proj_axis, ax{1}) & strcmp(T.celltype, ct{c});
        q = bassi.trial_lme(T.projection(k), T.engagement(k), T.mouse(k), T.session(k));
        R = [R struct('comparison', sprintf('%s projection vs %s engagement axis', strrep(ax{1}, 'Stim', 'Photostim'), ct{c}), ...
            'estimate', q.estimate, 'se', q.se, 'df', q.df, 't', q.t, 'p', q.p, 'n', sum(k), 'sessions', numel(bassi.ustable(T.session(k))), ...
            'mice', numel(bassi.ustable(T.mouse(k))), 'perm_p', NaN, 'perm_n', 0)]; %#ok<AGROW>
    end
end
rows = bassi.add_family(rows, R, 'ED Fig. 9', 'e', 'Slope of sensory projection on cell-type engagement projection (trials)', ...
    'projection ~ engagement + (1|mouse) + (1|session) + (0+engagement|mouse) + (0+engagement|session)', 'table', 3);
end

% ---------------------------------------------------------------- helpers
function D = paired(T, col, a, b)
% per-session difference a - b of column col (rows identified by T.context)
us = bassi.ustable(T.session); D = struct('d', nan(numel(us), 1), 'mouse', {cell(numel(us), 1)}, 'session', {us});
for i = 1:numel(us)
    k = strcmp(T.session, us{i});
    D.d(i) = T.(col)(k & strcmp(T.context, a)) - T.(col)(k & strcmp(T.context, b));
    D.mouse{i} = T.mouse{find(k, 1)};
end
end

function r = one_group(D)
r = bassi.group_lme(D.d, repmat({'all'}, numel(D.d), 1), D.mouse, D.session, {'all'}, 'vs0', true, 'session_re', false);
end

function rows = ctx_family(rows, T, ct, F, panel, measure)
% (Active - Passive) per session ~ 0 + celltype + (1|mouse) + (1|session); each cell type vs 0, Holm over 3
R = bassi.group_lme(T.active - T.passive, T.celltype, T.mouse, T.session, ct, 'vs0', true);
for i = 1:numel(R), R(i).comparison = strrep(R(i).comparison, ' vs 0', ': Active - Passive'); end
rows = bassi.add_family(rows, R, F, panel, measure, '(Active - Passive) ~ 0 + celltype + (1|mouse) + (1|session)', 'table', 2);
end

function p = perm_unpaired(a, b, nperm)
% two-sided permutation test of the difference in means (random label permutations, fixed seed)
x = [a(:); b(:)]; na = numel(a); obs = abs(mean(a) - mean(b)) - 1e-12;
try, s = RandStream('mt19937ar', 'Seed', 1); rp = @(n) randperm(s, n); catch, rand('seed', 1); rp = @(n) randperm(n); end %#ok<RAND>
cnt = 0;
for i = 1:nperm
    q = x(rp(numel(x)));
    cnt = cnt + (abs(mean(q(1:na)) - mean(q(na + 1:end))) >= obs);
end
p = (cnt + 1) / (nperm + 1);
end
