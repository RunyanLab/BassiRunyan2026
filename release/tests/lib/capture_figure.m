function C = capture_figure(nm, root)
%CAPTURE_FIGURE  fig_capture in this session (MATLAB) or in a fresh Octave session (Octave's Qt renderer reuses
%   the size of an earlier figure in the same session; the README asks Octave users to draw each figure separately).
if exist('OCTAVE_VERSION', 'builtin')
    mf = [tempname() '.mat'];
    exe = fullfile(OCTAVE_HOME, 'bin', 'octave');
    cmd = sprintf('"%s" --no-gui --quiet --eval "addpath(''%s''); setup(); addpath(''%s'', ''%s''); fig_capture(''%s'', ''%s'');"', ...
        exe, root, fullfile(root, 'tests'), fullfile(root, 'tests', 'lib'), nm, mf);
    [status, out] = system(cmd);
    if exist(mf, 'file'), S = load(mf); C = S.C; delete(mf);
    else, C = struct('err', sprintf('child Octave failed (status %d): %s', status, strtrim(out)), 'warn', '', 'wid', '', 'F', []); end
else
    C = fig_capture(nm);
end
end
