function build_ins9_models(opt)
%BUILD_INS9_MODELS  INS2v9 제어기 + AVT-3C 운동모델 폐루프 모델을 만든다 (INS9_1_closed_loop.slx)
%                  Builds the closed-loop model INS2v9 controller + AVT-3C plant (INS9_1_closed_loop.slx)
%
%  원칙 / Principles
%    - 원본 모델(ins2v9_original/Tracked_UGV_ZeroKey_INS2v9_20261207.slx)의 제어기 서브시스템
%      9 개(ROS_IO, ZK_Input_PF, Guards, Mission_Chart, Line_Tracking, Turn_Control, Speed_Loop,
%      PWM_Out, XY_PenCtrl)와 Logging 을 그대로 복사해 Controller 상자 하나에 넣는다.
%      MATLAB Function·Stateflow 코드와 파라미터(ins2v2)는 한 글자도 바꾸지 않는다.
%      the original nine controller subsystems and Logging are copied unchanged into one Controller box.
%      MATLAB Function / Stateflow code and parameters (ins2v2) are not changed.
%    - 바뀌는 것은 ROS_IO 의 경계뿐: ROS 2 Subscribe -> 가상 센서 벡터(같은 32 신호, 같은 순서),
%      Publish -> 출력 포트 (motor_pwm, stage_target)
%      Only the ROS_IO boundary changes: Subscribe -> virtual sensor vector (same 32 signals, same order),
%      Publish -> output ports
%    - 운동모델·스테이지는 5_XY스테이지 build_xy_models.m 의 식 (벽면판 Zou 2018 동역학, Zaber 서보)
%      Plant and stage use the equations of 5_XY build_xy_models.m
%    - 대시보드·표시 블록(Display, Lamp, 상태 배너)은 빼고, 결과는 그림·동영상으로 본다
%      Dashboard and display blocks are removed; results are seen as figures and video
%
%  실행 / Run :  build_ins9_models  ->  INS9_run_all (시뮬레이션·그림·동영상)

%  opt (선택 / optional) : model, setup, init, outdir, patch (@(ss) 제어기 수정 / controller edit), note
%    build_ins9_models  -> INS9_1_closed_loop (원본 제어기 / original controller)
%    ../2_improved_sim/build_ins10_models 가 opt 로 개선판을 만든다 / builds the improved version through opt
here = fileparts(mfilename('fullpath'));
if nargin < 1, opt = struct(); end
dflt = struct('model','INS9_1_closed_loop', 'setup','INS9_setup', 'init','INS9_init', 'outdir',here, 'patch',[], ...
    'note', sprintf(['INS2v9 제어기 (원본 코드 그대로) + AVT-3C 운동모델 (5_XY스테이지)\n' ...
    'INS2v9 controller (original code) + AVT-3C plant (5_XY stage)\n' ...
    '윗줄: 제어기 -> 운동모델 -> 센서 -> 되먹임.  아랫줄: 평가(참값 펜 위치)·기록']));
for f = fieldnames(dflt)', if ~isfield(opt, f{1}), opt.(f{1}) = dflt.(f{1}); end, end
cd(opt.outdir);
evalin('base', opt.setup);
orig = 'Tracked_UGV_ZeroKey_INS2v9_20261207';
load_system(fullfile(fileparts(here), 'ins2v9_original', [orig '.slx']));

m = opt.model;
fresh(m);
set_param(m, 'SolverType','Fixed-step', 'Solver','ode4', 'FixedStep','Ts_plant', 'StopTime','T_end', ...
          'ReturnWorkspaceOutputs','on', 'SignalLogging','off');
set_param(m, 'InitFcn', opt.init);   % INS9_setup 가 안 돌았으면 돌린다 / runs INS9_setup if needed

%  배치 [x y 폭] / layout
Y1 = 140;
addController(m, orig, [330 Y1 560 Y1+170]);
if ~isempty(opt.patch), opt.patch([m '/Controller']); end   % 개선판 수정 / improved-version edits
addRobotPlant(m, [760 Y1 920 Y1+120]);
addStagePlant(m, [760 Y1+260 920 Y1+380]);
addSensors(m, [1120 Y1 1280 Y1+180]);
addPenTrace(m, [1120 Y1+300 1280 Y1+380]);
addLogging(m, [1380 Y1+300 1530 Y1+380], log_signals());

%  맨 위 선 / top-level lines
L = @(a,b) add_line(m, a, b, 'autorouting','smart');
h = L('Controller/1', 'RobotPlant/1');   set_param(h, 'Name', 'motor_pwm');
h = L('Controller/2', 'StagePlant/1');   set_param(h, 'Name', 'stage_target');
h = L('RobotPlant/1', 'Sensors/1');         set_param(h, 'Name', 'q_true');
L('RobotPlant/1', 'StagePlant/2');
h = L('RobotPlant/2', 'Sensors/2');         set_param(h, 'Name', 'V_true');
h = L('StagePlant/1', 'Sensors/3');         set_param(h, 'Name', 'stage_pos');
h = L('Sensors/1', 'Controller/1');      set_param(h, 'Name', 'sensors');

note(m, 'NoteTop', opt.note, 330, 40);

finish_model(m, opt.outdir);
fprintf('build_ins9_models: %s.slx 완료\n', m);
end

% =====================================================================
%  Controller — 원본을 그대로 복사 / INS2v9 original copied as is
% =====================================================================
function addController(m, orig, pos)
    ss = [m '/Controller'];
    add_block('simulink/Ports & Subsystems/Subsystem', ss, 'Position', pos);
    delete_contents(ss);
    Simulink.BlockDiagram.copyContentsToSubsystem(orig, ss);
    %  대시보드·표시 블록 제거 / remove dashboard and display blocks
    kill = [find_system(ss, 'SearchDepth',1, 'BlockType','DisplayBlock'); ...
            find_system(ss, 'SearchDepth',1, 'BlockType','LampBlock'); ...
            find_system(ss, 'SearchDepth',1, 'BlockType','MultiStateImageBlock'); ...
            find_system(ss, 'SearchDepth',1, 'Name','Dashboard')];
    for k = 1:numel(kill), del_block(kill{k}); end
    %  Dashboard 로 가던 From 블록 정리 / remove From blocks that fed only the dashboard
    fr = find_system(ss, 'SearchDepth',1, 'BlockType','From');
    for k = 1:numel(fr)
        ph = get_param(fr{k}, 'PortHandles');
        if get_param(ph.Outport, 'Line') == -1, delete_block(fr{k}); end
    end
    rewire_rosio([ss '/ROS_IO']);
    %  원본은 연속 상태가 없는 모델 -> 상속 샘플 시간이 모두 0.01 s. 운동모델(연속)과 한 모델에 두면
    %  Clock 등이 연속을 물려주므로, 상자를 원자 서브시스템 0.01 s 로 묶어 원본과 같은 주기를 지킨다
    %  The original has no continuous states (inherited rates = 0.01 s). Next to the continuous plant the box
    %  is made an atomic subsystem at 0.01 s so every block keeps the original period
    %  (원자 서브시스템은 쓰지 않는다: PWM_Out 의 20 Hz Rate Transition 때문에 다중 주기가 필요)
    %  연속 Clock -> Digital Clock (0.01 s): 샘플 순간의 값은 같다 / same value at the sample instants
    ck = find_system(ss, 'LookUnderMasks','all', 'BlockType','Clock');
    for k = 1:numel(ck)
        p = get_param(ck{k}, 'Position');  nm = ck{k};
        replace_block_keep(nm, 'simulink/Sources/Digital Clock', p);
        set_param(nm, 'SampleTime','Ts_ctrl', 'Description', '원본 Clock (연속) -> Digital Clock 0.01 s (값 같음) / original Clock');
    end
    %  Mission_Chart/stop_delay (Transport Delay, 정지 후 Stop Simulation 까지) -> 같은 시간의 이산 Delay
    %  Mission_Chart/stop_delay (Transport Delay before Stop Simulation) -> discrete Delay of the same time
    sd = [ss '/Mission_Chart/stop_delay'];
    pc = get_param(sd, 'PortConnectivity');  par = get_param(sd, 'Parent');
    s1 = [get_param(pc(1).SrcBlock,'Name') '/' num2str(pc(1).SrcPort+1)];
    d1 = [get_param(pc(2).DstBlock,'Name') '/' num2str(pc(2).DstPort+1)];
    p = get_param(sd, 'Position');  del_block(sd);
    add_block('simulink/Discrete/Delay', sd, 'Position', p, 'DelayLength','round(ins2v2.ctrl.stop_delay/Ts_ctrl)', ...
              'InitialCondition','0', 'SampleTime','Ts_ctrl');
    set_param(sd, 'Description', '원본 Transport Delay (ins2v2.ctrl.stop_delay) -> 같은 시간의 이산 Delay / original Transport Delay');
    add_line(par, s1, 'stop_delay/1', 'autorouting','smart');
    add_line(par, 'stop_delay/1', d1, 'autorouting','smart');
    %  Controller 포트 / ports
    p = get_param([ss '/ROS_IO'], 'Position');
    add_block('simulink/Sources/In1', [ss '/sensors'], 'Position', [p(1)-260 p(4)+40 p(1)-230 p(4)+54]);
    add_block('simulink/Sinks/Out1', [ss '/motor_pwm'], 'Position', [p(3)+200 p(4)+30 p(3)+230 p(4)+44]);
    add_block('simulink/Sinks/Out1', [ss '/stage_target'], 'Position', [p(3)+200 p(4)+70 p(3)+230 p(4)+84]);
    tidy_controller(ss);
    set_param(ss, 'Description', ['INS2v9 (github ThaiHoaBKDN/mc-robot-ins2v9-simulink, d57978b) 제어기. ' ...
        '서브시스템 9 개와 Logging 은 원본 그대로, ROS_IO 경계만 가상 센서·출력 포트로 바꿈']);
