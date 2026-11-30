function test_oracle_lmer()
%TEST_ORACLE_LMER  Release statistics against an independent implementation: Python (data handling) + R lme4/lmerTest.
%   tests/oracle/build_model_inputs.py re-derives the rows of every model from data/ without using the MATLAB
%   code; tests/oracle/fit_lmer.R fits them with lme4 (REML) and lmerTest (Satterthwaite df), Holm within family.
%   The saved result (tests/baseline/oracle_lmer_results.csv) is used, so this test runs without Python or R;
%   rerun the two scripts to refresh it (tests/README.md).
%   Tolerances: estimate / SE / t 0.2 %; df 5 % (lmerTest and bassi.lme_test differentiate the covariance
%   numerically in different parameterisations; largest observed: 3.3 %, Fig. 3h trial model); p and Holm p
%   10 % (or 1e-4 absolute). Significance labels must be identical.
tcheck('-suite', 'oracle');
root = bassi.root();
f = fullfile(root, 'tests', 'baseline', 'oracle_lmer_results.csv');
w = fullfile(root, 'tests', 'oracle', 'work', 'oracle_results.csv');
if exist(w, 'file'), f = w; end                                   % freshly computed result, if present
O = read_stats_tables(fullfile(root, 'output', 'tables'));
Q = bassi.read_csv(f); Q.key = dedup_keys(norm_key(Q.figure, Q.panel, Q.comparison));
[in, j] = ismember(O.key, Q.key);
tcheck('oracle has every release test (same names, same families)', all(in) && numel(Q.key) == numel(O.key), ...
    '%d of %d matched; unmatched: %s', sum(in), numel(O.key), strjoin(O.key(~in)', '; '));
o = find(in); j = j(in);
tol = {'estimate', 2e-3; 'se', 2e-3; 't', 2e-3; 'df', 5e-2; 'p', 0.1; 'p_holm', 0.1};
for c = 1:size(tol, 1)
    a = O.(tol{c, 1})(o); b = Q.(tol{c, 1})(j);
    scale = 1e-9 * max(abs(b));
    ok = abs(a - b) <= tol{c, 2} * abs(b) | abs(a - b) <= scale;
    if any(strcmp(tol{c, 1}, {'p', 'p_holm'})), ok = ok | abs(a - b) < 1e-4; end
    bad = find(~ok);
    tcheck(sprintf('%s agrees with lme4/lmerTest (max rel. diff %.1e)', tol{c, 1}, max(reldiff(a, b))), isempty(bad), '%s', ...
        strjoin(arrayfun(@(i) sprintf('%s: %.6g vs %.6g', O.key{o(i)}, a(i), b(i)), bad(1:min(end, 8))', 'uni', 0), '; '));
end
s1 = arrayfun(@bassi.stars, O.p_holm(o), 'uni', 0); s2 = arrayfun(@bassi.stars, Q.p_holm(j), 'uni', 0);
bad = find(~strcmp(s1, s2));
tcheck('significance (Holm) identical to lme4/lmerTest', isempty(bad), '%s', strjoin(strcat(O.key(o(bad)), ': ', s1(bad), ' vs ', s2(bad))', '; '));
end
