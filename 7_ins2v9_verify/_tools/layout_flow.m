function layout_flow(sys, top)
%LAYOUT_FLOW  Left-to-right layered layout of one system, lines drawn by hand.
%   layout_flow(sys, top)
%     1. feedback lines (cycles) become a Goto/From pair, all other lines stay lines
%     2. columns by signal order; blocks without inputs sit just before their user
%     3. long lines get a reserved slot in every column they pass (no line through a block)
%     4. column order by barycentre sweeps, each block placed so that its first input
%        port is at the height of its source port (straight line when possible)
%     5. every line redrawn: horizontal runs, vertical jogs only in the gaps between
%        columns, one vertical track per jog
%   TOP is the first usable y (annotations stay above). Default 120.
%
%   한 시스템을 왼쪽→오른쪽 층으로 배치하고 선을 직접 그린다.
%   되먹임 선만 Goto/From 으로 바꾸고, 나머지는 모두 선으로 잇는다. 긴 선은 지나가는
%   열마다 자리를 잡아 블록을 가로지르지 않는다. 꺾임은 열 사이 틈에서만 직각으로.

if nargin < 2, top = 120; end
cut_feedback(sys);
for it = 1:5                       % lines over 2+ columns -> tags / 긴 선은 태그로
    [B, E] = graph(sys);
    if isempty(B), return, end
    layer = layers_of(B, E);
    long = layer(E(:, 2)) - layer(E(:, 1)) > 3 & ~is_bus(E);   % up to 3 columns: line
    if ~any(long), break, end
    cut_long(sys, E(long, :));
end
[B, E] = graph(sys);
N = numel(B);
bt = get_param(B, 'BlockType');
P = cell2mat(get_param(B, 'Position'));
W = P(:, 3) - P(:, 1); Hh = P(:, 4) - P(:, 2);
layer = layers_of(B, E);
isIn = strcmp(bt, 'Inport'); isOut = strcmp(bt, 'Outport');
busE = is_bus(E);
Eall = E; E = E(~busE, :);          % bus lines are drawn separately / 버스 선은 따로 그림
busSel = unique(Eall(busE, 2));
busIn = unique(Eall(busE, 1));
nl = max(layer) + 1;

% ---- nodes incl. dummies / 가상 노드 -----------------------------------------
nodeL = layer; nodeH = Hh; isD = false(N, 1);
chain = cell(size(E, 1), 1);
for k = 1:size(E, 1)
    seq = E(k, 1);
    for l = layer(E(k, 1)) + 1:layer(E(k, 2)) - 1
        nodeL(end+1, 1) = l; nodeH(end+1, 1) = 0; isD(end+1, 1) = true; %#ok<AGROW>
        seq(end+1) = numel(nodeL); %#ok<AGROW>
    end
    chain{k} = [seq E(k, 2)];
end
M = numel(nodeL);
pred = cell(M, 1); succ = cell(M, 1);   % [node, frac]
for k = 1:size(E, 1)
    q = chain{k};
    fs = port_frac(E(k, 3)); fd = port_frac(E(k, 4));
    for j = 1:numel(q) - 1
        a = fs; if j > 1, a = 0.5; end
        b = fd; if j < numel(q) - 1, b = 0.5; end
        succ{q(j)}(end+1, :) = [q(j + 1), b];
        pred{q(j + 1)}(end+1, :) = [q(j), a];
    end
end
inE = cell(M, 1); outE = cell(M, 1);     % [edge, index in chain]
for k = 1:size(E, 1)
    q = chain{k};
    for j = 1:numel(q)
        if j > 1, inE{q(j)}(end+1, :) = [k, j]; end
        if j < numel(q), outE{q(j)}(end+1, :) = [k, j]; end
    end
end

% ---- order inside columns / 열 안 순서 ----------------------------------------
pos = zeros(M, 1);
y0 = [P(:, 2); zeros(M - N, 1)];
for k = 1:size(E, 1)
    q = chain{k};
    for j = 2:numel(q) - 1, y0(q(j)) = P(E(k, 1), 2); end
end
cols = cell(nl, 1);
for c = 1:nl
    m = find(nodeL == c - 1);
    yk = y0(m);
    [~, o] = sort(yk); cols{c} = m(o)';
    pos(cols{c}) = 1:numel(cols{c});
