function T = base_compare()
%BASE_COMPARE  base_compare — comparison runs by cause (v9 code unchanged; only plant, sensor and parameter values change)
%  table in the command window
here = fileparts(mfilename('fullpath'));  cd(here);
%  {name, description, setup code}
C = {
 'base',     'baseline (sawtooth ZK, slip 0.04, mu_ts 0.52)',            ''
 'noise0',   'no ZK error',                                       'zk_noise = 0;'
 'white',    'ZK white noise 1 mm only (no sawtooth)',                  'zk_noise = 2;'
 'vbias',    'ZK velocity bias, vertical -2 mm/s',                       'zk_vbias = [0; -0.002];'
 'stick0',   'no yaw stiction (mu_ts 0)',                          'mu_ts = 0;'
 'slip0',    'no creep (slip_k 0), crab_ff 2.5 kept',          'slip_k = 0;'
 'crab0',    'crab_ff 0 (slip_k 0.04 kept)',                      'prm_override.ilos__CRAB_FF = 0;'
 'penY',     'real pen 1.5 mm to the left',              'pen_err = [0; 0.0015];'
 'penX',     'real pen 2.2 mm forward (PPT 26.9 vs 24.67)',         'pen_err = [0.0022; 0];'
 'pftau2',   '[proposal] PF tau 4 -> 2 s',                              'prm_override.pf__tau = 2;'
 'ky4',      '[proposal] traj_ky 2 -> 4',                               'prm_override.traj__traj_ky = 4;'
 'pulse250', '[proposal] turn pulse start 205 -> 250 us',                 'prm_override.turn_ctrl_prm = []; pulse_start = 250;'
};
vars = {'zk_noise','zk_vbias','mu_ts','slip_k','prm_override','pen_err','pulse_start','F_stall'};
T = table();
for k = 1:size(C, 1)
    evalin('base', ['clear ' strjoin(vars, ' ')]);
    code = C{k,3};
    if contains(code, 'pulse_start')
        code = 'prm_override.turn_ctrl_prm = []; pulse_start = 250;';
        evalin('base', 'sim_setup; p = prm.turn_ctrl_prm; p(11) = 250; prm_override.turn_ctrl_prm = p;');
        code = '';
    end
    evalin('base', code);
    evalin('base', 'sim_setup;');
    o = sim('base_sim', 'StopTime', '70');
    M = sim_metrics(o, false);
    R = sim_runlog(o);
    ins = evalin('base', 'prm');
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
    if strcmp(C{k,1}, 'base'), save(fullfile(here, '2_logs', 'run_base.mat'), 'o'); sim_plot(o); end
    if strcmp(C{k,1}, 'noise0'), sim_plot(o, 'noise0'); end
end
evalin('base', ['clear ' strjoin(vars, ' ')]);
evalin('base', 'sim_setup;');
save(fullfile(here, '2_logs', 'compare.mat'), 'T');
disp(T(:, [1 3:end]));
end
