function placeholder(fig, pos_cm, letter, txt)
%PLACEHOLDER  Empty frame for a schematic or image panel that is not generated from data.
ax = bassi.panel(fig, pos_cm, letter);
axis(ax, 'off');
rectangle(ax, 'Position', [0 0 1 1], 'EdgeColor', [0.8 0.8 0.8], 'LineStyle', '--');
text(ax, 0.5, 0.5, txt, 'HorizontalAlignment', 'center', 'FontSize', 6, 'Color', [0.5 0.5 0.5], 'FontName', 'Arial');
xlim(ax, [0 1]); ylim(ax, [0 1]);
end
