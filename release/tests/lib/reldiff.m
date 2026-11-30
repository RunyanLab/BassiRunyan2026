function d = reldiff(a, b, floor_)
%RELDIFF  |a - b| / max(|b|, floor_), elementwise; 0 where both are NaN, Inf where only one is.
if nargin < 3, floor_ = 1e-12; end
a = double(a); b = double(b);
d = abs(a - b) ./ max(abs(b), floor_);
both = isnan(a) & isnan(b); one = xor(isnan(a), isnan(b));
d(both) = 0; d(one) = Inf;
end
