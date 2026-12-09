# v9 Controller Verification (v9 Controller → AVT-3C Dynamics + Zaber Stage Closed Loop)

- Author: Prof. 윤원근, Dept. of Autonomous Vehicle Systems Engineering, Chungnam National University
- Verification target: <https://github.com/ThaiHoaBKDN/mc-robot-ins2v9-simulink> (commit d57978b, `Tracked_UGV_ZeroKey_INS2v9_20261207.slx`)
- Reference for comparison: AVT3C-XY-Stage-Pen (`MC_Handover/5_XY스테이지`)
- Improved version: v10 (simulation `3_improved/`, experiment `../8_experiment/`)
- 한국어: [README_KO.md](README_KO.md)

![Closed-loop model](2_baseline/1_img/base_sim.png)

*Figure 1. Closed-loop model `base_sim` (left to right: v9 controller, robot and stage plant, sensors)*

## Quick access

| What | File |
|---|---|
| Original v9 simulation video (2x / real time) | [7_videos/base_live_view.mp4](7_videos/base_live_view.mp4), [7_videos/base_live_view_1x.mp4](7_videos/base_live_view_1x.mp4) |
| Improved v10 simulation video | [7_videos/improved_live_view.mp4](7_videos/improved_live_view.mp4) |
| v10 algorithm slides (PPT / PDF) | [8_slides/v10_Algorithm_MathType.pptx](8_slides/v10_Algorithm_MathType.pptx), [8_slides/v10_Algorithm_MathType.pdf](8_slides/v10_Algorithm_MathType.pdf) |
| v10 algorithm slides, English (PPT / PDF) | [8_slides/v10_Algorithm_MathType_EN.pptx](8_slides/v10_Algorithm_MathType_EN.pptx), [8_slides/v10_Algorithm_MathType_EN.pdf](8_slides/v10_Algorithm_MathType_EN.pdf) |
| Experiment-simulation sync video (local only, not in the repository) | `7_videos/sim_vs_exp_sync.mp4` |

## Contents

