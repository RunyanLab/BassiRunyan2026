function T = subset(T, mask)
%SUBSET  Rows of a struct-of-columns table (see bassi.read_csv).
f = fieldnames(T);
for j = 1:numel(f)
    T.(f{j}) = T.(f{j})(mask);
end
end
