function tidy_all(m, ctl, extra, cards)
%TIDY_ALL  Tidy every box of an INS2v9/v10 model (same steps for the simulation and the experiment).
%   tidy_all(m, ctl, extra)
%     ctl   : path of the box that holds the nine controller boxes and Logging
%     extra : other boxes to tidy, relative to the model root (plant, sensors, Dashboard)
%     cards : true -> put the equation card (3_algorithms/cards/<box>.png) at the top-left of each box
%   Logging -> compact_logging, every other box -> tidy_sub, then CTL and the model root.
%
%   INS2v9/v10 모델의 모든 상자를 정리한다 (시뮬레이션·실험 같은 절차).
%   Logging 은 compact_logging, 나머지 상자는 tidy_sub, 끝으로 CTL 과 모델 맨 위.

boxes = {'ROS_IO','ZK_Input_PF','Guards','Mission_Chart','Line_Tracking','Turn_Control', ...
         'Speed_Loop','PWM_Out','XY_PenCtrl'};
if nargin > 3 && cards
    for k = 1:numel(boxes), add_card([ctl '/' boxes{k}], boxes{k}); end
    add_card(ctl, 'Controller');
end
compact_logging([ctl '/Logging']);
tidy_sub([ctl '/Line_Tracking/Line_Tracking_Mode']);   % nested box / 안쪽 상자
for k = 1:numel(boxes), tidy_sub([ctl '/' boxes{k}]); end
for k = 1:numel(extra), tidy_sub([m '/' extra{k}]); end
if ~strcmp(ctl, m), tidy_sub(ctl); end
tidy_sub(m);
end

function add_card(sys, name)
% equation card as an image annotation; tidy_sub stacks it at the top-left, blocks go below
png = fullfile(fileparts(fileparts(mfilename('fullpath'))), '3_algorithms', 'cards', [name '.png']);
if ~isfile(png), return, end
a = Simulink.Annotation([sys '/eqcard_' name]);
setImage(a, png);
p = a.Position; s = 0.75;                     % display at 3/4 of the image size
a.Position = [30, 15, 30 + round(s * (p(3) - p(1))), 15 + round(s * (p(4) - p(2)))];
end
