function make_baseline(confirm)
%MAKE_BASELINE  Freeze the current outputs as the regression baseline (tests/baseline/).
%   make_baseline('confirm')
%   Only do this after a change has been reviewed and accepted: from then on run_tests compares against the
%   new baseline. Writes statistics_*.csv (from output/tables), data_manifest.csv (SHA-256 of every file in
%   data/), figure_fingerprints.csv (content of every figure) and platform.txt. Recomputes the statistics
%   from scratch first. The oracle baseline (oracle_lmer_results.csv) is refreshed separately (tests/README.md).
if nargin < 1 || ~strcmp(confirm, 'confirm')
    error('make_baseline:confirm', 'This overwrites tests/baseline. Call make_baseline(''confirm'').');
end
here = fileparts(mfilename('fullpath')); root = fileparts(here);
addpath(root); setup(); addpath(here, fullfile(here, 'lib'));
bd = fullfile(here, 'baseline'); if ~exist(bd, 'dir'), mkdir(bd); end
sd = fullfile(root, 'output', 'stats'); if exist(sd, 'dir'), rmdir(sd, 's'); end
make_statistics_tables();
for w = {'fig1', 'fig2', 'fig3', 'ed'}
    copyfile(fullfile(root, 'output', 'tables', ['statistics_' w{1} '.csv']), fullfile(bd, ['statistics_' w{1} '.csv']));
end
% data manifest
files = data_files(fullfile(root, 'data'), '');
fid = fopen(fullfile(bd, 'data_manifest.csv'), 'w'); fprintf(fid, 'file,bytes,sha256\n');
for i = 1:numel(files)
    f = fullfile(root, 'data', files{i}); d = dir(f);
    fprintf(fid, '%s,%d,%s\n', files{i}, d.bytes, file_sha256(f));
end
fclose(fid);
% figure fingerprints
names = {'fig1', 'fig2', 'fig3', 'ed2', 'ed3', 'ed4', 'ed5', 'ed6', 'ed7', 'ed8', 'ed9'};
fid = fopen(fullfile(bd, 'figure_fingerprints.csv'), 'w');
fprintf(fid, 'figure,panel,n_line,n_patch,n_image,sum_line_y,sum_patch_y,sum_image,stars\n');
for i = 1:numel(names)
    C = capture_figure(names{i}, root);
    if ~isempty(C.err) || isempty(C.F), error('make_baseline:fig', '%s failed: %s', names{i}, C.err); end
    F = C.F(end);
    for a = 1:numel(F.axes)
        A = F.axes(a);
        fprintf(fid, '%s,%d,%d,%d,%d,%.15g,%.15g,%.15g,%s\n', names{i}, a, A.n_line, A.n_patch, A.n_image, A.sum_line_y, A.sum_patch_y, A.sum_image, A.stars);
    end
end
fclose(fid);
if exist('OCTAVE_VERSION', 'builtin'), p = ['Octave ' OCTAVE_VERSION]; else, p = ['MATLAB ' version]; end
fid = fopen(fullfile(bd, 'platform.txt'), 'w'); fprintf(fid, '%s\n', p); fclose(fid);
fprintf('Baseline written to %s (%s)\n', bd, p);
end

function f = data_files(d, rel)
f = {}; L = dir(d);
for i = 1:numel(L)
    if L(i).name(1) == '.', continue; end
    r = L(i).name; if ~isempty(rel), r = [rel '/' r]; end
    if L(i).isdir, f = [f, data_files(fullfile(d, L(i).name), r)]; else, f{end + 1} = r; end %#ok<AGROW>
end
f = sort(f);
end
