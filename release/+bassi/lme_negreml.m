function v = lme_negreml(m, s2)
%LME_NEGREML  Negative restricted log-likelihood (up to a constant) at variances s2.
[logdetV, XVX, XVy, yVy] = bassi.private_parts(m, s2);
b = XVX \ XVy;
[R, flag] = chol(XVX);
if flag ~= 0, v = Inf; return; end
v = 0.5 * (logdetV + 2 * sum(log(diag(R))) + (yVy - b' * XVy));
end
