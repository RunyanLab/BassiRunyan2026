function h = shaded(ax, x, m, s, color, alpha)
%SHADED  Mean line with a shaded band (m +/- s).
if nargin < 6, alpha = 0.3; end
x = x(:)'; m = m(:)'; s = s(:)';
ok = isfinite(m) & isfinite(s);
x = x(ok); m = m(ok); s = s(ok);
fill(ax, [x fliplr(x)], [m - s fliplr(m + s)], color, 'EdgeColor', 'none', 'FaceAlpha', alpha);
h = plot(ax, x, m, '-', 'Color', color, 'LineWidth', 1);
end
