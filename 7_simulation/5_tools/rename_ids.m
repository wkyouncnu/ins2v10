function out = rename_ids(m, txt)
%RENAME_IDS  Short, meaningful names inside a model copied from the original v9 code.
%   rename_ids(m)          renames in model M: MATLAB Function code, Stateflow labels and data,
%                          block parameters and model/block callbacks
%   s = rename_ids([], s)  applies the same renaming to text S (used by check_replace)
%
%   ins2v2 -> prm (parameter struct), *_v6 / *_v7 helpers -> names without the version suffix.

map = {'ins2v2_cfg','prm_cfg'; 'ins_override','prm_override'; 'ins2v2','prm'; ...
       'pacing_clock_v6','pacing_clock'; 'xy_pen_ctrl_step_v7','xy_pen_step'; ...
       'zk_pos_filter_init_v6','zk_filter_init'; 'zk_pos_filter_step_v6','zk_filter_step'; ...
       'on_sim_start_v6','on_start'; 'on_sim_stop_v6','on_stop'; 'dash_timer_v6','dash_timer'; ...
       'save_run_log_v6','save_run_log'; 'runlog_columns_v6','runlog_columns'; 'runlog_fields_v6','runlog_fields'; ...
       'zk_events_v6','zk_events'; 'plot_final_results_v6','plot_results'; 'ins2v2_run','run_token'; ...
       'ins2v2_live_timer','live_timer'; 'ins2v2_live','live_view'};
ren = @(s) regexprep_all(s, map);
if nargin > 1, out = ren(txt); return, end

r = sfroot; d = r.find('-isa', 'Simulink.BlockDiagram', 'Name', m);
for x = d.find('-isa', 'Stateflow.EMChart')'
    s = ren(x.Script); if ~strcmp(s, x.Script), x.Script = s; end
end
for x = [d.find('-isa', 'Stateflow.State'); d.find('-isa', 'Stateflow.Transition')]'
    s = ren(x.LabelString); if ~strcmp(s, x.LabelString), x.LabelString = s; end
end
for x = d.find('-isa', 'Stateflow.Data')'
    s = ren(x.Name); if ~strcmp(s, x.Name), x.Name = s; end
end
B = find_system(m, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'Type', 'block');
cb = {'OpenFcn','InitFcn','StartFcn','StopFcn','LoadFcn','PreSaveFcn','CloseFcn','DeleteFcn'};
for i = 1:numel(B)
    dp = get_param(B{i}, 'DialogParameters');
    f = {}; if isstruct(dp), f = fieldnames(dp)'; end
    for k = [f cb]
        try v = get_param(B{i}, k{1}); catch, continue, end
        if ischar(v) && ~isempty(v)
            s = ren(v); if ~strcmp(s, v), try set_param(B{i}, k{1}, s); catch, end, end
        end
    end
end
for k = {'PreLoadFcn','PostLoadFcn','InitFcn','StartFcn','StopFcn','PauseFcn','ContinueFcn','CloseFcn'}
    v = get_param(m, k{1}); s = ren(v); if ~strcmp(s, v), set_param(m, k{1}, s); end
end
end

function s = regexprep_all(s, map)
for k = 1:size(map, 1)
    s = regexprep(s, ['(?<![A-Za-z0-9_])' map{k,1} '(?![A-Za-z0-9_])'], map{k,2});
end
end
