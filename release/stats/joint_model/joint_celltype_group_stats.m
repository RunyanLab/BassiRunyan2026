function results = joint_celltype_group_stats(T, varargin)
% JOINT_CELLTYPE_GROUP_STATS  Joint test of cell type and functional group on the sign of engagement
% modulation. Each factor is tested with the other one held fixed, in one mixed-effects model.
%
%   results = joint_celltype_group_stats(T, 'OutDir', out_dir, 'NSimGLME', 200, 'NSimLME', 300)
%
%   T is the neuron table from build_joint_neuron_table.m.
%
% Models (for the 4-group and the 5-group functional groups, gs = group4 or group5):
%   A. Sign of engagement, significantly engaged neurons (logistic GLMM, Laplace):
%        positive ~ 1 + celltype + gs + RE
%      Each factor is tested by a likelihood-ratio test that drops it.
%   B. Signed EI, C. signed engagement-axis weight and D. |EI| (added 2026-11-21), all neurons
%      (LMM, REML, shared residual variance):
%        y ~ 1 + celltype + gs + RE
%      F tests with Satterthwaite df.
%   RE = (1|mouse) + (1|session) + (1|mouse:celltype) + (1|mouse:gs) + (1|session:celltype) + (1|session:gs)
%      The cell-type and group effects may vary across mice and sessions, so neurons are not
%      treated as independent replicates of a within-session effect.
%   Interaction: celltype*gs, with (1|mouse:celltype:gs) + (1|session:celltype:gs) added to RE,
%      tested against the additive model with the same random effects.
%   Unadjusted rows: one-factor models with the same RE.
%   Marginal means average the cell means equally over the levels of the other factor (as R emmeans);
%   for A they are back-transformed to probabilities, and contrasts are odds ratios (Wald z).
%   Pairwise contrasts: Holm within each factor. Cell-type contrasts within each group come from
%   the interaction model (Holm within group).
%   Parametric bootstrap of every factor test that is significant asymptotically (cell type | group,
%   group | cell type, interaction; A, B and C): data simulated from the fitted null model (new random
%   effects drawn from their fitted distribution), both models fitted from scratch (ML for the LMMs).
%   With 5 mice the asymptotic tests are optimistic, so report the bootstrap p for all factor tests. The smallest attainable bootstrap p
%   is 1/(nsim + 1) (column p_floor); report p < p_floor when no simulation reached the observed LRT.
%
% Outputs (CSV files in OutDir, same layout as the R version, joint_models.R):
%   joint_factor_tests.csv, joint_marginal_means.csv, joint_pairwise.csv,
%   joint_celltype_within_group.csv, joint_pboot.csv, per_mouse_celltype_sign.csv
%
% Requires the Statistics and Machine Learning Toolbox (fitglme, fitlme). The bootstrap uses parfor
% (runs serially without the Parallel Computing Toolbox) and can take hours; set NSimGLME / NSimLME
% to 0 to skip it.

p = inputParser;
addParameter(p, 'OutDir', pwd);
addParameter(p, 'NSimGLME', 200);
addParameter(p, 'NSimLME', 300);
addParameter(p, 'Seed', 20261117);
addParameter(p, 'GroupSets', {'group4', 'group5'});
parse(p, varargin{:});
o = p.Results;
if ~exist(o.OutDir, 'dir'), mkdir(o.OutDir); end
rng(o.Seed);

% combined grouping variables for the random effects
for gs = o.GroupSets
    g = gs{1};
    T.(['mouse_' g])              = combine(T.mouse, T.(g));
    T.(['session_' g])            = combine(T.session, T.(g));
    T.(['mouse_celltype_' g])     = combine(T.mouse, T.celltype, T.(g));
    T.(['session_celltype_' g])   = combine(T.session, T.celltype, T.(g));
end
T.mouse_celltype   = combine(T.mouse, T.celltype);
T.session_celltype = combine(T.session, T.celltype);

