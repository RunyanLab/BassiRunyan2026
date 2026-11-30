function compare_with_reference(tol)
%COMPARE_WITH_REFERENCE  Check recomputed statistics against the Extended Data statistics tables.
%   compare_with_reference() reads output/tables/statistics_*.csv (from make_statistics_tables)
%   and reference/Extended_Table_1..3.csv (the tables submitted with the paper), matches tests by
%   figure, panel and comparison, and reports any test whose p, Holm p or estimate differs by more
%   than a relative tolerance (default 0.02), or that is missing from either side.
if nargin < 1, tol = 0.02; end
setup();
rt = fullfile(bassi.root(), 'reference'); ot = fullfile(bassi.root(), 'output', 'tables');
R = read_ref(fullfile(rt, {'Extended_Table_1.csv', 'Extended_Table_2.csv', 'Extended_Table_3.csv'}));
O = [];
for w = {'fig1', 'fig2', 'fig3', 'ed'}
    T = bassi.read_csv(fullfile(ot, ['statistics_' w{1} '.csv']));
    O = cat_struct(O, T);
end
okey = keys(O.figure, O.panel, O.comparison);
rkey = keys(R.Figure, R.Panel, R.Comparison);
used = false(size(rkey)); nbad = 0; nok = 0;
for i = 1:numel(okey)
    j = find(strcmp(rkey, okey{i}) & ~used, 1);
    if isempty(j), fprintf('  not in reference: %s\n', okey{i}); nbad = nbad + 1; continue; end
    used(j) = true;
    d = [rel(O.p(i), R.p(j)), rel(O.p_holm(i), R.p_Holm(j)), rel(O.estimate(i), R.Estimate(j))];
    if any(d > tol)
        fprintf('  differs: %-70s p %.3g vs %.3g | Holm %.3g vs %.3g | est %.4g vs %.4g\n', okey{i}, ...
            O.p(i), R.p(j), O.p_holm(i), R.p_Holm(j), O.estimate(i), R.Estimate(j));
        nbad = nbad + 1;
    else
        nok = nok + 1;
    end
end
miss = rkey(~used);
joint = ~cellfun(@isempty, regexp(miss, 'joint model|^ed fig. 8\|f\|', 'once'));
fprintf('\n%d tests agree with the reference tables; %d differ or are unmatched.\n', nok, nbad);
fprintf('%d reference tests come from the joint cell type x group models (stats/joint_model/run_joint_model.m,\n', sum(joint));
fprintf('  needs the Statistics and Machine Learning Toolbox).\n');
if any(~joint)
    fprintf('Other reference tests not recomputed here:\n'); fprintf('    %s\n', miss{~joint});
end
end

function R = read_ref(files)
R = [];
for f = files
    T = bassi.read_csv(f{1});
    % tests only: skip descriptive rows and p values copied from the paper (not refit)
    k = isfinite(T.p) & cellfun(@isempty, regexp(T.Test_Model, 'printed|not refit', 'once')) & ~strcmp(T.Comparison, 'As printed in panel');
    T = bassi.subset(T, k);
    R = cat_struct(R, struct('Figure', {T.Figure}, 'Panel', {T.Panel}, 'Comparison', {T.Comparison}, ...
        'p', T.p, 'p_Holm', T.p_Holm_, 'Estimate', T.Estimate));
end
end

function S = cat_struct(S, T)
if isempty(S), S = T; return; end
for f = fieldnames(S)', S.(f{1}) = [S.(f{1}); T.(f{1})]; end
end

function k = keys(f, p, c)
k = strcat(f, '|', p, '|', c);
% minus sign, en dash and capital delta: as Unicode characters (MATLAB) or UTF-8 bytes (Octave)
if exist('OCTAVE_VERSION', 'builtin')   % Octave strings are UTF-8 bytes
    u = {char([226 136 146]), char([226 128 147]), char([206 148])};
else
    u = {char(8722), char(8211), char(916)};
end
k = strrep(strrep(strrep(k, u{1}, '-'), u{2}, '-'), u{3}, 'delta ');
k = lower(regexprep(regexprep(k, '\s+', ' '), ' \| ', '|'));
end

function d = rel(a, b)
if ~isfinite(a) && ~isfinite(b), d = 0; return; end
d = abs(a - b) / max(abs(b), 1e-12);
if abs(a - b) < 1e-4 && b < 1e-3, d = 0; end       % tiny p values: absolute agreement is enough
end
