function n = untag_local(sys)
%UNTAG_LOCAL  Replace Goto/From pairs that live in one system with direct lines.
%   n = untag_local(sys) removes every local Goto in SYS and the Froms with the same
%   tag in SYS, and wires the Goto's source straight to the Froms' destinations.
%   Signal names are kept (Bus Creators take element names from them).
%   Scoped/global tags and Froms fed from a parent system are left alone.
%

n = 0;
G = find_system(sys, 'SearchDepth', 1, 'LookUnderMasks', 'all', 'BlockType', 'Goto');
for i = 1:numel(G)
    g = G{i};
    if ~strcmp(get_param(g, 'TagVisibility'), 'local'), continue, end
    tag = get_param(g, 'GotoTag');
    F = find_system(sys, 'SearchDepth', 1, 'LookUnderMasks', 'all', 'BlockType', 'From', 'GotoTag', tag);
    gp = get_param(g, 'PortHandles');
    gl = get_param(gp.Inport, 'Line');
    if gl < 0, continue, end
    src = get_param(gl, 'SrcPortHandle');
    name = get_param(gl, 'Name');

    % destinations of the From blocks
    dst = [];
    for k = 1:numel(F)
        fl = get_param(F{k}, 'LineHandles');
        if fl.Outport > 0
            dst = [dst; get_param(fl.Outport, 'DstPortHandle')]; %#ok<AGROW>
            delete_line(fl.Outport);
        end
        delete_block(F{k});
    end

    % other branches of the source line stay
    l0 = get_param(src, 'Line');
    d0 = get_param(l0, 'DstPortHandle');
    d0 = d0(d0 ~= gp.Inport);
    delete_line(l0);
    delete_block(g);
    for d = [d0(:); dst(:)]'
        if d > 0 && get_param(d, 'Line') < 0
            add_line(sys, src, d, 'autorouting', 'smart');
        end
    end
    l1 = get_param(src, 'Line');
    if l1 > 0 && ~isempty(name) && ~strcmp(get_param(l1, 'Name'), name)
        try set_param(l1, 'Name', name); catch, end   % Bus Selector outputs carry their own name
    end
    n = n + 1;
end
end
