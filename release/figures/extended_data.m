function extended_data(which)
%EXTENDED_DATA  Data panels of Extended Data Figs 2-9 (one figure per ED figure).
%   extended_data()        all of them
%   extended_data([2 8])   ED Figs 2 and 8 only
%   Only panels that are plotted from data in data/ are drawn (see README, "Panels").
%   Panel letters follow the paper; panels from raw imaging data, example neurons and schematics are
%   not included. Stars: Holm-corrected LME p (Extended Data tables), the same values as in the tables.
if nargin < 1, which = 2:9; end
C = bassi.colors(); st = bassi.get_stats('ed');
for w = which(:)'
    feval(sprintf('ed%d', w), C, st);
end
end

% =====================================================================================================
function ed2(C, st)
F = 'ED Fig. 2'; fig = bassi.new_figure('Extended Data Fig. 2', 18, 8.5); ct = {'Pyr', 'SOM', 'PV'};
T = bassi.read_csv(bassi.datafile('ed2', 'd_speed_pm2s_by_session.csv'));
ax = bassi.panel(fig, [1.3 5.0 3.4 2.8], 'd', 'Pitch | Roll | Total, +/-2 s');
lab = {'pitch', 'Pitch'; 'roll', 'Roll'; 'total', 'Total speed'};
for q = 1:3
    [a, p] = by_context(T, lab{q, 1}, 'Active', 'Passive');
    bassi.connected(ax, 2 * q - 1 + [0 1], a, p, C.Active, C.Passive);
    star(ax, st, F, 'd', [lab{q, 2} ': Active - Passive'], 2 * q - 1, 2 * q, max([a; p]));
end
xt(ax, repmat({'Act', 'Pas'}, 1, 3)); ylabel(ax, 'Speed (cm/s)');
pair_ct(fig, [6.3 5.0 3.4 2.8], 'e', 'Speed-matched |SI|', bassi.read_csv(bassi.datafile('ed2', 'e_abs_SI_speed_matched_by_session.csv')), C, st, F, '|Sound index|');
pair_ct(fig, [11.3 5.0 3.4 2.8], 'f', 'Speed-matched |PMI|', bassi.read_csv(bassi.datafile('ed2', 'f_abs_PMI_speed_matched_by_session.csv')), C, st, F, '|Photostim index|');
T = bassi.read_csv(bassi.datafile('ed2', 'g_speed_acceleration_onset_by_session.csv'));
ax = bassi.panel(fig, [16.0 5.0 1.5 2.8], 'g', 'Acceleration');
[a, p] = by_context(T, 'acc', 'Active', 'Passive');
bassi.connected(ax, [1 2], a, p, C.Active, C.Passive);
star(ax, st, F, 'g', 'Acceleration: Active - Passive', 1, 2, max([a; p])); xt(ax, {'Act', 'Pas'}); ylabel(ax, 'cm/s^2');
T = bassi.read_csv(bassi.datafile('ed2', 'ij_running_glm_abs_MI_by_session.csv'));
for pk = {'i', 'Sound', [1.3 0.9]; 'j', 'Photostim', [6.3 0.9]}'
    ax = bassi.panel(fig, [pk{3} 3.4 2.8], pk{1}, ['|' pk{2} ' MI|: data vs running-only GLM']);
    for c = 1:2
        cx = {'Active', 'Passive'}; k = strcmp(T.index_type, pk{2}) & strcmp(T.context, cx{c});
        bassi.connected(ax, 2 * c - 1 + [0 1], T.true_abs_mi(k), T.pred_abs_mi(k), C.(cx{c}), [0.7 0.7 0.7]);
        star(ax, st, F, pk{1}, [cx{c} ': True - Running-only prediction'], 2 * c - 1, 2 * c, max(T.true_abs_mi(k)));
    end
    xt(ax, {'Act', 'GLM', 'Pas', 'GLM'}); ylabel(ax, '|Modulation index|');
end
bassi.save_figure(fig, 'ExtendedDataFig2'); close(fig);
end

% =====================================================================================================
function ed3(C, st)
F = 'ED Fig. 3'; fig = bassi.new_figure('Extended Data Fig. 3', 8, 5.5);
T = bassi.read_csv(bassi.datafile('ed3', 'e_photostim_index_neurons.csv'));
[y, g] = bassi.session_means(abs(T.MI), T.group, T.mouse, strcat(T.group, ':', T.session));
ax = bassi.panel(fig, [2.2 1.2 3.2 3.2], 'e', '|Photostim index|, spontaneous');
lv = {'Experimental', 'Control'}; col = {C.stim, C.ctrl};
for q = 1:2
    v = y(strcmp(g, lv{q}));
    plot(ax, q + 0.12 * (rand(size(v)) - 0.5), v, 'o', 'Color', 0.4 * col{q} + 0.6, 'MarkerSize', 2.5);
    [m, s] = bassi.mean_sem(v); bassi.errline(ax, q + 0.25, m, s, col{q}, 'line', 'none', 'marker', 'o', 'cap', 0.08);
