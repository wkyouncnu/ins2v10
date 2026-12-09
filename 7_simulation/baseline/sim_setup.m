%SIM_SETUP  sim_setup — parameters of the closed-loop simulation: v9 controller + AVT-3C plant (5_XY stage)
%
%     Runs the original setup_run.m unchanged -> controller parameters prm (algorithm values untouched)
%     Plant, sensor and stage parameters (changed only in this file)
%
%  Frames
%    p1 = y,  p2 = -x,  psi_h = psi - pi/2

here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(fileparts(root), '8_experiment'));   % renamed helpers called by the charts (zk_filter_step, xy_pen_step, pacing_clock)
addpath(fullfile(root, 'ins2v9_original'));   % on top: the original setup_run and params_internal win
addpath(fullfile(root, 'tools'));          % add_subsys, paint_roles, check_* …
addpath(here);

%% v9 controller parameters (unchanged)
cfg = setup_run();                          % validated configuration
prm = cfg.model;  prm_cfg = cfg;  arm_cmd = prm.arm_cmd;
if ~exist('prm_override', 'var'), prm_override = struct(); end
%  Overrides for comparison runs only. Original defaults are not changed
fn = fieldnames(prm_override);
for kk = 1:numel(fn)
    prm = setfield_path(prm, fn{kk}, prm_override.(fn{kk}));
end

%% Time
Ts_ctrl = 0.01;          % v9 block period
Ts_plant = 0.0005;       % plant fixed step (as in 5_XY)
if ~exist('T_end', 'var'), T_end = 45; end

%% Path and start pose
WP_h  = prm.wp_pad(1:prm.n_wp, :);
%  experiment: centre start (p1, p2) = (0.209, 1.25) m, psi_h = -87.7 deg
if ~exist('start_h', 'var'), start_h = [0.209; 1.25; deg2rad(-87.7)]; end   % [p1; p2; psi_h]
q0c = [-start_h(2); start_h(1); start_h(3) + pi/2];   % centre pose (wall frame)

%     Geometry (PPT 2026-12-04, MC centre origin, [forward; left] m)
r_tag    = prm.tag_offset(:);
r_pen0_c = prm.xy.r_pen0(:);             % pen the controller assumes
if ~exist('pen_err', 'var'), pen_err = [0; 0]; end   % true minus assumed
r_pen_true = r_pen0_c + pen_err;            % true pen at stage centre
stage_c      = prm.xy.c(1);              % 25.4 mm
stage_travel = 2*stage_c;                   % 50.8 mm (X-LSM050)

%     Robot plant — same equations as 5_XY XY_setup, ESC matched to the original robot   [measurement needed]
m_r    = 12.0;   l_trk = 0.30;
b_trk  = 0.2886;                            % v9 k_w = b/2 = 0.1443
L_r    = sqrt((l_trk^2 + b_trk^2)/12);
mu_l   = 0.05;   mu_t = 0.5;   N_mag = 400;   g_acc = 9.81;   alpha_s = 0;
%  yaw static friction coefficient (moment needed to start an in-place turn) [measurement needed]
if ~exist('mu_ts', 'var'), mu_ts = 0.52; end
dyn_p  = [m_r; l_trk; b_trk; mu_l; mu_t; N_mag; g_acc; mu_ts];
B_eff  = b_trk;
%  ESC: track speed = k_esc * (|PWM-1500| - deadband), deadbands are the original measured values
esc_db = [prm.pwm.DB_L_FWD; prm.pwm.DB_L_REV; prm.pwm.DB_R_FWD; prm.pwm.DB_R_REV];
if ~exist('esc_db_err', 'var'), esc_db_err = 0; end   % true minus compensated
esc_db = esc_db + esc_db_err;
k_esc  = 0.78 * 0.5 / (prm.pwm.P - max(esc_db - esc_db_err));
tau_trk = 0.15;
trk_A = -eye(2)/tau_trk;  trk_B = eye(2)/tau_trk;  trk_C = eye(2);  trk_D = zeros(2);
Kp_v = 1500;  Ki_v = 15000;  Kp_w = 1500;  Ki_w = 15000;
Kt_aw = 150;                                 % tracking anti-windup gain
%  In-place turning resistance Mr = 15 N m -> about 52 N per track is needed to start turning.
%  F_stall 100 N: a 205 us pulse -> 43 N does not turn; escalated to 250 us -> 56 N turns (experiment: pulses barely turn, then one jump)
if ~exist('F_stall', 'var'), F_stall = 100; end
F_hold = 150;                                % neutral brake + gearbox
F_motor = [F_stall; F_hold; prm.pwm.P - max(esc_db - esc_db_err)];
%  wall disturbances
if ~exist('slip_k', 'var'), slip_k = 0.04; end   % creep toward gravity
wob_amp = deg2rad(0.5);  wob_f = 0.35;
dist_p  = [slip_k; wob_amp; wob_f];

