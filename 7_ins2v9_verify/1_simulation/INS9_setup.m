%% INS9_setup — INS2v9 제어기 + AVT-3C 운동모델(5_XY스테이지) 폐루프 시뮬레이션 파라미터
%  INS9_setup — parameters of the closed-loop simulation: INS2v9 controller + AVT-3C plant (5_XY stage)
%
%  1) 원본 setup_run.m 을 그대로 실행한다 -> 제어기 파라미터 ins2v2 (알고리즘 수치는 손대지 않는다)
%     Runs the original setup_run.m unchanged -> controller parameters ins2v2 (algorithm values untouched)
%  2) 운동모델·센서·스테이지 파라미터 (이 파일에서만 바꾼다)
%     Plant, sensor and stage parameters (changed only in this file)
%
%  좌표 / Frames
%    운동모델 = 벽면 (x 오른쪽 +, y 위 +, psi 는 +x 에서 반시계)               plant = wall frame
%    INS2v9 제어기 = (p1 위 +, p2 왼쪽 +, psi_h 는 p1 에서 p2 쪽)                INS2v9 controller frame
%    p1 = y,  p2 = -x,  psi_h = psi - pi/2
%    ZeroKey 월드 = [x_zk 왼쪽 +; y_zk 벽 바깥 +; z_zk 위 +] = [p2; 벽 거리; p1]  ZeroKey world

here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'ins2v9_original'));   % setup_run, params_internal, pacing_clock_v6 …
addpath(fullfile(root, '_tools'));          % add_subsys, paint_roles, check_* …
addpath(here);

%% 1. INS2v9 제어기 파라미터 (원본 그대로) / INS2v9 controller parameters (unchanged)
cfg = setup_run();                          % 검증된 설정 구조체 / validated configuration
ins2v2 = cfg.model;  ins2v2_cfg = cfg;  arm_cmd = ins2v2.arm_cmd;
if ~exist('ins_override', 'var'), ins_override = struct(); end
%  비교 실험용 덮어쓰기 (예: ins_override.ilos__CRAB_FF = 0, '__' = 하위 필드). 원본 파일은 바꾸지 않는다
%  Overrides for comparison runs only. Original defaults are not changed
fn = fieldnames(ins_override);
for kk = 1:numel(fn)
    ins2v2 = setfield_path(ins2v2, fn{kk}, ins_override.(fn{kk}));
end

%% 2. 시간 / Time
Ts_ctrl = 0.01;          % INS2v9 블록 주기 [s] (모든 MATLAB Function 이 Ts = 0.01 을 가정) / INS2v9 block period
Ts_plant = 0.0005;       % 운동모델 고정 스텝 (5_XY 와 같음, tanh(w/0.01) 회전 마찰 때문) / plant fixed step (as in 5_XY)
if ~exist('T_end', 'var'), T_end = 45; end

%% 3. 경로와 출발 자세 / Path and start pose
WP_h  = ins2v2.wp_pad(1:ins2v2.n_wp, :);    % [p1 p2] = [z x] (setup_run 의 WP)
%  실험 (2026-12-07, 충남대-Robot.PDF): 중심 출발 (p1, p2) = (0.209, 1.25) m, psi_h = -87.7 deg
%  experiment: centre start (p1, p2) = (0.209, 1.25) m, psi_h = -87.7 deg
if ~exist('start_h', 'var'), start_h = [0.209; 1.25; deg2rad(-87.7)]; end   % [p1; p2; psi_h]
q0c = [-start_h(2); start_h(1); start_h(3) + pi/2];   % 중심 자세 (벽면) / centre pose (wall frame)

%% 4. 기하 (좌표측정_2026-12-04.pptx, MC 중심 원점, [전진; 왼쪽] m)
%     Geometry (PPT 2026-12-04, MC centre origin, [forward; left] m)
r_tag    = ins2v2.tag_offset(:);            % ZeroKey 태그 (164.25, -1.29) mm
r_pen0_c = ins2v2.xy.r_pen0(:);             % 제어기가 믿는 펜 (스테이지 중앙일 때) / pen the controller assumes
if ~exist('pen_err', 'var'), pen_err = [0; 0]; end   % 실제 펜 - 제어기 값 [m] (민감도 실험) / true minus assumed
r_pen_true = r_pen0_c + pen_err;            % 실제 펜 (스테이지 중앙) / true pen at stage centre
stage_c      = ins2v2.xy.c(1);              % 25.4 mm
stage_travel = 2*stage_c;                   % 50.8 mm (X-LSM050)

