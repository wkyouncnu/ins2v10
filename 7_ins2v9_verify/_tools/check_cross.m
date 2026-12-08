function [n, rows] = check_cross(m, deep)
%CHECK_CROSS  Count line segments that pass over a block.
%   [n, rows] = check_cross(m)        model and every subsystem below it
%   [n, rows] = check_cross(sys, 0)   this system only
%   A segment counts when it enters the inside of a block (rectangle shrunk by 3 px,
%   so a line that ends at a port does not count). rows: {system, line source, block}.
%
%   선분이 블록 안쪽(테두리에서 3 px 안)을 지나가면 센다. 포트에서 끝나는 선은 세지 않는다.

if nargin < 2, deep = true; end
if deep
    S = [{m}; find_system(m, 'LookUnderMasks', 'none', 'FollowLinks', 'off', 'BlockType', 'SubSystem')];
else
    S = {m};
end
rows = {};
for i = 1:numel(S)
    sys = S{i};
    try
        if ~strcmp(get_param(sys, 'Type'), 'block_diagram') && ~isempty(get_param(sys, 'ReferenceBlock')), continue, end
        if strcmp(get_param(sys, 'Type'), 'block') && strcmp(get_param(sys, 'SFBlockType'), 'Chart'), continue, end
    catch
    end
    B = find_system(sys, 'SearchDepth', 1, 'Type', 'block');
    B = B(~strcmp(B, sys));
    if isempty(B), continue, end
    R = cell2mat(get_param(B, 'Position'));
    R = R + [3 3 -3 -3];
    L = find_system(sys, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
    for l = L(:)'
        p = get_param(l, 'Points');
        for k = 1:size(p, 1) - 1
            a = p(k, :); b = p(k + 1, :);
            lo = min(a, b); hi = max(a, b);
            hit = find(lo(1) < R(:, 3) & hi(1) > R(:, 1) & lo(2) < R(:, 4) & hi(2) > R(:, 2));
            for h = hit(:)'
                src = '';
                try src = get_param(get_param(l, 'SrcBlockHandle'), 'Name'); catch, end
                rows(end+1, :) = {sys, src, get_param(B{h}, 'Name')}; %#ok<AGROW>
            end
        end
    end
end
n = size(rows, 1);
end
