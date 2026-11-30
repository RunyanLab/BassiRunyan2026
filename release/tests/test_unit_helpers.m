function test_unit_helpers()
%TEST_UNIT_HELPERS  Unit tests of the +bassi helpers against brute force, closed forms and known values.
tcheck('-suite', 'unit');

% ---------------- holm
q = bassi.holm([0.01 0.04 0.03 0.005]);
tcheck('holm: textbook example', max(abs(q(:)' - [0.03 0.06 0.06 0.02])) < 1e-12, 'got %s', mat2str(q', 4));
tcheck('holm: capped at 1', all(bassi.holm([0.5 0.6 0.7]) <= 1));
tcheck('holm: single p unchanged', bassi.holm(0.0123) == 0.0123);
p = rand(1, 9) .^ 3; q = bassi.holm(p);
[~, o] = sort(p); tcheck('holm: monotone in p', all(diff(q(o)) >= -1e-15));
tcheck('holm: q >= p', all(q(:) >= p(:) - 1e-15));
q = bassi.holm([0.01 NaN 0.02]);
tcheck('holm: NaN p stays NaN and is not counted (as R p.adjust)', isnan(q(2)) && abs(q(1) - 0.02) < 1e-12 && abs(q(3) - 0.02) < 1e-12, ...
    'holm([0.01 NaN 0.02]) = %s, expected [0.02 NaN 0.02]', mat2str(q', 4));

% ---------------- perm_signflip (exact): brute force over all 2^n sign patterns
for n = [1 2 5 8 11 14]
    d = randn(1, n) + 0.3;
    S = 1 - 2 * (dec2bin(0:2 ^ n - 1, n) == '1');
    ref = mean(abs(S * d(:) / n) >= abs(mean(d)) - 1e-12);
    tcheck(sprintf('perm_signflip: equals brute force (n = %d)', n), abs(bassi.perm_signflip(d) - ref) < 1e-12, ...
        'got %.6g, brute force %.6g', bassi.perm_signflip(d), ref);
end
tcheck('perm_signflip: all positive, n = 5 -> 2/32', abs(bassi.perm_signflip(1:5) - 2 / 32) < 1e-15);
tcheck('perm_signflip: zero mean -> 1', bassi.perm_signflip([1 -1]) == 1);
tcheck('perm_signflip: NaN dropped', bassi.perm_signflip([1 2 NaN 3]) == bassi.perm_signflip([1 2 3]));
tcheck('perm_signflip: empty -> NaN', isnan(bassi.perm_signflip([])));
d = randn(1, 20);
tcheck('perm_signflip: invariant to order and global sign', abs(bassi.perm_signflip(d) - bassi.perm_signflip(-d(end:-1:1))) < 1e-15);

% ---------------- mean_sem
X = [1 2; 3 NaN; 5 6; NaN 8];
[m, s, n] = bassi.mean_sem(X);
tcheck('mean_sem: NaN-aware mean', max(abs(m - [3 16 / 3])) < 1e-12);
tcheck('mean_sem: s.e.m. = std/sqrt(n)', max(abs(s - [std([1 3 5]) / sqrt(3), std([2 6 8]) / sqrt(3)])) < 1e-12);
tcheck('mean_sem: n counts finite values', isequal(n, [3 3]));
[m2, s2] = bassi.mean_sem(X', 2);
tcheck('mean_sem: dim argument', max(abs(m2' - m)) < 1e-12 && max(abs(s2' - s)) < 1e-12);

% ---------------- ustable / zmat
[u, j] = bassi.ustable({'b'; 'a'; 'b'; 'c'; 'a'});
tcheck('ustable: order of first appearance', isequal(u, {'b'; 'a'; 'c'}) && isequal(j(:)', [1 2 1 3 2]));
[u, j] = bassi.ustable([3; 1; 3; 2]);
tcheck('ustable: numeric', isequal(u(:)', [3 1 2]) && isequal(j(:)', [1 2 1 3]));
Z = bassi.zmat({'x'; 'y'; 'x'});
tcheck('zmat: indicator matrix', isequal(Z, [1 0; 0 1; 1 0]));

% ---------------- session_means
[y, g, mo, se] = bassi.session_means([1; 3; NaN; 10; 20; NaN], {'A'; 'A'; 'A'; 'B'; 'B'; 'C'}, ...
    {'m1'; 'm1'; 'm1'; 'm1'; 'm1'; 'm2'}, {'s1'; 's1'; 's1'; 's1'; 's1'; 's2'});
tcheck('session_means: NaN-aware mean per session x group', isequal(y(1:2)', [2 15]) && isnan(y(3)));
tcheck('session_means: labels follow first appearance', isequal(g', {'A', 'B', 'C'}) && isequal(mo', {'m1', 'm1', 'm2'}) && isequal(se', {'s1', 's1', 's2'}));

% ---------------- stars (thresholds as in the tables: * < 0.05, ** < 0.01, *** < 0.001, **** < 1e-4)
pv = [0.2 0.05 0.0499 0.01 0.00999 0.001 0.000999 1e-4 9.99e-5 NaN];
ex = {'n.s.', 'n.s.', '*', '*', '**', '**', '***', '***', '****', ''};
got = arrayfun(@bassi.stars, pv, 'uni', 0);
tcheck('stars: thresholds', isequal(got, ex), 'got %s', strjoin(got, ' | '));

% ---------------- read_csv
f = [tempname() '.csv'];
fid = fopen(f, 'w'); fprintf(fid, 'a,b,name\n1,2.5,x\n3,,"y, with comma"\n4,nan,"say ""hi"""\n'); fclose(fid);
T = bassi.read_csv(f);
tcheck('read_csv: numeric columns', isequal(T.a', [1 3 4]) && T.b(1) == 2.5 && isnan(T.b(2)) && isnan(T.b(3)));
tcheck('read_csv: quoted text with commas and quotes', isequal(T.name', {'x', 'y, with comma', 'say "hi"'}));
fid = fopen(f, 'w'); fprintf(fid, '%s', [char([239 187 191]) 'a,b' char([13 10]) '1,2' char([13 10]) '3,4' char([13 10])]); fclose(fid);
try
    T = bassi.read_csv(f); ok = isfield(T, 'a') && isfield(T, 'b') && isequal(T.b', [2 4]);
    names = strjoin(fieldnames(T)', ',');
catch err
    ok = false; names = err.message;
end
tcheck('read_csv: Windows line endings (CRLF) and byte-order mark', ok, 'fields read: %s', names);
delete(f);

% ---------------- lme_fit / lme_test: balanced one-way random-intercept model, closed form
%   y_ij = mu + a_i + e_ij, a groups of size r: REML gives t = ybar / sqrt(MSA/(a r)) with df = a - 1 (when MSA > MSW)
a = 7; r = 4; mu = 0.8; grp = kron((1:a)', ones(r, 1));
y = mu + kron(randn(a, 1) * 0.7, ones(r, 1)) + randn(a * r, 1) * 0.5;
gm = accumarray(grp, y, [], @mean); MSA = r * sum((gm - mean(y)) .^ 2) / (a - 1);
MSW = sum((y - gm(grp)) .^ 2) / (a * (r - 1));
if MSA > MSW
    labels = arrayfun(@(i) sprintf('g%d', i), grp, 'uni', 0);
    m = bassi.lme_fit(y, ones(a * r, 1), {bassi.zmat(labels)}, {'mu'});
    t = bassi.lme_test(m, 'mu');
    tcheck('lme: estimate = grand mean (balanced)', abs(t.estimate - mean(y)) < 1e-8);
    tcheck('lme: SE = sqrt(MSA / N) (balanced)', reldiff(t.se, sqrt(MSA / (a * r))) < 1e-4, 'se %.8g vs %.8g', t.se, sqrt(MSA / (a * r)));
    tcheck('lme: Satterthwaite df = groups - 1 (balanced)', abs(t.df - (a - 1)) < 1e-3, 'df %.6g vs %d', t.df, a - 1);
    tcheck('lme: variance components = ANOVA estimators', reldiff(m.s2(1), (MSA - MSW) / r) < 1e-4 && reldiff(m.s2(2), MSW) < 1e-4);
    pt = betainc((a - 1) / ((a - 1) + t.t ^ 2), (a - 1) / 2, 0.5);
    tcheck('lme: two-sided t p value', reldiff(t.p, pt) < 1e-3);
else
    tcheck('lme: closed-form balanced checks', 'skip', 'simulated MSA <= MSW');
end
% ordinary least squares limit: no random effects
X = [ones(30, 1) (1:30)']; y = X * [1; 0.2] + randn(30, 1);
m = bassi.lme_fit(y, X, {}, {'b0', 'b1'});
b = X \ y; res = y - X * b; s2 = res' * res / 28; se = sqrt(s2 * [0 1] * inv(X' * X) * [0; 1]);
t = bassi.lme_test(m, 'b1');
tcheck('lme: no random effects = OLS (estimate, SE)', abs(t.estimate - b(2)) < 1e-8 && reldiff(t.se, se) < 1e-4);
tcheck('lme: no random effects -> df = n - p', abs(t.df - 28) < 1e-2, 'df %.6g', t.df);
t2 = bassi.lme_test(m, {'b1', 'b0'});
tcheck('lme_test: {a, b} contrast = a - b', abs(t2.estimate - (b(2) - b(1))) < 1e-8);
end
