# INS2v10 experiment code (Simulink → ROS 2 → AVT-3C robot + Zaber stage)

- Author: Prof. 윤원근, Dept. of Autonomous Vehicle Systems Engineering, Chungnam National University
- Original: <https://github.com/ThaiHoaBKDN/mc-robot-ins2v9-simulink> (INS2v9, commit d57978b)
- Verification report: [../7_ins2v9_verify/README.md](../7_ins2v9_verify/README.md)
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

- `INS10_experiment.slx` is the model for real runs on the robot. It has no dynamics model
- Topics, messages, QoS, solver, dashboard and log format are the same as the existing INS2v9 experiment model (`Tracked_UGV_ZeroKey_INS2v9_20261207.slx`). You can swap the whole folder in place of the old one
- Two control improvements (I1, I2) and rosbag logging are added. The improvements were verified first with the dynamics model (report chapter 9)

## 2. Changes

| No. | What | INS2v9 | INS2v10 | In plain words |
|---|---|---|---|---|
| I1 | Yaw-rate loop PID3 gains | P 3, I 0.5 | P 6, I 3 | The robot followed turn-rate commands late because of friction; it now pushes harder so it keeps up |
| I2 | Target heading of the in-place turn | line direction | line direction + `crab_ff` 2.5° | The turn now ends at the heading the line leg wants, so the line leg does not have to turn again |
| L | Logging | `run.csv`, `config.json` | same + rosbag (on by default) | Raw sensor data and every controller signal are kept for later filter and gain tuning |

- Simulation result (with ZK noise, original → improved): first turn 2.62 → 1.00 s, Line2 centre RMS 6.9 → 4.2 mm, max 13.2 → 6.8 mm
- True pen error (2.2 mm) is dominated by ZK position noise, so controller changes alone do not reduce it

## 3. Running

### 3.1 Preparation (every time)

```matlab
cd('<...>\MC_Handover\8_ins2v10_experiment')
p = strsplit(path, pathsep); p = p(contains(p, {'zk_only_ins2v', 'ins2v9_original'})); if ~isempty(p), rmpath(p{:}); end
clear setup_run params_internal xy_pen_ctrl_step_v7
which setup_run                  % must be ...\8_ins2v10_experiment\setup_run.m
setenv('ROS_DOMAIN_ID', '63')    % without it no ROS data arrives
open_system('INS10_experiment')
```

| Step | Action |
|---|---|
| 1 | On the NUC start the ZeroKey, Xsens, motor and stage nodes; wait for the stage's "Homing done" |
| 2 | Pen node: use the TP line printed by `setup_run` as is (`pen_node/pen_logic_node.py`, `sim_version:=v9`) |
| 3 | Edit only `setup_run.m` (WP, speed, safety preset, stage, `U.log_bag`) |
| 4 | Run. Check ZK rate and IMU rate on the dashboard, keep the robot still for at least 1 s, then ARM |
| 5 | Stop at the end. Log, figures and rosbag are saved automatically |

- Path guard (InitFcn): the Run stops if `setup_run` / `params_internal` are not from this folder or an older experiment folder is on the path
- Keep `sim_version:=v9` for the pen node (stage behaviour is the same as INS2v9)

### 3.2 Settings (`setup_run.m`)

| Section | Item | Default |
|---|---|---|
| 1–8 | Same as INS2v9 (WP, position source, tag offset, speed, safety, turn, dashboard, XY stage) | same as INS2v9 |
| 9 | `U.log_bag` rosbag logging | 1 (on) |

- I1 gains are one line, `m.pid3` in `params_internal.m`. To go back: `P 3, I 0.5`
- To drop I2, use the original model, or remove the `ins10_patch` line from `build_ins10_exp.m` and rebuild

## 4. Post-run figures

- The StopFcn (`on_sim_stop_v6`) writes `run.csv` and `config.json` to `logs\YYYYMMDD_HHMMSS\` and draws the figures (same as the original)
- Redraw: `plot_final_results_v6('logs\YYYYMMDD_HHMMSS')`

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
| Controller internals | `/ins2v10/log` (Float64MultiArray, one `run.csv` row = 222 channels every 10 ms), `/ins2v10/columns` (column names), `/ins2v10/config` (config.json) |
| Read back | `bag2run('logs\...\bag')` → `logs\...\from_bag\run.csv`, `config.json`, `raw_<topic>.csv` |
| Figures | `plot_final_results_v6('logs\...\from_bag')` |
| ROS tools | also opens with `ros2 bag info logs/.../bag` (sqlite3) |
| Off | `U.log_bag = 0` |
| On failure | Warning only; the Run and the `run.csv` log continue as usual |

## 6. Replacement check against the existing experiment code

Result of `check_replace` (original model vs `INS10_experiment`): all 24 items match.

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
| `INS10_experiment.slx` | Experiment model | generated by `build_ins10_exp.m` |
| `setup_run.m` | User settings (the only file to edit) | section 9 added |
| `params_internal.m` | Internal parameters | I1, model name |
| `on_sim_start_v6.m`, `on_sim_stop_v6.m`, `save_run_log_v6.m` | Start, stop, log | same |
| `plot_final_results_v6.m`, `plot_heading_v8.m`, `plot_zk_pf_v7.m` | Post-run figures | same |
| `runlog_columns_v6.m`, `runlog_fields_v6.m` | Log column names | one line in the first |
| `zk_*.m`, `xy_pen_ctrl_step_v7.m`, `pacing_clock_v6.m`, `dash_*`, `+bus_conv_fcns` | Functions called by the model | same |
| `pen_node/pen_logic_node.py` | Pen lift node (NUC) | same |
| `ins10_bag_start.m`, `ins10_bag_stop.m`, `bag2run.m` | Rosbag | added |
| `ins10_patch.m`, `build_ins10_exp.m` | Model generation (with I2) | added |
| `check_replace.m` | Replacement check (chapter 6) | added |

- Rebuild the model: `build_ins10_exp` (needs the original in `../7_ins2v9_verify/ins2v9_original/`)

## 8. Troubleshooting

| Symptom | Cause | Action |
|---|---|---|
| `INS2v10 PATH GUARD` error right after Run | `setup_run` of another experiment folder is on the path | Run the preparation commands of 3.1 again |
| ZK rate 0 | `ROS_DOMAIN_ID` not set | `setenv('ROS_DOMAIN_ID','63')`, then reopen the model |
| No `[bag] ... recording` line | `U.log_bag = 0` or the ROS node could not be created | Read the warning. `run.csv` is still saved |
| Heading jumps by more than 2° during Line | I1 gains too high for the real friction | Lower PID3 in `params_internal.m` to P 4.5, I 2 |
| Large heading error at line entry after the turn | `crab_ff` does not match the wall creep | Adjust `crab_ff_deg` in `setup_run` (report chapter 8, item 6) |
