function test_code_hygiene()
%TEST_CODE_HYGIENE  The release is self-contained: no absolute paths, no code from outside the repository,
%   every data file referenced exists and is used, and nothing stray is shipped.
tcheck('-suite', 'hygiene');
root = bassi.root();
code = [list(root, '\.m$'), list(fullfile(root, 'extraction'), '\.py$')];
code = code(cellfun(@isempty, regexp(code, '[/\\]tests[/\\]', 'once')));
pat = {'[''"][A-Za-z]:[\\/]\w', '/Users/', '/home/', '~/', '\\\\[A-Za-z]', 'Dropbox', 'OneDrive', 'cdb66', '/ix/'};
for i = 1:numel(code)
    if ~isempty(regexp(code{i}, '[/\\]extraction[/\\]', 'once')), continue; end      % provenance scripts may name source paths
    s = fileread(code{i});
    s = regexprep(s, '%[^\n]*', '');                                                 % ignore comments
    hit = {};
    for p = pat, if ~isempty(regexp(s, p{1}, 'once')), hit{end + 1} = p{1}; end, end %#ok<AGROW>
    tcheck(['no absolute or personal paths: ' strrep(code{i}, [root filesep], '')], isempty(hit), 'matches %s', strjoin(hit, ' '));
    tcheck(['does not add folders outside the repository: ' strrep(code{i}, [root filesep], '')], ...
        isempty(regexp(s, 'addpath\([^)]*\.\.', 'once')) && isempty(regexp(s, 'cd\s*\(?\s*''?\.\.', 'once')));
end
% every function called as bassi.<name> exists
m = list(root, '\.m$'); m = m(cellfun(@isempty, regexp(m, '[/\\](tests|joint_model)[/\\]', 'once'))); called = {};
for i = 1:numel(m)
    t = regexp(fileread(m{i}), 'bassi\.([A-Za-z_]\w*)', 'tokens'); called = [called, cellfun(@(c) c{1}, t, 'uni', 0)]; %#ok<AGROW>
end
called = unique(called); missing = called(~cellfun(@(c) exist(fullfile(root, '+bassi', [c '.m']), 'file') == 2, called));
tcheck('every bassi.* function called exists in +bassi', isempty(missing), 'missing: %s', strjoin(missing, ', '));
% data files: referenced <-> present
src = ''; for i = 1:numel(m), src = [src fileread(m{i})]; end %#ok<AGROW>
D = list(fullfile(root, 'data'), '\.(csv|mat)$'); unused = {};
for i = 1:numel(D)
    [~, n, e] = fileparts(D{i});
    if isempty(strfind(src, [n e])), unused{end + 1} = [n e]; end %#ok<AGROW>
end
tcheck('every data file is read by some script', isempty(unused), 'never referenced: %s', strjoin(unused, ', '));
refs = regexp(src, '''([\w\-]+\.(csv|mat))''', 'tokens'); refs = unique(cellfun(@(c) c{1}, refs, 'uni', 0));
refs = refs(cellfun(@isempty, regexp(refs, '^(statistics_|stats_|Extended_Table|known_|oracle_|figure_fp|data_manifest)', 'once')));
have = cellfun(@(f) regexprep(f, '^.*[/\\]', ''), D, 'uni', 0);
miss = setdiff(refs, have);
tcheck('every data file named in the code exists', isempty(miss), 'not in data/: %s', strjoin(miss, ', '));
% README lists every data file
rd = fileread(fullfile(root, 'README.md'));
dirs = cellfun(@(f) regexprep(regexprep(f, '^.*[/\\]data[/\\]', ''), '[/\\][^/\\]*$', ''), D, 'uni', 0);
nl = have(cellfun(@(f, g) isempty(strfind(rd, f)) && isempty(strfind(rd, [g '/*.csv'])), have, dirs) & ~strcmp(have, 'sessions.csv'));
tcheck('README panel table names every data file', isempty(nl), 'not in README: %s', strjoin(nl, ', '));
% nothing stray
stray = [list(root, '(\.asv|\.DS_Store|\.pyc|~)$'), list(root, '[/\\]_to_delete[/\\]')];
stray = strrep(stray, [root filesep], '');
if isempty(stray)
    tcheck('no stray files (_to_delete, .asv, .DS_Store, .pyc)', true);
else
    tcheck('no stray files (_to_delete, .asv, .DS_Store, .pyc)', 'warn', sprintf('remove before release: %s', strjoin(stray, ', ')));
end
end

function f = list(d, pat)
f = {}; L = dir(d);
for i = 1:numel(L)
    if any(strcmp(L(i).name, {'.', '..', '.git', 'output'})), continue; end
    p = fullfile(d, L(i).name);
    if L(i).isdir, f = [f, list(p, pat)]; %#ok<AGROW>
    elseif ~isempty(regexp(p, pat, 'once')), f{end + 1} = p; end %#ok<AGROW>
end
end
