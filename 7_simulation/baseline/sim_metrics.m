function M = sim_metrics(out, verbose)
%SIM_METRICS  Closed-loop metrics (same intervals as the experiment graphs)
%   M = sim_metrics(out)
%   true pen cross error
%   centre cross error to each segment
%   centre error at the WP1 switch
if nargin < 2, verbose = true; end
R = sim_runlog(out);
t = R.t;
L = out.log;
g = @(s) reshape_ts(L.(s));
qc = g('q_c');  st = g('stage_pos');  ph = g('pen_h');  ch = g('c_h');
tl = L.q_c.Time;
ip = @(x) interp1(tl, x, t, 'previous', 'extrap');
qc = ip(qc);  ph = ip(ph);  ch = ip(ch);  st = ip(st);
WP = [R.wp1_p1(end) R.wp1_p2(end); R.wp2_p1(end) R.wp2_p2(end)];
line = R.mode_line > 0.5;  turn = R.mode_turning > 0.5;
seg1 = line & R.wp_idx == 1;  seg2 = line & R.wp_idx == 2;
%  frozen start point
k1 = find(seg1, 1);
A1 = [R.wp1_p1(k1); R.wp1_p2(k1)];
[~, pA] = deal([]);  %#ok<ASGLU>
P0 = [ch(find(turn, 1), 1); ch(find(turn, 1), 2)];    % centre at the first turn
cte = @(p, A, B) ((B(1)-A(1))*(p(:,2)-A(2)) - (B(2)-A(2))*(p(:,1)-A(1))) / norm(B - A);
c1 = cte(ch(seg1,:), P0, WP(1,:)');
c2 = cte(ch(seg2,:), WP(1,:)', WP(2,:)');
e2 = cte(ph(seg2,:), WP(1,:)', WP(2,:)');
%  drawing interval: after the stage target leaves the centre (same idea as pen_logic_node H_T4)
M.pen2_rms = 1e3*sqrt(mean(e2.^2));   M.pen2_max = 1e3*max(abs(e2));
M.c2_rms = 1e3*sqrt(mean(c2.^2));     M.c2_max = 1e3*max(abs(c2));
M.c1_rms = 1e3*sqrt(mean(c1.^2));     M.c1_max = 1e3*max(abs(c1));
M.ser.t2 = t(seg2) - t(find(seg2, 1));  M.ser.c2 = 1e3*c2;  M.ser.e2 = 1e3*e2;   % series for plots
M.ser.t = t;  M.ser.psi = rad2deg(qc(:,3)) - 90;  M.ser.mode = R.mode_turning + 2*R.mode_line;
ks = find(diff(R.wp_idx) > 0 & t(1:end-1) > 1, 1) + 1;   % WP1 switch
if ~isempty(ks)
    u = (WP(1,:)' - P0) / norm(WP(1,:)' - P0);  n = [-u(2); u(1)];
    d = ch(ks,:)' - WP(1,:)';
    M.wp1_lat = 1e3*dot(n, d);  M.wp1_along = 1e3*dot(u, d);  M.t_wp1 = t(ks);
else
    M.wp1_lat = NaN;  M.wp1_along = NaN;  M.t_wp1 = NaN;
end
kt = find(turn, 1);  ke = kt - 1 + find(~turn(kt:end), 1);
M.t_turn0 = t(ke) - t(kt);
psi_t = rad2deg(qc(:,3)) - 90;
M.psi_turn0_end = psi_t(ke);
kl = find(seg2, 1);
M.t_line2 = t(kl);
M.t_end2 = t(find(seg2, 1, 'last'));
M.done = any(R.mode_stop > 0.5);
M.stage_range = [min(st(seg2,1)) max(st(seg2,1)) min(st(seg2,2)) max(st(seg2,2))];
M.clamped = 100*mean(R.xy_clamped(seg2) > 0.5);
if verbose
    fprintf(['  Turning0 %.2f s (end psi %.1f) | Line1 centre RMS %.2f max %.2f mm | WP1 switch t %.2f, centre lateral %.1f along %.1f mm\n' ...
             '  Line2 pen RMS %.2f max %.2f mm, centre RMS %.2f max %.2f mm | stage X %.1f-%.1f Y %.1f-%.1f mm, clamp %.1f %% | done %d\n'], ...
        M.t_turn0, M.psi_turn0_end, M.c1_rms, M.c1_max, M.t_wp1, M.wp1_lat, M.wp1_along, ...
        M.pen2_rms, M.pen2_max, M.c2_rms, M.c2_max, M.stage_range, M.clamped, M.done);
end
end

function x = reshape_ts(ts)
x = squeeze(ts.Data);
if size(x, 1) ~= numel(ts.Time), x = x.'; end
end