end

function tidy_controller(ss)
%  Controller 안 정리: 원본 9 상자를 신호 흐름 순서로 한 줄에 놓고, 버스는 이름 있는 Goto/From 으로 잇는다.
%  계산은 바뀌지 않는다 (같은 버스 SYS_BUS, 같은 요소 이름). 원본 설명 주석·ARM 스위치는 지운다 (arm_cmd = 1 고정).
%  Tidy inside Controller: the nine original boxes in one row in signal-flow order, buses joined by named Goto/From.
%  Computation is unchanged (same bus SYS_BUS, same element names). Original notes and the ARM switch are removed (arm_cmd = 1).
    order = {'ROS_IO','ZK_Input_PF','Guards','Mission_Chart','Line_Tracking','Turn_Control','Speed_Loop','PWM_Out','XY_PenCtrl'};
    a = find_system(ss, 'SearchDepth',1, 'FindAll','on', 'Type','annotation');
    for k = 1:numel(a), delete(a(k)); end
    try, del_block([ss '/ARM']); catch, end
    %  선을 모두 지우고 Goto/From 도 지운다 (SYS_BUS 입력 순서는 order 와 같다)
    %  delete all lines and Goto/From (SYS_BUS input order equals order)
    ln = find_system(ss, 'SearchDepth',1, 'FindAll','on', 'Type','line');
    for k = 1:numel(ln), try, delete_line(ln(k)); catch, end, end
    gf = [find_system(ss, 'SearchDepth',1, 'BlockType','Goto'); find_system(ss, 'SearchDepth',1, 'BlockType','From')];
    for k = 1:numel(gf), delete_block(gf{k}); end
    W = 230;  H = 110;  gap = 320;  Y = 200;
    for k = 1:numel(order)
        x = 200 + (k-1)*(W + gap);
        b = [ss '/' order{k}];
        if strcmp(order{k}, 'ROS_IO'), h = 150; else, h = H; end
        set_param(b, 'Position', [x Y x+W Y+h]);
        p1 = port_xy(ss, order{k}, 'Inport', 1);
        add_block('simulink/Signal Routing/From', [ss '/Fr_SYS_' order{k}], 'GotoTag','SYS_BUS', 'ShowName','off', ...
                  'Position', [x-130 p1(2)-11 x-40 p1(2)+11]);
        add_line(ss, ['Fr_SYS_' order{k} '/1'], [order{k} '/1']);
        q = port_xy(ss, order{k}, 'Outport', 1);
        nm = [order{k} '_bus'];
        add_block('simulink/Signal Routing/Goto', [ss '/Go_' nm], 'GotoTag', nm, 'TagVisibility','local', 'ShowName','off', ...
                  'Position', [x+W+30 q(2)-11 x+W+150 q(2)+11]);
        h = add_line(ss, [order{k} '/1'], ['Go_' nm '/1']);  set_param(h, 'Name', nm);
    end
    %  ROS_IO: 센서 입력, 출력 pwm / stage / ROS_IO: sensor input, outputs pwm / stage
    p2 = port_xy(ss, 'ROS_IO', 'Inport', 2);
    set_param([ss '/sensors'], 'Position', [60 p2(2)-7 90 p2(2)+7]);
    add_line(ss, 'sensors/1', 'ROS_IO/2');
    xe = 200 + numel(order)*(W + gap);
    for j = 2:3
        q = port_xy(ss, 'ROS_IO', 'Outport', j);
        tg = {'', 'pwm_out', 'stage_out'};  op = {'', 'motor_pwm', 'stage_target'};
        add_block('simulink/Signal Routing/Goto', [ss '/Go_' tg{j}], 'GotoTag', tg{j}, 'TagVisibility','local', 'ShowName','off', ...
                  'Position', [200+W+30 q(2)-11 200+W+150 q(2)+11]);
        add_line(ss, sprintf('ROS_IO/%d', j), ['Go_' tg{j} '/1']);
        yy = Y + 40*(j-1);
        add_block('simulink/Signal Routing/From', [ss '/Fr_' tg{j}], 'GotoTag', tg{j}, 'ShowName','off', ...
                  'Position', [xe yy-11 xe+110 yy+11]);
        set_param([ss '/' op{j}], 'Position', [xe+170 yy-7 xe+200 yy+7]);
        add_line(ss, ['Fr_' tg{j} '/1'], [op{j} '/1']);
    end
    %  SYS_BUS: 아랫줄 가운데 / bottom centre
    n = numel(order);  yb = Y + 260;  xb = 200 + 4*(W + gap);
    set_param([ss '/SYS_BUS'], 'Position', [xb yb xb+10 yb+40*n]);
    for k = 1:n
        nm = [order{k} '_bus'];
        b = port_xy(ss, 'SYS_BUS', 'Inport', k);
        add_block('simulink/Signal Routing/From', [ss '/Fr_' nm], 'GotoTag', nm, 'ShowName','off', ...
                  'Position', [xb-200 b(2)-11 xb-60 b(2)+11]);
        h = add_line(ss, ['Fr_' nm '/1'], sprintf('SYS_BUS/%d', k));  set_param(h, 'Name', nm);
    end
    q = port_xy(ss, 'SYS_BUS', 'Outport', 1);
    add_block('simulink/Signal Routing/Goto', [ss '/Go_SYS_BUS'], 'GotoTag','SYS_BUS', 'TagVisibility','local', 'ShowName','off', ...
              'Position', [xb+60 q(2)-11 xb+170 q(2)+11]);
    h = add_line(ss, 'SYS_BUS/1', 'Go_SYS_BUS/1');  set_param(h, 'Name', 'SYS_BUS');
    set_param([ss '/Logging'], 'Position', [xb+330 yb+80 xb+330+W yb+80+H]);
    p1 = port_xy(ss, 'Logging', 'Inport', 1);
    add_block('simulink/Signal Routing/From', [ss '/Fr_SYS_Logging'], 'GotoTag','SYS_BUS', 'ShowName','off', ...
              'Position', [xb+200 p1(2)-11 xb+290 p1(2)+11]);
    add_line(ss, 'Fr_SYS_Logging/1', 'Logging/1');
    a = Simulink.Annotation([ss '/NoteCtrl']);
    a.Text = sprintf(['INS2v9 제어기 (원본 서브시스템 9 개 + Logging, 코드·파라미터 그대로)\n' ...
        '윗줄: 센서 -> ROS_IO -> 위치·헤딩 추정 -> 안전 -> 미션 -> 직선 -> 회전 -> 속도 -> PWM, 펜 스테이지.  ' ...
        '모든 상자는 SYS_BUS (9 상자 출력 버스) 하나를 입력으로 받는다 (원본 구조)\n' ...
        'INS2v9 controller (nine original subsystems + Logging, code and parameters unchanged). Every box reads SYS_BUS (original design)']);
    a.Position = [200 40 1800 100];