end
star(ax, st, F, 'e', 'Experimental - Control', 1, 2, max(y));
xt(ax, {'Exp.', 'Control'}); ylabel(ax, 'Session mean |PMI|'); set(ax, 'XLim', [0.4 2.6]);
bassi.save_figure(fig, 'ExtendedDataFig3'); close(fig);
end

% =====================================================================================================
function ed4(C, st)
F = 'ED Fig. 4'; fig = bassi.new_figure('Extended Data Fig. 4', 8, 5.5);
T = bassi.read_csv(bassi.datafile('ed4', 'e_decoding_active_passive_by_session.csv'));
ax = bassi.panel(fig, [2.2 1.2 3.2 3.2], 'e', 'Sound-category decoding');
[a, p] = by_context(T, 'accuracy', 'Active', 'Passive'); [sa, sp] = by_context(T, 'shuffled', 'Active', 'Passive');
bassi.connected(ax, [1 2], a, p, C.Active, C.Passive);
bassi.errline(ax, [0.85 2.15], [mean(sa) mean(sp)], [0 0], [0.6 0.6 0.6], 'line', '--', 'marker', 'none');
lA = bassi.star_label(st, 'e', 'Active vs shuffled labels'); lP = bassi.star_label(st, 'e', 'Passive vs shuffled labels');
text(ax, 0.85, max(a) + 1, lA, 'HorizontalAlignment', 'center', 'FontSize', 7);
text(ax, 2.15, max(p) + 1, lP, 'HorizontalAlignment', 'center', 'FontSize', 7);
star(ax, st, F, 'e', 'Active - Passive', 1, 2, max([a; p]) + 3);
xt(ax, {'Active', 'Passive'}); ylabel(ax, 'Decoding accuracy (%)'); set(ax, 'XLim', [0.4 2.6]);
bassi.save_figure(fig, 'ExtendedDataFig4'); close(fig);
end

% =====================================================================================================
function ed5(C, st) %#ok<INUSL>
F = 'ED Fig. 5'; fig = bassi.new_figure('Extended Data Fig. 5', 18, 5);
T = bassi.read_csv(bassi.datafile('ed5', 'k_behaviour_by_session.csv'));
pk = {'correct', '% correct', 100; 'left', '% left choices', 100; 'turn', 'Time to turn onset (s)', 1};
for q = 1:3
    ax = bassi.panel(fig, [1.4 + 4.0 * (q - 1) 1.2 2.4 3.0], ifelse(q == 1, 'k', ''), pk{q, 2});
    a = pk{q, 3} * T.([pk{q, 1} '_nostim']); b = pk{q, 3} * T.([pk{q, 1} '_stim']);
    bassi.connected(ax, [1 2], a, b, [0.3 0.3 0.3], C.stim);
    star(ax, st, F, 'k', [pk{q, 2} ': Stim - No stim'], 1, 2, max([a; b]));
    xt(ax, {'No stim', 'Stim'}); set(ax, 'XLim', [0.4 2.6]);
end
bassi.save_figure(fig, 'ExtendedDataFig5'); close(fig);
end

% =====================================================================================================
function ed6(C, st)
F = 'ED Fig. 6'; fig = bassi.new_figure('Extended Data Fig. 6', 18, 5);
pk = {'d', 'd_abs_SI_sig_neurons_by_session.csv', '|SI|, sig. sound neurons', '|Sound index|'; ...
      'h', 'h_abs_PMI_sig_neurons_by_session.csv', '|PMI|, sig. photostim neurons', '|Photostim index|'; ...
      'j', 'j_abs_SI_repeat2_by_session.csv', '|SI|, 2nd sound repeat', '|Sound index|'; ...
      'l', 'l_abs_SI_repeat3_by_session.csv', '|SI|, 3rd sound repeat', '|Sound index|'};
for q = 1:4
    pair_ct(fig, [1.3 + 3.7 * (q - 1) 1.2 2.9 3.0], pk{q, 1}, pk{q, 3}, bassi.read_csv(bassi.datafile('ed6', pk{q, 2})), C, st, F, pk{q, 4});
