function s = stars(p)
%STARS  Significance label for a (Holm-corrected) p value.
if isnan(p), s = ''; elseif p < 1e-4, s = '****'; elseif p < 1e-3, s = '***';
elseif p < 1e-2, s = '**'; elseif p < 0.05, s = '*'; else, s = 'n.s.'; end
end
