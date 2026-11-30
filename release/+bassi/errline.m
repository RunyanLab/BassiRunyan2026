function errline(ax, x, m, s, color, varargin)
%ERRLINE  Line through means with vertical s.e.m. bars (portable replacement for errorbar).
%   bassi.errline(ax, x, m, s, color, 'marker', 'o', 'line', '-', 'cap', 0.05)
o = struct('marker', 'none', 'line', '-', 'cap', 0, 'lw', 1, 'ms', 3);
for i = 1:2:numel(varargin), o.(varargin{i}) = varargin{i + 1}; end
x = x(:)'; m = m(:)'; s = s(:)';
if ~strcmp(o.line, 'none'), plot(ax, x, m, o.line, 'Color', color, 'LineWidth', o.lw); end
for i = 1:numel(x)
    plot(ax, [x(i) x(i)], m(i) + [-s(i) s(i)], '-', 'Color', color, 'LineWidth', 0.75);
    if o.cap > 0
        plot(ax, x(i) + [-o.cap o.cap], (m(i) - s(i)) * [1 1], '-', 'Color', color, 'LineWidth', 0.75);
        plot(ax, x(i) + [-o.cap o.cap], (m(i) + s(i)) * [1 1], '-', 'Color', color, 'LineWidth', 0.75);
    end
end
if ~strcmp(o.marker, 'none')
    plot(ax, x, m, o.marker, 'Color', color, 'MarkerFaceColor', color, 'MarkerSize', o.ms, 'LineStyle', 'none');
end
end
