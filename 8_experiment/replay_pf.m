function Q = replay_pf(src, over)
%REPLAY_PF  Re-runs the ZeroKey position estimator offline from a run log (filter tuning, run verification)
%   Q = replay_pf(runDir)              run folder with run.csv (logs/<stamp>/)
%   Q = replay_pf(T)                   table or struct with the run.csv columns (e.g. sim_runlog output)
%   Q = replay_pf(src, over)           over = struct of estimator parameters to change, e.g.
%                                      struct('tau', 2, 'gate', 0.10)
%   Inputs are the logged estimator inputs, column for column:
%     z      = [p1_raw p2_raw]   gated ZK position in the controller plane [m]
%     v      = [pf_v1 pf_v2]     ZK velocity used by the prediction [m/s]
%     psi    = psi               controller heading [rad]
%     stamp  = zk_stamp          ZK header stamp [s]
%     hold   = pf_hold           1 = prediction held (|v_cmd| < 0.01 m/s)
%   With the default parameters the replay equals the logged p1_hat / p2_hat (Q.max_diff, should be about 0).
%   Q.t, Q.p_hat [N x 2], Q.logged [N x 2], Q.max_diff [m], Q.P (parameters used)
if ischar(src) || isstring(src)
    T = readtable(fullfile(src, 'run.csv'));
    cfg = jsondecode(fileread(fullfile(src, 'config.json')));
    pf = cfg.prm.pf;
else
    T = src;
    pf = evalin('base', 'prm.pf');
end
if istable(T), g = @(n) T.(n); else, g = @(n) T.(n)(:); end
P = struct('Ts', 0.01, 'Ts_zk', 0.05, 'tau', pf.tau, 'gate', pf.gate, 't_reject_max', pf.t_reject_max, ...
           'reset_dist', pf.reset_dist, 't_v_stale', pf.t_v_stale, 't_fb_max', 2.0, 'k_reconverge', 8, 'hold', false);
if nargin > 1
    for f = fieldnames(over)', P.(f{1}) = over.(f{1}); end
end
z = [g('p1_raw') g('p2_raw')];  v = [g('pf_v1') g('pf_v2')];
psi = g('psi');  st = g('zk_stamp');  hd = g('pf_hold');
N = size(z, 1);  p = zeros(N, 2);  s = zk_filter_init();
for k = 1:N
    P.hold = hd(k) > 0.5;
    [s, q] = zk_filter_step(s, z(k,:).', v(k,:).', psi(k), st(k), P);
    p(k,:) = q.p_hat.';
end
if istable(T), hasT = ismember('time', T.Properties.VariableNames); else, hasT = isfield(T, 'time'); end
if hasT, Q.t = g('time'); else, Q.t = g('t'); end
Q.p_hat = p;  Q.logged = [g('p1_hat') g('p2_hat')];
Q.max_diff = max(abs(p - Q.logged), [], 'all');  Q.P = P;
fprintf('[replay_pf] %d steps, tau %.2f s, gate %.3f m, max |replay - logged| = %.2e m\n', N, P.tau, P.gate, Q.max_diff);
end
