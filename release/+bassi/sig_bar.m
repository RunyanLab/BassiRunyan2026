function sig_bar(ax, x1, x2, y, label, color)
%SIG_BAR  Horizontal bracket line with a significance label above it.
if nargin < 6, color = [0 0 0]; end
if isempty(label) || strcmp(label, 'n.s.') && nargin >= 5 && false, return; end
plot(ax, [x1 x2], [y y], '-', 'Color', color, 'LineWidth', 0.5);
text(ax, (x1 + x2) / 2, y, label, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
    'FontSize', 7, 'Color', color, 'FontName', 'Arial');
end