end
for sweep = 1:8
    if mod(sweep, 2), rng = 2:nl; nb = pred; else, rng = nl - 1:-1:1; nb = succ; end
    for c = rng
        m = cols{c};
        bc = zeros(size(m));
        for j = 1:numel(m)
            v = nb{m(j)};
            if isempty(v), bc(j) = pos(m(j)); else, bc(j) = mean(pos(v(:, 1)) + v(:, 2) - 0.5); end
        end
        [~, o] = sort(bc + 1e-6 * (1:numel(m)));
        cols{c} = m(o); pos(cols{c}) = 1:numel(m);
    end
end

% ---- y / 높이 -------------------------------------------------------------------
yv = y0;
for pass = 1:4
    for c = 1:nl
        m = cols{c};
        if isempty(m), continue, end
        want = zeros(size(m));
        for j = 1:numel(m), want(j) = desired(m(j), pass); end
        if pass > 1                       % order by wanted height / 원하는 높이 순
            [want, o] = sort(want + 1e-6 * (1:numel(m))); m = m(o); cols{c} = m;
        end
        gap = 18 * ones(size(m)); gap(isD(m)) = 12;
        rr = m(m <= N); tg = rr(ismember(bt(rr), {'Goto', 'From'}));
        gap(ismember(m, tg)) = 6;
        nxtD = [isD(m(2:end)); false]; gap(isD(m(:)) | nxtD) = 6;   % lines pass close / 선은 블록 가까이 지나감
        yy = fit_order(want(:), nodeH(m(:)) + gap(:), top);
        yv(m) = yy;
    end
end
% squeeze empty horizontal bands (no block in any column) / 모든 열에서 빈 가로 띠 제거
[ys, o] = sort(yv); ye = ys + nodeH(o);
cut = []; reach = ye(1);
for k = 2:numel(ys)
    if ys(k) - reach > 40, cut(end+1, :) = [reach, ys(k) - reach - 40]; end %#ok<AGROW>
    reach = max(reach, ye(k));
end
sh = zeros(size(yv));
for k = 1:size(cut, 1), sh(yv > cut(k, 1)) = sh(yv > cut(k, 1)) + cut(k, 2); end
yv = yv - sh;
yv = yv - min(yv(1:N)) + top;      % start right under the notes / 설명 바로 아래에서 시작
if ~isempty(busIn)                 % bus Inport above everything, bus line along the top
    yv = yv + 30;
    for b = busIn(:)', yv(b) = top; end
end

% ---- x and tracks / 열 x 와 꺾임 자리 -------------------------------------------
colw = zeros(nl, 1);
for c = 1:nl
    r = cols{c}(cols{c} <= N);
    if ~isempty(r), colw(c) = max(W(r)); end
end
lab = zeros(nl, 1); jogs = cell(nl, 1);
for k = 1:size(E, 1)
    q = chain{k};
    nm = get_param(get_param(E(k, 3), 'Line'), 'Name');
    c1 = layer(E(k, 1)) + 1;
    lab(c1) = max(lab(c1), 7 * numel(nm));
    for j = 1:numel(q) - 1
        ya = node_y(k, j); yb2 = node_y(k, j + 1);
        if abs(ya - yb2) > 0.5
            jogs{nodeL(q(j)) + 1}(end+1, :) = [k, j, ya, yb2];
        end
    end
end
x0 = zeros(nl, 1); gapx = zeros(nl, 1); x = 30;
for c = 1:nl
    x0(c) = x;
    gapx(c) = max([45, lab(c) + 30, 10 * size(jogs{c}, 1) + 30]);
    x = x + colw(c) + gapx(c);
end
track = containers.Map('KeyType', 'char', 'ValueType', 'double');
for c = 1:nl
    J = jogs{c};
    if isempty(J), continue, end
    dn = J(:, 4) > J(:, 3);
    key = zeros(size(J, 1), 1);
    key(dn) = -J(dn, 3) - 1e-3 * J(dn, 4);      % going down: lower start -> further left
    key(~dn) = J(~dn, 3) + 1e-3 * J(~dn, 4);    % going up: higher start -> further left
    [~, o] = sort(key);
    xs = x0(c) + colw(c) + 12;
    xe = x0(c) + colw(c) + gapx(c) - 12;
    for j = 1:numel(o)
        track(sprintf('%d_%d', J(o(j), 1), J(o(j), 2))) = round(xs + (xe - xs) * j / (numel(o) + 1));
    end
end

