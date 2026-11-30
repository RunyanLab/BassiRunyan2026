function results = run_tests(varargin)
%RUN_TESTS  Regression tests for the release (MATLAB R2020a+ or GNU Octave 8+; no toolboxes).
%
%   cd <repository>; addpath tests; run_tests            full run: statistics recomputed from data/ (cache
%                                                         deleted), figures drawn, all suites
%   run_tests('cached')    reuse output/stats/ instead of recomputing (fast; NOT a regression test of the
%                          statistics code, because cached results hide code changes)
%   run_tests('nofigures') skip the figure suite
%   run_tests('suites', {'unit', 'data'})   run only some suites:
%       unit       +bassi helpers vs brute force / closed forms
%       data       data/ unchanged (SHA-256 manifest), consistency across files, counts in the paper
%       reference  every test vs the published Extended Data Tables 1-3 (all columns)
%       oracle     every test vs an independent Python + R (lme4/lmerTest) implementation
%       golden     statistics tables vs the frozen baseline (tests/baseline/)
%       figures    figures run, write PNGs, draw the same content as the baseline, no text off the page
%       hygiene    self-contained: no absolute paths, no stray files, all data files used and documented
%
%   Writes output/tests/test_report.txt. Returns a struct array (suite, name, status, msg).
%   Status: pass | FAIL (regression or defect) | warn (known, documented difference) | skip.
o = struct('cached', false, 'nofigures', false, 'suites', {{'unit', 'data', 'reference', 'oracle', 'golden', 'figures', 'hygiene'}});
i = 1;
while i <= numel(varargin)
    switch varargin{i}
        case 'cached', o.cached = true;
        case 'nofigures', o.nofigures = true;
        case 'suites', o.suites = varargin{i + 1}; i = i + 1;
        otherwise, error('run_tests:arg', 'Unknown option %s', varargin{i});
    end
    i = i + 1;
end
here = fileparts(mfilename('fullpath')); root = fileparts(here);
addpath(root); setup(); addpath(here, fullfile(here, 'lib'));
if exist('OCTAVE_VERSION', 'builtin'), rand('seed', 3); randn('seed', 3); else, rng(3); end %#ok<RAND>  % unit tests draw random inputs
tcheck('-reset'); t0 = tic;
needs_stats = any(ismember(o.suites, {'reference', 'oracle', 'golden', 'figures'}));
if needs_stats
    sd = fullfile(root, 'output', 'stats');
    if ~o.cached && exist(sd, 'dir')
        fprintf('Deleting cached statistics (output/stats) so everything is recomputed from data/ ...\n');
        rmdir(sd, 's');
    end
    fprintf('Computing statistics tables ...\n');
    make_statistics_tables();
end
suites = struct('unit', @test_unit_helpers, 'data', @test_data_integrity, 'reference', @test_reference_tables, ...
    'oracle', @test_oracle_lmer, 'golden', @test_golden_master, 'figures', @test_figures, 'hygiene', @test_code_hygiene);
for s = o.suites
    if strcmp(s{1}, 'figures') && o.nofigures, continue; end
    fprintf('\n== %s\n', s{1});
    try
        suites.(s{1})();
    catch err
        tcheck('-suite', s{1}); tcheck([s{1} ': suite ran to the end'], false, '%s (%s line %d)', err.message, err.stack(1).name, err.stack(1).line);
    end
end
results = tcheck('-get');
st = {results.status};
summary = sprintf('%d checks: %d pass, %d FAIL, %d warn, %d skip (%.0f s, %s)', numel(st), sum(strcmp(st, 'pass')), ...
    sum(strcmp(st, 'FAIL')), sum(strcmp(st, 'warn')), sum(strcmp(st, 'skip')), toc(t0), platform());
fprintf('\n%s\n', summary);
od = fullfile(root, 'output', 'tests'); if ~exist(od, 'dir'), mkdir(od); end
fid = fopen(fullfile(od, 'test_report.txt'), 'w');
fprintf(fid, 'Regression tests, %s\n%s\n\n', datestr(now, 'yyyy-mm-dd HH:MM'), summary);
for k = {'FAIL', 'warn', 'skip', 'pass'}
    r = results(strcmp(st, k{1}));
    if isempty(r), continue; end
    fprintf(fid, '---- %s (%d)\n', k{1}, numel(r));
    for q = 1:numel(r)
        if isempty(r(q).msg), fprintf(fid, '[%s] %s\n', r(q).suite, r(q).name);
        else, fprintf(fid, '[%s] %s\n      %s\n', r(q).suite, r(q).name, strrep(r(q).msg, sprintf('\n'), ' ')); end
    end
    fprintf(fid, '\n');
end
fclose(fid);
fprintf('Report: output/tests/test_report.txt\n');
end

function p = platform()
if exist('OCTAVE_VERSION', 'builtin'), p = ['Octave ' OCTAVE_VERSION]; else, p = ['MATLAB ' version]; end
end
