function p = perm_signflip(d)
%PERM_SIGNFLIP  Exact paired sign-flip permutation test (two-sided), statistic = mean(d).
%   All 2^n sign patterns are enumerated (meet-in-the-middle), ties counted:
%   p = #{patterns with |mean| >= |observed mean|} / 2^n.
d = double(d); d = d(isfinite(d)); d = d(:)'; n = numel(d);
if n == 0, p = NaN; return; end
obs = abs(mean(d)) - 1e-12;
n1 = floor(n / 2);
a = signsums(d(1:n1)); b = sort(signsums(d(n1 + 1:end)));
cnt = 0; chunk = 1024;
for i = 1:chunk:numel(a)
    ai = a(i:min(i + chunk - 1, numel(a)));
    hi = sum(b(:)' >= (n * obs - ai(:)), 2);          % a + b >= n*obs
    lo = sum(b(:)' <= (-n * obs - ai(:)), 2);         % a + b <= -n*obs
    if obs <= 0, hi = numel(b) * ones(size(hi)); lo = 0 * lo; end
    cnt = cnt + sum(hi + lo);
end
p = cnt / 2 ^ n;
end

function s = signsums(x)
k = numel(x);
if k == 0, s = 0; return; end
S = 1 - 2 * double(dec2bin(0:2 ^ k - 1, k) == '1');    % all sign patterns
s = S * x(:);
end