% ---- move blocks / 블록 이동 -------------------------------------------------
for i = 1:N
    xl = x0(layer(i) + 1);
    if W(i) < colw(layer(i) + 1) && ~isempty(outE{i}) && isempty(inE{i})
        xl = x0(layer(i) + 1) + colw(layer(i) + 1) - W(i);   % sources hug the right edge
    end
    set_param(B{i}, 'Position', [xl, yv(i), xl + W(i), yv(i) + Hh(i)]);
end

% ---- bus selectors: outputs at the exact heights of the ports they feed ------------
% 버스 셀렉터 출력 높이를 받는 포트 높이에 정확히 맞춤
for b = busSel(:)'
    k = find(E(:, 1) == b);
    if isempty(k), continue, end
    pb = get_param(B{b}, 'PortHandles');
    yt = zeros(numel(pb.Outport), 1);
    for j = 1:numel(pb.Outport)
        kk = k(E(k, 3) == pb.Outport(j));
        if isempty(kk), yt(j) = NaN; continue, end
        r = get_param(E(kk(1), 4), 'Position'); yt(j) = r(2);
    end
    if any(isnan(yt)), continue, end
    n = numel(yt);
    if n == 1, pch = 24; else, pch = (yt(end) - yt(1)) / (n - 1); end
    if pch < 8 || any(abs(diff(yt) - pch) > 1), continue, end    % not evenly spaced
    q = get_param(B{b}, 'Position');
    r = [q(1), round(yt(1) - pch / 2), q(3), round(yt(1) - pch / 2 + n * pch)];
    hit = false;                                  % keep clear of other blocks / 겹치면 그대로
    for o = setdiff(1:N, b)
        qo = get_param(B{o}, 'Position');
        if r(1) < qo(3) + 4 && qo(1) < r(3) + 4 && r(2) < qo(4) + 4 && qo(2) < r(4) + 4, hit = true; break, end
    end
    if ~hit, set_param(B{b}, 'Position', r); end
end

% ---- bus lines along the top / 위쪽 버스 선 -------------------------------------
for k = find(busE(:))'
    sp0 = Eall(k, 3); dp0 = Eall(k, 4);
    l = get_param(sp0, 'Line'); if l > 0, nmb = get_param(l, 'Name'); delete_line(l); else, nmb = ''; end
end
for k = find(busE(:))'
    sp0 = Eall(k, 3); dp0 = Eall(k, 4);
    s0 = get_param(sp0, 'Position'); d0 = get_param(dp0, 'Position');
    xg = x0(layer(Eall(k, 2)) + 1) - 10;           % gap left of the column / 열 왼쪽 틈
    xd = xg;                                       % rightmost clear drop between gap and selector
    for xc = d0(1) - 10:-5:xg                      % 틈과 셀렉터 사이에서 가장 오른쪽의 빈 자리
        if ~hits_any(sys, [xc s0(2); xc d0(2); d0], B{Eall(k, 2)}), xd = xc; break, end
    end
    add_line(sys, simplify([s0; xd s0(2); xd d0(2); d0]));
end
if any(busE)
    try set_param(get_param(Eall(find(busE, 1), 3), 'Line'), 'Name', nmb); catch, end
end

% ---- draw lines / 선 그리기 ---------------------------------------------------
sps = unique(E(:, 3));
nms = cell(numel(sps), 1);
for k = 1:numel(sps)
    l = get_param(sps(k), 'Line'); nms{k} = '';
    if l > 0, nms{k} = get_param(l, 'Name'); delete_line(l); end
end
PT = cell(size(E, 1), 1);
for k = 1:size(E, 1)
    q = chain{k};
    s = get_param(E(k, 3), 'Position'); d = get_param(E(k, 4), 'Position');
    pts = s; yc = s(2);
    for j = 1:numel(q) - 1
        ky = sprintf('%d_%d', k, j);
        yn = node_y(k, j + 1);
        if j == numel(q) - 1, yn = d(2); end
        if isKey(track, ky) && abs(yn - yc) > 0.5
            pts(end+1, :) = [track(ky), yc]; pts(end+1, :) = [track(ky), yn]; %#ok<AGROW>
            yc = yn;
        end
    end
    pts(end+1, :) = d; %#ok<AGROW>
    PT{k} = simplify(pts);
