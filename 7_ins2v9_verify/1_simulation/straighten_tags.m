function n = straighten_tags(sys, arrange, deep)
%STRAIGHTEN_TAGS  서브시스템 안의 선을 모두 직선으로: 층 배치 후, 곧지 않은 연결은 포트 옆 Goto/From 한 쌍으로
%                 Makes every line in a subsystem straight: layered layout, then each non-straight connection
%                 becomes a Goto/From pair beside its ports. 계산은 그대로 / computation unchanged
%   n = straighten_tags('M/Controller/Mission_Chart')   하위 서브시스템도 (마스크·Stateflow 제외) / nested too
%   n = 태그로 바꾼 연결 수 / number of connections turned into tags
if nargin < 2, arrange = true; end   % false: 지금 배치 유지 (Logging) / keep the present layout
if nargin < 3, deep = true; end      % false: sys 한 층만 / this level only
n = 0;
S = find_system(sys, 'LookUnderMasks', 'none', 'BlockType', 'SubSystem');   % sys 자신 포함 / includes sys itself
S = [{sys}; S(~strcmp(S, sys))];
if ~deep, S = {sys}; end
for i = 1:numel(S)
    s = S{i};
    if i > 1 && (~isempty(get_param(s, 'MaskType')) || ~strcmp(get_param(s, 'SFBlockType'), 'NONE') ...
                 || strcmp(get_param(s, 'Mask'), 'on')), continue, end
    if arrange, roomy(s);  try, Simulink.BlockDiagram.arrangeSystem(s); catch, end, unstack(s); end
    for pass = 1:4, k = one(s);  n = n + k;  if k == 0, break, end, end
    gotos(s);  flatten(s);  orphans(s);
    if arrange || ~deep, spread(s); end
end
end

function n = one(s)
    n = 0;  goto = containers.Map('KeyType', 'double', 'ValueType', 'any');
    used = get_param(find_system(s, 'SearchDepth', 1, 'BlockType', 'Goto'), 'GotoTag');
    if ischar(used), used = {used}; end
    B = find_system(s, 'SearchDepth', 1, 'Type', 'Block');  B = B(~strcmp(B, s));   % 자신 제외 / not s itself
    for b = 1:numel(B)
        if any(strcmp(get_param(B{b}, 'BlockType'), {'Goto', 'From'})), continue, end
        P = get_param(B{b}, 'PortHandles');
        dst = [P.Inport P.Enable P.Trigger P.Ifaction P.Reset];
        for d = dst
            l = get_param(d, 'Line');  if l < 0, continue, end
            sp = get_param(l, 'SrcPortHandle');  if sp < 0, continue, end
            sb = get_param(sp, 'Parent');
            ps = get_param(sp, 'Position');  pd = get_param(d, 'Position');
            np = size(get_param(l, 'Points'), 1);  multi = numel(get_param(l, 'DstPortHandle')) > 1;
            db = get_param(get_param(sp, 'Line'), 'DstBlockHandle');  db = db(db > 0);
            withGoto = numel(db) > 1 && any(arrayfun(@(x) strcmp(get_param(x, 'BlockType'), 'Goto'), db));   % Goto 와 갈라짐 / branches with a Goto
            if (abs(ps(2) - pd(2)) < 1 || abs(ps(1) - pd(1)) < 1) && np <= 2 + 2*multi && ~withGoto, continue, end   % 이미 곧음 / already straight
            if strcmp(get_param(sb, 'BlockType'), 'From')   % From 은 포트 옆에 새로 / a From gets a fresh copy beside the port
                goto(sp) = get_param(sb, 'GotoTag');
            end
            if ~isKey(goto, sp)                              % 이미 걸린 Goto 가 있으면 그 태그 / reuse a Goto already on this signal
                db = get_param(get_param(sp, 'Line'), 'DstBlockHandle');  db = db(db > 0);   % 신호 전체 / whole signal
                for g0 = db(:)'
                    if strcmp(get_param(g0, 'BlockType'), 'Goto'), goto(sp) = get_param(g0, 'GotoTag');  break, end
                end
            end
            %  곧지 않음 -> 태그 / not straight -> tags
            if ~isKey(goto, sp)
                tag = matlab.lang.makeValidName(regexprep(get_param(l, 'Name'), '[<>]', ''));
                if isempty(get_param(l, 'Name')), tag = matlab.lang.makeValidName([get_param(sb, 'Name') '_' num2str(get_param(sp, 'PortNumber'))]); end
                tag = matlab.lang.makeUniqueStrings(tag, used);  used{end+1} = tag; %#ok<AGROW>
                g = add_block('simulink/Signal Routing/Goto', [s '/' tag '_g'], 'MakeNameUnique', 'on', 'GotoTag', tag, ...
                    'ShowName', 'off', 'Position', [ps(1)+20, ps(2)-8, ps(1)+20+tagw(tag), ps(2)+8]);
                goto(sp) = tag;
                gp = get_param(g, 'PortHandles');  add_line(s, sp, gp.Inport(1));
            end
            tag = goto(sp);
            cut(s, d);
            w = tagw(tag);  bp = get_param(B{b}, 'Position');
            if pd(2) <= bp(2) + 1                  % 위쪽 포트 (enable/trigger, Sum 의 위) / port on top: From above, facing down
                pos = [pd(1)-8, pd(2)-20-w, pd(1)+8, pd(2)-20];  ori = 'down';
            elseif pd(2) >= bp(4) - 1               % 아래쪽 포트 / port on the bottom: From below, facing up
                pos = [pd(1)-8, pd(2)+20, pd(1)+8, pd(2)+20+w];  ori = 'up';
            else
                pos = [pd(1)-20-w, pd(2)-8, pd(1)-20, pd(2)+8];  ori = 'right';
            end
            f = add_block('simulink/Signal Routing/From', [s '/' tag '_f'], 'MakeNameUnique', 'on', 'GotoTag', tag, ...
                'ShowName', 'off', 'Orientation', ori, 'Position', pos);
            fp = get_param(f, 'PortHandles');  add_line(s, fp.Outport(1), d);
            n = n + 1;
        end
    end