F = {}; M = {}; P = {}; Wg = {}; B = {};
for gs = o.GroupSets
    g = gs{1};
    ng = group_label(g);
    RE  = sprintf(['(1|mouse) + (1|session) + (1|mouse_celltype) + (1|mouse_%s) + ' ...
                   '(1|session_celltype) + (1|session_%s)'], g, g);
    REi = sprintf('%s + (1|mouse_celltype_%s) + (1|session_celltype_%s)', RE, g, g);

    % ---------------- A. logistic GLMM, significantly engaged neurons ----------------
    an = 'A sign (sig. engaged), logistic GLMM';
    S = T(T.sig_engaged, :);
    fitG = @(f) fitglme(S, f, 'Distribution', 'Binomial', 'FitMethod', 'Laplace');
    fprintf('\n=== %s: fitting %s ...\n', ng, an);
    mA     = fitG(['positive ~ 1 + celltype + ' g ' + ' RE]);
    mA_ct  = fitG(['positive ~ 1 + celltype + ' RE]);
    mA_g   = fitG(['positive ~ 1 + ' g ' + ' RE]);
    mA_0   = fitG(['positive ~ 1 + ' RE]);
    mA_int = fitG(['positive ~ 1 + celltype*' g ' + ' REi]);
    mA_add = fitG(['positive ~ 1 + celltype + ' g ' + ' REi]);
    F(end+1, :) = lrt_row(an, ng, 'additive',         'cell type | group',      mA_g,   mA);
    F(end+1, :) = lrt_row(an, ng, 'additive',         'group | cell type',      mA_ct,  mA);
    F(end+1, :) = lrt_row(an, ng, 'with interaction', 'cell type x group',      mA_add, mA_int);
    F(end+1, :) = lrt_row(an, ng, 'cell type only',   'cell type (unadjusted)', mA_0,   mA_ct);
    F(end+1, :) = lrt_row(an, ng, 'group only',       'group (unadjusted)',     mA_0,   mA_g);
    [m_rows, p_rows] = marginal(mA, g, an, ng, true);   M = [M; m_rows]; P = [P; p_rows]; %#ok<AGROW>
    Wg = [Wg; within_group(mA_int, g, an, ng, true)];  %#ok<AGROW>
    fprintf('Sign: n significantly engaged = %d\n', height(S));
    if o.NSimGLME > 0
        fprintf('Parametric bootstrap (%d simulations), %s ...\n', o.NSimGLME, ng);
        fitB = @(t, f) fitglme(t, f, 'Distribution', 'Binomial', 'FitMethod', 'Laplace');
        fadd = ['positive ~ 1 + celltype + ' g ' + ' RE];
        B = [B; pboot(an, ng, 'cell type | group', fitB, S, 'positive', ['positive ~ 1 + ' g ' + ' RE], fadd, o.NSimGLME)];
        B = [B; pboot(an, ng, 'group | cell type', fitB, S, 'positive', ['positive ~ 1 + celltype + ' RE], fadd, o.NSimGLME)];
        B = [B; pboot(an, ng, 'cell type x group', fitB, S, 'positive', ['positive ~ 1 + celltype + ' g ' + ' REi], ...
                      ['positive ~ 1 + celltype*' g ' + ' REi], o.NSimGLME)]; %#ok<AGROW>
    end

    % ---------------- B/C. LMM on signed EI and signed weight, all neurons ----------------
    for yv = {'EI', 'weight', 'absEI'}
        y = yv{1};
        switch y
            case 'EI',     an = 'B signed EI (all neurons), LMM';
            case 'weight', an = 'C signed engagement weight (all neurons), LMM';
            case 'absEI',  an = 'D |EI| (all neurons), LMM';
        end
        fprintf('\n=== %s: fitting %s ...\n', ng, an);
        m  = fitlme(T, [y ' ~ 1 + celltype + ' g ' + ' RE], 'FitMethod', 'REML');
        mi = fitlme(T, [y ' ~ 1 + celltype*' g ' + ' REi], 'FitMethod', 'REML');
        mc = fitlme(T, [y ' ~ 1 + celltype + ' RE], 'FitMethod', 'REML');
        mg = fitlme(T, [y ' ~ 1 + ' g ' + ' RE], 'FitMethod', 'REML');
        F(end+1, :) = f_row(an, ng, 'additive',         'cell type | group',      m,  'celltype', 'Type II F'); %#ok<AGROW>
        F(end+1, :) = f_row(an, ng, 'additive',         'group | cell type',      m,  g,          'Type II F'); %#ok<AGROW>
        F(end+1, :) = f_row(an, ng, 'with interaction', 'cell type x group',      mi, ['celltype:' g], 'F'); %#ok<AGROW>
        F(end+1, :) = f_row(an, ng, 'cell type only',   'cell type (unadjusted)', mc, 'celltype', 'F'); %#ok<AGROW>
        F(end+1, :) = f_row(an, ng, 'group only',       'group (unadjusted)',     mg, g,          'F'); %#ok<AGROW>
        [m_rows, p_rows] = marginal(m, g, an, ng, false); M = [M; m_rows]; P = [P; p_rows]; %#ok<AGROW>
        Wg = [Wg; within_group(mi, g, an, ng, false)];   %#ok<AGROW>
        if o.NSimLME > 0
            fprintf('Parametric bootstrap (%d simulations), %s ...\n', o.NSimLME, ng);
            fitB = @(t, f) fitlme(t, f, 'FitMethod', 'ML');
            fadd = [y ' ~ 1 + celltype + ' g ' + ' RE];
            B = [B; pboot(an, ng, 'cell type | group', fitB, T, y, [y ' ~ 1 + ' g ' + ' RE], fadd, o.NSimLME)]; %#ok<AGROW>
            B = [B; pboot(an, ng, 'group | cell type', fitB, T, y, [y ' ~ 1 + celltype + ' RE], fadd, o.NSimLME)]; %#ok<AGROW>
            B = [B; pboot(an, ng, 'cell type x group', fitB, T, y, [y ' ~ 1 + celltype + ' g ' + ' REi], ...
                          [y ' ~ 1 + celltype*' g ' + ' REi], o.NSimLME)]; %#ok<AGROW>
        end
    end