%% Stage
stage_vmax = 104;  stage_acc = 500;  stage_delay = 0.01;  stage_cmd_Ts = 0.04;  stage_Ts = 0.05;
m_sx = 0.063 + 0.39 + 0.10;  m_sy = 0.063 + 0.10;  c_s = 2.0;
wn_s = 2*pi*20;  ze_s = 0.8;
Kp_s = [m_sx; m_sy]*wn_s^2;  Kd_s = 2*ze_s*[m_sx; m_sy]*wn_s;  Ki_s = Kp_s*wn_s/5;
stg_p = [m_sx; m_sy; c_s; Kp_s; Kd_s; Ki_s; g_acc];
stage_Fv_v = [0  2  7  13  20  32  45  60  80  104];
stage_Fv_F = [32 32 29 26.5 25 22  20 17.5 14  9];
x_s0 = [stage_c*1e-3; stage_c*1e-3; 0; 0; 0; 0];
x_t0 = [stage_c; stage_c; 0; 0];

%% Sensors
%  ZeroKey INSMODE 2: 20 Hz, 50 ms delay. Position error is a sawtooth (slow drift between ultrasonic fixes, snap back every 1-2 s)
zk_Ts    = 0.05;   zk_delay = 0.05;   zk_wall = 0.10;
if ~exist('zk_noise', 'var'), zk_noise = 1; end
zk_fix_T   = [1.0 2.0];      % ultrasonic fix interval range
zk_drift   = 0.006;          % drift speed 1 sigma
zk_sigma   = 0.0010;         % noise at a fix
zk_vsigma  = 0.003;          % velocity noise
zk_hsigma  = deg2rad(0.05);   % ZK attitude (heading) noise
if ~exist('zk_vbias', 'var'), zk_vbias = [0; 0]; end
zk_prm = [zk_Ts; zk_delay; zk_wall; zk_noise; zk_fix_T(:); zk_drift; zk_sigma; zk_vsigma; zk_hsigma; zk_vbias(:)];
abs_c  = deg2rad(prm.src.abs_c_deg);    % constant used by heading_src
imu_prm = [deg2rad(0.05); 0.02];           % gyro, accel noise (reference only)

%% Evaluation
lineAB = [WP_h(1,:)'; WP_h(2,:)'];          % WP1 -> WP2 [p1; p2; p1; p2]

fprintf('sim_setup: WP1 (p1,p2) = (%.3f, %.3f), WP2 = (%.3f, %.3f), start (%.3f, %.3f, %.1f deg), slip_k %.3f, zk_noise %d\n', ...
    WP_h(1,1), WP_h(1,2), WP_h(2,1), WP_h(2,2), start_h(1), start_h(2), rad2deg(start_h(3)), slip_k, zk_noise);

function s = setfield_path(s, path, v)
%  sets a struct field by a dotted path
    p = strsplit(path, '__');
    s = setfield(s, p{:}, v);
end
