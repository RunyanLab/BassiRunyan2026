function O = read_stats_tables(dirname)
%READ_STATS_TABLES  Concatenate statistics_{fig1,fig2,fig3,ed}.csv from a folder into one struct of columns.
O = [];
for w = {'fig1', 'fig2', 'fig3', 'ed'}
    T = bassi.read_csv(fullfile(dirname, ['statistics_' w{1} '.csv']));
    if isempty(O), O = T; else, for f = fieldnames(O)', O.(f{1}) = [O.(f{1}); T.(f{1})]; end, end
end
O.key = dedup_keys(norm_key(O.figure, O.panel, O.comparison));
end