%% 5. 로봇 운동모델 — 5_XY스테이지 XY_setup 과 같은 식, 실험 로봇 ESC 에 맞춤   [실측 필요]
%     Robot plant — same equations as 5_XY XY_setup, ESC matched to the original robot   [measurement needed]
m_r    = 12.0;   l_trk = 0.30;
b_trk  = 0.2886;                            % INS2v9 k_w = b/2 = 0.1443
L_r    = sqrt((l_trk^2 + b_trk^2)/12);
mu_l   = 0.05;   mu_t = 0.5;   N_mag = 400;   g_acc = 9.81;   alpha_s = 0;
%  요 정지마찰 계수 (제자리 회전 시작에 필요한 모멘트) [실측 필요]. 0.52 -> Ms 15.6 N m:
%  205 us 펄스 12.4 N m 로는 못 돌고, 펄스를 250 us 까지 올리면 16.2 N m 로 돈다 (F_stall 100)
%  yaw static friction coefficient (moment needed to start an in-place turn) [measurement needed]
if ~exist('mu_ts', 'var'), mu_ts = 0.52; end
dyn_p  = [m_r; l_trk; b_trk; mu_l; mu_t; N_mag; g_acc; mu_ts];
B_eff  = b_trk;
%  ESC: 궤도 속도 = k_esc * (|PWM-1500| - 데드밴드), 데드밴드는 실험 측정값 (L fwd, L rev, R fwd, R rev)
%  ESC: track speed = k_esc * (|PWM-1500| - deadband), deadbands are the original measured values
esc_db = [ins2v2.pwm.DB_L_FWD; ins2v2.pwm.DB_L_REV; ins2v2.pwm.DB_R_FWD; ins2v2.pwm.DB_R_REV];
if ~exist('esc_db_err', 'var'), esc_db_err = 0; end   % 실제 데드밴드 - 보상값 [us] / true minus compensated
esc_db = esc_db + esc_db_err;
k_esc  = 0.78 * 0.5 / (ins2v2.pwm.P - max(esc_db - esc_db_err));   % speed_controller 주석: 실측 1/0.78
tau_trk = 0.15;
trk_A = -eye(2)/tau_trk;  trk_B = eye(2)/tau_trk;  trk_C = eye(2);  trk_D = zeros(2);
Kp_v = 1500;  Ki_v = 15000;  Kp_w = 1500;  Ki_w = 15000;
Kt_aw = 150;                                 % 추적 anti-windup 이득 [1/s] / tracking anti-windup gain
%  모터 추력 한계 (PWM 크기에 비례) / motor force limit proportional to the PWM beyond the deadband   [실측 필요]
%  제자리 회전 저항 Mr = mu_t N l / 4 = 15 N m -> 한 궤도 약 Mr/b = 52 N 이 있어야 돌기 시작한다.
%  F_stall 100 N: 205 us 펄스 (데드밴드 60 을 빼면 145 us) -> 43 N 로 못 돈다, 250 us 까지 올리면 56 N 로 돈다 (실험: 펄스가 거의 안 먹다가 한 번에 넘어감)
%  In-place turning resistance Mr = 15 N m -> about 52 N per track is needed to start turning.
%  F_stall 100 N: a 205 us pulse -> 43 N does not turn; escalated to 250 us -> 56 N turns (experiment: pulses barely turn, then one jump)
if ~exist('F_stall', 'var'), F_stall = 100; end
F_hold = 150;                                % 중립 브레이크 + 감속기 / neutral brake + gearbox
F_motor = [F_stall; F_hold; ins2v2.pwm.P - max(esc_db - esc_db_err)];
%  벽면 외란 / wall disturbances
if ~exist('slip_k', 'var'), slip_k = 0.04; end   % 중력 방향 크리프 (이동 속도 비례) / creep toward gravity
wob_amp = deg2rad(0.5);  wob_f = 0.35;
dist_p  = [slip_k; wob_amp; wob_f];

