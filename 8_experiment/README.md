# v10 experiment code (Simulink → ROS 2 → AVT-3C robot + Zaber stage)

- Author: Prof. 윤원근, Dept. of Autonomous Vehicle Systems Engineering, Chungnam National University
- Original: <https://github.com/ThaiHoaBKDN/mc-robot-ins2v9-simulink> (v9, commit d57978b)
- Verification report: [../7_simulation/README.md](../7_simulation/README.md)
- 한국어: [README_KO.md](README_KO.md)

## Contents

1. [Overview](#1-overview)
2. [Changes](#2-changes)
3. [Running](#3-running)
4. [Post-run figures](#4-post-run-figures)
5. [Rosbag logging](#5-rosbag-logging)
6. [Replacement check against the existing experiment code](#6-replacement-check-against-the-existing-experiment-code)
7. [Files](#7-files)
8. [Troubleshooting](#8-troubleshooting)

## 1. Overview

- `field_test.slx` is the model for real runs on the robot. It has no dynamics model
- Topics, messages, QoS, solver, dashboard and log format are the same as the existing v9 experiment model (`Tracked_UGV_ZeroKey_INS2v9_20261207.slx`). You can swap the whole folder in place of the old one
- Two control improvements (I1, I2) and rosbag logging are added. The improvements were verified first with the dynamics model (report chapter 9)

## 2. Changes

| No. | What | v9 | v10 | In plain words |
|---|---|---|---|---|
| I1 | Yaw-rate loop PID3 gains | P 3, I 0.5 | P 6, I 3 | The robot followed turn-rate commands late because of friction; it now pushes harder so it keeps up |
| I2 | Target heading of the in-place turn | line direction | line direction + `crab_ff` 2.5° | The turn now ends at the heading the line leg wants, so the line leg does not have to turn again |
| L | Logging | `run.csv`, `config.json` | same + rosbag (on by default) | Raw sensor data and every controller signal are kept for later filter and gain tuning |

- Simulation result (with ZK noise, original → improved): first turn 2.62 → 1.00 s, Line2 centre RMS 6.9 → 4.2 mm, max 13.2 → 6.8 mm
- True pen error (2.2 mm) is dominated by ZK position noise, so controller changes alone do not reduce it

## 3. Running

### 3.1 Preparation (every time)

```matlab
cd('<...>\MC_Handover\8_experiment')
p = strsplit(path, pathsep); p = p(contains(p, {'zk_only_ins2v', '1_original'})); if ~isempty(p), rmpath(p{:}); end
clear setup_run params_internal xy_pen_step
which setup_run                  % must be ...\8_experiment\setup_run.m
setenv('ROS_DOMAIN_ID', '63')    % without it no ROS data arrives
open_system('field_test')
```

| Step | Action |
|---|---|
| 1 | On the NUC start the ZeroKey, Xsens, motor and stage nodes; wait for the stage's "Homing done" |
| 2 | Pen node: use the TP line printed by `setup_run` as is (`pen_node/pen_logic_node.py`, `sim_version:=v9`) |
| 3 | Edit only `setup_run.m` (WP, speed, safety preset, stage, `U.log_bag`) |
| 4 | Run. Check ZK rate and IMU rate on the dashboard, keep the robot still for at least 1 s, then ARM |
| 5 | Stop at the end. Log, figures and rosbag are saved automatically |

- Path guard (InitFcn): the Run stops if `setup_run` / `params_internal` are not from this folder or an older experiment folder is on the path
- Keep `sim_version:=v9` for the pen node (stage behaviour is the same as v9)

### 3.2 Settings (`setup_run.m`)

| Section | Item | Default |
|---|---|---|
| 1–8 | Same as v9 (WP, position source, tag offset, speed, safety, turn, dashboard, XY stage) | same as v9 |
| 9 | `U.log_bag` rosbag logging | 1 (on) |

- I1 gains are one line, `m.pid3` in `params_internal.m`. To go back: `P 3, I 0.5`
- To drop I2, use the original model, or remove the `improved_patch` line from `build_field_test.m` and rebuild

## 4. Post-run figures

- The StopFcn (`on_stop`) writes `run.csv` and `config.json` to `logs\YYYYMMDD_HHMMSS\` and draws the figures (same as the original)
- Redraw: `plot_results('logs\YYYYMMDD_HHMMSS')`

| Figure | Content |
|---|---|
| R1 | ZK health (raw ZK dots, `p_hat`, share of pf 43) |
| R2 | Wall-plane trajectory, cross-track per leg |
| R3 / R11 | Centre (and pen) cross-track |
| R4 | Statistics per leg |
| R5 | Heading (ZK, Xsens, reference) |
| R6 | Angular rate command vs actual (shows the effect of I1) |
| R7–R10 | Speed, commands and PWM, position filter, XY stage |

- Note: the pen cross-track is computed from the controller's own position estimate (a self-consistency measure). Measure the real line on the wall separately

## 5. Rosbag logging

| Item | Content |
|---|---|
| Location | `logs\YYYYMMDD_HHMMSS\bag` |
| Raw topics (receive time) | `/zerokey/position`, `/zerokey/vel`, `/zerokey/orientation`, `/zerokey/seq`, `/zerokey/ins_seq`, `/zerokey/ins_state`, `/zerokey/us_state`, `/imu/data`, `/stage/pos`, `/stage/target_pos`, `/motor_pwm`, `/pen/cmd` |
| Controller internals | `/run/log` (Float64MultiArray, one `run.csv` row = 222 channels every 10 ms), `/run/columns` (column names), `/run/config` (config.json) |
| Read back | `bag2run('logs\...\bag')` → `logs\...\from_bag\run.csv`, `config.json`, `raw_<topic>.csv` |
| Figures | `plot_results('logs\...\from_bag')` |
| ROS tools | also opens with `ros2 bag info logs/.../bag` (sqlite3) |
| Off | `U.log_bag = 0` |
| On failure | Warning only; the Run and the `run.csv` log continue as usual |

### 5.1 Raw sensor coverage

| Sensor | `run.csv` columns (100 Hz, last value held) | Rosbag (every message, receive time) |
|---|---|---|
| ZeroKey position | `zk_x`, `zk_y`, `zk_z` | `/zerokey/position` |
| ZeroKey velocity | `zk_vx`, `zk_vy`, `zk_vz` | `/zerokey/vel` |
| ZeroKey attitude (quaternion) | `zk_qw`, `zk_qx`, `zk_qy`, `zk_qz` | `/zerokey/orientation` |
| ZeroKey sequence and state | `zk_seq`, `zk_stamp`, `zk_ins_*`, `zk_gstate` | `/zerokey/seq`, `/zerokey/ins_seq`, `/zerokey/ins_state`, `/zerokey/us_state` |
| Xsens IMU (quaternion, accelerometer, gyroscope) | `imu_qw`..`imu_qz`, `imu_ax`..`imu_az`, `imu_gx`..`imu_gz` | `/imu/data` |
| Stage | `stage_pos_X`, `stage_pos_Y`, `s_cmd_X`, `s_cmd_Y` | `/stage/pos`, `/stage/target_pos` |
| Motor command | `pwm_left`, `pwm_right`, `pwm_sent_*` | `/motor_pwm` |

- ZeroKey raw accelerometer and gyroscope: not subscribed by the model or the bag (the current ZeroKey node does not publish them). If the node publishes them, add the topics to `bag_start.m` and `ROS_IO`
- Every position-filter input (`p1_raw`, `p2_raw`, `pf_v1`, `pf_v2`, `psi`, `zk_stamp`, `pf_hold`) is in `run.csv` → the replay matches the logged estimate (checked on a simulation log, largest difference 9e-15 m)
- To be confirmed: the bag is written by MATLAB callbacks (keep last 50); under heavy Simulink load messages may be dropped. Check the sequence jumps in `log_index`

### 5.2 Log index and replay

| Step | Command | Result |
|---|---|---|
| 1. Experiment | Run → Stop | `logs\<stamp>\run.csv`, `config.json`, `bag\`, `index.md` (automatic) |
| 2. Unpack the bag | `bag2run('logs\<stamp>\bag')` | `logs\<stamp>\from_bag\run.csv`, `raw_<topic>.csv` |
| 3. Index | `log_index('logs\<stamp>')` | `index.md`: column numbers per group, new ZK samples, rate and largest gap, sequence losses, per raw topic messages, rate and largest gap, filter replay difference |
| 4. Filter replay | `Q = replay_pf('logs\<stamp>')` | position filter recomputed from the logged inputs, `Q.max_diff` = largest difference to the logged estimate |
| 5. Gain tuning | `Q = replay_pf('logs\<stamp>', struct('tau', 2, 'gate', 0.10))` | estimate `Q.p_hat` with the changed `tau`, `gate`, `reset_dist`, ... |
| 6. Figures | `plot_results('logs\<stamp>')` | post-run figures (chapter 4) |

- Index column groups: raw ZeroKey · raw Xsens IMU · ZK gate · position estimate · heading estimate · mission · guidance · yaw rate, point turn, speed · PWM · guards · XY stage · version and switch ids

## 6. Replacement check against the existing experiment code

Result of `check_replace` (original model vs `field_test`): all 24 items match.

| Item | Content | Match |
|---|---|---|
| Publishers | `/motor_pwm`, `/stage/target_pos` (geometry_msgs/Point, keep last 1, reliable, volatile) | yes |
| Subscribers | `/imu/data` (Imu), `/stage/pos` (PointStamped), `/zerokey/position` (PointStamped), `/zerokey/vel` (TwistStamped), `/zerokey/orientation` (QuaternionStamped), `/zerokey/seq`·`ins_seq`·`ins_state`·`us_state` (Int32). All keep last 10, reliable, volatile, inherited sample time | yes |
| ROS 2 domain | Both models use the `ROS_DOMAIN_ID` environment variable (63) | yes |
| Solver | ode4, 0.01 s, StopTime inf, pacing on (1.0) | yes |
| Blocks | Same count per block type (36 types, wiring blocks excluded) | yes |
| Dashboard | ARM switch, ARMED lamp and 15 displays bound to the same signals | yes |
| Control code | Of all MATLAB Function / Stateflow code, only one line in `Turning_Straight_Mode` differs (I2) | yes |
| Log | runlog 222 columns, same names and order; same `run.csv` / `config.json` format | yes |
| Callbacks | InitFcn (path guard + `setup_run`); StartFcn / StopFcn as the original + rosbag | yes |
| Compile | update diagram without errors | yes |

- Check live ROS input/output on the dashboard (ZK rate, IMU rate) in the first run. The values must match those of the original model

## 7. Files

| File | Role | Versus the original |
|---|---|---|
| `field_test.slx` | Experiment model | generated by `build_field_test.m` |
| `setup_run.m` | User settings (the only file to edit) | section 9 added |
| `params_internal.m` | Internal parameters | I1, model name |
| `on_start.m`, `on_stop.m`, `save_run_log.m` | Start, stop, log | `on_stop` calls `log_index` |
| `plot_results.m`, `plot_heading.m`, `plot_zk_pf.m` | Post-run figures | same |
| `runlog_columns.m`, `runlog_fields.m` | Log column names | one line in the first |
| `zk_*.m`, `xy_pen_step.m`, `pacing_clock.m`, `dash_*`, `+bus_conv_fcns` | Functions called by the model | same |
| `pen_node/pen_logic_node.py` | Pen lift node (NUC) | same |
| `bag_start.m`, `bag_stop.m`, `bag2run.m` | Rosbag | added |
| `improved_patch.m`, `build_field_test.m` | Model generation (with I2) | added |
| `check_replace.m` | Replacement check (chapter 6) | added |
| `log_index.m`, `replay_pf.m` | Log index, position-filter replay (section 5.2) | added |

- Rebuild the model: `build_field_test` (needs the original in `../7_simulation/1_original/`)

## 8. Troubleshooting

| Symptom | Cause | Action |
|---|---|---|
| `v10 PATH GUARD` error right after Run | `setup_run` of another experiment folder is on the path | Run the preparation commands of 3.1 again |
| ZK rate 0 | `ROS_DOMAIN_ID` not set | `setenv('ROS_DOMAIN_ID','63')`, then reopen the model |
| No `[bag] ... recording` line | `U.log_bag = 0` or the ROS node could not be created | Read the warning. `run.csv` is still saved |
| Heading jumps by more than 2° during Line | I1 gains too high for the real friction | Lower PID3 in `params_internal.m` to P 4.5, I 2 |
| Large heading error at line entry after the turn | `crab_ff` does not match the wall creep | Adjust `crab_ff_deg` in `setup_run` (report chapter 8, item 6) |
