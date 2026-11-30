function s = star_label(rows, panel, comparison, measure)
%STAR_LABEL  Significance label (Holm-corrected LME) for one comparison, '' if not significant.
if nargin > 3, r = bassi.find_row(rows, panel, comparison, measure); else, r = bassi.find_row(rows, panel, comparison); end
s = bassi.stars(r.p_holm);
if strcmp(s, 'n.s.'), s = ''; end
end