end
T = bassi.read_csv(bassi.datafile('ed6', 'n_post_stim_photostim_neurons_by_session.csv'));
ax = bassi.panel(fig, [16.1 1.2 1.3 3.0], 'n', 'Post-stim.');
bassi.connected(ax, [1 2], T.active, T.passive, C.Active, C.Passive);
star(ax, st, F, 'n', 'Photostim-modulated: Active - Passive', 1, 2, max([T.active; T.passive]));
xt(ax, {'Act', 'Pas'}); ylabel(ax, '\DeltaF/F'); set(ax, 'XLim', [0.4 2.6]);
bassi.save_figure(fig, 'ExtendedDataFig6'); close(fig);
end

% =====================================================================================================
function ed7(C, st)
F = 'ED Fig. 7'; fig = bassi.new_figure('Extended Data Fig. 7', 18, 5);
T = bassi.read_csv(bassi.datafile('ed7', 'de_irrelevant_FM_sweep_abs_MI_by_session.csv'));
pk = {'d', 'significant_neurons_Pyr', 'FM sweep, sig. neurons'; 'e (middle)', 'all_neurons_Pyr', 'FM sweep, all neurons'};
for q = 1:2
    k = strcmp(T.version, pk{q, 2});
    ax = bassi.panel(fig, [1.4 + 3.2 * (q - 1) 1.2 1.6 3.0], pk{q, 1}(1), pk{q, 3});
    bassi.connected(ax, [1 2], T.active(k), T.passive(k), C.Pyr_ctx(1, :), C.Pyr_ctx(2, :));
    star(ax, st, F, pk{q, 1}, 'Pyr: Active - Passive', 1, 2, max([T.active(k); T.passive(k)]));
    xt(ax, {'Act', 'Pas'}); set(ax, 'XLim', [0.4 2.6]); if q == 1, ylabel(ax, '|Irrelevant-sound MI|'); end
end
pair_ct(fig, [8.2 1.2 3.4 3.0], '', 'FM sweep, labelled sessions', bassi.subset(T, strcmp(T.version, 'labelled_sessions_3celltypes')), C, st, F, '', 'e (right)');
T = bassi.read_csv(bassi.datafile('ed7', 'g_abs_SI_passive_corridor_by_session.csv'));
ax = bassi.panel(fig, [14.0 1.2 1.6 3.0], 'g', 'Passive corridor');
bassi.connected(ax, [1 2], T.active, T.passive, C.Pyr_ctx(1, :), C.Pyr_ctx(2, :));
star(ax, st, F, 'g', 'Pyr: Active - Passive corridor', 1, 2, max([T.active; T.passive]));
xt(ax, {'Act', 'Pas cor'}); ylabel(ax, '|Sound index|'); set(ax, 'XLim', [0.4 2.6]);
bassi.save_figure(fig, 'ExtendedDataFig7'); close(fig);
end

% =====================================================================================================
function ed8(C, st)
F = 'ED Fig. 8'; fig = bassi.new_figure('Extended Data Fig. 8', 18, 9);
N = bassi.read_csv(bassi.datafile('ed8', 'neurons_engagement.csv'));
sig = strcmp(N.sig_engaged, 'True'); pos = double(sig & N.EI > 0); neg = double(sig & N.EI < 0);
ct = {'Pyr', 'SOM', 'PV'}; ccol = {C.Pyr, C.SOM, C.PV};
G5 = {'Sound Pos', 'Sound Neg', 'Photostim', 'S&P', 'Unmodulated'}; gcol = {C.Sound, C.SoundNeg, C.Photostim, C.SP, C.Unmod};
% d: |EI| of significantly engaged neurons by cell type
[y, g] = bassi.session_means(abs(N.EI(sig)), N.celltype(sig), N.mouse(sig), N.session(sig));
ax = bassi.panel(fig, [1.3 5.2 2.6 2.9], 'd', '|EI|, sig. engaged');
dots(ax, y, g, ct, ccol); pairs(ax, st, F, 'd', ct, y, ''); xt(ax, ct); ylabel(ax, 'Session mean |EI|');
% g: fraction positively / negatively engaged by cell type
[fp, g] = bassi.session_means(pos, N.celltype, N.mouse, N.session); fn = bassi.session_means(neg, N.celltype, N.mouse, N.session);
ax = bassi.panel(fig, [5.4 5.2 4.0 2.9], 'g', 'Fraction engaged (+ / -)');
posneg(ax, fp, fn, g, ct, ccol, st, F, 'g');
% h, j: |EI| and signed EI by functional group (significantly engaged neurons)
for pk = {'h', @abs, '|EI|', [11.0 5.2 2.8 2.9]; 'j', @(x) x, 'Signed EI', [15.0 5.2 2.8 2.9]}'
    [y, g] = bassi.session_means(pk{2}(N.EI(sig)), N.group5(sig), N.mouse(sig), N.session(sig));
    ax = bassi.panel(fig, pk{4}, pk{1}, [pk{3} ', sig. engaged']);
    dots(ax, y, g, G5, gcol); pairs(ax, st, F, pk{1}, G5, y, '');
    if pk{1} == 'j', plot(ax, [0.5 5.5], [0 0], '--', 'Color', [0.6 0.6 0.6]); end
    xt(ax, {'S+', 'S-', 'P', 'S&P', 'U'}); ylabel(ax, pk{3});
