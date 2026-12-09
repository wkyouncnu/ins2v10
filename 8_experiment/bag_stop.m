function bagDir = bag_stop(logDir)
%BAG_STOP  Writes the rosbag at the end of the Run (StopFcn, after on_stop)
%   into logs\<run>\bag :
%     raw topics (receive time)
%     column names (comma separated)
%     whole config.json
%   bag_stop(logDir) also builds a bag from an existing run.csv alone (no raw topics)
global BAG_REC
B = BAG_REC;  BAG_REC = [];  bagDir = '';
if ~isempty(B), clear_subs(B); end
if nargin < 1
    if isempty(B), return, end                      % off or not started
    logDir = newest_log(fileparts(mfilename('fullpath')), B.t0_wall);
end
try
    bagDir = fullfile(logDir, 'bag');
    if exist(bagDir, 'dir'), rmdir(bagDir, 's'); end
    w = ros2bagwriter(bagDir);  cw = onCleanup(@() delete(w));
    t0 = 1e9;                                        % reference time without raw topics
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
    fprintf('[bag] saved: %s\n', bagDir);
catch ME
    warning('bag_stop:fail', 'rosbag not saved: %s', ME.message);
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
