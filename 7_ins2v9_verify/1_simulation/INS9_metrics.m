function M = INS9_metrics(out, verbose)
%INS9_METRICS  폐루프 결과 지표 (실험 그래프와 같은 구간) / closed-loop metrics (same intervals as the experiment graphs)
%   M = INS9_metrics(out)
%   구간 / intervals : Line1 = Start -> WP1 (wp_idx 1, Line 모드),  Line2 = WP1 -> WP2 (wp_idx 2, Line 모드)
%   M.pen2_rms/max [mm]  WP1->WP2 펜 횡오차 (참값) / true pen cross error
%   M.c1_rms, M.c2_rms [mm]  중심 횡오차 (각 구간 직선 기준) / centre cross error to each segment
%   M.wp1_lat, M.wp1_along [mm]  WP1 전환 순간 중심의 WP1 기준 횡·종 오차 / centre error at the WP1 switch
%   M.t_turn0 [s]  첫 Turning 시간 / duration of the first turn;  M.psi_over [deg] 첫 회전 뒤 최대 헤딩 오차
if nargin < 2, verbose = true; end
R = INS9_runlog(out);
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
%  Line1 직선: 고정 출발점 -> WP1. 출발점 = Line1 시작 때 제어기가 얼린 점 (WP_prev) / frozen start point
k1 = find(seg1, 1);
A1 = [R.wp1_p1(k1); R.wp1_p2(k1)];   % idx 1 일 때 wp1_* = WP_prev (waypoint_manager) 인지 확인용
[~, pA] = deal([]);  %#ok<ASGLU>
P0 = [ch(find(turn, 1), 1); ch(find(turn, 1), 2)];    % 첫 Turning 때 중심 = 출발점 / centre at the first turn
cte = @(p, A, B) ((B(1)-A(1))*(p(:,2)-A(2)) - (B(2)-A(2))*(p(:,1)-A(1))) / norm(B - A);
c1 = cte(ch(seg1,:), P0, WP(1,:)');
c2 = cte(ch(seg2,:), WP(1,:)', WP(2,:)');
e2 = cte(ph(seg2,:), WP(1,:)', WP(2,:)');
%  펜이 실제로 긋는 구간: 스테이지 목표가 중앙을 떠난 뒤 (pen_logic_node H_T4 와 같은 뜻)
%  drawing interval: after the stage target leaves the centre (same idea as pen_logic_node H_T4)
M.pen2_rms = 1e3*sqrt(mean(e2.^2));   M.pen2_max = 1e3*max(abs(e2));
M.c2_rms = 1e3*sqrt(mean(c2.^2));     M.c2_max = 1e3*max(abs(c2));
M.c1_rms = 1e3*sqrt(mean(c1.^2));     M.c1_max = 1e3*max(abs(c1));
M.ser.t2 = t(seg2) - t(find(seg2, 1));  M.ser.c2 = 1e3*c2;  M.ser.e2 = 1e3*e2;   % 그림용 시계열 / series for plots
M.ser.t = t;  M.ser.psi = rad2deg(qc(:,3)) - 90;  M.ser.mode = R.mode_turning + 2*R.mode_line;
ks = find(diff(R.wp_idx) > 0 & t(1:end-1) > 1, 1) + 1;   % WP1 전환 (시작 순간 0->1 제외) / WP1 switch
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
    fprintf(['  Turning0 %.2f s (끝 psi %.1f) | Line1 중심 RMS %.2f max %.2f mm | WP1 전환 t %.2f, 중심 횡 %.1f 종 %.1f mm\n' ...
             '  Line2 펜 RMS %.2f max %.2f mm, 중심 RMS %.2f max %.2f mm | 스테이지 X %.1f-%.1f Y %.1f-%.1f mm, clamp %.1f %% | 끝 %d\n'], ...
        M.t_turn0, M.psi_turn0_end, M.c1_rms, M.c1_max, M.t_wp1, M.wp1_lat, M.wp1_along, ...
        M.pen2_rms, M.pen2_max, M.c2_rms, M.c2_max, M.stage_range, M.clamped, M.done);
end
end

function x = reshape_ts(ts)
x = squeeze(ts.Data);
if size(x, 1) ~= numel(ts.Time), x = x.'; end
end
