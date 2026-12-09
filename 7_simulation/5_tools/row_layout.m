function row_layout(sys, top, rowmax, names)
%ROW_LAYOUT  Row layout of one system: main blocks left to right with aligned tops, straight short lines.
%   row_layout(sys, top, rowmax)
%     top    : first usable y (notes stay above). Default 120
%     rowmax : row width that starts a new row [px]. Default 2400 (rows are balanced)
%     names  : main blocks in this order first (e.g. execution order of the controller boxes)
%   Rules
%     1. main blocks (everything except ports, tags, constants, bus selectors and terminators) are ordered
%        by signal flow and placed in one row, tops aligned, PITCH px per port, so equal port numbers sit
%        at equal heights. A long row is split into rows of about equal width
%     2. every input port gets its feeder right at its left: a From tag, a Constant, an Inport or a
%        Bus Selector whose outputs are at the port heights (its bus comes from a From tag)
%     3. every output port gets a Goto (or its Terminator / Outport) right at its right
%     4. two neighbours whose ports line up are joined by a straight line instead of a tag pair
%     5. blocks without ports (dashboard lamps, displays) keep their arrangement at the left
%   Line names are kept on every new line (bus element names come from them).

if nargin < 2 || isempty(top), top = 120; end
top = top + 40;                                   % room for enable/trigger tags above the row
if nargin < 3 || isempty(rowmax), rowmax = 2400; end
PITCH = 30;  GAP = 40;                            % 30 px per port: a port block (14 px) + its name label (14 px)
FEED = {'Inport', 'From', 'Constant', 'BusSelector', 'Clock', 'Ground'};
SINK = {'Outport', 'Goto', 'Terminator'};

B = blocks(sys);
if isempty(B), return, end
bt = get_param(B, 'BlockType');  if ischar(bt), bt = {bt}; end
H = cellfun(@(b) get_param(b, 'Handle'), B);
P0 = cell2mat(get_param(B, 'Position'));

%% ---- netlist: one row per (source port, destination port), with the line name
N = zeros(0, 2);  nm = {};
for i = 1:numel(B)
    ph = get_param(B{i}, 'PortHandles');
    for sp = ph.Outport(:)'
        l = get_param(sp, 'Line');  if l < 0, continue, end
        dp = get_param(l, 'DstPortHandle');  dp = dp(dp > 0);
        for q = dp(:)', N(end+1, :) = [sp q]; nm{end+1, 1} = get_param(l, 'Name'); end %#ok<AGROW>
    end
end
bix = @(p) find(H == get_param(get_param(p, 'Parent'), 'Handle'), 1);
src = arrayfun(@(p) bix(p), N(:, 1));  dst = arrayfun(@(p) bix(p), N(:, 2));

%% ---- classes
ports = cellfun(@(b) nports(b), B);
isFeed = ismember(bt, FEED);  isSink = ismember(bt, SINK);
% a Bus Selector feeding ports of more than one block is a main block
for i = find(strcmp(bt, 'BusSelector'))'
    u = unique(dst(src == i));
    if numel(u) ~= 1 || isFeed(u) || isSink(u), isFeed(i) = false; end   % only a selector of one main block is a feeder
end
core = find(~isFeed & ~isSink & ports > 0);
free = find(ports == 0);

%% ---- order of the main blocks: flow through lines and tags, feedback ignored
tagSrc = containers.Map();                       % Goto tag -> main block feeding it
for i = find(strcmp(bt, 'Goto'))'
    k = find(dst == i, 1);
    if ~isempty(k), tagSrc(get_param(B{i}, 'GotoTag')) = up(src(k)); end
end
E = zeros(0, 2);
for k = 1:size(N, 1)
    a = up(src(k));  b = dst(k);
    if ismember(b, core) && ~isempty(a) && ismember(a, core) && a ~= b, E(end+1, :) = [a b]; end %#ok<AGROW>
