function fig1()
%FIG1  Figure 1: cell-type-specific encoding of task variables.
%   Panels a, c, d are schematics / an example image and are left as labelled placeholders.
C = bassi.colors(); ct = {'Pyr', 'SOM', 'PV'};
st = bassi.get_stats('fig1');
fig = bassi.new_figure('Figure 1', 18, 17.5);

bassi.placeholder(fig, [1.4 13.0 3.0 3.8], 'a', 'task schematic');
% ---- b: task performance
ax = bassi.panel(fig, [5.6 13.3 1.3 3.4], 'b');
P = bassi.read_csv(bassi.datafile('fig1', 'b_performance_by_session.csv'));
x = 1 + 0.25 * (rand(size(P.pct_correct)) - 0.5);
q = sort(P.pct_correct); qq = interp1((0.5:numel(q)) / numel(q), q, [0.25 0.5 0.75]);
plot(ax, x, P.pct_correct, 'o', 'MarkerFaceColor', [0.7 0.7 0.7], 'MarkerEdgeColor', 'none', 'MarkerSize', 3);
rectangle(ax, 'Position', [0.8 qq(1) 0.4 qq(3) - qq(1)], 'EdgeColor', [0.4 0.4 0.4]);
plot(ax, [0.8 1.2], qq([2 2]), '-', 'Color', [0.4 0.4 0.4]);
iq = qq(3) - qq(1); lo = min(q(q >= qq(1) - 1.5 * iq)); hi = max(q(q <= qq(3) + 1.5 * iq));
plot(ax, [1 1], [lo qq(1)], '-', 'Color', [0.4 0.4 0.4]); plot(ax, [1 1], [qq(3) hi], '-', 'Color', [0.4 0.4 0.4]);
set(ax, 'XLim', [0.5 1.5], 'XTick', 1, 'XTickLabel', {'Sessions'}, 'YLim', [50 100]); ylabel(ax, '% Correct');
bassi.placeholder(fig, [8.0 13.0 5.0 3.8], 'c', 'labelling strategy (schematic)');
bassi.placeholder(fig, [14.0 13.0 3.6 3.8], 'd', 'example field of view (image)');

