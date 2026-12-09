function n = paint_roles(mdl, role)
%PAINT_ROLES  Paints block background colours according to the role table. The only colour table is gnc_colour.m.
%
%   n = paint_roles(m, {'Guidance','guidance'; 'InnerLoop','control'})
%
%   With one argument the table in gnc_roles.m is used. The model is saved if anything changed.
%
%   role  N×2 cell — {block name or relative path, stage name of gnc_colour}
%         A name containing '/' such as 'InnerLoop/Kp' is a path; only that block is painted.
%         Names not in the model are silently skipped (models differ in composition).
%
%   The builder lists only top-level blocks; this function fills in the rest.
%
%   painting in three steps
%
%        role table  gives the stage colour to top-level boxes
%        inheritance inner subsystems inherit the parent's colour
%        grey        Scope, Display, ToWorkspace, Goto, From, Terminator are grey
%
%   WHY INHERITANCE
%
%   WpManager inside Guidance is part of guidance. If the builder listed it too, the table
%   would be thirty lines per model and nobody would keep it up to date. Inner boxes
%   inherit from the parent; only exceptions are listed in the table as paths.
%
%   A top-level subsystem not in the table stays white, on purpose: check_colour catches it
%   and forces a line to be added to the builder.
%
%   WHY A TOOL AND NOT A COPY-PASTED LOOP
%
%   The same loop was scattered over four builders and was missing entirely from the
%   W02, W03, W10 and W04 builders. The 2026-09-17 audit flagged all 48 lecture models with
%   1034 white blocks. With one place that paints, there is only one place to forget.
%
%   THE COLOUR FOLLOWS THE STAGE, NOT THE BLOCK TYPE
%
%   SumE in W04_P1 is a Sum block but is orange because it is part of the controller. It is
%   orange not because it adds but because it belongs to the control stage. The role table is
%   written the same way: what stage a block belongs to, not what the block is.

mdl = load_named(mdl);
if nargin < 2, role = gnc_roles(mdl); end
if isempty(role), role = cell(0,2); end
n = 0;

%  role table
for k = 1:size(role,1)
    col = gnc_colour(role{k,2});
    b = resolve(mdl, role{k,1});
    for i = 1:numel(b), n = n + paint(b{i}, col); end
end

%  2) Inheritance: going top-down so that three or more levels are filled too
subs = find_system(mdl, 'LookUnderMasks','all', 'BlockType','SubSystem');
subs = [subs; find_system(mdl, 'LookUnderMasks','all', 'BlockType','Chart')];
[~, ord] = sort(cellfun(@(s) sum(s == '/'), subs));
subs = subs(ord);
for i = 1:numel(subs)
    if insideLink(subs{i}), continue; end
    p = get_param(subs{i}, 'Parent');
    if isempty(p) || strcmp(p, mdl), continue; end     % top level is set by the table
    if strcmp(get_param(subs{i},'BackgroundColor'), 'white')
        n = n + paint(subs{i}, get_param(p,'BackgroundColor'));
    end
end

%  3) Output and connector blocks: grey on every level.
%     These six compute nothing; they only output or connect, so they mean the same in
%     every model and level. Therefore they are not listed in the role table.
grey = gnc_colour('measurement');
SINK = {'Scope','Display','ToWorkspace','Goto','From','Terminator','Record', ...
        'XYGraph','Floating Scope'};
for t = 1:numel(SINK)
    b = find_system(mdl, 'LookUnderMasks','all', 'BlockType', SINK{t});
    for i = 1:numel(b)
        if insideLink(b{i}), continue; end
        n = n + paint(b{i}, grey);
    end
end

if n > 0, save_system(mdl); end
end

% -------------------------------------------------------------------------
function b = resolve(mdl, name)
if any(name == '/')
    b = find_system(mdl, 'LookUnderMasks','all', 'Type','Block', ...
                    'Name', nameOf(name));
    b = b(strcmp(b, [mdl '/' name]));
else
    b = find_system(mdl, 'SearchDepth',1, 'LookUnderMasks','all', ...
                    'Type','Block', 'Name', name);
end
end

function k = paint(blk, col)
k = 0;
if isempty(col) || strcmp(col, 'white'), return; end
try
    if ~strcmp(get_param(blk,'BackgroundColor'), col)
        set_param(blk, 'BackgroundColor', col); k = 1;
    end
catch
end
end

function s = nameOf(p)
i = find(p == '/', 1, 'last');
if isempty(i), s = p; else, s = p(i+1:end); end
end

function tf = insideLink(blk)
%  Is the block inside a library link? All ancestors are checked: a block two levels inside
%  a linked box has an empty ReferenceBlock, so checking one level would miss it.
tf = false;
blk = get_param(blk, 'Parent');          % the block itself is not counted
while ~isempty(blk) && any(blk == '/')
    if isLinked(blk), tf = true; return; end
    blk = get_param(blk, 'Parent');
end
end

function tf = isLinked(blk)
%  Do not touch the inside of library blocks: the link breaks, and the change reverts at the next update
tf = false;
try
    tf = ~isempty(get_param(blk,'ReferenceBlock')) && ...
         ~strcmp(get_param(blk,'LinkStatus'),'none');
catch
end
end

function m = load_named(m)
%  Also works when given a file path. find_system takes a model name, not a path; passing
%  'C:\...' makes it look for a system called 'C' and fail.
load_system(m);
if any(m == filesep) || any(m == '/'), [~, m] = fileparts(m); end
end
