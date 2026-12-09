# v9 제어기 검증 (v9 제어기 → AVT-3C 동역학 + Zaber 스테이지 폐루프)

- 작성: 충남대학교 자율운항시스템공학과 윤원근 교수
- 검증 대상: <https://github.com/ThaiHoaBKDN/mc-robot-ins2v9-simulink> (commit d57978b, `Tracked_UGV_ZeroKey_INS2v9_20261207.slx`)
- 비교 기준: AVT3C-XY-Stage-Pen (`MC_Handover/5_XY스테이지`)
- 개선판: v10 (시뮬레이션 `3_improved/`, 실험용 `../8_experiment/`)
- English: [README.md](README.md)

![폐루프 모델](2_baseline/1_img/base_sim.png)

*그림 1. 폐루프 모델 `base_sim` (왼쪽부터 v9 제어기, 로봇·스테이지 플랜트, 센서)*

## 바로 보기

| 무엇 | 파일 |
|---|---|
| 원본 v9 시뮬레이션 동영상 (2배속 / 실제 시간) | [7_videos/base_live_view.mp4](7_videos/base_live_view.mp4), [7_videos/base_live_view_1x.mp4](7_videos/base_live_view_1x.mp4) |
| 개선 v10 시뮬레이션 동영상 | [7_videos/improved_live_view.mp4](7_videos/improved_live_view.mp4) |
| v10 알고리즘 발표자료 (PPT / PDF) | [8_slides/v10_Algorithm_MathType.pptx](8_slides/v10_Algorithm_MathType.pptx), [8_slides/v10_Algorithm_MathType.pdf](8_slides/v10_Algorithm_MathType.pdf) |
| v10 알고리즘 발표자료 영문판 (PPT / PDF) | [8_slides/v10_Algorithm_MathType_EN.pptx](8_slides/v10_Algorithm_MathType_EN.pptx), [8_slides/v10_Algorithm_MathType_EN.pdf](8_slides/v10_Algorithm_MathType_EN.pdf) |
| 실험·시뮬레이션 동기 영상 (로컬 전용, 저장소 제외) | `7_videos/sim_vs_exp_sync.mp4` |

## 목차

