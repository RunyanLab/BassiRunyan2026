function rows = stats_fig3()
%STATS_FIG3  Statistics for Figure 3 (Extended Table 3).
rows = []; F = 'Fig. 3';
% b: pre-stimulus dF/F, Active - Passive per session, 5 functional groups (sound split by SI sign in each context)
T = bassi.read_csv(bassi.datafile('fig3', 'b_prestim_mean_by_session.csv'));
lv = {'Spos_ctx', 'Sneg_ctx', 'P', 'B', 'U'}; nm = {'Sound-modulated, SI > 0', 'Sound-modulated, SI < 0', 'Photostim-modulated', 'Sound & photostim', 'Unmodulated'};
R = bassi.group_lme(T.delta, T.group, T.mouse, T.session, lv, 'vs0', true);
for i = 1:numel(R), R(i).comparison = [nm{strcmp(lv, strrep(R(i).comparison, ' vs 0', ''))} ': Active - Passive']; end
rows = bassi.add_family(rows, R, F, 'b', 'Pre-stimulus mean dF/F', '(Active - Passive) ~ 0 + group + (1|mouse) + (1|session)', 'table', 3);
% d, e: engagement-axis weights (signed), session means
for pk = {'d', 'd_weights_celltypes_neurons.csv', {'Pyr', 'SOM', 'PV'}; 'e', 'e_weights_5groups_neurons.csv', {'Sound SI > 0', 'Sound SI < 0', 'Photostim', 'S&P', 'Unmodulated'}}'
    W = bassi.read_csv(bassi.datafile('fig3', pk{2}));
    [y, g, mo, se] = bassi.session_means(W.weight, W.group, W.mouse, W.session);
    R = [bassi.group_lme(y, g, mo, se, pk{3}, 'vs0', true), bassi.group_lme(y, g, mo, se, pk{3})];
    for i = 1:numel(R)   % the sound-modulated groups are defined by |SI| > 0.1
        R(i).comparison = strrep(strrep(R(i).comparison, 'SI > 0', 'SI > 0.1'), 'SI < 0', 'SI < -0.1');
    end
    rows = bassi.add_family(rows, R, F, pk{1}, 'Engagement-axis weight (signed), session means', ...
        'session-mean weight ~ 0 + group + (1|mouse) + (1|session)', 'table', 3);
end
% f, g: trial-by-trial relationship between engagement and sensory projections (held-out trials, both contexts)
P = bassi.read_csv(bassi.datafile('fig3', 'fg_projection_trials.csv'));
for pk = {'f', 'Sound'; 'g', 'Stim'}'
    k = strcmp(P.proj_axis, pk{2}); sess = P.session(k);
    r = bassi.trial_lme(P.projection(k), P.engagement(k), P.mouse(k), sess);
    R = struct('comparison', 'Slope (Active + Passive trials, as plotted)', 'estimate', r.estimate, 'se', r.se, 'df', r.df, 't', r.t, 'p', r.p, ...
        'n', sum(k), 'sessions', numel(bassi.ustable(sess)), 'mice', numel(bassi.ustable(P.mouse(k))), 'perm_p', NaN, 'perm_n', 0);
    rows = bassi.add_family(rows, R, F, pk{1}, [pk{2} ' projection vs engagement projection (trials)'], ...
        'projection ~ engagement + (1|mouse) + (1|session) + (0+engagement|mouse) + (0+engagement|session)', 'table', 3);
    r = bassi.trial_lme(P.projection(k), P.engagement(k), P.mouse(k), sess, double(strcmp(P.context(k), 'Active')));
    R.comparison = 'Slope within context (context as covariate)'; R.estimate = r.estimate; R.se = r.se; R.df = r.df; R.t = r.t; R.p = r.p;
    rows = bassi.add_family(rows, R, F, pk{1}, [pk{2} ' projection vs engagement projection (trials)'], ...
        'projection ~ engagement + context + random intercepts and slopes (mouse, session)', 'table', 3, 'note', 'sensitivity');
end
% f, g (sensitivity): one correlation per session (mean over the 4 cross-validation splits), Fisher z
for pk = {'f', 'Sound'; 'g', 'Stim'}'
    k = strcmp(P.proj_axis, pk{2});
    [z, mo, se] = session_corr(P.engagement(k), P.projection(k), P.session(k), P.mouse(k), P.split(k));
    R = bassi.group_lme(z, repmat({'r'}, numel(z), 1), mo, se, {'r'}, 'vs0', true);
    R.comparison = 'Mean session r vs 0 (Fisher z)';
    rows = bassi.add_family(rows, R, F, pk{1}, [pk{2} ' projection vs engagement: per-session correlation'], ...
        'z(r_session) ~ 1 + (1|mouse)', 'table', 3, 'note', 'sensitivity');
end
% h: performance vs engagement (active trials), linear probability model
H = bassi.read_csv(bassi.datafile('fig3', 'h_performance_trials.csv'));
r = bassi.trial_lme(H.correct, H.engagement, H.mouse, H.session);
R = struct('comparison', 'Slope (delta fraction correct per unit engagement)', 'estimate', r.estimate, 'se', r.se, 'df', r.df, 't', r.t, 'p', r.p, ...
    'n', numel(H.correct), 'sessions', numel(bassi.ustable(H.session)), 'mice', numel(bassi.ustable(H.mouse)), 'perm_p', NaN, 'perm_n', 0);
rows = bassi.add_family(rows, R, F, 'h', 'Fraction correct vs engagement projection (active trials)', ...
    'correct ~ engagement + (1|mouse) + (1|session) + (0+engagement|mouse) + (0+engagement|session)', 'table', 3);
[z, mo, se] = session_corr(H.engagement, H.correct, H.session, H.mouse, ones(size(H.correct)));
R = bassi.group_lme(z, repmat({'r'}, numel(z), 1), mo, se, {'r'}, 'vs0', true);
R.comparison = 'Mean session r vs 0 (Fisher z)';
rows = bassi.add_family(rows, R, F, 'h', 'Fraction correct vs engagement: per-session correlation', ...
    'z(r_session) ~ 1 + (1|mouse)', 'table', 3, 'note', 'sensitivity');
end

function [z, mo, se] = session_corr(x, y, session, mouse, split)
% Per-session Fisher z of the Pearson correlation (z averaged over cross-validation splits).
[se, j] = bassi.ustable(session); z = nan(numel(se), 1); mo = cell(numel(se), 1);
for s = 1:numel(se)
    k = j == s; sp = unique(split(k)); r = nan(numel(sp), 1);
    for q = 1:numel(sp)
        kk = k & split == sp(q); c = corrcoef(x(kk), y(kk)); r(q) = c(1, 2);
    end
    z(s) = mean(atanh(r)); mo{s} = mouse{find(k, 1)};
end
end
