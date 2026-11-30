function rows = add_family(rows, R, figure_name, panel, measure, model, varargin)
%ADD_FAMILY  Append one Holm family of tests (from bassi.group_lme or similar) to a results list.
%   Holm correction (LME p and permutation p) is applied across all elements of R.
o = struct('note', '', 'table', NaN);
for i = 1:2:numel(varargin), o.(varargin{i}) = varargin{i + 1}; end
if isempty(R), return; end
ph = bassi.holm([R.p]);
pp = [R.perm_p]; pph = nan(size(pp));
ok = isfinite(pp); if any(ok), pph(ok) = bassi.holm(pp(ok)); end
for i = 1:numel(R)
    r = struct('table', o.table, 'figure', figure_name, 'panel', panel, 'measure', measure, 'model', model, ...
        'comparison', R(i).comparison, 'n', R(i).n, 'sessions', R(i).sessions, 'mice', R(i).mice, ...
        'estimate', R(i).estimate, 'se', R(i).se, 'df', R(i).df, 't', R(i).t, 'p', R(i).p, ...
        'p_holm', ph(i), 'family', numel(R), 'perm_p', R(i).perm_p, 'perm_p_holm', pph(i), 'note', o.note);
    if isempty(rows), rows = r; else, rows(end + 1) = r; end %#ok<AGROW>
end
end
