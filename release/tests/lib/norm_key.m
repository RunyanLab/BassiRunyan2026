function k = norm_key(varargin)
%NORM_KEY  Normalised 'figure|panel|comparison' key (minus sign / en dash -> '-', capital delta -> 'delta ',
%   whitespace collapsed, lower case). Same rule as compare_with_reference.m.
k = strcat(varargin{1}, '|', varargin{2});
for i = 3:nargin, k = strcat(k, '|', varargin{i}); end
if exist('OCTAVE_VERSION', 'builtin')
    u = {char([226 136 146]), char([226 128 147]), char([206 148])};
else
    u = {char(8722), char(8211), char(916)};
end
k = strrep(strrep(strrep(k, u{1}, '-'), u{2}, '-'), u{3}, 'delta ');
k = lower(regexprep(regexprep(k, '\s+', ' '), ' \| ', '|'));
end
