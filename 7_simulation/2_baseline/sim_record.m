function vfile = sim_record(out, vfile, setup, model, fps)
%SIM_RECORD  Replays the closed-loop result in the 3D live view (STL) and saves an MP4 (same as 5_XY XY_record_live)
%   sim_record                      -> baseline run, ../7_videos/base_live_view.mp4
%   sim_record([], f, setup, model) -> e.g. ('improved_setup', 'improved_sim') for the v10 video
%   sim_record(out, f, setup, model, 30) -> real time at 30 fps (default: 10 frames per s played at 20 fps, 2x)
%   Frames are rendered off-screen from one figure (print -RGBImage) — not a screen capture. One frame per 0.1 s, 20 fps (2x)
here = fileparts(mfilename('fullpath'));  cd(here);
if nargin < 2 || isempty(vfile), vfile = fullfile(fileparts(here), '7_videos', 'base_live_view.mp4'); end
if nargin < 3 || isempty(setup), setup = 'sim_setup'; end
if nargin < 4 || isempty(model), model = 'base_sim'; end
evalin('base', [setup ';']);
if nargin < 1 || isempty(out)
    out = sim(model, 'StopTime', '70');
end
%  geometry read by sim_animate (wall frame)
evalin('base', ['r_pen0 = r_pen_true; pen_d = r_pen0 - r_tag; line_pre = 0.0; line_post = 0.0; ' ...
                'stl_file = fullfile(fileparts(pwd), ''6_cad'', ''AVT-3C.stl'');']);
R = sim_runlog(out);  L = out.log;
WP = [R.wp1_p1(end) R.wp1_p2(end); R.wp2_p1(end) R.wp2_p2(end)];
lineAB = [-WP(1,2); WP(1,1); -WP(2,2); WP(2,1)];          % to wall (x, y)
md = R.mode_goto_start + 2*R.mode_turning + 3*R.mode_line + 4*R.mode_stop;
pen_on = double(R.mode_line > 0.5 & R.wp_idx == 2);
if nargin < 5 || isempty(fps), dt = 0.1; fr = 20; else, dt = 1 / fps; fr = fps; end
t_end = R.t(end);
close(findobj('Type','figure', 'Tag','XY_live'));
ws = warning('off', 'all');  cw = onCleanup(@() warning(ws));
vw = VideoWriter(vfile, 'MPEG-4');  vw.FrameRate = fr;  vw.Quality = 90;  open(vw);
for t = 0:dt:t_end
    k = find(R.t <= t + 1e-9, 1, 'last');  if isempty(k), k = 1; end
    ph = at(L.pen_h, t);
    sim_animate(at(L.q_true, t), [-ph(2); ph(1)], pen_on(k), at(L.stage_pos, t), lineAB, at(L.e_pen, t), ...
                R.v_cmd(k), R.w_cmd(k), at(L.V_true, t), md(k), t);
    f = findobj('Type','figure', 'Tag','XY_live');
    drawnow;
    I = print(f, '-RGBImage', '-r0');
    writeVideo(vw, imresize(I, [900 1600]));
end
close(vw);
close(findobj('Type','figure', 'Tag','XY_live'));
fprintf('recorded: %s  (%.1f s simulation, %d frames)\n', vfile, t_end, numel(0:dt:t_end));
end

function v = at(ts, t)
%  last logged sample at or before t
k = find(ts.Time <= t + 1e-9, 1, 'last');  if isempty(k), k = 1; end
d = ts.Data;
if ndims(d) == 3, v = d(:, :, k); else, v = d(k, :).'; end
v = double(v(:));
end
