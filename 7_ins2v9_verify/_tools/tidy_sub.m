function tidy_sub(sys)
%TIDY_SUB  Make one subsystem easy to read: few tags, compact, lines by hand.
%   1. local Goto/From pairs -> direct lines            (untag_local)
%   2. chains of Bus Selectors -> one selector per input (flat_select)
%   3. layered layout under the notes                    (layout_flow)
%   4. selector outputs in the order of their users, layout again (sort_select)
%   Notes (annotations) are moved to the top-left; blocks start right under them.
%
%   서브시스템 하나를 읽기 쉽게: 태그 최소, 조밀한 배치, 직접 그린 선.
%   설명 주석은 왼쪽 위로 모으고 블록은 그 바로 아래에서 시작한다.

untag_local(sys);
flat_select(sys);
roomy(sys, 20);
top = notes_bottom(sys) + 25;
layout_flow(sys, top);
sort_select(sys);
layout_flow(sys, top);
hug_terminators(sys);
clear_selectors(sys);
end

function roomy(sys, pitch)
% blocks with 2+ ports get exactly PITCH px per port, so tags can sit straight at each port
% 포트가 2개 이상인 블록은 포트당 PITCH px, 태그가 포트마다 일자로 붙을 수 있게
B = find_system(sys, 'SearchDepth', 1, 'LookUnderMasks', 'all', 'Type', 'block');
B = B(~strcmp(B, sys));
for i = 1:numel(B)
    if any(strcmp(get_param(B{i}, 'BlockType'), {'Inport', 'Outport', 'Goto', 'From', 'Constant', 'Terminator'})), continue, end
    ph = get_param(B{i}, 'PortHandles');
    n = max(numel(ph.Inport), numel(ph.Outport));
    if n < 2, continue, end
    p = get_param(B{i}, 'Position');
    set_param(B{i}, 'Position', [p(1), p(2), p(3), p(2) + pitch * n]);   % exact pitch / 정확한 간격
end
end

function yb = notes_bottom(sys)
A = find_system(sys, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'annotation');
yb = 20; y = 15;
for a = A(:)'
    p = get_param(a, 'Position');            % [l t r b]
    h = p(4) - p(2); w = p(3) - p(1);
    set_param(a, 'Position', [30, y, 30 + w, y + h]);
    y = y + h + 10; yb = y;
end
end

function hug_terminators(sys)
% a Terminator or a Goto with a single feed sits right after its source port when that spot is clear,
% so its short line crosses nothing
% 선 하나로만 받는 Terminator·Goto 는 자리가 비어 있으면 출력 포트 바로 뒤로, 짧은 선이 아무것도 지나지 않게
T = [find_system(sys, 'SearchDepth', 1, 'LookUnderMasks', 'all', 'BlockType', 'Terminator'); ...
     find_system(sys, 'SearchDepth', 1, 'LookUnderMasks', 'all', 'BlockType', 'Goto')];
B = find_system(sys, 'SearchDepth', 1, 'LookUnderMasks', 'all', 'Type', 'block'); B = B(~strcmp(B, sys));
L = find_system(sys, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
for i = 1:numel(T)
    l = get_param(T{i}, 'LineHandles'); l = l.Inport;
    if l < 0 || numel(get_param(l, 'DstBlockHandle')) ~= 1, continue, end
    q = get_param(get_param(l, 'SrcPortHandle'), 'Position');
    p = get_param(T{i}, 'Position'); w = p(3) - p(1); h = p(4) - p(2);
    r = [q(1) + 10, q(2) - h / 2, q(1) + 10 + w, q(2) + h / 2];
    if r(1) >= p(1), continue, end                 % already there / 이미 가까움
    free = true;
    for k = 1:numel(B)
        if strcmp(B{k}, T{i}), continue, end
        o = get_param(B{k}, 'Position');
        if r(1) < o(3) && o(1) < r(3) && r(2) < o(4) && o(2) < r(4), free = false; break, end
    end
    if free
        seg = {};
        for x = L(:)', if x ~= l, seg{end+1} = get_param(x, 'Points'); end, end %#ok<AGROW>
        free = ~crossed(r - [8 0 0 0], seg);
    end
    if ~free, continue, end
    delete_line(l);
    set_param(T{i}, 'Position', r);
    add_line(sys, [q; q(1) + 5, q(2)]);
    L = find_system(sys, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
end
end

function clear_selectors(sys)
% a Bus Selector crossed by a foreign line slides right (toward the ports it feeds) to a clear spot;
% its lines are horizontal at both ends, so they follow
% 다른 선이 지나가는 Bus Selector 는 받는 포트 쪽으로 빈 자리까지 옮긴다 (양끝 선이 수평이라 따라온다)
S = find_system(sys, 'SearchDepth', 1, 'LookUnderMasks', 'all', 'BlockType', 'BusSelector');
L = find_system(sys, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
for i = 1:numel(S)
    h = get_param(S{i}, 'Handle'); p = get_param(S{i}, 'Position');
    seg = {};
    for l = L(:)'
        if get_param(l, 'SrcBlockHandle') == h || any(get_param(l, 'DstBlockHandle') == h), continue, end
        seg{end+1} = get_param(l, 'Points'); %#ok<AGROW>
    end
    if ~crossed(p, seg), continue, end
    ph = get_param(S{i}, 'PortHandles'); xr = inf;
    for o = ph.Outport
        d = get_param(get_param(o, 'Line'), 'DstPortHandle');
        for q = d(d > 0)', r = get_param(q, 'Position'); xr = min(xr, r(1)); end
    end
    for x = xr - 20:-5:p(3) + 5
        r = [x - (p(3) - p(1)), p(2), x, p(4)];
        if ~crossed(r, seg), set_param(S{i}, 'Position', r); break, end
    end
end
end

function c = crossed(r, seg)
r = r + [3 3 -3 -3]; c = false;
for k = 1:numel(seg)
    P = seg{k};
    for j = 1:size(P, 1) - 1
        a = P(j, :); b = P(j + 1, :);
        if max(a(1), b(1)) > r(1) && min(a(1), b(1)) < r(3) && max(a(2), b(2)) > r(2) && min(a(2), b(2)) < r(4)
            c = true; return
        end
    end
end
end