% ---- e: dF/F heatmaps
H = load(bassi.datafile('fig1', 'e_heatmaps_dff.mat'));
hts = [2.4 1.1 1.1]; y0 = [9.1 7.8 6.5];
for c = 1:3
    ax = bassi.panel(fig, [1.6 y0(c) 4.6 hts(c) - 0.1], ifelse(c == 1, 'e', ''));
    M = double(H.(ct{c})); M(M == -32768) = NaN; M = M * H.scale;
    hi = imagesc(ax, M, [0.1 0.4]); set(hi, 'AlphaData', double(~isnan(M))); colormap(ax, bassi.viridis()); set(ax, 'YDir', 'reverse');
    xl = H.([ct{c} '_xlines']);
    for v = xl(:)', plot(ax, [v v], [0.5 size(M, 1) + 0.5], 'w-', 'LineWidth', 0.5); end
    set(ax, 'XLim', [0.5 size(M, 2) + 0.5], 'YLim', [0.5 size(M, 1) + 0.5], 'YTick', [1 size(M, 1)], 'XTick', []);
    ylabel(ax, ct{c});
    if c == 3
        set(ax, 'XTick', xl([1 2 3 4 6]), 'XTickLabel', {'S1', 'S2', 'S3', 'turn', 'ITI'});
        plot(ax, size(M, 2) - [30 0], (size(M, 1) + 0.12 * size(M, 1)) * [1 1], 'k-', 'Clipping', 'off', 'LineWidth', 1);
        text(ax, size(M, 2) - 15, size(M, 1) * 1.2, '1 s', 'FontSize', 6, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top');
    end
    bassi.colorbar_ticks(ax, [0.1 0.4], ifelse(c == 1, '\DeltaF/F', ''));
end

% ---- f: fraction of neurons peaking per epoch
ax = bassi.panel(fig, [7.9 7.0 4.3 3.9], 'f');
T = bassi.read_csv(bassi.datafile('fig1', 'f_peak_fractions_by_session.csv'));
ep = {'S1', 'S2', 'S3', 'turn', 'reward', 'ITI'}; w = 0.25;
for e = 1:6
    for c = 1:3
        v = T.fraction(strcmp(T.epoch, ep{e}) & strcmp(T.celltype, ct{c}));
        [m, s] = bassi.mean_sem(v);
        xx = e + (c - 2) * w;
        fill(ax, xx + w / 2 * [-1 1 1 -1], [0 0 m m], C.(ct{c}), 'EdgeColor', 'none');
        plot(ax, [xx xx], m + [-s s], 'k-', 'LineWidth', 0.5);
    end
    yb = 0.02 + max(arrayfun(@(c) mean(T.fraction(strcmp(T.epoch, ep{e}) & strcmp(T.celltype, ct{c}))) + ...
        std(T.fraction(strcmp(T.epoch, ep{e}) & strcmp(T.celltype, ct{c}))) / 5, 1:3));
    pr = {'Pyr', 'SOM'; 'SOM', 'PV'; 'Pyr', 'PV'};
    for k = 1:3
        s = bassi.star_label(st, 'f', sprintf('%s: %s - %s', ep{e}, pr{k, 1}, pr{k, 2}));
        if ~isempty(s)
            x1 = e + (find(strcmp(ct, pr{k, 1})) - 2) * w; x2 = e + (find(strcmp(ct, pr{k, 2})) - 2) * w;
            bassi.sig_bar(ax, x1, x2, yb, s); yb = yb + 0.035;
        end
    end
end
set(ax, 'XTick', 1:6, 'XTickLabel', ep, 'XLim', [0.4 6.6], 'YLim', [0 0.55]);
ylabel(ax, 'Fraction of neurons peaking');
for c = 1:3, text(ax, 0.6, 0.52 - 0.05 * (c - 1), upper(ct{c}), 'Color', C.(ct{c}), 'FontSize', 6); end

% ---- g: population decoding over time
D = load(bassi.datafile('fig1', 'g_decoding_timecourse.mat'));
ev = {'sound_category', 'choice', 'outcome'}; nm = {'Sound Category', 'Choice', 'Outcome'};
for k = 1:3
    ax = bassi.panel(fig, [13.8 10.0 - 1.45 * (k - 1) 3.9 1.15], ifelse(k == 1, 'g', ''));
    e = D.(ev{k}); fr = double(e.bin_frames(:)');
    brk = find(diff(fr) ~= median(diff(fr)));                % break between the S1-S3 and turn/reward alignments
    xpos = 1:numel(fr); if ~isempty(brk), xpos(brk(1) + 1:end) = xpos(brk(1) + 1:end) + 3; end
    for c = 1:3
        [m, s] = bassi.mean_sem(squeeze(e.accuracy(c, :, :)), 1);
        seg = {1:numel(fr)}; if ~isempty(brk), seg = {1:brk(1), brk(1) + 1:numel(fr)}; end
        for q = 1:numel(seg), bassi.shaded(ax, xpos(seg{q}), 100 * m(seg{q}), 100 * s(seg{q}), C.(ct{c})); end
    end
    for o = double(e.event_onset_bins(:)'), plot(ax, xpos(o) * [1 1], [45 85], 'k--', 'LineWidth', 0.5); end
    set(ax, 'XLim', [0 max(xpos) + 1], 'YLim', [45 85], 'XTick', []);
    text(ax, mean(xlim(ax)), 85, nm{k}, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 6);
    if k == 2, ylabel(ax, '% Accuracy'); end
    if k == 3
        ob = xpos(double(e.event_onset_bins));
        set(ax, 'XTick', ob(1:4), 'XTickLabel', {'S1', 'S2', 'S3', 'turn'});
        text(ax, ob(5) + 1, 41, 'reward', 'FontSize', 7, 'VerticalAlignment', 'top');
    end
end

% ---- h-j: decoding accuracy vs number of neurons (left) and single-neuron peak information (right)
A = bassi.read_csv(bassi.datafile('fig1', 'hij_left_neuron_adding_by_session.csv'));
I = bassi.read_csv(bassi.datafile('fig1', 'hij_right_peak_info_neurons.csv'));
let = {'h', 'i', 'j'}; ylims = {[50 55], [50 60], [50 60]}; maxN = [25 10 20];
for k = 1:3
    x0 = 1.2 + 5.9 * (k - 1);
    ax = bassi.panel(fig, [x0 1.3 2.6 3.0], let{k}, nm{k});
    for c = 1:3
        Ns = unique(A.n_neurons(strcmp(A.event, ev{k}) & strcmp(A.celltype, ct{c})))';
        Ns = Ns(Ns <= maxN(c)); m = nan(size(Ns)); s = m;
        for q = 1:numel(Ns)
            [m(q), s(q)] = bassi.mean_sem(100 * A.accuracy(strcmp(A.event, ev{k}) & strcmp(A.celltype, ct{c}) & A.n_neurons == Ns(q)));
        end
        bassi.errline(ax, Ns, m, s, C.(ct{c}));
    end
    set(ax, 'XScale', 'log', 'XLim', [1 25], 'XTick', [1 2 5 10 25], 'XTickLabel', {'1', '2', '5', '10', '25'}, 'YLim', ylims{k});
    xlabel(ax, 'Number of neurons'); ylabel(ax, '% Accuracy');
    ax = bassi.panel(fig, [x0 + 3.65 1.3 1.75 3.0]);
    for c = 1:3
        v = I.peak_info(strcmp(I.event, ev{k}) & strcmp(I.celltype, ct{c}) & I.informative == 1);
        bassi.violin(ax, c, v, C.(ct{c}), 0.42);
    end
    yb = 0.32;
    pr = {'Pyr', 'SOM'; 'Pyr', 'PV'; 'SOM', 'PV'}; pan = [let{k} ' (right)'];
    for q = 1:3
        s = bassi.star_label(st, pan, [pr{q, 1} ' - ' pr{q, 2}]);
        if ~isempty(s), bassi.sig_bar(ax, find(strcmp(ct, pr{q, 1})), find(strcmp(ct, pr{q, 2})), yb, s); yb = yb + 0.04; end
    end
    set(ax, 'XTick', 1:3, 'XTickLabel', ct, 'XLim', [0.4 3.6], 'YLim', [0 0.45]); ylabel(ax, 'Peak information (bits)');
end
bassi.save_figure(fig, 'Figure1', 'raster');
close(fig);
end

function v = ifelse(c, a, b)
if c, v = a; else, v = b; end
end
