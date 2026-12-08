function ins10_patch(ss)
%INS10_PATCH  제어기 서브시스템 ss 에 개선 I2 를 넣는다 (시뮬레이션·실험 모델 공용)
%             Applies improvement I2 to the controller subsystem ss (shared by the simulation and experiment models)
%   I2: Turning_Straight_Mode 의 목표 heading 에 crab_ff 를 더해 Line 의 기준 heading (th_r) 과 같게 한다
%       adds crab_ff to the turn target so it equals the Line reference heading (th_r)
d  = sfroot().find('-isa', 'Simulink.BlockDiagram', 'Name', bdroot(ss));
em = d.find('-isa', 'Stateflow.EMChart', 'Path', [ss '/Turn_Control/Turning_Straight_Mode/Turning_Straight_Mode']);
old = 'psi_line = atan2(d2, d1);';
assert(numel(em) == 1 && numel(strfind(em.Script, old)) == 1, 'ins10_patch: 원본 줄을 찾지 못함 / original line not found');
em.Script = strrep(em.Script, old, ...
    'psi_line = atan2(d2, d1) + ins2v2.ilos.CRAB_FF;   % INS2v10 I2: Line 기준 heading 과 같게 / same as the Line reference');
end
