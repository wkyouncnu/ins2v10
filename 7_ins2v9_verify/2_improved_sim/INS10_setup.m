%% INS10_setup — 개선판 파라미터 = INS9_setup + I1 (PID3 게인) / improved parameters = INS9_setup + I1
%  ins_override 로 이미 준 값은 그대로 둔다 / values already given in ins_override are kept
if ~exist('ins_override', 'var'), ins_override = struct(); end
if ~isfield(ins_override, 'pid3__P'), ins_override.pid3__P = 6; end     % I1: 3 -> 6
if ~isfield(ins_override, 'pid3__I'), ins_override.pid3__I = 3; end     % I1: 0.5 -> 3
INS9_setup;