end
order = flow_order(core, E, P0);
if nargin > 3 && ~isempty(names)
    bn = get_param(B, 'Name');  pick = [];
    for k = 1:numel(names), j = find(strcmp(bn, names{k}), 1); if ~isempty(j) && ismember(j, core), pick(end+1) = j; end, end %#ok<AGROW>
    order = [pick(:); setdiff(order(:), pick(:), 'stable')];
end

%% ---- delete every line, remember nothing else
L = find_system(sys, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
for l = L(:)', try delete_line(l); catch, end, end

%% ---- sizes: PITCH per port, tops aligned
for i = core(:)'
    if strcmp(bt{i}, 'Sum') && strcmp(get_param(B{i}, 'IconShape'), 'round')   % round sum: inputs on three sides
        set_param(B{i}, 'IconShape', 'rectangular');
    end
    p = get_param(B{i}, 'Position');  n = ports(i);
    w = max(p(3) - p(1), 40);
    if strcmp(bt{i}, 'SubSystem')                 % room for the port labels on both sides
        li = find_system(B{i}, 'SearchDepth', 1, 'BlockType', 'Inport');  lo = find_system(B{i}, 'SearchDepth', 1, 'BlockType', 'Outport');
        mi = max([0; cellfun(@numel, get_param(li, 'Name'))]);  mo = max([0; cellfun(@numel, get_param(lo, 'Name'))]);
        w = max(w, 6 * (mi + mo) + 30);
    end
    set_param(B{i}, 'Position', [p(1), p(2), p(1) + w, p(2) + max(30, PITCH * n)]);
end

%% ---- tag bookkeeping
used = all_tags(sys);                             % tags are local: unique inside this system
bnames = get_param(B, 'Name');  if ischar(bnames), bnames = {bnames}; end
portTag = containers.Map('KeyType', 'double', 'ValueType', 'char');   % source port -> tag
for k = 1:size(N, 1)                              % existing Gotos keep their tags
    if strcmp(bt{dst(k)}, 'Goto'), portTag(N(k, 1)) = get_param(B{dst(k)}, 'GotoTag'); end
end

%% ---- widths of the feeder zone (left) and sink zone (right) of each main block
zoneL = zeros(numel(B), 1);  zoneR = zeros(numel(B), 1);
for i = core(:)'
    ph = get_param(B{i}, 'PortHandles');
    for q = ph.Inport(:)'
        k = find(N(:, 2) == q, 1);  if isempty(k), continue, end
        zoneL(i) = max(zoneL(i), feeder_width(k) - 20 + lgap(nm{k}));
    end
    for sp = ph.Outport(:)'
        k1 = find(N(:, 1) == sp, 1);  n1 = '';  if ~isempty(k1), n1 = first_name(find(N(:, 1) == sp)); end
        zoneR(i) = max(zoneR(i), 30 + 7 * numel(tag_for(sp, false)) + lgap(n1));
    end
end

%% ---- rows
wid = arrayfun(@(i) zoneL(i) + blockw(i) + zoneR(i) + GAP, order);
if rowmax < 0, nrow = -rowmax; else, nrow = max(1, ceil(sum(wid) / rowmax)); end
target = sum(wid) / nrow;
x0 = 30;
if ~isempty(free)                                 % port-less blocks: keep them at the left
    Pf = P0(free, :);  dx = 30 - min(Pf(:, 1));  dy = top - min(Pf(:, 2));
    for i = free(:)', p = P0(i, :); set_param(B{i}, 'Position', p + [dx dy dx dy]); end
    x0 = 30 + max(Pf(:, 3)) - min(Pf(:, 1)) + 60;
end
rowOf = zeros(numel(B), 1);  x = x0;  y = top;  r = 1;  acc = 0;  rowBottom = top;
for j = 1:numel(order)
    i = order(j);
    if acc > 0 && acc + wid(j) / 2 > target * r && r < nrow
        r = r + 1;  x = x0;  y = rowBottom + 90;
    end
    p = get_param(B{i}, 'Position');  w = p(3) - p(1);  h = p(4) - p(2);
    set_param(B{i}, 'Position', [x + zoneL(i), y, x + zoneL(i) + w, y + h]);
    rowOf(i) = r;  rowBottom = max(rowBottom, y + h + 30);
    x = x + wid(j);  acc = acc + wid(j);
end

%% ---- direct neighbours: output port k of block j feeds input port k of block j+1 only
direct = false(size(N, 1), 1);
for j = 1:numel(order) - 1
    a = order(j);  b = order(j + 1);
    if rowOf(a) ~= rowOf(b), continue, end
    for k = find(src == a & dst == b)'
        qa = get_param(N(k, 1), 'Position');  qb = get_param(N(k, 2), 'Position');
        if abs(qa(2) - qb(2)) < 0.5 && sum(N(:, 1) == N(k, 1)) == 1, direct(k) = true; end
    end
end

%% ---- outputs of main blocks
for i = core(:)'
    ph = get_param(B{i}, 'PortHandles');
    for sp = ph.Outport(:)'
        ks = find(N(:, 1) == sp);  if isempty(ks), continue, end
        q = get_param(sp, 'Position');  name = first_name(ks);
        if all(direct(ks)), add_named(q, get_param(N(ks(1), 2), 'Position'), name); continue, end
        ks = ks(~direct(ks));
        for k = find(direct(:)' & N(:, 1)' == sp), add_named(q, get_param(N(k, 2), 'Position'), name); end
        % one sink alone: Terminator / Outport / Goto right at the port
        if numel(ks) == 1 && isSink(dst(ks))
            put_right(B{dst(ks)}, q, name);  add_named(q, inport_xy(B{dst(ks)}), name);
            continue
        end
        % otherwise a Goto at the port; the other users get From tags
        for k = ks(:)'                            % a Terminator next to real users is not needed
            if strcmp(bt{dst(k)}, 'Terminator'), delete_block(B{dst(k)}); B{dst(k)} = ''; end
        end
        ks = ks(~strcmp(bt(dst(ks)), 'Terminator'));
        g = [];
        for k = ks(:)', if strcmp(bt{dst(k)}, 'Goto'), g = dst(k); break, end, end
        tag = tag_for(sp, true);
        if isempty(g)
            gb = add_block('simulink/Signal Routing/Goto', [sys '/tag_goto'], 'MakeNameUnique', 'on', ...
                           'GotoTag', tag, 'ShowName', 'off');
            put_right(getfullname(gb), q, name);  add_named(q, inport_xy(getfullname(gb)), name);
        else
            put_right(B{g}, q, name);  add_named(q, inport_xy(B{g}), name);
        end
        for k = ks(:)'
            if ~isempty(g) && dst(k) == g, continue, end
            if strcmp(bt{dst(k)}, 'Goto')         % a second Goto of the same signal: drop it, retag its users
                retag(get_param(B{dst(k)}, 'GotoTag'), tag);  delete_block(B{dst(k)});  B{dst(k)} = '';
                continue
            end
            if ismember(dst(k), core) || ~strcmp(bt{dst(k)}, 'Outport'), continue, end   % feeders are placed with their user below
            % Outport fed through a tag: From + Outport at the end of the last row
            f = add_block('simulink/Signal Routing/From', [sys '/tag_from'], 'MakeNameUnique', 'on', 'GotoTag', tag, 'ShowName', 'off');
            yy = rowBottom + 10;  set_param(f, 'Position', [x0, yy, x0 + 30 + 7 * numel(tag), yy + 16]);
            o = get_param(B{dst(k)}, 'Position');  wo = o(3) - o(1);  ho = o(4) - o(2);
            xf = x0 + 30 + 7 * numel(tag) + 40;
            set_param(B{dst(k)}, 'Position', [xf, yy + 8 - ho / 2, xf + wo, yy + 8 + ho / 2]);
            fp = get_param(f, 'PortHandles');  add_named(get_param(fp.Outport, 'Position'), inport_xy(B{dst(k)}), name);
            rowBottom = rowBottom + 45;
        end
    end
end

%% ---- inputs of main blocks
for i = core(:)'
    ph = get_param(B{i}, 'PortHandles');
    q0 = ph.Inport(:)';  done = false(size(q0));
    for jj = 1:numel(q0)
        if done(jj), continue, end
        q = q0(jj);  k = find(N(:, 2) == q, 1);
        if isempty(k) || direct(k), continue, end
        d = get_param(q, 'Position');  name = nm{k};  s = src(k);
        if strcmp(bt{s}, 'BusSelector') && isFeed(s)      % run of ports fed from one bus: one new selector
            bt0 = bus_tag(s);  run = k;  j2 = jj;
            while j2 < numel(q0)
                k2 = find(N(:, 2) == q0(j2 + 1), 1);
                if isempty(k2) || direct(k2) || ~strcmp(bt{src(k2)}, 'BusSelector') || ~isFeed(src(k2)) || ~strcmp(bus_tag(src(k2)), bt0), break, end
                run(end+1) = k2;  j2 = j2 + 1; %#ok<AGROW>
            end
            sel_run(run, bt0, []);  done(jj:j2) = true;  continue
        end
        if ismember(bt{s}, {'Constant', 'Clock', 'Ground', 'Inport', 'From'}) && sum(N(:, 1) == N(k, 1)) == 1
            put_left(B{s}, d, name);  add_named(get_param(N(k, 1), 'Position'), d, name);  continue
        end
        if strcmp(bt{s}, 'From')                  % a From used by several ports: one copy per port
            f = add_block(B{s}, [sys '/tag_from'], 'MakeNameUnique', 'on', 'ShowName', 'off');
            put_left(getfullname(f), d, name);  fp = get_param(f, 'PortHandles');
            add_named(get_param(fp.Outport, 'Position'), d, name);  continue
        end
        if ismember(bt{s}, {'Constant', 'Inport', 'Clock', 'Ground'}) || ismember(s, core) || strcmp(bt{s}, 'BusSelector')
            if ~ismember(s, core)                 % shared feeder: the feeder gets a Goto once
                if ~isKey(portTag, N(k, 1)), feeder_goto(s, N(k, 1)); end
            end
            tag = portTag(N(k, 1));
            f = add_block('simulink/Signal Routing/From', [sys '/tag_from'], 'MakeNameUnique', 'on', 'GotoTag', tag, 'ShowName', 'off');
            put_left(getfullname(f), d, name);  fp = get_param(f, 'PortHandles');
            add_named(get_param(fp.Outport, 'Position'), d, name);
        end
    end
end

%% ---- enable and trigger ports: From tag (or the single-use feeder) above-left of the port
for i = core(:)'
    ph = get_param(B{i}, 'PortHandles');
    for q = [ph.Enable(:); ph.Trigger(:)]'
        k = find(N(:, 2) == q, 1);  if isempty(k), continue, end
        d = get_param(q, 'Position');  s = src(k);  name = nm{k};
        if strcmp(bt{s}, 'BusSelector') && isFeed(s)
            sel_run(k, bus_tag(s), [d(1), d(2) - 30]);  continue
        elseif ismember(bt{s}, {'Constant', 'From', 'Inport'}) && sum(N(:, 1) == N(k, 1)) == 1
            b = B{s};
        else
            if ~ismember(s, core) && ~isKey(portTag, N(k, 1)), feeder_goto(s, N(k, 1)); end
            if strcmp(bt{s}, 'From'), t = get_param(B{s}, 'GotoTag'); else, t = portTag(N(k, 1)); end
            b = getfullname(add_block('simulink/Signal Routing/From', [sys '/tag_from'], 'MakeNameUnique', 'on', 'GotoTag', t, 'ShowName', 'off'));
        end
        put_left(b, [d(1), d(2) - 30]);
        pb = get_param(b, 'PortHandles');  a = get_param(pb.Outport, 'Position');
        l = add_line(sys, [a; d(1) a(2); d]);  if ~isempty(name), try set_param(l, 'Name', name); catch, end, end
    end
end

for i = find(strcmp(bt, 'BusSelector') & isFeed)'          % replaced by the run selectors
    if ~isempty(B{i}) && getSimulinkBlockHandle(B{i}) > 0, delete_block(B{i}); B{i} = ''; end
end

%% ---- every connection not drawn yet (feeder -> sink, e.g. Inport -> Goto, From -> Outport)
for k = 1:size(N, 1)
    if isempty(B{dst(k)}) || ~ishandle(N(k, 2)) || get_param(N(k, 2), 'Line') > 0, continue, end
    if isempty(B{src(k)}), continue, end
    q = get_param(N(k, 1), 'Position');
    if isSink(dst(k)) && sum(N(:, 1) == N(k, 1)) == 1 && get_param(N(k, 1), 'Line') < 0
        if ~ismember(src(k), core) && get_param(N(k, 1), 'Line') < 0 && ~any(strcmp(bt{src(k)}, {'BusSelector'}))
            p = get_param(B{src(k)}, 'Position');  w = p(3) - p(1);  h = p(4) - p(2);   % pair at the bottom
            yy = rowBottom + 10;  set_param(B{src(k)}, 'Position', [x0, yy, x0 + w, yy + h]);  rowBottom = rowBottom + max(h, 20) + 15;
            q = get_param(N(k, 1), 'Position');
        end
        put_right(B{dst(k)}, q, nm{k});  add_named(q, get_param(N(k, 2), 'Position'), nm{k});
    else
        try l = add_line(sys, N(k, 1), N(k, 2), 'autorouting', 'smart'); if ~isempty(nm{k}), set_param(l, 'Name', nm{k}); end, catch, end
    end
end

%% ---- feeders shared by several blocks and the remaining free sources
for i = 1:numel(B)
    if isempty(B{i}) || ~getSimulinkBlockHandle(B{i}), continue, end
    if ~ismember(bt{i}, {'From'}) , continue, end
    lh = get_param(B{i}, 'LineHandles');
    if all(lh.Outport < 0), delete_block(B{i}); end            % From whose users all got their own copy
end
for i = 1:numel(B)
    if isempty(B{i}) || ~getSimulinkBlockHandle(B{i}), continue, end
    if ismember(i, core) || ismember(i, free), continue, end
    lh = get_param(B{i}, 'LineHandles');
    if all([lh.Inport(:); lh.Outport(:)] < 0) && ~any(strcmp(bt{i}, {'Goto'}))   % stray block without lines
        p = get_param(B{i}, 'Position');  w = p(3) - p(1);  h = p(4) - p(2);
        set_param(B{i}, 'Position', [x0, rowBottom + 10, x0 + w, rowBottom + 10 + h]);  rowBottom = rowBottom + h + 20;
    end
end

G = [find_system(sys, 'SearchDepth', 1, 'BlockType', 'Goto'); find_system(sys, 'SearchDepth', 1, 'BlockType', 'From')];
for g = G(:)', set_param(g{1}, 'ShowName', 'off'); end    % the tag text is the label

% ============================================================== nested helpers
    function a = up(s0)
        % main block behind a source (through a From tag); [] for a pure feeder
        a = [];
        if isempty(s0), return, end
        if ismember(s0, core), a = s0; return, end
        if strcmp(bt{s0}, 'From')
            t0 = get_param(B{s0}, 'GotoTag');
            if isKey(tagSrc, t0), a = tagSrc(t0); end
        end
    end

    function w0 = feeder_width(k0)
        s0 = src(k0);
        if strcmp(bt{s0}, 'BusSelector') && isFeed(s0), w0 = 25 + 30 + 30 + 7 * 7; return, end
        if ismember(bt{s0}, {'Constant', 'Inport', 'Clock', 'Ground'}) && sum(N(:, 1) == N(k0, 1)) == 1
            p0 = get_param(B{s0}, 'Position');  w0 = p0(3) - p0(1) + 35;
            if strcmp(bt{s0}, 'Constant'), w0 = max(40, 8 * numel(get_param(B{s0}, 'Value')) + 10) + 35; end
            return
        end
        if strcmp(bt{s0}, 'From'), t0 = get_param(B{s0}, 'GotoTag'); else, t0 = tag_for(N(k0, 1), false); end
        w0 = 30 + 7 * numel(t0) + 35;
    end

    function t0 = tag_for(sp0, make)
        % tag of a source port: existing Goto tag, else the line name, else <block>_<port>
        if isKey(portTag, sp0), t0 = portTag(sp0); return, end
        k0 = find(N(:, 1) == sp0, 1);  n0 = '';
        if ~isempty(k0), n0 = nm{k0}; end
        if isempty(n0)
            pb0 = get_param(sp0, 'Parent');  ph0 = get_param(pb0, 'PortHandles');
            if numel(ph0.Outport) == 1, n0 = get_param(pb0, 'Name'); else, n0 = dst_name(sp0); end
        end
        n0 = matlab.lang.makeValidName(regexprep(n0, '[<>\s]', ''));
        if ~make, t0 = n0; return, end
        t0 = matlab.lang.makeUniqueStrings(n0, used);
        tok = regexp(t0, '^(.*?)_(\d+)$', 'tokens', 'once');      % '<block>_<n>' reads as a block name: drop the '_'
        if ~isempty(tok) && any(strcmp(tok{1}, bnames)), t0 = matlab.lang.makeUniqueStrings([tok{1} tok{2}], used); end
        used{end+1} = t0;  portTag(sp0) = t0;
    end

    function n0 = dst_name(sp0)
        % name of an unnamed output of a multi-output block: the port it feeds (subsystem port label, else block)
        pb0 = get_param(sp0, 'Parent');  k0 = find(N(:, 1) == sp0, 1);
        n0 = sprintf('%s_out%d', get_param(pb0, 'Name'), get_param(sp0, 'PortNumber'));
        if isempty(k0), return, end
        db = B{dst(k0)};  if isempty(db), return, end
        pn = get_param(N(k0, 2), 'PortNumber');
        if strcmp(bt{dst(k0)}, 'SubSystem')
            ip = find_system(db, 'SearchDepth', 1, 'BlockType', 'Inport', 'Port', num2str(pn));
            if ~isempty(ip), n0 = get_param(ip{1}, 'Name'); return, end
        end
        n0 = sprintf('%s_in%d', get_param(db, 'Name'), pn);
    end

    function feeder_goto(s0, sp0)
        % a shared Constant / Inport / selector output: Goto right of it, users take From tags
        t0 = tag_for(sp0, true);
        q1 = get_param(sp0, 'Position');
        if any(strcmp(bt{s0}, {'Inport', 'Constant', 'Clock', 'Ground'}))
            p1 = get_param(B{s0}, 'Position');  w1 = p1(3) - p1(1);  h1 = p1(4) - p1(2);
            yy = rowBottom + 10;  set_param(B{s0}, 'Position', [x0, yy, x0 + w1, yy + h1]);  rowBottom = rowBottom + h1 + 20;
            q1 = get_param(sp0, 'Position');
        end
        g0 = add_block('simulink/Signal Routing/Goto', [sys '/tag_goto'], 'MakeNameUnique', 'on', 'GotoTag', t0, 'ShowName', 'off');
        put_right(getfullname(g0), q1);
        k0 = find(N(:, 1) == sp0, 1);  add_named(q1, inport_xy(getfullname(g0)), nm{k0});
    end

    function t0 = bus_tag(s0)
        % tag of the bus that selector S0 reads (its feeding From, or a Goto added at its source)
        k0 = find(dst == s0, 1);  sb = src(k0);
        if strcmp(bt{sb}, 'From'), t0 = get_param(B{sb}, 'GotoTag'); return, end
        if ~isKey(portTag, N(k0, 1)), feeder_goto(sb, N(k0, 1)); end
        t0 = portTag(N(k0, 1));
    end

    function sel_run(ks0, t0, at)
        % new Bus Selector for connections KS0 (consecutive ports of one block), outputs at the port heights;
        % AT given (enable/trigger port): selector above-left of that point
        sig = cell(1, numel(ks0));
        for j0 = 1:numel(ks0)
            o0 = strsplit(get_param(B{src(ks0(j0))}, 'OutputSignals'), ',');
            sig{j0} = o0{get_param(N(ks0(j0), 1), 'PortNumber')};
        end
        yq = arrayfun(@(p) subsref(get_param(p, 'Position'), struct('type', '()', 'subs', {{2}})), N(ks0, 2));
        if ~isempty(at), yq = at(2); end
        n0 = numel(ks0);  if n0 > 1, p0 = (yq(end) - yq(1)) / (n0 - 1); else, p0 = PITCH; end
        d0 = get_param(N(ks0(1), 2), 'Position');  if ~isempty(at), d0 = at; end
        sb = add_block('simulink/Signal Routing/Bus Selector', [sys '/sel'], 'MakeNameUnique', 'on', 'ShowName', 'off');
        set_param(sb, 'OutputSignals', strjoin(sig, ','));
        set_param(sb, 'Position', [d0(1) - 25, round(yq(1) - p0 / 2), d0(1) - 20, round(yq(1) - p0 / 2 + n0 * p0)]);
        ps0 = get_param(sb, 'PortHandles');
        for j0 = 1:n0
            a0 = get_param(ps0.Outport(j0), 'Position');
            if isempty(at), b0 = get_param(N(ks0(j0), 2), 'Position'); l0 = add_line(sys, [a0; b0]);
            else, b0 = get_param(N(ks0(j0), 2), 'Position'); l0 = add_line(sys, [a0; b0(1) a0(2); b0]); end
            if ~isempty(nm{ks0(j0)}), try set_param(l0, 'Name', nm{ks0(j0)}); catch, end, end
        end
        f0 = add_block('simulink/Signal Routing/From', [sys '/tag_from'], 'MakeNameUnique', 'on', 'GotoTag', t0, 'ShowName', 'off');
        q1 = get_param(ps0.Inport, 'Position');  put_left(getfullname(f0), q1);
        fp0 = get_param(f0, 'PortHandles');  add_line(sys, [get_param(fp0.Outport, 'Position'); q1]);
    end

    function feed_bus(s0)
        % the bus input of a selector: From tag of its bus source at its left
        k0 = find(dst == s0, 1);  if isempty(k0), return, end
        sb = src(k0);  ph1 = get_param(B{s0}, 'PortHandles');  q1 = get_param(ph1.Inport, 'Position');
        if strcmp(bt{sb}, 'From')
            t0 = get_param(B{sb}, 'GotoTag');
        else
            if ~isKey(portTag, N(k0, 1)), feeder_goto(sb, N(k0, 1)); end
            t0 = portTag(N(k0, 1));
        end
        f0 = add_block('simulink/Signal Routing/From', [sys '/tag_from'], 'MakeNameUnique', 'on', 'GotoTag', t0, 'ShowName', 'off');
        put_left(getfullname(f0), q1);
        fp0 = get_param(f0, 'PortHandles');  add_named(get_param(fp0.Outport, 'Position'), q1, nm{k0});
    end

    function retag(old, new)
        F0 = find_system(sys, 'SearchDepth', 1, 'BlockType', 'From', 'GotoTag', old);
        for f1 = F0(:)', set_param(f1{1}, 'GotoTag', new); end
    end

    function add_named(a0, b0, n0)
        if abs(a0(2) - b0(2)) < 0.5, pts = [a0; b0]; else, xm = round((a0(1) + b0(1)) / 2); pts = [a0; xm a0(2); xm b0(2); b0]; end
        l0 = add_line(sys, pts);
        if ~isempty(n0), try set_param(l0, 'Name', n0); catch, end, end
    end

    function n0 = first_name(ks0)
        n0 = '';  for k1 = ks0(:)', if ~isempty(nm{k1}), n0 = nm{k1}; return, end, end
    end

    function w0 = blockw(i0)
        p0 = get_param(B{i0}, 'Position');  w0 = p0(3) - p0(1);
    end
end

% ============================================================================
function B = blocks(sys)
B = find_system(sys, 'SearchDepth', 1, 'LookUnderMasks', 'all', 'Type', 'block');
B = B(~strcmp(B, sys));
end

function n = nports(b)
ph = get_param(b, 'PortHandles');
n = max(numel(ph.Inport) + numel(ph.Enable) + numel(ph.Trigger), numel(ph.Outport));
end

function t = all_tags(m)
G = find_system(m, 'SearchDepth', 1, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'BlockType', 'Goto');
t = get_param(G, 'GotoTag');  if ischar(t), t = {t}; end
t = t(:)';
end

function order = flow_order(core, E, P)
% longest-path columns on the graph without feedback edges, then by column and height
n = numel(core);  idx = zeros(max([core(:); 1]), 1);  idx(core) = 1:n;
A = false(n);  for k = 1:size(E, 1), A(idx(E(k, 1)), idx(E(k, 2))) = true; end
[~, st] = sort(P(core, 1));  state = zeros(n, 1);  keep = A;
for v = st(:)', if state(v) == 0, dfs(v); end, end
col = zeros(n, 1);
for it = 1:n
    ch = false;
    [a, b] = find(keep);
    for k = 1:numel(a), if col(b(k)) < col(a(k)) + 1, col(b(k)) = col(a(k)) + 1; ch = true; end, end
    if ~ch, break, end
end
[~, o] = sortrows([col, P(core, 2), P(core, 1)]);
order = core(o);
    function dfs(v)
        state(v) = 1;
        for w = find(A(v, :))
            if state(w) == 1, keep(v, w) = false; elseif state(w) == 0, dfs(w); end
        end
        state(v) = 2;
    end
end

function put_left(b, d, n)
% block B with its output port at the left of point D (same height)
p = get_param(b, 'Position');  w = p(3) - p(1);  h = p(4) - p(2);
bt = get_param(b, 'BlockType');
if any(strcmp(bt, {'From', 'Goto'})), h = 16; w = 30 + 7 * numel(get_param(b, 'GotoTag')); set_param(b, 'ShowName', 'off'); end
if strcmp(bt, 'Inport'), h = 14; w = 30; end
if strcmp(bt, 'Constant'), h = 18; w = max(40, 8 * numel(get_param(b, 'Value')) + 10); set_param(b, 'ShowName', 'off'); end
if nargin < 3, n = ''; end
g = max(lgap(n), label_half(b, w));
set_param(b, 'Position', [d(1) - g - w, d(2) - h / 2, d(1) - g, d(2) + h / 2]);
end

function put_right(b, q, n)
% block B with its input port right of point Q (same height)
p = get_param(b, 'Position');  w = p(3) - p(1);  h = p(4) - p(2);
bt = get_param(b, 'BlockType');
if any(strcmp(bt, {'From', 'Goto'})), h = 16; w = 30 + 7 * numel(get_param(b, 'GotoTag')); set_param(b, 'ShowName', 'off'); end
if strcmp(bt, 'Terminator'), w = 20; h = 20; set_param(b, 'ShowName', 'off'); end
if strcmp(bt, 'Outport'), h = 14; w = 30; end
if nargin < 3, n = ''; end
g = max(lgap(n), label_half(b, w));
set_param(b, 'Position', [q(1) + g, q(2) - h / 2, q(1) + g + w, q(2) + h / 2]);
end

function xy = inport_xy(b)
ph = get_param(b, 'PortHandles');  xy = get_param(ph.Inport(1), 'Position');
end

function g = lgap(n)
% line length that fits the line name (so the label does not run into a block)
g = max(20, 6 * numel(n) + 12);
end

function g = label_half(b, w)
% a shown name label wider than the block reaches past its sides: keep that part off the neighbour
g = 0;
if strcmp(get_param(b, 'ShowName'), 'on'), g = ceil(max(0, 6.5 * numel(get_param(b, 'Name')) - w) / 2) + 15; end
end
