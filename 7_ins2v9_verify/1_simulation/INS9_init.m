%% INS9_init — 모델 InitFcn. 파라미터가 없으면 INS9_setup 을 돌린다
%  INS9_init — model InitFcn. Runs INS9_setup when the parameters are missing
if ~exist('ins2v2', 'var') || ~exist('q0c', 'var')
    INS9_setup;
end
