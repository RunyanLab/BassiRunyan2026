function rows = get_stats(which)
%GET_STATS  Statistics for one figure ('fig1', 'fig2', 'fig3', 'ed2', ...), cached in output/stats/.
%   Figures take their significance stars from these results, so figures and tables always agree.
d = fullfile(bassi.root(), 'output', 'stats');
f = fullfile(d, ['stats_' which '.mat']);
if exist(f, 'file')
    S = load(f); rows = S.rows; return;
end
if ~exist(d, 'dir'), mkdir(d); end
fprintf('  computing statistics for %s ...\n', which);
rows = feval(['stats_' which]); %#ok<NASGU>
save(f, 'rows');
end
