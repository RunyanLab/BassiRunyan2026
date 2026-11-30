function ax = panel(fig, pos_cm, letter, title_str)
%PANEL  Axes at a position in centimetres [left bottom width height] from the lower-left corner,
%   with an optional bold panel letter and title.
figure(fig);
ax = axes('Units', 'centimeters', 'Position', pos_cm);
bassi.style(ax);
hold(ax, 'on');
if nargin >= 3 && ~isempty(letter)
    % letter 1.1 cm left of and just above the axes, in the axes' own normalised units
    text(ax, -1.1 / pos_cm(3), 1 + 0.15 / pos_cm(4), letter, 'Units', 'normalized', 'FontWeight', 'bold', ...
        'FontSize', 10, 'FontName', 'Arial', 'VerticalAlignment', 'bottom', 'Clipping', 'off');
end
if nargin >= 4 && ~isempty(title_str)
    title(ax, title_str, 'FontWeight', 'normal', 'FontSize', 7);
end
end
