function fig3()
%FIG3  Figure 3: pre-stimulus engagement predicts sensory responses and behavioural performance.
%   The schematic part of panel c is a placeholder.
C = bassi.colors(); st = bassi.get_stats('fig3');
fig = bassi.new_figure('Figure 3', 18, 16);
G = {'Sound SI>0', 'Sound SI<0', 'Photostim', 'S&P', 'Unmodulated'};
gb = {'Spos_ctx', 'Sneg_ctx', 'P', 'B', 'U'};
gcol = {C.Sound, C.SoundNeg, C.Photostim, C.SP, C.Unmod};
% ---- a: pre-stimulus traces (sound-only trials), mean +/- s.e.m. across sessions
A = bassi.read_csv(bassi.datafile('fig3', 'a_prestim_traces_by_session.csv'));
fn = fieldnames(A); fcols = fn(strncmp(fn, 'f', 1) & ~strcmp(fn, 'f'));
t = ((1:numel(fcols)) - 61) / 30;
for g = 1:5
    ax = bassi.panel(fig, [1.2 + 3.0 * (g - 1) 11.9 2.4 2.6], ifelse(g == 1, 'a', ''), G{g});
    for c = [2 1]
        ctx = {'Active', 'Passive'};
        k = strcmp(A.group, G{g}) & strcmp(A.context, ctx{c});
        M = cell2mat(cellfun(@(f) A.(f)(k), fcols', 'uni', 0));
        [m, s] = bassi.mean_sem(M, 1);
        col = gcol{g}; if c == 2, col = 0.45 * col + 0.55; end
        bassi.shaded(ax, t, m, s, col);
    end
    yl = ylim(ax); xb = ([50 59] - 61) / 30; patch(ax, xb([1 2 2 1]), yl([1 1 2 2]), [1 0.6 0.9], 'EdgeColor', 'none', 'FaceAlpha', 0.3);
    set(ax, 'XLim', [-2 0]);
    if g == 1, ylabel(ax, 'Response (\DeltaF/F)'); end
    if g == 3, xlabel(ax, 'Time from stimulus onset (s)'); end
end
% ---- b: pre-stimulus mean, Active vs Passive
B = bassi.read_csv(bassi.datafile('fig3', 'b_prestim_mean_by_session.csv'));
ax = bassi.panel(fig, [1.2 6.3 6.0 3.6], 'b');
nm = {'Sound-modulated, SI > 0', 'Sound-modulated, SI < 0', 'Photostim-modulated', 'Sound & photostim', 'Unmodulated'};
for g = 1:5
    k = strcmp(B.group, gb{g});
    bassi.connected(ax, 2 * g - 1 + [0 1], B.active(k), B.passive(k), gcol{g}, 0.45 * gcol{g} + 0.55);
    r = bassi.find_row(st, 'b', [nm{g} ': Active - Passive']);
    text(ax, 2 * g - 0.5, 0.33, sprintf('LME %s\np=%.2g', bassi.stars(r.p_holm), r.p_holm), 'FontSize', 5, 'HorizontalAlignment', 'center', 'Color', gcol{g});
end
set(ax, 'XTick', 1:10, 'XTickLabel', repmat({'Active', 'Passive'}, 1, 5), 'XLim', [0.3 10.7], 'YLim', [0.1 0.36]); bassi.rotate_xlabels(ax);
ylabel(ax, 'Pre mean (\DeltaF/F)');
% ---- c: engagement-axis projection (schematic + mean traces)
bassi.placeholder(fig, [8.6 6.3 2.6 3.6], 'c', 'axis schematic');
E = load(bassi.datafile('fig3', 'c_engagement_projection.mat'));
ax = bassi.panel(fig, [12.0 6.3 2.4 3.4], '', 'Engagement axis');
cols = {[0 0 0], [0.5 0.5 0.5]};
for f = {'lines_x', 'lines_y', 'patches_x', 'patches_y'}, if ~iscell(E.(f{1})), E.(f{1}) = num2cell(E.(f{1}), 2); end, end
for i = 1:numel(E.lines_y)
    x = (double(E.lines_x{i}(:)') - 61) / 30;
    if i <= numel(E.patches_y), fill(ax, (double(E.patches_x{i}(:)') - 61) / 30, E.patches_y{i}(:)', cols{i}, 'EdgeColor', 'none', 'FaceAlpha', 0.3); end
    plot(ax, x, E.lines_y{i}, '-', 'Color', cols{i}, 'LineWidth', 1);
end
set(ax, 'XLim', [-1 1]); xlabel(ax, 'Time from stimulus onset (s)'); ylabel(ax, 'Mean projection');
% ---- d, e: engagement-axis weights (signed), mean +/- s.e.m. across session means
for pk = {'d', 'd_weights_celltypes_neurons.csv', {'Pyr', 'SOM', 'PV'}, {C.Pyr, C.SOM, C.PV}, [15.2 6.3 2.2 3.4]; ...
          'e', 'e_weights_5groups_neurons.csv', {'Sound SI > 0', 'Sound SI < 0', 'Photostim', 'S&P', 'Unmodulated'}, gcol, [1.2 0.9 3.6 3.6]}'
    W = bassi.read_csv(bassi.datafile('fig3', pk{2}));
    [y, g] = bassi.session_means(W.weight, W.group, W.mouse, W.session);
    ax = bassi.panel(fig, pk{5}, pk{1});
    lv = pk{3}; yb = 0;
    for q = 1:numel(lv)
        [m, s] = bassi.mean_sem(y(strcmp(g, lv{q})));
        bassi.errline(ax, q, m, s, pk{4}{q}, 'line', 'none', 'marker', 'o', 'cap', 0.12);
        yb = max(yb, m + s);
    end
    plot(ax, [0.5 numel(lv) + 0.5], [0 0], '--', 'Color', [0.6 0.6 0.6]);
    yb = yb + 0.003;
    for a = 1:numel(lv)
        for b = a + 1:numel(lv)
            lbl = bassi.star_label(st, pk{1}, strrep(strrep([lv{a} ' - ' lv{b}], 'SI > 0', 'SI > 0.1'), 'SI < 0', 'SI < -0.1'));
            if ~isempty(lbl), bassi.sig_bar(ax, a, b, yb, lbl); yb = yb + 0.004; end
        end
    end
    set(ax, 'XTick', 1:numel(lv), 'XTickLabel', strrep(strrep(lv, 'Sound SI > 0', 'S>0'), 'Sound SI < 0', 'S<0'), 'XLim', [0.5 numel(lv) + 0.5]);
    ylabel(ax, 'Engagement weight');
end
% ---- f, g: trial-by-trial engagement vs sensory projections
P = bassi.read_csv(bassi.datafile('fig3', 'fg_projection_trials.csv'));
for pk = {'f', 'Sound', [6.0 0.9 3.2 3.4], 'Sound projection (z-scored)'; 'g', 'Stim', [10.4 0.9 3.2 3.4], 'Stim projection (z-scored)'}'
    ax = bassi.panel(fig, pk{3}, pk{1});
    k = strcmp(P.proj_axis, pk{2}); x = P.engagement(k); y = P.projection(k); act = strcmp(P.context(k), 'Active');
    plot(ax, x(~act), y(~act), 'o', 'MarkerEdgeColor', [0.75 0.75 0.75], 'MarkerSize', 2);
    plot(ax, x(act), y(act), 'o', 'MarkerEdgeColor', [0.3 0.3 0.3], 'MarkerSize', 2);
    b = [ones(numel(x), 1) x] \ y; xx = [min(x) max(x)];
    plot(ax, xx, b(1) + b(2) * xx, 'k-', 'LineWidth', 2);
    R = corrcoef(x, y); r = bassi.find_row(st, pk{1}, 'Slope (Active + Passive trials, as plotted)');
    text(ax, min(x), max(y), sprintf('n = %d trials\npooled r = %.2f\nLME slope p = %.2g', numel(x), R(1, 2), r.p), 'FontSize', 5, 'VerticalAlignment', 'top');
    xlabel(ax, 'Engagement projection (z-scored)'); ylabel(ax, pk{4});
end
% ---- h: fraction correct vs binned engagement projection (active trials)
H = bassi.read_csv(bassi.datafile('fig3', 'h_performance_trials.csv'));
ax = bassi.panel(fig, [14.8 0.9 2.8 3.4], 'h');
edges = -1:0.5:2; ctr = edges(1:end - 1) + 0.25; us = bassi.ustable(H.session);
F = nan(numel(us), numel(ctr));
for q = 1:numel(us)
    k = strcmp(H.session, us{q});
    for b = 1:numel(ctr)
        kb = k & H.engagement >= edges(b) & H.engagement < edges(b + 1);
        if any(kb), F(q, b) = mean(H.correct(kb)); end
    end
end
for b = 1:numel(ctr), plot(ax, ctr(b) * ones(numel(us), 1), F(:, b), 'o', 'MarkerFaceColor', [0.85 0.85 0.85], 'MarkerEdgeColor', 'none', 'MarkerSize', 3); end
m = bassi.mean_sem(F, 1); plot(ax, ctr, m, 'ko', 'MarkerFaceColor', 'k', 'MarkerSize', 3);
xx = repmat(ctr, numel(us), 1); ok = isfinite(F);
b = [ones(sum(ok(:)), 1) xx(ok)] \ F(ok); plot(ax, [-1 2], b(1) + b(2) * [-1 2], 'k-', 'LineWidth', 1);
r = bassi.find_row(st, 'h', 'Slope (delta fraction correct per unit engagement)');
text(ax, 0, 0.45, sprintf('LME slope p = %.2g', r.p), 'FontSize', 5);
set(ax, 'XLim', [-1.2 2.2], 'YLim', [0.4 1]); xlabel(ax, 'Engagement projection (z-scored)'); ylabel(ax, 'Fraction correct');
bassi.save_figure(fig, 'Figure3');
close(fig);
end

function v = ifelse(c, a, b)
if c, v = a; else, v = b; end
end