end

function rewire_rosio(r)
%  ROS 2 Subscribe/Publish 를 지우고 같은 이름·순서의 신호를 포트로 받는다
%  Removes ROS 2 Subscribe/Publish and takes the same signals (same names and order) from ports
    bc = [r '/BC_ros'];
    pc = get_param(bc, 'PortConnectivity');
    src = cell(32, 1);
    ph = get_param(bc, 'PortHandles');  lname = cell(32, 1);
    for k = 1:32
        src{k} = get_param(pc(k).SrcBlock, 'Name');
        lname{k} = get_param(get_param(ph.Inport(k), 'Line'), 'Name');   % 버스 요소 이름 / bus element name
    end
    dead = [find_system(r, 'SearchDepth',1, 'RegExp','on', 'Name','^sub_|^sel_zk|^sel_imu$|^sel_stage_pos$|^pub_|_term$|^Term_|^xy_enable_pub$')];
    for k = 1:numel(dead), del_block(dead{k}); end
    %  센서 벡터 -> Demux -> 원래 SignalSpecification / BC_ros 입력 / sensor vector -> Demux -> original inputs
    pb = get_param(bc, 'Position');
    add_block('simulink/Sources/In1', [r '/sensors'], 'Position', [pb(1)-520 (pb(2)+pb(4))/2-7 pb(1)-490 (pb(2)+pb(4))/2+7]);
    add_block('simulink/Signal Routing/Demux', [r '/SensDemux'], 'Outputs','32', ...
              'Position', [pb(1)-420 pb(2) pb(1)-415 pb(4)]);
    add_line(r, 'sensors/1', 'SensDemux/1');
    set_param([r '/sensors'], 'Description', ['가상 센서 32 신호 (BC_ros 입력 순서): acc xyz, gyro xyz, ZK quat wxyz, ' ...
        'Xsens quat wxyz, x x_dot y y_dot z z_dot, ins, ins_state, seq, us_state, nsec, sec, zk_vel_new, imu_new, zk_att_new, stage x y, stage_new']);
    for k = 1:32
        s = src{k};
        if startsWith(s, 'SS_') || strcmp(s, 'dtc_stage_pos_new')
            add_line(r, sprintf('SensDemux/%d', k), [s '/1'], 'autorouting','smart');
        else
            h = add_line(r, sprintf('SensDemux/%d', k), sprintf('BC_ros/%d', k), 'autorouting','smart');
            set_param(h, 'Name', lname{k});
        end
    end
    %  출력: /motor_pwm 메시지 (x 왼쪽, y 오른쪽) 와 /stage/target_pos 메시지 (x, y mm)
    %  outputs: /motor_pwm message (x left, y right) and /stage/target_pos message (x, y mm)
    out_msg(r, 'BS_pwm_ros', 'pwm', 'PwmSel');
    out_msg(r, 'sel_sys_xy', 'stage', 'StageSel');
end

function out_msg(r, srcblk, name, sel)
    p = get_param([r '/' srcblk], 'Position');
    add_block('simulink/Signal Routing/Bus Selector', [r '/' sel], 'OutputSignals','x,y', ...
              'Position', [p(3)+80 p(2) p(3)+85 p(2)+50]);
    add_block('simulink/Signal Routing/Mux', [r '/' sel 'Mux'], 'Inputs','2', 'Position', [p(3)+140 p(2) p(3)+145 p(2)+50]);
    add_block('simulink/Sinks/Out1', [r '/' name], 'Position', [p(3)+200 p(2)+18 p(3)+230 p(2)+32]);
    add_line(r, [srcblk '/1'], [sel '/1'], 'autorouting','smart');
    add_line(r, [sel '/1'], [sel 'Mux/1']);  add_line(r, [sel '/2'], [sel 'Mux/2']);
    add_line(r, [sel 'Mux/1'], [name '/1']);
end

function replace_block_keep(nm, lib, p)
%  선을 지키며 블록을 바꾼다 (출력 1 개 소스 블록) / replaces a one-output source block keeping its lines
    ph = get_param(nm, 'PortHandles');
    l = get_param(ph.Outport(1), 'Line');
    dst = get_param(l, 'DstPortHandle');
    nmL = get_param(l, 'Name');
    par = get_param(nm, 'Parent');
    delete_line(l);  delete_block(nm);
    add_block(lib, nm, 'Position', p);
    ph = get_param(nm, 'PortHandles');
    for j = 1:numel(dst)
        h = add_line(par, ph.Outport(1), dst(j), 'autorouting','smart');
        if ~isempty(nmL), set_param(h, 'Name', nmL); end
    end
end

function delete_contents(ss)
    ln = find_system(ss, 'SearchDepth',1, 'FindAll','on', 'Type','line');
    for k = 1:numel(ln), delete_line(ln(k)); end
    b = find_system(ss, 'SearchDepth',1, 'Type','Block');
    for k = 2:numel(b), delete_block(b{k}); end
end

function del_block(b)
    lh = get_param(b, 'LineHandles');
    f = fieldnames(lh);
    for i = 1:numel(f)
        h = lh.(f{i});
        for j = 1:numel(h), if h(j) > 0, try, delete_line(h(j)); catch, end, end, end
    end
    delete_block(b);
end

