function outDir = bag2run(bagDir, outDir)
%BAG2RUN  Converts a rosbag back to run.csv + config.json (+ raw_<topic>.csv); then plot_results works as usual
%   bag2run('logs\20261210_101500\bag')            -> logs\20261210_101500\from_bag\
%   plot_results('logs\20261210_101500\from_bag')
if nargin < 2, outDir = fullfile(fileparts(bagDir), 'from_bag'); end
if ~exist(outDir, 'dir'), mkdir(outDir); end
r = ros2bagreader(bagDir);
one = @(t) readMessages(select(r, 'Topic', t));
c = one('/ins2v10/columns');  hdr = strsplit(c{1}.data, ',');
g = one('/ins2v10/config');   fid = fopen(fullfile(outDir, 'config.json'), 'w');  fwrite(fid, g{1}.data, 'char');  fclose(fid);
L = one('/ins2v10/log');      D = cell2mat(cellfun(@(m) m.data(:).', L, 'uni', 0));
T = array2table(D, 'VariableNames', matlab.lang.makeUniqueStrings(hdr));
T.Properties.VariableNames = hdr;  writetable(T, fullfile(outDir, 'run.csv'));
%  raw topics: receive time and numeric fields as csv
raw = setdiff(r.AvailableTopics.Properties.RowNames, {'/ins2v10/log', '/ins2v10/columns', '/ins2v10/config'});
for k = 1:numel(raw)
    sel = select(r, 'Topic', raw{k});  msgs = readMessages(sel);  t = sel.MessageList.Time;
    V = cellfun(@(m) flat(m), msgs, 'uni', 0);  V = cell2mat(V);
    writematrix([t V], fullfile(outDir, ['raw' strrep(raw{k}, '/', '_') '.csv']));
end
fprintf('[bag2run] %s  (%d rows, raw topics %d)\n', outDir, size(D, 1), numel(raw));
end

function v = flat(m)
%  numeric fields of a message in one row (header skipped)
    v = [];
    for f = fieldnames(m)'
        x = m.(f{1});
        if strcmp(f{1}, 'header') || strcmp(f{1}, 'MessageType'), continue, end
        if isstruct(x), v = [v flat(x)]; elseif isnumeric(x), v = [v double(x(:).')]; end %#ok<AGROW>
    end
end
