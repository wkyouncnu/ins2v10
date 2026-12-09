function role = gnc_roles(mdl)
%GNC_ROLES  Role table of top-level blocks per model. This is the only table for the whole course.
%
%   role = gnc_roles('W03_4_teleop')
%   with no argument it calls this function
%
%                Returns: N×2 cell — {block name, stage name of gnc_colour}
%                Unknown model: empty table. paint_roles still does inheritance and grey painting
%
%   WHY ONE TABLE AND NOT ONE PER BUILDER
%
%   Previously every builder carried the same loop. Only W05~W09 had it; W02, W03, W10
%   and W04 lacked it — the 2026-09-17 audit flagged all 48 models. With one table there
%   is no doubt where to write a new model, and "what colour is Nav in week 3" is
%   answered in one file.
%
%   Only top-level blocks are listed. Inner subsystems inherit the parent colour, and
%   Scope, Display, Goto and From blocks are always grey (see paint_roles.m).
%
%   Names may overlap — names not in the model are silently skipped. So the offline
%   and vrx models of the same week share one table.

[~, m] = fileparts(char(mdl));

%  chain common to the weeks; weeks 5~8 use the same names
GNC = {'Guidance','guidance'; 'Mission','mission'; 'InnerLoop','control'; ...
       'Thrusters','thruster'; 'MotionModel','plant'; ...
       'CmdPublisher','ros'; 'PoseSubscriber','ros'; ...
       'Animate','measurement'; 'Logging','measurement'; ...
       'Observe','measurement'; 'AutoStop','measurement'; 'NotYet','measurement'; ...
       'LogBus','measurement'; 'log','measurement'; 'MuxAnim','measurement'};
%   LogBus · log  bundle the logging signals into one bus sent to **one** To Workspace
%   MuxAnim       bundles eight signals for the live display and sends them as one tag `anim`
%   All three only export, without computing, so they are grey like Scope and Goto (2026-10-01)

switch m
%   Upper row robot chain, lower row stage chain. Sensors adds noise and delay, so pink (env)
case {'XY_1_pen_sim','XY_2_pen_ros2','XY_1_pen_offline','XY_1_pen_sim_v2','XY_2_pen_ros2_v2'}
    role = [GNC; {'Nav','reference'; 'Mission','mission'; 'RobotCtrl','control'; ...
                  'PenCtrl','control'; 'InnerPI','control'; 'PwmMap','allocation'; 'RobotPlant','plant'; ...
                  'StagePlant','plant'; 'Sensors','env'; 'PenTrace','measurement'; ...
                  'RosIn','reference'; 'RosOut','ros'; 'PlantRosIn','ros'; 'PlantRosOut','ros'}];
%   RosIn and Nav are navigation (N) — before guidance (Mission), far left. Light purple like ros (reference)
% week 2 · turtlesim -------------------------------
case 'W02_1_pose_sub'
    role = {'PoseSub','ros'; 'VelSub','ros'; 'Sel','ros'; 'SelVel','ros'; ...
            'Rad2Deg','ros'};
case 'W02_2_goto_offline'
    role = [GNC; {'Control','control'; 'TurtlePlant','plant'}];
case 'W02_3_goto_turtlesim'
    role = [GNC; {'Control','control'}];

% week 3 · coordinate frames ---------------------------
%   Nav and FrameConv are 'signal processing', so light purple like ROS. Converting
%   ENU to NED is computation, not control
case 'W03_1_frame_check'
    role = [GNC; {'FrameConv','ros'; 'Rad2DegPsi','ros'; 'Rad2DegYaw','ros'}];
case {'W03_2_vrx_nav','W03_3_vrx_drive'}
    role = [GNC; {'SensorSubscriber','ros'; 'Nav','ros'}];
case {'W03_0_offline','W03_4_teleop'}
    %   Why TeleopPad is blue — a human takes the guidance slot, the very slot that
    %   LOS takes over in week 5
    role = [GNC; {'TeleopPad','guidance'; 'OdomNav','ros'}];

% week 10 · topic survey ----------------------------
case 'W10_0_offline'
    %   SensorModel replaces the stage-1 SensorSubscriber — same light purple
    role = [GNC; {'Command','guidance'; 'SensorModel','ros'; 'RateMeter','ros'}];
case 'W10_1_sensor_rates'
    role = [GNC; {'SensorSubscriber','ros'; 'RateMeter','ros'}];
case 'W10_2_qos_test'
    role = [GNC; {'QosSubscribers','ros'; 'RxCount','ros'}];

% week 4 · ROS2 link and first controller ---
%   OdomTap and AnimTap pick values for the live display and put them on tags.
%   They only export, without taking part in control, so grey like Scope and Goto (2026-09-24)
case {'W04_1_straight','W04_2_turn'}
    role = [GNC; {'PubL','ros'; 'PubR','ros'; 'BlankL','ros'; 'BlankR','ros'; ...
                  'AsgL','ros'; 'AsgR','ros'; 'Scenario','guidance'; ...
                  'OdomSub','ros'; 'Quat2Yaw','ros'; 'Sel','ros'; ...
                  'OdomTap','measurement'}];
case {'W04_3_heading','W04_4_inner_loop','W04_3_heading_offline', ...
      'W04_4_inner_loop_offline','W04_6_wrap'}
    role = [GNC; {'PubL','ros'; 'PubR','ros'; 'BlankL','ros'; 'BlankR','ros'; ...
                  'AsgL','ros'; 'AsgR','ros'; 'OdomSub','ros'; ...
                  'Quat2Yaw','ros'; 'Sel','ros'; 'OdomTap','measurement'; ...
                  'GateL','ros'; 'GateR','ros'; 'GateE','control'; ...
                  'HeadingCtrl','control'; 'PI_u','control'; 'SumU','control'; ...
                  'OpenLoop','control'; 'PortEff','thruster'; ...
                  'Alloc','allocation'; ...
                  'deg2rad','command'; 'SumRef','command'}];
    %   deg2rad and SumRef build the command. Their colour is white, so nothing to paint,
    %   but check_flow asks this table "which stage is this block" (2026-09-30)
