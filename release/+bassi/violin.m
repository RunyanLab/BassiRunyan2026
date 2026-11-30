function violin(ax, x, v, color, width)
%VIOLIN  Kernel-density violin with the median (white dot) and interquartile range (black bar).
if nargin < 5, width = 0.4; end
v = v(isfinite(v)); v = v(:);
if numel(v) < 2, return; end
bw = 1.06 * std(v) * numel(v) ^ (-1 / 5);              % Silverman bandwidth
yi = linspace(min(v), max(v), 200)';
f = mean(exp(-0.5 * ((yi - v') / bw) .^ 2), 2) / (bw * sqrt(2 * pi));
f = f / max(f) * width;
fill(ax, [x - f; flipud(x + f)], [yi; flipud(yi)], color, 'EdgeColor', color, 'FaceAlpha', 0.5, 'LineWidth', 0.5);
q = prctile_(v, [25 50 75]);
plot(ax, [x x], q([1 3]), 'k-', 'LineWidth', 2);
plot(ax, x, q(2), 'o', 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k', 'MarkerSize', 4);
end

function q = prctile_(v, p)
v = sort(v); n = numel(v);
q = interp1((0.5:n) / n * 100, v, min(max(p, 50 / n), 100 - 50 / n));   % same definition as prctile
end
