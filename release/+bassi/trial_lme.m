function r = trial_lme(y, x, mouse, session, covariate)
%TRIAL_LME  Trial-level slope: y ~ x [+ covariate] + (1|mouse) + (1|session) + (0+x|mouse) + (0+x|session).
%   Returns the test of the slope of x (estimate, se, df, t, p).
n = numel(y);
X = [ones(n, 1) x(:)];
if nargin > 4 && ~isempty(covariate), X = [X covariate(:)]; end
Zm = bassi.zmat(mouse); Zs = bassi.zmat(session);
m = bassi.lme_fit(y(:), X, {Zm, Zs, Zm .* x(:), Zs .* x(:)}, {'intercept', 'x', 'cov'});
c = zeros(size(X, 2), 1); c(2) = 1;
r = bassi.lme_test(m, c);
end