end

% ---------------- per-mouse check of the cell-type effect on sign (4 groups) ----------------
PM = per_mouse(T);

% ---------------- tables and files ----------------
results.factor_tests = cell2table(F, 'VariableNames', ...
    {'analysis', 'groups', 'model', 'term', 'statistic', 'df1', 'df2', 'p', 'note'});
results.factor_tests.stars = stars(results.factor_tests.p);
results.marginal_means = cell2table(M, 'VariableNames', {'analysis', 'groups', 'factor', 'level', 'estimate', 'SE'});
results.pairwise = cell2table(P, 'VariableNames', ...
    {'analysis', 'groups', 'factor', 'contrast', 'estimate', 'scale', 'SE', 'p', 'p_holm'});
results.pairwise.stars_holm = stars(results.pairwise.p_holm);
results.celltype_within_group = cell2table(Wg, 'VariableNames', ...
    {'analysis', 'groups', 'group', 'contrast', 'estimate', 'scale', 'SE', 'p', 'p_holm_within_group'});
results.celltype_within_group.stars_holm = stars(results.celltype_within_group.p_holm_within_group);
if ~isempty(B)
    results.pboot = cell2table(B, 'VariableNames', ...
        {'analysis', 'groups', 'term', 'LRT', 'p_asymptotic', 'p_bootstrap', 'nsim', 'n_valid', 'n_negative'});
    results.pboot.p_floor = 1 ./ (results.pboot.n_valid + 1);    % smallest attainable bootstrap p
    results.pboot.p_floor(results.pboot.n_valid == 0) = NaN;      % skipped (not significant asymptotically)
else
    results.pboot = table();
end
results.per_mouse = PM;
results.table = T;

writetable(results.factor_tests,          fullfile(o.OutDir, 'joint_factor_tests.csv'));
writetable(results.marginal_means,        fullfile(o.OutDir, 'joint_marginal_means.csv'));
writetable(results.pairwise,              fullfile(o.OutDir, 'joint_pairwise.csv'));
writetable(results.celltype_within_group, fullfile(o.OutDir, 'joint_celltype_within_group.csv'));
writetable(results.per_mouse,             fullfile(o.OutDir, 'per_mouse_celltype_sign.csv'));
if ~isempty(B), writetable(results.pboot, fullfile(o.OutDir, 'joint_pboot.csv')); end

disp(results.factor_tests(:, {'analysis', 'groups', 'term', 'statistic', 'df1', 'df2', 'p', 'stars'}));
if ~isempty(B), disp(results.pboot); end
end

% =====================================================================================================
function s = group_label(g)
if strcmp(g, 'group4'), s = '4 groups'; else, s = '5 groups (sound split)'; end
end

function c = combine(varargin)
% one categorical level for every combination of the inputs
s = string(varargin{1});
for k = 2:nargin, s = s + "|" + string(varargin{k}); end
c = categorical(s);
end

function row = lrt_row(an, ng, model, term, m0, m1)
% likelihood-ratio test of nested GLMMs (Laplace)
c = compare(m0, m1);
row = {an, ng, model, term, c.LRStat(2), c.deltaDF(2), NaN, c.pValue(2), 'LRT chi2'};
end

