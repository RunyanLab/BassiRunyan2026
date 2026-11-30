function r = lme_test(m, c)
%LME_TEST  t test of the fixed-effect contrast c'*b with Satterthwaite degrees of freedom.
%   r = bassi.lme_test(m, c) returns a struct with estimate, se, t, df, p (two-sided).
%   c may also be the name of a coefficient (m.names) or a two-element cell {a, b} for a - b.
if ischar(c)
    c = double(strcmp(m.names, c));
elseif iscell(c)
    c = double(strcmp(m.names, c{1})) - double(strcmp(m.names, c{2}));
end
c = c(:);
v = c' * m.C * c; est = c' * m.b;
g = zeros(m.nv, 1);
for i = 1:m.nv
    s = m.s2; h = 1e-6 * max(s(i), 1e-10); s(i) = s(i) + h;
    Ch = bassi.lme_Cb(m, s);
    g(i) = (c' * Ch * c - v) / h;
end
den = g' * m.A * g;
if den > 0, df = 2 * v ^ 2 / den; else, df = m.n - m.p; end
t = est / sqrt(v);
p = betainc(df / (df + t ^ 2), df / 2, 0.5);   % two-sided t-distribution p value
r = struct('estimate', est, 'se', sqrt(v), 't', t, 'df', df, 'p', p);
end
