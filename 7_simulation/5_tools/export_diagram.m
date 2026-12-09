function f = export_diagram(mdl, folder, sub)
%EXPORT_DIAGRAM  Save a model's block diagram as the PNG the lecture embeds.
%
%   export_diagram('W02_surge_control')            -> ./img/W02_surge_control.png
%   export_diagram(mdl, '/path/to/img')
%   export_diagram(mdl, '', 'Guidance')            -> ./img/<mdl>__Guidance.png
%
%   With SUB, the inside of that subsystem is captured. The file name follows the
%   '<model>__<subsystem>.png' form already used by the lecture notes.
%
%
%   Call this at the end of the builder, not from a runner. A block diagram
%   changes when the model changes, not when an experiment is run; leaving the
%   save to a section script lets the diagram fall behind a model that has been
%   edited but not yet exercised. vault_check §6 counts that staleness, and
%   when it does, the week is run again.
%
%   The diagram depends on the builder and on nothing else: it does not change
%   when a gain changes, so regenerating it from every experiment script is
%   wasted work and leaves the figure's age depending on which script ran last.
%   The builder is also the only place that is guaranteed to have just produced
%   a correct model.
%
%
%   -r150 keeps a chain of five subsystems under the 2000 px the lecture PDF
%   if a capture overflows, it is taken again at a lower resolution. The PDF scales
%   to page width anyway, so saving more pixels only enlarges the file.

if nargin < 2 || isempty(folder), folder = fullfile(pwd, '1_img'); end
if ~isfolder(folder), mkdir(folder); end

if nargin < 3 || isempty(sub)
    f   = fullfile(folder, [mdl '.png']);
    tgt = mdl;
else
    %  SUB may point several levels down, e.g. 'Mission/MissionFSM'. A slash left in the
    %  file name makes it try to create a missing folder and fail, so it becomes '__'
    %  (reproduced with MissionFSM in W08 on 2026-10-01)
    f   = fullfile(folder, [mdl '__' strrep(sub, '/', '__') '.png']);
    tgt = [mdl '/' sub];
end

%  On overflow, capture again at lower resolution. But reducing pixels cannot solve a wide
%  diagram: squeezing a long single-row diagram into 2000 px gives 37 dpi and unreadable
%  text. Width is reduced by layout: folding the chain with 'Wrap' in lay_chain makes the
%  canvas closer to square, fitting twice the resolution into the same 2000 px.
MAXPX = 2000;

opened = false;
if ~bdIsLoaded(mdl), load_system(mdl); opened = true; end

%  Three attempts are not enough for some diagrams. One reduction does not hit the target
%  exactly, so the third print could remain in the file still overflowing (2026-09-30
%  W04_4_inner_loop saved at 1214x2376). Reduce up to five times, aiming 3 % lower so the
%  last attempt does not land on the boundary.
r = 150;
for t = 1:5
    print(['-s' tgt], '-dpng', sprintf('-r%d', round(r)), f);
    i = imfinfo(f);
    big = max(i.Width, i.Height);
    if big <= MAXPX, break, end
    r = max(40, floor(r * 0.97 * MAXPX / big));
end

if opened, close_system(mdl, 0); end
end
