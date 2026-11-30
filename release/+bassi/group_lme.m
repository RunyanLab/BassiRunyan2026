function R = group_lme(y, group, mouse, session, levels, varargin)
%GROUP_LME  One pooled LME for several groups, y ~ 0 + group + (1|mouse) [+ (1|session)],
%   with a shared residual variance; tests each group vs 0 and/or pairs of groups.
%
%   R = bassi.group_lme(y, group, mouse, session, levels, 'pairs', P, 'vs0', true)
%     P: n x 2 cell of level names {a, b} (tests a - b). Default: all pairs.
%     'session_re': include (1|session) (default: true if any session has > 1 row).
%   Returns a struct array (one element per test) with fields comparison, estimate, se, df, t, p,
%   n (rows), sessions, mice, perm_p (exact paired sign-flip test across sessions on the per-session
%   values or differences). Holm correction is left to the caller (bassi.holm).
o = struct('pairs', [], 'vs0', false, 'session_re', []);
for i = 1:2:numel(varargin), o.(varargin{i}) = varargin{i + 1}; end
y = double(y(:)); keep = isfinite(y) & ismember(group, levels);
y = y(keep); group = group(keep); mouse = mouse(keep); session = session(keep);
present = levels(cellfun(@(l) any(strcmp(group, l)), levels));
X = zeros(numel(y), numel(present));
for j = 1:numel(present), X(:, j) = strcmp(group, present{j}); end
Z = {bassi.zmat(mouse)};
[~, sj] = bassi.ustable(session);
if isempty(o.session_re), o.session_re = max(accumarray(sj, 1)) > 1; end
if o.session_re, Z{end + 1} = bassi.zmat(session); end
m = bassi.lme_fit(y, X, Z, present);
if isempty(o.pairs) && ~o.vs0
    k = 0; o.pairs = cell(0, 2);
    for a = 1:numel(present), for b = a + 1:numel(present), k = k + 1; o.pairs(k, :) = present([a b]); end, end
end
R = struct('comparison', {}, 'estimate', {}, 'se', {}, 'df', {}, 't', {}, 'p', {}, 'n', {}, ...
           'sessions', {}, 'mice', {}, 'perm_p', {}, 'perm_n', {});
if o.vs0
    for j = 1:numel(present)
        r = bassi.lme_test(m, present{j}); s = strcmp(group, present{j});
        R(end + 1) = fill(r, [present{j} ' vs 0'], s, session, mouse, y(s)); %#ok<AGROW>
    end
end
for k = 1:size(o.pairs, 1)
    a = o.pairs{k, 1}; b = o.pairs{k, 2};
    if ~any(strcmp(present, a)) || ~any(strcmp(present, b)), continue; end
    r = bassi.lme_test(m, {a, b}); s = strcmp(group, a) | strcmp(group, b);
    % paired per-session difference for the permutation test (sessions with both groups)
    [us, ~] = bassi.ustable(session(s));
    d = nan(numel(us), 1);
    for q = 1:numel(us)
        ya = y(strcmp(session, us{q}) & strcmp(group, a)); yb = y(strcmp(session, us{q}) & strcmp(group, b));
        if ~isempty(ya) && ~isempty(yb), d(q) = mean(ya) - mean(yb); end
    end
    R(end + 1) = fill(r, [a ' - ' b], s, session, mouse, d); %#ok<AGROW>
end
end

function e = fill(r, name, s, session, mouse, d)
e = struct('comparison', name, 'estimate', r.estimate, 'se', r.se, 'df', r.df, 't', r.t, 'p', r.p, ...
    'n', sum(s), 'sessions', numel(bassi.ustable(session(s))), 'mice', numel(bassi.ustable(mouse(s))), ...
    'perm_p', bassi.perm_signflip(d), 'perm_n', sum(isfinite(d)));
end