% =====================================================================
%  운동모델 — 5_XY스테이지 addRobotPlant 와 같은 식, ESC 만 실험 로봇 값
%  Plant — same equations as 5_XY addRobotPlant, only the ESC uses the original robot values
% =====================================================================
function addRobotPlant(m, pos)
    ss = add_subsys(m, 'RobotPlant', pos, {'motor_pwm'}, {'q_true','V_true'}, gnc_colour('plant'));
    fan_inports(ss);
    fcn_box(ss, 'EscInv', {
        'function [v_trk_cmd, F_lim] = EscInv(motor_pwm, esc_db, k_esc, F_motor)'
        '% EscInv : 가상 ESC. PWM -> 궤도 속도 명령 (calc_pwm_v2 의 역) / virtual ESC (inverse of calc_pwm_v2)'
        '% 입력 / Inputs : motor_pwm [2x1, us] [왼쪽; 오른쪽] / [left; right]'
        '%                 esc_db [4x1, us] 데드밴드 [L 전진; L 후진; R 전진; R 후진] / deadbands [L fwd; L rev; R fwd; R rev]'
        '%                 k_esc [m/s per us] 기울기 (0.78 x 0.5 / 340, INS2v9 speed_controller 주석의 실측)'
        '%                 F_motor = [F_stall N; F_hold N; Pe us] 모터 추력 한계 / motor force limit'
        '% 출력 / Output : v_trk_cmd [2x1, m/s] [vL; vR];  F_lim [2x1, N] [L; R] 궤도 구동력 한계'
        '% 모터 추력 한계: ESC 출력 전압 ~ 데드밴드를 넘은 PWM. 궤도 힘 <= F_stall (|PWM| - 데드밴드)/Pe.'
        '%   중립(데드밴드 안)에서는 ESC 브레이크 + 감속기가 F_hold 까지 버틴다.'
        '%   제자리 회전은 회전 저항을 이겨야 시작되므로 작은 펄스는 거의 돌지 못한다 (실험의 회전 펄스)'
        '% Motor force limit: ESC voltage ~ PWM beyond the deadband. Track force <= F_stall (|PWM| - deadband)/Pe.'
        '%   In the deadband the ESC brake + gearbox hold up to F_hold.'
        '%   An in-place turn starts only when the turning resistance is overcome, so small pulses barely turn'
        '% 원리: 오른쪽 반전 해제 -> 방향별 데드밴드 -> us 를 속도로 / undo right inversion, deadband per direction, scale'
        'pL =  (motor_pwm(1) - 1500);'
        'pR = -(motor_pwm(2) - 1500);'
        'if pL >= 0, dL = esc_db(1); else, dL = esc_db(2); end'
        'if pR >= 0, dR = esc_db(3); else, dR = esc_db(4); end'
        'uL = max(0, abs(pL) - dL);  uR = max(0, abs(pR) - dR);'
        'v_trk_cmd = k_esc * [sign(pL) * uL; sign(pR) * uR];'
        'F_lim = [flim(uL, F_motor); flim(uR, F_motor)];'
        'end'
        ''
        'function F = flim(u, Fm)'
        'if u > 0, F = Fm(1) * min(1, u / Fm(3)); else, F = Fm(2); end'
        'end'}, ...
        {'from:i_motor_pwm','const:esc_db','const:k_esc','const:F_motor'}, {'tag:v_trk_cmd','tag:F_lim'}, 520, 60);
    blk_box(ss, 'simulink/Continuous/State-Space', 'TrackLag', ...
        {'A','trk_A','B','trk_B','C','trk_C','D','trk_D','X0','[0;0]'}, {'from:v_trk_cmd'}, {'tag:v_trk'}, 520, 320, 120, 60);
    fcn_box(ss, 'SpeedErr', {
        'function [e_v, e_Lw] = SpeedErr(v_trk, v_trk_cmd, V_act, B_eff, L_r)'
        '% SpeedErr : 궤도 속도 명령 -> 차체 속도 오차 (6WP: 둘째 성분 L*omega) / body speed error'
        '% 데드밴드 안(중립)의 궤도는 ESC 브레이크: 램프를 거치지 않고 목표 0 / a track in the deadband is braked: target 0 at once'
        'v_trk = v_trk .* (v_trk_cmd ~= 0);'
        'v_c = 0.5 * (v_trk(1) + v_trk(2));'
        'w_c = (v_trk(2) - v_trk(1)) / B_eff;'
        'e_v  = v_c - V_act(1);'
        'e_Lw = L_r * (w_c - V_act(2));'}, ...
        {'from:v_trk','from:v_trk_cmd','from:V_act','const:B_eff','const:L_r'}, {'tag:e_v','tag:e_Lw'}, 1150, 60);
    %  추적 anti-windup: 적분기가 실제로 걸린 힘(추력 한계 뒤)을 따라간다. 없으면 펄스 동안 쌓인 적분이
    %  펄스 뒤 중립에서도 회전을 계속 민다 (실제 모터에는 없는 현상)
    %  Tracking anti-windup: the integrator follows the force actually applied (after the force limit). Without it
    %  the integral built up during a pulse keeps turning the robot after the pulse (not seen on a real motor)
    blk_box(ss, 'simulink/Continuous/PID Controller', 'PID_v', {'P','Kp_v','I','Ki_v','D','0','TrackingMode','on','Kt','Kt_aw'}, ...
        {'from:e_v','from:tau_X_act'}, {'tag:tau_X'}, 1150, 360, 110, 60);
    blk_box(ss, 'simulink/Continuous/PID Controller', 'PID_w', {'P','Kp_w','I','Ki_w','D','0','TrackingMode','on','Kt','Kt_aw'}, ...
        {'from:e_Lw','from:tau_N_act'}, {'tag:tau_N'}, 1150, 520, 110, 60);
    fcn_box(ss, 'Control_allocation', {
        'function [Fr, Fl, tau_X_act, tau_N_act] = Control_allocation(tau_X, tau_N, b_trk, L_r, F_lim)'
        '% Control_allocation : 차체 힘·모멘트 -> 좌우 궤도 구동력 (6WP_sim 과 같은 식) + 모터 추력 한계 F_lim [L; R]'
        '% Control_allocation : body force/moment -> track forces (as in 6WP_sim) + motor force limit F_lim [L; R]'
        'B_tilde = [1, 1; b_trk/(2*L_r), -b_trk/(2*L_r)];'
        'F = B_tilde \ [tau_X; tau_N];'
        'Fr = min(max(F(1), -F_lim(2)), F_lim(2));'
        'Fl = min(max(F(2), -F_lim(1)), F_lim(1));'
        'tau = B_tilde * [Fr; Fl];          % 실제로 걸린 힘 (anti-windup 추적용) / applied force (for anti-windup tracking)'
        'tau_X_act = tau(1);  tau_N_act = tau(2);'}, ...
        {'from:tau_X','from:tau_N','const:b_trk','const:L_r','from:F_lim'}, {'tag:Fr','tag:Fl','tag:tau_X_act','tag:tau_N_act'}, 1750, 60);
    fcn_box(ss, 'compute_u', {
        'function u = compute_u(V_act, alpha_s)'
        '% compute_u (6WP_sim) : 회전 중심(ICR)의 길이방향 이동량 / longitudinal shift of the ICR'
        'R_turn = abs(V_act(1) / max(0.01, abs(V_act(2))));'
        'u = -sign(V_act(2)) * R_turn * sin(alpha_s);'}, {'from:V_act','const:alpha_s'}, {'tag:u'}, 1750, 400);
    blk_box(ss, 'simulink/Continuous/Derivative', 'Derivative_u', {}, {'from:u'}, {'tag:u_dot'}, 1750, 560, 60, 40);
    fcn_box(ss, 'Dynamics', {
        'function V_dot = Dynamics(q, V_act, u, u_dot, Fr, Fl, dyn_p)'
        '% Dynamics : 궤도차량 동역학 (Zou 2018), 벽면판 — 5_XY스테이지 build_xy_models.m 과 같은 식'
        '% Dynamics : tracked-vehicle dynamics (Zou 2018), wall version — same as 5_XY build_xy_models.m'
        '%   W -> N_mag (자석 흡착력), 중력 f_g = [0; -m g; 0], 회전 저항 (l^2/4 - u^2), sign -> tanh'
        'm = dyn_p(1); l = dyn_p(2); b = dyn_p(3); mu_l = dyn_p(4); mu_t = dyn_p(5); N = dyn_p(6); g = dyn_p(7);'
        'L = sqrt((l^2 + b^2)/12);'
        'B_tau = [1, 1; b/(2*L), -b/(2*L)] * [Fr; Fl];'
        'theta = q(3);  v = V_act(1);  omega = V_act(2);'
        'M_mat = m * eye(3);'
        'Rl = mu_l * N / 2;'
        'f1_vec = [2*Rl*cos(theta); 2*Rl*sin(theta); 0] * tanh(v/0.005);'
        'Fy = 2 * tanh(omega/0.01) * mu_t * u * (N / l);'
        'Mr = tanh(omega/0.01) * mu_t * (N / l) * (l^2/4 - u^2);'
        'f2_vec = [Fy*sin(theta); -Fy*cos(theta); Mr/L];'
        'f_g = [0; -m*g; 0];'
        'S_mat = [cos(theta), (u/L)*sin(theta); sin(theta), -(u/L)*cos(theta); 0, 1];'
        'S_dot = [-omega*sin(theta), (u_dot/L)*sin(theta) + (u*omega/L)*cos(theta);'
        '          omega*cos(theta), -(u_dot/L)*cos(theta) + (u*omega/L)*sin(theta); 0, 0];'
        'M_tilde = S_mat'' * M_mat * S_mat;'
        'C_tilde = S_mat'' * M_mat * S_dot;'
        'V_dot = M_tilde \ (B_tau - C_tilde*[v; L*omega] - S_mat''*f1_vec - S_mat''*f2_vec + S_mat''*f_g);'
        'V_dot(2) = V_dot(2) / L;'
        '% 요 정지마찰 (Karnopp, 이 폴더에서 추가): 거의 멈춘 상태에서 궤도 모멘트가 정지 회전 저항'
        '%   Ms = mu_ts N l / 4 보다 작으면 회전하지 않는다 -> 작은 회전 펄스는 먹지 않는다'
        '% Yaw static friction (Karnopp, added here): near standstill the robot does not turn while the track moment'
        '%   is below the static turning resistance Ms = mu_ts N l / 4 -> small turn pulses have no effect'
        'mu_ts = dyn_p(8);'
        'Md = (b/2) * (Fr - Fl);  Ms = mu_ts * N * l / 4;'
        'if abs(omega) < 0.003 && abs(v) < 0.01 && abs(Md) < Ms      % 제자리에서만 / in place only'
        '    V_dot(2) = -omega / 0.005;'
        'end'}, ...
        {'from:q_act','from:V_act','from:u','from:u_dot','from:Fr','from:Fl','const:dyn_p'}, {'tag:V_dot'}, 2400, 60);
    blk_box(ss, 'simulink/Continuous/Integrator', 'Integ_V', {'InitialCondition','[0;0]'}, {'from:V_dot'}, {'both:V_act:V_true'}, 2400, 520, 50, 40);
    fcn_box(ss, 'Kinematics', {
        'function q_dot = Kinematics(V_act, q, u, t, dist_p)'
        '% Kinematics : 차체 속도 -> 중심 자세 변화율 + 벽면 외란 (크리프 slip_k, 궤도 요철 흔들림)'
        '% Kinematics : body speed -> centre pose rate + wall disturbance (creep slip_k, track wobble)'
        'theta = q(3);  v = V_act(1);  omega = V_act(2);'
        'slip_k = dist_p(1);  A = dist_p(2);  f = dist_p(3);'
        'wob = A*2*pi*f*cos(2*pi*f*t) + 0.5*A*2*pi*(2.3*f)*cos(2*pi*(2.3*f)*t + 1.0);'
        'q_dot = [v*cos(theta) + u*omega*sin(theta);'
        '         v*sin(theta) - u*omega*cos(theta) - slip_k*abs(v);'
        '         omega + wob*(abs(v) > 0.01)];'}, ...
        {'from:V_act','from:q_act','from:u','clock','const:dist_p'}, {'tag:q_dot'}, 3050, 60);
    blk_box(ss, 'simulink/Continuous/Integrator', 'Integ_q', {'InitialCondition','q0c'}, {'from:q_dot'}, {'tag:q_act'}, 3050, 420, 50, 40);
    fcn_box(ss, 'TagPoint', {
        'function q_tag = TagPoint(q_c, r_tag)'
        '% TagPoint : 중심 자세 -> ZeroKey 태그 자세 (= q_true) / centre pose -> tag pose'
        'R = [cos(q_c(3)) -sin(q_c(3)); sin(q_c(3)) cos(q_c(3))];'
        'q_tag = [q_c(1:2) + R * r_tag; q_c(3)];'}, {'from:q_act','const:r_tag'}, {'both:q_tag:q_true'}, 3050, 560);
    %  기록용 전역 태그 / global tags for logging
    add_gtap(ss, 'q_act', 'q_c');
