function [yaw, u, v, rate_ctrl, rate_new, th_psi0, th_grav, th_acc, gz_bias, th_zk, rate_zk, zk_hdg_ok, hdg_act, hdg_diff, hdg_warn, hdg_fault, zk_hdg_rej, sel_ids, ...
          w_meas, th_zk_bz, th_zk_wd, zk_off_bz, th_abs, th_abs_arm, abs_std, abs_ok, xs_delta, xs_grav_arm, abs_minus_xs, zk_ori_age, zk_off_warn, th_init, v3_ids] = ...
          heading_src(psi, p1_dot, p2_dot, gz, ax, ay, imu_new, dpsi_zk, att_valid, zk_stamp, zq, att_new, prm)
%HEADING_SRC  INS2v8 (2026-12-04): controller heading / yaw-rate source (block "heading_src"). Ts = 0.01 s.
%   Behaviour = INS2v7 with control_sensors 'zk_only', zk_heading_method 'body_z', zk_heading_init 'zk_abs'
%   (reference run 20261202_094904). INS2v8 removed the zk_xsens selection, the world_axis method as controller
%   heading, the xsens_at_arm / facing_up initialisations and the theta_ref_mode choice. The Xsens and world-axis
%   values are still computed and logged (reference only, never used by the controller).
%   Inputs
%     psi       : Xsens heading of transform_state [rad] (reference only)
%     p1_dot, p2_dot : plane velocity [m/s] (for u, v along the controller heading)
%     gz        : Xsens angular_velocity.z [rad/s], ax, ay : linear_acceleration x, y [m/s^2], imu_new : IsNew /imu/data
%     dpsi_zk   : ZK rotation about the WORLD axis closest to tag z at ARM [deg] (ZK_att block; logged as th_zk_wd)
%     att_valid : 1 while ZK_att holds a reference (ready AND armed) and the quaternion is valid
%     zk_stamp  : header stamp of the last NEW /zerokey/position sample [s]
%     zq        : /zerokey/orientation [w x y z] (body -> ZK attitude world), att_new : IsNew of /zerokey/orientation
%   Outputs
%     yaw       : controller heading [rad] = th_init (absolute M3 heading at ARM) + body-z twist since ARM (jump-filtered);
%                 before ARM the live M3 window mean
%     u, v      : body velocity along yaw [m/s];  rate_ctrl = rate_zk, rate_new = new accepted ZK sample
%     th_psi0, th_grav, th_acc, gz_bias : Xsens headings / bias (reference, logged)
%     th_zk, rate_zk, zk_hdg_ok : ZK heading after ARM, its rate [rad/s], reference held
%     hdg_act = 1;  hdg_diff = yaw - Xsens psi0 aligned at ARM [deg];  hdg_warn = |hdg_diff| > cmp_deg (warning only)
%     hdg_fault = 0 (zk_only never faults on the Xsens comparison; column kept);  zk_hdg_rej = rejected ZK steps
%     sel_ids, v3_ids : logged selector ids (constants of params_internal.m)
%     w_meas = rate_ctrl; th_zk_bz (body-z, no jump filter), th_zk_wd (world-axis, no jump filter) [rad];
%     zk_off_bz : off-axis swing of q_rel [deg]; th_abs (live M3 heading), th_abs_arm, abs_std [deg], abs_ok;
%     xs_delta [deg], xs_grav_arm [rad], abs_minus_xs [deg] (ARM comparison, reference); zk_ori_age [s] (99 = never);
%     zk_off_warn; th_init [rad]
    Ts = 0.01;
    S = prm.src;
    sel_ids = [S.zk_mode_id; S.heading_src_id; S.theta_ref_id; S.pf_pred_id];
    v3_ids = [S.cs_id; S.method_id; S.zk_init_id; S.pf_hold_id; S.turn_tuning_id];
    NA = 100;                                            % ring buffer length (>= abs_n)

    persistent t t_imu axf ayf have_a thg have_g sb nb b moving have_ref th0 acc pend npend U r s_last nrej th_init_ok
    persistent q0 tw_last bz_acc abuf_s abuf_c abuf_ok abuf_v xbuf_s xbuf_c ai t_att att_seen psi_ref abs_arm_h xs_arm_h abs_std_h abs_ok_h th_bz_h th_wd_h off_h
    if isempty(t)
        t = 0; t_imu = -1; axf = 0; ayf = 0; have_a = false; thg = 0; have_g = false; sb = 0; nb = 0; b = 0; moving = false;
        have_ref = false; th0 = 0; acc = 0; pend = 0; npend = 0; U = 0; r = 0; s_last = 0; nrej = 0;
        th_init_ok = false;
        q0 = [1; 0; 0; 0]; tw_last = 0; bz_acc = 0;
        abuf_s = zeros(NA, 1); abuf_c = zeros(NA, 1); abuf_ok = false(NA, 1); abuf_v = zeros(NA, 1);
        xbuf_s = zeros(NA, 1); xbuf_c = zeros(NA, 1); ai = 1; t_att = 0; att_seen = false; psi_ref = 0;
        abs_arm_h = 0; xs_arm_h = 0; abs_std_h = 0; abs_ok_h = 0; th_bz_h = 0; th_wd_h = 0; off_h = 0;
    end
    t = t + Ts;

    %% Xsens heading, psi0 version (bit-exact pass-through)
    th_psi0 = psi;

    %% Xsens gravity heading (heading_hold.py HeadingEstimator, model units)
    g = double(gz(1));
    if double(imu_new(1)) > 0.5
        if t_imu < 0, dt = Ts; else, dt = max(1e-3, min(0.2, t - t_imu)); end
        t_imu = t;
        if ~moving
            if nb >= S.n_bias_min && abs(g - b) > S.bias_lim_dps * pi / 180
                moving = true;                          % first rotation: bias frozen
            else
                sb = sb + g; nb = nb + 1; b = sb / nb;  % still start: mean gz
            end
        end
        if ~have_a
            axf = double(ax(1)); ayf = double(ay(1)); have_a = true;
        else
            k = min(1, dt / S.tau_acc);
            axf = axf + k * (double(ax(1)) - axf); ayf = ayf + k * (double(ay(1)) - ayf);
        end
        if sqrt(axf * axf + ayf * ayf) >= 3
            ta = wr(S.fwd_axis_deg * pi / 180 - atan2(ayf, axf));
            if ~have_g
                thg = ta; have_g = true;
            else
                pred = thg + (g - b) * dt;
                thg = wr(pred + (dt / S.tau_cf) * wr(ta - pred));
            end
        end
    end
    th_acc = 0;
    if sqrt(axf * axf + ayf * ayf) >= 3, th_acc = wr(S.fwd_axis_deg * pi / 180 - atan2(ayf, axf)); end
    gz_bias = b;
    if have_g, th_grav = thg; else, th_grav = psi; end

    %% ZK quaternion (normalised), orientation age, absolute heading (gravity-up, M3) and the pre-ARM window
    q = [double(zq(1)); double(zq(2)); double(zq(3)); double(zq(4))];
    nq = sqrt(q' * q);
    qv = nq >= 0.5;
    if qv, q = q / nq; end
    if double(att_new(1)) > 0.5
        t_att = t; att_seen = true;
    end
    zk_ori_age = 99;
    if att_seen, zk_ori_age = t - t_att; end
    th_abs = 0;
    if qv
        r31 = 2 * (q(2) * q(4) - q(1) * q(3));          % world-z components of body x and body y (R(3,1), R(3,2))
        r32 = 2 * (q(3) * q(4) + q(1) * q(2));
        th_abs = wr(S.abs_s * atan2(r32, r31) + S.abs_c_deg * pi / 180);
    end
    spd = sqrt(p1_dot * p1_dot + p2_dot * p2_dot);
    abuf_s(ai) = sin(th_abs); abuf_c(ai) = cos(th_abs); abuf_ok(ai) = qv; abuf_v(ai) = spd;
    xbuf_s(ai) = sin(th_acc); xbuf_c(ai) = cos(th_acc);
    ai = ai + 1; if ai > NA, ai = 1; end
    na = min(NA, S.abs_n);
    nok = 0; ss = 0; cc = 0; xs_ = 0; xc_ = 0; vmx = 0;
    for j = 1:NA                                         % the last na samples (fixed-size loop, codegen)
        if j <= na
            ij = mod((ai - 2) - (j - 1), NA) + 1;
            if abuf_ok(ij)
                nok = nok + 1; ss = ss + abuf_s(ij); cc = cc + abuf_c(ij);
            end
            xs_ = xs_ + xbuf_s(ij); xc_ = xc_ + xbuf_c(ij); vmx = max(vmx, abuf_v(ij));
        end
    end
    am = 0; asd = 0;
    if nok > 0
        am = atan2(ss, cc);
        dd = 0;
        for j = 1:NA
            if j <= na
                ij = mod((ai - 2) - (j - 1), NA) + 1;
                if abuf_ok(ij), e = wr(atan2(abuf_s(ij), abuf_c(ij)) - am); dd = dd + e * e; end
            end
        end
        asd = sqrt(dd / nok) * 180 / pi;
    end
    xm = atan2(xs_, xc_);
    a_ok = double(nok >= na && vmx <= S.abs_vmax);

    %% ZK heading: theta_init + body-z twist since ARM, jump filter, rate from header stamps
    valid = double(att_valid(1)) > 0.5;
    d = double(dpsi_zk(1));
    st = double(zk_stamp(1));
    zk_new = false;
    % body-z twist of q_rel = conj(q0) * q (computed every step while a reference is held)
    tw = 0; offb = 0;
    if have_ref && qv
        rq = qmul([q0(1); -q0(2); -q0(3); -q0(4)], q);
        tw = wrd(S.bz_sign * 2 * atan2(rq(4), rq(1)) * 180 / pi);    % [deg] wrapped (q and -q give the same value)
        nt = sqrt(rq(1) * rq(1) + rq(4) * rq(4));
        if nt > 1e-12
            sw = qmul(rq, [rq(1); 0; 0; -rq(4)] / nt);
            offb = 2 * acos(min(1, abs(sw(1)))) * 180 / pi;
        end
    end
    dsel = tw;                                           % body_z
    if ~valid
        have_ref = false; th_init_ok = false;
    elseif ~have_ref
        have_ref = true; acc = 0; npend = 0; U = 0; r = 0; s_last = st;
        q0 = q; tw_last = 0; bz_acc = 0; psi_ref = psi;
        abs_arm_h = am; xs_arm_h = xm; abs_std_h = asd; abs_ok_h = a_ok;
        th0 = am;                                       % absolute ZK heading (M3), mean of the last abs_n samples before ARM
        th_init_ok = true;
    elseif st ~= s_last && st > 0
        zk_new = true;
        dt = max(S.dt_min_zk, st - s_last); s_last = st;
        old = acc;
        stp = wrd(dsel - acc);
        if abs(stp) <= S.jump_deg
            acc = dsel; npend = 0;
        elseif npend > 0 && abs(wrd(dsel - pend)) <= S.jump_deg
            npend = npend + 1; pend = dsel;
            if npend > S.jump_confirm                  % the next jump_confirm samples confirm the step
                acc = dsel; npend = 0;
            else
                nrej = nrej + 1;
            end
        else
            npend = 1; pend = dsel; nrej = nrej + 1;   % new step candidate: held
        end
        U = U + wrd(acc - old) * pi / 180;              % unwrapped th_zk change
        a = dt / (S.tau_rate_zk + dt);
        r = r + a * ((wrd(acc - old) * pi / 180) / dt - r);
        % logged, unfiltered: body-z (unwrapped) and world-axis headings
        bz_acc = bz_acc + wrd(tw - tw_last); tw_last = tw;
        th_bz_h = th0 + bz_acc * pi / 180;
        th_wd_h = wr(th0 + d * pi / 180);
        off_h = offb;
    end
    zk_hdg_ok = double(have_ref && th_init_ok);
    th_zk = 0; rate_zk = 0;
    if zk_hdg_ok > 0.5
        th_zk = wr(th0 + acc * pi / 180);
        rate_zk = r;
    end

    %% initial heading before ARM: never Xsens
    th_init_live = am;

    %% Controller heading: ZK only (before ARM the theta_init candidate); no Xsens signal is used
    if zk_hdg_ok > 0.5
        yaw = th_zk; rate_ctrl = rate_zk; rate_new = double(zk_new); hdg_act = 1;
    else
        yaw = th_init_live; rate_ctrl = 0; rate_new = 0; hdg_act = 1;
    end
    other = wr(th0 + (psi - psi_ref));                  % Xsens psi0 heading aligned at ARM (reference only)
    w_meas = rate_ctrl;

    %% Body velocity along the selected heading (transform_state formula)
    u =  p1_dot * cos(yaw) + p2_dot * sin(yaw);
    v = -p1_dot * sin(yaw) + p2_dot * cos(yaw);

    %% Comparison with Xsens (both headings valid): warning only
    hdg_diff = 0; hdg_warn = 0;
    if zk_hdg_ok > 0.5
        hdg_diff = wrd((yaw - other) * 180 / pi);
        hdg_warn = double(abs(hdg_diff) > S.cmp_deg);
    end
    hdg_fault = 0;
    zk_hdg_rej = nrej;

    %% New logged outputs
    if have_ref
        th_zk_bz = th_bz_h; th_zk_wd = th_wd_h; zk_off_bz = off_h;
        th_abs_arm = abs_arm_h; abs_std = abs_std_h; abs_ok = abs_ok_h; xs_grav_arm = xs_arm_h;
        xs_delta = wrd((psi - psi_ref) * 180 / pi);
        th_init = th0;
    else
        th_zk_bz = 0; th_zk_wd = 0; zk_off_bz = 0;
        th_abs_arm = am; abs_std = asd; abs_ok = a_ok; xs_grav_arm = xm;  % live window before ARM
        xs_delta = 0;
        th_init = th_init_live;
    end
    abs_minus_xs = wrd((th_abs_arm - xs_grav_arm) * 180 / pi);
    zk_off_warn = double(zk_off_bz > S.off_warn_deg);
end

function a = wr(a)
    a = atan2(sin(a), cos(a));
end

function d = wrd(d)
    d = mod(d + 180, 360) - 180;
end

function c = qmul(p, q)
    c = [p(1)*q(1) - p(2)*q(2) - p(3)*q(3) - p(4)*q(4);
         p(1)*q(2) + p(2)*q(1) + p(3)*q(4) - p(4)*q(3);
         p(1)*q(3) - p(2)*q(4) + p(3)*q(1) + p(4)*q(2);
         p(1)*q(4) + p(2)*q(3) - p(3)*q(2) + p(4)*q(1)];
end
