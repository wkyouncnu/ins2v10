function ins10_bag_start()
%INS10_BAG_START  Run 시작 때 원시 ROS 2 토픽 수신을 시작한다 (StartFcn, setup_run 의 U.log_bag = 1 일 때)
%                 Starts buffering the raw ROS 2 topics at Run start (StartFcn, when setup_run has U.log_bag = 1)
%   메시지는 메모리에 모았다가 ins10_bag_stop 이 bag 으로 쓴다 / messages are kept in memory; ins10_bag_stop writes the bag
global INS10_BAG
INS10_BAG = [];
cfg = evalin('base', 'ins2v2_cfg');
if ~isfield(cfg.user, 'log_bag') || cfg.user.log_bag ~= 1
    fprintf('[bag] U.log_bag = 0: rosbag 기록 안 함 / no rosbag\n');
    return
end
topics = {'/zerokey/position',    'geometry_msgs/PointStamped'
          '/zerokey/vel',         'geometry_msgs/TwistStamped'
          '/zerokey/orientation', 'geometry_msgs/QuaternionStamped'
          '/zerokey/seq',         'std_msgs/Int32'
          '/zerokey/ins_seq',     'std_msgs/Int32'
          '/zerokey/ins_state',   'std_msgs/Int32'
          '/zerokey/us_state',    'std_msgs/Int32'
          '/imu/data',            'sensor_msgs/Imu'
          '/stage/pos',           'geometry_msgs/PointStamped'
          '/stage/target_pos',    'geometry_msgs/Point'
          '/motor_pwm',           'geometry_msgs/Point'
          '/pen/cmd',             'std_msgs/UInt8'};
dom = str2double(getenv('ROS_DOMAIN_ID'));  if isnan(dom), dom = 63; end
try
    B.node = ros2node('/ins10_bag', dom);
    B.topics = topics;  B.t0 = ros2time(B.node, 'now');  B.t0_wall = datetime('now');
    B.buf = repmat({{}}, size(topics, 1), 2);           % {time (ros2time 초), msg}
    for k = 1:size(topics, 1)
        B.sub{k} = ros2subscriber(B.node, topics{k,1}, topics{k,2}, @(m) keep(k, m), 'History', 'keeplast', 'Depth', 50);
    end
    INS10_BAG = B;
    fprintf('[bag] 기록 시작 / recording %d topics (domain %d)\n', size(topics, 1), dom);
catch ME
    warning('ins10_bag_start:fail', 'rosbag 기록을 시작하지 못함 (Run 은 계속) / could not start (Run continues): %s', ME.message);
end
end

function keep(k, m)
    global INS10_BAG
    if isempty(INS10_BAG), return, end
    t = ros2time(INS10_BAG.node, 'now');
    INS10_BAG.buf{k,1}{end+1} = double(t.sec) + 1e-9 * double(t.nanosec);
    INS10_BAG.buf{k,2}{end+1} = m;
end
