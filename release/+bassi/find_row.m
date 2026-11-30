function r = find_row(rows, panel, comparison, measure)
%FIND_ROW  Look up a test result by panel and comparison (and optionally measure substring).
k = strcmp({rows.panel}, panel) & strcmp({rows.comparison}, comparison);
if nargin > 3, k = k & ~cellfun(@isempty, strfind({rows.measure}, measure)); end
i = find(k, 1);
if isempty(i), error('bassi:find_row', 'No result for %s / %s', panel, comparison); end
r = rows(i);
end
