function out = fig_record(cmd, h)
%FIG_RECORD  Fingerprint figures as they are closed (installed as the default CloseRequestFcn by test_figures).
%   fig_record('-reset'); fig_record('-get') returns a struct array, one element per closed figure:
%     name, n_axes, axes (struct array per axes, sorted top-left to bottom-right: n_line, n_patch, n_image,
%     sum_line_y, sum_patch_y, sum_image, stars), off_page (texts that extend beyond the page, cm).
persistent R
if isempty(R), R = struct('name', {}, 'n_axes', {}, 'axes', {}, 'off_page', {}); end
if ischar(cmd) && strcmp(cmd, '-reset'), R = R([]); return; end
if ischar(cmd) && strcmp(cmd, '-get'), out = R; return; end
% cmd = figure handle being closed (callback form: fig_record(h, event))
h = cmd;
try
    R(end + 1) = fingerprint(h);
catch err
    warning('fig_record:fail', 'could not fingerprint figure: %s', err.message);
end
delete(h);
end

function F = fingerprint(fig)
set(fig, 'Units', 'centimeters'); fp = get(fig, 'Position'); W = fp(3); H = fp(4);
ax = findall(fig, 'type', 'axes');
tags = get(ax, 'Tag'); if ~iscell(tags), tags = {tags}; end
ax = ax(~ismember(lower(tags), {'colorbar', 'legend'}));
pos = zeros(numel(ax), 4);
for i = 1:numel(ax), set(ax(i), 'Units', 'centimeters'); pos(i, :) = get(ax(i), 'Position'); end
[~, o] = sortrows(round([-(pos(:, 2) + pos(:, 4)) pos(:, 1)] * 10)); ax = ax(o); pos = pos(o, :);
A = struct('n_line', {}, 'n_patch', {}, 'n_image', {}, 'sum_line_y', {}, 'sum_patch_y', {}, 'sum_image', {}, 'stars', {});
off = {};
for i = 1:numel(ax)
    L = findall(ax(i), 'type', 'line'); P = findall(ax(i), 'type', 'patch'); I = findall(ax(i), 'type', 'image');
    T = findall(ax(i), 'type', 'text');
    st = {}; tx = [];
    for t = T(:)'
        s = get(t, 'String'); if iscell(s), s = strjoin(s, ' '); end
        if ~isempty(regexp(s, '^\*+$', 'once')), st{end + 1} = s; tx(end + 1, :) = get(t, 'Position'); end %#ok<AGROW>
        if ~isempty(strtrim(s)) && strcmp(get(t, 'Visible'), 'on')
            u = get(t, 'Units'); set(t, 'Units', 'centimeters'); e = get(t, 'Extent'); set(t, 'Units', u);
            e(1:2) = e(1:2) + pos(i, 1:2);
            if e(1) < -0.05 || e(2) < -0.05 || e(1) + e(3) > W + 0.05 || e(2) + e(4) > H + 0.05
                off{end + 1} = sprintf('"%s" [%.1f %.1f %.1f %.1f] cm', s(1:min(end, 30)), e); %#ok<AGROW>
            end
        end
    end
    if ~isempty(st), [~, so] = sortrows(round(tx(:, 1:2) * 1e4)); st = st(so); end
    A(i) = struct('n_line', numel(L), 'n_patch', numel(P), 'n_image', numel(I), 'sum_line_y', ysum(L, 'YData'), ...
        'sum_patch_y', ysum(P, 'YData'), 'sum_image', ysum(I, 'CData'), 'stars', strjoin(st, ' '));
end
F = struct('name', get(fig, 'Name'), 'n_axes', numel(ax), 'axes', A, 'off_page', {off});
end

function s = ysum(H, prop)
s = 0;
for h = H(:)'
    v = double(get(h, prop)); v = v(isfinite(v)); s = s + sum(v(:));
end
end
