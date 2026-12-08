function build_ins10_models()
%BUILD_INS10_MODELS  개선판 폐루프 모델 INS10_1_closed_loop (1_simulation 빌더 재사용)
%                    Improved closed-loop model INS10_1_closed_loop (reuses the 1_simulation builder)
%   INS2v10 = INS2v9 + 두 가지 / two changes:
%     I1  요 각속도 PID3 게인 P 3 -> 6, I 0.5 -> 3     (INS10_setup)   yaw-rate PID3 gains
%     I2  Turning 목표 heading = 직선 방향 + crab_ff   (ins10_patch)   turn target includes crab_ff
here = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(here), '1_simulation'));
build_ins9_models(struct('model','INS10_1_closed_loop', 'setup','INS10_setup', 'init','INS10_init', ...
    'outdir',here, 'patch',@ins10_patch, 'note', sprintf(['INS2v10 = INS2v9 + I1 PID3 게인 (P 6, I 3) + ' ...
    'I2 Turning 목표에 crab_ff\nINS2v10 = INS2v9 + I1 PID3 gains (P 6, I 3) + I2 crab_ff in the turn target'])));
end
