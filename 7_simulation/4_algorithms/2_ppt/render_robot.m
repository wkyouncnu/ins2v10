function render_robot()
%RENDER_ROBOT  Top views of the AVT-3C STL for the slides (off-screen, no screen capture).
%   fig/robot_body.png  : body frame, x_B (forward) up, y_B (left) to the left, limits x [-0.24 0.24], y [-0.26 0.26] m
%   fig/robot_rot30.png : robot at heading psi = 30 deg in {I} (x_I up, y_I left), limits +-0.30 m
%   The image covers exactly the axis limits, so slide overlays can use a linear metre -> inch map.
here = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(here));                       % 7_simulation
od = fullfile(here, 'fig');  if ~isfolder(od), mkdir(od); end
TR = stlread(fullfile(root, '6_cad', 'AVT-3C.stl'));
V = TR.Points;  F = TR.ConnectivityList;
c = [mean([min(V(:,1)) max(V(:,1))]), min(V(:,2)), mean([min(V(:,3)) max(V(:,3))])];
Vb = [(V(:,1)-c(1)), -(V(:,3)-c(3)), (V(:,2)-c(2))] / 1000;   % body frame: x forward, y left, z out of wall
[Fr, Vr] = reducepatch(F, Vb, 0.35);
render([-Vr(:,2) Vr(:,1) Vr(:,3)], Fr, [-0.24 0.24 -0.26 0.26], fullfile(od, 'robot_body.png'));
s = sind(30);  k = cosd(30);
render([-s*Vr(:,1) - k*Vr(:,2), k*Vr(:,1) - s*Vr(:,2), Vr(:,3)], Fr, [-0.30 0.30 -0.30 0.30], fullfile(od, 'robot_rot30.png'));
end

function render(Vimg, Fr, lim, file)
f = figure('Visible', 'off', 'Color', 'w', 'Units', 'inches', ...
           'Position', [0 0 (lim(2)-lim(1))*20 (lim(4)-lim(3))*20], 'PaperPositionMode', 'auto', 'InvertHardcopy', 'off');
ax = axes(f, 'Position', [0 0 1 1]);
patch(ax, 'Faces', Fr, 'Vertices', Vimg, 'FaceColor', [0.80 0.81 0.83], 'EdgeColor', 'none', ...
      'FaceLighting', 'gouraud', 'AmbientStrength', 0.55, 'DiffuseStrength', 0.6, 'SpecularStrength', 0.1);
axis(ax, 'equal');  xlim(ax, lim(1:2));  ylim(ax, lim(3:4));  axis(ax, 'off');  view(ax, 2);
light(ax, 'Position', [0.3 0.6 2], 'Style', 'infinite');
print(f, file, '-dpng', '-r200');
close(f);
end
