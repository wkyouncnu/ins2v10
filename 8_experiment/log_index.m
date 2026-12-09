function I = log_index(runDir)
%LOG_INDEX  Writes index.md for one run folder: what was logged, where each signal is, and whether data were lost
%   I = log_index('logs\20261210_101500')
%   Reads run.csv (+ config.json) and, if present, from_bag\raw_*.csv (made by bag2run). Writes runDir\index.md.
%   Sections
%     1  run      : rows, time span, controller step, config summary
%     2  groups   : run.csv column ranges per group (raw ZeroKey, raw Xsens IMU, gate, estimator, ...)
%     3  samples  : new ZK samples (zk_stamp changes), rate, largest gap, seq jumps (lost messages)
%     4  raw      : per raw topic: messages, mean rate, largest gap (only with a bag)
%     5  replay   : position estimator replay (replay_pf) against the logged estimate
T = readtable(fullfile(runDir, 'run.csv'));
names = T.Properties.VariableNames;  t = T.time;  N = height(T);
cfg = struct();
if isfile(fullfile(runDir, 'config.json')), cfg = jsondecode(fileread(fullfile(runDir, 'config.json'))); end

%  column groups (first matching rule wins)
rules = {'raw ZeroKey (position, velocity, quaternion)', '^zk_(x|y|z|vx|vy|vz|qw|qx|qy|qz)$'
         'raw Xsens IMU (quaternion, accelerometer, gyroscope)', '^imu_'
         'ZK gate and sample bookkeeping', '^(zg_|zk_acc|zk_gstate|zk_fault|zk_rej|zk_reacq|zk_new|zk_gate|zk_stamp|zk_seq|zk_ins|zk_side)'
         'position estimator', '^(p1|p2|p1_dot|p2_dot|n_off|pf_|ct_|vdp_|hold2_)'
         'heading estimator', '^(psi|u_body|v_body|theta_|rate_|zk_(dpsi|dtheta|ddiff|offaxis|att|axis|hdg|mode|ori|off|heading)|abs_|xs_|hdg_|gz_|psi_dot|w_meas)'
         'mission and waypoints', '^(mode_|wp|total_wps|dist_|s_rem|d_sw)'
         'guidance (line, turn target)', '^(traj_|th_err|cross_track|psi_d|turn_dist)'
         'yaw-rate, point turn, speed loop', '^(v_cmd|v_act|w_cmd|w_act|vr_ff|tc_|pid3|turn_hold_v|sig_ei|est_v|u_centre|stuck|centre_fb|ttf_|turn_timer|turn_timeout$)'
         'actuators (PWM)', '^pwm_'
         'guards and safety', '^(ig_|vel_ok|armed|pace_)'
         'XY pen stage', '^(s_star|s_cmd|xy_|stage_)'
         'version and switch ids', '(_id|_ver|_s|_us|_deg|_id_v6)$'};
grp = repmat({'other'}, 1, numel(names));
for j = 2:numel(names)
    for k = 1:size(rules, 1)
        if ~isempty(regexp(names{j}, rules{k,2}, 'once')), grp{j} = rules{k,1}; break, end
    end
end

L = {};
L{end+1} = sprintf('# Run index: %s\n', runDir);
L{end+1} = '## 1. Run';
L{end+1} = sprintf('- rows %d, time %.2f to %.2f s, step %.3f s, channels %d', N, t(1), t(end), median(diff(t)), numel(names) - 1);
if isfield(cfg, 'saved_at'), L{end+1} = sprintf('- saved %s', cfg.saved_at); end
L{end+1} = '';
L{end+1} = '## 2. Column groups (run.csv, column 1 = time)';
L{end+1} = '| group | columns | count | names |';  L{end+1} = '|---|---|---|---|';
G = unique([rules(:,1); {'other'}], 'stable');
for k = 1:numel(G)
    j = find(strcmp(grp, G{k}));
    if isempty(j), continue, end
    nm = strjoin(names(j(1:min(end, 12))), ', ');  if numel(j) > 12, nm = [nm ', ...']; end
    L{end+1} = sprintf('| %s | %s | %d | %s |', G{k}, ranges(j), numel(j), nm);
end
L{end+1} = '';

%  ZK samples from the logged stamp and sequence
L{end+1} = '## 3. ZeroKey samples (from run.csv)';
I.zk = struct('n', NaN, 'rate', NaN, 'max_gap', NaN, 'seq_jumps', NaN);
if ismember('zk_stamp', names)
    st = T.zk_stamp;  k = find(diff(st) ~= 0) + 1;  k = k(st(k) > 0);
    I.zk.n = numel(k);  I.zk.rate = numel(k) / max(eps, t(end) - t(1));
    if numel(k) > 1, I.zk.max_gap = max(diff(t(k))); end
    if ismember('zk_seq', names)
        sq = T.zk_seq(k);  d = diff(sq);  I.zk.seq_jumps = sum(d > 1);  I.zk.seq_lost = sum(d(d > 1) - 1);
    end
    L{end+1} = sprintf('- new samples %d, mean rate %.1f Hz, largest gap %.3f s', I.zk.n, I.zk.rate, I.zk.max_gap);
    if isfield(I.zk, 'seq_lost'), L{end+1} = sprintf('- sequence jumps %d (messages lost %d)', I.zk.seq_jumps, I.zk.seq_lost); end
end
L{end+1} = '';

%  raw topics (bag2run output)
L{end+1} = '## 4. Raw topics (from_bag\raw_*.csv, receive time)';
R = dir(fullfile(runDir, 'from_bag', 'raw_*.csv'));
if isempty(R)
    L{end+1} = '- none (run bag2run(''<run>\bag'') first, or U.log_bag was 0)';
else
    L{end+1} = '| topic | messages | mean rate [Hz] | largest gap [s] |';  L{end+1} = '|---|---|---|---|';
    for k = 1:numel(R)
        M = readmatrix(fullfile(R(k).folder, R(k).name));  tt = M(:, 1);
        L{end+1} = sprintf('| %s | %d | %.1f | %.3f |', strrep(R(k).name(5:end-4), '_', '/'), numel(tt), ...
                        (numel(tt) - 1) / max(eps, tt(end) - tt(1)), max([0; diff(tt)]));
    end
end
L{end+1} = '';

%  estimator replay
L{end+1} = '## 5. Position estimator replay';
try
    if isfield(cfg, 'prm'), Q = replay_pf(runDir); else, Q = replay_pf(T); end
    I.replay_max_diff = Q.max_diff;
    L{end+1} = sprintf('- replay_pf: max |replay - logged| = %.2e m (0 = the log holds every estimator input)', Q.max_diff);
catch ME
    L{end+1} = sprintf('- replay_pf failed: %s', ME.message);
end

fid = fopen(fullfile(runDir, 'index.md'), 'w', 'n', 'UTF-8');  fprintf(fid, '%s\n', L{:});  fclose(fid);
I.groups = grp;  I.file = fullfile(runDir, 'index.md');
fprintf('[log_index] %s\n', I.file);
end

function s = ranges(j)
%  [3 4 5 9 10] -> '3-5, 9-10'
b = [1; find(diff(j(:)) > 1) + 1];  e = [b(2:end) - 1; numel(j)];
c = arrayfun(@(a, z) ternary(a == z, sprintf('%d', j(a)), sprintf('%d-%d', j(a), j(z))), b, e, 'uni', 0);
s = strjoin(c, ', ');
end

function v = ternary(c, a, b)
if c, v = a; else, v = b; end
end