end
% one source: farthest branch first, the others split off from it (one label)
% 소스 하나: 가장 먼 가지를 먼저, 나머지는 그 선 위에서 갈라짐 (이름표 하나)
for sp0 = sps(:)'
    ks = find(E(:, 3) == sp0);
    x2 = cellfun(@(p) p(2, 1), PT(ks));
    [~, o] = sort(x2, 'descend'); ks = ks(o);
    for r = 1:numel(ks)
        pts = PT{ks(r)};
        if r > 1 && size(pts, 1) > 2, pts = pts(2:end, :); end
        try add_line(sys, pts); catch, end
        if get_param(E(ks(r), 4), 'Line') < 0
            try add_line(sys, PT{ks(r)}); catch, end
        end
        if get_param(E(ks(r), 4), 'Line') < 0
            add_line(sys, E(ks(r), 3), E(ks(r), 4), 'autorouting', 'smart');
        end
    end
end
for k = 1:numel(sps)
    if ~isempty(nms{k})
        try set_param(get_param(sps(k), 'Line'), 'Name', nms{k}); catch, end
    end
end

    % ---- helpers / 보조 함수 ------------------------------------------------------
    function w = desired(v_, pass)
        pv_ = inE{v_};
        if isempty(pv_)
            if pass > 1 && ~isempty(outE{v_})
                ww_ = zeros(size(outE{v_}, 1), 1);
                for r_ = 1:numel(ww_)
                    k_ = outE{v_}(r_, 1); j_ = outE{v_}(r_, 2);
                    ww_(r_) = node_y(k_, j_ + 1) - off(k_, j_);
                end
                w = median(ww_);
            else
                w = yv(v_);
            end
            return
        end
        % the input with the lowest port number / 번호가 가장 작은 입력
        ww_ = zeros(size(pv_, 1), 1);           % median over the inputs / 입력 높이 중앙값
        for r_ = 1:numel(ww_)
            k_ = pv_(r_, 1); j_ = pv_(r_, 2);
            ww_(r_) = node_y(k_, j_ - 1) - off(k_, j_);
        end
        w = median(ww_);
    end

    function o_ = off(k_, j_)
        % port offset of chain node j_ of edge k_ from its top / 노드 위 끝에서 포트까지
        q_ = chain{k_}; v_ = q_(j_);
        if isD(v_), o_ = 0; return, end
        if j_ == 1, r_ = get_param(E(k_, 3), 'Position'); else, r_ = get_param(E(k_, 4), 'Position'); end
        o_ = r_(2) - P(v_, 2);
    end

    function y = node_y(k_, j_)
        y = yv(chain{k_}(j_)) + off(k_, j_);
    end
end

% ============================================================================
function layer = layers_of(B, E)
% columns: longest path, then pull right, inputs left, outputs right / 열 번호
N = numel(B);
bt = get_param(B, 'BlockType');
layer = zeros(N, 1);
for it = 1:N
    ch = false;
    for k = 1:size(E, 1)
        if layer(E(k, 2)) < layer(E(k, 1)) + 1
            layer(E(k, 2)) = layer(E(k, 1)) + 1; ch = true;
        end
    end
    if ~ch, break, end
end
isIn = strcmp(bt, 'Inport'); isOut = strcmp(bt, 'Outport');
for it = 1:3
    for i = 1:N
        if isIn(i) || isOut(i), continue, end
        s = E(E(:, 1) == i, 2);
        if isempty(s), continue, end
        p = E(E(:, 2) == i, 1);
        lim = min(layer(s)) - 1;
        while layer(i) < lim && (isempty(p) || numel(s) >= numel(p))
            layer(i) = layer(i) + 1;
        end
    end
end
layer(isIn) = 0;
if any(isOut) && any(~isOut), layer(isOut) = max(layer(~isOut)) + 1; end
end

