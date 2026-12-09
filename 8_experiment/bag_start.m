function bag_start()
%BAG_START  Starts buffering the raw ROS 2 topics at Run start (StartFcn, when setup_run has U.log_bag = 1)
%   messages are kept in memory; bag_stop writes the bag
global BAG_REC
BAG_REC = [];
cfg = evalin('base', 'prm_cfg');
if ~isfield(cfg.user, 'log_bag') || cfg.user.log_bag ~= 1
    fprintf('[bag] U.log_bag = 0: no rosbag\n');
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
    B.node = ros2node('/field_bag', dom);
    B.topics = topics;  B.t0 = ros2time(B.node, 'now');  B.t0_wall = datetime('now');
    B.buf = repmat({{}}, size(topics, 1), 2);
    for k = 1:size(topics, 1)
        B.sub{k} = ros2subscriber(B.node, topics{k,1}, topics{k,2}, @(m) keep(k, m), 'History', 'keeplast', 'Depth', 50);
    end
    BAG_REC = B;
    fprintf('[bag] recording %d topics (domain %d)\n', size(topics, 1), dom);
catch ME
    warning('bag_start:fail', 'rosbag could not start (Run continues): %s', ME.message);
end
end

function keep(k, m)
    global BAG_REC
    if isempty(BAG_REC), return, end
    t = ros2time(BAG_REC.node, 'now');
    BAG_REC.buf{k,1}{end+1} = double(t.sec) + 1e-9 * double(t.nanosec);
    BAG_REC.buf{k,2}{end+1} = m;
end
