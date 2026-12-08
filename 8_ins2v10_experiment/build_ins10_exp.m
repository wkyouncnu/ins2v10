function build_ins10_exp()
%BUILD_INS10_EXP  실험용 INS10_experiment.slx 를 원본 INS2v9 실험 모델에서 만든다 (손으로 고치지 않는다)
%                 Builds the experiment model INS10_experiment.slx from the original INS2v9 experiment model
%   1) 원본 복사 / copy the original (7_ins2v9_verify/ins2v9_original, 수정하지 않음 / left untouched)
%   2) I2: Turning 목표에 crab_ff (ins10_patch).  I1 (PID3 P 6, I 3) 은 params_internal.m 에 있다 / I1 lives in params_internal.m
%   3) 선 정리: Logging 빗 모양 + 모든 선 직선 / line tidy: Logging comb + every line straight
%   4) 콜백: 경로 확인 + setup_run, 시작/정지에 rosbag 기록 / callbacks: path guard + setup_run, rosbag on start/stop
%   토픽·메시지·주기·도메인은 원본과 같다 / topics, messages, rates and domain are those of the original
here = fileparts(mfilename('fullpath'));
v9   = fullfile(fileparts(here), '7_ins2v9_verify');
orig = fullfile(v9, 'ins2v9_original', 'Tracked_UGV_ZeroKey_INS2v9_20261207.slx');
tools = [fullfile(v9, '1_simulation') pathsep fullfile(v9, '_tools')];   % tidy_logging, straighten_tags, check_straight
addpath(tools);  cleaner = onCleanup(@() rmpath(tools));
m = 'INS10_experiment';
bdclose('all');
load_system(orig);  [~, mo] = fileparts(orig);
save_system(mo, fullfile(here, [m '.slx']));  close_system(m, 0);
load_system(fullfile(here, [m '.slx']));

ins10_patch(m);                                             % I2

tidy_logging([m '/Logging']);  straighten_tags([m '/Logging'], false);
for s = {'ROS_IO','ZK_Input_PF','Guards','Mission_Chart','Line_Tracking','Turn_Control','Speed_Loop','PWM_Out','XY_PenCtrl','Dashboard'}
    straighten_tags([m '/' s{1}]);
end
straighten_tags(m, false, false);

g = get_param(m, 'InitFcn');                                % 경로 확인은 그대로, 이름만 / same path guard, new names
g = strrep(g, 'Tracked_UGV_ZeroKey_INS2v9_20261207', m);
g = strrep(g, 'INS2v9:path', 'INS2v10:path');
g = strrep(g, 'INS2v9 PATH GUARD', 'INS2v10 PATH GUARD');
g = strrep(g, 'cd to Exp\8_zk_only_ins2v9', 'cd to 8_ins2v10_experiment');
set_param(m, 'InitFcn', g);
set_param(m, 'StartFcn', 'on_sim_start_v6; ins10_bag_start');
set_param(m, 'StopFcn',  'on_sim_stop_v6; ins10_bag_stop');
save_system(m);
[n, h] = check_straight(m);
fprintf('build_ins10_exp: %s.slx, 꺾인 선 (2회 이상) %d, hist %s\n', m, n, mat2str(h));
end