0. [요약](#0-요약)
1. [개요](#1-개요)
2. [5_XY 대비 차이점](#2-5_xy-대비-차이점)
3. [폐루프 모델 구성](#3-폐루프-모델-구성)
4. [기준 실행 결과](#4-기준-실행-결과)
5. [실험 결과 판정](#5-실험-결과-판정)
6. [증상별 원인](#6-증상별-원인)
7. [요인 분리 실험](#7-요인-분리-실험)
8. [개선 권고](#8-개선-권고)
9. [개선판 v10 시뮬레이션 검증](#9-개선판-ins2v10-시뮬레이션-검증)
10. [실험용 코드 (8_experiment)](#10-실험용-코드-8_experiment)
11. [실행](#11-실행)
12. [확인 필요 사항](#12-확인-필요-사항)

## 0. 요약

| 질문 | 답 |
|---|---|
| 출발 직후 heading 이 안 맞는 이유 | 회전 펄스가 정지마찰 문턱 근처라 처음 몇 개는 돌지 않고, 회전 목표(직선 방향)와 직선 주행 목표(직선 방향 + `crab_ff` 2.5°)가 달라 직선 진입 즉시 다시 돌려야 함 |
| WP1 을 지나치는 이유 | Start → WP1 이 0.25 m 로 짧아 직선 법칙이 수렴하기 전에 끝나고, WP 전환이 종방향 거리(15 mm)만 봄. WP1 의 옆, 약 14 mm 앞에서 다음 구간으로 넘어감 |
| 실험의 펜 오차 0.57 mm | 제어기 자신의 추정 위치로 계산한 값. 실제 선 오차가 아님 (시뮬레이션: 추정 0.47 mm 일 때 실제 2.22 mm) |
| 개선 (v10) | I1 요 각속도 루프 게인 P 3 → 6, I 0.5 → 3 (설정값). I2 회전 목표에 `crab_ff` 포함 (코드 한 줄). rosbag 기록 추가 (기본 켬) |
| 개선 효과 (시뮬레이션, ZK 잡음 포함) | 첫 회전 2.62 s → 1.00 s (불필요한 회전 없음), Line2 중심 RMS 6.9 → 4.2 mm, 최대 13.2 → 6.8 mm. 펜 실제 RMS 는 2.2 mm 로 같은 수준 (ZK 잡음이 지배) |
| 실험 코드 | `../8_experiment/field_test.slx` 가 기존 실험 모델을 그대로 대체 (토픽·메시지·QoS·솔버·대시보드·로그 열 24 항목 일치) |
| Simulink 정리 | 가능한 곳은 태그 대신 직접 선, 블록 위를 지나는 선 없음 (`check_cross` 0), 개선 제어기 상자마다 왼쪽 위에 수식 카드 |

## 1. 개요

### 1.1 목적

- v9 제어기(v9)를 수정 없이 5_XY 의 궤도 로봇·스테이지 동역학에 연결하여 폐루프로 검증
- 실험(2026-12-04, 12-08)에서 보고된 두 증상의 원인 규명
    - 출발 직후 제자리 회전에서 heading 이 바로 맞지 않음
    - WP1 을 정확히 지나지 않고 통과함
- 실험 그래프(펜 오차 RMS 0.57 mm 등)의 의미 판정

### 1.2 원칙

| 항목 | 처리 |
|---|---|
| v9 알고리즘(수식·게인·상태기계) | 변경 없음. 원본 서브시스템 9 개를 그대로 복사 |
| 변경한 것 | ROS 입출력 블록만 시뮬레이션 신호로 교체, 연속 Clock → Digital Clock, Transport Delay → 이산 Delay (계산 결과 동일 확인) |
| 원본 보관 | `1_original/` (원 저장소를 그대로 clone, 수정 금지) |
| 모델 생성 | `build_base.m` 이 모든 블록·선·주석 생성 (손으로 그리지 않음) |
| 개선판 | 원본 제어기에 개선 2 개만 덧씌움 (`improved_patch.m` 코드 한 줄, PID3 게인 2 개). 그 외 계산 동일 |
| 배치 | `5_tools/tidy_all.m` (상자마다: 같은 층 태그를 선으로, 이웃한 포트 묶음마다 선택기 하나, 열 배치, 직선), `compact_logging.m` (Logging: 선택기 5 개). 정리 전후 222 채널 로그가 완전히 같음 (차 0) |

### 1.3 폴더 구성

| 폴더 | 의미 | 주요 파일 |
|---|---|---|
| `7_simulation/` | 원본 v9 검증과 개선판 시뮬레이션 (이 문서) | `README_KO.md`, `README.md` |
| `7_simulation/1_original/` | 원 저장소 원본 (commit d57978b). 빌더가 읽기만 함. 저장소에는 넣지 않고 링크로 받음 | `Tracked_UGV_ZeroKey_INS2v9_20261207.slx` 외 |
| `7_simulation/2_baseline/` | 원본 제어기 (v9) + 동역학 폐루프 | `build_base.m`, `sim_setup.m`, `base_compare.m`, `sim_metrics.m`, `sim_runlog.m`, `sim_plot.m`, `sim_animate.m`, `sim_record.m` |
| `7_simulation/3_improved/` | 개선 제어기 (v10) + 같은 동역학 폐루프, 원본과 성능 비교 | `build_improved.m`, `improved_patch.m`, `improved_setup.m`, `improved_compare.m` |
| `7_simulation/5_tools/` | 배치·점검·그림 도구 | `tidy_all.m`, `row_layout.m` (행 배치, 좌→우, 포트마다 태그), `rename_ids.m`, `check_cross.m`, `export_diagram.m` 외 |
| `7_simulation/4_algorithms/` | v10 상자별 수식과 의사코드 | `make_cards.py` -> `1_cards/<상자>.png` (각 상자 안에 표시) |
| `7_simulation/6_cad/` | 동영상용 로봇 STL | `AVT-3C.stl` |
| `7_simulation/7_videos/` | 동영상 모음 | `base_live_view.mp4`, `base_live_view_1x.mp4`, `improved_live_view.mp4` |
| `7_simulation/8_slides/` | 발표자료 | `v10_Algorithm_MathType.pptx` / `.pdf`, `v10_Algorithm_MathType_EN.pptx` / `.pdf` (영문) |
| `8_experiment/` | 실험용 코드 (동역학 없음, ROS 2 실기). 기존 실험 폴더를 그대로 대체 | `field_test.slx`, `setup_run.m`, `plot_results.m`, `README_KO.md` |

- 각 폴더의 `1_img/` 그림, `2_logs/` 결과 (.mat). 동영상은 `7_videos/`, 발표자료는 `8_slides/`

## 2. 5_XY 대비 차이점

### 2.1 좌표·센서

| 항목 | 5_XY (기준) | v9 |
|---|---|---|
| 벽면 좌표 | $x$ 오른쪽, $y$ 위, $\psi$ 는 $x$ 에서 반시계 | $p_1$ 위, $p_2$ 왼쪽, $\psi_h$ 는 $p_1$ 에서 $p_2$ 쪽 |
| 변환 | — | $p_1 = y$, $p_2 = -x$, $\psi_h = \psi - 90^{\circ}$ |
| 위치 원천 | ZeroKey 위치 (원시값) | ZeroKey 위치 + 속도의 상보 필터 `PF_filter` ($\tau$ = 4 s) |
| heading 원천 | Xsens IMU 요각 (상대값, 출발 heading 더함) | ZeroKey 자세 쿼터니언 (`heading_src = 'zk'`, 절대값 + `zk_abs` 보정 2.821°) |
| 칼만 필터 | 없음 | 없음. `PF_filter` 는 1 차 상보 필터 (정상 오차 = $\tau$ × ZK 속도 바이어스) |
| 태그 오프셋 | $r_{tag} = (-0.08,\ 0.06)$ m | `tag_offset` = (0.164, −0.001) m [fwd left] |
| 펜 오프셋 | $d$ (스테이지 가운데 기준) | `r_pen0` = (0.0247, 0.0020) m, 주석상 "검증 안 됨" |

### 2.2 임무·제어

| 항목 | 5_XY | v9 |
|---|---|---|
| 임무 | Goto_Start → Turning → Line → Stop (직선 1 개) | Wait_Ready → Goto → (Turning → Line) × 구간 수 → Stop. WP 2–20 개 |
| 경로 (기준 실행) | 1.2 m 수평선 1 개 | Start(1.25) → WP1(1.00) 0.25 m, WP1 → WP2(−1.50) 2.5 m |
| 직선 속도 | 0.03 m/s | 0.15 m/s (`v_max_run`) |
| 직선 법칙 | Kanayama 형 $v_c = v_r\cos e_\theta + k_x e_x$, $\omega_c = k_y e_y + k_\psi\sin e_\theta$ (0.3, 5.0, 1.4) | 'traj' 시간 기준 rabbit. 같은 형태, $K_x$ 0.8, $K_y$ 2, $K_\theta$ 3, rabbit 은 구간 진입 시각부터 $v_{ref}$ 로 이동 |
| 크랩 보상 | 없음 (스테이지가 흡수) | `crab_ff` = 2.5° 앞먹임 |
| 제자리 회전 | 연속 $\omega_c$, 오차 1° 이내 1 s 유지 시 종료 | 펄스 제어 `turn_ctrl`: \|e\| > 15° 킥, 이하는 205 µs 펄스, 효과 없으면 250 µs 까지 증가. 종료 = 1 s 경과 && (\|e\| < 2° && \|r\| < 2°/s) 0.3 s 지속 |
| WP 전환 | 직선 끝 (B + 40 mm) 에서 정지 | 종방향 잔여거리 `s_rem` < 0.015 m (횡오차 검사 없음. params 주석의 0.03 m 와 다름) |
| PWM | `calc_pwm` 비율 변환 (2 판은 내부 PI) | 방향별 데드밴드 60/45/60/55 µs 보상 + 속도 루프 `Speed_Loop` |
| 직선 앞뒤 여유 | 앞 60 mm, 뒤 40 mm | 없음 (WP 가 곧 구간 끝) |

### 2.3 스테이지·펜

| 항목 | 5_XY | v9 |
|---|---|---|
| 스테이지 가운데 $s_c$ | 50.8 mm (행정 101.6 mm) | 25.4 mm (행정 50.8 mm, 명령 범위 0–50 mm) |
| 명령 | $s^{\star} = s_c + 1000\thinspace R^{\top}(\hat\psi)(p^{\star} - \hat p) - \ldots$ | `xy_pen_step`: 같은 기구학 역산 + 범위 제한 + 속도 제한 30 mm/s |
| 펜 사용 구간 | Line 전 구간 (A–B 사이 평가) | `xy_first_wp` = 2: WP1 → WP2 구간만. Start → WP1 은 스테이지 가운데 고정 |
| 발행 | `/stage/target_pos` | `/stage/target_pos` 20 Hz (`xy.enable` = 1 일 때) |
| 펜 승강 | 없음 (평가만) | `pen_node/pen_logic_node.py` 가 `/pen/cmd` 발행 |
| Zaber 구동 노드 | `3_robot_code/zaber_stage_node.py` | 저장소에 없음. 5_XY 의 노드를 그대로 사용 |

### 2.4 Simulink 구성

| 항목 | 5_XY | 원본 | 이 폴더 (정리본) |
|---|---|---|---|
| 생성 | 빌더 스크립트 | 손으로 편집 | `build_base.m` |
| 최상위 | 제어기·플랜트·센서 왼쪽 → 오른쪽 | 제어기 + 대시보드 + ROS 블록 | 제어기 → 로봇·스테이지 → 센서, Goto 태그 |
| 제어기 내부 | 역할별 서브시스템 | 9 서브시스템 + Logging, SYS_BUS 하나로 연결 | 9 상자 한 열 배치, SYS_BUS 는 선으로; 태그는 SYS_BUS 를 이루는 상자 출력에만 |
| Logging | — | Bus Selector 12 개가 RL_Mux 188 입력에 엇갈려 연결 | 입력 묶음마다 Bus Selector 하나 (5 개), 출력이 Mux 포트 높이에 맞음 |
| 서브시스템 내부 | — | 손 배치 | 열 배치: 같은 층 Goto/From 은 선으로, 이웃한 포트 묶음마다 Bus Selector 하나, 태그는 되먹임과 3 열을 넘는 선에만 |
| 블록 위를 지나는 선 (`check_cross`) | — | — | 모든 모델 0 (개선 모델의 Goto/From: Speed_Loop·Guards·Line_Tracking·ROS_IO 0) |

![정리한 v9 제어기](2_baseline/1_img/base_sim__Controller.png)

*그림 2. Controller 내부 (원본 9 서브시스템, 계산 변경 없음)*

![정리한 Line_Tracking](3_improved/1_img/improved_sim__Controller__Line_Tracking.png)

*그림 2a. 서브시스템 내부 예 (Line_Tracking). 모든 선이 수평 또는 수직*

## 3. 폐루프 모델 구성

### 3.1 블록

| 블록 | 내용 | 원천 |
|---|---|---|
| Controller | v9 9 서브시스템 (ROS_IO, ZK_Input_PF, Guards, Mission_Chart, Line_Tracking, Turn_Control, Speed_Loop, PWM_Out, XY_PenCtrl), 10 ms | 원본 |
| RobotPlant | 5_XY 궤도 로봇 동역학 + 아래 보강 | 5_XY |
| StagePlant | Zaber 2 축 위치 서보 | 5_XY |
| Sensors | ZeroKey (20 Hz, 지연 50 ms, 자세 쿼터니언·속도 포함), Xsens, 스테이지 엔코더 → v9 `BC_ros` 32 입력 순서로 묶음 | 신규 |
| PenTrace · Logging | 펜·중심 위치를 v9 좌표로 기록, 오차 계산 | 신규 |

### 3.2 플랜트 보강 [실측 필요]

v9 의 펄스 회전은 정지마찰 근처에서 동작하므로 5_XY 플랜트에 다음을 더해야 실험과 같은 거동이 나옴. 값은 추정치임.

| 보강 | 식·값 | 없을 때 |
|---|---|---|
| 모터 힘 한계 | $F_{lim} = F_{stall}\min(1,\ u/P_e)$, 데드밴드 안 $F_{hold}$ = 150 N, $F_{stall}$ = 100 N | 펄스 하나에 약 5° 회전, Turning 종료 안 됨 |
| 속도 PI 추종형 anti-windup | `TrackingMode`, $K_t$ = 150 | 펄스 뒤 적분기가 회전을 계속 밀어냄 |
| 중립 궤도 정지 | 명령 0 인 궤도의 목표 속도 0 | 펄스 뒤 지연 램프가 회전 지속 |
| 요 정지마찰 (Karnopp) | $M_s = \mu_{ts} N l/4$, $\mu_{ts}$ = 0.52 | 회전이 미끄러지듯 계속됨 |
| 횡 크리프 | `slip_k` = 0.04 | crab_ff 2.5° 가 과보상이 됨 |
| 적분 간격 | 0.5 ms (ode4) | 0.01 s 에서 마찰 tanh 가 수치적으로 경직, Line2 진동 |

### 3.3 ZeroKey 모델

| 항목 | 값 | 비고 |
|---|---|---|
| 갱신·지연 | 20 Hz, 50 ms | v9 로그 타임스탬프와 같은 형식 |
| 위치 잡음 | 톱니형 (6 mm/s 드리프트, 1–2 s 마다 복귀) + 1 mm 백색 | 5_XY 실측 형태. 백색만 쓰는 경우도 비교 |
| 속도 | 지연된 실제 위치의 차분 + 3 mm/s 잡음 (+ 선택 바이어스) | 크리프가 속도에 포함되어야 PF 가 맞음 |
| 자세 | $\psi_h$ − `zk_abs`, 잡음 0.05° | 0.3° 이면 각속도 잡음 ±8°/s 로 Turning 종료 조건이 성립하지 않음 |

## 4. 기준 실행 결과

![기준 실행](2_baseline/1_img/base_result.png)

*그림 3. 기준 실행. 경로, heading, 모드, 수직 오차(중심·펜, 실제·추정), 스테이지*

| 항목 | 시뮬레이션 | 실험 | 판정 |
|---|---|---|---|
| 첫 제자리 회전 | 펄스 5 회 (205 → 250 µs), 2.62 s, 종료 heading −92.0° (목표 −90°) | 펄스 9 회 | 같은 현상 재현 |
| Line1 중심 횡오차 RMS | 4.1 mm | — | 0.25 m 안에 수렴 못함 |
| WP1 전환 시점 (중심) | 횡 −5.2 mm, 종 −14.3 mm (14 mm 앞에서 전환) | 횡 약 −6 mm | 같은 현상 재현 |
| Line2 중심 RMS | 6.9 mm | 6.46 mm | 일치 |
| Line2 펜 RMS, 제어기 추정 | 0.47 mm | 0.57 mm | 일치 |
| Line2 펜 RMS, 실제 | 2.22 mm (최대 6.2) | 측정 안 됨 | 추정값의 약 4.7 배 |

- 정리 전·후 모델의 결과가 같음을 확인 (계산 보존)
- 동영상: [7_videos/base_live_view.mp4](7_videos/base_live_view.mp4) (34.1 s, STL 3D 화면 + 오차 그래프)

![동영상 장면](2_baseline/1_img/base_live_frame.png)

*그림 4. 동영상 장면 (Line2 진행 중)*

## 5. 실험 결과 판정

### 5.1 실험 자료

| 실험 자료 | 내용 | 판정 |
|---|---|---|
| 그래프 (`plot_results` R1–R11) | 2026-12-08 실행, 30 s | 5.2–5.4 절 |
| 동영상 (31.9 s) | 로봇이 왼쪽 출발 후 흰 선을 따라 오른쪽으로 진행 | 해상도가 낮아 mm 단위 판정 불가. 출발 직후 회전이 끊겨 일어나는 것은 펄스 회전과 일치 |
| `좌표측정_2026-12-04.pptx` | 태그·펜·스테이지 원점 측정 | `tag_offset`, `r_pen0`, 스테이지 가운데 25.4 mm 의 근거 |
| `어셈블리3.STEP` | 로봇 조립체 | 부품명·좌표 추출 안 됨. PPT 값 사용 |
| `3_rosbag_log.zip` | 2026-08-13 rosbag | 이번 실험과 무관 |

### 5.2 그림 그리는 코드 (`plot_results.m`)

| 항목 | 코드 | 의미 |
|---|---|---|
| 데이터 | `run.csv`, `config.json` 만 사용 | 제어기 로그 그대로 |
| 중심 위치 | 제어기 위치 `p_hat` − `R(psi)·tag_offset` | PF 출력. 원시 ZK 는 회색 점으로만 표시 |
| 펜 위치 | `p_hat + R(psi)·(r_pen0 − tag_offset + (stage_pos − 25.4)/1000)` | 제어기가 쓰는 것과 같은 `p_hat`, `psi`, `r_pen0` 로 계산 |
| 펜 오차 | 위 펜 위치의 WP 직선 수직 거리 | 스테이지가 명령을 따랐는지만 확인하는 지표. `p_hat` 오차, `psi` 오차, `r_pen0` 오차는 들어가지 않음 |
| 통계 (R4) | 평균·std·RMS·±5 mm·±1.5 mm 비율 | 펜 100 % within ±5 mm 는 위 이유로 자동으로 성립 |

- 결론: 펜 RMS 0.57 mm 는 실제 선의 정확도가 아님. 시뮬레이션에서 같은 방식 추정 0.47 mm 일 때 실제 2.22 mm
- 권고: 그림에 "추정 펜(자기 일치)" 으로 표기, 실제 선은 별도 측정

### 5.3 로그에서 읽은 것

| 구간 | 관찰 (실험 그래프) | 해석 |
|---|---|---|
| Turning 1 (2.0–7.1 s) | W 펄스 9 개, PWM 1705 → 1750 µs 로 증가. 처음 6 개 펄스(2–5.3 s) 동안 heading −87.7° 그대로, ZK·Xsens ω 모두 0 | 펄스 최대 250 µs 로도 정지마찰을 넘지 못함. 7 번째부터 움직여 1.3 s 사이 6° 회전 |
| Turning 1 종료 | 목표 −92.0°, 실제 −93.8° 에서 종료 (오차 1.8° < 2°) | 끊겨서 넘어간 뒤 1.8° 초과 회전한 채로 종료 |
| Line 1 진입 (7.1 s) | 기준 $\psi_d$ = −89.4°, 즉시 heading 오차 +4° | Turning 목표는 직선 방향(−92°), Line 은 직선 방향 + `crab_ff` 2.5° 를 요구. 회전으로 맞춘 heading 을 Line 이 다시 4° 돌림 |
| Line 1 (7.1–11.2 s) | PWM 좌 1700 / 우 1270 의 큰 조향, 중심 오차 +16 → −6 mm, 0.25 m 에 4.1 s | 0.25 m 안에 수렴 못함. WP1 전환 시 중심 −6 mm |
| Turning 2 (11.2–12.2 s) | 목표 −90°, 펄스 없이 종료 | 이미 2° 이내라 바로 종료. Line 2 진입 시 다시 crab 2.5° 차이로 오차 +1.2° |
| Line 2 (12.2–28.9 s) | 13–19 s: ω_cmd ≈ −0.1 rad/s 인데 ZK·Xsens ω ≈ 0, ω 오차 −0.1 rad/s 가 6 s 지속. W 는 −0.05 에 머묾 | 요 각속도 내부 루프(PID3)가 약함. 입력 스케일 0.1443 × P 3 = 0.43, I 0.5 × 0.1443 = 0.07 s⁻¹ → W 를 0.05 올리는 데 약 7 s |
| Line 2 중심 오차 | −7 → −13 (14 s) → +6 (20 s) → −5.5 mm (26 s), 주기 약 12 s, RMS 6.46 mm | 바깥 직선 법칙은 과감쇠(극 −0.1, −2.9)인데 실제는 진동. 느린 내부 적분이 위상 지연을 더한 결과 |
| ZK 상태 (R1) | pf 43 비율 96.3 %, 이탈 10 회, 최장 0.15 s | ZK 수신은 정상 |
| ZK 원시 vs `p_hat` (R1, R11c) | Line 1 에서 $p_1$ 원시값이 `p_hat` 보다 10–15 mm 아래로 2.5 s 지속, Line 2 에서 1–2 s 마다 약 5 mm 톱니 복귀 | PF ($\tau$ = 4 s) 가 ZK 속도를 더 믿어 원시 위치와 어긋남. 둘 중 어느 쪽이 맞는지 로그만으로 판정 불가 → 실제 선 측정 필요 |
| ZK − Xsens heading (R5d) | ±0.3° 이내 (회전 중 순간 1°) | ZK 쿼터니언 heading 은 신뢰 가능 |

### 5.4 시뮬레이션과 대조

| 현상 | 실험 | 시뮬레이션 (기준) |
|---|---|---|
| 첫 회전 펄스 수 | 9 | 5 |
| 회전 종료 오차 | −1.8° (초과) | −2.0° |
| Line 1 진입 heading 오차 | +4° | 재현 (crab_ff 차이) |
| WP1 전환 중심 횡오차 | 약 −6 mm | −5.2 mm |
| Line 2 중심 RMS | 6.46 mm | 6.9 mm |
| Line 2 ω 추종 실패 구간 | 13–19 s | 부분 재현 (1–2 s 길이) |
| 추정 펜 RMS | 0.57 mm | 0.47 mm (실제 2.22 mm) |

- 정지마찰 문턱은 실험이 시뮬레이션보다 높음 ($\mu_{ts}$ 상향 필요, [실측 필요])

### 5.5 원시 로그 (2026-11-29, INS2v3)

- 12-08 실행의 원시 로그(`run.csv`)는 전달되지 않음. 같은 PC 에 있는 원시 로그는 `MC_Handover/2_zk_only_ins2v3/logs` 의 11-29 실행 33 개뿐임
- 모델 `INS2v3_ZKonly`, PID3 게인은 v9 와 같음 (P 3, I 0.5, 출력 ±0.5)
- 판정: $\omega$ = `w_cmd`/0.1443, 실제 $\omega$ = ZK heading 0.5 s 이동평균의 차분, Line 모드만

| 항목 | 33 회 평균 | 범위 |
|---|---|---|
| Line 시간 | 42.0 s | — |
| $\omega_{cmd}$ RMS | 0.212 rad/s | — |
| 실제 $\omega$ RMS | 0.088 rad/s | — |
| $\lvert\omega_{cmd}\rvert$ > 0.05 이면서 $\lvert\omega\rvert$ < 0.25 $\lvert\omega_{cmd}\rvert$ 인 시간 비율 | 39.9 % | 17.0–58.7 % |
| 위 구간의 최장 지속 | 중앙값 2.8 s | 최대 6.4 s |
| Turning 시간 (참고) | 21.8 s | 13.5–29.1 s (v9 는 약 5 s) |

- 요 각속도 명령을 따르지 못하는 현상이 버전과 무관하게 반복됨 → 12-08 그래프의 13–19 s 구간과 같은 원인
- 제자리 회전은 INS2v3 → v9 에서 크게 개선됨 (22 s → 5 s)

### 5.6 요 각속도 루프 게인 시험 (시뮬레이션)

![PID3 게인 비교](2_baseline/1_img/pid3_compare.png)

*그림 5. Line WP1 → WP2 에서 PID3 게인 비교 (회색 기준, 남색 P 6 · I 3)*

| 경우 | 회전 | Line1 중심 RMS | WP1 횡 | 펜 실제 RMS / 최대 | Line2 중심 RMS / 최대 |
|---|---|---|---|---|---|
| 기준 P 3, I 0.5 | 2.62 s | 4.1 | −5.2 | 2.22 / 6.19 | 6.9 / 13.2 |
| I 2 | 2.62 s | 4.6 | −5.7 | 1.29 / 3.54 | 11.6 / 15.8 |
| P 6, I 3 | 2.62 s | 3.5 | −5.4 | 1.14 / 4.07 | 4.6 / 11.3 |

- 단위 mm. 게인만 바꿈 (알고리즘 동일)
- P 6 · I 3 에서 펜 실제 RMS 49 % 감소, 중심 RMS 33 % 감소
- 같은 경우 진입 후 2.8 s 에 heading 이 한 번에 2° 튐 (정지마찰을 넘는 순간의 stick-slip). 실기 시험 시 이 튐을 확인해야 함
- 플랜트의 요 마찰값이 추정치이므로 정량값보다 방향(내부 루프 강화가 유리)을 결론으로 함

## 6. 증상별 원인

### 6.1 출발 직후 heading

| 원인 | 근거 |
|---|---|
| 펄스 크기 205 µs 가 정지마찰 문턱 부근 | 첫 펄스 몇 개는 회전을 거의 만들지 못하고, 효과 없음 판정으로 펄스가 250 µs 까지 커진 뒤 한 번에 넘어감 |
| 종료 조건이 2° 허용 | 종료 시 heading 오차가 최대 2° 남음 (기준 실행 −2.0°). 이 오차가 Line1 횡오차로 이어짐 |
| ZeroKey heading 잡음에 민감 | 각속도 조건 \|r\| < 2°/s 를 ZK 쿼터니언 차분으로 보므로 heading 잡음이 크면 종료 지연 |

### 6.2 WP1 통과

| 원인 | 근거 |
|---|---|
| 직선 법칙의 느린 극 | 선형화 $\lambda^2 + K_\theta\lambda + v_{ref}K_y = \lambda^2 + 3\lambda + 0.3$ → 느린 근 −0.104 s⁻¹ (시정수 9.6 s, 진행거리 1.4 m). Start → WP1 은 0.25 m 뿐이라 회전 뒤 남은 횡오차를 줄이지 못함 |
| 전환 조건이 종방향만 | `dist_to_WP2` = `s_rem` < 0.015 m. 횡오차를 보지 않으므로 옆으로 5 mm 벗어나도 WP1 14 mm 앞에서 전환 |
| Turning 목표와 Line 기준 heading 불일치 | Turning 은 직선 방향, Line 은 직선 방향 + `crab_ff` 2.5° 를 요구. 실험에서 Line 1 진입 즉시 heading 오차 +4° |
| 요 각속도 내부 루프가 약함 | PID3 실효 게인 P 0.43, I 0.07 s⁻¹. 실험·원시 로그에서 ω 명령을 따르지 못하는 구간 반복 (5.3, 5.5 절) |
| 시간 기준 rabbit | 회전에서 늦어진 만큼 rabbit 이 앞서 있어 종방향으로 당겨짐 |

- 결론: WP1 을 "지나치는" 것이 아니라 WP1 의 옆을 지나 그보다 약간 앞에서 다음 구간으로 넘어감
- 같은 현상이 모든 비교 경우에서 나타남 (7 장)

## 7. 요인 분리 실험

`base_compare.m` 12 경우, 한 번에 한 요인만 바꿈. 단위 mm.

| 경우 | 바꾼 것 | 펜 실제 RMS | 펜 추정 RMS | Line2 중심 RMS | 비고 |
|---|---|---|---|---|---|
| base | 기준 | 2.22 | 0.47 | 6.9 | 회전 2.62 s, WP1 횡 −5.2 |
| noise0 | ZeroKey 잡음 0 | 0.76 | 0.21 | — | 실제 오차의 대부분이 ZK 잡음 |
| white | 톱니 대신 백색 | 0.86 | — | — | 톱니형이 더 나쁨 |
| vbias | ZK 속도 바이어스 −2 mm/s | 7.2 | 0.82 | — | PF 오차 = $\tau$ × 바이어스 = 8 mm. 추정은 여전히 작음 |
| stick0 | 요 정지마찰 없음 | 2.27 | — | 2.1 | 회전 오차가 작아져 WP1 횡 +0.4, Line1 0.4 |
| slip0 | 크리프 없음 | 22 | — | 41 | crab_ff 과보상, 스테이지 범위 이탈 69 % |
| crab0 | crab_ff = 0 | 15.2 | — | 40 | 스테이지 범위 이탈 81 % |
| penY | 펜 오프셋 횡 +1.5 mm 오차 | 2.47 | — | — | 횡 오차가 그대로 더해짐 |
| penX | 펜 오프셋 종 오차 | 영향 없음 | — | — | |
| pftau2 | PF $\tau$ = 2 s | 2.95 | — | — | 나빠짐 |
| ky4 | $K_y$ = 4 | 2.23 | — | — | 변화 없음 |
| pulse250 | 펄스 250 µs 로 시작 | 2.81 | — | 20.9 | 회전 1.27 s 로 빨라지나 WP1 횡 −8.9, 범위 이탈 29 % |

- 추정 펜 RMS 는 모든 경우 1 mm 이하로, 실제 오차의 크기를 반영하지 못함
- `crab_ff` 는 벽면 크리프와 맞을 때만 효과가 있음. 크리프가 다르면 오차가 10 배 커짐
- 게인·필터·펄스를 단독으로 바꾸는 것으로는 개선되지 않음

## 8. 개선 권고

실험 그래프·원시 로그·시뮬레이션에서 근거가 확인된 순서. 우선순위는 효과와 근거 강도 기준.

| 순서 | 항목 | 근거 | 방법 | 기대 |
|---|---|---|---|---|
| 1 | 펜 지표 표기 정정 | 5.2 절. 펜 오차가 제어기 자신의 `p_hat` 으로 계산됨 | 그래프에 "추정 펜(자기 일치)" 표기, 벽에 그은 선을 자·사진으로 측정 | 실제 성능 확정 (시뮬레이션상 추정 0.47 → 실제 2.22 mm) |
| 2 | 요 각속도 내부 루프 강화 (게인) | 5.3 절 13–19 s, 5.5 절 33 회 평균 40 % 추종 실패, 5.6 절 | `prm.pid3` P 3 → 6, I 0.5 → 3 부터 단계 시험. 입력 스케일 0.1443 이 실효 게인을 1/7 로 줄이고 있음 | Line2 중심 진동 감소, 펜 실제 오차 감소 (시뮬레이션 −49 %) |
| 3 | Turning 목표에 `crab_ff` 포함 [알고리즘 변경] | 5.3 절. 회전으로 −92° 맞춘 뒤 Line 이 −89.4° 요구 → 진입 즉시 4° 오차 | Turning 목표 heading = 직선 방향 + `crab_ff` | Line 1 진입 오차 4° → 2° 이하, WP1 횡오차 감소 |
| 4 | 회전 펄스 시작값 | 5.3 절. 처음 6 펄스 (3.3 s) 동안 무회전, 250 µs 상한에서도 실패 | 정지 상태에서 회전 시작 PWM 을 측정해 `turn_ctrl_prm(11)` 시작값과 상한 설정 | 회전 시간 5 s → 2 s 내외, 끊김 감소 |
| 5 | ZeroKey 속도 바이어스·PF | 5.3 절. Line 1 에서 원시 위치와 `p_hat` 10–15 mm 차. 7 장 vbias 경우 | 정지 상태 `zk_vel` 평균을 로그에서 계산 (1 mm/s → PF 오차 4 mm) | 실제 오차 주원인 확인 |
| 6 | `crab_ff` 보정 | 7 장 slip0·crab0 (오차 10 배) | 펜 없이 직선 주행 후 heading 과 진행 방향의 차를 측정하여 설정 | 스테이지 범위 이탈 방지 |
| 7 | `r_pen0` 검증 | 원본 주석 "검증 안 됨", 7 장 penY | 스테이지 가운데에서 펜 점과 태그 위치 실측 | 횡 바이어스 제거 |
| 8 | Start → WP1 거리 | 6.2 절. 0.25 m 는 직선 법칙 시정수의 1/6 | 1 m 이상으로 늘리거나 WP1 앞에 여유 구간 추가 | WP1 횡오차 감소 |
| 9 | WP 전환 조건 [알고리즘 변경] | 6.2 절. 종방향만 판정, WP1 14 mm 앞 전환 | 종방향 + 횡오차 조건, 또는 전환 거리 0.015 → 0 | WP1 정확 통과 |

- 2, 4–8 은 파라미터·설정만 바꾸는 항목. 3, 9 는 알고리즘을 바꿈
- 2 와 3 을 v10 에 반영 (9 장). 9 (WP 전환 조건) 는 시뮬레이션에서 효과가 작아 반영하지 않음
- 1 (펜 지표) 은 그림 코드를 바꾸지 않고, rosbag 기록으로 원시 ZK 위치·스테이지 위치를 남겨 사후 비교가 가능하게 함
- 플랜트 보강값(3.2 절)은 실측 전까지 정량 결론에 쓰지 않음. 경향 비교용
- 다음 실험에서 원시 로그 `run.csv`·`config.json`·`bag` 을 함께 받으면 2·4·5 를 정량 확인 가능

## 9. 개선판 v10 시뮬레이션 검증

### 9.1 바꾼 것

| 번호 | 무엇을 | 원본 (v9) | 개선 (v10) | 위치 |
|---|---|---|---|---|
| I1 | 요 각속도 루프 (PID3) 게인 | P 3, I 0.5 | P 6, I 3 | `params_internal.m` (실험), `improved_setup.m` (시뮬레이션) |
| I2 | 제자리 회전 목표 heading | 직선 방향 | 직선 방향 + `crab_ff` (2.5°) | `Turn_Control/Turning_Straight_Mode` 한 줄 (`improved_patch.m`) |
| L | 기록 | `run.csv` + `config.json` | 위와 같음 + rosbag (원시 토픽 12 개 + 222 채널 + 설정). `U.log_bag` 로 켜고 끔, 기본 켬 | `bag_start.m`, `bag_stop.m`, `bag2run.m` |

- 쉬운 설명
    - I1: 로봇이 "이만큼 돌아라" 라는 명령을 받고도 바닥 마찰 때문에 늦게 따라가던 것을, 더 세게 밀도록 함
    - I2: 회전할 때 맞춘 방향과 직선 주행 때 원하는 방향이 2.5° 달라 직선 시작 직후 다시 돌던 것을, 처음부터 같은 방향으로 맞춤
    - L: 실험할 때마다 센서 원시값과 제어기 내부값을 모두 저장해, 나중에 필터·게인을 다시 맞출 수 있게 함

### 9.2 원본 대 개선 성능 (같은 동역학 모델)

![원본 대 개선](3_improved/1_img/v10_vs_v9.png)

*그림 6. 원본 v9 (회색) 대 개선 v10 (남색), ZK 톱니 잡음 포함. 위: Line2 중심 횡오차, 가운데: 펜 실제 횡오차, 아래: 출발 heading*

| 경우 | 첫 회전 시간 | 회전 끝 heading | Line1 중심 RMS | WP1 전환 횡오차 | 펜 실제 RMS / 최대 | Line2 중심 RMS / 최대 |
|---|---|---|---|---|---|---|
| 원본 v9 | 2.62 s | −92.0° | 4.1 | −5.2 | 2.22 / 6.19 | 6.9 / 13.2 |
| I1 만 | 2.62 s | −92.0° | 3.5 | −5.4 | 1.14 / 4.07 | 4.6 / 11.3 |
| 개선 v10 (I1 + I2) | 1.00 s | −87.7° | 4.6 | +5.3 | 2.29 / 8.17 | 4.2 / 6.8 |
| 원본 v9, ZK 잡음 0 | 2.62 s | −92.0° | 4.0 | −5.1 | 0.76 / 2.55 | 7.7 / 14.4 |
| 개선 v10, ZK 잡음 0 | 1.00 s | −87.7° | 4.6 | +5.3 | 0.77 / 8.17 | 3.4 / 5.7 |

- 단위 mm (시간·각도 제외). `improved_compare.m`, `3_improved/2_logs/compare10.mat`
- 판정
    - 첫 회전: 출발 heading −87.7° 가 새 목표 −87.5° 와 2° 이내라 회전 없이 바로 직선으로 진입 (원본은 펄스 5 회로 −92° 까지 돈 뒤 직선에서 다시 4° 되돌림)
    - Line2 중심: RMS 40 % 감소, 최대 49 % 감소. 진동 (원본 −13 mm 골) 이 사라짐
    - 펜 실제 RMS: 2.2 mm 로 같음. 잡음 0 에서도 0.76 대 0.77 로 같음 → 펜 오차의 대부분은 ZK 위치 잡음이며 제어기 개선으로 줄지 않음
    - 펜 최대 8.2 mm: Line2 시작 0.4 s 동안의 과도. 스테이지가 가운데에서 대기하다 30 mm/s 로 이동하는 시간 (실험 그래프에서도 Line2 시작에 −4 mm). 스테이지를 미리 옮기면 회전 중 펜이 내려가므로 바꾸지 않음
    - WP1 전환 횡오차: 크기 5 mm 로 같고 부호만 바뀜. Start → WP1 0.25 m 가 짧은 것이 원인이며 (8 장 8 번) 경로 설정으로 해결
- 정리 전후, 빌드 전후 결과가 같음을 확인 (222 채널 최대 차 0)

- 동영상: [7_videos/improved_live_view.mp4](7_videos/improved_live_view.mp4) (33.3 s 시뮬레이션, STL 3D 화면 + 오차 그래프, `sim_record([], f, 'improved_setup', 'improved_sim')`)

![개선판 동영상 장면](3_improved/1_img/v10_live_frame.png)

*그림 7. 개선 v10 동영상 장면 (t = 23.9 s, Line2 펜 내림)*

## 10. 실험용 코드 (8_experiment)

### 10.1 구성

- 원본 실험 폴더 (`1_original`) 의 .m 19 개를 그대로 복사하고, 아래만 바꿈

| 파일 | 바뀐 것 |
|---|---|
| `field_test.slx` | `build_field_test.m` 이 원본 모델에서 생성. I2 한 줄, 선 정리, 콜백 (rosbag) |
| `params_internal.m` | I1 (PID3 P 6, I 3), 모델 이름 |
| `setup_run.m` | `U.note = 'v10'`, 9 절 `U.log_bag = 1` 추가 |
| `runlog_columns.m` | Logging 정리 뒤에도 같은 열 이름을 읽도록 한 줄 |
| 추가 | `bag_start.m`, `bag_stop.m`, `bag2run.m`, `improved_patch.m`, `build_field_test.m`, `check_replace.m` |

- 실험 뒤 그림 (`plot_results.m`, `plot_heading.m`, `plot_zk_pf.m`) 은 그대로 유지. StopFcn 이 자동 실행

### 10.2 대체 가능 점검 (`check_replace.m`)

| 항목 | 원본 | field_test | 일치 |
|---|---|---|---|
| 발행 `/motor_pwm` | geometry_msgs/Point, QoS keep last 1 reliable volatile | 같음 | 예 |
| 발행 `/stage/target_pos` | geometry_msgs/Point, 같은 QoS | 같음 | 예 |
| 구독 `/imu/data` | sensor_msgs/Imu, QoS keep last 10 reliable volatile | 같음 | 예 |
| 구독 `/stage/pos` | geometry_msgs/PointStamped | 같음 | 예 |
| 구독 `/zerokey/position`, `/zerokey/vel`, `/zerokey/orientation` | PointStamped, TwistStamped, QuaternionStamped | 같음 | 예 |
| 구독 `/zerokey/seq`, `/zerokey/ins_seq`, `/zerokey/ins_state`, `/zerokey/us_state` | std_msgs/Int32 | 같음 | 예 |
| ROS 2 도메인 | MATLAB 환경 (`ROS_DOMAIN_ID`) | 같음. rosbag 노드도 같은 값 (없으면 63) | 예 |
| 솔버 | ode4, 0.01 s, StopTime inf, pacing on 1.0 | 같음 | 예 |
| 블록 종류별 수 (Goto/From/Bus Selector/Terminator 제외) | 36 종 | 같음 | 예 |
| 대시보드 연결 (ARM, 램프, 표시 15 개) | | 같음 | 예 |
| 차트·MATLAB Function 코드 | | `Turning_Straight_Mode` 한 줄만 다름 (I2) | 예 |
| runlog 열 | 222 | 같은 이름·순서 | 예 |
| StartFcn / StopFcn | `on_start` / `on_stop` | 같음 + `bag_start` / `bag_stop` | 예 |
| InitFcn | 경로 확인 + `setup_run` | 같음 (모델 이름만) | 예 |
| 컴파일 (update diagram) | | 오류 없음 | 예 |
| `/pen/cmd` | pen_node 가 발행 (모델 밖) | 같음. rosbag 에 기록 | 예 |

- 24 개 자동 점검 모두 일치. 실기 ROS 연결 시험은 실험 때 확인 필요

### 10.3 rosbag 기록

| 항목 | 내용 |
|---|---|
| 켜고 끄기 | `setup_run.m` 9 절 `U.log_bag = 1` (기본) / 0 |
| 위치 | `logs\YYYYMMDD_HHMMSS\bag` (run.csv 옆) |
| 원시 토픽 (수신 시각) | ZeroKey 7 개, `/imu/data`, `/stage/pos`, `/stage/target_pos`, `/motor_pwm`, `/pen/cmd` |
| 제어기 내부 | `/ins2v10/log` (Float64MultiArray, 10 ms 마다 222 채널), `/ins2v10/columns`, `/ins2v10/config` |
| 다시 읽기 | `bag2run('logs\...\bag')` → `from_bag\run.csv`, `config.json`, `raw_<토픽>.csv`. 이어서 `plot_results('logs\...\from_bag')` |
| 검증 | 11-29 실험 `run.csv` (6078 줄) → bag → 복원: 차 0, 그림 9 장 생성. 로컬 ROS 2 발행 시험: 50 / 50 / 5 메시지 모두 기록 |
| 실패 시 | 경고만 내고 Run 은 계속 |

## 11. 실행

MATLAB 에서 `2_baseline` 폴더로 이동 후:

```matlab
build_base            % 모델 생성 + 선·태그 점검 + 그림
sim_setup; out = sim('base_sim'); sim_metrics(out, true); sim_plot(out)
T = base_compare();          % 12 경우, 2_logs/compare.mat
sim_record             % ../7_videos/base_live_view.mp4
```

개선판 (`3_improved`):

```matlab
build_improved           % improved_sim.slx
T = improved_compare();         % v9 · I1 · v10 × ZK 잡음 1/0, 1_img/v10_vs_v9.png
```

실험 (`8_experiment`): [8_experiment/README_KO.md](../8_experiment/README_KO.md)

| 파라미터 (`prm_override` 로 덮어씀) | 예 |
|---|---|
| v9 파라미터 | `prm_override.ilos__CRAB_FF = 0`, `prm_override.pf__tau = 2` |
| 플랜트 | `mu_ts`, `slip_k`, `F_stall`, `esc_db_err` |
| 센서 | `zk_noise` (0 없음, 1 톱니, 2 백색), `zk_vbias`, `pen_err` |

## 12. 확인 필요 사항

| 항목 | 현재 설정 | 확인 대상 |
|---|---|---|
| 요 정지마찰 $\mu_{ts}$ | 0.52 (추정) | 제자리 회전 시작 PWM 측정 |
| 모터 힘 한계 | 100 N / 150 N | 궤도 정지 토크 |
| 횡 크리프 | 0.04 | 직선 주행 시 heading–진행방향 차 |
| ZeroKey 속도 바이어스 | 0 | 정지 로그 |
| `r_pen0` | (0.0247, 0.0020) m | 실측 (원본 주석상 미검증) |
| WP 전환 거리 | 0.015 m (차트) vs 0.03 m (주석) | 원 작성자에게 의도 확인 |
| STEP 조립체 | 좌표 추출 안 됨 | CAD 에서 태그·펜 좌표 직접 확인 |
| I1 게인 (P 6, I 3) | 시뮬레이션에서 2° stick-slip 튐 1 회 | 실기 Line 주행에서 heading 튐·PWM 포화 확인. 문제 시 P 4.5, I 2 로 낮춤 |
| I2 회전 목표 | `crab_ff` 2.5° 포함 | 실기에서 Line 진입 heading 오차 (그래프 R5) 가 1° 이하인지 확인 |
| 실험 모델 ROS 연결 | 자동 점검 24 항목 일치, 컴파일 확인 | 첫 실험 전 ARM 없이 토픽 수신 (대시보드 ZK rate, IMU rate) 확인 |
| rosbag 용량 | 11-29 실행 60 s 기준 약 8.5 MB (제어기 로그만) | 원시 토픽 포함 시 디스크 여유 |
