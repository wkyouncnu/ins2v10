function improved_patch(ss)
%IMPROVED_PATCH  Applies improvement I2 to the controller subsystem ss (shared by the simulation and experiment models)
%       adds crab_ff to the turn target so it equals the Line reference heading (th_r)
d  = sfroot().find('-isa', 'Simulink.BlockDiagram', 'Name', bdroot(ss));
em = d.find('-isa', 'Stateflow.EMChart', 'Path', [ss '/Turn_Control/Turning_Straight_Mode/Turning_Straight_Mode']);
old = 'psi_line = atan2(d2, d1);';
assert(numel(em) == 1 && numel(strfind(em.Script, old)) == 1, 'improved_patch: original line not found');
em.Script = strrep(em.Script, old, ...
    'psi_line = atan2(d2, d1) + prm.ilos.CRAB_FF;   % same as the Line reference');
end
