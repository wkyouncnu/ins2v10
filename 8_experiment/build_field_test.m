function build_field_test()
%BUILD_FIELD_TEST  Builds the experiment model field_test.slx from the original v9 experiment model
%   1) copy the original (7_simulation/ins2v9_original, left untouched) and rename ids (rename_ids)
%   2) I2: crab_ff in the turn target (improved_patch); I1 (PID3 P 6, I 3) lives in params_internal.m
%   3) readable layout and equation cards (tidy_all)
%   4) callbacks: path guard + setup_run, rosbag on start/stop
%   Topics, messages, rates and domain are those of the original.
here = fileparts(mfilename('fullpath'));
v9   = fullfile(fileparts(here), '7_simulation');
orig = fullfile(v9, 'ins2v9_original', 'Tracked_UGV_ZeroKey_INS2v9_20261207.slx');
tools = [fullfile(v9, 'baseline') pathsep fullfile(v9, 'tools')];   % tidy_all, check_cross
addpath(tools);  cleaner = onCleanup(@() rmpath(tools));
m = 'field_test';
bdclose('all');
load_system(orig);  [~, mo] = fileparts(orig);
save_system(mo, fullfile(here, [m '.slx']));  close_system(m, 0);
load_system(fullfile(here, [m '.slx']));

rename_ids(m);                                             % short names (prm, no _v6 suffixes)
improved_patch(m);                                             % I2

tidy_all(m, m, {'Dashboard'}, true);                              % readable layout

g = get_param(m, 'InitFcn');                                % same path guard, new names
g = strrep(g, 'Tracked_UGV_ZeroKey_INS2v9_20261207', m);
g = strrep(g, 'INS2v9:path', 'field_test:path');
g = strrep(g, 'INS2v9 PATH GUARD', 'field_test PATH GUARD');
g = strrep(g, 'cd to Exp\8_zk_only_ins2v9', 'cd to 8_experiment');
set_param(m, 'InitFcn', g);
set_param(m, 'StartFcn', 'on_start; bag_start');
set_param(m, 'StopFcn',  'on_stop; bag_stop');
save_system(m);
nc = check_cross(m);
nf = numel(find_system(m, 'LookUnderMasks', 'all', 'BlockType', 'From'));
fprintf('build_field_test: %s.slx, lines over blocks %d, From %d\n', m, nc, nf);
end