end
% k: fraction positively / negatively engaged by functional group
[fp, g] = bassi.session_means(pos, N.group5, N.mouse, N.session); fn = bassi.session_means(neg, N.group5, N.mouse, N.session);
ax = bassi.panel(fig, [1.3 1.0 7.0 2.9], 'k', 'Fraction engaged (+ / -), functional groups');
posneg(ax, fp, fn, g, G5, gcol, st, F, 'k');
bassi.save_figure(fig, 'ExtendedDataFig8'); close(fig);
end

% =====================================================================================================
function ed9(C, st)
F = 'ED Fig. 9'; fig = bassi.new_figure('Extended Data Fig. 9', 18, 9);
T = bassi.read_csv(bassi.datafile('ed9', 'c_engagement_projection_by_session.csv'));
ax = bassi.panel(fig, [1.3 5.2 1.6 2.9], 'c', 'Engagement projection');
[a, p] = by_context(T, 'engagement', 'Active', 'Passive');
bassi.connected(ax, [1 2], a, p, C.Active, C.Passive);
star(ax, st, F, 'c', 'Active - Passive', 1, 2, max([a; p])); xt(ax, {'Act', 'Pas'}); ylabel(ax, 'Pre-stimulus projection'); set(ax, 'XLim', [0.4 2.6]);
T = bassi.read_csv(bassi.datafile('ed9', 'e_projection_trials_celltype_axes.csv'));
ct = {'Pyr', 'SOM', 'PV'};
for a = 1:2
    axn = {'Sound', 'Stim'}; axl = {'Sound', 'Photostim'};
    for c = 1:3
        ax = bassi.panel(fig, [4.6 + 4.4 * (c - 1) 5.6 - 4.4 * (a - 1) 3.0 2.6], ifelse(a == 1 && c == 1, 'e', ''), sprintf('%s engagement axis', ct{c}));
        k = strcmp(T.proj_axis, axn{a}) & strcmp(T.celltype, ct{c});
        for cx = {'Passive', 'Active'}
            kk = k & strcmp(T.context, cx{1});
            plot(ax, T.engagement(kk), T.projection(kk), '.', 'Color', 0.35 * C.(cx{1}) + 0.65 - 0.2 * strcmp(cx{1}, 'Passive'), 'MarkerSize', 2);
        end
        r = bassi.find_row(st, 'e', sprintf('%s projection vs %s engagement axis', axl{a}, ct{c}));
        xl = prctile_(T.engagement(k), [1 99]);
        yc = mean(T.projection(k)) + r.estimate * (xl - mean(T.engagement(k)));
        plot(ax, xl, yc, '-', 'Color', C.(ct{c}), 'LineWidth', 1.2);
        text(ax, 0.05, 0.95, sprintf('slope %.2f, p = %.2g', r.estimate, r.p_holm), 'Units', 'normalized', 'FontSize', 5, 'VerticalAlignment', 'top');
        set(ax, 'XLim', xl); ylim(ax, prctile_(T.projection(k), [1 99]));
        if c == 1, ylabel(ax, [axl{a} ' projection']); end
        if a == 2 && c == 2, xlabel(ax, 'Engagement projection (trial)'); end
    end
end
bassi.save_figure(fig, 'ExtendedDataFig9'); close(fig);
end

% ============================================================================================ helpers
function pair_ct(fig, pos, letter, ttl, T, C, st, F, yl, panel)
% Active vs Passive per cell type (one line per session), stars '<ct>: Active - Passive'
if nargin < 10, panel = letter; end
ct = {'Pyr', 'SOM', 'PV'};
ax = bassi.panel(fig, pos, letter, ttl);
for c = 1:3
    k = strcmp(T.celltype, ct{c}); cc = C.([ct{c} '_ctx']);
    bassi.connected(ax, 2 * c - 1 + [0 1], T.active(k), T.passive(k), cc(1, :), cc(2, :) * 0.5 + 0.5);
    star(ax, st, F, panel, [ct{c} ': Active - Passive'], 2 * c - 1, 2 * c, max([T.active(k); T.passive(k)]), C.(ct{c}));
