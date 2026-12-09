function [p_hat, innov_norm, reject, v_stale] = PF_filter(z, v_zk, psi, stamp_sec, stamp_nsec, tau, gate, t_reject_max, reset_dist, pf_hold, prm)
% ZeroKey position estimator: all logic is in zk_filter_step.m (INS2v3/v4/v5/v6 copy of zk_pos_filter_step.m).
% INS2v3: pf_hold = 1 -> no prediction step (correction only), see pf_vel_src (pf_pred_hold). pf_hold = 0 = INS2v2.
    P = struct('Ts', 0.01, 'Ts_zk', 0.05, 'tau', double(tau), 'gate', double(gate), ...
               't_reject_max', double(t_reject_max), 'reset_dist', double(reset_dist), ...
               't_v_stale', prm.pf.t_v_stale, 't_fb_max', 2.0, 'k_reconverge', 8, 'hold', double(pf_hold(1)) > 0.5);
    persistent s
    if isempty(s)
        s = zk_filter_init();
    end
    stamp = double(stamp_sec) + 1e-9 * double(stamp_nsec);
    [s, q] = zk_filter_step(s, double(z(:)), double(v_zk(:)), double(psi), stamp, P);
    p_hat      = q.p_hat;
    innov_norm = q.innov_norm;
    reject     = q.reject;
    v_stale    = q.v_stale;
end