end

function add_gtap(ss, local, global_name)
    add_block('simulink/Signal Routing/From', [ss '/FrL_' local], 'GotoTag', local, 'Position', [3600 700 3680 722]);
    add_block('simulink/Signal Routing/Goto', [ss '/GoG_' global_name], 'GotoTag', global_name, ...
              'TagVisibility','global', 'Position', [3740 700 3820 722]);
    add_line(ss, ['FrL_' local '/1'], ['GoG_' global_name '/1']);
end

% =====================================================================
%  스테이지 — 5_XY스테이지 addStagePlant 와 같은 식 (행정 50.8 mm)
%  Stage — same as 5_XY addStagePlant (travel 50.8 mm)
% =====================================================================
function addStagePlant(m, pos)
    ss = add_subsys(m, 'StagePlant', pos, {'stage_target','q_true'}, {'stage_pos'}, gnc_colour('plant'));
    fan_inports(ss);
    blk_box(ss, 'simulink/Discrete/Zero-Order Hold', 'CmdHold', {'SampleTime','stage_cmd_Ts'}, {'from:i_stage_target'}, {'tag:s_hold'}, 520, 60, 40, 40);
    set_param([ss '/CmdHold'], 'Description', '이산: 스테이지 노드가 move abs 를 보내는 주기 / Discrete: move abs period of the stage node');
    blk_box(ss, 'simulink/Continuous/Transport Delay', 'CmdDelay', ...
        {'DelayTime','stage_delay','InitialOutput','[stage_c; stage_c]'}, {'from:s_hold'}, {'tag:s_goal'}, 520, 200, 70, 40);
    fcn_box(ss, 'ZaberTraj', {
        'function x_t_dot = ZaberTraj(s_goal, x_t, stage_vmax, stage_acc, stage_travel)'
        '% ZaberTraj : Zaber 펌웨어 move abs 궤적 (사다리꼴 속도) / firmware move abs trajectory'
        'goal = min(max(s_goal(:), 0), stage_travel);'
        's = x_t(1:2);  v = x_t(3:4);'
        'e = goal - s;'
        'v_des = sign(e) .* min(stage_vmax, sqrt(2*stage_acc*abs(e)));'
        'a = min(max(50*(v_des - v), -stage_acc), stage_acc);'
        'x_t_dot = [v; a];'}, ...
        {'from:s_goal','from:x_t','const:stage_vmax','const:stage_acc','const:stage_travel'}, {'tag:x_t_dot'}, 900, 60);
    blk_box(ss, 'simulink/Continuous/Integrator', 'Integ_t', {'InitialCondition','x_t0'}, {'from:x_t_dot'}, {'tag:x_t'}, 900, 420, 50, 40);
    fcn_box(ss, 'ZaberServo', {
        'function x_dot = ZaberServo(x_t, x_s, q_true, stg_p, Fv_v, Fv_F)'
        '% ZaberServo : Zaber 내부 위치 서보 + 캐리지 질량 + 벽면 중력의 축 성분 (5_XY 와 같은 식)'
        'm  = stg_p(1:2);  c = stg_p(3);'
        'Kp = stg_p(4:5);  Kd = stg_p(6:7);  Ki = stg_p(8:9);  g = stg_p(10);'
        's = x_s(1:2);  v = x_s(3:4);  ie = x_s(5:6);'
        's_t = x_t(1:2)/1000;  v_t = x_t(3:4)/1000;'
        'e = s_t - s;'
        'F_av = interp1(Fv_v, Fv_F, min(abs(v)*1000, Fv_v(end)));'
        'F = min(max(Kp.*e + Ki.*ie + Kd.*(v_t - v), -F_av), F_av);'
        'psi = q_true(3);'
        'g_b = [cos(psi) sin(psi); -sin(psi) cos(psi)] * [0; -g];'
        'a = (F + m.*g_b - c*v) ./ m;'
        'x_dot = [v; a; e];'}, ...
        {'from:x_t','from:x_s','from:i_q_true','const:stg_p','const:stage_Fv_v','const:stage_Fv_F'}, {'tag:x_s_dot'}, 1500, 60);
    blk_box(ss, 'simulink/Continuous/Integrator', 'Integ_s', {'InitialCondition','x_s0'}, {'from:x_s_dot'}, {'tag:x_s'}, 1500, 480, 50, 40);
    fcn_box(ss, 'Encoder', {
        'function stage_pos = Encoder(x_s, stage_travel)'
        '% Encoder : get pos [mm], 행정 끝에서 막힌다 / clipped at the travel ends'
        'stage_pos = min(max(1000 * x_s(1:2), 0), stage_travel);'}, {'from:x_s','const:stage_travel'}, {'stage_pos'}, 2100, 60);
end

