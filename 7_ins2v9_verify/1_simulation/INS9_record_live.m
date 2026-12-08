function vfile = INS9_record_live(out, vfile)
%INS9_RECORD_LIVE  폐루프 결과를 3D 실시간 화면(STL)으로 다시 그려 MP4 로 저장 (5_XY XY_record_live 와 같은 방식)
%                 Replays the closed-loop result in the 3D live view (STL) and saves an MP4 (same as 5_XY XY_record_live)
%   INS9_record_live            -> 기준 시뮬레이션을 돌려 video/INS9_1_live_view.mp4
%   INS9_record_live(out)       -> 주어진 결과로 / with the given result
%   프레임은 그림 창 하나를 화면 밖에서 렌더링 (print -RGBImage) — 화면 캡처가 아니다. 0.1 s 마다 1 프레임, 20 fps (2 배속)
%   Frames are rendered off-screen from one figure (print -RGBImage) — not a screen capture. One frame per 0.1 s, 20 fps (2x)
here = fileparts(mfilename('fullpath'));  cd(here);
if nargin < 2 || isempty(vfile), vfile = fullfile(here, 'video', 'INS9_1_live_view.mp4'); end
evalin('base', 'INS9_setup;');
if nargin < 1 || isempty(out)
    out = sim('INS9_1_closed_loop', 'StopTime', '70');
end
%  INS9_animate 가 읽는 기하 (벽면 좌표) / geometry read by INS9_animate (wall frame)
evalin('base', ['r_pen0 = r_pen_true; pen_d = r_pen0 - r_tag; line_pre = 0.0; line_post = 0.0; ' ...
                'stl_file = fullfile(fileparts(pwd), ''4_CAD'', ''AVT-3C.stl'');']);
R = INS9_runlog(out);  L = out.log;
WP = [R.wp1_p1(end) R.wp1_p2(end); R.wp2_p1(end) R.wp2_p2(end)];
lineAB = [-WP(1,2); WP(1,1); -WP(2,2); WP(2,1)];          % (p1, p2) -> 벽면 (x, y) / to wall (x, y)
md = R.mode_goto_start + 2*R.mode_turning + 3*R.mode_line + 4*R.mode_stop;
pen_on = double(R.mode_line > 0.5 & R.wp_idx == 2);
dt = 0.1;  t_end = R.t(end);
close(findobj('Type','figure', 'Tag','XY_live'));
ws = warning('off', 'all');  cw = onCleanup(@() warning(ws));
vw = VideoWriter(vfile, 'MPEG-4');  vw.FrameRate = 20;  vw.Quality = 90;  open(vw);
for t = 0:dt:t_end
    k = find(R.t <= t + 1e-9, 1, 'last');  if isempty(k), k = 1; end
    ph = at(L.pen_h, t);
    INS9_animate(at(L.q_true, t), [-ph(2); ph(1)], pen_on(k), at(L.stage_pos, t), lineAB, at(L.e_pen, t), ...
                R.v_cmd(k), R.w_cmd(k), at(L.V_true, t), md(k), t);
    f = findobj('Type','figure', 'Tag','XY_live');
    drawnow;
    I = print(f, '-RGBImage', '-r0');
    writeVideo(vw, imresize(I, [900 1600]));
end
close(vw);
close(findobj('Type','figure', 'Tag','XY_live'));
fprintf('녹화 완료: %s  (%.1f s 시뮬레이션, %d 프레임)\n', vfile, t_end, numel(0:dt:t_end));
end

function v = at(ts, t)
%  시각 t 직전의 기록값 (zero-order hold) / last logged sample at or before t
k = find(ts.Time <= t + 1e-9, 1, 'last');  if isempty(k), k = 1; end
d = ts.Data;
if ndims(d) == 3, v = d(:, :, k); else, v = d(k, :).'; end
v = double(v(:));
end
