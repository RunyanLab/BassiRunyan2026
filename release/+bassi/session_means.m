function [y, g, mo, se] = session_means(v, grp, mouse, session)
%SESSION_MEANS  Mean of v for each session x group (one value per session and group).
key = strcat(session, '|', grp);
[u, j] = bassi.ustable(key);
y = accumarray(j, v, [], @(q) mean(q(isfinite(q))));   % NaN-aware
first = arrayfun(@(q) find(j == q, 1), (1:numel(u))');
g = grp(first); mo = mouse(first); se = session(first);
end
