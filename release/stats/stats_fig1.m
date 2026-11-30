function rows = stats_fig1()
%STATS_FIG1  Statistics for Figure 1 (Extended Table 1). Session-level LMEs, Holm within panel.
rows = [];
F = 'Fig. 1';
% f: fraction of neurons peaking in each epoch; one model per epoch; Holm over all 18 comparisons
T = bassi.read_csv(bassi.datafile('fig1', 'f_peak_fractions_by_session.csv'));
S = bassi.read_csv(bassi.datafile('sessions.csv'));
mouse = map_mouse(T.dataset, S); sess = arrayfun(@(d) sprintf('s%02d', d), T.dataset, 'uni', 0);
R = [];
for ep = {'S1', 'S2', 'S3', 'turn', 'reward', 'ITI'}
    k = strcmp(T.epoch, ep{1});
    r = bassi.group_lme(T.fraction(k), T.celltype(k), mouse(k), sess(k), {'Pyr', 'SOM', 'PV'});
    for i = 1:numel(r), r(i).comparison = [ep{1} ': ' r(i).comparison]; end
    R = [R r]; %#ok<AGROW>
end
rows = bassi.add_family(rows, R, F, 'f', 'Fraction of neurons peaking', 'fraction ~ 0 + celltype + (1|mouse) + (1|session), per epoch', 'table', 1);
% g: population decoding (full populations) vs shuffled labels, mean of the 450 ms after event onset
D = load(bassi.datafile('fig1', 'g_decoding_timecourse.mat'));
for ev = {'sound_category', 'choice', 'outcome'}
    e = D.(ev{1}); k0 = struct('sound_category', 1, 'choice', 4, 'outcome', 5).(ev{1});
    i0 = e.event_onset_bins(k0); win = i0:i0 + 4;                % 5 bins = 450 ms (as in the original code)
    acc = mean(e.accuracy(:, :, win), 3); sh = mean(e.shuffled(:, :, win), 3);
    ds = double(e.dataset(:)); y = []; g = {}; mo = {}; se = {};
    ct = {'Pyr', 'SOM', 'PV'};
    for c = 1:3
        y = [y; acc(c, :)' - sh(c, :)']; %#ok<AGROW>
        g = [g; repmat(ct(c), numel(ds), 1)]; %#ok<AGROW>
        mo = [mo; map_mouse(ds, S)]; se = [se; arrayfun(@(d) sprintf('s%02d', d), ds, 'uni', 0)]; %#ok<AGROW>
    end
    r = bassi.group_lme(y, g, mo, se, ct, 'vs0', true);
    for i = 1:numel(r), r(i).comparison = strrep(r(i).comparison, 'vs 0', 'vs shuffled labels'); end
    rows = bassi.add_family(rows, r, F, 'g', [strrep(ev{1}, '_', ' ') ' decoding accuracy (%) - shuffled, 450 ms after onset'], ...
        '(accuracy - shuffled) ~ 0 + celltype + (1|mouse) + (1|session)', 'table', 1);
end
% h-j left: decoding accuracy vs number of neurons; sizes with >= 6 sessions; Holm over all tests in the panel
T = bassi.read_csv(bassi.datafile('fig1', 'hij_left_neuron_adding_by_session.csv'));
pan = struct('sound_category', 'h (left)', 'choice', 'i (left)', 'outcome', 'j (left)');
for ev = {'sound_category', 'choice', 'outcome'}
    R = [];
    for N = [1:7 10 15 20]
        k = strcmp(T.event, ev{1}) & T.n_neurons == N;
        if ~any(k), continue; end
        lv = {'Pyr', 'SOM', 'PV'}; maxN = [Inf 10 20];               % plotted range: SOM up to 10, PV up to 20 neurons
        lv = lv(N <= maxN & cellfun(@(c) sum(k & strcmp(T.celltype, c)) >= 6, lv));
        if numel(lv) < 2, continue; end
        r = bassi.group_lme(100 * T.accuracy(k), T.celltype(k), T.mouse(k), T.session(k), lv);
        for i = 1:numel(r), r(i).comparison = sprintf('N = %d: %s', N, r(i).comparison); end
        R = [R r]; %#ok<AGROW>
    end
    rows = bassi.add_family(rows, R, F, pan.(ev{1}), [strrep(ev{1}, '_', ' ') ' decoding accuracy (%) vs population size'], ...
        'accuracy ~ 0 + celltype + (1|mouse) + (1|session), per N', 'table', 1);
end
% h-j right: peak information of informative neurons (> 0.06 bits), session means
T = bassi.read_csv(bassi.datafile('fig1', 'hij_right_peak_info_neurons.csv'));
pan = struct('sound_category', 'h (right)', 'choice', 'i (right)', 'outcome', 'j (right)');
for ev = {'sound_category', 'choice', 'outcome'}
    k = strcmp(T.event, ev{1}) & T.informative == 1;
    [y, g, mo, se] = bassi.session_means(1000 * T.peak_info(k), T.celltype(k), T.mouse(k), T.session(k));   % 10^-3 bits
    r = bassi.group_lme(y, g, mo, se, {'Pyr', 'SOM', 'PV'});
    rows = bassi.add_family(rows, r, F, pan.(ev{1}), [strrep(ev{1}, '_', ' ') ': peak information of informative neurons (10^-3 bits), session means'], ...
        'session-mean peak information ~ 0 + celltype + (1|mouse) + (1|session)', 'table', 1);
end
end

function m = map_mouse(dataset, S)
m = cell(numel(dataset), 1);
for i = 1:numel(dataset), m{i} = S.mouse{S.dataset == dataset(i)}; end
end
