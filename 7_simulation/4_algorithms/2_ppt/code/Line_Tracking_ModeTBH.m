function [v_cmd, omega_cmd, dist_to_WP2, vr_feedforward, cross_track_error, psi_d, sig_ei, s_rem_o, d_sw, trj_xr, trj_yr, trj_ex, trj_ey, trj_eth, trj_v, trj_w, trj_lead, lg_id] = Line_Tracking_Mode(WP1, WP2, x, y, theta, t, t_state4_start, v_ref, K_px, K_py, K_ptheta, u_meas, prm)
%LINE_TRACKING_MODE  INS2v8 (2026-12-04): Line law 'traj' only (operator's time-based rabbit). Ts = 0.01 s.
%   INS2v8 removed the INS2v3/v4 laws v2 / los / ilos, the 'predicted' waypoint switch and the approach cap
%   (none used by the reference run 20261202_094904). Behaviour = INS2v7 with line_guidance 'traj', wp_switch 'fixed'.
%
%   Segment WP1 -> WP2, th_final = atan2(WP2 - WP1), dist_total = |WP2 - WP1|, t_traj = t - t_state4_start (Line entry)
%     d_traj = min(VREF*t_traj, dist_total); rabbit x_r = WP1 + d_traj*[cos sin](th_final), th_r = th_final + CRAB_FF
%     vr_ff  = VREF while d_traj < dist_total, else 0
%     [ex; ey; eth] = R(theta)*[x_r - x; y_r - y; th_r - theta], R = [c s 0; -s c 0; 0 0 1], eth wrapped to +-pi
%     v_cmd = vr_ff*cos(eth) + KX*sat(ex, +-EX_MAX),  omega_cmd = KY*ey + KTH*sin(eth)
%   Parameters prm.traj: traj_kx (0.8), traj_ky (2), traj_kth (2.5), traj_vref (= v_max_run), traj_ex_max (0.05 m);
%   prm.ilos.CRAB_FF [rad] (setup_run crab_ff_deg).
%   Inputs  WP1, WP2 [p1 p2] m; x = p1, y = p2 controller position [m]; theta heading [rad]; t clock [s];
%           t_state4_start Line-entry time from the Chart [s].
%           v_ref, K_px, K_py, K_ptheta, u_meas: NOT used (ports kept for the wiring).
%   Outputs v_cmd [m/s], omega_cmd [rad/s] (before the Line saturations), dist_to_WP2 = s_rem along-track distance left
%           [m] (Chart switches at < 0.015 m), vr_feedforward [m/s], cross_track_error = |e| [m], psi_d = th_r [rad],
%           sig_ei = 0, s_rem_o = s_rem [m], d_sw = 0.03 m, rabbit trj_xr/trj_yr [m], trj_ex/trj_ey [m], trj_eth [rad],
%           trj_v [m/s], trj_w [rad/s], trj_lead = d_traj - along-track position [m], lg_id = 3 ('traj').

    sig_ei = 0.0; d_sw = 0.03; lg_id = 3;

    WP1 = double(WP1(1:2));   WP2 = double(WP2(1:2));
    x = double(x(1));  y = double(y(1));  theta = double(theta(1));
    t = double(t(1));  t_state4_start = double(t_state4_start(1));

    KX      = prm.traj.traj_kx;       % [1/s]
    KY      = prm.traj.traj_ky;       % [rad/s/m]
    KTH     = prm.traj.traj_kth;      % [1/s]
    VREF    = prm.traj.traj_vref;     % [m/s] rabbit speed
    EX_MAX  = prm.traj.traj_ex_max;   % [m]   |ex| used in v_cmd
    CRAB_FF = prm.ilos.CRAB_FF;       % [rad] crab feed-forward

    %% ---- Segment geometry ----
    d1 = WP2(1) - WP1(1);
    d2 = WP2(2) - WP1(2);
    if hypot(d1, d2) < 1e-6
        psi_line = theta;
    else
        psi_line = atan2(d2, d1);
    end
    c = cos(psi_line);  s = sin(psi_line);
    e     = -(x - WP1(1)) * s + (y - WP1(2)) * c;      % + = left of the path
    s_rem =  (WP2(1) - x) * c + (WP2(2) - y) * s;      % signed along-track distance left

    %% ---- Rabbit (restarts at WP1 at every Line entry) ----
    dist_total = sqrt(d1^2 + d2^2);
    t_traj     = t - t_state4_start;
    d_traj     = min(VREF * max(0, t_traj), dist_total);
    s_al       = (x - WP1(1)) * c + (y - WP1(2)) * s;   % robot along-track position from WP1
    x_r  = WP1(1) + d_traj * cos(psi_line);
    y_r  = WP1(2) + d_traj * sin(psi_line);
    th_r = psi_line + CRAB_FF;
    if d_traj < dist_total
        vr_ff = VREF;
    else
        vr_ff = 0;
    end

    %% ---- Law ----
    dxg = x_r - x;  dyg = y_r - y;  ct = cos(theta);  st = sin(theta);
    ex  =  ct * dxg + st * dyg;                        % [m] along the body axis (+ = rabbit ahead)
    ey  = -st * dxg + ct * dyg;                        % [m] lateral, + = rabbit on the robot's left
    eth = atan2(sin(th_r - theta), cos(th_r - theta));
    ex_s = max(-EX_MAX, min(EX_MAX, ex));
    v_cmd     = vr_ff * cos(eth) + KX * ex_s;
    omega_cmd = KY * ey + KTH * sin(eth);

    %% ---- Outputs ----
    vr_feedforward = vr_ff;
    psi_d = th_r;
    trj_xr = x_r; trj_yr = y_r; trj_ex = ex; trj_ey = ey; trj_eth = eth;
    trj_v = v_cmd; trj_w = omega_cmd; trj_lead = d_traj - s_al;
    dist_to_WP2       = s_rem(1);
    cross_track_error = abs(e(1));
    s_rem_o           = s_rem(1);
end