% =====================================================================
%  센서 — 참값(벽면) -> 원 모델이 구독하던 32 신호 (INS2v9 좌표·단위, 0.01 s)
%  Sensors — true values (wall frame) -> the 32 signals the original model subscribed to (INS2v9 frame and units, 0.01 s)
% =====================================================================
function addSensors(m, pos)
    ss = add_subsys(m, 'Sensors', pos, {'q_true','V_true','stage_pos'}, {'sensors'}, gnc_colour('env'));
    fan_inports(ss);
    %  ZeroKey 지연 50 ms (참값을 늦춘다) / ZeroKey 50 ms delay of the true values
    blk_box(ss, 'simulink/Continuous/Transport Delay', 'ZkDelayQ', {'DelayTime','zk_delay','InitialOutput','[q0c(1:2)+[cos(q0c(3)) -sin(q0c(3)); sin(q0c(3)) cos(q0c(3))]*r_tag; q0c(3)]'}, ...
        {'from:i_q_true'}, {'tag:q_d'}, 520, 60, 70, 40);
    blk_box(ss, 'simulink/Continuous/Transport Delay', 'ZkDelayV', {'DelayTime','zk_delay','InitialOutput','[0;0]'}, ...
        {'from:i_V_true'}, {'tag:V_d'}, 520, 200, 70, 40);
    fcn_box(ss, 'ZeroKey', {
        'function zk = ZeroKey(q_d, V_d, t, r, zk_prm, r_tag, abs_c)'
        '% ZeroKey : 가상 ZeroKey INSMODE 2 (20 Hz). INS2v9 ROS_IO 가 구독하던 값을 같은 좌표로 낸다'
        '% ZeroKey : virtual ZeroKey INSMODE 2 (20 Hz). Gives what INS2v9 ROS_IO subscribed to, in the same frame'
        '% 입력 / Inputs : q_d [m, m, rad] 50 ms 늦춘 참 태그 자세 (벽면) / delayed true tag pose (wall frame)'
        '%                 V_d [m/s, rad/s];  t [s];  r [8x1] 표준정규 난수 / standard normal numbers'
        '%                 zk_prm = [Ts; delay; wall; mode; fixT1; fixT2; drift; sigma; vsigma; hsigma; vbias_x; vbias_y]'
        '%                 r_tag [2x1, m] 중심 -> 태그;  abs_c [rad] heading_src 상수 (2.821 deg)'
        '% 출력 / Output : zk [18x1] = [qw qx qy qz, x x_dot y y_dot z z_dot, ins ins_state seq us_state nsec sec, vel_new att_new]'
        '% 오차 모델 (mode 1, 톱니파): 초음파 고정 사이 위치 오차 b 가 드리프트 속도 d 로 흐르고, 1-2 s 마다'
        '%   고정되면 b 가 작은 잡음으로 되돌아간다 (실험 raw ZK 의 톱니 모양). mode 2 = 백색 잡음만, 0 = 없음'
        '% Error model (mode 1, sawtooth): position error b drifts at speed d between ultrasonic fixes and snaps'
        '%   back to small noise at each fix every 1-2 s. mode 2 = white noise only, 0 = none'
        '% 좌표: ZK 월드 [x 왼쪽; y 벽 바깥; z 위] = [-x_wall; wall; y_wall]'
        '%   ZK 자세: 태그 x 축 [sin h; 0; cos h], y 축 [cos h; 0; -sin h], z 축 [0; 1; 0], h = psi_h - abs_c'
        '%   -> heading_src 의 abs_s*atan2(R32,R31) + abs_c = psi_h,  psi_h = psi_wall - pi/2'
        'persistent k y b d t_next seq qprev'
        'Ts = zk_prm(1); dl = zk_prm(2); wall = zk_prm(3); md = zk_prm(4);'
        'if isempty(k)'
        '    k = 0; y = zeros(18,1); b = [0;0]; d = [0;0]; t_next = zk_prm(5); seq = 0; qprev = q_d(1:2);'
        'end'
        '% 실제 태그 속도 (크리프 포함) = 늦춘 참 위치의 차분 / true tag velocity (creep included) = difference of the delayed true position'
        'v_tag = (q_d(1:2) - qprev) / 0.01;  qprev = q_d(1:2);'
        'new = mod(k, round(Ts/0.01)) == 0;  k = k + 1;'
        'y(17) = 0; y(18) = 0;'
        'if new'
        '    if md == 1'
        '        b = b + d*Ts;'
        '        if t >= t_next'
        '            b = zk_prm(8)*r(1:2);  d = zk_prm(7)*r(3:4);'
        '            u = 0.5*(1 + erf(r(5)/sqrt(2)));'
        '            t_next = t + zk_prm(5) + (zk_prm(6) - zk_prm(5))*u;'
        '        end'
        '    elseif md == 2'
        '        b = zk_prm(8)*r(1:2);'
        '    else'
        '        b = [0;0];'
        '    end'
        '    psi = q_d(3);  Rw = [cos(psi) -sin(psi); sin(psi) cos(psi)];'
        '    p = q_d(1:2) + b;'
        '    % ZK INS 속도 = 실제 속도 + 일정 바이어스 vb (벽면 [x; y] m/s, 기본 0) + 잡음. 원 코드 주석: "ZK 속도는 좋다"'
        '    % ZK INS velocity = true velocity + constant bias vb (wall [x; y] m/s, default 0) + noise. 원 코드 주석: "ZK velocity is good"'
        '    v = v_tag + zk_prm(11:12);'
        '    if md > 0, v = v + zk_prm(9)*r(6:7); end'
        '    h = psi - pi/2 - abs_c;'
        '    if md > 0, h = h + zk_prm(10)*r(8); end'
        '    R = [sin(h) cos(h) 0; 0 0 1; cos(h) -sin(h) 0];'
        '    qq = rot2quat(R);'
        '    seq = seq + 1;'
        '    st = 1000 + t - dl;  sec = floor(st);  nsec = round((st - sec)*1e9);'
        '    y = [qq; -p(1); -v(1); wall; 0; p(2); v(2); 1; 4; seq; 3; nsec; sec; 1; 1];'
        'end'
        'zk = y;'
        'end'
        ''
        'function q = rot2quat(R)'
        '% 회전행렬 -> 쿼터니언 [w; x; y; z] (Shepperd) / rotation matrix -> quaternion'
        'tr = R(1,1) + R(2,2) + R(3,3);'
        'if tr > 0'
        '    s = 2*sqrt(tr + 1);'
        '    q = [s/4; (R(3,2)-R(2,3))/s; (R(1,3)-R(3,1))/s; (R(2,1)-R(1,2))/s];'
        'elseif R(1,1) > R(2,2) && R(1,1) > R(3,3)'
        '    s = 2*sqrt(1 + R(1,1) - R(2,2) - R(3,3));'
        '    q = [(R(3,2)-R(2,3))/s; s/4; (R(1,2)+R(2,1))/s; (R(1,3)+R(3,1))/s];'
        'elseif R(2,2) > R(3,3)'
        '    s = 2*sqrt(1 + R(2,2) - R(1,1) - R(3,3));'
        '    q = [(R(1,3)-R(3,1))/s; (R(1,2)+R(2,1))/s; s/4; (R(2,3)+R(3,2))/s];'
        'else'
        '    s = 2*sqrt(1 + R(3,3) - R(1,1) - R(2,2));'
        '    q = [(R(2,1)-R(1,2))/s; (R(1,3)+R(3,1))/s; (R(2,3)+R(3,2))/s; s/4];'
        'end'
        'q = q / norm(q);'
        'end'}, ...
        {'from:q_d','from:V_d','dclock','rand:ZkRand:1:Ts_ctrl:41','const:zk_prm','const:r_tag','const:abs_c'}, {'tag:zk'}, 950, 60);
    set_param([ss '/ZkRand'], 'Mean', 'zeros(8,1)', 'Seed', '[41 42 43 44 45 46 47 48]');
    set_disc(ss, 'ZeroKey', 'Ts_ctrl');
    fcn_box(ss, 'Xsens', {
        'function imu = Xsens(q_true, V_true, r, imu_prm)'
        '% Xsens : 가상 IMU 100 Hz (INS2v9 에서는 참고용, 회전 각속도 gz 만 turn_ctrl 이 쓴다)'
        '% Xsens : virtual IMU 100 Hz (reference only in INS2v9; turn_ctrl uses the yaw rate gz)'
        '% 출력 / Output : imu [11x1] = [acc xyz; gyro xyz; quat w x y z; imu_new]'
        '% 설치 fwd_axis -90 deg: x_imu = 왼쪽, y_imu = -전진 -> 벽면 중력이 acc_x = -g sin(psi_h), acc_y = -g cos(psi_h)'
        'psi_h = q_true(3) - pi/2;'
        'g = 9.81;'
        'acc = [-g*sin(psi_h); -g*cos(psi_h); 0] + imu_prm(2)*r(1:3);'
        'gyr = [0; 0; V_true(2)] + imu_prm(1)*r(4:6);'
        'imu = [acc; gyr; cos(psi_h/2); 0; 0; sin(psi_h/2); 1];'}, ...
        {'from:i_q_true','from:i_V_true','rand:ImuRand:1:Ts_ctrl:51','const:imu_prm'}, {'tag:imu'}, 950, 600);
    set_param([ss '/ImuRand'], 'Mean', 'zeros(6,1)', 'Seed', '[51 52 53 54 55 56]');
    set_disc(ss, 'Xsens', 'Ts_ctrl');
    fcn_box(ss, 'StageEnc', {
        'function stg = StageEnc(stage_pos, stage_Ts)'
        '% StageEnc : /stage/pos 20 Hz 보고 [x mm; y mm; new] / 20 Hz report'
        'persistent k y'
        'if isempty(k), k = 0; y = [0;0;0]; end'
        'new = mod(k, round(stage_Ts/0.01)) == 0;  k = k + 1;'
        'y(3) = 0;'
        'if new, y = [stage_pos(:); 1]; end'
        'stg = y;'}, {'from:i_stage_pos','const:stage_Ts'}, {'tag:stg'}, 950, 900);
    set_disc(ss, 'StageEnc', 'Ts_ctrl');
    fcn_box(ss, 'Pack', {
        'function sensors = Pack(imu, zk, stg)'
        '% Pack : INS2v9 ROS_IO 의 BC_ros 입력 순서 32 개로 묶는다 / packs into the 32-input order of INS2v9 BC_ros'
        '%   1-3 acc, 4-6 gyro, 7-10 ZK quat wxyz (quat_*), 11-14 Xsens quat wxyz (q*), 15-20 x x_dot y y_dot z z_dot,'
        '%   21 ins, 22 ins_state, 23 seq, 24 us_state, 25 nsec, 26 sec, 27 zk_vel_new, 28 imu_new, 29 zk_att_new,'
        '%   30-31 stage x y, 32 stage_new'
        'sensors = [imu(1:6); zk(1:4); imu(7:10); zk(5:16); zk(17); imu(11); zk(18); stg];'}, ...
        {'from:imu','from:zk','from:stg'}, {'sensors'}, 1500, 60);
    set_disc(ss, 'Pack', 'Ts_ctrl');
