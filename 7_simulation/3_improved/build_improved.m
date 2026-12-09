function build_improved()
%BUILD_IMPROVED  Improved closed-loop model improved_sim (reuses the baseline builder)
%   two changes:
here = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(here), '2_baseline'));
build_base(struct('model','improved_sim', 'setup','improved_setup', 'init','improved_init', ...
    'outdir',here, 'patch',@improved_patch, 'note', sprintf(['v10 = v9 + I1 PID3 gains (P 6, I 3) + I2 crab_ff in the turn target'])));
end
