function out = tcheck(name, ok, varargin)
%TCHECK  Record one test check (used by the tests/test_*.m files).
%   tcheck('-reset')              clear the record
%   tcheck('-suite', name)        set the current suite name (shown in the report)
%   tcheck(name, ok, fmt, ...)    record a check; fmt/... describe the failure (printed only if ~ok)
%   tcheck(name, 'skip'|'warn', why)  record a skipped check or a non-blocking warning
%   R = tcheck('-get')            struct array: suite, name, status ('pass'|'FAIL'|'warn'|'skip'), msg
persistent R suite
if isempty(suite), suite = ''; end
if isempty(R), R = struct('suite', {}, 'name', {}, 'status', {}, 'msg', {}); end
switch name
    case '-reset', R = R([]); suite = ''; return
    case '-suite', suite = ok; return
    case '-get', out = R; return
end
msg = '';
if ischar(ok) && any(strcmp(ok, {'skip', 'warn'}))
    st = ok; if ~isempty(varargin), msg = varargin{1}; end
else
    ok = all(logical(ok(:)));
    if ok, st = 'pass'; else, st = 'FAIL'; end
    if ~ok && ~isempty(varargin), msg = sprintf(varargin{:}); end
end
R(end + 1) = struct('suite', suite, 'name', name, 'status', st, 'msg', msg);
if ~strcmp(st, 'pass')
    fprintf('    %-4s %s%s\n', st, name, ifelse(isempty(msg), '', [': ' msg]));
end
end

function v = ifelse(c, a, b)
if c, v = a; else, v = b; end
end
