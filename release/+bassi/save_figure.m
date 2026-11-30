function save_figure(fig, name, varargin)
%SAVE_FIGURE  Write output/figures/<name>.pdf and .png.
%   bassi.save_figure(fig, name)            vector PDF (MATLAB) + 300-dpi PNG
%   bassi.save_figure(fig, name, 'raster')  PDF rendered as a 600-dpi image: use for figures with large
%                                           heatmaps (vector export of large images drops rows).
%   In GNU Octave only the PNG is written.
d = fullfile(bassi.root(), 'output', 'figures');
if ~exist(d, 'dir'), mkdir(d); end
raster = any(strcmpi(varargin, 'raster'));
if exist('OCTAVE_VERSION', 'builtin')
    set(fig, 'Visible', 'on'); drawnow;   % Octave (qt): otherwise the size of an earlier figure may be reused
    print(fig, fullfile(d, [name '.png']), '-dpng', '-r300');
    fprintf('  wrote output/figures/%s.png\n', name);
    return
end
if raster
    exportgraphics(fig, fullfile(d, [name '.pdf']), 'ContentType', 'image', 'Resolution', 600);
else
    exportgraphics(fig, fullfile(d, [name '.pdf']), 'ContentType', 'vector');
end
exportgraphics(fig, fullfile(d, [name '.png']), 'Resolution', 300);
fprintf('  wrote output/figures/%s.pdf / .png\n', name);
end
