# INS2v9 검증과 INS2v10 개선 (AVT-3C 벽면 로봇 + Zaber XY 스테이지 펜)

- 작성: 충남대학교 자율운항시스템공학과 윤원근 교수
- English: [README.md](README.md)

![원본 대 개선](7_ins2v9_verify/2_improved_sim/img/INS10_vs_INS9.png)

*그림 1. 같은 동역학 모델에서 원본 INS2v9 (회색) 대 개선 INS2v10 (남색)*

## 폴더

| 폴더 | 의미 | 문서 |
|---|---|---|
| `7_ins2v9_verify/1_simulation/` | 원본 INS2v9 제어기를 수정 없이 AVT-3C 동역학·Zaber 스테이지·센서 모델에 연결한 폐루프 시뮬레이션. 실험 증상 원인 분석 | [7_ins2v9_verify/README_KO.md](7_ins2v9_verify/README_KO.md) |
| `7_ins2v9_verify/2_improved_sim/` | 개선 INS2v10 제어기 + 같은 동역학. 원본과 성능 비교 | 같은 문서 9 장 |
| `7_ins2v9_verify/_tools/` | 모델 점검·그림 도구 | — |
| `8_ins2v10_experiment/` | 동역학 없는 실험용 INS2v10 (ROS 2 실기). 기존 실험 폴더를 그대로 대체 | [8_ins2v10_experiment/README_KO.md](8_ins2v10_experiment/README_KO.md) |

## 개선 요약

| 번호 | 내용 | 효과 (시뮬레이션) |
|---|---|---|
| I1 | 요 각속도 루프 PID3 게인 P 3 → 6, I 0.5 → 3 | Line2 중심 진동 감소 |
| I2 | 제자리 회전 목표에 `crab_ff` 포함 (코드 한 줄) | 첫 회전 2.62 → 1.00 s, 직선 진입 뒤 재회전 없음 |
| L | rosbag 기록 (원시 토픽 + 제어기 222 채널 + 설정), `U.log_bag` 기본 켬 | 사후 필터·게인 조정 |

- 원본 대 개선 (ZK 잡음 포함): Line2 중심 RMS 6.9 → 4.2 mm, 최대 13.2 → 6.8 mm. 펜 실제 RMS 2.2 mm 는 같음 (ZK 잡음 지배)

## 원본 받기

원본 INS2v9 는 이 저장소에 넣지 않음. 모델 생성 스크립트가 읽으므로 아래 위치에 clone.

```bash
git clone https://github.com/ThaiHoaBKDN/mc-robot-ins2v9-simulink 7_ins2v9_verify/ins2v9_original
cd 7_ins2v9_verify/ins2v9_original && git checkout d57978b
```

- 동영상 다시 만들기 (`INS9_record_live`) 에는 로봇 STL (`7_ins2v9_verify/4_CAD/AVT-3C.stl`) 이 필요하며 저장소에는 없음
- 필요 환경: MATLAB R2024b, Simulink, Stateflow, ROS Toolbox
