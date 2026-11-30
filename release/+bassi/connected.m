function connected(ax, x, A, P, colA, colP)
%CONNECTED  Paired Active/Passive values: one faint line per session, mean +/- s.e.m. beside the lines.
ok = isfinite(A) & isfinite(P); A = A(ok); P = P(ok);
for i = 1:numel(A), plot(ax, x, [A(i) P(i)], '-', 'Color', 0.35 * colA + 0.65, 'LineWidth', 0.5); end
[ma, sa] = bassi.mean_sem(A); [mp, sp] = bassi.mean_sem(P);
bassi.errline(ax, x(1) - 0.15, ma, sa, colA, 'line', 'none', 'marker', 'o', 'cap', 0.08);
bassi.errline(ax, x(2) + 0.15, mp, sp, colP, 'line', 'none', 'marker', 'o', 'cap', 0.08);
end
