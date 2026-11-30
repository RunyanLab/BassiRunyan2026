function rows = stats_fig2()
%STATS_FIG2  Statistics for Figure 2 (Extended Table 2).
rows = []; F = 'Fig. 2'; ct = {'Pyr', 'SOM', 'PV'};
% i, k: |modulation index|, all neurons, Active - Passive per session; each cell type vs 0, Holm over 3
for pk = {'i', 'i_abs_SI_all_neurons_by_session.csv', '|Sound modulation index|, all neurons'; ...
          'k', 'k_abs_PMI_all_neurons_by_session.csv', '|Photostim modulation index|, all neurons'}'
    T = bassi.read_csv(bassi.datafile('fig2', pk{2}));
    R = bassi.group_lme(T.active - T.passive, T.celltype, T.mouse, T.session, ct, 'vs0', true);
    for i = 1:numel(R), R(i).comparison = strrep(strrep(R(i).comparison, ' vs 0', ': Active - Passive'), 'Both', 'Sound & photostim'); end
    rows = bassi.add_family(rows, R, F, pk{1}, pk{3}, '(Active - Passive) ~ 0 + celltype + (1|mouse) + (1|session)', 'table', 2);
end
% o: per-session correlation (post-sound response vs delta stim), values as plotted (untransformed r)
T = bassi.read_csv(bassi.datafile('fig2', 'o_corr_by_session.csv'));
k = isfinite(T.r); T = bassi.subset(T, k);
gc = strcat(T.group, {' '}, T.context);
lv = {'Sound Active', 'Sound Passive', 'Photostim Active', 'Photostim Passive', 'Both Active', 'Both Passive'};
R = bassi.group_lme(T.r, gc, T.mouse, T.session, lv, 'vs0', true);
for i = 1:numel(R), R(i).comparison = strrep(R(i).comparison, 'Both', 'Sound & photostim'); end
rows = bassi.add_family(rows, R, F, 'o', 'Correlation across neurons, post-sound response vs Delta Stim (per-session r)', ...
    'r ~ 0 + group:context + (1|mouse) + (1|session)', 'table', 2);
R = bassi.group_lme(T.r, gc, T.mouse, T.session, lv, 'pairs', ...
    {'Sound Active', 'Photostim Active'; 'Sound Active', 'Both Active'; 'Photostim Active', 'Both Active'; ...
     'Sound Passive', 'Photostim Passive'; 'Sound Passive', 'Both Passive'; 'Photostim Passive', 'Both Passive'});
for i = 1:numel(R)   % 'Sound Active - Photostim Active' -> 'Active: Sound - Photostim'
    t = regexp(R(i).comparison, '^(\w+) (Active|Passive) - (\w+) (Active|Passive)$', 'tokens', 'once');
    R(i).comparison = strrep(sprintf('%s: %s - %s', t{2}, t{1}, t{3}), 'Both', 'Sound & photostim');
end
rows = bassi.add_family(rows, R, F, 'o', 'Correlation across neurons, between groups within context', ...
    'r ~ 0 + group:context + (1|mouse) + (1|session)', 'table', 2);
% Active - Passive per group (sessions with both contexts)
d = []; g = {}; mo = {}; se = {};
for gr = {'Sound', 'Photostim', 'Both'}
    us = unique(T.session(strcmp(T.group, gr{1})));
    for q = 1:numel(us)
        a = T.r(strcmp(T.session, us{q}) & strcmp(T.group, gr{1}) & strcmp(T.context, 'Active'));
        p = T.r(strcmp(T.session, us{q}) & strcmp(T.group, gr{1}) & strcmp(T.context, 'Passive'));
        if ~isempty(a) && ~isempty(p)
            d(end + 1, 1) = a - p; g{end + 1, 1} = gr{1}; %#ok<AGROW>
            mo{end + 1, 1} = T.mouse{find(strcmp(T.session, us{q}), 1)}; se{end + 1, 1} = us{q}; %#ok<AGROW>
        end
    end
end
R = bassi.group_lme(d, g, mo, se, {'Sound', 'Photostim', 'Both'}, 'vs0', true);
for i = 1:numel(R), R(i).comparison = strrep(strrep(R(i).comparison, ' vs 0', ': Active - Passive'), 'Both', 'Sound & photostim'); end
rows = bassi.add_family(rows, R, F, 'o', 'Correlation across neurons, Active - Passive', ...
    '(r Active - r Passive) ~ 0 + group + (1|mouse) + (1|session)', 'table', 2);
end
