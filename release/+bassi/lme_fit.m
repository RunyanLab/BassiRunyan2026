function m = lme_fit(y, X, Z, names, resid_groups)
%LME_FIT  Linear mixed-effects model with independent variance components, fitted by REML.
%
%   y = X*b + sum_k Z{k}*u_k + e,   u_k ~ N(0, s_k^2 I),   e_i ~ N(0, s_e(g_i)^2)
%
%   m = bassi.lme_fit(y, X, Z, names)          one shared residual variance
%   m = bassi.lme_fit(y, X, Z, names, groups)  a residual variance per level of groups
%
%   Z is a cell array of design matrices, one per variance component: an indicator matrix
%   (bassi.zmat) gives a random intercept, an indicator matrix multiplied by a predictor gives an
%   uncorrelated random slope (0 + x | g). Fixed-effect contrasts are tested with bassi.lme_test,
%   which uses Satterthwaite degrees of freedom.
%
%   This is a MATLAB port of the Python code used for the paper's statistics tables. It gives the same
%   estimates, standard errors, df and p values as MATLAB's fitlme(..., 'FitMethod', 'REML') with
%   coefTest(..., 'DFMethod', 'satterthwaite') for these models, and needs no toolbox.
if nargin < 5 || isempty(resid_groups), resid_groups = ones(numel(y), 1); end
y = double(y(:)); X = double(X);
[n, p] = size(X); k = numel(Z);
[~, rg] = bassi.ustable(resid_groups);
G = max(rg);
Zall = zeros(n, 0); col_comp = zeros(1, 0);
for j = 1:k
    Zall = [Zall, double(Z{j})]; %#ok<AGROW>
    col_comp = [col_comp, j * ones(1, size(Z{j}, 2))]; %#ok<AGROW>
end
P = struct('n', {}, 'ZtZ', {}, 'ZtX', {}, 'Zty', {}, 'XtX', {}, 'Xty', {}, 'yty', {});
for g = 1:G
    i = rg == g; Zg = Zall(i, :); Xg = X(i, :); yg = y(i);
    P(g) = struct('n', sum(i), 'ZtZ', Zg' * Zg, 'ZtX', Zg' * Xg, 'Zty', Zg' * yg, ...
                  'XtX', Xg' * Xg, 'Xty', Xg' * yg, 'yty', yg' * yg);
end
m = struct('y', y, 'X', X, 'n', n, 'p', p, 'k', k, 'G', G, 'P', P, 'col_comp', col_comp, 'names', {names});
m.nv = k + G;
% ---- REML fit over log variances: Nelder-Mead from two starts, then a restart from the best point
vy = var(y);
starts = {repmat(log(vy / (k + 1) + 1e-12), 1, k + G), [repmat(log(1e-8), 1, k), repmat(log(vy + 1e-12), 1, G)]};
opt = optimset('TolX', 1e-10, 'TolFun', 1e-12, 'MaxIter', 40000 * G, 'MaxFunEvals', 40000 * G, 'Display', 'off');
best = []; bestf = Inf;
for s = 1:numel(starts)
    th = fminsearch(@(t) negreml_log(m, t), starts{s}, opt);
    f = negreml_log(m, th);
    for rep = 1:20                                   % restart Nelder-Mead until it stops improving
        th2 = fminsearch(@(t) negreml_log(m, t), th, opt); f2 = negreml_log(m, th2);
        if f - f2 < 1e-9, break; end
        th = th2; f = f2;
    end
    if f < bestf, bestf = f; best = th; end
end
m.s2 = exp(best(:))';
m.negreml = bestf;
[m.C, m.b] = bassi.lme_Cb(m, m.s2);
% ---- observed information of the REML criterion in the variance parameters (numerical Hessian)
s2 = m.s2; nv = m.nv; I = zeros(nv);
h = 1e-4 * max(s2, 1e-12);
f = @(s) bassi.lme_negreml(m, max(s, 1e-300));
for i = 1:nv
    for j = 1:nv
        sh = @(a, c) f(s2 + a * h(i) * (1:nv == i) + c * h(j) * (1:nv == j));
        I(i, j) = (sh(1, 1) - sh(1, -1) - sh(-1, 1) + sh(-1, -1)) / (4 * h(i) * h(j));
    end
end
free = s2 > 1e-8 * max(max(s2), 1e-300);
A = zeros(nv);
A(free, free) = pinv(I(free, free));
m.A = A; m.free = free;
m.varcomp = s2;
end

function v = negreml_log(m, th)
if any(th < -40) || any(th > 10), v = 1e300; return; end
try
    v = bassi.lme_negreml(m, exp(th));
    if ~isfinite(v), v = 1e300; end
catch
    v = 1e300;
end
end
