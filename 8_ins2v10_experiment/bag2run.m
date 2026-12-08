function outDir = bag2run(bagDir, outDir)
%BAG2RUN  rosbag -> run.csv + config.json (+ raw_<토픽>.csv) 로 되돌린다. 그 뒤 plot_final_results_v6 를 그대로 쓴다
%         Converts a rosbag back to run.csv + config.json (+ raw_<topic>.csv); then plot_final_results_v6 works as usual
%   bag2run('logs\20261210_101500\bag')            -> logs\20261210_101500\from_bag\
%   plot_final_results_v6('logs\20261210_101500\from_bag')
if nargin < 2, outDir = fullfile(fileparts(bagDir), 'from_bag'); end
if ~exist(outDir, 'dir'), mkdir(outDir); end
r = ros2bagreader(bagDir);
one = @(t) readMessages(select(r, 'Topic', t));
c = one('/ins2v10/columns');  hdr = strsplit(c{1}.data, ',');
g = one('/ins2v10/config');   fid = fopen(fullfile(outDir, 'config.json'), 'w');  fwrite(fid, g{1}.data, 'char');  fclose(fid);
L = one('/ins2v10/log');      D = cell2mat(cellfun(@(m) m.data(:).', L, 'uni', 0));
T = array2table(D, 'VariableNames', matlab.lang.makeUniqueStrings(hdr));
T.Properties.VariableNames = hdr;  writetable(T, fullfile(outDir, 'run.csv'));
%  원시 토픽: 수신 시각과 숫자 필드만 csv 로 / raw topics: receive time and numeric fields as csv
raw = setdiff(r.AvailableTopics.Properties.RowNames, {'/ins2v10/log', '/ins2v10/columns', '/ins2v10/config'});
for k = 1:numel(raw)
    sel = select(r, 'Topic', raw{k});  msgs = readMessages(sel);  t = sel.MessageList.Time;
    V = cellfun(@(m) flat(m), msgs, 'uni', 0);  V = cell2mat(V);
    writematrix([t V], fullfile(outDir, ['raw' strrep(raw{k}, '/', '_') '.csv']));
end
fprintf('[bag2run] %s  (%d 줄 / rows, 원시 토픽 / raw topics %d)\n', outDir, size(D, 1), numel(raw));
end

function v = flat(m)
%  메시지의 숫자 필드를 한 줄로 (header 제외) / numeric fields of a message in one row (header skipped)
    v = [];
    for f = fieldnames(m)'
        x = m.(f{1});
        if strcmp(f{1}, 'header') || strcmp(f{1}, 'MessageType'), continue, end
        if isstruct(x), v = [v flat(x)]; elseif isnumeric(x), v = [v double(x(:).')]; end %#ok<AGROW>
    end
end
