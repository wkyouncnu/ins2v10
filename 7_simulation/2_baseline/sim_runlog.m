function R = sim_runlog(out, m)
%SIM_RUNLOG  v9 runlog as a struct with named columns
%   names of runlog_fields)
%   Column names are read from the RL_Mux input lines, as in the original runlog_columns
if nargin < 2, m = 'base_sim'; end
load_system(m);
mx = [m '/Controller/Logging/RL_Mux'];
ph = get_param(mx, 'PortHandles');
tags = cell(1, numel(ph.Inport));
for k = 1:numel(ph.Inport)
    l = get_param(ph.Inport(k), 'Line');
    s = get_param(l, 'SrcPortHandle');  b = get_param(s, 'Parent');
    if strcmp(get_param(b, 'BlockType'), 'BusSelector')
        el = strsplit(get_param(b, 'OutputSignals'), ',');
        tags{k} = regexprep(strtrim(el{get_param(s, 'PortNumber')}), '^.*\.', '');   % 'A_bus.x' -> 'x' (compact_logging)
    else
        tags{k} = get_param(l, 'Name');
    end
end
F = runlog_fields();
[~, loc] = ismember(tags, F(:, 1));
names = [F{loc, 3}];                 % column names per tag
d = squeeze(out.runlog.Data);  t = out.runlog.Time(:);
if size(d, 1) ~= numel(t), d = d.'; end
R.t = t;
for k = 1:numel(names)
    R.(names{k}) = d(:, k);
end
R.names = names;
end
