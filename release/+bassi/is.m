function m = is(col, value)
%IS  Logical mask: col == value, for numeric or cell-of-string columns.
if iscell(col)
    if iscell(value), m = ismember(col, value); else, m = strcmp(col, value); end
else
    m = ismember(col, value);
end
end
