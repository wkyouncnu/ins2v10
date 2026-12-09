function [v_cmd, omega_cmd, th_err, turn_dir_id, hold2_v1, hold2_v2, dist_wp] = Turning_Straight_Mode(WP1, WP2, x, y, theta, K_yaw, prm)
%TURNING_STRAIGHT_MODE  INS2v8 (2026-12-04): in-place turn toward the heading of the NEXT segment + corner-waypoint hold.
%   Ts = 0.01 s. Behaviour = INS2v7 with turn_hold 'wp' and turn_dir180 'cw' (reference run 20261202_094904).
%   INS2v8 removed: turn_hold 'off' / 'start' / 'wp2axis', turn_dir180 'shortest' / 'ccw', and the LOS term of the
%   target heading (it was inactive: FREEZE_ANG = pi), so the target is the bare line heading of WP1 -> WP2.
%
%   Target heading psi_line = atan2(WP2 - WP1); th_err = wrap(psi_line - theta).
%   CW rule (turns > DIR180_DEG = 150 deg): if the shortest way is CCW (th_err > 0), th_err is replaced by th_err - 2*pi
%   and followed UNWRAPPED until |th_err| < 90 deg; from there the wrapped error is used again (equal).
%   Turn-rate command: omega = K_yaw*th_err, at least W_MIN (|th_err| > 6 deg) or W_MIN_FINE outside +-1.5 deg,
%   limited to +-W_MAX.
%   Hold: v_cmd = sat(K_HOLD * dz((WP1 - p) . x_body, HOLD_DB), +-V_HOLD_MAX), x_body = [cos(theta) sin(theta)].
%   Inputs  WP1 (corner) / WP2 [p1 p2] m, x = p1, y = p2 controller position [m], theta [rad], K_yaw [1/s].
%   Outputs v_cmd [m/s], omega_cmd [rad/s], th_err [rad] (Chart exit, turn_ctrl, PID3), turn_dir_id (+-1 shortest way
%           CCW/CW, -2 forced CW), hold2_v1 = hold2_v2 = 0 (column kept), dist_wp = |WP1 - p| [m].

    hold2_v1 = 0.0;
    hold2_v2 = 0.0;

    WP1 = double(WP1(1:2));   WP2 = double(WP2(1:2));
    x = double(x(1));  y = double(y(1));  theta = double(theta(1));  K_yaw = double(K_yaw(1));

    W_MIN      = prm.turn.W_MIN;          % [rad/s] minimum turn rate while |th_err| > TH_FINE
    W_MIN_FINE = prm.turn.W_MIN_FINE;     % [rad/s] minimum turn rate for the last TH_FINE of the turn
    TH_FINE    = deg2rad(6);                 % [rad]
    W_MAX      = prm.turn.W_MAX;          % [rad/s] turn-rate limit
    TH_BAND    = deg2rad(1.5);               % [rad] inside this band only the P term acts
    K_HOLD     = prm.turn.K_HOLD;         % [1/s] corner-hold gain
    V_HOLD_MAX = prm.turn.V_HOLD_MAX;     % [m/s] corner-hold speed limit
    HOLD_DB    = prm.turn.HOLD_DB;        % [m]   dead zone of the along-body hold error
    DIR_THR    = prm.turn.DIR180_DEG * pi / 180;   % [rad] forced CW only above this heading change

    persistent seg_key fz_on fz_e fz_raw
    if isempty(seg_key)
        seg_key = [NaN; NaN];
        fz_on = 0; fz_e = 0; fz_raw = 0;
    end

    %% ---- Target heading = heading of the next segment ----
    d1 = WP2(1) - WP1(1);
    d2 = WP2(2) - WP1(2);
    if hypot(d1, d2) < 1e-6
        psi_line = theta;
    else
        psi_line = atan2(d2, d1) + prm.ilos.CRAB_FF;   % same as the Line reference
    end
    if any(WP2(:) ~= seg_key)              % new segment: starts unforced
        seg_key = WP2(:);
        fz_on = 0;
    end
    th_err = atan2(sin(psi_line - theta), cos(psi_line - theta));

    %% ---- Turns larger than DIR180_DEG: always clockwise ----
    raw = th_err;
    if fz_on > 0.5
        fz_e = fz_e + atan2(sin(raw - fz_raw), cos(raw - fz_raw));   % follow the error unwrapped
        fz_raw = raw;
        if abs(fz_e) < pi / 2
            fz_on = 0;                                     % back to the wrapped error (equal from here on)
        else
            th_err = fz_e;
        end
    elseif abs(raw) > DIR_THR && sgn(raw) ~= -1
        fz_on = 1; fz_raw = raw;
        fz_e = raw - sgn(raw) * 2 * pi;                    % target = current - (360 - |d|)
        th_err = fz_e;
    end
    if fz_on > 0.5
        turn_dir_id = -2;
    else
        turn_dir_id = sgn(th_err);
    end

    %% ---- Turn-rate command: P + minimum rate outside the band, then rate limit ----
    omega_cmd = K_yaw * th_err;
    if abs(th_err) > TH_FINE
        w_floor = W_MIN;
    else
        w_floor = W_MIN_FINE;
    end
    if abs(th_err) > TH_BAND && abs(omega_cmd) < w_floor
        omega_cmd = w_floor * sign(th_err);
    end
    omega_cmd = max(-W_MAX, min(W_MAX, omega_cmd));

    %% ---- Corner-waypoint hold along the body axis ----
    dp = WP1(:) - [x; y];
    dist_wp = hypot(dp(1), dp(2));
    e_fwd = dp(1) * cos(theta) + dp(2) * sin(theta);
    if abs(e_fwd) <= HOLD_DB
        e_fwd = 0;
    else
        e_fwd = e_fwd - HOLD_DB * sign(e_fwd);
    end
    v_cmd = max(-V_HOLD_MAX, min(V_HOLD_MAX, K_HOLD * e_fwd));
end

function y = sgn(x)
    if x >= 0, y = 1; else, y = -1; end
end