function row = f_row(an, ng, model, term, m, tname, note)
% F test of one term, Satterthwaite df. For the additive models the marginal F equals the Type II F;
% for the interaction term it does not depend on the coding of the main effects.
a = anova(m, 'DFMethod', 'satterthwaite');
i = find(strcmp(cellstr(a.Term), tname));
assert(numel(i) == 1, 'term %s not found', tname);
row = {an, ng, model, term, a.FStat(i), a.DF1(i), a.DF2(i), a.pValue(i), note};
end

function L = cell_vector(names, ct, gl, g)
% contrast vector giving the linear predictor for cell type ct and group level gl
% (reference coding; works for additive and interaction models)
L = zeros(1, numel(names));
for j = 1:numel(names)
    nm = names{j};
    L(j) = strcmp(nm, '(Intercept)') || strcmp(nm, ['celltype_' ct]) || strcmp(nm, [g '_' gl]) || ...
           strcmp(nm, ['celltype_' ct ':' g '_' gl]);
end
end

function check_coding(m, g)
% every coefficient must be used by at least one cell (guards against a naming mismatch)
names = m.CoefficientNames;
cts = categories(m.Variables.celltype); gls = categories(m.Variables.(g));
used = zeros(1, numel(names));
for a = 1:numel(cts)
    for b = 1:numel(gls)
        used = used + cell_vector(names, cts{a}, gls{b}, g);
    end
end
assert(all(used > 0), 'coefficient names not matched: %s', strjoin(names(used == 0), ', '));
end

