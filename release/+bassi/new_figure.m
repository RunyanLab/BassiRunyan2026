function fig = new_figure(name, width_cm, height_cm)
%NEW_FIGURE  Blank white figure of a given size in centimetres.
fig = figure('Name', name, 'Color', 'w', 'Units', 'centimeters', ...
    'Position', [1 1 width_cm height_cm], 'PaperUnits', 'centimeters', ...
    'PaperSize', [width_cm height_cm], 'PaperPosition', [0 0 width_cm height_cm], 'Visible', 'off');
if exist('OCTAVE_VERSION', 'builtin'), drawnow; end   % Octave: apply the figure size before axes are placed
end
