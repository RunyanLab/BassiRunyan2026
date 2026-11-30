function pie_chart(ax, frac, cols)
%PIE_CHART  Pie chart drawn from wedges (portable; starts at 12 o'clock, clockwise).
frac = frac(:)' / sum(frac); a0 = pi / 2;
for i = 1:numel(frac)
    a = linspace(a0, a0 - 2 * pi * frac(i), max(2, ceil(100 * frac(i))));
    fill(ax, [0 cos(a)], [0 sin(a)], cols{i}, 'EdgeColor', 'w');
    a0 = a(end);
end
axis(ax, 'equal'); axis(ax, 'off');
end
