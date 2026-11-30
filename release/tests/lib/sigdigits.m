function s = sigdigits(x)
%SIGDIGITS  Number of significant digits with which a number was written (from its shortest form).
s = zeros(size(x));
for i = 1:numel(x)
    if ~isfinite(x(i)) || x(i) == 0, s(i) = 15; continue; end
    t = regexprep(sprintf('%.15g', abs(x(i))), 'e.*$', '');
    t = strrep(t, '.', ''); t = regexprep(t, '^0+', ''); t = regexprep(t, '0+$', '');
    s(i) = max(1, numel(t));
end
end
