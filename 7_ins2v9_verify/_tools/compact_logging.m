function compact_logging(lg)
%COMPACT_LOGGING  Logging box with a few Bus Selectors and straight lines only.
%   The run-log Mux has one input per logged signal. Each input is fed by a one-output
%   Bus Selector (or a Constant, or a selector -> conversion block). Runs of plain
%   selector inputs become ONE Bus Selector with the same signal paths, the same height
%   per port as the Mux (20 px), so every line is straight. Constants and conversion
%   blocks stay at the height of their port. The Inport feeds the selectors through one
%   vertical bus line on the left. No Goto/From. The logged values do not change.
%
%   기록 Mux 의 입력마다 달린 1출력 Bus Selector 들을, 연속 구간마다 셀렉터 하나로 합친다.
%   셀렉터 포트 간격을 Mux 와 같게(20 px) 두어 모든 선이 일자. 상수·형변환 블록은 그
%   포트 높이에. Inport 는 왼쪽 세로 버스 선 하나로 셀렉터에 들어간다. 태그 없음.

PITCH = 20;
mx = find_system(lg, 'SearchDepth', 1, 'BlockType', 'Mux');
[~, k] = max(cellfun(@(b) str2double(get_param(b, 'Inputs')), mx)); mx = mx{k};
inp = find_system(lg, 'SearchDepth', 1, 'BlockType', 'Inport'); inp = inp{1};
ph = get_param(mx, 'PortHandles');
n = numel(ph.Inport);

% what feeds each Mux input / Mux 입력마다 무엇이 들어오나
kind = cell(n, 1); path = cell(n, 1); blk = cell(n, 1);
for i = 1:n
    l = get_param(ph.Inport(i), 'Line');
    s = get_param(l, 'SrcBlockHandle');
    switch get_param(s, 'BlockType')
        case 'BusSelector'
            kind{i} = 'sel'; path{i} = out_name(l);
        case 'Constant'
            kind{i} = 'const'; blk{i} = getfullname(s);
        otherwise                                  % conversion block fed by a selector
            kind{i} = 'via'; blk{i} = getfullname(s);
            q = get_param(s, 'PortHandles');
            path{i} = out_name(get_param(q.Inport(1), 'Line'));
    end
end

% clear everything in front of the Mux except constants and conversion blocks
% Mux 앞은 상수·형변환 블록만 남기고 지운다
keep = [blk(~strcmp(kind, 'sel')); {inp; mx}];
B = find_system(lg, 'SearchDepth', 1, 'Type', 'block');
B = B(~strcmp(B, lg));
down = downstream(mx);
for i = 1:numel(B)
    if any(strcmp(B{i}, keep)) || any(strcmp(B{i}, down)), continue, end
    del_lines(B{i}); delete_block(B{i});
end
for i = 1:numel(keep), del_lines(keep{i}); end

% Mux and the chain after it / Mux 와 그 뒤
x0 = 700; y0 = 60;
pm = get_param(mx, 'Position');
set_param(mx, 'Position', [x0, y0, x0 + (pm(3) - pm(1)), y0 + PITCH * n]);
ph = get_param(mx, 'PortHandles');
py = @(i) y0 + PITCH * (i - 0.5);
place_chain(lg, mx, down, y0 + PITCH * n / 2);

% Inport and bus trunk / Inport 와 버스 세로선
set_param(inp, 'Position', [40, y0 - 7, 70, y0 + 7]);
pq = get_param(inp, 'PortHandles');
pin = get_param(pq.Outport, 'Position');
xt = 120;                                   % trunk x / 세로선 x

