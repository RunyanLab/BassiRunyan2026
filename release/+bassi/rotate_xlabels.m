function rotate_xlabels(ax, angle)
%ROTATE_XLABELS  Rotate x tick labels (MATLAB and Octave).
if nargin < 2, angle = 45; end
try, set(ax, 'XTickLabelRotation', angle); catch, end
end
