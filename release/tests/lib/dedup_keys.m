function k = dedup_keys(k)
%DEDUP_KEYS  Append '#<occurrence>' so repeated keys (same figure/panel/comparison in two measures)
%   are matched in table order.
k = k(:); seen = containers.Map('KeyType', 'char', 'ValueType', 'double');
for i = 1:numel(k)
    if isKey(seen, k{i}), seen(k{i}) = seen(k{i}) + 1; else, seen(k{i}) = 0; end
    k{i} = sprintf('%s#%d', k{i}, seen(k{i}));
end
end
