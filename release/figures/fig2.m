function fig2()
%FIG2  Figure 2: auditory-driven responses in PPC are modulated by behavioural context.
%   Panels a, b, c, e, f are schematics and are left as labelled placeholders.
C = bassi.colors(); ct = {'Pyr', 'SOM', 'PV'};
st = bassi.get_stats('fig2');
fig = bassi.new_figure('Figure 2', 18, 21);
bassi.placeholder(fig, [1.2 15.8 3.4 3.4], 'a', 'active context (schematic)');
bassi.placeholder(fig, [5.0 15.8 3.0 3.4], 'b', 'passive context (schematic)');
bassi.placeholder(fig, [8.9 15.8 1.8 3.4], 'c', 'sound index (definition)');
traces(fig, C, ct, load(bassi.datafile('fig2', 'd_sound_traces.mat')), [11.8 16.0], 'd', 'Time from sound onset (s)', [0.5 0.5 0.5]);
bassi.placeholder(fig, [1.2 10.8 6.0 3.6], 'e', 'AC axon photostimulation (schematic)');
bassi.placeholder(fig, [8.9 10.8 1.8 3.6], 'f', 'photostim index (definition)');
traces(fig, C, ct, load(bassi.datafile('fig2', 'g_photostim_traces.mat')), [11.8 11.0], 'g', 'Time from stimulus onset (s)', C.stim);

N = bassi.read_csv(bassi.datafile('neurons_modulation.csv'));
heat(fig, [N.SI_active N.SI_passive], [1.4 5.9 1.8 3.6], 'h', 'Sound index');
absmi(fig, C, ct, st, bassi.read_csv(bassi.datafile('fig2', 'i_abs_SI_all_neurons_by_session.csv')), [5.0 5.9 3.6 3.6], 'i', [0 0.2]);
k = N.sig_photostim >= 0;
heat(fig, [N.PMI_active(k) N.PMI_passive(k)], [10.4 5.9 1.8 3.6], 'j', 'Photostim index');
absmi(fig, C, ct, st, bassi.read_csv(bassi.datafile('fig2', 'k_abs_PMI_all_neurons_by_session.csv')), [14.0 5.9 3.6 3.6], 'k', [0 0.25]);

% ---- l: proportion of significantly modulated neurons (mean over sessions)
X = bassi.subset(N, N.sig_photostim >= 0);
S = X.sig_sound_active | X.sig_sound_passive; P = X.sig_photostim == 1;
[ud, ~, j] = unique(X.dataset);
fr = [accumarray(j, S & ~P, [], @mean) accumarray(j, P & ~S, [], @mean) accumarray(j, S & P, [], @mean) accumarray(j, ~S & ~P, [], @mean)];
ax = bassi.panel(fig, [1.2 0.9 3.0 3.0], 'l', 'Proportion significantly modulated');
bassi.pie_chart(ax, mean(fr), {C.Sound, C.Photostim, C.SP, [0.8 0.8 0.8]});
lab = arrayfun(@(i) sprintf('%.0f \\pm %.0f%%', 100 * mean(fr(:, i)), 100 * std(fr(:, i))), 1:4, 'uni', 0);
text(ax, -1.9, -1.35, sprintf('Sound only %s\nPhotostim only %s\nSound & Photostim %s\nUnmodulated %s', lab{:}), 'FontSize', 6, 'VerticalAlignment', 'top');

% ---- m, n: post-stimulus responses, sound-only vs Delta Stim
M = bassi.read_csv(bassi.datafile('fig2', 'mn_post_responses_neurons.csv'));
gr = {'Sound', 'Photostim', 'Both'}; gcol = {C.Sound, C.Photostim, C.SP};
ctx = {'Active', 'Passive'}; let = {'m', 'n'};
for c = 1:2
    ax = bassi.panel(fig, [6.0 + 4.1 * (c - 1) 1.0 2.9 2.9], let{c}, [ctx{c} ' context']);
    for g = 1:3
        k = strcmp(M.group, gr{g}) & strcmp(M.context, ctx{c});
        plot(ax, M.post_sound(k), M.delta_stim(k), 'o', 'MarkerEdgeColor', gcol{g}, 'MarkerSize', 3);
    end
    plot(ax, [-0.5 2], [0 0], 'k--', 'LineWidth', 0.5); plot(ax, [0 0.5], [0 -0.5], 'k--', 'LineWidth', 0.5);
    set(ax, 'XLim', [-0.1 2], 'YLim', [-0.5 2]);
    xlabel(ax, [ctx{c} ' Post (Sound)']); ylabel(ax, [ctx{c} ' Post (\Delta Stim)']);