0. [Summary](#0-summary)
1. [Overview](#1-overview)
2. [Differences from 5_XY](#2-differences-from-5_xy)
3. [Closed-Loop Model Structure](#3-closed-loop-model-structure)
4. [Baseline Run Results](#4-baseline-run-results)
5. [Assessment of Experimental Results](#5-assessment-of-experimental-results)
6. [Causes by Symptom](#6-causes-by-symptom)
7. [Factor Isolation Experiments](#7-factor-isolation-experiments)
8. [Improvement Recommendations](#8-improvement-recommendations)
9. [Simulation Verification of Improved Version v10](#9-simulation-verification-of-improved-version-ins2v10)
10. [Experiment Code (8_experiment)](#10-experiment-code-8_experiment)
11. [Running](#11-running)
12. [Open Items](#12-open-items)

## 0. Summary

| Question | Answer |
|---|---|
| Why heading is off right after start | Turn pulses near the static-friction threshold, so the first few produce no rotation; turn target (line direction) differs from line-tracking target (line direction + `crab_ff` 2.5°), so the robot must turn again immediately on line entry |
| Why WP1 is overshot | Start → WP1 only 0.25 m, ending before the line law converges; WP switching checks only longitudinal distance (15 mm). Switch to the next segment beside WP1, about 14 mm before it |
| Experimental pen error 0.57 mm | Computed from the controller's own estimated position. Not the actual line error (simulation: 2.22 mm actual at 0.47 mm estimated) |
| Improvement (v10) | I1 yaw-rate loop gains P 3 → 6, I 0.5 → 3 (settings). I2 `crab_ff` included in turn target (one line of code). rosbag recording added (on by default) |
| Improvement effect (simulation, with ZK noise) | First turn 2.62 s → 1.00 s (no unnecessary turn), Line2 center RMS 6.9 → 4.2 mm, max 13.2 → 6.8 mm. Actual pen RMS unchanged at 2.2 mm (dominated by ZK noise) |
| Experiment code | `../8_experiment/field_test.slx` replaces the existing experiment model as is (24 items match: topics, messages, QoS, solver, dashboard, log columns) |
| Simulink cleanup | Direct lines instead of tags wherever possible, no line over a block (`check_cross` 0), equation card at the top-left of every improved controller box |

## 1. Overview

### 1.1 Purpose

- Closed-loop verification of the v9 controller (v9), unmodified, connected to the 5_XY tracked robot and stage dynamics
- Identification of causes of two symptoms reported in experiments (2026-12-04, 12-08)
    - Heading not settling immediately during in-place turn right after start
    - WP1 passed without being hit exactly
- Assessment of the meaning of the experimental plots (pen error RMS 0.57 mm, etc.)

### 1.2 Principles

| Item | Handling |
|---|---|
| v9 algorithm (equations, gains, state machine) | No change. 9 original subsystems copied as is |
| Changes made | Only ROS I/O blocks replaced with simulation signals, continuous Clock → Digital Clock, Transport Delay → discrete Delay (identical results confirmed) |
| Original archive | `1_original/` (original repository cloned as is, no modification) |
| Model generation | `build_base.m` generates all blocks, lines, annotations (no hand drawing) |
| Improved version | Only 2 improvements overlaid on the original controller (one line in `improved_patch.m`, 2 PID3 gains). All other computation identical |
| Layout | `5_tools/tidy_all.m` (per box: local tags back to lines, one selector per run of ports, column layout, straight lines), `compact_logging.m` (Logging: 5 selectors). 222-channel logs identical before and after (difference 0) |

### 1.3 Folder Structure

| Folder | Meaning | Main files |
|---|---|---|
| `7_simulation/` | Original v9 verification and improved-version simulation (this document) | `README_KO.md`, `README.md` |
| `7_simulation/1_original/` | Original repository source (commit d57978b). Read-only for the builder. Not included in the repository; obtained via link | `Tracked_UGV_ZeroKey_INS2v9_20261207.slx` etc. |
| `7_simulation/2_baseline/` | Original controller (v9) + dynamics closed loop | `build_base.m`, `sim_setup.m`, `base_compare.m`, `sim_metrics.m`, `sim_runlog.m`, `sim_plot.m`, `sim_animate.m`, `sim_record.m` |
| `7_simulation/3_improved/` | Improved controller (v10) + same dynamics closed loop, performance comparison with original | `build_improved.m`, `improved_patch.m`, `improved_setup.m`, `improved_compare.m` |
| `7_simulation/5_tools/` | Layout, check and figure tools | `tidy_all.m`, `row_layout.m` (rows, left to right, tags at the ports), `rename_ids.m`, `check_cross.m`, `export_diagram.m` etc. |
| `7_simulation/4_algorithms/` | Equations and pseudocode of every v10 box | `make_cards.py` -> `1_cards/<box>.png` (shown in each box) |
| `7_simulation/6_cad/` | Robot STL for video | `AVT-3C.stl` |
| `7_simulation/7_videos/` | All videos | `base_live_view.mp4`, `base_live_view_1x.mp4`, `improved_live_view.mp4` |
| `7_simulation/8_slides/` | Slides | `v10_Algorithm_MathType.pptx` / `.pdf`, `v10_Algorithm_MathType_EN.pptx` / `.pdf` (English) |
| `8_experiment/` | Experiment code (no dynamics, ROS 2 hardware). Direct replacement of the existing experiment folder | `field_test.slx`, `setup_run.m`, `plot_results.m`, `README.md` |

- Each folder: figures in `1_img/`, results (.mat) in `2_logs/`. Videos are in `7_videos/`, slides in `8_slides/`

## 2. Differences from 5_XY

### 2.1 Coordinates and Sensors

| Item | 5_XY (reference) | v9 |
|---|---|---|
| Wall coordinates | $x$ right, $y$ up, $\psi$ counterclockwise from $x$ | $p_1$ up, $p_2$ left, $\psi_h$ from $p_1$ toward $p_2$ |
| Transformation | — | $p_1 = y$, $p_2 = -x$, $\psi_h = \psi - 90^{\circ}$ |
| Position source | ZeroKey position (raw) | Complementary filter `PF_filter` of ZeroKey position + velocity ($\tau$ = 4 s) |
| Heading source | Xsens IMU yaw (relative, start heading added) | ZeroKey attitude quaternion (`heading_src = 'zk'`, absolute + `zk_abs` correction 2.821°) |
| Kalman filter | None | None. `PF_filter` is a first-order complementary filter (steady-state error = $\tau$ × ZK velocity bias) |
| Tag offset | $r_{tag} = (-0.08,\ 0.06)$ m | `tag_offset` = (0.164, −0.001) m [fwd left] |
| Pen offset | $d$ (relative to stage center) | `r_pen0` = (0.0247, 0.0020) m, "not verified" per comment |

### 2.2 Mission and Control

| Item | 5_XY | v9 |
|---|---|---|
| Mission | Goto_Start → Turning → Line → Stop (1 line) | Wait_Ready → Goto → (Turning → Line) × number of segments → Stop. 2–20 WPs |
| Path (baseline run) | One 1.2 m horizontal line | Start(1.25) → WP1(1.00) 0.25 m, WP1 → WP2(−1.50) 2.5 m |
| Line speed | 0.03 m/s | 0.15 m/s (`v_max_run`) |
| Line law | Kanayama type $v_c = v_r\cos e_\theta + k_x e_x$, $\omega_c = k_y e_y + k_\psi\sin e_\theta$ (0.3, 5.0, 1.4) | 'traj' time-based rabbit. Same form, $K_x$ 0.8, $K_y$ 2, $K_\theta$ 3, rabbit moves at $v_{ref}$ from segment entry time |
| Crab compensation | None (absorbed by stage) | `crab_ff` = 2.5° feedforward |
| In-place turn | Continuous $\omega_c$, ends when error within 1° held for 1 s | Pulse control `turn_ctrl`: kick for \|e\| > 15°, 205 µs pulses below, increased up to 250 µs if ineffective. End = 1 s elapsed && (\|e\| < 2° && \|r\| < 2°/s) held 0.3 s |
| WP switching | Stop at line end (B + 40 mm) | Longitudinal remaining distance `s_rem` < 0.015 m (no lateral error check. Differs from 0.03 m in params comment) |
| PWM | `calc_pwm` ratio conversion (internal PI in version 2) | Direction-dependent deadband compensation 60/45/60/55 µs + speed loop `Speed_Loop` |
| Margin before/after line | 60 mm before, 40 mm after | None (WP is the segment end) |

### 2.3 Stage and Pen

| Item | 5_XY | v9 |
|---|---|---|
| Stage center $s_c$ | 50.8 mm (stroke 101.6 mm) | 25.4 mm (stroke 50.8 mm, command range 0–50 mm) |
| Command | $s^{\star} = s_c + 1000\thinspace R^{\top}(\hat\psi)(p^{\star} - \hat p) - \ldots$ | `xy_pen_step`: same inverse kinematics + range limit + rate limit 30 mm/s |
| Pen-active segment | Entire Line (evaluated between A–B) | `xy_first_wp` = 2: WP1 → WP2 segment only. Stage fixed at center for Start → WP1 |
| Publication | `/stage/target_pos` | `/stage/target_pos` 20 Hz (when `xy.enable` = 1) |
| Pen lift | None (evaluation only) | `pen_node/pen_logic_node.py` publishes `/pen/cmd` |
| Zaber driver node | `3_robot_code/zaber_stage_node.py` | Not in repository. 5_XY node used as is |

### 2.4 Simulink Structure

| Item | 5_XY | Original | This folder (cleaned) |
|---|---|---|---|
| Generation | Builder script | Hand-edited | `build_base.m` |
| Top level | Controller, plant, sensors left → right | Controller + dashboard + ROS blocks | Controller → robot/stage → sensors, Goto tags |
| Controller internals | Subsystems by role | 9 subsystems + Logging, connected through a single SYS_BUS | 9 boxes in one column, SYS_BUS drawn as lines; tags only for the box outputs that form SYS_BUS |
| Logging | — | 12 Bus Selectors cross-wired into 188 RL_Mux inputs | 5 Bus Selectors, one per run of inputs, outputs at the Mux port heights |
| Subsystem internals | — | Hand placement | Column layout: local Goto/From replaced by lines, one Bus Selector per run of adjacent ports, tags only for feedback and lines spanning more than 3 columns |
| Lines over blocks (`check_cross`) | — | — | 0 in every model (Goto/From in the improved model: Speed_Loop, Guards, Line_Tracking, ROS_IO 0) |

![Cleaned v9 controller](2_baseline/1_img/base_sim__Controller.png)

*Figure 2. Controller internals (9 original subsystems, no computation changes)*

![Cleaned Line_Tracking](3_improved/1_img/improved_sim__Controller__Line_Tracking.png)

*Figure 2a. Example of subsystem internals (Line_Tracking). All lines horizontal or vertical*

## 3. Closed-Loop Model Structure

### 3.1 Blocks

| Block | Content | Source |
|---|---|---|
| Controller | v9 9 subsystems (ROS_IO, ZK_Input_PF, Guards, Mission_Chart, Line_Tracking, Turn_Control, Speed_Loop, PWM_Out, XY_PenCtrl), 10 ms | Original |
| RobotPlant | 5_XY tracked robot dynamics + augmentations below | 5_XY |
| StagePlant | Zaber 2-axis position servo | 5_XY |
| Sensors | ZeroKey (20 Hz, 50 ms delay, incl. attitude quaternion and velocity), Xsens, stage encoder → bundled in v9 `BC_ros` 32-input order | New |
| PenTrace · Logging | Pen and center positions recorded in v9 coordinates, error computation | New |

### 3.2 Plant Augmentations [measurement required]

v9 pulse turning operates near static friction, so the following additions to the 5_XY plant are required to reproduce experimental behavior. Values are estimates.

| Augmentation | Equation / value | Without it |
|---|---|---|
| Motor force limit | $F_{lim} = F_{stall}\min(1,\ u/P_e)$, $F_{hold}$ = 150 N inside deadband, $F_{stall}$ = 100 N | About 5° rotation per pulse, Turning never ends |
| Tracking-mode anti-windup for speed PI | `TrackingMode`, $K_t$ = 150 | Integrator keeps pushing rotation after pulse |
| Neutral track stop | Target speed 0 for track with zero command | Delay ramp sustains rotation after pulse |
| Yaw static friction (Karnopp) | $M_s = \mu_{ts} N l/4$, $\mu_{ts}$ = 0.52 | Rotation continues as if sliding |
| Lateral creep | `slip_k` = 0.04 | crab_ff 2.5° becomes overcompensation |
| Integration step | 0.5 ms (ode4) | At 0.01 s, friction tanh numerically stiff, Line2 oscillation |

### 3.3 ZeroKey Model

| Item | Value | Remarks |
|---|---|---|
| Update / delay | 20 Hz, 50 ms | Same format as v9 log timestamps |
| Position noise | Sawtooth (6 mm/s drift, reset every 1–2 s) + 1 mm white | Shape measured in 5_XY. White-only case also compared |
| Velocity | Difference of delayed true position + 3 mm/s noise (+ optional bias) | Creep must be included in velocity for PF to be correct |
| Attitude | $\psi_h$ − `zk_abs`, noise 0.05° | At 0.3°, yaw-rate noise ±8°/s prevents Turning end condition from being met |

## 4. Baseline Run Results

![Baseline run](2_baseline/1_img/base_result.png)

*Figure 3. Baseline run. Path, heading, mode, cross-track error (center and pen, actual and estimated), stage*

| Item | Simulation | Experiment | Assessment |
|---|---|---|---|
| First in-place turn | 5 pulses (205 → 250 µs), 2.62 s, end heading −92.0° (target −90°) | 9 pulses | Same phenomenon reproduced |
| Line1 center cross-track RMS | 4.1 mm | — | No convergence within 0.25 m |
| WP1 switching point (center) | Lateral −5.2 mm, longitudinal −14.3 mm (switch 14 mm before) | Lateral about −6 mm | Same phenomenon reproduced |
| Line2 center RMS | 6.9 mm | 6.46 mm | Match |
| Line2 pen RMS, controller estimate | 0.47 mm | 0.57 mm | Match |
| Line2 pen RMS, actual | 2.22 mm (max 6.2) | Not measured | About 4.7 times the estimate |

- Identical results confirmed for models before and after cleanup (computation preserved)
- Video: [7_videos/base_live_view.mp4](7_videos/base_live_view.mp4) (34.1 s, STL 3D view + error plots)

![Video frame](2_baseline/1_img/base_live_frame.png)

*Figure 4. Video frame (during Line2)*

## 5. Assessment of Experimental Results

### 5.1 Experimental Material

| Experimental material | Content | Assessment |
|---|---|---|
| Plots (`plot_results` R1–R11) | 2026-12-08 run, 30 s | Sections 5.2–5.4 |
| Video (31.9 s) | Robot starts on the left and follows the white line to the right | Resolution too low for mm-level assessment. Intermittent rotation right after start consistent with pulse turning |
| `좌표측정_2026-12-04.pptx` | Measurement of tag, pen, stage origin | Basis for `tag_offset`, `r_pen0`, stage center 25.4 mm |
| `어셈블리3.STEP` | Robot assembly | Part names and coordinates not extracted. PPT values used |
| `3_rosbag_log.zip` | 2026-08-13 rosbag | Unrelated to this experiment |

### 5.2 Plotting Code (`plot_results.m`)

| Item | Code | Meaning |
|---|---|---|
| Data | Only `run.csv`, `config.json` used | Controller log as is |
| Center position | Controller position `p_hat` − `R(psi)·tag_offset` | PF output. Raw ZK shown only as gray dots |
| Pen position | `p_hat + R(psi)·(r_pen0 − tag_offset + (stage_pos − 25.4)/1000)` | Computed with the same `p_hat`, `psi`, `r_pen0` used by the controller |
| Pen error | Perpendicular distance of the above pen position from the WP line | Indicator only of whether the stage followed its command. `p_hat` error, `psi` error, `r_pen0` error not included |
| Statistics (R4) | Mean, std, RMS, ±5 mm and ±1.5 mm ratios | Pen 100 % within ±5 mm holds automatically for the above reason |

- Conclusion: pen RMS 0.57 mm is not the accuracy of the actual line. In simulation, 2.22 mm actual at 0.47 mm estimated by the same method
- Recommendation: label as "estimated pen (self-consistent)" in plots, measure the actual line separately

### 5.3 Observations from Logs

| Segment | Observation (experimental plots) | Interpretation |
|---|---|---|
| Turning 1 (2.0–7.1 s) | 9 W pulses, PWM increased 1705 → 1750 µs. During first 6 pulses (2–5.3 s) heading unchanged at −87.7°, both ZK and Xsens ω at 0 | Static friction not overcome even at maximum pulse 250 µs. Movement from 7th pulse, 6° rotation in 1.3 s |
| Turning 1 end | Target −92.0°, ended at actual −93.8° (error 1.8° < 2°) | Ended after intermittent breakaway with 1.8° overshoot |
| Line 1 entry (7.1 s) | Reference $\psi_d$ = −89.4°, immediate heading error +4° | Turning target is line direction (−92°), Line requires line direction + `crab_ff` 2.5°. Line turns the heading set by Turning back by 4° |
| Line 1 (7.1–11.2 s) | Large steering with PWM left 1700 / right 1270, center error +16 → −6 mm, 4.1 s for 0.25 m | No convergence within 0.25 m. Center −6 mm at WP1 switching |
| Turning 2 (11.2–12.2 s) | Target −90°, ended without pulses | Already within 2°, immediate end. Error +1.2° at Line 2 entry, again due to 2.5° crab difference |
| Line 2 (12.2–28.9 s) | 13–19 s: ω_cmd ≈ −0.1 rad/s while ZK and Xsens ω ≈ 0, ω error −0.1 rad/s for 6 s. W stays at −0.05 | Weak yaw-rate inner loop (PID3). Input scale 0.1443 × P 3 = 0.43, I 0.5 × 0.1443 = 0.07 s⁻¹ → about 7 s to raise W by 0.05 |
| Line 2 center error | −7 → −13 (14 s) → +6 (20 s) → −5.5 mm (26 s), period about 12 s, RMS 6.46 mm | Outer line law overdamped (poles −0.1, −2.9) but actual response oscillates. Result of phase lag added by the slow inner integrator |
| ZK status (R1) | pf 43 ratio 96.3 %, 10 dropouts, longest 0.15 s | ZK reception normal |
| ZK raw vs `p_hat` (R1, R11c) | In Line 1, raw $p_1$ 10–15 mm below `p_hat` for 2.5 s; in Line 2, sawtooth reset of about 5 mm every 1–2 s | PF ($\tau$ = 4 s) trusts ZK velocity more, diverging from raw position. Which is correct cannot be determined from logs alone → actual line measurement required |
| ZK − Xsens heading (R5d) | Within ±0.3° (momentarily 1° during turns) | ZK quaternion heading reliable |

### 5.4 Comparison with Simulation

| Phenomenon | Experiment | Simulation (baseline) |
|---|---|---|
| Number of first-turn pulses | 9 | 5 |
| Turn end error | −1.8° (overshoot) | −2.0° |
| Line 1 entry heading error | +4° | Reproduced (crab_ff difference) |
| WP1 switching center cross-track error | About −6 mm | −5.2 mm |
| Line 2 center RMS | 6.46 mm | 6.9 mm |
| Line 2 ω tracking failure interval | 13–19 s | Partially reproduced (1–2 s long) |
| Estimated pen RMS | 0.57 mm | 0.47 mm (actual 2.22 mm) |

- Static friction threshold higher in experiment than in simulation ($\mu_{ts}$ increase required, [measurement required])

### 5.5 Raw Logs (2026-11-29, INS2v3)

- Raw logs (`run.csv`) of the 12-08 run not delivered. Only raw logs on the same PC: 33 runs of 11-29 in `MC_Handover/2_zk_only_ins2v3/logs`
- Model `INS2v3_ZKonly`, PID3 gains same as v9 (P 3, I 0.5, output ±0.5)
- Criterion: $\omega$ = `w_cmd`/0.1443, actual $\omega$ = difference of 0.5 s moving average of ZK heading, Line mode only

| Item | Mean of 33 runs | Range |
|---|---|---|
| Line time | 42.0 s | — |
| $\omega_{cmd}$ RMS | 0.212 rad/s | — |
| Actual $\omega$ RMS | 0.088 rad/s | — |
| Time fraction with $\lvert\omega_{cmd}\rvert$ > 0.05 and $\lvert\omega\rvert$ < 0.25 $\lvert\omega_{cmd}\rvert$ | 39.9 % | 17.0–58.7 % |
| Longest duration of the above intervals | Median 2.8 s | Max 6.4 s |
| Turning time (reference) | 21.8 s | 13.5–29.1 s (about 5 s for v9) |

- Failure to follow yaw-rate command recurs regardless of version → same cause as the 13–19 s interval in the 12-08 plots
- In-place turning greatly improved from INS2v3 → v9 (22 s → 5 s)

### 5.6 Yaw-Rate Loop Gain Test (Simulation)

![PID3 gain comparison](2_baseline/1_img/pid3_compare.png)

*Figure 5. PID3 gain comparison on Line WP1 → WP2 (gray baseline, navy P 6 · I 3)*

| Case | Turn | Line1 center RMS | WP1 lateral | Pen actual RMS / max | Line2 center RMS / max |
|---|---|---|---|---|---|
| Baseline P 3, I 0.5 | 2.62 s | 4.1 | −5.2 | 2.22 / 6.19 | 6.9 / 13.2 |
| I 2 | 2.62 s | 4.6 | −5.7 | 1.29 / 3.54 | 11.6 / 15.8 |
| P 6, I 3 | 2.62 s | 3.5 | −5.4 | 1.14 / 4.07 | 4.6 / 11.3 |

- Units mm. Gains only changed (algorithm identical)
- P 6 · I 3: actual pen RMS reduced 49 %, center RMS reduced 33 %
- Same case: single 2° heading jump 2.8 s after entry (stick-slip at the moment static friction is overcome). This jump to be checked in hardware tests
- Plant yaw friction values are estimates; conclusion drawn on direction (strengthening the inner loop is beneficial) rather than quantitative values

## 6. Causes by Symptom

### 6.1 Heading Right After Start

| Cause | Evidence |
|---|---|
| Pulse size 205 µs near the static-friction threshold | First few pulses produce almost no rotation; after "no effect" decisions, pulse grows to 250 µs and breaks away at once |
| End condition allows 2° | Up to 2° heading error remains at end (baseline run −2.0°). This error carries into Line1 cross-track error |
| Sensitivity to ZeroKey heading noise | Rate condition \|r\| < 2°/s evaluated by differencing the ZK quaternion, so large heading noise delays the end |

### 6.2 WP1 Passing

| Cause | Evidence |
|---|---|
| Slow pole of the line law | Linearization $\lambda^2 + K_\theta\lambda + v_{ref}K_y = \lambda^2 + 3\lambda + 0.3$ → slow root −0.104 s⁻¹ (time constant 9.6 s, travel 1.4 m). Start → WP1 only 0.25 m, so cross-track error remaining after the turn is not reduced |
| Switching condition longitudinal only | `dist_to_WP2` = `s_rem` < 0.015 m. Lateral error not checked, so switching occurs 14 mm before WP1 even with 5 mm lateral offset |
| Mismatch between Turning target and Line reference heading | Turning requires line direction, Line requires line direction + `crab_ff` 2.5°. In experiment, heading error +4° immediately on Line 1 entry |
| Weak yaw-rate inner loop | PID3 effective gains P 0.43, I 0.07 s⁻¹. Repeated intervals of failure to follow ω command in experiment and raw logs (Sections 5.3, 5.5) |
| Time-based rabbit | Rabbit is ahead by the delay incurred in turning, pulling the robot longitudinally |

- Conclusion: WP1 is not "overshot"; the robot passes beside WP1 and switches to the next segment slightly before it
- Same phenomenon in all comparison cases (Section 7)

## 7. Factor Isolation Experiments

`base_compare.m` 12 cases, one factor changed at a time. Units mm.

| Case | Change | Pen actual RMS | Pen estimated RMS | Line2 center RMS | Remarks |
|---|---|---|---|---|---|
| base | Baseline | 2.22 | 0.47 | 6.9 | Turn 2.62 s, WP1 lateral −5.2 |
| noise0 | ZeroKey noise 0 | 0.76 | 0.21 | — | Most of the actual error is ZK noise |
| white | White instead of sawtooth | 0.86 | — | — | Sawtooth worse |
| vbias | ZK velocity bias −2 mm/s | 7.2 | 0.82 | — | PF error = $\tau$ × bias = 8 mm. Estimate still small |
| stick0 | No yaw static friction | 2.27 | — | 2.1 | Smaller turn error, WP1 lateral +0.4, Line1 0.4 |
| slip0 | No creep | 22 | — | 41 | crab_ff overcompensation, stage out of range 69 % |
| crab0 | crab_ff = 0 | 15.2 | — | 40 | Stage out of range 81 % |
| penY | Pen offset lateral +1.5 mm error | 2.47 | — | — | Lateral error added directly |
| penX | Pen offset longitudinal error | No effect | — | — | |
| pftau2 | PF $\tau$ = 2 s | 2.95 | — | — | Worse |
| ky4 | $K_y$ = 4 | 2.23 | — | — | No change |
| pulse250 | Pulses start at 250 µs | 2.81 | — | 20.9 | Turn faster at 1.27 s, but WP1 lateral −8.9, out of range 29 % |

- Estimated pen RMS 1 mm or less in all cases; does not reflect the magnitude of the actual error
- `crab_ff` effective only when matched to wall creep. With different creep, error increases tenfold
- No improvement from changing gains, filter, or pulses alone

## 8. Improvement Recommendations

Ordered by evidence confirmed in experimental plots, raw logs, and simulation. Priority based on effect and strength of evidence.

| Order | Item | Evidence | Method | Expected |
|---|---|---|---|---|
| 1 | Correct pen metric labeling | Section 5.2. Pen error computed from the controller's own `p_hat` | Label "estimated pen (self-consistent)" in plots, measure the line drawn on the wall with ruler and photos | Actual performance established (simulation: estimated 0.47 → actual 2.22 mm) |
| 2 | Strengthen yaw-rate inner loop (gains) | Section 5.3 13–19 s, Section 5.5 40 % tracking failure averaged over 33 runs, Section 5.6 | Step-wise testing starting from `prm.pid3` P 3 → 6, I 0.5 → 3. Input scale 0.1443 reduces effective gain to 1/7 | Reduced Line2 center oscillation, reduced actual pen error (simulation −49 %) |
| 3 | Include `crab_ff` in Turning target [algorithm change] | Section 5.3. After turning to −92°, Line requires −89.4° → 4° error immediately on entry | Turning target heading = line direction + `crab_ff` | Line 1 entry error 4° → 2° or less, reduced WP1 cross-track error |
| 4 | Turn pulse start value | Section 5.3. No rotation during first 6 pulses (3.3 s), failure even at 250 µs limit | Measure PWM at which rotation starts from standstill, set `turn_ctrl_prm(11)` start value and upper limit | Turn time 5 s → about 2 s, less intermittency |
| 5 | ZeroKey velocity bias and PF | Section 5.3. 10–15 mm difference between raw position and `p_hat` in Line 1. Section 7 vbias case | Compute mean `zk_vel` at standstill from logs (1 mm/s → PF error 4 mm) | Main cause of actual error identified |
| 6 | `crab_ff` calibration | Section 7 slip0 and crab0 (tenfold error) | Drive a straight line without pen, measure difference between heading and travel direction, then set | Prevent stage out-of-range |
| 7 | `r_pen0` verification | Original comment "not verified", Section 7 penY | Measure pen point and tag position with stage at center | Remove lateral bias |
| 8 | Start → WP1 distance | Section 6.2. 0.25 m is 1/6 of the line-law time constant | Extend to 1 m or more, or add a margin segment before WP1 | Reduced WP1 cross-track error |
| 9 | WP switching condition [algorithm change] | Section 6.2. Longitudinal-only decision, switching 14 mm before WP1 | Longitudinal + cross-track condition, or switching distance 0.015 → 0 | Exact WP1 passage |

- 2, 4–8: parameter/setting changes only. 3, 9: algorithm changes
- 2 and 3 applied in v10 (Section 9). 9 (WP switching condition) not applied due to small effect in simulation
- 1 (pen metric): plotting code unchanged; raw ZK positions and stage positions retained via rosbag recording to allow post-hoc comparison
- Plant augmentation values (Section 3.2) not used for quantitative conclusions until measured. For trend comparison only
- Items 2, 4, 5 quantitatively verifiable if raw logs `run.csv`, `config.json`, `bag` are received together from the next experiment

## 9. Simulation Verification of Improved Version v10

### 9.1 Changes

| No. | What | Original (v9) | Improved (v10) | Location |
|---|---|---|---|---|
| I1 | Yaw-rate loop (PID3) gains | P 3, I 0.5 | P 6, I 3 | `params_internal.m` (experiment), `improved_setup.m` (simulation) |
| I2 | In-place turn target heading | Line direction | Line direction + `crab_ff` (2.5°) | One line in `Turn_Control/Turning_Straight_Mode` (`improved_patch.m`) |
| L | Recording | `run.csv` + `config.json` | Same as left + rosbag (12 raw topics + 222 channels + settings). Toggled by `U.log_bag`, on by default | `bag_start.m`, `bag_stop.m`, `bag2run.m` |

- Plain explanation
    - I1: robot previously lagged behind a "turn this much" command due to floor friction; now pushes harder
    - I2: heading set during turning and heading desired during line tracking differed by 2.5°, causing a re-turn right after line start; now aligned to the same heading from the outset
    - L: all raw sensor values and controller internal values saved at every experiment, allowing later re-tuning of filters and gains

### 9.2 Original vs Improved Performance (Same Dynamics Model)

![Original vs improved](3_improved/1_img/v10_vs_v9.png)

*Figure 6. Original v9 (gray) vs improved v10 (navy), with ZK sawtooth noise. Top: Line2 center cross-track error, middle: actual pen cross-track error, bottom: start heading*

| Case | First turn time | Heading at turn end | Line1 center RMS | WP1 switching cross-track error | Pen actual RMS / max | Line2 center RMS / max |
|---|---|---|---|---|---|---|
| Original v9 | 2.62 s | −92.0° | 4.1 | −5.2 | 2.22 / 6.19 | 6.9 / 13.2 |
| I1 only | 2.62 s | −92.0° | 3.5 | −5.4 | 1.14 / 4.07 | 4.6 / 11.3 |
| Improved v10 (I1 + I2) | 1.00 s | −87.7° | 4.6 | +5.3 | 2.29 / 8.17 | 4.2 / 6.8 |
| Original v9, ZK noise 0 | 2.62 s | −92.0° | 4.0 | −5.1 | 0.76 / 2.55 | 7.7 / 14.4 |
| Improved v10, ZK noise 0 | 1.00 s | −87.7° | 4.6 | +5.3 | 0.77 / 8.17 | 3.4 / 5.7 |

- Units mm (except time and angle). `improved_compare.m`, `3_improved/2_logs/compare10.mat`
- Assessment
    - First turn: start heading −87.7° within 2° of the new target −87.5°, so direct line entry without turning (original: 5 pulses turning to −92°, then 4° turned back on the line)
    - Line2 center: RMS reduced 40 %, max reduced 49 %. Oscillation (original −13 mm trough) eliminated
    - Actual pen RMS: unchanged at 2.2 mm. Also unchanged with zero noise, 0.76 vs 0.77 → most of the pen error is ZK position noise, not reduced by controller improvements
    - Pen max 8.2 mm: transient during first 0.4 s of Line2. Time for the stage, waiting at center, to move at 30 mm/s (−4 mm at Line2 start also in experimental plots). Not changed, since moving the stage in advance would lower the pen during the turn
    - WP1 switching cross-track error: same magnitude 5 mm, sign reversed only. Caused by the short 0.25 m Start → WP1 (Section 8, item 8); resolved by path settings
- Identical results confirmed before and after cleanup and before and after build (222 channels, max difference 0)

- Video: [7_videos/improved_live_view.mp4](7_videos/improved_live_view.mp4) (33.3 s simulation, STL 3D view + error plots, `sim_record([], f, 'improved_setup', 'improved_sim')`)

![Improved video frame](3_improved/1_img/v10_live_frame.png)

*Figure 7. Improved v10 video frame (t = 23.9 s, Line2 pen down)*

## 10. Experiment Code (8_experiment)

### 10.1 Structure

- 19 .m files of the original experiment folder (`1_original`) copied as is, with only the following changes

| File | Change |
|---|---|
| `field_test.slx` | Generated from the original model by `build_field_test.m`. I2 one line, line cleanup, callbacks (rosbag) |
| `params_internal.m` | I1 (PID3 P 6, I 3), model name |
| `setup_run.m` | `U.note = 'v10'`, `U.log_bag = 1` added in section 9 |
| `runlog_columns.m` | One line so that the same column names are read after Logging cleanup |
| Added | `bag_start.m`, `bag_stop.m`, `bag2run.m`, `improved_patch.m`, `build_field_test.m`, `check_replace.m` |

- Post-experiment plots (`plot_results.m`, `plot_heading.m`, `plot_zk_pf.m`) retained as is. Run automatically by StopFcn

### 10.2 Replaceability Check (`check_replace.m`)

| Item | Original | field_test | Match |
|---|---|---|---|
| Publish `/motor_pwm` | geometry_msgs/Point, QoS keep last 1 reliable volatile | Same | Yes |
| Publish `/stage/target_pos` | geometry_msgs/Point, same QoS | Same | Yes |
| Subscribe `/imu/data` | sensor_msgs/Imu, QoS keep last 10 reliable volatile | Same | Yes |
| Subscribe `/stage/pos` | geometry_msgs/PointStamped | Same | Yes |
| Subscribe `/zerokey/position`, `/zerokey/vel`, `/zerokey/orientation` | PointStamped, TwistStamped, QuaternionStamped | Same | Yes |
| Subscribe `/zerokey/seq`, `/zerokey/ins_seq`, `/zerokey/ins_state`, `/zerokey/us_state` | std_msgs/Int32 | Same | Yes |
| ROS 2 domain | MATLAB environment (`ROS_DOMAIN_ID`) | Same. rosbag node uses the same value (63 if unset) | Yes |
| Solver | ode4, 0.01 s, StopTime inf, pacing on 1.0 | Same | Yes |
| Block count by type (excluding Goto/From/Bus Selector/Terminator) | 36 types | Same | Yes |
| Dashboard connections (ARM, lamps, 15 displays) | | Same | Yes |
| Chart and MATLAB Function code | | Only one line in `Turning_Straight_Mode` differs (I2) | Yes |
| runlog columns | 222 | Same names and order | Yes |
| StartFcn / StopFcn | `on_start` / `on_stop` | Same + `bag_start` / `bag_stop` | Yes |
| InitFcn | Path check + `setup_run` | Same (model name only) | Yes |
| Compile (update diagram) | | No errors | Yes |
| `/pen/cmd` | Published by pen_node (outside the model) | Same. Recorded in rosbag | Yes |

- All 24 automatic checks match. Hardware ROS connection test to be confirmed during the experiment

### 10.3 rosbag Recording

| Item | Content |
|---|---|
| On/off | `setup_run.m` section 9 `U.log_bag = 1` (default) / 0 |
| Location | `logs\YYYYMMDD_HHMMSS\bag` (next to run.csv) |
| Raw topics (receive time) | 7 ZeroKey topics, `/imu/data`, `/stage/pos`, `/stage/target_pos`, `/motor_pwm`, `/pen/cmd` |
| Controller internals | `/ins2v10/log` (Float64MultiArray, 222 channels every 10 ms), `/ins2v10/columns`, `/ins2v10/config` |
| Reading back | `bag2run('logs\...\bag')` → `from_bag\run.csv`, `config.json`, `raw_<topic>.csv`. Then `plot_results('logs\...\from_bag')` |
| Verification | 11-29 experiment `run.csv` (6078 lines) → bag → restored: difference 0, 9 figures generated. Local ROS 2 publish test: 50 / 50 / 5 messages all recorded |
| On failure | Warning only, Run continues |

## 11. Running

In MATLAB, change to the `2_baseline` folder, then:

```matlab
build_base            % model generation + line/tag checks + figures
sim_setup; out = sim('base_sim'); sim_metrics(out, true); sim_plot(out)
T = base_compare();          % 12 cases, 2_logs/compare.mat
sim_record             % ../7_videos/base_live_view.mp4
```

Improved version (`3_improved`):

```matlab
build_improved           % improved_sim.slx
T = improved_compare();         % v9 · I1 · v10 × ZK noise 1/0, 1_img/v10_vs_v9.png
```

Experiment (`8_experiment`): [8_experiment/README.md](../8_experiment/README.md)

| Parameter (overridden by `prm_override`) | Example |
|---|---|
| v9 parameters | `prm_override.ilos__CRAB_FF = 0`, `prm_override.pf__tau = 2` |
| Plant | `mu_ts`, `slip_k`, `F_stall`, `esc_db_err` |
| Sensors | `zk_noise` (0 none, 1 sawtooth, 2 white), `zk_vbias`, `pen_err` |

## 12. Open Items

| Item | Current setting | To be confirmed |
|---|---|---|
| Yaw static friction $\mu_{ts}$ | 0.52 (estimate) | Measure PWM at which in-place turning starts |
| Motor force limit | 100 N / 150 N | Track stall torque |
| Lateral creep | 0.04 | Heading vs travel-direction difference in straight driving |
| ZeroKey velocity bias | 0 | Standstill logs |
| `r_pen0` | (0.0247, 0.0020) m | Measurement (unverified per original comment) |
| WP switching distance | 0.015 m (chart) vs 0.03 m (comment) | Confirm intent with the original author |
| STEP assembly | Coordinates not extracted | Confirm tag and pen coordinates directly in CAD |
| I1 gains (P 6, I 3) | One 2° stick-slip jump in simulation | Check heading jumps and PWM saturation in hardware Line runs. If problematic, reduce to P 4.5, I 2 |
| I2 turn target | `crab_ff` 2.5° included | Check in hardware that Line entry heading error (plot R5) is 1° or less |
| Experiment model ROS connection | 24 automatic check items match, compile confirmed | Before first experiment, confirm topic reception without ARM (dashboard ZK rate, IMU rate) |
| rosbag size | About 8.5 MB for 60 s of the 11-29 run (controller log only) | Free disk space when raw topics included |