function [est, se, p, df2] = contrast(m, L, is_glme)
beta = fixedEffects(m);
est = L * beta;
se = sqrt(L * m.CoefficientCovariance * L');
if is_glme
    p = 2 * normcdf(-abs(est / se)); df2 = Inf;          % Wald z, as emmeans for glmer
else
    [p, ~, ~, df2] = coefTest(m, L, 0, 'DFMethod', 'satterthwaite');
end
end

function [Mrows, Prows] = marginal(m, g, an, ng, is_glme)
% estimated marginal means and Holm-corrected pairwise contrasts, for each factor
check_coding(m, g);
names = m.CoefficientNames;
cts = categories(m.Variables.celltype); gls = categories(m.Variables.(g));
Lc = zeros(numel(cts), numel(gls), numel(names));
for a = 1:numel(cts)
    for b = 1:numel(gls)
        Lc(a, b, :) = cell_vector(names, cts{a}, gls{b}, g);
    end
end
Mrows = {}; Prows = {};
for f = 1:2
    if f == 1, levs = cts; Lm = squeeze(mean(Lc, 2)); fname = 'celltype';
    else,      levs = gls; Lm = squeeze(mean(Lc, 1)); fname = g; end
    Lm = reshape(Lm, numel(levs), numel(names));
    for i = 1:numel(levs)
        [e, s] = contrast(m, Lm(i, :), is_glme);
        if is_glme                                      % back to the probability scale
            pr = 1 / (1 + exp(-e)); s = pr * (1 - pr) * s; e = pr;
        end
        Mrows(end+1, :) = {an, ng, fname, levs{i}, e, s}; %#ok<AGROW>
    end
    pairs = nchoosek(1:numel(levs), 2);
    rows = cell(size(pairs, 1), 9); pv = zeros(size(pairs, 1), 1);
    for k = 1:size(pairs, 1)
        [e, s, pv(k)] = contrast(m, Lm(pairs(k, 1), :) - Lm(pairs(k, 2), :), is_glme);
        if is_glme, e = exp(e); sc = 'odds ratio'; op = ' / '; else, sc = 'difference'; op = ' - '; end
        rows(k, :) = {an, ng, fname, [levs{pairs(k, 1)} op levs{pairs(k, 2)}], e, sc, s, pv(k), NaN};
    end
    rows(:, 9) = num2cell(holm(pv));
    Prows = [Prows; rows]; %#ok<AGROW>
end
end

function rows = within_group(m, g, an, ng, is_glme)
% cell-type contrasts within each functional group, from the interaction model (Holm within group)
check_coding(m, g);
names = m.CoefficientNames;
cts = categories(m.Variables.celltype); gls = categories(m.Variables.(g));
pairs = nchoosek(1:numel(cts), 2);
rows = {};
for b = 1:numel(gls)
    r = cell(size(pairs, 1), 9); pv = zeros(size(pairs, 1), 1);
    for k = 1:size(pairs, 1)
        L = cell_vector(names, cts{pairs(k, 1)}, gls{b}, g) - cell_vector(names, cts{pairs(k, 2)}, gls{b}, g);
        [e, s, pv(k)] = contrast(m, L, is_glme);
        if is_glme, e = exp(e); sc = 'odds ratio'; op = ' / '; else, sc = 'difference'; op = ' - '; end
        r(k, :) = {an, ng, gls{b}, [cts{pairs(k, 1)} op cts{pairs(k, 2)}], e, sc, s, pv(k), NaN};
    end
    r(:, 9) = num2cell(holm(pv));
    rows = [rows; r]; %#ok<AGROW>
end
end

function row = pboot(an, ng, term, fitfun, tbl, yname, f0, f1, nsim)
% Parametric bootstrap LRT for nested mixed models with the same random effects.
% Simulate nsim response vectors from the fitted null model (random() draws new random effects from
% their fitted distribution), fit both models to each FROM SCRATCH, and compare with the observed LRT.
% Refits that start from the original estimates (refit, or pbkrtest in R) can stay stuck where a
% variance is 0 in the larger model and give negative LRTs. Simulations whose LRT is still below
% -1e-3 count as failed (n_negative). Tests that are not significant asymptotically (p >= 0.05) are
% skipped, because the bootstrap only makes the p-value larger.
m0 = fitfun(tbl, f0); m1 = fitfun(tbl, f1);
obs = 2 * (m1.LogLikelihood - m0.LogLikelihood);
df = numel(m1.CoefficientNames) - numel(m0.CoefficientNames);
pa = 1 - chi2cdf(obs, df);
if pa >= 0.05
    row = {an, ng, term, obs, pa, NaN, 0, 0, 0};
    return
end
Y = zeros(height(tbl), nsim);
for s = 1:nsim                                           % simulate first, so results do not depend on parfor
    Y(:, s) = random(m0);
end
lr = nan(nsim, 1);
parfor s = 1:nsim
    t = tbl; t.(yname) = Y(:, s);
    try
        g0 = fitfun(t, f0); g1 = fitfun(t, f1);
        lr(s) = 2 * (g1.LogLikelihood - g0.LogLikelihood);
    catch
        lr(s) = NaN;
    end
end
ok = ~isnan(lr) & lr > -1e-3;
pb = (1 + sum(lr(ok) >= obs)) / (1 + sum(ok));
row = {an, ng, term, obs, pa, pb, nsim, sum(ok), sum(~isnan(lr) & lr <= -1e-3)};
end

function PM = per_mouse(T)
% cell-type effect on sign within each mouse: logistic GLM with group and session as fixed effects
S = T(T.sig_engaged, :);
mice = categories(removecats(S.mouse));
rows = {};
for i = 1:numel(mice)
    x = S(S.mouse == mice{i}, :);
    x.session = removecats(x.session);
    if numel(categories(x.session)) > 1, f = 'positive ~ celltype + group4 + session';
    else,                                f = 'positive ~ celltype + group4'; end
    gm = fitglm(x, f, 'Distribution', 'binomial');
    for ct = {'SOM', 'PV'}
        j = strcmp(gm.CoefficientNames, ['celltype_' ct{1}]);
        rows(end+1, :) = {mice{i}, numel(categories(x.session)), ct{1}, sum(x.celltype == ct{1}), ...
            sum(x.celltype == 'Pyr'), mean(x.positive(x.celltype == ct{1})), mean(x.positive(x.celltype == 'Pyr')), ...
            exp(gm.Coefficients.Estimate(j)), gm.Coefficients.pValue(j)}; %#ok<AGROW>
    end
end
PM = cell2table(rows, 'VariableNames', {'mouse', 'sessions', 'celltype', 'n_ct', 'n_Pyr', ...
    'frac_pos_ct', 'frac_pos_Pyr', 'OR_vs_Pyr_adj_group', 'p'});
end

function q = holm(p)
[ps, i] = sort(p(:));
m = numel(ps);
adj = min(1, cummax((m - (1:m)' + 1) .* ps));
q = zeros(m, 1); q(i) = adj;
end

function s = stars(p)
s = repmat({'n.s.'}, numel(p), 1);
s(p < 0.05) = {'*'}; s(p < 0.01) = {'**'}; s(p < 0.001) = {'***'}; s(p < 1e-4) = {'****'};
end
