function make_statistics_tables()
%MAKE_STATISTICS_TABLES  Recompute all statistics and write them as CSV tables to output/tables/.
%   One CSV per figure group (fig1, fig2, fig3, ed). Delete output/stats/ to force recomputation
%   (otherwise cached results are reused). Run compare_with_reference afterwards to check the
%   numbers against the Extended Data statistics tables in reference/.
setup();
outdir = fullfile(bassi.root(), 'output', 'tables');
if ~exist(outdir, 'dir'), mkdir(outdir); end
for w = {'fig1', 'fig2', 'fig3', 'ed'}
    rows = bassi.get_stats(w{1});
    f = fullfile(outdir, ['statistics_' w{1} '.csv']);
    write_rows(rows, f);
    fprintf('  wrote %s (%d tests)\n', f, numel(rows));
end
end

function write_rows(rows, f)
cols = {'table', 'figure', 'panel', 'measure', 'comparison', 'model', 'n', 'sessions', 'mice', ...
        'estimate', 'se', 'df', 't', 'p', 'p_holm', 'family', 'perm_p', 'perm_p_holm', 'note'};
fid = fopen(f, 'w');
fprintf(fid, '%s\n', strjoin(cols, ','));
for i = 1:numel(rows)
    c = cell(1, numel(cols));
    for j = 1:numel(cols)
        v = rows(i).(cols{j});
        if ischar(v)
            c{j} = ['"' strrep(v, '"', '""') '"'];
        elseif isempty(v) || (isscalar(v) && isnan(v))
            c{j} = '';
        elseif v == round(v) && abs(v) < 1e6
            c{j} = sprintf('%d', v);
        else
            c{j} = sprintf('%.6g', v);
        end
    end
    fprintf(fid, '%s\n', strjoin(c, ','));
end
fclose(fid);
end
