function [logdetV, XVX, XVy, yVy] = private_parts(m, s2)
%PRIVATE_PARTS  V^-1 quantities via the Woodbury identity (used by bassi.lme_fit / bassi.lme_test).
k = m.k; w = 1 ./ s2(k + 1:end);
P = m.P;
ZRZ = 0; ZRX = 0; ZRy = 0; XRX = 0; XRy = 0; yRy = 0; logdetR = 0;
for g = 1:numel(P)
    ZRZ = ZRZ + w(g) * P(g).ZtZ; ZRX = ZRX + w(g) * P(g).ZtX; ZRy = ZRy + w(g) * P(g).Zty;
    XRX = XRX + w(g) * P(g).XtX; XRy = XRy + w(g) * P(g).Xty; yRy = yRy + w(g) * P(g).yty;
    logdetR = logdetR + P(g).n * log(s2(k + g));
end
if k > 0
    gv = s2(m.col_comp); d = sqrt(max(gv(:), 0));
    M = eye(numel(d)) + (d * d') .* ZRZ;
    L = chol(M, 'lower');
    logdetV = logdetR + 2 * sum(log(diag(L)));
    U = L \ (d .* ZRX); u = L \ (d .* ZRy);
    XVX = XRX - U' * U; XVy = XRy - U' * u; yVy = yRy - u' * u;
else
    logdetV = logdetR; XVX = XRX; XVy = XRy; yVy = yRy;
end
end
