function test_figures(names)
%TEST_FIGURES  Every figure script runs without error or warning, writes its PNG, and draws the same content
%   as the frozen baseline: number of panels, number of lines / patches / images per panel, sums of the plotted
%   values, and the significance labels. Also checks that no text runs off the page.
%   test_figures({'fig2'}) runs a subset ('fig1', 'fig2', 'fig3', 'ed2' ... 'ed9').
tcheck('-suite', 'figures');
if nargin < 1, names = {'fig1', 'fig2', 'fig3', 'ed2', 'ed3', 'ed4', 'ed5', 'ed6', 'ed7', 'ed8', 'ed9'}; end
root = bassi.root(); od = fullfile(root, 'output', 'figures');
bf = fullfile(root, 'tests', 'baseline', 'figure_fingerprints.csv');
B = []; if exist(bf, 'file'), B = bassi.read_csv(bf); end
for i = 1:numel(names)
    nm = names{i};
    if strncmp(nm, 'ed', 2), png = sprintf('ExtendedDataFig%s.png', nm(3:end)); else, png = sprintf('Figure%s.png', nm(4:end)); end
    f = fullfile(od, png); if exist(f, 'file'), delete(f); end
    C = capture_figure(nm, root);
    err = C.err; w = C.warn; wid = C.wid;
    tcheck([nm ': runs without error'], isempty(err), '%s', err);
    ignorable = isempty(w) || any(strcmp(wid, {'Octave:print:missing-gs', 'Octave:font-not-found'})) || ~isempty(strfind(w, 'font')) || ~isempty(strfind(w, 'Ghostscript'));
    tcheck([nm ': no warnings'], ignorable, '%s (%s)', w, wid);
    tcheck([nm ': writes ' png], exist(f, 'file') == 2);
    if exist(f, 'file') == 2
        im = imread(f);
        tcheck([nm ': image is not blank'], mean(im(:) < 250) > 0.01);
    end
    F = C.F;
    if isempty(F), tcheck([nm ': figure captured'], false, 'no figure was closed'); continue; end
    F = F(end);
    tcheck([nm ': no text runs off the page'], isempty(F.off_page), '%s', strjoin(F.off_page, '; '));
    rows = fp_rows(nm, F);
    if isempty(B)
        tcheck([nm ': matches baseline'], 'skip', 'no tests/baseline/figure_fingerprints.csv (run tests/make_baseline)');
        continue
    end
    k = strcmp(B.figure, nm);
    tcheck([nm ': same number of panels as baseline'], sum(k) == numel(rows.panel), '%d panels, baseline %d', numel(rows.panel), sum(k));
    if sum(k) ~= numel(rows.panel), continue; end
    b = bassi.subset(B, k);
    for q = {'n_line', 'n_patch', 'n_image'}
        d = find(b.(q{1}) ~= rows.(q{1}));
        tcheck(sprintf('%s: %s per panel as baseline', nm, q{1}), isempty(d), 'panels %s: %s vs baseline %s', mat2str(d'), ...
            mat2str(rows.(q{1})(d)'), mat2str(b.(q{1})(d)'));
    end
    for q = {'sum_line_y', 'sum_patch_y', 'sum_image'}
        d = find(reldiff(rows.(q{1}), b.(q{1}), 1e-6) > 1e-6);
        tcheck(sprintf('%s: plotted values (%s) as baseline', nm, q{1}), isempty(d), 'panels %s', mat2str(d'));
    end
    st = b.stars; st(cellfun(@isempty, st)) = {''};
    d = find(~strcmp(st, rows.stars));
    tcheck([nm ': significance labels as baseline'], isempty(d), '%s', strjoin(arrayfun(@(p) sprintf('panel %d "%s" vs "%s"', p, ...
        rows.stars{p}, st{p}), d', 'uni', 0), '; '));
end
end

function r = fp_rows(nm, F)
n = numel(F.axes);
r = struct('figure', {repmat({nm}, n, 1)}, 'panel', (1:n)', 'n_line', [F.axes.n_line]', 'n_patch', [F.axes.n_patch]', ...
    'n_image', [F.axes.n_image]', 'sum_line_y', [F.axes.sum_line_y]', 'sum_patch_y', [F.axes.sum_patch_y]', ...
    'sum_image', [F.axes.sum_image]', 'stars', {{F.axes.stars}'});
end