end

function cut(s, d)
%  도착 포트 d 로 들어오는 가지만 지운다 (같은 신호의 다른 가지는 둠) / delete only the branch into port d
    l = get_param(d, 'Line');
    ds = get_param(l, 'DstPortHandle');
    if numel(ds) == 1 && isempty(get_param(l, 'LineChildren'))
        delete_line(l);  return
    end
    sp = get_param(l, 'SrcPortHandle');  keep = setdiff(ds(ds > 0), d);
    delete_line(l);
    for k = keep(:)', add_line(s, sp, k, 'autorouting', 'on'); end
end

function flatten(s)
%  포트 높이가 같은데 꺾여 있는 선을 곧은 선으로 다시 긋는다 / redraws same-height bent lines as straight segments
    B = find_system(s, 'SearchDepth', 1, 'Type', 'Block');  B = B(~strcmp(B, s));   % 자신 제외 / not s itself
    for b = 1:numel(B)
        P = get_param(B{b}, 'PortHandles');
        for d = P.Inport
            l = get_param(d, 'Line');  if l < 0, continue, end
            sp = get_param(l, 'SrcPortHandle');  if sp < 0, continue, end
            ps = get_param(sp, 'Position');  pd = get_param(d, 'Position');
            if abs(ps(2) - pd(2)) < 1 && ps(1) < pd(1) && size(get_param(l, 'Points'), 1) > 2
                cut(s, d);  add_line(s, sp, d);
            end
        end
    end
end

function orphans(s)
%  선이 하나도 없는 From 을 지운다 / deletes From blocks left without a line
    F = find_system(s, 'SearchDepth', 1, 'BlockType', 'From');
    for i = 1:numel(F)
        p = get_param(F{i}, 'PortHandles');
        if get_param(p.Outport(1), 'Line') < 0, delete_block(F{i}); end
    end
end

function gotos(s)
%  꺾여 들어가는 Goto 를 출발 포트 바로 오른쪽으로 옮긴다 / moves a Goto fed by a bent line next to its source port
    G = find_system(s, 'SearchDepth', 1, 'BlockType', 'Goto');
    for i = 1:numel(G)
        p = get_param(G{i}, 'PortHandles');  l = get_param(p.Inport(1), 'Line');
        if l < 0 || size(get_param(l, 'Points'), 1) <= 2, continue, end
        sp = get_param(l, 'SrcPortHandle');  if sp < 0, continue, end
        ps = get_param(sp, 'Position');  q = get_param(G{i}, 'Position');  w = q(3) - q(1);
        cut(s, p.Inport(1));
        set_param(G{i}, 'Position', [ps(1)+25, ps(2)-8, ps(1)+25+w, ps(2)+8]);
        add_line(s, sp, p.Inport(1));
    end
end

function w = tagw(tag)
%  [tag] 블록 폭 / width of a [tag] block
    w = 7*numel(tag) + 22;
end

function spread(s)
%  겹치는 블록을 오른쪽 열을 통째로 밀어 푼다 (y 는 그대로 -> 선은 계속 곧음)
%  Resolves overlaps by pushing whole right-hand columns further right (y unchanged -> lines stay straight)
    skip = zeros(0, 2);
    for it = 1:600
        place(s);
        B = find_system(s, 'SearchDepth', 1, 'Type', 'Block');  B = B(~strcmp(B, s));
        h = cellfun(@(b) get_param(b, 'Handle'), B);
        R = cell2mat(cellfun(@(b) get_param(b, 'Position'), B, 'uni', 0));
        own = arrayfun(@owner, h);
        done = true;
        for a = 1:numel(h)
            o = find(R(a,1) < R(:,3) + 4 & R(:,1) < R(a,3) + 4 & R(a,2) < R(:,4) + 2 & R(:,2) < R(a,4) + 2);
            o = o(o > a);
            for b = o(:)'
                oa = own(a);  ob = own(b);
                if oa == ob || ismember([h(a) h(b)], skip, 'rows'), continue, end
                xa = get_param(oa, 'Position');  xb = get_param(ob, 'Position');
                if xa(1) == xb(1), skip(end+1, :) = [h(a) h(b)]; continue, end %#ok<AGROW>
                if xa(1) > xb(1), r = xa(1); else, r = xb(1); end
                dx = min(R(a,3), R(b,3)) - max(R(a,1), R(b,1)) + 12;
                for k = 1:numel(h)                       % r 오른쪽 열을 모두 민다 / push every column from r on
                    if own(k) == h(k) && R(k,1) >= r
                        set_param(h(k), 'Position', R(k,:) + [dx 0 dx 0]);
                    end
                end
                done = false;  break
            end
            if ~done, break, end
        end
        if done, break, end
    end
    place(s);
