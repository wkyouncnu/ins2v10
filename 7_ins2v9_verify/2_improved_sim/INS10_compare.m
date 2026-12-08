function T = INS10_compare()
%INS10_COMPARE  원본(v9) · I1 · 개선판(v10) 비교, ZK 잡음 있음/없음 -> logs/compare10.mat
%               Original (v9), I1 only and improved (v10), with and without ZK noise -> logs/compare10.mat
here = fileparts(mfilename('fullpath'));  cd(here);  addpath(fullfile(fileparts(here), '1_simulation'));
C = {'v9',  'INS9_1_closed_loop',  'INS9_setup',  struct();
     'I1',  'INS9_1_closed_loop',  'INS9_setup',  struct('pid3__P',6,'pid3__I',3);
     'v10', 'INS10_1_closed_loop', 'INS10_setup', struct()};
load_system(fullfile(fileparts(here), '1_simulation', 'INS9_1_closed_loop.slx'));
load_system(fullfile(here, 'INS10_1_closed_loop.slx'));
rows = {};  S = struct();
for nz = [1 0]
    for k = 1:size(C, 1)
        evalin('base', 'clear');
        assignin('base', 'ins_override', C{k,4});
        evalin('base', sprintf('zk_noise = %d; %s;', nz, C{k,3}));
        o = sim(C{k,2});
        M = INS9_metrics(o, false);  S.(sprintf('%s_n%d', C{k,1}, nz)) = M.ser;
        rows(end+1, :) = {sprintf('%s_n%d', C{k,1}, nz), M.t_turn0, M.psi_turn0_end, M.c1_rms, M.wp1_lat, ...
                          M.pen2_rms, M.pen2_max, M.c2_rms, M.c2_max}; %#ok<AGROW>
        fprintf('%-7s turn %.2f s (%.1f deg) c1 %.1f WP1 %.1f pen %.2f/%.2f c2 %.1f/%.1f\n', rows{end,:});
    end
end
T = cell2table(rows, 'VariableNames', {'case','t_turn','psi_turn_end','c1_rms','wp1_lat','pen_rms','pen_max','c2_rms','c2_max'});
save(fullfile(here, 'logs', 'compare10.mat'), 'T', 'S');
plot_compare(S, fullfile(here, 'img', 'INS10_vs_INS9.png'));
end

function plot_compare(S, png)
%  원본 v9 와 개선 v10 (ZK 잡음 있음): Line2 중심·펜 횡오차, 첫 Turning 헤딩 / v9 vs v10 with ZK noise
f = figure('Visible', 'off', 'Color', 'w', 'Position', [0 0 1100 800]);
c = {[0.45 0.45 0.45], [0.12 0.23 0.37]};  k = {'v9_n1', 'v10_n1'};  lab = {'INS2v9 (original)', 'INS2v10 (improved)'};
ax = subplot(3, 1, 1);  hold on
for i = 1:2, plot(S.(k{i}).t2, S.(k{i}).c2, 'Color', c{i}, 'LineWidth', 1.2); end
ylabel('centre cross error [mm]');  title('Line2 (WP1 -> WP2): robot centre');  grid on;  legend(lab, 'Location', 'best')
subplot(3, 1, 2);  hold on
for i = 1:2, plot(S.(k{i}).t2, S.(k{i}).e2, 'Color', c{i}, 'LineWidth', 1.2); end
ylabel('pen cross error [mm]');  xlabel('time since Line2 start [s]');  title('Line2: pen tip (true)');  grid on
subplot(3, 1, 3);  hold on
for i = 1:2, plot(S.(k{i}).t, S.(k{i}).psi, 'Color', c{i}, 'LineWidth', 1.2); end
yline(-90 + 2.5, ':k', 'line target -87.5');  ylabel('\psi_h [deg]');  xlabel('time [s]');  xlim([0 15]);  title('heading at start (Turning, Line1)');  grid on
set(findall(f, '-property', 'FontSize'), 'FontSize', 10);  ax.Title.FontWeight = 'bold';
exportgraphics(f, png, 'Resolution', 150);  close(f);
end
