function [m, s, n] = mean_sem(X, dim)
%MEAN_SEM  Mean and s.e.m. ignoring NaN (default along dim 1).
if nargin < 2, dim = 1; end
n = sum(isfinite(X), dim);
X2 = X; X2(~isfinite(X2)) = 0;
m = sum(X2, dim) ./ n;
d = X - m; d(~isfinite(d)) = 0;
s = sqrt(sum(d .^ 2, dim) ./ max(n - 1, 1)) ./ sqrt(n);
end