end

% =====================================================================
%  평가 — 참값 펜 위치, 중심 위치 (INS2v9 좌표) / Evaluation — true pen and centre (INS2v9 frame)
% =====================================================================
function addPenTrace(m, pos)
    ss = add_subsys(m, 'PenTrace', pos, {}, {}, gnc_colour('measurement'));
    fcn_box(ss, 'PenTraceFcn', {
        'function [pen_h, c_h, e_pen, e_c] = PenTraceFcn(q_c, stage_pos, lineAB, r_pen_true, stage_c)'
        '% PenTraceFcn : 참값 펜·중심 위치 (INS2v9 좌표 p1 위, p2 왼쪽) 와 WP1->WP2 직선 횡오차 (평가 전용)'
        '% PenTraceFcn : true pen and centre (INS2v9 frame) and cross error to the WP1->WP2 line (evaluation only)'
        '% 입력 / Inputs : q_c [m, m, rad] 참 중심 자세 (벽면);  stage_pos [2x1, mm];  lineAB [p1; p2; p1; p2]'
        '%                 r_pen_true [2x1, m] 스테이지 중앙일 때 실제 펜 (중심 기준 [전진; 왼쪽])'
        '% 출력 / Outputs: pen_h, c_h [2x1, m] (p1, p2);  e_pen, e_c [m] 직선 진행방향 왼쪽 +'
        'R = [cos(q_c(3)) -sin(q_c(3)); sin(q_c(3)) cos(q_c(3))];'
        'pw = q_c(1:2) + R * (r_pen_true + (stage_pos(:) - stage_c)/1000);'
        'pen_h = [pw(2); -pw(1)];  c_h = [q_c(2); -q_c(1)];'
        'A = lineAB(1:2);  B = lineAB(3:4);'
        'u = (B - A) / norm(B - A);  n = [-u(2); u(1)];'
        'e_pen = dot(n, pen_h - A);  e_c = dot(n, c_h - A);'}, ...
        {'from:q_c','from:stage_pos','const:lineAB','const:r_pen_true','const:stage_c'}, ...
        {'gtag:pen_h','gtag:c_h','gtag:e_pen','gtag:e_c'}, 330, 60);
end

function addLogging(m, pos, sig)
    ss = add_subsys(m, 'Logging', pos, {}, {}, gnc_colour('measurement'));
    n = numel(sig);
    add_block('simulink/Signal Routing/Bus Creator', [ss '/LogBus'], 'Position', [300 40 310 40+40*n], 'Inputs', num2str(n));
    for k = 1:n
        b = port_xy(ss,'LogBus','Inport',k);
        add_block('simulink/Signal Routing/From', [ss '/Fr_' sig{k}], 'GotoTag', sig{k}, 'Position', [150 b(2)-11 250 b(2)+11]);
        h = add_line(ss, ['Fr_' sig{k} '/1'], sprintf('LogBus/%d', k));
        set_param(h, 'Name', sig{k});
    end
    q = port_xy(ss,'LogBus','Outport',1);
    add_block('simulink/Discrete/Zero-Order Hold', [ss '/LogHold'], 'SampleTime','Ts_ctrl', 'Position', [370 q(2)-15 400 q(2)+15]);
    set_param([ss '/LogHold'], 'Description', '이산: 기록 주기 / Discrete: logging period');
    add_block('simulink/Sinks/To Workspace', [ss '/log'], 'Position', [460 q(2)-15 540 q(2)+15], ...
              'VariableName','log', 'SaveFormat','Timeseries', 'SampleTime','Ts_ctrl');
    add_line(ss, 'LogBus/1', 'LogHold/1');
    add_line(ss, 'LogHold/1', 'log/1');
end

function s = log_signals()
    s = {'q_c','q_true','V_true','stage_pos','stage_target','motor_pwm','pen_h','c_h','e_pen','e_c'};
end

