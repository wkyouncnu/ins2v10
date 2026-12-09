%% improved parameters = sim_setup + I1
%  values already given in prm_override are kept
if ~exist('prm_override', 'var'), prm_override = struct(); end
if ~isfield(prm_override, 'pid3__P'), prm_override.pid3__P = 6; end     % I1: 3 -> 6
if ~isfield(prm_override, 'pid3__I'), prm_override.pid3__I = 3; end     % I1: 0.5 -> 3
sim_setup;