function cut_long(sys, E)
% one Goto per source port, one From per destination / 소스 포트마다 Goto 하나, 목적지마다 From
G = find_system(sys, 'SearchDepth', 1, 'BlockType', 'Goto');
used = get_param(G, 'GotoTag'); if ischar(used), used = {used}; end
for sp = unique(E(:, 3))'
    dps = E(E(:, 3) == sp, 4);
    l = get_param(sp, 'Line');
    nm = get_param(l, 'Name');
    % reuse a Goto already on this signal / 이미 달린 Goto 재사용
    dall = get_param(l, 'DstPortHandle'); dall = dall(dall > 0);
    tag = '';
    for q = dall(:)'
        b = get_param(q, 'Parent');
        if strcmp(get_param(b, 'BlockType'), 'Goto'), tag = get_param(b, 'GotoTag'); end
    end
    src = get_param(sp, 'Parent');                 % source is a From: reuse its tag, no relay
    if strcmp(get_param(src, 'BlockType'), 'From'), tag = get_param(src, 'GotoTag'); end   % 소스가 From 이면 그 태그를 그대로
    keep = setdiff(dall, dps);
    delete_line(l);
    if isempty(keep) && strcmp(get_param(src, 'BlockType'), 'From'), delete_block(src); end
    for q = keep(:)', add_line(sys, sp, q, 'autorouting', 'smart'); end
    if isempty(tag)
        if isempty(nm)
            pb = get_param(sp, 'Parent');
            nm0 = sprintf('%s_%d', get_param(pb, 'Name'), get_param(sp, 'PortNumber'));
        else
            nm0 = nm;
        end
        nm0 = regexprep(nm0, '[<>]', '');
        tag = matlab.lang.makeUniqueStrings(matlab.lang.makeValidName(nm0), used);
        used{end+1} = tag; %#ok<AGROW>
        ps = get_param(sp, 'Position');
        g = add_block('simulink/Signal Routing/Goto', [sys '/tag_goto'], 'MakeNameUnique', 'on', ...
            'GotoTag', tag, 'ShowName', 'off', 'Position', [ps(1)+30, ps(2)-7, ps(1)+52+7*numel(tag), ps(2)+7]);
        gp = get_param(g, 'PortHandles');
        add_line(sys, sp, gp.Inport, 'autorouting', 'smart');
    end
    for q = dps(:)'
        pd = get_param(q, 'Position');
        f = add_block('simulink/Signal Routing/From', [sys '/tag_from'], 'MakeNameUnique', 'on', ...
            'GotoTag', tag, 'ShowName', 'off', 'Position', [pd(1)-52-7*numel(tag), pd(2)-7, pd(1)-30, pd(2)+7]);
        fp = get_param(f, 'PortHandles');
        add_line(sys, fp.Outport, q, 'autorouting', 'smart');
    end
    if ~isempty(nm) && getSimulinkBlockHandle(src) > 0, try set_param(get_param(sp, 'Line'), 'Name', nm); catch, end, end
end
end

function [B, E] = graph(sys)
B = find_system(sys, 'SearchDepth', 1, 'LookUnderMasks', 'all', 'Type', 'block');
B = B(~strcmp(B, sys));
h = cellfun(@(b) get_param(b, 'Handle'), B);
E = zeros(0, 4);
for i = 1:numel(B)
    ph = get_param(B{i}, 'PortHandles');
    for sp = ph.Outport(:)'
        l = get_param(sp, 'Line');
        if l < 0, continue, end
        dp = get_param(l, 'DstPortHandle');
        for q = dp(:)'
            if q < 0, continue, end
            j = find(h == get_param(get_param(q, 'Parent'), 'Handle'), 1);
            if ~isempty(j), E(end+1, :) = [i j sp q]; end %#ok<AGROW>
        end
    end
end
end

function cut_feedback(sys)
% feedback lines -> Goto/From / 되먹임 선을 태그로
[B, E] = graph(sys);
N = numel(B);
if N == 0, return, end
P = cell2mat(get_param(B, 'Position'));
[~, st] = sort(P(:, 1));
state = zeros(N, 1); fb = false(size(E, 1), 1);
for v = st(:)'
    if state(v) == 0, dfs(v); end
end
k = find(fb);
used = {};
for j = 1:numel(k)
    sp = E(k(j), 3); dp = E(k(j), 4);
    l = get_param(sp, 'Line');
    nm = get_param(l, 'Name');
    if isempty(nm), tag = sprintf('fb%d', j); else, tag = matlab.lang.makeValidName(nm); end
    tag = matlab.lang.makeUniqueStrings(tag, used); used{end+1} = tag; %#ok<AGROW>
    dd = get_param(l, 'DstPortHandle'); dd = dd(dd > 0 & dd ~= dp);
    delete_line(l);
    for q = dd(:)', add_line(sys, sp, q, 'autorouting', 'smart'); end
    ps = get_param(sp, 'Position'); pd = get_param(dp, 'Position');
    g = add_block('simulink/Signal Routing/Goto', [sys '/fb_goto'], 'MakeNameUnique', 'on', ...
        'GotoTag', tag, 'ShowName', 'off', 'Position', [ps(1)+30, ps(2)-7, ps(1)+52+7*numel(tag), ps(2)+7]);
    f = add_block('simulink/Signal Routing/From', [sys '/fb_from'], 'MakeNameUnique', 'on', ...
        'GotoTag', tag, 'ShowName', 'off', 'Position', [pd(1)-52-7*numel(tag), pd(2)-7, pd(1)-30, pd(2)+7]);
    gp = get_param(g, 'PortHandles'); fp = get_param(f, 'PortHandles');
    add_line(sys, sp, gp.Inport, 'autorouting', 'smart');
    add_line(sys, fp.Outport, dp, 'autorouting', 'smart');
    if ~isempty(nm), try set_param(get_param(sp, 'Line'), 'Name', nm); catch, end, end
