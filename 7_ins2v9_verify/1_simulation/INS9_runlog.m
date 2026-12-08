function R = INS9_runlog(out, m)
%INS9_RUNLOG  INS2v9 runlog (RL_Mux 222 열) 을 이름 있는 구조체로 / INS2v9 runlog as a struct with named columns
%   R = INS9_runlog(out)  ->  R.t, R.<열 이름> (runlog_fields_v6 의 이름 / names of runlog_fields_v6)
%   열 이름은 원본 runlog_columns_v6 와 같은 방법으로 RL_Mux 입력 선에서 읽는다
%   Column names are read from the RL_Mux input lines, as in the original runlog_columns_v6
if nargin < 2, m = 'INS9_1_closed_loop'; end
load_system(m);
mx = [m '/Controller/Logging/RL_Mux'];
ph = get_param(mx, 'PortHandles');
tags = cell(1, numel(ph.Inport));
for k = 1:numel(ph.Inport)
    l = get_param(ph.Inport(k), 'Line');
    s = get_param(l, 'SrcPortHandle');  b = get_param(s, 'Parent');
    if strcmp(get_param(b, 'BlockType'), 'BusSelector')
        el = strsplit(get_param(b, 'OutputSignals'), ',');
        tags{k} = regexprep(strtrim(el{get_param(s, 'PortNumber')}), '^.*\.', '');   % 'A_bus.x' -> 'x' (tidy_logging)
    else
        tags{k} = get_param(l, 'Name');
    end
end
F = runlog_fields_v6();
[~, loc] = ismember(tags, F(:, 1));
names = [F{loc, 3}];                 % 태그마다 열 이름 목록 / column names per tag
d = squeeze(out.runlog.Data);  t = out.runlog.Time(:);
if size(d, 1) ~= numel(t), d = d.'; end
R.t = t;
for k = 1:numel(names)
    R.(names{k}) = d(:, k);
end
R.names = names;
end
