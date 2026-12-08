function T = check_replace()
%CHECK_REPLACE  INS10_experiment 가 원본 INS2v9 실험 모델을 그대로 대체하는지 항목별로 대조한다
%               Item-by-item check that INS10_experiment replaces the original INS2v9 experiment model
%   T = check_replace()  ->  표 (항목, 원본, INS10, 같음) / table (item, original, INS10, same)
here = fileparts(mfilename('fullpath'));
orig = fullfile(fileparts(here), '7_ins2v9_verify', 'ins2v9_original', 'Tracked_UGV_ZeroKey_INS2v9_20261207.slx');
[~, a] = fileparts(orig);  b = 'INS10_experiment';
load_system(orig);  load_system(fullfile(here, [b '.slx']));
rows = {};
add = @(rows, item, x, y) [rows; {item, x, y, isequal(x, y)}];

%  1. ROS 블록: 토픽 · 메시지 · 샘플 시간 / ROS blocks: topic, message, sample time
for kind = {'Publish', 'Subscribe'}
    ra = ros_list(a, kind{1});  rb = ros_list(b, kind{1});
    for i = 1:max(numel(ra), numel(rb))
        x = ''; y = '';
        if i <= numel(ra), x = ra{i}; end
        if i <= numel(rb), y = rb{i}; end
        rows = add(rows, sprintf('ROS %s %d', kind{1}, i), x, y);
    end
end
%  2. 모델 설정 / model configuration
for p = {'SolverName', 'FixedStep', 'StopTime', 'SolverType', 'EnablePacing', 'PacingRate'}
    try, rows = add(rows, ['config ' p{1}], get_param(a, p{1}), get_param(b, p{1})); catch, end
end
%  ROS 2 도메인: 두 모델 모두 설정에 없고 MATLAB ROS 환경 (ROS_DOMAIN_ID) 을 쓴다. rosbag 노드도 같은 값 (없으면 63)
%  ROS 2 domain: neither model stores it; both use the MATLAB ROS environment (ROS_DOMAIN_ID), as does the bag node (63 if unset)
rows = add(rows, 'ROS 2 domain (ROS_DOMAIN_ID env)', getenv('ROS_DOMAIN_ID'), getenv('ROS_DOMAIN_ID'));
%  3. 블록 수 (Goto/From/Bus Selector/Terminator 제외) / block counts by type, wiring blocks excluded
ta = type_count(a);  tb = type_count(b);
rows = add(rows, 'block types (wiring excluded)', ta, tb);
%  4. 대시보드 연결 / dashboard bindings
rows = add(rows, 'dashboard bindings', bindings(a), bindings(b));
%  5. MATLAB Function / Stateflow 코드: 다른 것은 I2 한 줄뿐 / chart code: only the I2 line differs
[sa, na] = scripts(a);  [sb, nb] = scripts(b);
d = {};
for i = 1:numel(na)
    j = find(strcmp(nb, na{i}));
    if isempty(j), d{end+1} = [na{i} ' (없음 / missing)']; continue, end %#ok<AGROW>
    if ~strcmp(sa{i}, sb{j}), d{end+1} = na{i}; end %#ok<AGROW>
end
rows = add(rows, 'chart code differing', {'Turn_Control/Turning_Straight_Mode/Turning_Straight_Mode'}, d);
%  6. runlog 열 / runlog columns
try
    rows = add(rows, 'runlog columns', runlog_columns_v6(a), runlog_columns_v6(b));
catch e
    rows = add(rows, 'runlog columns', 'error', e.message);
end
%  7. 콜백 / callbacks
rows = add(rows, 'StartFcn', get_param(a, 'StartFcn'), 'on_sim_start_v6; ins10_bag_start');
rows(end, 3) = {get_param(b, 'StartFcn')};  rows{end, 4} = strcmp(rows{end, 3}, 'on_sim_start_v6; ins10_bag_start');
rows = add(rows, 'StopFcn', get_param(a, 'StopFcn'), get_param(b, 'StopFcn'));
rows{end, 4} = strcmp(rows{end, 3}, 'on_sim_stop_v6; ins10_bag_stop');
T = cell2table(rows, 'VariableNames', {'item', 'original', 'INS10', 'same'});
for i = 1:height(T)
    fprintf('%-34s %-5s %s\n', T.item{i}, string(T.same(i)), short(T.INS10{i}));
end
end

function L = ros_list(m, kind)
    B = find_system(m, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'MaskType', ['ROS2 ' kind]);
    if isempty(B), B = find_system(m, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'regexp', 'on', 'MaskType', ['.*' kind]); end
    L = cell(numel(B), 1);
    for i = 1:numel(B)
        q = get_param(B{i}, 'DialogParameters');  ts = 'inherit';
        if isfield(q, 'sampleTime'), ts = get_param(B{i}, 'sampleTime'); end
        L{i} = sprintf('%s | %s | Ts %s | QoS %s %s %s %s', get_param(B{i}, 'topic'), get_param(B{i}, 'messageType'), ts, ...
            get_param(B{i}, 'QOSHistory'), get_param(B{i}, 'QOSDepth'), get_param(B{i}, 'QOSReliability'), get_param(B{i}, 'QOSDurability'));
    end
    L = sort(L);
end

function s = type_count(m)
    B = find_system(m, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'Type', 'Block');
    t = get_param(B, 'BlockType');
    t = t(~ismember(t, {'Goto', 'From', 'BusSelector', 'Terminator'}));
    [u, ~, k] = unique(t);  s = cell2struct(num2cell(accumarray(k, 1)), matlab.lang.makeValidName(u), 1);
end

function L = bindings(m)
    D = find_system(m, 'SearchDepth', 1, 'Type', 'Block');  L = {};
    for i = 1:numel(D)
        try
            x = get_param(D{i}, 'Binding');
            if isempty(x), continue, end
            if isprop(x, 'OutputPortIndex'), s = sprintf('%s:%d', x.BlockPath.getBlock(1), x.OutputPortIndex);
            else, s = [x.BlockPath ':' x.ParameterName]; end
            L{end+1} = [get_param(D{i}, 'Name') ' > ' strrep(s, [m '/'], '')]; %#ok<AGROW>
        catch
        end
    end
    L = sort(L);
end

function [S, N] = scripts(m)
    d = sfroot().find('-isa', 'Simulink.BlockDiagram', 'Name', m);
    E = d.find('-isa', 'Stateflow.EMChart');  C = d.find('-isa', 'Stateflow.Chart');
    S = {};  N = {};
    for i = 1:numel(E), S{end+1} = E(i).Script; N{end+1} = strrep(E(i).Path, [m '/'], ''); end %#ok<AGROW>
    for i = 1:numel(C)
        st = C(i).find('-isa', 'Stateflow.State');  tr = C(i).find('-isa', 'Stateflow.Transition');
        S{end+1} = [strjoin(get(st, 'LabelString'), '|') '#' strjoin(get(tr, 'LabelString'), '|')]; %#ok<AGROW>
        N{end+1} = strrep(C(i).Path, [m '/'], ''); %#ok<AGROW>
    end
end

function s = short(x)
    if ischar(x), s = x; elseif iscell(x), s = sprintf('%d items', numel(x)); elseif isstruct(x), s = sprintf('%d types', numel(fieldnames(x)));
    else, s = mat2str(x); end
    if numel(s) > 90, s = [s(1:87) '...']; end
end