end
% ---- o: correlation per group and context
T = bassi.read_csv(bassi.datafile('fig2', 'o_corr_by_session.csv'));
ax = bassi.panel(fig, [14.6 1.0 3.0 2.9], 'o', 'Post-stimulus response correlations');
x = 0;
for g = 1:3
    for c = 1:2
        x = x + 1; v = T.r(strcmp(T.group, gr{g}) & strcmp(T.context, ctx{c}));
        [m, s] = bassi.mean_sem(v);
        bassi.errline(ax, x, m, s, gcol{g}, 'line', 'none', 'marker', 'o', 'cap', 0.15);
        lbl = bassi.star_label(st, 'o', sprintf('%s %s vs 0', strrep(gr{g}, 'Both', 'Sound & photostim'), ctx{c}));
        if ~isempty(lbl), text(ax, x, m + s + 0.02, lbl, 'HorizontalAlignment', 'center', 'FontSize', 7); end
    end
end
plot(ax, [0.5 6.5], [0 0], '--', 'Color', [0.5 0.5 0.5]);
set(ax, 'XLim', [0.5 6.5], 'XTick', 1:6, 'XTickLabel', repmat(ctx, 1, 3), 'YLim', [-0.5 0.5]);
ylabel(ax, 'Corr (Sound vs \Delta Stim)');
bassi.save_figure(fig, 'Figure2');
close(fig);
end

function traces(fig, C, ct, d, xy, letter, xl, onset_col)
for c = 1:3
    ax = bassi.panel(fig, [xy(1) + 2.1 * (c - 1) xy(2) 1.7 2.8], ifelse(c == 1, letter, ''), ct{c});
    t = (double(d.frames(:)') - double(d.onset_frame)) / double(d.frame_rate);
    s = d.(ct{c}); cc = C.([ct{c} '_ctx']);
    bassi.shaded(ax, t, s.passive_mean, s.passive_sem, cc(2, :) * 0.5 + 0.5);
    bassi.shaded(ax, t, s.active_mean, s.active_sem, cc(1, :));
    yl = double(s.ylim(:)');
    plot(ax, [0 0], yl, '-', 'Color', onset_col, 'LineWidth', 2);
    set(ax, 'XLim', (double(d.xlim_frames(:)') - double(d.onset_frame)) / double(d.frame_rate), 'YLim', yl);
    if c == 1, ylabel(ax, '\DeltaF/F'); end
    if c == 2, xlabel(ax, xl); end
end
end

function heat(fig, MI, pos, letter, ttl)
[~, o] = sort(mean(MI, 2), 'descend');
ax = bassi.panel(fig, pos, letter, ttl);
imagesc(ax, MI(o, :), [-0.4 0.4]); colormap(ax, bassi.bluered()); set(ax, 'YDir', 'reverse');
set(ax, 'XTick', [1 2], 'XTickLabel', {'Active', 'Passive'}, 'XLim', [0.5 2.5], 'YLim', [0.5 size(MI, 1) + 0.5]);
ylabel(ax, 'Neurons'); bassi.colorbar_ticks(ax, [-0.4 0 0.4], 'Modulation index');
end

function absmi(fig, C, ct, st, T, pos, letter, yl)
ax = bassi.panel(fig, pos, letter);
for c = 1:3
    k = strcmp(T.celltype, ct{c}); cc = C.([ct{c} '_ctx']);
    bassi.connected(ax, 2 * c - 1 + [0 1], T.active(k), T.passive(k), cc(1, :), cc(2, :) * 0.5 + 0.5);
    lbl = bassi.star_label(st, letter, [ct{c} ': Active - Passive']);
    if ~isempty(lbl), bassi.sig_bar(ax, 2 * c - 1, 2 * c, 0.85 * yl(2), lbl, C.(ct{c})); end
end
set(ax, 'XTick', 1:6, 'XTickLabel', repmat({'Active', 'Passive'}, 1, 3), 'XLim', [0.3 6.7], 'YLim', yl); bassi.rotate_xlabels(ax);
ylabel(ax, '|Modulation index|');
end

function v = ifelse(c, a, b)
if c, v = a; else, v = b; end
end
