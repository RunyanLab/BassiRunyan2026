function cb = colorbar_ticks(ax, ticks, label)
%COLORBAR_TICKS  Colour bar with given ticks (works in MATLAB and Octave).
cb = colorbar(ax);
try, set(cb, 'Ticks', ticks); catch, set(cb, 'YTick', ticks); end
set(cb, 'FontSize', 6);
if nargin > 2 && ~isempty(label)
    try, ylabel(cb, label, 'FontSize', 6); catch, end
end
end
