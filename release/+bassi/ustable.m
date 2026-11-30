function [u, j] = ustable(x)
%USTABLE  Unique values in order of first appearance, and the index of each element into them.
%   (Same as [u,~,j] = unique(x,'stable'); written out because GNU Octave lacks that form.)
x = x(:);
[u0, i0, j0] = unique(x, 'first');
[~, ord] = sort(i0);
u = u0(ord);
rank = zeros(numel(ord), 1); rank(ord) = 1:numel(ord);
j = rank(j0(:));
end
