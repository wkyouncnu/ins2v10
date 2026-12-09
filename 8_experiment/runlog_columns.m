function [names, F, tags] = runlog_columns(M)
%RUNLOG_COLUMNS  Column names of the runlog, in the order of the RL_Mux inputs (Logging subsystem).
%
%   [names, F, tags] = runlog_columns(M)
%     tags  : signal name of every RL_Mux input (= the INS2 Goto tag; bus element name of the Bus Selector output)
%     F     : rows of runlog_fields.m for these tags, in model order (width, columns, unit, description)
%     names : 1 x nCol column names (run.csv header without time)
%   If the model is not loaded, the whole runlog_fields table is returned.
    F = runlog_fields();
    tags = {};
    if nargin >= 1 && bdIsLoaded(M)
        mx = [M '/Logging/RL_Mux'];
        ph = get_param(mx, 'PortHandles');
        tags = cell(1, numel(ph.Inport));
        for k = 1:numel(ph.Inport)
            l = get_param(ph.Inport(k), 'Line');
            s = get_param(l, 'SrcPortHandle'); b = get_param(s, 'Parent');
            if strcmp(get_param(b, 'BlockType'), 'BusSelector')
                el = strsplit(get_param(b, 'OutputSignals'), ',');
                tags{k} = regexprep(strtrim(el{get_param(s, 'PortNumber')}), '^.*\.', '');   % 'A_bus.x' -> 'x' (compact_logging)
            else
                tags{k} = get_param(l, 'Name');
            end
        end
        [found, loc] = ismember(tags, F(:, 1));
        assert(all(found), 'runlog_columns:unknownTag', 'RL_Mux inputs not in runlog_fields.m: %s', ...
            strjoin(tags(~found), ', '));
        F = F(loc, :);
    end
    names = [F{:, 3}];
    assert(numel(names) == sum(cell2mat(F(:, 2))), 'runlog_fields: widths and column names differ.');
end
