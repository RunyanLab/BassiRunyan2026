function q = holm(p)
%HOLM  Holm-Bonferroni adjusted p values.
p = p(:); n = numel(p); [ps, o] = sort(p); q = zeros(n, 1); run = 0;
for r = 1:n
    run = max(run, min(1, (n - r + 1) * ps(r)));
    q(o(r)) = run;
end
end
