function sort_select(sys)
%SORT_SELECT  Reorder the outputs of every Bus Selector in SYS by the height of their users.
%   Only the order of the selector outputs changes; every signal keeps its destinations.
%   Bus Selector 출력 순서를 받는 블록의 높이 순으로 바꾼다. 연결 대상은 그대로.

S = find_system(sys, 'SearchDepth', 1, 'BlockType', 'BusSelector');
for i = 1:numel(S)
    names = strsplit(get_param(S{i}, 'OutputSignals'), ',');
    ph = get_param(S{i}, 'PortHandles');
    n = numel(ph.Outport);
    if n < 2 || numel(names) ~= n, continue, end
    dst = cell(n, 1); nm = cell(n, 1); yy = inf(n, 1);
    for k = 1:n
        l = get_param(ph.Outport(k), 'Line');
        if l < 0, continue, end
        d = get_param(l, 'DstPortHandle'); d = d(d > 0);
        dst{k} = d; nm{k} = get_param(l, 'Name');
        if ~isempty(d)
            yy(k) = min(arrayfun(@(q) [0 1] * get_param(q, 'Position')', d));
        end
    end
    [~, o] = sort(yy);
    if isequal(o(:)', 1:n), continue, end
    for k = 1:n
        l = get_param(ph.Outport(k), 'Line');
        if l > 0, delete_line(l); end
    end
    set_param(S{i}, 'OutputSignals', strjoin(names(o), ','));
    ph = get_param(S{i}, 'PortHandles');
    for k = 1:n
        for q = dst{o(k)}(:)'
            add_line(sys, ph.Outport(k), q, 'autorouting', 'smart');
        end
    end
end
end