end

function o = owner(h)
%  한 선에만 붙은 Goto/From 은 붙은 블록이 주인 / a Goto/From on a single link belongs to the block it touches
    o = h;  bt = get_param(h, 'BlockType');
    if ~any(strcmp(bt, {'Goto', 'From'})), return, end
    p = get_param(h, 'PortHandles');
    if strcmp(bt, 'Goto')
        l = get_param(p.Inport(1), 'Line');  if l < 0, return, end
        sp = get_param(l, 'SrcPortHandle');  if sp < 0, return, end
        if numel(get_param(get_param(sp, 'Line'), 'DstPortHandle')) == 1, o = get_param(get_param(sp, 'Parent'), 'Handle'); end
    else
        l = get_param(p.Outport(1), 'Line');  if l < 0, return, end
        d = get_param(l, 'DstPortHandle');
        if numel(d) == 1 && d > 0, o = get_param(get_param(d, 'Parent'), 'Handle'); end
    end
end

function place(s)
%  한 선에만 붙은 Goto/From 을 붙은 포트 바로 옆으로 / puts single-link Goto/From right beside their port
    T = [find_system(s, 'SearchDepth', 1, 'BlockType', 'Goto'); find_system(s, 'SearchDepth', 1, 'BlockType', 'From')];
    for i = 1:numel(T)
        h = get_param(T{i}, 'Handle');  o = owner(h);  if o == h, continue, end
        w = tagw(get_param(h, 'GotoTag'));  p = get_param(h, 'PortHandles');
        if strcmp(get_param(h, 'BlockType'), 'Goto')
            ps = get_param(get_param(get_param(p.Inport(1), 'Line'), 'SrcPortHandle'), 'Position');
            pos = [ps(1)+20, ps(2)-8, ps(1)+20+w, ps(2)+8];
        else
            pd = get_param(get_param(get_param(p.Outport(1), 'Line'), 'DstPortHandle'), 'Position');
            switch get_param(h, 'Orientation')
                case 'down', pos = [pd(1)-8, pd(2)-20-w, pd(1)+8, pd(2)-20];
                case 'up',   pos = [pd(1)-8, pd(2)+20, pd(1)+8, pd(2)+20+w];
                otherwise,   pos = [pd(1)-20-w, pd(2)-8, pd(1)-20, pd(2)+8];
            end
        end
        if any(get_param(h, 'Position') ~= pos), set_param(h, 'Position', pos); end
    end
end

function roomy(s)
%  포트 간격이 좁은 블록 (Bus Creator, Mux …) 을 세로로 늘려 태그가 겹치지 않게 / taller blocks so tags at their ports do not overlap
    B = find_system(s, 'SearchDepth', 1, 'Type', 'Block');  B = B(~strcmp(B, s));
    for b = 1:numel(B)
        if any(strcmp(get_param(B{b}, 'BlockType'), {'Goto', 'From'})), continue, end
        P = get_param(B{b}, 'PortHandles');  k = max(numel(P.Inport), numel(P.Outport));
        if k < 2, continue, end
        q = get_param(B{b}, 'Position');
        if (q(4) - q(2)) / k < 22, set_param(B{b}, 'Position', [q(1) q(2) q(3) q(2) + 22*k]); end
    end
end

function unstack(s)
%  배치 뒤에도 겹친 블록은 아래 블록을 내린다 / pushes the lower of two overlapping blocks down
    B = find_system(s, 'SearchDepth', 1, 'Type', 'Block');  B = B(~strcmp(B, s));
    for it = 1:200
        R = cell2mat(cellfun(@(b) get_param(b, 'Position'), B, 'uni', 0));
        moved = false;
        for a = 1:numel(B)
            o = find(R(a,1) < R(:,3) & R(:,1) < R(a,3) & R(a,2) < R(:,4) & R(:,2) < R(a,4));  o = o(o ~= a);
            for b = o(:)'
                if R(b,2) >= R(a,2)                   % b 가 아래 / b is the lower one
                    set_param(B{b}, 'Position', R(b,:) + [0 1 0 1]*(R(a,4) + 20 - R(b,2)));
                    moved = true;  break
                end
            end
            if moved, break, end
        end
        if ~moved, break, end
    end
end
