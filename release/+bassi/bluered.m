function c = bluered(n)
%BLUERED  Diverging blue-white-red colour map (used for modulation-index heatmaps).
if nargin < 1, n = 256; end
h = floor(n / 2);
c = [[linspace(0, 1, h)' linspace(0, 1, h)' ones(h, 1)]; [ones(n - h, 1) linspace(1, 0, n - h)' linspace(1, 0, n - h)']];
end
