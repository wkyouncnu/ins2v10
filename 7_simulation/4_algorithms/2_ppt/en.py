# -*- coding: utf-8 -*-
"""English text of the algorithm deck: Korean source string -> English. Used when DECK_LANG=en."""
TR = {
    '벽면에서 직선을 따라 주행하며 펜으로 선을 그리는 궤도 로봇의 최종 제어 알고리즘 정리.':
        'Final control algorithm of a tracked robot that drives along straight lines on a wall and draws them with a pen.',
    '목차':
        'Contents',
    '추정 → 감시 → 유도 → 제어 → 배분의 순서로 정리함':
        'Estimation → supervision → guidance → control → allocation',
    '시스템과\n문제 정의':
        'System and\nProblem Definition',
    '대상 시스템: 자석 흡착식 궤도 로봇과 펜 스테이지':
        'Target System: Magnet-Adhesion Tracked Robot with Pen Stage',
    '차체 좌표계 기준 센서·펜 장착 위치와 주요 치수 (CAD 윗면도)':
        'Sensor and pen mounting positions in the body frame and main dimensions (CAD top view)',
    '좌표계와 heading 정의':
        'Coordinate Frames and Heading',
    '벽면을 바깥에서 볼 때의 관성 좌표계와 차체 좌표계':
        'Inertial and body frames, viewed from outside the wall',
    '기호 정의':
        'Nomenclature',
    '본 자료 전체에서 같은 기호를 같은 의미로 사용함':
        'Each symbol has one meaning throughout this deck',
    '제어 구조':
        'Control Architecture',
    '측정에서 궤도 PWM 까지 한 제어 주기 안의 신호 흐름':
        'Signal flow within one control period, from measurement to track PWM',
    'ZeroKey 측위':
        'ZeroKey positioning',
    '측정 유효성 검사':
        'Measurement gate',
    '위치 추정기':
        'Position estimator',
    '회전중심 변환':
        'Center-of-rotation transform',
    '펜 스테이지 보정':
        'Pen stage correction',
    'heading 추정':
        'Heading estimation',
    '안전 감시':
        'Safety supervisor',
    '미션 상태기계':
        'Mission state machine',
    '유도':
        'Guidance',
    '요 각속도 PI · 속도 PI+FF':
        'Yaw-rate PI · speed PI+FF',
    '궤도 PWM 배분':
        'Track PWM allocation',
    '로봇 (궤도 구동부)  ·  XY 스테이지':
        'Robot (track drive)  ·  XY stage',
    '측정 (벽면 운동 → ZeroKey 측위)':
        'Measurement (wall motion → ZeroKey positioning)',
    '추정':
        'Estimation',
    '감시 · 유도 · 제어 · 배분':
        'Supervision · guidance · control · allocation',
    '미션 상태기계 (Stateflow)':
        'Mission State Machine (Stateflow)',
    '활성 상태 하나가 유도 법칙을 선택하고 구간 번호를 관리함':
        'One active state selects the guidance law and manages the segment index',
    'Simulink 모델의 미션 차트 (오프스크린 내보내기)':
        'Mission chart of the Simulink model (exported off-screen)',
    '상태 추정':
        'State Estimation',
    '새 표본의 판정, 이상 표본의 기각, 측정 중단 뒤 재획득':
        'Acceptance of new samples, rejection of outliers, reacquisition after dropouts',
    '위치 추정기의 원리: 고정 이득 상보 필터':
        'Position Estimator Principle: Fixed-Gain Complementary Filter',
    '정확한 속도를 적분하고, 표류하는 위치 측정은 느리게만 반영함':
        'Integrate the accurate velocity; follow the drifting position measurement only slowly',
    '연속시간 등가 블록도: 속도 경로(고역)와 위치 경로(저역)의 합':
        'Continuous-time equivalent: velocity path (high-pass) plus position path (low-pass)',
    '시정수보다 빠른 위치 변화는 속도로, 느린 표류는 위치 측정으로 따라감':
        'Changes faster than the time constant follow the velocity; slow drift follows the position measurement',
    '위치 추정기: 이산 구현':
        'Position Estimator: Discrete Implementation',
    '예측 (매 0.01 s), 보정 (새 표본), 기각·재수렴 처리':
        'Prediction (every 0.01 s), correction (new sample), rejection and reconvergence',
    '위치 추정기: 시뮬레이션 결과':
        'Position Estimator: Simulation Result',
    '두 번째 직선 구간의 횡방향 위치, 톱니파 측정 오차 포함':
        'Cross-track position on the second straight segment, including the sawtooth measurement error',
    '회색: ZeroKey 측정, 점선: 참값 (태그), 남색: 추정값. 동일 폐루프 시뮬레이션, 구간 길이 21.3 s':
        'Grey: ZeroKey measurement; dashed: ground truth (tag); navy: estimate. Same closed-loop simulation, segment length 21.3 s',
    'heading 추정: 쿼터니언 비틀림 각':
        'Heading Estimation: Quaternion Twist Angle',
    '출발 순간의 절대 heading 에 이후 차체 수직축 회전각을 누적함':
        'Rotation about the body vertical axis accumulated onto the absolute heading at departure',
    '평면 투영과 회전중심 변환':
        'Planar Projection and Center-of-Rotation Transform',
    '측위 좌표를 관성 좌표계로 옮기고 태그 위치를 회전중심으로 변환함':
        'Positioning coordinates mapped to the inertial frame; tag position moved to the center of rotation',
    '유도와 제어':
        'Guidance and Control',
    '안전 감시: 준비 판정과 구동 중립 조건':
        'Safety Supervisor: Readiness and Neutral-Drive Conditions',
    '조건 하나라도 위반하면 좌우 PWM 을 중립으로 유지함':
        'Any violated condition holds both track PWMs at neutral',
    '웨이포인트 관리와 시작점 접근':
        'Waypoint Management and Start-Point Approach',
    '구간 번호로 현재 구간의 시작·끝 웨이포인트를 정함':
        'The segment index selects the start and end waypoints of the current segment',
    '직선 경로 추종: 기하와 오차 정의':
        'Straight-Line Tracking: Geometry and Error Definition',
    '구간 위를 기준 속도로 이동하는 가상 기준점을 차체 좌표 오차로 추종함':
        'A virtual reference point moves along the segment at the reference speed and is tracked through body-frame errors',
    '구간 벡터의 성분, 경로각, 가상 기준점, 차체 좌표 오차 (crab 각은 과장 표시)':
        'Segment vector components, path angle, virtual reference point, body-frame errors (crab angle exaggerated)',
    '직선 경로 추종: 유도 법칙':
        'Straight-Line Tracking: Guidance Law',
    '전진 오차는 속도 명령, 횡오차와 heading 오차는 요 각속도 명령에 반영함':
        'Along-track error drives the speed command; cross-track and heading errors drive the yaw-rate command',
    '제자리 선회: 목표 heading 과 선회 방향':
        'Point Turn: Target Heading and Turn Direction',
    '다음 구간의 목표 heading 을 직선 추종과 같은 기준으로 정함':
        'Target heading of the next segment set with the same reference as line tracking',
    '제자리 선회: 구동 상태기계':
        'Point Turn: Actuation State Machine',
    '정지마찰을 넘는 출발 펄스, 유지 구동, 예측 정지, 미세 펄스':
        'Breakaway kick, sustained drive, predictive stop, fine pulses',
    '정체 0.5 s':
        'stalled 0.5 s',
    '정지 예측':
        'stop predicted',
    '펄스 폭 경과':
        'pulse width elapsed',
    '재시작 (소각)':
        'restart (small)',
    '재시작 (대각)':
        'restart (large)',
    '요 각속도 PI 제어':
        'Yaw-Rate PI Control',
    '시작점 접근과 직선 추종에서 요 각속도 명령을 추종하는 조향 구동량':
        'Steering effort that tracks the yaw-rate command in start-point approach and line tracking',
    '선회 중 대체':
        'replaced in turn',
    '제자리 선회 중에는 Alg. 7 의 구동량으로 대체':
        'During a point turn, replaced by the effort of Alg. 7',
    '속도 제어: 명령 평활과 PI + 피드포워드':
        'Speed Control: Command Shaping and PI + Feedforward',
    '가속 한계와 저역통과로 명령을 다듬은 뒤 피드포워드와 PI 로 전진 구동량 생성':
        'Acceleration limit and low-pass shaping, then feedforward and PI produce the forward effort',
    '구동과\n보조 장치':
        'Actuation and\nAuxiliary Devices',
    '궤도 PWM 배분: 조향 우선 배분과 불감대 보상':
        'Track PWM Allocation: Steering Priority and Dead-Band Compensation',
    '조향이 PWM 진폭을 먼저 차지하고 전진은 남는 몫을 사용함':
        'Steering takes the PWM amplitude first; forward motion uses the remainder',
    'XY 스테이지 펜 보정':
        'XY Stage Pen Correction',
    '펜 명목점의 경로 위 수선의 발을 차체 좌표 스테이지 변위로 지령함':
        'Foot of the perpendicular from the nominal pen point to the path, commanded as a body-frame stage displacement',
    '주요 파라미터':
        'Main Parameters',
    '최종 제어기의 기본값':
        'Default values of the final controller',
    '참고문헌':
        'References',
    '궤도차량 동역학·추종 제어와 측위 관련 문헌':
        'Tracked-vehicle dynamics, tracking control and positioning',
    '제어기 원본 Simulink 모델: https://github.com/ThaiHoaBKDN/mc-robot-ins2v9-simulink':
        'Original Simulink model of the controller: https://github.com/ThaiHoaBKDN/mc-robot-ins2v9-simulink',
    '자석 흡착식 벽면 궤도 로봇의':
        'Straight-Line Path Tracking Control',
    '직선 경로 추종 제어 알고리즘':
        'of a Wall-Climbing Tracked Robot',
    '· UWB/초음파 측위(ZeroKey) 기반 위치·heading 추정':
        '· Position and heading estimation from UWB/ultrasonic positioning (ZeroKey)',
    '· 가상 기준점 추종 유도와 요 각속도 PI 제어':
        '· Virtual-reference-point guidance and yaw-rate PI control',
    '· 제자리 선회 구동 상태기계와 궤도 PWM 배분':
        '· Point-turn actuation state machine and track PWM allocation',
    '· XY 스테이지 펜 위치 보정':
        '· XY stage pen position correction',
    '모든 수식과 수치는 Simulink 모델의 MATLAB Function·Stateflow 코드와 파라미터 파일에서 확인한 값임':
        'All equations and values are taken from the MATLAB Function and Stateflow code and the parameter files of the Simulink model',
    '제어 주기 0.01 s, 위치·자세 측정 약 20 Hz, 모터·스테이지 명령 발행 20 Hz':
        'Control period 0.01 s; position and attitude measured at about 20 Hz; motor and stage commands published at 20 Hz',
    '로봇 구성과 치수':
        'Robot configuration and dimensions',
    '좌표계와 heading':
        'Frames and heading',
    '회전중심은 좌우 궤도 중심선의 중점으로 둠. ZeroKey 모바일 태그는 회전중심 앞 164.25 mm, 펜은 스테이지 중앙일 때 앞 24.67 mm 에 있음.':
        'The center of rotation is the midpoint of the left and right track center lines. The ZeroKey mobile tag is 164.25 mm ahead of it; the pen is 24.67 mm ahead with the stage centered.',
    '궤도 속도는 좌우 PWM 으로 개별 지령, 차체는 skid-steer 기구학':
        'Track speeds commanded individually by left and right PWM; skid-steer kinematics',
    '펜 위치는 XY 스테이지가 차체 좌표에서 독립적으로 보정':
        'Pen position corrected independently in the body frame by the XY stage',
    '관성 좌표계 x_I 는 위, y_I 는 왼쪽, z_I 는 벽 바깥. x_I × y_I = z_I 이므로 오른손 좌표계임. heading 은 x_I 에서 x_B 까지 z_I 축 기준 반시계 방향 각. Zou(2018)·Sabiha(2022) 의 궤도차량 정의(관성 좌표계 기준 차체 전진축의 각)와 같은 형식이며 축 이름만 벽면 배치에 맞춤.':
        'Inertial frame: x_I up, y_I left, z_I out of the wall. x_I × y_I = z_I, so the frame is right-handed. Heading is the counter-clockwise angle about z_I from x_I to x_B. Same form as the tracked-vehicle definition of Zou (2018) and Sabiha (2022) (angle of the body forward axis relative to the inertial frame); only the axis names are adapted to the wall.',
    'heading 은 관성 좌표계 첫째 축에서 차체 전진축까지의 반시계 방향 각 (위 0, 왼쪽 90°, 아래 180°)':
        'Heading: counter-clockwise angle from the first inertial axis to the body forward axis (up 0, left 90°, down 180°)',
    '첫째·둘째 축의 순서를 바꾸면 좌수계가 되어 요 각속도 되먹임의 부호가 반전됨':
        'Swapping the first and second axes gives a left-handed frame and reverses the sign of the yaw-rate feedback',
    '궤도차량 문헌의 정의(관성 좌표계에 대한 차체 전진축 각)와 같은 형식이며 축 이름만 벽면 배치에 맞춤':
        'Same form as the tracked-vehicle literature (angle of the body forward axis relative to the inertial frame); only the axis names are adapted to the wall',
    '기호':
        'Symbol',
    '의미':
        'Meaning',
    '단위':
        'Unit',
    '회전중심 위치 (관성 좌표계)':
        'Center-of-rotation position (inertial frame)',
    'ZeroKey 태그 위치·속도 측정':
        'ZeroKey tag position and velocity measurement',
    '태그 위치 추정값':
        'Tag position estimate',
    'heading, 요 각속도':
        'Heading, yaw rate',
    '요 각속도 측정·필터·명령':
        'Yaw rate: measured, filtered, command',
    '전진 속도 측정·명령·평활 명령':
        'Forward speed: measured, command, shaped',
    '전진·조향 구동량 (0.5 = PWM 진폭 전부)':
        'Forward and steering effort (0.5 = full PWM amplitude)',
    '제어 주기, 측정 주기':
        'Control period, measurement period',
    '현재 구간 시작·끝 웨이포인트':
        'Start and end waypoints of the current segment',
    '구간 벡터, 관성 좌표 성분':
        'Segment vector, inertial components',
    '경로각, crab 각 피드포워드':
        'Path angle, crab-angle feedforward',
    '경로 접선·법선 단위벡터':
        'Path tangent and normal unit vectors',
    '가상 기준점, 기준 속도':
        'Virtual reference point, reference speed',
    '차체 좌표 전·횡 오차, heading 오차':
        'Body-frame along- and cross-track errors, heading error',
    '태그·펜 장착 위치 (차체 좌표)':
        'Tag and pen mounting positions (body frame)',
    '궤도 중심 간 거리의 절반':
        'Half the distance between track centers',
    '연산자: 각도 정규화와 포화 함수를 다음과 같이 정의함':
        'Operators: angle wrapping and saturation are defined as follows',
    '윗줄은 추정, 아랫줄은 감시·유도·제어·배분. 펜 스테이지 보정은 로봇 제어와 독립인 가지임.':
        'Top row: estimation; bottom row: supervision, guidance, control, allocation. Pen stage correction is a branch independent of robot control.',
    'Simulink 모델의 Stateflow 차트를 그대로 내보낸 그림임. 전이 조건의 입력은 모두 1 스텝 지연을 거침.':
        'Stateflow chart of the Simulink model exported as is. All transition inputs pass through a one-step delay.',
    '선회 종료 조건에는 제자리 선회 상태기계의 정지 판정 (요 각속도 2°/s 미만) 이 함께 들어감':
        'The turn exit condition also includes the stop decision of the point-turn state machine (yaw rate below 2°/s)',
    '도달 반경 15 mm. 웨이포인트 2 개일 때 선회와 직선 추종을 두 번씩 거친 뒤 정지':
        'Arrival radius 15 mm. With two waypoints the robot turns and tracks a line twice, then stops',
    '각 상태의 출력은 하나의 명령 벡터로 병합되어 제어 블록에 전달됨':
        'The outputs of all states are merged into one command vector for the control blocks',
    '위치 추정기 (상보 필터)':
        'Position estimator (complementary filter)',
    '기본 시험 설정에서는 스텝 검사가 기록 전용이고 벽 수직 거리 범위를 벗어난 표본만 버림. 실제 이상치 제거는 위치 추정기의 혁신 게이트가 담당함.':
        'In the default test configuration the step checks are logged only and only samples outside the wall-normal range are discarded. Actual outlier rejection is done by the innovation gate of the position estimator.',
    '상태: 무측정 → 획득 → 추적, 측정 중단 시 정체, 재획득 위치 급변 시 고장':
        'States: no measurement → acquire → track; stale on dropout; fault on a position jump at reacquisition',
    '시험 설정에서는 스텝 검사를 기록에만 사용하고 범위 밖 표본만 기각':
        'In the test configuration the step checks are logged only; out-of-range samples are rejected',
    '칼만 필터도 파티클 필터도 아님. 속도 적분(고주파 경로)과 위치 측정(저주파 경로)을 시정수 4 s 로 섞는 상보 필터이며, 공분산을 갱신하지 않는 정상상태 칼만 필터와 같은 구조임.':
        'Neither a Kalman filter nor a particle filter. A complementary filter that blends velocity integration (high-frequency path) and position measurement (low-frequency path) with a 4 s time constant; equivalent to a steady-state Kalman filter without covariance update.',
    'ZeroKey 위치: 1–2 s 동안 서서히 표류한 뒤 초음파 재정렬 순간 되돌아가는 톱니파 오차':
        'ZeroKey position: sawtooth error that drifts slowly over 1–2 s and snaps back at each ultrasonic realignment',
    'ZeroKey 속도: 톱니파 성분이 거의 없어 단기 적분에 적합':
        'ZeroKey velocity: almost free of the sawtooth component, suited to short-term integration',
    '매 제어 주기 속도 적분으로 예측, 새 위치 표본마다 혁신의 일정 비율만 보정':
        'Prediction by velocity integration every control period; a fixed fraction of the innovation corrected at each new position sample',
    '칼만 필터·파티클 필터가 아닌 고정 이득 관측기. 공분산 갱신이 없는 정상상태 칼만 필터와 같은 구조':
        'Fixed-gain observer, not a Kalman or particle filter; same structure as a steady-state Kalman filter without covariance update',
    '정지·제자리 선회 중에는 예측을 멈추고 보정만 함. 2 s 동안 연속 기각되면 센서가 실제로 이동한 것으로 보고 큰 이득으로 재수렴함.':
        'Prediction stops during stops and point turns; only correction runs. After 2 s of continuous rejection the sensor is taken to have really moved and the estimate reconverges with a large gain.',
    '표준편차는 4.9 mm 에서 2.6 mm 로 줄었음. 평균 편차는 센서 톱니파 오차의 평균 성분으로 위치 측정만으로는 관측할 수 없음.':
        'The standard deviation drops from 4.9 mm to 2.6 mm. The mean offset is the mean component of the sensor sawtooth error and cannot be observed from position measurements alone.',
    '톱니파의 되돌림이 제거되어 변동 성분이 약 절반으로 감소':
        'Sawtooth snap-backs removed; fluctuation roughly halved',
    '평균 편차는 센서 오차의 평균 성분이며 위치 측정만으로는 관측 불가':
        'Mean offset: mean component of the sensor error, unobservable from position alone',
    '참값의 완만한 굴곡(로봇의 실제 횡이동)은 추정값이 따라감':
        'The estimate follows the gentle curvature of the truth (actual lateral motion)',
    '절대 heading 은 출발 직전 1 s 창의 원형 평균으로 한 번 정함. 이후에는 출발 순간 쿼터니언에 대한 상대 회전의 차체 수직축 비틀림 각을 누적함. 5° 이상 점프는 두 표본 확인 뒤 받아들임.':
        'The absolute heading is set once from the circular mean over a 1 s window before departure. Afterwards the twist angle about the body vertical axis of the rotation relative to the departure quaternion is accumulated. Jumps of 5° or more are accepted after two confirming samples.',
    'Xsens IMU 는 heading·위치에 사용하지 않음 (기록과 경고 전용)':
        'The Xsens IMU is not used for heading or position (logging and warnings only)',
    '쿼터니언 상대 회전의 수직축 성분만 사용하여 벽면 기울기의 영향을 줄임':
        'Only the vertical-axis component of the relative quaternion rotation is used, reducing the effect of wall inclination',
    '태그는 회전중심 앞 164 mm 에 있으므로 heading 으로 보정하지 않으면 제자리 선회 중 위치가 반지름 164 mm 의 원을 그림.':
        'The tag is 164 mm ahead of the center of rotation; without heading correction its position would trace a circle of 164 mm radius during a point turn.',
    '측위 월드 좌표의 위·왼쪽 성분을 관성 좌표계 첫째·둘째 성분으로 사용 (오른손 좌표계 유지)':
        'Up and left components of the positioning world frame used as the first and second inertial components (right-handed frame kept)',
    '벽 수직 거리 성분은 측정 유효성 검사에만 사용':
        'Wall-normal component used only in the measurement gate',
    '웨이포인트 관리':
        'Waypoint management',
    '가상 기준점 추종':
        'Virtual reference point tracking',
    '제자리 선회':
        'Point turn',
    '요 각속도 PI · 속도 제어':
        'Yaw-rate PI · speed control',
    '준비 판정은 측위 추적 상태, 자세 메시지 신선도, 출발 전 heading 정지, 웨이포인트 교시가 1 s 동안 함께 만족될 때 래치됨.':
        'Readiness latches when positioning is tracking, the attitude message is fresh, the heading is still before departure and the waypoints are taught, all for 1 s.',
    'IMU 는 준비 조건과 고장 판정에 들어가지 않음':
        'The IMU is not part of the readiness or fault conditions',
    '실시간 지연 감시는 기본 설정에서 경고 표시만 함':
        'Real-time delay monitoring only shows a warning in the default configuration',
    '첫 구간 시작점은 출발 시 회전중심 위치로 한 번 고정되므로 시작점 접근 상태는 거의 즉시 통과함.':
        'The start point of the first segment is fixed once to the center-of-rotation position at departure, so the start-point approach state passes almost immediately.',
    '구간 번호는 미션 상태기계가 직선 구간 종료마다 1 씩 증가':
        'The mission state machine increments the segment index at the end of each straight segment',
    '웨이포인트 선택은 한 주기 전 구간 번호를 사용 (대수 루프 차단)':
        'Waypoint selection uses the segment index of the previous period (breaks the algebraic loop)',
    '각 상태의 명령은 병합 블록에서 하나만 선택':
        'A merge block passes the command of the active state',
    '마지막 구간 종료 시 명령 0, 구동 중립, 2 s 뒤 실행 종료':
        'After the last segment: zero command, neutral drive, run ends 2 s later',
    '경로각은 구간 벡터의 관성 좌표 성분 d1(위), d2(왼쪽)로 정함. 기준점은 구간 진입 시각부터 기준 속도로 움직임. 그림의 crab 각은 보이도록 과장해 그림.':
        'The path angle follows from the inertial components d1 (up) and d2 (left) of the segment vector. The reference point moves at the reference speed from the segment entry time. The crab angle in the figure is exaggerated for visibility.',
    '구간 벡터 성분: 첫째 성분은 위, 둘째 성분은 왼쪽 방향':
        'Segment vector components: first component up, second component left',
    '경로각: 관성 좌표계 첫째 축에서 구간 방향까지의 반시계 방향 각':
        'Path angle: counter-clockwise angle from the first inertial axis to the segment direction',
    '목표 heading 에는 정상상태 횡미끄럼을 보상하는 crab 각 피드포워드를 더함':
        'A crab-angle feedforward that compensates the steady-state side slip is added to the target heading',
    '기준점이 구간 끝에 도달하면 기준 속도를 0 으로 두어 위치 정지형으로 접근함. 출력 포화 뒤 요 각속도 명령에 궤도 반폭을 곱해 조향 단위로 바꿈.':
        'When the reference point reaches the segment end, the reference speed is set to 0 for a position-stop approach. After output saturation the yaw-rate command is multiplied by the track half-width to give steering units.',
    '150° 를 넘는 선회는 항상 시계 방향으로 수행함. 이후 오차가 90° 안으로 들어올 때까지 같은 가지를 따라 연속 추적함.':
        'Turns larger than 150° are always made clockwise; the same branch is then tracked continuously until the error is within 90°.',
    '목표 heading 과 직선 추종의 heading 기준이 같으므로 선회 종료 직후 heading 계단이 없음':
        'Target heading and line-tracking heading share one reference, so there is no heading step after the turn',
    '선회 중 차체 전진축 방향의 모서리 위치 오차만 작은 속도로 보정':
        'During the turn only the corner position error along the body forward axis is corrected at low speed',
    '선회 구동 자체는 다음 장의 상태기계가 담당':
        'The turn actuation itself is handled by the state machine on the next slide',
    '궤도 로봇은 제자리 선회의 정지마찰이 커서 작은 명령으로는 움직이지 않음. 큰 출발 구동량으로 시작하고, 움직이면 낮은 수준으로 유지하며, 남은 각이 예측 정지각보다 작으면 끊음. 작은 오차는 펄스로 맞춤.':
        'The static friction of a point turn is large, so small commands do not move the robot. It starts with a large breakaway effort, holds a lower level once moving, and cuts off when the remaining angle is below the predicted stopping angle. Small errors are trimmed with pulses.',
    '이산 병렬형 PI, 출력 제한 0.5, 적분 clamping. 측정은 쿼터니언 비틀림 각 미분을 3 Hz 로 거른 값. 직선 추종 진입·이탈 순간 적분기를 0 으로 둠.':
        'Discrete parallel PI, output limit 0.5, integrator clamping. Measurement: derivative of the quaternion twist angle filtered at 3 Hz. The integrator is reset on entering and leaving line tracking.',
    '적분기 초기화: 직선 추종 진입·이탈 순간':
        'Integrator reset: on entering and leaving line tracking',
    '안티와인드업: 출력 포화 시 적분 정지 (clamping)':
        'Anti-windup: integration stops while the output saturates (clamping)',
    '선회·정지 중에는 적분기를 비우고 피드포워드만 사용함. 속도 측정 감시가 실패하면 적분을 멈추고 피드포워드만 사용함.':
        'During turns and stops the integrator is cleared and only the feedforward is used. If the speed-measurement check fails, integration stops and only the feedforward is used.',
    '조향 구동량이 양수이면 오른쪽 궤도가 빨라 반시계 방향으로 회전함. 불감대 보상은 방향별 값이며 부호 전환 부근은 20 µs 구간에서 선형으로 이어 붙임. 오른쪽 모터는 장착 방향이 반대라 1500 에서 뺌.':
        'Positive steering effort makes the right track faster and turns the robot counter-clockwise. Dead-band compensation is direction-dependent and blended linearly over 20 µs around the sign change. The right motor is mounted reversed and is subtracted from 1500.',
    '조향 구동량 양수 → 오른쪽 궤도가 빠름 → 반시계 방향 선회 (heading 증가)':
        'Positive steering effort → right track faster → counter-clockwise turn (heading increases)',
    '오른쪽 모터는 장착 방향이 반대이므로 중립값에서 뺌':
        'The right motor is mounted reversed, so it is subtracted from the neutral value',
    '로봇 제어와 독립임. 두 번째 구간 이후 직선 추종 중에만 보정하고 그 외에는 스테이지 중앙을 유지함. 펜 장착 위치는 실측 검증이 남아 있음.':
        'Independent of robot control. Correction runs only during line tracking from the second segment on; otherwise the stage stays centered. The pen mounting position still needs verification by measurement.',
    '입력 위치는 회전중심이 아닌 태그 위치 추정값':
        'The input position is the tag position estimate, not the center of rotation',
    '시작점에서 첫 웨이포인트까지는 펜을 쓰지 않으므로 보정하지 않음':
        'No correction from the start point to the first waypoint, where the pen is not used',
    '제어 주기 0.01 s, 측정 주기 0.05 s, 명령 발행 0.05 s':
        'Control period 0.01 s, measurement period 0.05 s, command publication 0.05 s',
    '[3] 의 차체 좌표 오차 기반 추종 법칙이 가상 기준점 추종의 기본형이며, 본 제어기는 전진 오차 포화와 crab 각 피드포워드를 더한 형태':
        'The body-frame error tracking law of [3] is the basic form of virtual reference point tracking; this controller adds along-track error saturation and a crab-angle feedforward',
    '[4] 의 상보 필터 구조(고역 경로 적분 + 저역 경로 보정)를 위치 추정에 적용':
        'The complementary filter structure of [4] (high-pass path integration + low-pass path correction) applied to position estimation',
    '구분':
        'Part',
    '주제':
        'Topic',
    '내용':
        'Content',
    '시스템과 문제 정의':
        'System and problem definition',
    '로봇 구성·치수, 좌표계와 heading 정의, 기호, 제어 구조, 미션 상태기계':
        'Robot configuration and dimensions, frames and heading, nomenclature, control architecture, mission state machine',
    '측정 유효성 검사, 위치 추정기(상보 필터), heading 추정(쿼터니언 비틀림 각), 회전중심 변환':
        'Measurement gate, position estimator (complementary filter), heading estimation (quaternion twist angle), center-of-rotation transform',
    '안전 감시, 웨이포인트 관리, 가상 기준점 추종, 제자리 선회 목표·구동, 요 각속도 PI, 속도 제어':
        'Safety supervisor, waypoint management, virtual reference point tracking, point-turn target and actuation, yaw-rate PI, speed control',
    '구동과 보조 장치':
        'Actuation and auxiliary devices',
    '궤도 PWM 배분, XY 스테이지 펜 보정, 주요 파라미터, 참고문헌':
        'Track PWM allocation, XY stage pen correction, main parameters, references',
    '항목':
        'Item',
    '값 (차체 좌표 [전진, 왼쪽])':
        'Value (body frame [forward, left])',
    '회전중심 (차체 좌표 원점)':
        'Center of rotation (body-frame origin)',
    '좌우 궤도 중심선의 중점':
        'Midpoint of the left and right track center lines',
    'ZeroKey 모바일 태그':
        'ZeroKey mobile tag',
    '펜 끝 (스테이지 중앙)':
        'Pen tip (stage centered)',
    '궤도 중심 간 거리':
        'Distance between track centers',
    'XY 스테이지 행정':
        'XY stage stroke',
    '50.8 mm × 50.8 mm (중앙 25.4 mm)':
        '50.8 mm × 50.8 mm (center 25.4 mm)',
    '차체 크기':
        'Body size',
    '센서·출력':
        'Sensor / output',
    '주기':
        'Rate',
    '제어 사용':
        'Use in control',
    'ZeroKey 위치·속도·쿼터니언':
        'ZeroKey position, velocity, quaternion',
    '약 20 Hz, 지연 약 50 ms':
        'About 20 Hz, latency about 50 ms',
    '위치·heading·요 각속도':
        'Position, heading, yaw rate',
    '미사용 (기록 전용)':
        'Not used (logging only)',
    '스테이지 엔코더':
        'Stage encoder',
    '스테이지 상태 확인':
        'Stage status check',
    '제어 연산 / 명령 발행':
        'Control computation / command output',
    '전 블록 / 모터·스테이지':
        'All blocks / motors and stage',
    '좌표계':
        'Frame',
    '축 정의':
        'Axes',
    '관계':
        'Relation',
    '관성 좌표계 (제어기)':
        'Inertial frame (controller)',
    '위, 왼쪽, 벽 바깥':
        'Up, left, out of wall',
    '차체 좌표계':
        'Body frame',
    '전진, 왼쪽, 벽 바깥':
        'Forward, left, out of wall',
    'ZeroKey 월드':
        'ZeroKey world',
    '왼쪽, 벽 바깥, 위':
        'Left, out of wall, up',
    '벽면 (시뮬레이터)':
        'Wall (simulator)',
    '오른쪽, 위, 벽 바깥':
        'Right, up, out of wall',
    '전이':
        'Transition',
    '조건':
        'Condition',
    '동작':
        'Action',
    '대기 → 시작점 접근':
        'Idle → start-point approach',
    '구간 번호 1':
        'Segment index 1',
    '시작점 접근 → 선회':
        'Start-point approach → turn',
    '선회 → 직선 추종':
        'Turn → line tracking',
    '구간 시작 시각 기록':
        'Record segment start time',
    '직선 추종 → 분기':
        'Line tracking → branch',
    '구간 번호 증가':
        'Increment segment index',
    '분기 → 선회':
        'Branch → turn',
    '다음 구간':
        'Next segment',
    '분기 → 정지':
        'Branch → stop',
    '명령 0, 구동 중립':
        'Zero command, neutral drive',
    '값':
        'Value',
    '마지막 채택 표본의 위치·속도·시각':
        'Position, velocity and time of the last accepted sample',
    '위치·속도 문턱':
        'Position and velocity thresholds',
    '표본 간격 하한':
        'Minimum sample interval',
    '벽 수직 방향 측정 (허용 범위)':
        'Wall-normal measurement (allowed range)',
    '추적 진입 시간, 중단 판정 시간':
        'Track entry time, dropout detection time',
    '측정의 특성':
        'Measurement characteristics',
    '추정 방법':
        'Estimation method',
    '방법':
        'Method',
    '상태·공분산':
        'State / covariance',
    '본 추정기와의 차이':
        'Difference from this estimator',
    '칼만 필터':
        'Kalman filter',
    '평균 + 공분산 갱신':
        'Mean + covariance update',
    '이득을 매 표본 계산. 본 방법은 이득 고정':
        'Gain computed every sample; fixed here',
    '파티클 필터':
        'Particle filter',
    '표본 집합':
        'Sample set',
    '비선형·다봉 분포용. 본 문제에 불필요':
        'For nonlinear, multimodal distributions; not needed here',
    '본 추정기 (상보 필터)':
        'This estimator (complementary filter)',
    '평균만':
        'Mean only',
    '이득 = 측정 주기 / 시정수 = 0.0125':
        'Gain = measurement period / time constant = 0.0125',
    '속도 측정값이 갱신되지 않은 시간':
        'Time since the velocity measurement last changed',
    '속도 정체 판정, 추측항법 허용 시간':
        'Velocity stale detection, dead-reckoning time limit',
    '마지막 정상 표본의 차체축 속력':
        'Body-axis speed of the last valid sample',
    '측정 주기, 시정수, 보정 이득':
        'Measurement period, time constant, correction gain',
    '혁신 게이트, 초기화 거리':
        'Innovation gate, reset distance',
    '재수렴 이득 배수 (연속 기각 2 s 후)':
        'Reconvergence gain factor (after 2 s of continuous rejection)',
    '예측 정지 속도 (지난 주기 평활 명령)':
        'Predictive stop speed (shaped command of the previous period)',
    '오차 (추정 − 참값)':
        'Error (estimate − truth)',
    'ZeroKey 측정':
        'ZeroKey measurement',
    '추정값':
        'Estimate',
    '표준편차':
        'Standard deviation',
    '평균 편차':
        'Mean offset',
    '절대 heading 부호·보정 상수':
        'Absolute heading sign and offset constants',
    '출발 직전 평균 창':
        'Averaging window before departure',
    '100 표본 (1 s)':
        '100 samples (1 s)',
    '출발 순간 쿼터니언':
        'Quaternion at departure',
    '요 각속도 저역통과 시정수':
        'Yaw-rate low-pass time constant',
    '측정 시각 간격 (하한)':
        'Measurement time interval (lower bound)',
    '태그 장착 위치 (차체 좌표)':
        'Tag mounting position (body frame)',
    '회전중심 → 유도·웨이포인트 판정':
        'Center of rotation → guidance and waypoint decisions',
    '태그 위치 → 펜 스테이지 보정':
        'Tag position → pen stage correction',
    '자세 메시지 경과 시간':
        'Age of the attitude message',
    '준비 허용 / 정체 판정 경과 시간':
        'Ready allowance / stale detection age',
    '출발 전 heading 정지, 웨이포인트 교시':
        'Heading still before departure, waypoints taught',
    '논리값':
        'Boolean',
    '준비 판정 지속 시간':
        'Readiness hold time',
    '측위 고장 코드':
        'Positioning fault code',
    '0 = 정상':
        '0 = normal',
    '선회 시간 초과 (누적 25 s)':
        'Turn timeout (cumulative 25 s)',
    '래치':
        'Latched',
    '속도 측정 감시 문턱':
        'Speed measurement check thresholds',
    '교시 웨이포인트 (관성 좌표)':
        'Taught waypoints (inertial frame)',
    '웨이포인트 수':
        'Number of waypoints',
    '출발 시 회전중심 위치 (한 번 고정)':
        'Center-of-rotation position at departure (fixed once)',
    '시작점 접근 거리·방향 이득':
        'Start-point approach distance and direction gains',
    '도달 반경':
        'Arrival radius',
    '명령 포화':
        'Command saturation',
    '구성':
        'Structure',
    '정지':
        'Stop',
    '기준 속도':
        'Reference speed',
    'crab 각 피드포워드':
        'Crab-angle feedforward',
    '전진·횡·heading 이득':
        'Along-track, cross-track and heading gains',
    '전진 오차 포화':
        'Along-track error saturation',
    '구간 진입 시각 (선회 종료)':
        'Segment entry time (end of turn)',
    '목표 heading (= 직선 추종 기준)':
        'Target heading (= line-tracking reference)',
    '시계 방향 강제 문턱':
        'Forced-clockwise threshold',
    '모서리 위치 유지 이득·속도 한계·불감대':
        'Corner hold gain, speed limit, dead band',
    '불감대 함수 (구간 안 0)':
        'Dead-band function (0 inside the band)',
    '출발 구동량 초기·증가율·최대':
        'Kick effort: initial, ramp rate, maximum',
    '유지 구동량':
        'Run effort',
    '펄스 구동량 초기·증가·최대':
        'Pulse effort: initial, increment, maximum',
    '예측 정지 기본각·예측 시간·역회전 문턱':
        'Predictive stop: base angle, look-ahead time, reverse-rate threshold',
    '방향별 불감대 보상 (반시계·시계)':
        'Direction-dependent dead-band compensation (CCW, CW)',
    '유효 PWM 진폭':
        'Effective PWM amplitude',
    '비례·적분 이득':
        'Proportional and integral gains',
    '궤도 반폭 (각속도 → 궤도 속도차)':
        'Track half-width (yaw rate → track speed difference)',
    '측정 저역통과 차단 주파수':
        'Measurement low-pass cut-off frequency',
    'PWM 차동 진폭 전부':
        'Full differential PWM amplitude',
    '가속·감속 한계 (선회·정지 시 0.5)':
        'Acceleration and deceleration limits (0.5 in turns and stops)',
    '명령 저역통과 차단 주파수':
        'Command low-pass cut-off frequency',
    '피드포워드·비례·적분 이득':
        'Feedforward, proportional and integral gains',
    '적분 한계':
        'Integrator limit',
    'PWM 진폭 전부':
        'Full PWM amplitude',
    '중립 주변 PWM 진폭':
        'PWM amplitude around neutral',
    '불감대 [좌 전진, 좌 후진, 우 전진, 우 후진]':
        'Dead band [left fwd, left rev, right fwd, right rev]',
    '불감대 보상 뒤 유효 진폭':
        'Effective amplitude after dead-band compensation',
    '보상 부호 전환 구간':
        'Compensation sign-change band',
    '스테이지 중앙일 때 펜 끝 (차체 좌표)':
        'Pen tip with the stage centered (body frame)',
    '스테이지 중앙':
        'Stage center',
    '스테이지 명령 속도 제한':
        'Stage command speed limit',
    '스테이지 목표·명령 [전진, 왼쪽]':
        'Stage target and command [forward, left]',
    'mm, 20 Hz 발행':
        'mm, published at 20 Hz',
    '블록':
        'Block',
    '웨이포인트':
        'Waypoints',
    '직선 추종':
        'Line tracking',
    '요 각속도 PI':
        'Yaw-rate PI',
    '속도 제어':
        'Speed control',
    'PWM 배분':
        'PWM allocation',
    '펜 스테이지':
        'Pen stage',
}