% =====================================================================
%  마무리 / Finish
% =====================================================================
function finish_model(m, here)
    %  맨 위 선의 신호를 기록용 전역 태그로도 낸다 / top-level signals also as global tags for logging
    tap_root(m, 'Controller', 1, 'motor_pwm');
    tap_root(m, 'Controller', 2, 'stage_target');
    tap_root(m, 'RobotPlant', 1, 'q_true');
    tap_root(m, 'RobotPlant', 2, 'V_true');
    tap_root(m, 'StagePlant', 1, 'stage_pos');
    %  선을 모두 직선으로: Logging 은 빗 모양, 나머지는 층 배치 + 곧지 않은 연결은 포트 옆 Goto/From
    %  Every line straight: Logging as a comb, the rest layered with non-straight links as Goto/From beside the ports
    ctl = [m '/Controller'];
    tidy_logging([ctl '/Logging']);  straighten_tags([ctl '/Logging'], false);
    for s = {'ROS_IO','ZK_Input_PF','Guards','Mission_Chart','Line_Tracking','Turn_Control','Speed_Loop','PWM_Out','XY_PenCtrl'}
        straighten_tags([ctl '/' s{1}]);
    end
    straighten_tags(m, false, false);
    for l = find_system(m, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line')'   % 태그와 같은 선 이름은 지운다 / drop names that repeat the tag
        d = get_param(l, 'DstBlockHandle');
        if numel(d) == 1 && d > 0 && strcmp(get_param(d, 'BlockType'), 'Goto'), set_param(l, 'Name', ''); end
    end
    try
        paint_roles(m, {'Controller','control'; 'RobotPlant','plant'; 'StagePlant','plant'; ...
                        'Sensors','env'; 'PenTrace','measurement'; 'Logging','measurement'});
    catch e, warning('paint_roles: %s', e.message); end
    %  상자 안 배치는 빌더 좌표 그대로 (왼쪽 -> 오른쪽 열). arrangeSystem 은 세로로 쌓아 쓰지 않는다
    %  Layout inside boxes uses the builder coordinates (left -> right columns). arrangeSystem stacks vertically, not used
    save_system(m, fullfile(here, [m '.slx']));
    try
        [n, ~, n2] = check_lines(m, false);
        fprintf('  %s check_lines 지적 %d, 꺾임2회 %d\n', m, n, n2);
    catch e, warning('check_lines: %s', e.message); end
    try, check_tags(m, true); catch e, warning('check_tags: %s', e.message); end
    try
        export_diagram(m, fullfile(here,'img'));
        for s = {'Controller','RobotPlant','StagePlant','Sensors','Controller/ROS_IO','Controller/ZK_Input_PF', ...
                 'Controller/Guards','Controller/Mission_Chart','Controller/Line_Tracking','Controller/Turn_Control', ...
                 'Controller/Speed_Loop','Controller/PWM_Out','Controller/XY_PenCtrl','Controller/Logging'}
            export_diagram(m, fullfile(here,'img'), s{1});
        end
    catch e, warning('export_diagram: %s', e.message); end
end

function tap_root(m, blk, port, tag)
    ph = get_param([m '/' blk], 'PortHandles');
    p = get_param(ph.Outport(port), 'Position');
    g = [m '/Tap_' tag];
    add_block('simulink/Signal Routing/Goto', g, 'GotoTag', tag, 'TagVisibility','global', ...
              'Position', [p(1)+25 p(2)+18 p(1)+105 p(2)+38], 'ShowName','off');
    add_line(m, sprintf('%s/%d', blk, port), ['Tap_' tag '/1'], 'autorouting','smart');
end

% =====================================================================
%  상자 채우기 관용구 (5_XY스테이지 build_xy_models.m 과 같음) / box-filling idioms (same as 5_XY)
% =====================================================================
function fcn_box(ss, fname, code, ins, outs, X, Y0)
    if nargin < 6, X = 330; end
    if nargin < 7, Y0 = 60; end
    if iscell(code), code = strjoin(code, newline); end
    H = max(100, 60*max(numel(ins), numel(outs)));
    add_block('simulink/User-Defined Functions/MATLAB Function', [ss '/' fname], 'Position', [X Y0 X+200 Y0+H]);
    setFcn(ss, fname, code);
    wire_box(ss, fname, ins, outs, X, 200);
end

function blk_box(ss, lib, name, params, ins, outs, X, Y0, W, H)
    add_block(lib, [ss '/' name], 'Position', [X Y0 X+W Y0+H]);
    if ~isempty(params), set_param([ss '/' name], params{:}); end
    wire_box(ss, name, ins, outs, X, W);
end

function wire_box(ss, bn, ins, outs, X, W)
    for k = 1:numel(ins)
        tk = strsplit(ins{k}, ':');
        b = port_xy(ss, bn, 'Inport', k);
        dst = sprintf('%s/%d', bn, k);
        switch tk{1}
            case 'from'
                w = max(70, 7*numel(tk{2}) + 20);
                nm = uniq(ss, ['Fr_' tk{2}]);
                add_block('simulink/Signal Routing/From', [ss '/' nm], 'GotoTag', tk{2}, 'Position', [X-50-w b(2)-11 X-50 b(2)+11]);
                add_line(ss, [nm '/1'], dst);
            case 'const'
                w = max(60, 7*numel(tk{2}) + 16);
                nm = uniq(ss, ['C_' tk{2}]);
                add_block('simulink/Sources/Constant', [ss '/' nm], 'Value', tk{2}, 'Position', [X-50-w b(2)-15 X-50 b(2)+15], 'ShowName','off');
                add_line(ss, [nm '/1'], dst);
            case 'clock'
                nm = uniq(ss, 'Clock');
                add_block('simulink/Sources/Clock', [ss '/' nm], 'Position', [X-80 b(2)-10 X-60 b(2)+10]);
                add_line(ss, [nm '/1'], dst);
            case 'dclock'
                nm = uniq(ss, 'DClock');
                add_block('simulink/Sources/Digital Clock', [ss '/' nm], 'SampleTime','Ts_ctrl', 'Position', [X-90 b(2)-12 X-60 b(2)+12]);
                set_param([ss '/' nm], 'Description', '이산: 센서 갱신 시각 / Discrete: sensor update time');
                add_line(ss, [nm '/1'], dst);
            case 'rand'
                add_block('simulink/Sources/Random Number', [ss '/' tk{2}], 'Position', [X-100 b(2)-15 X-60 b(2)+15], ...
                          'Mean','0', 'Variance', tk{3}, 'SampleTime', tk{4}, 'Seed', tk{5});
                set_param([ss '/' tk{2}], 'Description', '이산: 센서 잡음 (제어 주기) / Discrete: sensor noise (control period)');
                add_line(ss, [tk{2} '/1'], dst);
        end
    end
    xo = X + W;
    for j = 1:numel(outs)
        tk = strsplit(outs{j}, ':');
        q = port_xy(ss, bn, 'Outport', j);
        src = sprintf('%s/%d', bn, j);
        switch tk{1}
            case {'tag','gtag'}
                if strcmp(tk{1},'tag'), vis = 'local'; else, vis = 'global'; end
                w = max(70, 7*numel(tk{2}) + 20);
                add_block('simulink/Signal Routing/Goto', [ss '/Go_' tk{2}], 'GotoTag', tk{2}, 'TagVisibility', vis, ...
                          'Position', [xo+40 q(2)-11 xo+40+w q(2)+11]);
                add_line(ss, src, ['Go_' tk{2} '/1']);
            case 'both'
                w = max(70, 7*numel(tk{2}) + 20);
                add_block('simulink/Signal Routing/Goto', [ss '/Go_' tk{2}], 'GotoTag', tk{2}, 'TagVisibility','local', ...
                          'Position', [xo+40 q(2)-11 xo+40+w q(2)+11]);
                add_line(ss, src, ['Go_' tk{2} '/1']);
                nm = uniq(ss, ['Fr_' tk{2}]);
                add_block('simulink/Signal Routing/From', [ss '/' nm], 'GotoTag', tk{2}, 'Position', [xo+40 q(2)+50 xo+40+w q(2)+72]);
                set_param([ss '/' tk{3}], 'Position', [xo+w+120 q(2)+51 xo+w+150 q(2)+71]);
                add_line(ss, [nm '/1'], [tk{3} '/1']);
            case 'sattag'
                sn = ['Sat_' tk{2}];
                add_block('simulink/Discontinuities/Saturation', [ss '/' sn], 'Position', [xo+60 q(2)-15 xo+100 q(2)+15], ...
                          'UpperLimit', tk{3}, 'LowerLimit', ['-(' tk{3} ')']);
                add_line(ss, src, [sn '/1']);
                add_block('simulink/Signal Routing/Goto', [ss '/Go_' tk{2}], 'GotoTag', tk{2}, 'TagVisibility','local', ...
                          'Position', [xo+150 q(2)-11 xo+220 q(2)+11]);
                add_line(ss, [sn '/1'], ['Go_' tk{2} '/1']);
            otherwise
                set_param([ss '/' tk{1}], 'Position', [xo+200 q(2)-10 xo+230 q(2)+10]);
                add_line(ss, src, [tk{1} '/1']);
        end
    end
end

function nm = uniq(ss, base)
    nm = base;  j = 1;
    while ~isempty(find_system(ss, 'SearchDepth',1, 'Name', nm))
        j = j + 1;  nm = sprintf('%s_%d', base, j);
    end
end

function fan_inports(ss)
    ins = find_system(ss, 'SearchDepth',1, 'BlockType','Inport');
    for k = 1:numel(ins)
        nm = get_param(ins{k}, 'Name');
        p = get_param(ins{k}, 'Position');
        w = max(70, 7*numel(nm) + 30);
        add_block('simulink/Signal Routing/Goto', [ss '/Go_i_' nm], 'GotoTag', ['i_' nm], 'TagVisibility','local', ...
                  'Position', [p(3)+40 (p(2)+p(4))/2-11 p(3)+40+w (p(2)+p(4))/2+11]);
        add_line(ss, [nm '/1'], ['Go_i_' nm '/1']);
    end
end

function fresh(m)
    try, close_system(m, 0); catch, end
    if exist([m '.slx'],'file'), delete([m '.slx']); end
    new_system(m);
end

function setFcn(sys, path, code)
    S = sfroot;
    fpos = get_param([sys '/' path], 'Position');
    ch = S.find('-isa','Stateflow.EMChart','Path',[sys '/' path]);
    ch.Script = code;
    set_param([sys '/' path], 'Position', fpos);
end

function set_disc(sys, path, Ts)
    S = sfroot;
    ch = S.find('-isa','Stateflow.EMChart','Path',[sys '/' path]);
    ch.ChartUpdate = 'DISCRETE';
    ch.SampleTime  = Ts;
end

function note(m, tag, txt, x, y)
    a = Simulink.Annotation([m '/' tag]);
    a.Text = txt;  a.Position = [x y x+700 y+60];
end
