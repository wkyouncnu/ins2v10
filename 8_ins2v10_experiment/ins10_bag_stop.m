function bagDir = ins10_bag_stop(logDir)
%INS10_BAG_STOP  Run 이 끝나면 rosbag 을 쓴다 (StopFcn, on_sim_stop_v6 다음)
%                Writes the rosbag at the end of the Run (StopFcn, after on_sim_stop_v6)
%   logs\<run>\bag 에 / into logs\<run>\bag :
%     원시 토픽 (수신 시각) / raw topics (receive time)
%     /ins2v10/log      std_msgs/Float64MultiArray  [t; 222 채널], 10 ms 마다 (run.csv 한 줄 = 메시지 하나)
%     /ins2v10/columns  std_msgs/String             열 이름 (쉼표) / column names (comma separated)
%     /ins2v10/config   std_msgs/String             config.json 전체 / whole config.json
%   ins10_bag_stop(logDir) 로 기존 run.csv 만으로도 bag 을 만들 수 있다 (원시 토픽 없음)
%   ins10_bag_stop(logDir) also builds a bag from an existing run.csv alone (no raw topics)
global INS10_BAG
B = INS10_BAG;  INS10_BAG = [];  bagDir = '';
if ~isempty(B), clear_subs(B); end
if nargin < 1
    if isempty(B), return, end                      % U.log_bag = 0 또는 시작 실패 / off or not started
    logDir = newest_log(fileparts(mfilename('fullpath')), B.t0_wall);
end
try
    bagDir = fullfile(logDir, 'bag');
    if exist(bagDir, 'dir'), rmdir(bagDir, 's'); end
    w = ros2bagwriter(bagDir);  cw = onCleanup(@() delete(w));
    t0 = 1e9;                                        % run.csv 만 있을 때의 기준 시각 / reference time without raw topics
    if ~isempty(B)
        t0 = double(B.t0.sec) + 1e-9 * double(B.t0.nanosec);
        for k = 1:size(B.topics, 1)
            n = numel(B.buf{k,1});
            if n > 0, write(w, repmat(B.topics(k,1), n, 1), num2cell(cell2mat(B.buf{k,1}(:))), B.buf{k,2}(:)); end
        end
    end
    if ~isempty(logDir) && exist(fullfile(logDir, 'run.csv'), 'file')
        D = readmatrix(fullfile(logDir, 'run.csv'));
        hdr = strtrim(strsplit(fgetl_first(fullfile(logDir, 'run.csv')), ','));
        cfgtxt = fileread(fullfile(logDir, 'config.json'));
        s = ros2message('std_msgs/String');  s.data = strjoin(hdr, ',');  write(w, '/ins2v10/columns', t0, s);
        s.data = cfgtxt;                                                  write(w, '/ins2v10/config',  t0, s);
        n = size(D, 1);  msgs = cell(n, 1);
        for i = 1:n
            m = ros2message('std_msgs/Float64MultiArray');  m.data = D(i, :).';  msgs{i} = m;
        end
        write(w, repmat({'/ins2v10/log'}, n, 1), num2cell(t0 + D(:, 1)), msgs);
    end
    fprintf('[bag] 저장 / saved: %s\n', bagDir);
catch ME
    warning('ins10_bag_stop:fail', 'rosbag 저장 실패 / bag not saved: %s', ME.message);
end
end

function clear_subs(B)
    for k = 1:numel(B.sub), try, delete(B.sub{k}); catch, end, end
    try, delete(B.node); catch, end
end

function d = newest_log(here, t_start)
    L = dir(fullfile(here, 'logs', '20*'));  L = L([L.isdir]);  d = '';
    if isempty(L), return, end
    [~, k] = max([L.datenum]);
    if datetime(L(k).datenum, 'ConvertFrom', 'datenum') >= t_start - seconds(5), d = fullfile(L(k).folder, L(k).name); end
end

function s = fgetl_first(f)
    fid = fopen(f, 'r');  s = fgetl(fid);  fclose(fid);
end
