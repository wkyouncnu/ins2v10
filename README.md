# INS2v9 verification and INS2v10 improvement (AVT-3C wall robot + Zaber XY stage pen)

- Author: Prof. 윤원근, Dept. of Autonomous Vehicle Systems Engineering, Chungnam National University
- 한국어: [README_KO.md](README_KO.md)

![Original vs improved](7_ins2v9_verify/2_improved_sim/img/INS10_vs_INS9.png)

*Figure 1. Original INS2v9 (grey) vs improved INS2v10 (navy) on the same dynamics model*

## Folders

| Folder | Meaning | Document |
|---|---|---|
| `7_ins2v9_verify/1_simulation/` | Closed-loop simulation: the original INS2v9 controller, unchanged, connected to the AVT-3C dynamics, Zaber stage and sensor models. Root causes of the experiment symptoms | [7_ins2v9_verify/README.md](7_ins2v9_verify/README.md) |
| `7_ins2v9_verify/2_improved_sim/` | Improved INS2v10 controller + the same dynamics. Performance compared with the original | same document, chapter 9 |
| `7_ins2v9_verify/_tools/` | Model check and figure tools | — |
| `8_ins2v10_experiment/` | INS2v10 for real runs (ROS 2, no dynamics). Drop-in replacement for the existing experiment folder | [8_ins2v10_experiment/README.md](8_ins2v10_experiment/README.md) |

## Improvements

| No. | Content | Effect (simulation) |
|---|---|---|
| I1 | Yaw-rate loop PID3 gains P 3 → 6, I 0.5 → 3 | Less oscillation of the centre on Line2 |
| I2 | `crab_ff` included in the in-place turn target (one line of code) | First turn 2.62 → 1.00 s, no second turn after line entry |
| L | Rosbag logging (raw topics + 222 controller channels + configuration), `U.log_bag` on by default | Filter and gain tuning after the run |

- Original vs improved (with ZK noise): Line2 centre RMS 6.9 → 4.2 mm, max 13.2 → 6.8 mm. True pen RMS stays at 2.2 mm (dominated by ZK noise)

## Getting the original

The original INS2v9 is not included in this repository. The model build scripts read it, so clone it here:

```bash
git clone https://github.com/ThaiHoaBKDN/mc-robot-ins2v9-simulink 7_ins2v9_verify/ins2v9_original
cd 7_ins2v9_verify/ins2v9_original && git checkout d57978b
```

- Re-recording the video (`INS9_record_live`) needs the robot STL (`7_ins2v9_verify/4_CAD/AVT-3C.stl`), which is not in the repository
- Requirements: MATLAB R2024b, Simulink, Stateflow, ROS Toolbox
