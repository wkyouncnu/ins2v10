function INS9_plot(out, name)
%INS9_PLOT  폐루프 결과 그림 (실험 그래프와 같은 좌표 p2-p1, 참값과 제어기 추정값을 함께)
%          Closed-loop result figure (same axes p2-p1 as the experiment graphs, true and controller-estimated values together)
%   INS9_plot(out)            -> img/INS9_result.png
%   INS9_plot(out, 'noise0')  -> img/INS9_result_noise0.png
if nargin < 2, name = ''; end
here = fileparts(mfilename('fullpath'));
R = INS9_runlog(out);  t = R.t;  L = out.log;
ip = @(s) interp1(L.(s).Time, rs(L.(s)), t, 'previous', 'extrap');
ph = ip('pen_h');  ch = ip('c_h');  qc = ip('q_c');
xy = evalin('base', 'ins2v2');
d = xy.xy.r_pen0(:) - xy.tag_offset(:);
c = cos(R.psi);  s = sin(R.psi);
sx = (R.stage_pos_X - xy.xy.c(1))/1000;  sy = (R.stage_pos_Y - xy.xy.c(2))/1000;
pe = [R.p1_tag + c.*(d(1)+sx) - s.*(d(2)+sy), R.p2_tag + s.*(d(1)+sx) + c.*(d(2)+sy)];   % 제어기 추정 펜 / estimated pen
WP = [R.wp1_p1(end) R.wp1_p2(end); R.wp2_p1(end) R.wp2_p2(end)];
seg2 = R.mode_line > 0.5 & R.wp_idx == 2;
md = R.mode_goto_start + 2*R.mode_turning + 3*R.mode_line + 4*R.mode_stop;

f = figure('Visible','off', 'Color','w', 'Position', [50 50 1400 900]);
tl = tiledlayout(f, 3, 2, 'TileSpacing','compact', 'Padding','compact');
%  (a) 경로 / path
ax = nexttile(tl, [1 2]); hold(ax, 'on'); grid(ax, 'on');
plot(ax, R.zk_x, R.zk_z, '.', 'Color', [0.75 0.75 0.75], 'MarkerSize', 4, 'DisplayName', 'ZK raw (tag)');
plot(ax, ch(:,2), ch(:,1), 'k-', 'LineWidth', 1.2, 'DisplayName', '중심 참값 / centre true');
plot(ax, R.p2_ctr, R.p1_ctr, 'b--', 'DisplayName', '중심 추정 / centre est.');
plot(ax, ph(seg2,2), ph(seg2,1), 'r-', 'LineWidth', 1.2, 'DisplayName', '펜 참값 / pen true');
plot(ax, pe(seg2,2), pe(seg2,1), 'm:', 'LineWidth', 1.2, 'DisplayName', '펜 추정 / pen est.');
plot(ax, [ch(find(md==2,1),2) WP(:,2)'], [ch(find(md==2,1),1) WP(:,1)'], 'g-', 'DisplayName', '경로 / path');
plot(ax, WP(:,2), WP(:,1), 'go', 'MarkerFaceColor','g', 'HandleVisibility','off');
set(ax, 'XDir','reverse');  xlabel(ax, 'p_2 [m] (왼쪽 + / left +)');  ylabel(ax, 'p_1 [m] (위 + / up +)');
ylim(ax, WP(1,1) + [-0.05 0.05]);  legend(ax, 'Location','eastoutside');
title(ax, '경로 (세로 확대) / path (vertical zoom)');
%  (b) 헤딩 / heading
ax = nexttile(tl); hold(ax, 'on'); grid(ax, 'on');
plot(ax, t, rad2deg(qc(:,3)) - 90, 'k-', 'DisplayName', '참값 / true');
plot(ax, t, rad2deg(R.psi), 'b--', 'DisplayName', '추정 / est.');
plot(ax, t, rad2deg(R.psi_d), 'g:', 'LineWidth', 1.2, 'DisplayName', '목표 (Line) / target');
ylim(ax, [-100 -80]);  xlabel(ax, 't [s]');  ylabel(ax, '\psi_h [deg]');  legend(ax, 'Location','best');
title(ax, '헤딩 / heading');
%  (c) 모드 / mode
ax = nexttile(tl); hold(ax, 'on'); grid(ax, 'on');
plot(ax, t, md, 'k-', 'DisplayName', 'mode');  plot(ax, t, R.wp_idx, 'b--', 'DisplayName', 'wp idx');
plot(ax, t, R.tc_phase/2, 'm:', 'DisplayName', 'turn phase/2');
xlabel(ax, 't [s]');  legend(ax, 'Location','best');  title(ax, '모드 (1 goto 2 turn 3 line 4 stop)');
%  (d) 횡오차 / cross error (p1 - WP p1, 직선이 수평)
ax = nexttile(tl); hold(ax, 'on'); grid(ax, 'on');
plot(ax, t, 1e3*(ch(:,1) - WP(1,1)), 'k-', 'DisplayName', '중심 참값');
plot(ax, t, 1e3*(R.p1_ctr - WP(1,1)), 'b--', 'DisplayName', '중심 추정');
e = nan(size(t));  e(seg2) = 1e3*(ph(seg2,1) - WP(1,1));  plot(ax, t, e, 'r-', 'DisplayName', '펜 참값');
e(seg2) = 1e3*(pe(seg2,1) - WP(1,1));  plot(ax, t, e, 'm:', 'LineWidth', 1.2, 'DisplayName', '펜 추정');
ylim(ax, [-30 30]);  xlabel(ax, 't [s]');  ylabel(ax, 'p_1 - 0.2 [mm]');  legend(ax, 'Location','best');
title(ax, '수직 오차 (직선 y = 0.2 m) / vertical error');
%  (e) 스테이지 / stage
ax = nexttile(tl); hold(ax, 'on'); grid(ax, 'on');
plot(ax, t, R.s_cmd_X, 'b-', t, R.stage_pos_X, 'b:', t, R.s_cmd_Y, 'r-', t, R.stage_pos_Y, 'r:');
yline(ax, [0 50], 'k--');  xlabel(ax, 't [s]');  ylabel(ax, '[mm]');
legend(ax, {'X cmd','X pos','Y cmd','Y pos'}, 'Location','best');  title(ax, 'XY 스테이지 (X 전진, Y 왼쪽)');
M = INS9_metrics(out, false);
title(tl, sprintf(['INS2v9 + AVT-3C 운동모델: WP1->WP2 펜 RMS 참값 %.2f mm / 추정 %.2f mm, 중심 RMS %.2f mm, ' ...
    'WP1 전환 중심 횡 %.1f 종 %.1f mm'], M.pen2_rms, 1e3*sqrt(mean((pe(seg2,1)-WP(1,1)).^2)), M.c2_rms, M.wp1_lat, M.wp1_along));
if ~isempty(name), name = ['_' name]; end
exportgraphics(f, fullfile(here, 'img', ['INS9_result' name '.png']), 'Resolution', 110);
close(f);
end

function x = rs(ts)
x = squeeze(ts.Data);
if size(x, 1) ~= numel(ts.Time), x = x.'; end
end
