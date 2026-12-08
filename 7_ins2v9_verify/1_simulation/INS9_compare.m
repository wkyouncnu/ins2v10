function T = INS9_compare()
%% INS9_compare — 원인별 비교 실험 (INS2v9 코드는 그대로, 플랜트·센서·파라미터만 바꾼다)
%  INS9_compare — comparison runs by cause (INS2v9 code unchanged; only plant, sensor and parameter values change)
%  결과 / results : logs/compare.mat, 명령창 표 / table in the command window
here = fileparts(mfilename('fullpath'));  cd(here);
%  {이름, 설명, 설정 코드} / {name, description, setup code}
C = {
 'base',     '기준 (톱니파 ZK, slip 0.04, mu_ts 0.52)',            ''
 'noise0',   'ZK 오차 없음',                                       'zk_noise = 0;'
 'white',    'ZK 백색 잡음 1 mm 만 (톱니파 없음)',                  'zk_noise = 2;'
 'vbias',    'ZK 속도 바이어스 수직 -2 mm/s',                       'zk_vbias = [0; -0.002];'
 'stick0',   '요 정지마찰 없음 (mu_ts 0)',                          'mu_ts = 0;'
 'slip0',    '크리프 없음 (slip_k 0), crab_ff 2.5 그대로',          'slip_k = 0;'
 'crab0',    'crab_ff 0 (slip_k 0.04 그대로)',                      'ins_override.ilos__CRAB_FF = 0;'
 'penY',     '실제 펜이 왼쪽으로 1.5 mm (펜 끝 이동)',              'pen_err = [0; 0.0015];'
 'penX',     '실제 펜이 앞으로 2.2 mm (PPT 26.9 vs 24.67)',         'pen_err = [0.0022; 0];'
 'pftau2',   '[제안] PF tau 4 -> 2 s',                              'ins_override.pf__tau = 2;'
 'ky4',      '[제안] traj_ky 2 -> 4',                               'ins_override.traj__traj_ky = 4;'
 'pulse250', '[제안] 회전 펄스 시작 205 -> 250 us',                 'ins_override.turn_ctrl_prm = []; pulse_start = 250;'
};
vars = {'zk_noise','zk_vbias','mu_ts','slip_k','ins_override','pen_err','pulse_start','F_stall'};
T = table();
for k = 1:size(C, 1)
    evalin('base', ['clear ' strjoin(vars, ' ')]);
    code = C{k,3};
    if contains(code, 'pulse_start')      % turn_ctrl_prm(11) = u_pulse (params_internal 의 순서)
        code = 'ins_override.turn_ctrl_prm = []; pulse_start = 250;';
        evalin('base', 'INS9_setup; p = ins2v2.turn_ctrl_prm; p(11) = 250; ins_override.turn_ctrl_prm = p;');
        code = '';
    end
    evalin('base', code);
    evalin('base', 'INS9_setup;');
    o = sim('INS9_1_closed_loop', 'StopTime', '70');
    M = INS9_metrics(o, false);
    R = INS9_runlog(o);
    ins = evalin('base', 'ins2v2');
    seg2 = R.mode_line > 0.5 & R.wp_idx == 2;
    d = ins.xy.r_pen0(:) - ins.tag_offset(:);
    pe1 = R.p1_tag + cos(R.psi).*(d(1) + (R.stage_pos_X - 25.4)/1000) - sin(R.psi).*(d(2) + (R.stage_pos_Y - 25.4)/1000);
    kt = find(R.mode_turning > 0.5, 1);  ke = kt - 1 + find(R.mode_turning(kt:end) < 0.5, 1);
    np = sum(diff(R.tc_phase(kt:ke)) ~= 0 & R.tc_phase(kt+1:ke) == 3);
    row = table(string(C{k,1}), string(C{k,2}), M.t_turn0, np, M.psi_turn0_end, M.c1_rms, M.wp1_lat, M.wp1_along, ...
        M.pen2_rms, M.pen2_max, 1e3*sqrt(mean((pe1(seg2) - R.wp2_p1(end)).^2)), M.c2_rms, M.clamped, M.done, ...
        'VariableNames', {'case','desc','turn0_s','pulses','psi_end','c1_rms','wp1_lat','wp1_along', ...
                          'pen_rms','pen_max','pen_est_rms','c2_rms','clamp_pct','done'});
    T = [T; row]; %#ok<AGROW>
    fprintf('%-9s turn %.2f s (%d) | L1 c %.1f | WP1 lat %.1f along %.1f | pen %.2f/%.2f est %.2f | c2 %.1f | clamp %.0f%%\n', ...
        C{k,1}, M.t_turn0, np, M.c1_rms, M.wp1_lat, M.wp1_along, M.pen2_rms, M.pen2_max, row.pen_est_rms, M.c2_rms, M.clamped);
    if strcmp(C{k,1}, 'base'), save(fullfile(here, 'logs', 'run_base.mat'), 'o'); INS9_plot(o); end
    if strcmp(C{k,1}, 'noise0'), INS9_plot(o, 'noise0'); end
end
evalin('base', ['clear ' strjoin(vars, ' ')]);
evalin('base', 'INS9_setup;');
save(fullfile(here, 'logs', 'compare.mat'), 'T');
disp(T(:, [1 3:end]));
end
