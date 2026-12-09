function sim_plot(out, name)
%SIM_PLOT  Closed-loop result figure (same axes p2-p1 as the experiment graphs, true and controller-estimated values together)
%   sim_plot(out)            -> img/base_result.png
%   sim_plot(out, 'noise0')  -> img/base_result_noise0.png
if nargin < 2, name = ''; end
here = fileparts(mfilename('fullpath'));
R = sim_runlog(out);  t = R.t;  L = out.log;
ip = @(s) interp1(L.(s).Time, rs(L.(s)), t, 'previous', 'extrap');
ph = ip('pen_h');  ch = ip('c_h');  qc = ip('q_c');
xy = evalin('base', 'prm');
d = xy.xy.r_pen0(:) - xy.tag_offset(:);
c = cos(R.psi);  s = sin(R.psi);
sx = (R.stage_pos_X - xy.xy.c(1))/1000;  sy = (R.stage_pos_Y - xy.xy.c(2))/1000;
pe = [R.p1_tag + c.*(d(1)+sx) - s.*(d(2)+sy), R.p2_tag + s.*(d(1)+sx) + c.*(d(2)+sy)];   % estimated pen
WP = [R.wp1_p1(end) R.wp1_p2(end); R.wp2_p1(end) R.wp2_p2(end)];
seg2 = R.mode_line > 0.5 & R.wp_idx == 2;
md = R.mode_goto_start + 2*R.mode_turning + 3*R.mode_line + 4*R.mode_stop;

f = figure('Visible','off', 'Color','w', 'Position', [50 50 1400 900]);
tl = tiledlayout(f, 3, 2, 'TileSpacing','compact', 'Padding','compact');
%  path
ax = nexttile(tl, [1 2]); hold(ax, 'on'); grid(ax, 'on');
plot(ax, R.zk_x, R.zk_z, '.', 'Color', [0.75 0.75 0.75], 'MarkerSize', 4, 'DisplayName', 'ZK raw (tag)');
plot(ax, ch(:,2), ch(:,1), 'k-', 'LineWidth', 1.2, 'DisplayName', 'centre true');
plot(ax, R.p2_ctr, R.p1_ctr, 'b--', 'DisplayName', 'centre est.');
plot(ax, ph(seg2,2), ph(seg2,1), 'r-', 'LineWidth', 1.2, 'DisplayName', 'pen true');
plot(ax, pe(seg2,2), pe(seg2,1), 'm:', 'LineWidth', 1.2, 'DisplayName', 'pen est.');
plot(ax, [ch(find(md==2,1),2) WP(:,2)'], [ch(find(md==2,1),1) WP(:,1)'], 'g-', 'DisplayName', 'path');
plot(ax, WP(:,2), WP(:,1), 'go', 'MarkerFaceColor','g', 'HandleVisibility','off');
set(ax, 'XDir','reverse');  xlabel(ax, 'p_2 [m] (left +)');  ylabel(ax, 'p_1 [m] (up +)');
ylim(ax, WP(1,1) + [-0.05 0.05]);  legend(ax, 'Location','eastoutside');
title(ax, 'path (vertical zoom)');
%  heading
ax = nexttile(tl); hold(ax, 'on'); grid(ax, 'on');
plot(ax, t, rad2deg(qc(:,3)) - 90, 'k-', 'DisplayName', 'true');
plot(ax, t, rad2deg(R.psi), 'b--', 'DisplayName', 'est.');
plot(ax, t, rad2deg(R.psi_d), 'g:', 'LineWidth', 1.2, 'DisplayName', 'target (Line)');
ylim(ax, [-100 -80]);  xlabel(ax, 't [s]');  ylabel(ax, '\psi_h [deg]');  legend(ax, 'Location','best');
title(ax, 'heading');
%  mode
ax = nexttile(tl); hold(ax, 'on'); grid(ax, 'on');
plot(ax, t, md, 'k-', 'DisplayName', 'mode');  plot(ax, t, R.wp_idx, 'b--', 'DisplayName', 'wp idx');
plot(ax, t, R.tc_phase/2, 'm:', 'DisplayName', 'turn phase/2');
xlabel(ax, 't [s]');  legend(ax, 'Location','best');  title(ax, 'mode (1 goto 2 turn 3 line 4 stop)');
ax = nexttile(tl); hold(ax, 'on'); grid(ax, 'on');
plot(ax, t, 1e3*(ch(:,1) - WP(1,1)), 'k-', 'DisplayName', 'centre true');
plot(ax, t, 1e3*(R.p1_ctr - WP(1,1)), 'b--', 'DisplayName', 'centre est.');
e = nan(size(t));  e(seg2) = 1e3*(ph(seg2,1) - WP(1,1));  plot(ax, t, e, 'r-', 'DisplayName', 'pen true');
e(seg2) = 1e3*(pe(seg2,1) - WP(1,1));  plot(ax, t, e, 'm:', 'LineWidth', 1.2, 'DisplayName', 'pen est.');
ylim(ax, [-30 30]);  xlabel(ax, 't [s]');  ylabel(ax, 'p_1 - 0.2 [mm]');  legend(ax, 'Location','best');
title(ax, 'vertical error (line y = 0.2 m)');
%  stage
ax = nexttile(tl); hold(ax, 'on'); grid(ax, 'on');
plot(ax, t, R.s_cmd_X, 'b-', t, R.stage_pos_X, 'b:', t, R.s_cmd_Y, 'r-', t, R.stage_pos_Y, 'r:');
yline(ax, [0 50], 'k--');  xlabel(ax, 't [s]');  ylabel(ax, '[mm]');
legend(ax, {'X cmd','X pos','Y cmd','Y pos'}, 'Location','best');  title(ax, 'XY stage (X forward, Y left)');
M = sim_metrics(out, false);
title(tl, sprintf(['v9 + AVT-3C model: WP1->WP2 pen RMS true %.2f mm / est. %.2f mm, centre RMS %.2f mm, ' ...
    'WP1 switch centre lateral %.1f along %.1f mm'], M.pen2_rms, 1e3*sqrt(mean((pe(seg2,1)-WP(1,1)).^2)), M.c2_rms, M.wp1_lat, M.wp1_along));
if ~isempty(name), name = ['_' name]; end
exportgraphics(f, fullfile(here, '1_img', ['base_result' name '.png']), 'Resolution', 110);
close(f);
end

function x = rs(ts)
x = squeeze(ts.Data);
if size(x, 1) ~= numel(ts.Time), x = x.'; end
end
