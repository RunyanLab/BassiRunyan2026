function Z = zmat(groups)
%ZMAT  Indicator (design) matrix of a grouping variable, columns in order of first appearance.
[~, j] = bassi.ustable(groups);
Z = double(j == (1:max(j)));
end
