function C = fig_capture(nm, outfile)
%FIG_CAPTURE  Draw one figure ('fig1'..'fig3', 'ed2'..'ed9'), fingerprint it (fig_record) and report errors/warnings.
%   C = fig_capture(nm)            in this session
%   fig_capture(nm, outfile)       also save C to a MAT file (used to run each figure in a fresh Octave session)
if strncmp(nm, 'ed', 2), call = @() extended_data(str2double(nm(3:end))); else, call = str2func(nm); end
old = get(0, 'DefaultFigureCloseRequestFcn');
set(0, 'DefaultFigureCloseRequestFcn', @(h, varargin) fig_record(h));
fig_record('-reset'); lastwarn('');
try
    call(); err = '';
catch e
    err = e.message;
end
[w, wid] = lastwarn();
set(0, 'DefaultFigureCloseRequestFcn', old);
F = fig_record('-get');
C = struct('err', err, 'warn', w, 'wid', wid, 'F', {F});
if nargin > 1, save('-v7', outfile, 'C'); end
end