case 'W04_5_offline'
    %   MuxF bundles FL and FR into F = [FL; FR] for MotorLag.
    %   It is the thruster stage, not the plant model — green changed to yellow (2026-09-30)
    role = [GNC; {'Scenario','guidance'; 'HeadingCtrl','control'; ...
                  'Alloc','allocation'; 'MotorLag','thruster'; ...
                  'EOM','plant'; 'States','plant'; 'Integ','plant'; 'MuxF','thruster'; ...
                  'AnimTap','measurement'}];

case 'W04_7_ssa_test'
    %   Sweep and Point are the controller's error block (HeadingErr) taken out onto a test bench.
    %   They keep the controller stage colour (orange) — so students recognise by colour that
    %   "this is that box inside the controller" (2026-10-01)
    role = [GNC; {'Sweep','control'; 'Point','control'; ...
                  'Clock','command'; 'd_deg','command'; 'psi_zero','command'; ...
                  'psi_ref_pt','command'; 'psi_pt','command'; ...
                  'deg2rad_sweep','command'; 'deg2rad_ref','command'; ...
                  'deg2rad_psi','command'}];

% week 4 · PID exercises ----------------------------
case {'W04_P0_plant','W04_P0_second_order','W04_P1_pid_step', ...
      'W04_P2_pid_byhand','W04_P3_boat_speed','W04_P4_lowpass'}
    role = [GNC; {'PID','control'; 'PID_lib','control'; 'PID_byhand','control'; ...
                  'PID_u','control'; 'OpenLoop','control'; ...
                  'SumE','control'; 'SumE_hand','control'; 'SumE_lib','control'; ...
                  'Plant','plant'; 'Plant_hand','plant'; 'Plant_lib','plant'; ...
                  'PlantODE','plant'; 'Plant_tf','plant'; 'G2','plant'; ...
                  'EOM','plant'; 'Integ','plant'; 'MotorLag','thruster'; ...
                  'RefScenario','guidance'; 'RefShape','guidance'; ...
                  'LPF','ros'; 'NoiseHF','env'; 'SumIn','env'; ...
                  'Boat','plant'; 'SensorNoise','env'; ...
                  'SumY_hand','env'; 'SumY_lib','env'; 'Dcompare','measurement'}];

% appendix A1 · SB drills ----------------------------
%   SB teaches Simulink blocks themselves, not the GNC chain, so stage colours are not
%   forced. Only clear cases are painted — transfer functions green, controllers orange,
%   computing subsystems light purple (signal processing) — and the rest stay white
case {'SB2_mfcn_done','SB2_mfcn_todo'}
    role = {'Scale','ros'; 'SumDiff','ros'; 'WrapPi','ros'};
case {'SB3_subsys_done','SB3_subsys_todo'}
    role = {'Calc','ros'};
case {'SB5_pid_done','SB5_pid_todo'}
    role = {'PID','control'; 'Err','control'; 'Ref','command'; 'Plant','plant'; ...
            'Sat','control'};
case {'SB11_enabled_done','SB11_enabled_todo'}
    role = {'EnSub','ros'; 'TrigSub','ros'};
case {'SB12_reuse_done','SB12_reuse_todo'}
    role = {'Lag_fast','plant'; 'Lag_slow','plant'};
case {'SB13_stateflow_done','SB13_stateflow_todo'}
    role = {'Mission','mission'; 'Dist','plant'};

% ---- week 5 lab F · where to remember the waypoint index ---------------------
case 'W05_2_idx_memory'
    %   Both count the index — guidance (blue). The only difference is whether the state
    %   lives in code (persistent) or in the diagram (Unit Delay) (2026-10-15)
    role = [GNC; {'IdxPersistent','guidance'; 'IdxStep','guidance'}];

% weeks 5~9 · guidance-control chain -----------
case {'W05_0_offline','W05_1_vrx','W07_0_offline','W07_1_vrx', ...
      'W08_0_offline','W08_1_vrx'}
    role = GNC;
case {'W06_1_point','W06_2_sway','W06_3_thrust','W06_4_stop', ...
      'W06_5_dock','W06_6_vrx','W06_7_front','W06_8_ned'}
    %   Week 6 has one more position loop — OuterLoop turns position error into a speed
    %   command, so it is control (orange). It is not in the common table, so it is added here
    role = [GNC; {'OuterLoop','control'}];
case {'W08_2_dock','W08_3_dock_vrx'}
    %   Week 8 lab E brings the week-6 position loop to the final stage — OuterLoop turns
    %   position error into a speed command, so it is control (orange) (2026-11-01)
    role = [GNC; {'OuterLoop','control'}];
case 'W09_1_vrx'
    %   AvoidSeam is **guidance (blue)**. Its job is deciding "which heading command to use",
    %   not control — it picks between psi_ref from the week-5 Guidance and psi_oa from
    %   Python. So it has the same colour as Guidance.
    %   GoalPublisher only exports, so light purple like CmdPublisher (2026-10-27)
    role = [GNC; {'AvoidSeam','guidance'; 'GoalPublisher','ros'}];

otherwise
    role = GNC;     % names that follow the convention match as is
end
end
