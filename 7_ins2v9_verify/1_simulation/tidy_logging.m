function tidy_logging(lg)
%TIDY_LOGGING  Logging 서브시스템을 빗 모양으로 다시 짠다 (기록 열 순서·신호는 그대로)
%              Rebuilds the Logging subsystem as a comb (same runlog columns and signals)
%   원본: Bus Selector 12 개가 RL_Mux 188 입력에 엇갈려 연결 -> 선이 얽힘
%   여기: RL_Mux 입력마다 작은 Bus Selector 하나 (SYS_BUS 에서 같은 신호를 바로 선택), 포트 높이에 맞춰 수평선
%   Original: 12 Bus Selectors feed the 188 RL_Mux inputs interleaved -> tangled lines
%   Here: one small Bus Selector per RL_Mux input (same signal picked straight from SYS_BUS), level with its port
mx = [lg '/RL_Mux'];
n  = str2double(get_param(mx, 'Inputs'));
pc = get_param(mx, 'PortConnectivity');
src = cell(n, 1);                                   % {'bus', 경로} 또는 {'keep', 블록, 경로}
ph = get_param(mx, 'PortHandles');
lname = arrayfun(@(q) get_param(get_param(q, 'Line'), 'Name'), ph.Inport, 'uni', 0);   % 원래 선 이름 / original line names
for k = 1:n
    h = pc(k).SrcBlock;  p = pc(k).SrcPort + 1;
    if strcmp(get_param(h, 'BlockType'), 'BusSelector')
        src{k} = {'bus', bus_path(h, p)};
    elseif strcmp(get_param(h, 'BlockType'), 'Constant')
        src{k} = {'keep', h, ''};
    else                                            % Data Type Conversion 등: 입력을 다시 추적 / trace its input
        q = get_param(h, 'PortConnectivity');
        src{k} = {'keep', h, bus_path(q(1).SrcBlock, q(1).SrcPort + 1)};
    end
end
in = find_system(lg, 'SearchDepth', 1, 'BlockType', 'Inport');  in = in{1};
tw = find_system(lg, 'SearchDepth', 1, 'BlockType', 'ToWorkspace');
keepH = cellfun(@(s) s{2}, src(cellfun(@(s) strcmp(s{1}, 'keep'), src)), 'uni', 0);  keepH = [keepH{:}];
%  선과 필요 없는 블록 지우기 / delete lines and unneeded blocks
delete_line(find_system(lg, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line'));
B = find_system(lg, 'SearchDepth', 1, 'Type', 'Block');
for i = 2:numel(B)
    h = get_param(B{i}, 'Handle');
    if ~ismember(get_param(h, 'BlockType'), {'Inport', 'Mux', 'ToWorkspace'}) && ~ismember(h, keepH), delete_block(h); end
end
%  배치 / layout
dy = 16;  y0 = 80;  Hm = n * dy;  xs = 420;  xm = 900;
set_param(mx, 'Position', [xm y0 xm + 8 y0 + Hm]);
po = get_param(get_param(mx, 'PortHandles').Outport(1), 'Position');  Hm = 2*(po(2) - y0);   % 실제 높이 / actual height
set_param(in, 'Position', [100 y0 + Hm/2 - 7 130 y0 + Hm/2 + 7]);
for i = 1:numel(tw), set_param(tw{i}, 'Position', [1000 y0 + Hm/2 - 15 1100 y0 + Hm/2 + 15]); end
%  SYS_BUS 는 Goto 하나로 내보내고 선택기마다 From 으로 받는다 -> 모든 선이 수평 / one Goto, a From per selector -> all lines level
g = add_block('simulink/Signal Routing/Goto', [lg '/bus_g'], 'GotoTag', 'LOG_BUS', 'ShowName', 'off', ...
    'Position', [160 y0 + Hm/2 - 7 240 y0 + Hm/2 + 7]);
add_line(lg, [get_param(in, 'Name') '/1'], 'bus_g/1');
php = get_param(mx, 'PortHandles');
for k = 1:n
    pp = get_param(php.Inport(k), 'Position');  yc = pp(2);   % 실제 포트 높이 / actual port height
    s = src{k};
    if strcmp(s{1}, 'bus')
        b = add_block('simulink/Signal Routing/Bus Selector', sprintf('%s/sel_%03d', lg, k), ...
            'OutputSignals', s{2}, 'ShowName', 'off', 'Position', [xs yc - 6 xs + 6 yc + 6]);
        bus_from(lg, b, xs, yc);
        add_line(lg, [get_param(b, 'Name') '/1'], sprintf('RL_Mux/%d', k));
    else
        h = s{2};  w = 150;
        set_param(h, 'Position', [xm - 260 yc - 7 xm - 260 + w yc + 7]);
        if ~isempty(s{3})                           % 형변환: 앞에 선택기 / conversion: selector in front
            b = add_block('simulink/Signal Routing/Bus Selector', sprintf('%s/sel_%03d', lg, k), ...
                'OutputSignals', s{3}, 'ShowName', 'off', 'Position', [xs yc - 6 xs + 6 yc + 6]);
            bus_from(lg, b, xs, yc);
            add_line(lg, [get_param(b, 'Name') '/1'], [get_param(h, 'Name') '/1']);
        end
        l = add_line(lg, [get_param(h, 'Name') '/1'], sprintf('RL_Mux/%d', k));  set_param(l, 'Name', lname{k});
    end
end
add_line(lg, 'RL_Mux/1', [get_param(tw{1}, 'Name') '/1']);
end

function bus_from(lg, b, xs, yc)
%  선택기 b 왼쪽에 같은 높이로 From [LOG_BUS] / a From [LOG_BUS] level with selector b
    f = add_block('simulink/Signal Routing/From', [lg '/bus_f'], 'MakeNameUnique', 'on', 'GotoTag', 'LOG_BUS', ...
        'ShowName', 'off', 'Position', [xs - 110, yc - 7, xs - 30, yc + 7]);
    add_line(lg, [get_param(f, 'Name') '/1'], [get_param(b, 'Name') '/1']);
end

function path = bus_path(h, p)
%  Bus Selector h 의 출력 p 가 고르는 신호의 SYS_BUS 기준 전체 경로 / full SYS_BUS path of output p of selector h
    sig = strsplit(get_param(h, 'OutputSignals'), ',');
    path = strtrim(sig{p});
    q = get_param(h, 'PortConnectivity');
    up = q(1).SrcBlock;
    if strcmp(get_param(up, 'BlockType'), 'BusSelector')
        path = [bus_path(up, q(1).SrcPort + 1) '.' path];
    end
end