end

    function dfs(v)
        state(v) = 1;
        for kk = find(E(:, 1) == v)'
            w = E(kk, 2);
            if state(w) == 1, fb(kk) = true;
            elseif state(w) == 0, dfs(w);
            end
        end
        state(v) = 2;
    end
end

function f = port_frac(q)
b = get_param(q, 'Parent'); ph = get_param(b, 'PortHandles');
t = get_param(q, 'PortType');
switch t
    case 'outport', n = numel(ph.Outport);
    case 'inport',  n = max(1, numel(ph.Inport));
    otherwise, f = 0; return
end
f = (get_param(q, 'PortNumber') - 0.5) / n;
end

function p = simplify(p)
% drop repeated and collinear points / 겹친 점·일직선 점 제거
k = true(size(p, 1), 1);
for i = 2:size(p, 1)
    if all(abs(p(i, :) - p(i - 1, :)) < 0.5), k(i) = false; end
end
p = p(k, :);
k = true(size(p, 1), 1);
for i = 2:size(p, 1) - 1
    a = p(i - 1, :); b = p(i, :); c = p(i + 1, :);
    if (abs(a(1) - b(1)) < 0.5 && abs(b(1) - c(1)) < 0.5) || (abs(a(2) - b(2)) < 0.5 && abs(b(2) - c(2)) < 0.5)
        k(i) = false;
    end
end
p = p(k, :);
end

function y = fit_order(w, step, top)
% heights closest to W (least squares) keeping order and spacing (PAVA)
% 순서와 간격을 지키며 원하는 높이 W 에 가장 가까운 높이 (isotonic 회귀)
w = w(:); step = step(:);
if isscalar(w), y = max(round(w), top); return, end
off = [0; cumsum(step(1:end-1))];
z = w - off;
% pool adjacent violators / 인접 위반 묶기
v = z; n = ones(size(z)); k = 0; val = []; cnt = [];
for i = 1:numel(z)
    k = k + 1; val(k) = v(i); cnt(k) = n(i); %#ok<AGROW>
    while k > 1 && val(k - 1) > val(k)
        val(k - 1) = (val(k - 1) * cnt(k - 1) + val(k) * cnt(k)) / (cnt(k - 1) + cnt(k));
        cnt(k - 1) = cnt(k - 1) + cnt(k); k = k - 1;
    end
end
zz = repelem(val(1:k), cnt(1:k)); zz = zz(:);
zz = max(zz, top);
y = round(zz + off);
end

function b = is_bus(E)
% Inport -> Bus Selector lines / Inport 에서 Bus Selector 로 가는 선
b = false(size(E, 1), 1);
for k = 1:size(E, 1)
    a = get_param(E(k, 3), 'Parent'); c = get_param(E(k, 4), 'Parent');
    b(k) = strcmp(get_param(a, 'BlockType'), 'Inport') && strcmp(get_param(c, 'BlockType'), 'BusSelector');
end
end

function h = hits_any(sys, P, skip)
% does the polyline P enter any block of SYS (except block index SKIP's handle list order)?
% 꺾은선 P 가 SYS 의 블록 안으로 들어가는가
B = find_system(sys, 'SearchDepth', 1, 'LookUnderMasks', 'all', 'Type', 'block');
B = B(~strcmp(B, sys));
h = false;
for i = 1:numel(B)
    if strcmp(B{i}, skip), continue, end
    r = get_param(B{i}, 'Position') + [3 3 -3 -3];
    for j = 1:size(P, 1) - 1
        a = P(j, :); b = P(j + 1, :);
        if max(a(1), b(1)) > r(1) && min(a(1), b(1)) < r(3) && max(a(2), b(2)) > r(2) && min(a(2), b(2)) < r(4)
            h = true; return
        end
    end
end
end
