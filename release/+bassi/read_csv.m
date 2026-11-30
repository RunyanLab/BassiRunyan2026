function T = read_csv(fname)
%READ_CSV  Read a comma-separated file with a header row into a struct of columns.
%   T = bassi.read_csv(file) returns a scalar struct; each field is a column vector
%   (double if every non-empty entry is numeric, otherwise a cell array of strings).
%   Works in MATLAB and GNU Octave without toolboxes. Quoted fields may contain commas
%   (but not line breaks).
fid = fopen(fname, 'r', 'n', 'UTF-8');
if fid < 0, error('bassi:read_csv', 'Cannot open %s', fname); end
c = onCleanup(@() fclose(fid));
hdr = fgetl(fid);
if numel(hdr) >= 1 && double(hdr(1)) == 65279, hdr = hdr(2:end); end   % byte-order mark (MATLAB)
if numel(hdr) >= 3 && isequal(double(hdr(1:3)), [239 187 191]), hdr = hdr(4:end); end   % (Octave)
names = split_line(hdr);
body = fread(fid, Inf, '*char')';
if ~any(body == '"')                                   % fast path: no quoted fields
    fmt = repmat('%s', 1, numel(names));
    C = textscan(body, fmt, 'Delimiter', ',', 'EndOfLine', '\n', 'ReturnOnError', false);
else                                                   % quoted fields: parse line by line
    lines = regexp(body, '\r?\n', 'split'); lines = lines(~cellfun(@isempty, lines));
    V = cell(numel(lines), numel(names)); V(:) = {''};
    for i = 1:numel(lines)
        v = split_line(lines{i}); V(i, 1:numel(v)) = v;
    end
    C = num2cell(V, 1);
end
T = struct();
for j = 1:numel(names)
    col = C{j};
    col = regexprep(col, '^"|"$', ''); col = strrep(col, '""', '"');
    col = regexprep(col, '\r$', '');
    num = str2double(col);
    isnum = all(~isnan(num) | cellfun(@isempty, col) | strcmpi(col, 'nan'));
    f = matlab.lang.makeValidName(names{j});
    if isnum
        T.(f) = num;
    else
        T.(f) = col;
    end
end
end

function v = split_line(s)
% Split one CSV line at commas outside double quotes.
v = regexp(s, '("([^"]|"")*"|[^,]*)(,|$)', 'tokens');
v = cellfun(@(t) strtrim(t{1}), v, 'uni', 0);
if numel(v) > 1 && isempty(v{end}) && (isempty(s) || s(end) ~= ','), v = v(1:end - 1); end
end