end
xt(ax, repmat({'Act', 'Pas'}, 1, 3)); set(ax, 'XLim', [0.3 6.7]);
if ~isempty(yl), ylabel(ax, yl); end
end

function star(ax, st, F, panel, comparison, x1, x2, y, col)
% significance bar for one test (nothing drawn if n.s.)
if nargin < 9, col = [0 0 0]; end
k = strcmp({st.figure}, F) & strcmp({st.panel}, panel);
lbl = bassi.star_label(st(k), panel, comparison);
if ~isempty(lbl), bassi.sig_bar(ax, x1, x2, y * 1.05, lbl, col); end
end

function dots(ax, y, g, lv, col)
for q = 1:numel(lv)
    v = y(strcmp(g, lv{q}));
    plot(ax, q + 0.15 * (rand(size(v)) - 0.5), v, 'o', 'Color', 0.4 * col{q} + 0.6, 'MarkerSize', 2);
    [m, s] = bassi.mean_sem(v); bassi.errline(ax, q + 0.28, m, s, col{q}, 'line', 'none', 'marker', 'o', 'cap', 0.08);
end
set(ax, 'XLim', [0.4 numel(lv) + 0.6]);
end

function pairs(ax, st, F, panel, lv, y, measure)
% significance bars for all pairwise comparisons that are significant (Holm)
k = strcmp({st.figure}, F) & strcmp({st.panel}, panel); S = st(k);
yb = max(y); step = 0.1 * (max(y) - min(min(y), 0));
for a = 1:numel(lv)
    for b = a + 1:numel(lv)
        if isempty(measure), lbl = bassi.star_label(S, panel, [lv{a} ' - ' lv{b}]);
        else, lbl = bassi.star_label(S, panel, [lv{a} ' - ' lv{b}], measure); end
        if ~isempty(lbl), yb = yb + step; bassi.sig_bar(ax, a, b, yb, lbl); end
    end
end
end

function posneg(ax, fp, fn, g, lv, col, st, F, panel)
% fraction of positively (filled) and negatively (open) engaged neurons, mean +/- s.e.m. over sessions
for q = 1:numel(lv)
    k = strcmp(g, lv{q}); [mp, sp] = bassi.mean_sem(fp(k)); [mn, sn] = bassi.mean_sem(fn(k));
    x = 3 * q - 2;
    patch(ax, x + [-0.4 0.4 0.4 -0.4], [0 0 mp mp], col{q}, 'EdgeColor', 'none');
    patch(ax, x + 1 + [-0.4 0.4 0.4 -0.4], [0 0 mn mn], 'w', 'EdgeColor', col{q});
    bassi.errline(ax, [x x + 1], [mp mn], [sp sn], [0 0 0], 'line', 'none');
    lbl = bassi.star_label(st(strcmp({st.figure}, F)), panel, [lv{q} ' vs 0']);
    if ~isempty(lbl), bassi.sig_bar(ax, x, x + 1, 1.08 * max(mp + sp, mn + sn), lbl, col{q}); end
end
set(ax, 'XTick', 3 * (1:numel(lv)) - 1.5, 'XTickLabel', lv, 'XLim', [0 3 * numel(lv)]);
ylabel(ax, 'Fraction of neurons'); text(ax, 0.02, 0.98, 'filled: EI > 0, open: EI < 0', 'Units', 'normalized', 'FontSize', 5, 'VerticalAlignment', 'top');
end

function [a, p] = by_context(T, col, ca, cp)
% per-session values of column col in two contexts, matched by session
us = bassi.ustable(T.session); a = nan(numel(us), 1); p = a;
for i = 1:numel(us)
    k = strcmp(T.session, us{i});
    a(i) = T.(col)(k & strcmp(T.context, ca)); p(i) = T.(col)(k & strcmp(T.context, cp));
end
end

function xt(ax, labels)
set(ax, 'XTick', 1:numel(labels), 'XTickLabel', labels); bassi.rotate_xlabels(ax);
end

function q = prctile_(x, pc)
% percentiles without the Statistics Toolbox
x = sort(x(isfinite(x))); q = interp1(linspace(0, 100, numel(x)), x, pc);
end

function v = ifelse(c, a, b)
if c, v = a; else, v = b; end
end
