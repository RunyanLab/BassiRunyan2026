function style(ax, fontsize)
%STYLE  Common axis style (7-pt Arial, ticks out, no box).
if nargin < 1 || isempty(ax), ax = gca; end
if nargin < 2, fontsize = 7; end
set(ax, 'FontName', 'Arial', 'FontSize', fontsize, 'TickDir', 'out', 'Box', 'off', ...
    'LineWidth', 0.5, 'Color', 'none');
try, set(ax, 'TickLength', [0.02 0.02]); catch, end
end