i = 1; g = 0;
while i <= n
    switch kind{i}
        case 'sel'
            j = i;
            while j < n && strcmp(kind{j + 1}, 'sel'), j = j + 1; end
            g = g + 1;
            s = add_block('simulink/Signal Routing/Bus Selector', sprintf('%s/sel_%d', lg, g), ...
                'OutputSignals', strjoin(path(i:j), ','), 'ShowName', 'off', ...
                'Position', [x0 - 200, y0 + PITCH * (i - 1), x0 - 195, y0 + PITCH * j]);
            sp = get_param(s, 'PortHandles');
            for k = i:j, add_line(lg, sp.Outport(k - i + 1), ph.Inport(k)); end
            bus(sp.Inport);
            i = j + 1;
        case 'const'
            p = get_param(blk{i}, 'Position'); w = p(3) - p(1); h = p(4) - p(2);
            set_param(blk{i}, 'Position', [x0 - 60 - w, py(i) - h / 2, x0 - 60, py(i) + h / 2]);
            q = get_param(blk{i}, 'PortHandles'); add_line(lg, q.Outport, ph.Inport(i));
            i = i + 1;
        case 'via'
            p = get_param(blk{i}, 'Position'); w = min(p(3) - p(1), 90); h = p(4) - p(2);
            set_param(blk{i}, 'Position', [x0 - 60 - w, py(i) - h / 2, x0 - 60, py(i) + h / 2]);
            g = g + 1;
            s = add_block('simulink/Signal Routing/Bus Selector', sprintf('%s/sel_%d', lg, g), ...
                'OutputSignals', path{i}, 'ShowName', 'off', ...
                'Position', [x0 - 200, py(i) - PITCH / 2, x0 - 195, py(i) + PITCH / 2]);
            sp = get_param(s, 'PortHandles'); q = get_param(blk{i}, 'PortHandles');
            add_line(lg, sp.Outport, q.Inport(1)); add_line(lg, q.Outport, ph.Inport(i));
            bus(sp.Inport);
            i = i + 1;
    end
end

    function bus(port)
        % Inport -> trunk -> selector / Inport 에서 세로선을 거쳐 셀렉터로
        r = get_param(port, 'Position');
        add_line(lg, [pin; xt pin(2); xt r(2); r]);
    end
end

function nm = out_name(l)
% selector output signal feeding line L / 선 L 을 내는 셀렉터 출력 신호 이름
s = get_param(l, 'SrcBlockHandle');
o = strsplit(get_param(s, 'OutputSignals'), ',');
nm = o{get_param(get_param(l, 'SrcPortHandle'), 'PortNumber')};
q = get_param(s, 'PortHandles'); li = get_param(q.Inport(1), 'Line');   % nested selector: full path
if strcmp(get_param(get_param(li, 'SrcBlockHandle'), 'BlockType'), 'BusSelector')     % 겹친 셀렉터는 전체 경로
    nm = [out_name(li) '.' nm];
end
end

function d = downstream(b)
% blocks after B along its output lines / B 출력 뒤로 이어진 블록
d = {}; todo = {b};
while ~isempty(todo)
    x = todo{1}; todo(1) = [];
    l = get_param(x, 'LineHandles');
    for o = l.Outport(:)'
        if o < 0, continue, end
        for h = get_param(o, 'DstBlockHandle')'
            if h < 0, continue, end
            nm = getfullname(h);
            if ~any(strcmp(nm, d)), d{end+1} = nm; todo{end+1} = nm; end %#ok<AGROW>
        end
    end
end
end

function place_chain(sys, mx, down, yc)
% the blocks after the Mux in one row at the Mux centre, straight lines
% Mux 뒤 블록을 Mux 가운데 높이 한 줄에, 선은 일자
x = get_param(mx, 'Position'); x = x(3) + 60;
prev = mx;
for i = 1:numel(down)
    p = get_param(down{i}, 'Position'); w = p(3) - p(1); h = p(4) - p(2);
    set_param(down{i}, 'Position', [x, round(yc - h / 2), x + w, round(yc - h / 2) + h]);
    x = x + w + 60;
    del_lines(down{i});
end
for i = 1:numel(down)
    q = get_param(down{i}, 'PortHandles');
    if isempty(q.Inport), continue, end
    src = prev; if i > 1, src = down{i - 1}; end
    sq = get_param(src, 'PortHandles');
    if get_param(q.Inport(1), 'Line') < 0, add_line(sys, sq.Outport(1), q.Inport(1)); end
end
end

function del_lines(b)
h = get_param(b, 'LineHandles');
f = fieldnames(h);
for k = 1:numel(f)
    v = h.(f{k}); v = v(v > 0);
    for j = 1:numel(v)
        try delete_line(v(j)); catch, end
    end
end
end