%% 6. 스테이지 (X-LSM050, 5_XY 스테이지 모델) / Stage
stage_vmax = 104;  stage_acc = 500;  stage_delay = 0.01;  stage_cmd_Ts = 0.04;  stage_Ts = 0.05;
m_sx = 0.063 + 0.39 + 0.10;  m_sy = 0.063 + 0.10;  c_s = 2.0;
wn_s = 2*pi*20;  ze_s = 0.8;
Kp_s = [m_sx; m_sy]*wn_s^2;  Kd_s = 2*ze_s*[m_sx; m_sy]*wn_s;  Ki_s = Kp_s*wn_s/5;
stg_p = [m_sx; m_sy; c_s; Kp_s; Kd_s; Ki_s; g_acc];
stage_Fv_v = [0  2  7  13  20  32  45  60  80  104];
stage_Fv_F = [32 32 29 26.5 25 22  20 17.5 14  9];
x_s0 = [stage_c*1e-3; stage_c*1e-3; 0; 0; 0; 0];
x_t0 = [stage_c; stage_c; 0; 0];

%% 7. 센서 / Sensors
%  ZeroKey INSMODE 2: 20 Hz, 지연 50 ms. 위치는 톱니파 오차 (초음파 고정 사이에 천천히 흐르다가 1-2 s 마다 되돌아감)
%  ZeroKey INSMODE 2: 20 Hz, 50 ms delay. Position error is a sawtooth (slow drift between ultrasonic fixes, snap back every 1-2 s)
zk_Ts    = 0.05;   zk_delay = 0.05;   zk_wall = 0.10;     % 태그-벽 거리 [m] (게이트 0 ~ 0.4 m)
if ~exist('zk_noise', 'var'), zk_noise = 1; end           % 0 = 잡음 없음, 1 = 톱니파, 2 = 백색 잡음만
zk_fix_T   = [1.0 2.0];      % 초음파 고정 간격 범위 [s] / ultrasonic fix interval range
zk_drift   = 0.006;          % 드리프트 속도 1 sigma [m/s] -> 1.5 s 에 약 9 mm / drift speed 1 sigma
zk_sigma   = 0.0010;         % 고정 순간 잡음 1 sigma [m] / noise at a fix
zk_vsigma  = 0.003;          % 속도 잡음 1 sigma [m/s] / velocity noise
zk_hsigma  = deg2rad(0.05);   % ZK 자세 (헤딩) 잡음 1 sigma / ZK attitude (heading) noise
if ~exist('zk_vbias', 'var'), zk_vbias = [0; 0]; end   % ZK 속도 바이어스 (벽면 x, y) [m/s] — PF 정상오차 = tau x 바이어스
zk_prm = [zk_Ts; zk_delay; zk_wall; zk_noise; zk_fix_T(:); zk_drift; zk_sigma; zk_vsigma; zk_hsigma; zk_vbias(:)];
abs_c  = deg2rad(ins2v2.src.abs_c_deg);    % ZK 쿼터니언 -> 헤딩 상수 (heading_src) / constant used by heading_src
imu_prm = [deg2rad(0.05); 0.02];           % Xsens (참고용) 각속도·가속도 잡음 / gyro, accel noise (reference only)

%% 8. 평가 / Evaluation
lineAB = [WP_h(1,:)'; WP_h(2,:)'];          % WP1 -> WP2 [p1; p2; p1; p2]

fprintf('INS9_setup: WP1 (p1,p2) = (%.3f, %.3f), WP2 = (%.3f, %.3f), 출발 (%.3f, %.3f, %.1f deg), slip_k %.3f, zk_noise %d\n', ...
    WP_h(1,1), WP_h(1,2), WP_h(2,1), WP_h(2,2), start_h(1), start_h(2), rad2deg(start_h(3)), slip_k, zk_noise);

function s = setfield_path(s, path, v)
%  'xy.r_pen0' 같은 점 경로로 구조체 필드를 바꾼다 / sets a struct field by a dotted path
    p = strsplit(path, '__');
    s = setfield(s, p{:}, v);
end
