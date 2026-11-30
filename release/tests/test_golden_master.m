function test_golden_master()
%TEST_GOLDEN_MASTER  Recomputed statistics tables are identical to the frozen baseline (tests/baseline/statistics_*.csv).
%   This is the main regression test for future edits: any change to data, models, Holm families, test names or
%   labels shows up here. On the platform that made the baseline (see baseline/platform.txt) the numbers must
%   agree to 1e-6 (relative); on another platform (MATLAB vs Octave use different Nelder-Mead and random number
%   code) to 1e-3 for estimates / SE / t and 2e-2 for df and p. Significance labels must always be identical.
tcheck('-suite', 'golden');
root = bassi.root(); bd = fullfile(root, 'tests', 'baseline');
if ~exist(fullfile(bd, 'statistics_fig1.csv'), 'file')
    tcheck('statistics match baseline', 'skip', 'no baseline (run tests/make_baseline)'); return
end
plat = strtrim(fileread(fullfile(bd, 'platform.txt')));
same = strncmp(plat, platform_name(), 6);       % 'Octave' / 'MATLAB'
for w = {'fig1', 'fig2', 'fig3', 'ed'}
    O = bassi.read_csv(fullfile(root, 'output', 'tables', ['statistics_' w{1} '.csv']));
    B = bassi.read_csv(fullfile(bd, ['statistics_' w{1} '.csv']));
    tcheck(sprintf('%s: same tests in the same order (%d)', w{1}, numel(B.comparison)), isequal(O.comparison, B.comparison) && ...
        isequal(O.panel, B.panel) && isequal(O.figure, B.figure));
    if numel(O.comparison) ~= numel(B.comparison), continue; end
    for t = {'measure', 'model', 'note'}
        a = O.(t{1}); b = B.(t{1}); if ~iscell(a), a = repmat({''}, size(a)); end, if ~iscell(b), b = repmat({''}, size(b)); end
        tcheck(sprintf('%s: %s text unchanged', w{1}, t{1}), isequal(a, b));
    end
    for t = {'n', 'sessions', 'mice', 'family', 'table'}
        tcheck(sprintf('%s: %s unchanged', w{1}, t{1}), isequaln(O.(t{1}), B.(t{1})));
    end
    if same, tol = struct('estimate', 1e-6, 'se', 1e-6, 't', 1e-6, 'df', 1e-6, 'p', 1e-6, 'p_holm', 1e-6, 'perm_p', 1e-9, 'perm_p_holm', 1e-9);
    else, tol = struct('estimate', 1e-3, 'se', 1e-3, 't', 1e-3, 'df', 2e-2, 'p', 2e-2, 'p_holm', 2e-2, 'perm_p', 1e-9, 'perm_p_holm', 1e-9); end
    for t = fieldnames(tol)'
        a = O.(t{1}); b = B.(t{1});
        d = reldiff(a, b, 1e-300); ok = d <= tol.(t{1}) | abs(a - b) < 1e-12;
        if ~same && strncmp(t{1}, 'perm', 4)        % ED Fig. 3e: random permutations, generator differs by platform
            mc = strcmp(O.panel, 'e') & strcmp(O.figure, 'ED Fig. 3');
            ok(mc) = abs(a(mc) - b(mc)) <= 4 * sqrt(b(mc) .* (1 - b(mc)) / 1e5) + 1e-12;
        end
        bad = find(~ok);
        tcheck(sprintf('%s: %s unchanged', w{1}, t{1}), isempty(bad), '%s', strjoin(arrayfun(@(i) sprintf('%s %s: %.8g vs %.8g', ...
            O.panel{i}, O.comparison{i}, a(i), b(i)), bad(1:min(end, 6))', 'uni', 0), '; '));
    end
    s1 = arrayfun(@bassi.stars, O.p_holm, 'uni', 0); s2 = arrayfun(@bassi.stars, B.p_holm, 'uni', 0);
    tcheck(sprintf('%s: significance labels unchanged', w{1}), isequal(s1, s2));
end
end

function p = platform_name()
if exist('OCTAVE_VERSION', 'builtin'), p = ['Octave ' OCTAVE_VERSION]; else, p = ['MATLAB ' version]; end
end
