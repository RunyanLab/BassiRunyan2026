function test_reference_tables()
%TEST_REFERENCE_TABLES  Every recomputed test against the published Extended Data Tables 1-3, column by column.
%   Stricter than compare_with_reference.m: also checks SE, df, t, n, sessions, mice, Holm family size,
%   permutation p values and the significance labels. A value agrees if it matches to the precision printed
%   in the table, or within a relative tolerance (estimate/SE/t 0.2 %, df 1 %, p 2 %). Known, reviewed
%   differences are listed in tests/baseline/known_differences.csv and reported as warnings.
tcheck('-suite', 'reference');
root = bassi.root();
O = read_stats_tables(fullfile(root, 'output', 'tables'));
R = [];
for i = 1:3
    T = bassi.read_csv(fullfile(root, 'reference', sprintf('Extended_Table_%d.csv', i)));
    k = isfinite(T.p) & cellfun(@isempty, regexp(T.Test_Model, 'printed|not refit', 'once')) & ~strcmp(T.Comparison, 'As printed in panel');
    T = bassi.subset(T, k);
    if isempty(R), R = T; else, for f = fieldnames(R)', R.(f{1}) = [R.(f{1}); T.(f{1})]; end, end
end
R.key = dedup_keys(norm_key(R.Figure, R.Panel, R.Comparison));
K = bassi.read_csv(fullfile(root, 'tests', 'baseline', 'known_differences.csv'));
K.key = strcat(norm_key(K.figure, K.panel, K.comparison), '#', arrayfun(@num2str, K.occurrence, 'uni', 0));

[in, j] = ismember(O.key, R.key);
tcheck('every recomputed test is in the published tables', all(in), 'not found: %s', strjoin(O.key(~in)', '; '));
tcheck('every published test (except the 22 joint-model rows) is recomputed', numel(R.key) - sum(in) == 0 || ...
    all(~cellfun(@isempty, regexp(setdiff(R.key, O.key), 'joint model|^ed fig. 8\|f\|', 'once'))));
tcheck('253 tests recomputed', numel(O.key) == 253, '%d tests', numel(O.key));
o = find(in); j = j(in);

cols = {'estimate', 'Estimate', 2e-3; 'se', 'SE', 2e-3; 'df', 'df_Satterthwaite_', 1e-2; 't', 't', 2e-3; ...
        'p', 'p', 2e-2; 'p_holm', 'p_Holm_', 2e-2};
for c = 1:size(cols, 1)
    a = O.(cols{c, 1})(o); b = R.(cols{c, 2})(j);
    bad = find(~agree(a, b, cols{c, 3}));
    tcheck(sprintf('%s agrees with the tables (%d tests)', cols{c, 1}, numel(a)), isempty(bad), '%s', list(O.key(o(bad)), a(bad), b(bad)));
end
% permutation p values: exact tests to printed precision; ED Fig. 3e uses 1e5 random permutations (binomial tolerance)
a = O.perm_p(o); b = R.PermutationP(j); ah = O.perm_p_holm(o); bh = R.PermutationP_Holm_(j);
mc = ~cellfun(@isempty, regexp(O.key(o), '^ed fig\. 3\|e\|', 'once'));
ok = agree(a, b, 2e-2) & agree(ah, bh, 2e-2);
ok(mc) = abs(a(mc) - b(mc)) <= 4 * sqrt(b(mc) .* (1 - b(mc)) / 1e5) + 1e-12;
missing = ~isfinite(a) & isfinite(b);
[kn, kk] = known(O.key(o), K, 'perm');
extra = isfinite(a) & ~isfinite(b);
bad = find(~ok & ~(missing & kn) & ~extra);
tcheck('permutation p agrees with the tables', isempty(bad), '%s', list(O.key(o(bad)), a(bad), b(bad)));
w = find(missing & kn);
if ~isempty(w)
    tcheck(sprintf('permutation p: %d published values not recomputed by the release', numel(w)), 'warn', ...
        sprintf('%s. %s', strjoin(O.key(o(w))', '; '), K.reason{kk(w(1))}));
end
x = find(extra);
if ~isempty(x)
    tcheck(sprintf('permutation p: %d values the published tables leave blank', numel(x)), 'warn', sprintf(['%s. For Fig. 3h the ' ...
        'same value (sign-flip test of per-session Fisher z) appears in the table on the slope row instead.'], list(O.key(o(x)), a(x), b(x))));
end
% counts
cn = {'n', 'n_observations_'; 'sessions', 'Sessions'; 'mice', 'Mice'; 'family', 'HolmFamilySize'};
[kn, kk] = known(O.key(o), K, 'counts');
for c = 1:size(cn, 1)
    a = O.(cn{c, 1})(o); b = R.(cn{c, 2})(j);
    d = isfinite(b) & a ~= b;
    tcheck(sprintf('%s agrees with the tables', cn{c, 1}), ~any(d & ~kn), '%s', list(O.key(o(d & ~kn)), a(d & ~kn), b(d & ~kn)));
    if any(d & kn)
        tcheck(sprintf('%s: %d known differences (published table metadata)', cn{c, 1}, sum(d & kn)), 'warn', ...
            sprintf('%s', strjoin(unique(K.reason(kk(d & kn)))', ' | ')));
    end
end
% significance labels (what the figures and the paper show)
s1 = arrayfun(@bassi.stars, O.p_holm(o), 'uni', 0); s2 = R.Significance_Holm_(j);
bad = find(~strcmp(s1, s2));
tcheck('LME significance (Holm) identical to the tables', isempty(bad), '%s', strjoin(strcat(O.key(o(bad)), ': ', s1(bad), ' vs ', s2(bad))', '; '));
ps = R.PermutationSignificance(j); has = ~cellfun(@isempty, ps) & isfinite(ah);
s1 = arrayfun(@bassi.stars, ah, 'uni', 0);
bad = find(has & ~strcmp(s1, ps));
tcheck('permutation significance (Holm) identical to the tables', isempty(bad), '%s', strjoin(strcat(O.key(o(bad)), ': ', s1(bad), ' vs ', ps(bad))', '; '));
end

function ok = agree(a, b, rel)
% equal to the printed precision of b, or within a relative tolerance; NaN = NaN
sd = sigdigits(b);
half = 0.5 * 10 .^ (floor(log10(max(abs(b), 1e-300))) - sd + 1);
d = abs(a - b);
ok = d <= half * 1.0001 | d <= rel * abs(b) | (isnan(a) & isnan(b));
end

function [k, idx] = known(keys, K, check)
m = strcmp(K.check, check);
[k, idx] = ismember(keys, K.key(m)); f = find(m); idx(k) = f(idx(k));
end

function s = list(keys, a, b)
n = min(numel(keys), 8); c = cell(1, n);
for i = 1:n, c{i} = sprintf('%s: %.6g vs %.6g', keys{i}, a(i), b(i)); end
s = strjoin(c, '; '); if numel(keys) > n, s = sprintf('%s; ... (%d in all)', s, numel(keys)); end
end
