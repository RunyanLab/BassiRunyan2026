function [C, b] = lme_Cb(m, s2)
%LME_CB  Covariance of the fixed effects (C) and their GLS estimate (b) at variances s2.
[~, XVX, XVy] = bassi.private_parts(m, s2);
C = inv(XVX); b = C * XVy;
end
