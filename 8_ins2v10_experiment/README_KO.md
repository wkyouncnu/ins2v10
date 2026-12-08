# INS2v10 실험 코드 (Simulink → ROS 2 → AVT-3C 로봇 + Zaber 스테이지)

- 작성: 충남대학교 자율운항시스템공학과 윤원근 교수
- 원본: <https://github.com/ThaiHoaBKDN/mc-robot-ins2v9-simulink> (INS2v9, commit d57978b)
- 검증 보고서: [../7_ins2v9_verify/README_KO.md](../7_ins2v9_verify/README_KO.md)
- English: [README.md](README.md)

## 목차

1. [개요](#1-개요)
2. [바뀐 것](#2-바뀐-것)
3. [실행](#3-실행)
4. [실험 뒤 그림](#4-실험-뒤-그림)
5. [rosbag 기록](#5-rosbag-기록)
6. [기존 실험 코드 대체 점검](#6-기존-실험-코드-대체-점검)
7. [파일](#7-파일)
8. [문제 해결](#8-문제-해결)

## 1. 개요

- 동역학 모델 없이 실기에서 돌리는 실험용 모델 `INS10_experiment.slx`
- 기존 INS2v9 실험 모델 (`Tracked_UGV_ZeroKey_INS2v9_20261207.slx`) 과 토픽·메시지·QoS·솔버·대시보드·로그 형식이 같음. 폴더째 바꿔 쓰면 됨
- 제어 개선 2 개 (I1, I2) 와 rosbag 기록이 더해짐. 개선 효과는 동역학 모델로 먼저 검증함 (보고서 9 장)

## 2. 바뀐 것

| 번호 | 무엇을 | INS2v9 | INS2v10 | 쉬운 설명 |
|---|---|---|---|---|
| I1 | 요 각속도 루프 PID3 게인 | P 3, I 0.5 | P 6, I 3 | 회전 명령을 마찰 때문에 늦게 따라가던 것을 더 세게 밀어 따라가게 함 |
| I2 | 제자리 회전 목표 heading | 직선 방향 | 직선 방향 + `crab_ff` 2.5° | 회전 때 맞춘 방향을 직선 주행이 다시 바꾸지 않도록 처음부터 같은 방향으로 |
| L | 기록 | `run.csv`, `config.json` | 위와 같음 + rosbag (기본 켬) | 원시 센서값과 제어기 내부값을 모두 남겨 나중에 필터·게인 조정에 씀 |

- 시뮬레이션 결과 (ZK 잡음 포함, 원본 → 개선): 첫 회전 2.62 → 1.00 s, Line2 중심 RMS 6.9 → 4.2 mm, 최대 13.2 → 6.8 mm
- 펜 실제 오차 (2.2 mm) 는 ZK 위치 잡음이 지배하여 제어기 개선만으로는 줄지 않음

## 3. 실행

### 3.1 준비 (매번)

```matlab
cd('<...>\MC_Handover\8_ins2v10_experiment')
p = strsplit(path, pathsep); p = p(contains(p, {'zk_only_ins2v', 'ins2v9_original'})); if ~isempty(p), rmpath(p{:}); end
clear setup_run params_internal xy_pen_ctrl_step_v7
which setup_run                  % ...\8_ins2v10_experiment\setup_run.m 이어야 함
setenv('ROS_DOMAIN_ID', '63')    % 빠뜨리면 ROS 데이터가 들어오지 않음
open_system('INS10_experiment')
```

| 단계 | 내용 |
|---|---|
| 1 | NUC 에서 ZeroKey·Xsens·모터·스테이지 노드 기동, 스테이지 "Homing done" 확인 |
| 2 | 펜 노드: `setup_run` 이 출력하는 TP 줄 그대로 (`pen_node/pen_logic_node.py`, `sim_version:=v9`) |
| 3 | `setup_run.m` 만 수정 (WP, 속도, 안전 프리셋, 스테이지, `U.log_bag`) |
| 4 | Run. 대시보드에서 ZK rate·IMU rate 확인, 로봇을 1 s 이상 정지한 뒤 ARM |
| 5 | 끝나면 Stop. 로그·그림·rosbag 이 자동 저장 |

- 경로 확인 (InitFcn): `setup_run`·`params_internal` 이 이 폴더 것이 아니거나 예전 실험 폴더가 경로에 있으면 Run 을 멈춤
- 펜 노드의 `sim_version:=v9` 는 그대로 씀 (스테이지 동작은 INS2v9 와 같음)

### 3.2 설정 (`setup_run.m`)

| 절 | 항목 | 기본 |
|---|---|---|
| 1–8 | INS2v9 와 같음 (WP, 위치 원천, 태그 오프셋, 속도, 안전, 회전, 대시보드, XY 스테이지) | INS2v9 와 같음 |
| 9 | `U.log_bag` rosbag 기록 | 1 (켬) |

- I1 게인은 `params_internal.m` 의 `m.pid3` 한 줄. 되돌리려면 `P 3, I 0.5`
- I2 를 끄려면 원본 모델을 쓰거나 `build_ins10_exp.m` 에서 `ins10_patch` 줄을 빼고 다시 생성

## 4. 실험 뒤 그림

- StopFcn (`on_sim_stop_v6`) 이 `logs\YYYYMMDD_HHMMSS\` 에 `run.csv`, `config.json` 을 쓰고 그림을 그림 (원본과 같음)
- 다시 그리기: `plot_final_results_v6('logs\YYYYMMDD_HHMMSS')`

| 그림 | 내용 |
|---|---|
| R1 | ZK 상태 (원시 ZK 점, `p_hat`, pf 43 비율) |
| R2 | 벽면 궤적, 구간별 횡오차 |
| R3 / R11 | 중심 (및 펜) 횡오차 |
| R4 | 구간별 통계 |
| R5 | heading (ZK, Xsens, 기준) |
| R6 | 각속도 명령 대 실제 (I1 효과 확인) |
| R7–R10 | 속도, 명령·PWM, 위치 필터, XY 스테이지 |

- 주의: 펜 횡오차는 제어기 자신의 추정 위치로 계산한 값 (자기 일치 지표). 실제 선은 벽에서 따로 측정

## 5. rosbag 기록

| 항목 | 내용 |
|---|---|
| 위치 | `logs\YYYYMMDD_HHMMSS\bag` |
| 원시 토픽 (수신 시각) | `/zerokey/position`, `/zerokey/vel`, `/zerokey/orientation`, `/zerokey/seq`, `/zerokey/ins_seq`, `/zerokey/ins_state`, `/zerokey/us_state`, `/imu/data`, `/stage/pos`, `/stage/target_pos`, `/motor_pwm`, `/pen/cmd` |
| 제어기 내부 | `/ins2v10/log` (Float64MultiArray, 10 ms 마다 `run.csv` 한 줄 = 222 채널), `/ins2v10/columns` (열 이름), `/ins2v10/config` (config.json) |
| 다시 읽기 | `bag2run('logs\...\bag')` → `logs\...\from_bag\run.csv`, `config.json`, `raw_<토픽>.csv` |
| 그림 | `plot_final_results_v6('logs\...\from_bag')` |
| ROS 도구 | `ros2 bag info logs/.../bag` 로도 열림 (sqlite3) |
| 끄기 | `U.log_bag = 0` |
| 실패 시 | 경고만 내고 Run·`run.csv` 저장은 그대로 |

## 6. 기존 실험 코드 대체 점검

`check_replace` 실행 결과 (원본 모델 대 `INS10_experiment`), 24 항목 모두 일치.

| 항목 | 내용 | 일치 |
|---|---|---|
| 발행 | `/motor_pwm`, `/stage/target_pos` (geometry_msgs/Point, keep last 1, reliable, volatile) | 예 |
| 구독 | `/imu/data` (Imu), `/stage/pos` (PointStamped), `/zerokey/position` (PointStamped), `/zerokey/vel` (TwistStamped), `/zerokey/orientation` (QuaternionStamped), `/zerokey/seq`·`ins_seq`·`ins_state`·`us_state` (Int32). 모두 keep last 10, reliable, volatile, 샘플 시간 상속 | 예 |
| ROS 2 도메인 | 두 모델 모두 `ROS_DOMAIN_ID` 환경 변수 (63) | 예 |
| 솔버 | ode4, 0.01 s, StopTime inf, pacing on (1.0) | 예 |
| 블록 | 종류별 수 같음 (배선 블록 제외 36 종) | 예 |
| 대시보드 | ARM 스위치, ARMED 램프, 표시 15 개 연결 같음 | 예 |
| 제어 코드 | MATLAB Function·Stateflow 코드 중 `Turning_Straight_Mode` 한 줄만 다름 (I2) | 예 |
| 로그 | runlog 222 열 이름·순서 같음, `run.csv`·`config.json` 형식 같음 | 예 |
| 콜백 | InitFcn (경로 확인 + `setup_run`), StartFcn·StopFcn 원본 + rosbag | 예 |
| 컴파일 | update diagram 오류 없음 | 예 |

- 실기 ROS 수신·발행은 첫 실험에서 대시보드 (ZK rate, IMU rate) 로 확인. 값이 원본 모델로 돌렸을 때와 같아야 함

## 7. 파일

| 파일 | 역할 | 원본 대비 |
|---|---|---|
| `INS10_experiment.slx` | 실험 모델 | `build_ins10_exp.m` 이 생성 |
| `setup_run.m` | 사용자 설정 (유일하게 고치는 파일) | 9 절 추가 |
| `params_internal.m` | 내부 파라미터 | I1, 모델 이름 |
| `on_sim_start_v6.m`, `on_sim_stop_v6.m`, `save_run_log_v6.m` | 시작·정지·로그 | 같음 |
| `plot_final_results_v6.m`, `plot_heading_v8.m`, `plot_zk_pf_v7.m` | 실험 뒤 그림 | 같음 |
| `runlog_columns_v6.m`, `runlog_fields_v6.m` | 로그 열 이름 | 앞의 것 한 줄 |
| `zk_*.m`, `xy_pen_ctrl_step_v7.m`, `pacing_clock_v6.m`, `dash_*`, `+bus_conv_fcns` | 모델이 부르는 함수 | 같음 |
| `pen_node/pen_logic_node.py` | 펜 승강 노드 (NUC) | 같음 |
| `ins10_bag_start.m`, `ins10_bag_stop.m`, `bag2run.m` | rosbag | 추가 |
| `ins10_patch.m`, `build_ins10_exp.m` | 모델 생성 (I2 포함) | 추가 |
| `check_replace.m` | 대체 점검 (6 장) | 추가 |

- 모델 다시 만들기: `build_ins10_exp` (원본 `../7_ins2v9_verify/ins2v9_original/` 필요)

## 8. 문제 해결

| 증상 | 원인 | 조치 |
|---|---|---|
| Run 직후 `INS2v10 PATH GUARD` 오류 | 다른 실험 폴더의 `setup_run` 이 경로에 있음 | 3.1 절 준비 명령 다시 실행 |
| ZK rate 0 | `ROS_DOMAIN_ID` 미설정 | `setenv('ROS_DOMAIN_ID','63')` 후 모델 다시 열기 |
| `[bag] 기록 시작` 이 안 나옴 | `U.log_bag = 0` 또는 ROS 노드 생성 실패 | 경고 문구 확인. `run.csv` 는 정상 저장 |
| Line 중 heading 이 2° 이상 튐 | I1 게인이 실기 마찰에 비해 큼 | `params_internal.m` 의 PID3 를 P 4.5, I 2 로 낮춤 |
| 회전 뒤 직선 진입 heading 오차가 큼 | `crab_ff` 가 벽면 크리프와 맞지 않음 | `setup_run` 의 `crab_ff_deg` 조정 (보고서 8 장 6 번) |
