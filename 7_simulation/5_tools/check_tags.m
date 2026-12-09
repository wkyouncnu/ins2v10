function [n, rows] = check_tags(mdl, verbose)
%CHECK_TAGS  Counts whether tag names are **signal names** and reports the number of
%            To Workspace blocks. Zero is the pass threshold.
%
%   n = check_tags('W04_3_heading_offline')
%   lists the flagged tags
%   [n, rows] = check_tags(m)
%
%   all three must be 0
%         **Block-name tags**: a block of that name exists in the model and a port
%         number is appended. It is the last-resort name tag_feedback makes when it
%         cannot find a signal name
%         **Suffix tags**: two or more tags carry the same value. One signal, one tag
%         **Goto with no receiving From** — a tag nobody receives only enlarges the diagram
%
%   also reported (no pass threshold)
%     Number of To Workspace blocks. The rule is **one** per model. Signals are bundled
%     with a Bus Creator so names survive on retrieval (out.log.psi). If there are two
%     or more, the reason must be written down
%
%   why this is a gate
%       Instructor's instruction 2026-10-01 — "Goto/From is too complex. Use the actual
%       signal name as the tag name. Remove suffixed/duplicate tags like Fr_psi_a_1, and
%       let several From blocks receive one tag for the same signal."
%
%       Warnings alone go unnoticed. For the same reason check_flow was made, a
%       **counting tool** exists. On its first run (2026-10-01) the eight week-4 models
%       had 29 block-name tags and 28 To Workspace blocks.
%
%   how to fix
%       **Name the line** in the builder — set_param(h, 'Name', 'psi').
%       tag_feedback looks at that name first when naming a tag. Without it, it uses
%       the subsystem port name, and failing that the block name (last resort).

if nargin < 2, verbose = false; end
[~, name] = fileparts(char(mdl));
was = bdIsLoaded(name);
if ~was, load_system(name); end

opts  = {'LookUnderMasks','all', 'FollowLinks','on', ...
         'MatchFilter', @Simulink.match.allVariants};
gotos = find_system(name, opts{:}, 'BlockType','Goto');
froms = find_system(name, opts{:}, 'BlockType','From');
tws   = find_system(name, opts{:}, 'BlockType','ToWorkspace');

gTag = cellfun(@(b)get_param(b,'GotoTag'), gotos, 'uni',0);
fTag = cellfun(@(b)get_param(b,'GotoTag'), froms, 'uni',0);
bName = cellfun(@(b)get_param(b,'Name'), ...
                find_system(name, opts{:}, 'Type','Block'), 'uni',0);

rows = cell(0,3);                                   % {tag, kind, note}
for i = 1:numel(gTag)
    t = gTag{i};

    %      Block-name form — splits into <block name in the model>_<number>
    tok = regexp(t, '^(.*?)_(\d+(_\d+)*)$', 'tokens', 'once');
    if ~isempty(tok) && any(strcmp(tok{1}, bName))
        rows(end+1,:) = {t, 'block-name style', ...
            sprintf('looks taken from block name %s', tok{1})}; %#ok<AGROW>
        continue
    end

    %      Suffix — removing a trailing _1 or _1_1 gives another existing tag
    if ~isempty(tok)
        base = tok{1};
        if any(strcmp(base, gTag))
            rows(end+1,:) = {t, 'suffix tag', ...
                sprintf('same value as %s; let several Froms read one tag', base)}; %#ok<AGROW>
            continue
        end
    end

    %  tag with no receiver
    if ~any(strcmp(t, fTag))
        rows(end+1,:) = {t, 'no From', 'tag read by no From'};  %#ok<AGROW>
    end
end

n = size(rows,1);
if verbose || n > 0
    fprintf('  [tags] %-26s %d issues · Goto %d · From %d · To Workspace %d\n', ...
            name, n, numel(gotos), numel(froms), numel(tws));
elseif nargout == 0
    fprintf('  [tags] %-26s pass (Goto %d · From %d · To Workspace %d)\n', ...
            name, numel(gotos), numel(froms), numel(tws));
end
if numel(tws) > 1
    fprintf('        %d To Workspace blocks; the rule is one per model\n', numel(tws));
end
if verbose
    for i = 1:n
        fprintf('        %-14s %-20s %s\n', rows{i,2}, rows{i,1}, rows{i,3});
    end
end
if ~was, close_system(name, 0); end
end
