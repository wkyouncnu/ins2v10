function n = flat_select(sys)
%FLAT_SELECT  Replace chains of Bus Selectors with one small selector per user block.
%   n = flat_select(sys): for every Inport of SYS that feeds Bus Selectors, the tree of
%   selectors (selector -> selector -> ...) is replaced by one Bus Selector in front of
%   each block that uses the signals, its outputs in the order of that block's ports
%   ('Mission_Chart_bus.V_cmd', ...). Outputs that only went to a Terminator are dropped.
%   The Inport then feeds the selectors directly (layout_flow draws it as one bus line
%   along the top). Returns the number of selectors made.
%
%   Inport 뒤에 겹겹이 달린 Bus Selector 들을, 신호를 쓰는 블록마다 그 앞의 작은
%   셀렉터 하나로 바꾼다. 출력은 그 블록의 포트 순서. Terminator 로만 가던 출력은 버린다.

n = 0;
P = find_system(sys, 'SearchDepth', 1, 'BlockType', 'Inport');
for i = 1:numel(P)
    ph = get_param(P{i}, 'PortHandles');
    l = get_param(ph.Outport, 'Line');
    if l < 0, continue, end
    d = get_param(l, 'DstPortHandle'); d = d(d > 0);
    db = arrayfun(@(q) get_param(q, 'Parent'), d, 'UniformOutput', false);
    isSel = strcmp(get_param(db, 'BlockType'), 'BusSelector');
    if ~any(isSel), continue, end

    leaf = {}; use = []; dead = {};
    for k = find(isSel(:))'
        walk(db{k}, '');
    end
    if isempty(leaf), continue, end
    users = unique(arrayfun(@(q) get_param(get_param(q, 'Parent'), 'Handle'), use));

    for k = 1:numel(dead)
        if getSimulinkBlockHandle(dead{k}) > 0
            delete_lines(dead{k}); delete_block(dead{k});
        end
    end
    rest = d(~isSel(:));
    pin = get_param(P{i}, 'Name');
    for u = users(:)'
        mine = find(arrayfun(@(q) get_param(get_param(q, 'Parent'), 'Handle'), use) == u);
        pn = arrayfun(@(q) get_param(q, 'PortNumber'), use(mine));
        [pn, o] = sort(pn); mine = mine(o);
        un = get_param(u, 'Name');
        pu = get_param(u, 'Position');
        cut = [0, find(diff(pn(:)') > 1), numel(pn)];   % one selector per grp of adjacent ports
        for rr = 1:numel(cut) - 1                         % 이웃한 포트 묶음마다 셀렉터 하나
            grp = mine(cut(rr) + 1:cut(rr + 1));
            s = add_block('simulink/Signal Routing/Bus Selector', [sys '/' matlab.lang.makeValidName(['sel_' un])], ...
                'MakeNameUnique', 'on', 'OutputSignals', strjoin(leaf(grp), ','), 'ShowName', 'off', ...
                'Position', [pu(1) - 60, pu(2), pu(1) - 55, pu(4)]);
            sp = get_param(s, 'PortHandles');
            add_line(sys, ph.Outport, sp.Inport, 'autorouting', 'smart');
            for k = 1:numel(grp)
                add_line(sys, sp.Outport(k), use(grp(k)), 'autorouting', 'smart');
            end
        end
        n = n + 1;
    end
    for q = rest(:)'
        if get_param(q, 'Line') < 0, add_line(sys, ph.Outport, q, 'autorouting', 'smart'); end
    end
    l = get_param(ph.Outport, 'Line');
    if l > 0, try set_param(l, 'Name', pin); catch, end, end
end

    function walk(sel, prefix)
        dead{end+1} = sel;
        names = strsplit(get_param(sel, 'OutputSignals'), ',');
        sh = get_param(sel, 'PortHandles');
        for j = 1:numel(sh.Outport)
            path = names{j};
            if ~isempty(prefix), path = [prefix '.' path]; end
            ol = get_param(sh.Outport(j), 'Line');
            if ol < 0, continue, end
            dd = get_param(ol, 'DstPortHandle'); dd = dd(dd > 0);
            for q = dd(:)'
                b = get_param(q, 'Parent');
                switch get_param(b, 'BlockType')
                    case 'BusSelector'
                        walk(b, path);
                    case 'Terminator'
                        dead{end+1} = b;
                    otherwise
                        leaf{end+1} = path; use(end+1) = q;
                end
            end
        end
    end
end

function delete_lines(b)
h = get_param(b, 'LineHandles');
f = fieldnames(h);
for k = 1:numel(f)
    v = h.(f{k}); v = v(v > 0);
    for j = 1:numel(v)
        try delete_line(v(j)); catch, end
    end
end
end
