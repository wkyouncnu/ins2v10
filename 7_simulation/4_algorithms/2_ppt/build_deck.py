# -*- coding: utf-8 -*-
"""v10 controller algorithm deck (AVT-3C magnet-wall tracked robot + Zaber XY pen stage).
Korean body text, LaTeX equations (alt text 'LaTeX: <src>' for mt_replace.py), native ICRA-style diagrams.
Content: ../ALGORITHMS_draft.md (equations checked against the Simulink code).
Usage: py build_deck.py [out.pptx]"""
import os, sys, io, math
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
from deck_lib import *

ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))            # 7_simulation
IMG10 = os.path.join(ROOT, '3_improved', '1_img')
IMG9 = os.path.join(ROOT, '2_baseline', '1_img')
D = Deck()
T = lambda x: ('t', x); E = lambda x: ('e', x); H_ = lambda x: ('h', x); B = lambda x: ('b', x)
MONO = 'Consolas'
CODEBG = RGBColor(0xF7, 0xF8, 0xFA)
SRC = 'ALGORITHMS_draft.md'


# ------------------------------------------------------------------ helpers
def code(s, x, y, w, h, lines, size=9.5, head='Pseudocode'):
    """Monospace pseudocode box. Lines are placed verbatim (no automatic subscripts)."""
    need0 = len(lines) * size * 1.2 / 72 + 0.34
    if need0 < h:
        h = need0
    D.rect(s, x, y, w, h, fill=CODEBG, line=RULE, lw=0.75)
    D.text(s, x + 0.08, y + 0.03, w - 0.16, 0.2, head, 8.5, True, color=LGREY)
    t = s.shapes.add_textbox(Inches(x + 0.08), Inches(y + 0.22), Inches(w - 0.16), Inches(h - 0.26))
    tf = t.text_frame; tf.word_wrap = False
    tf.margin_left = tf.margin_right = tf.margin_top = tf.margin_bottom = 0
    for i, ln in enumerate(lines):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.line_spacing = 1.0
        r = p.add_run(); r.text = ln if ln else ' '
        r.font.size = Pt(size); r.font.name = MONO; r.font.color.rgb = BODY
    need = len(lines) * size * 1.2 / 72 + 0.3
    wide = max(len(l) for l in lines) * size * 0.55 / 72 + 0.16
    if need > h + 0.02:
        D.issues.append('code box tall on slide %d: %.2f > %.2f' % (len(D.p.slides), need, h))
    if wide > w + 0.02:
        D.issues.append('code box wide on slide %d: %.2f > %.2f' % (len(D.p.slides), wide, w))


def box(s, x, y, w, h, label, size=11, fill=WHITE, font=MONO, color=INK, lw=1.0, bold=False, italic=False):
    r = D.rect(s, x, y, w, h, fill=fill, line=INK, lw=lw)
    tf = r.text_frame; tf.word_wrap = True
    tf.margin_left = tf.margin_right = Inches(0.03); tf.margin_top = tf.margin_bottom = 0
    tf.vertical_anchor = MSO_ANCHOR.MIDDLE
    lines = label if isinstance(label, list) else [label]
    for i, ln in enumerate(lines):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.alignment = PP_ALIGN.CENTER
        rr = p.add_run(); rr.text = ln
        rr.font.size = Pt(size if i == 0 else size - 2); rr.font.name = font if i == 0 else FONT
        rr.font.color.rgb = color if i == 0 else GREY; rr.font.bold = bold and i == 0; rr.font.italic = italic
    return r


def N(t):
    """Code name: keep underscores literal (no automatic subscript)."""
    return t.replace('_', '_\u200b')


def lab(s, x, y, w, txt, size=9.5, color=INK, font=FONT, align=None, italic=False, h=0.22):
    return D.text(s, x, y, w, h, txt, size, False, italic, color=color, font=font, align=align)


def dot(s, x, y, r=0.035, fill=INK):
    D.rect(s, x - r, y - r, 2 * r, 2 * r, fill=fill, line=INK, lw=0.75, shape=MSO_SHAPE.OVAL)


def eqs(s, items, x, y, w, bottom, scale=1.55, size=12.5, gap=0.08):
    return D.flow(s, items, x=x, y=y, w=w, bottom=bottom, scale=scale, size=size, gap=gap)


def title_like(s):
    D.text(s, 0.45, 7.18, 6, 0.25, D.footer, 9, color=LGREY)
    D.text(s, 11.88, 7.18, 1.0, 0.25, '', 9, color=GREY, align=PP_ALIGN.RIGHT)


# =============================================================== 1 Title
s = D.p.slides.add_slide(D.blank)
s.background.fill.solid(); s.background.fill.fore_color.rgb = WHITE
D.text(s, 0.7, 1.55, 6.3, 0.6, 'Chungnam National University · Dept. of Autonomous Vehicle System Engineering', 11, True, color=GREY)
D.text(s, 0.7, 2.2, 6.2, 1.9, ['v10 제어기 알고리즘', 'Magnet-Wall Tracked Robot', 'AVT-3C + XY Pen Stage'], 30, True, color=NAVY, font=SERIF)
D.text(s, 0.7, 4.45, 5.9, 1.1, '자석 흡착식 궤도 로봇(skid-steer)의 벽면 직선 주행 제어기. ZeroKey 위치·자세 추정, 시간 기반 토끼 추종, 요 각속도 PI 루프, 제자리 회전 상태기계, 궤도 PWM 배분, Zaber XY 스테이지 펜 보정까지의 전 과정 정리', 13, color=GREY)
D.text(s, 0.7, 5.75, 5.9, 0.3, 'AI Field Robotics Lab', 12, True, color=BLUE)
D.img(s, os.path.join(IMG10, 'improved_sim.png'), 6.95, 1.6, 6.0, 4.3, 'Simulink 폐루프 모델 improved_sim (최상위)')
title_like(s)
s.notes_slide.notes_text_frame.text = 'v10 은 v9 에 두 가지 변경(I1 PID3 게인, I2 회전 목표 crab FF)을 더한 최종 개선판임. 수식은 모두 ALGORITHMS_draft.md 의 코드 대조 결과를 따름.'

# =============================================================== 2 Contents
s = D.slide('목차', 'v10 제어기: 구조 → 추정 → 유도·제어 → 결과', note='전체 구성임.')
D.table(s, [['Part', '주제', '내용'],
            ['', '요약', 'v10 정의, 변경 I1·I2, v9 대비 결과 요약'],
            ['A', '시스템과 전체 구조', '로봇·좌표계·센서 주기, Simulink 폐루프, 9 개 제어 상자와 SYS_BUS, 측정→PWM 식 사슬, 모드 상태기계'],
            ['B', '추정 (ZK_Input_PF)', 'ZK 게이트 상태기계, 위치 필터(예측·보정), 쿼터니언 비틀림 heading·요율 LPF, 평면 투영·태그 오프셋'],
            ['C', '유도와 제어', 'Guards, 웨이포인트 관리, 토끼 추종 법칙, 회전 목표(I2), PID3 요율 루프(I1), turn_ctrl, 속도 루프, PWM 배분, XY 펜 보정'],
            ['D', '파라미터와 결과', '주요 수치 표, v9 대 v10 시뮬레이션 비교, 미확인 사항, 참고문헌']],
        0.45, 1.4, 12.43, [0.7, 3.2, 8.5], 13, 0.62)
D.flow(s, [T('수식·수치 출처: ALGORITHMS_draft.md (Simulink 모델 improved_sim 의 MATLAB Function·Stateflow 코드와 파라미터 파일 대조). 슬라이드 표기는 간략화했으나 의미는 동일함.')], y=5.4, size=12)

# =============================================================== 3 Summary
s = D.slide('요약', 'v10 = v9 + I1 (요율 루프 게인) + I2 (회전 목표 crab FF)', ['v10'],
            cite='시뮬레이션: 동일 운동모델, ZK 톱니파 잡음 켬. 수치는 같은 조건의 v9·v10 폐루프 실행 결과.',
            note='결론부터 정리함. 개선은 두 가지이며, 회전 시간과 Line2 중심 횡오차가 줄었음. 펜 오차는 ZK 잡음이 지배하므로 거의 같음.')
eqs(s, [H_('v10 제어기'),
        B('AVT-3C 자석 흡착 궤도 로봇이 벽면 웨이포인트(WP) 사이를 직선 주행하고, Zaber XY 스테이지가 펜 끝을 직선 위에 유지함'),
        B('제어 주기 T_s = 0.01 s, ZeroKey(ZK) 위치·자세 약 20 Hz, PWM·스테이지 명령 발행 20 Hz'),
        H_('v10 변경 두 가지'),
        B('I1: PID3 요 각속도 PI 게인 K_P 3 → 6, K_I 0.5 → 3 /s (요율 루프 강화)'),
        E(r'\text{I2:}\quad \psi_{line}=\mathrm{atan2}(d_2,\,d_1)+\psi_{ff},\qquad \psi_{ff}=2.5^\circ'),
        B('I2 효과: 회전 종료 목표가 Line 의 heading 기준 θ_r = ψ_line + ψ_ff 와 같아져 Line 진입 직후의 heading 계단이 사라짐')],
    0.45, 1.3, 6.3, 6.85, scale=1.5, size=13)
D.table(s, [['지표 (mm, 잡음 켬)', 'v9', 'v10'],
            ['첫 제자리 회전 시간', '2.62 s', '1.00 s'],
            ['회전 종료 heading', '−92.0°', '−87.7°'],
            ['Line2 중심 횡오차 RMS / 최대', '6.9 / 13.2', '4.2 / 6.8'],
            ['펜 횡오차 RMS / 최대', '2.22 / 6.19', '2.29 / 8.17'],
            ['펜 횡오차 RMS (ZK 잡음 0)', '0.76', '0.77']],
        7.0, 1.4, 5.88, [3.0, 1.4, 1.4], 12, 0.42, hl={(1, 2): SHADE, (3, 2): SHADE})
D.flow(s, [B('회전 시간과 로봇 중심 오차가 개선됨'),
           B('펜 오차는 ZK 톱니파 잡음이 지배함. 잡음 0 에서는 두 판 모두 약 0.77 mm')], x=7.0, y=4.15, w=5.88, size=12.5, bottom=6.85)

# =============================================================== PART A
D.section('Part A', '시스템과\n전체 구조', ['로봇·좌표계·센서', '9 개 제어 상자와 SYS_BUS', '측정→PWM 식 사슬', '모드 상태기계'],
          pic=os.path.join(IMG10, 'improved_sim.png'), note='A 부는 로봇, 좌표계, 제어기 전체 구조임.')

# =============================================================== A1 robot, frames, sensors
s = D.slide('로봇과 좌표계', '제어기 좌표계: p₁ 위, p₂ 왼쪽 (벽을 마주 볼 때), heading ψ 는 +p₁ 에서 +p₂ 쪽', ['AVT-3C', 'ZeroKey', 'Xsens'],
            cite='좌표 정의: heading_src·plane_project·tag_offset 코드. 벽면 좌표는 운동모델(sim_setup) 정의.',
            note='제어기는 p1 위, p2 왼쪽 평면에서 동작함. (p1, p2) 순서는 p1 x p2 가 벽 바깥이 되도록 고른 것이며, (x, z) 순서로 쓰면 좌수계가 되어 각속도 피드백이 양되먹임이 됨.')
# frame drawing (left)
ox, oy = 1.35, 5.6
D.arrow(s, [(ox, oy), (ox, 1.75)]); D.sig(s, r'p_1', ox + 0.08, 1.7, 1.2)
D.arrow(s, [(ox, oy), (ox - 0.8, oy)]); D.sig(s, r'p_2', ox - 0.85, oy - 0.36, 1.2)
D.arrow(s, [(ox + 0.25, oy + 0.2), (ox + 1.1, oy + 0.2)], color=LGREY); lab(s, ox + 1.15, oy + 0.06, 1.6, '벽면 x (오른쪽)', 9.5, GREY)
lab(s, ox + 0.08, oy - 0.02, 1.5, '회전중심 기준', 9, GREY)
# robot rotated by psi = 35 deg (CCW, toward +p2 = left)
psi = math.radians(35); cx, cy = 3.25, 3.6
fx, fy = -math.sin(psi), -math.cos(psi)              # forward on screen
lx, ly = -math.cos(psi), math.sin(psi)               # left on screen
Lb, Wb = 1.7, 1.15
body = D.rect(s, cx - Wb / 2, cy - Lb / 2, Wb, Lb, fill=WHITE, line=INK, lw=1.0); body.rotation = -35
for sg in (-1, 1):
    tx, ty = cx + sg * lx * (Wb / 2 + 0.14), cy + sg * ly * (Wb / 2 + 0.14)
    tr = D.rect(s, tx - 0.1, ty - (Lb + 0.1) / 2, 0.2, Lb + 0.1, fill=SHADE, line=INK, lw=0.75); tr.rotation = -35
dot(s, cx, cy, 0.05)
tgx, tgy = cx + fx * 0.62, cy + fy * 0.62
dot(s, tgx, tgy, 0.05, fill=WHITE)
D.arrow(s, [(cx, cy), (cx + fx * 1.55, cy + fy * 1.55)]); D.sig(s, r'\mathbf{f}', cx + fx * 1.6 - 0.05, cy + fy * 1.6 - 0.3, 1.2)
D.arrow(s, [(cx, cy), (cx + lx * 1.15, cy + ly * 1.15)]); D.sig(s, r'\mathbf{l}', cx + lx * 1.2 - 0.18, cy + ly * 1.2 - 0.05, 1.2)
D.arrow(s, [(cx, cy), (cx, cy - 1.45)], color=LGREY, head=False)
D.sig(s, r'\psi', cx - 0.32, cy - 1.25, 1.2)
D.sig(s, r'\mathbf{p}_c', cx + 0.1, cy + 0.05, 1.1)
D.sig(s, r'\mathbf{r}_{tag}', tgx + 0.12, tgy - 0.12, 1.0)
lab(s, 2.2, 5.95, 3.6, '● 회전중심  ○ ZK 태그 (164 mm 전방)', 9.5, GREY)
# right: tables
D.table(s, [['좌표계', '정의'],
            ['제어기 평면', 'p₁ = 위 (ZK 월드 z), p₂ = 왼쪽 (ZK 월드 x)'],
            ['heading ψ', '+p₁ 에서 +p₂ 쪽 (위 0, 왼쪽 +π/2, 아래 π)'],
            ['차체 축', 'f = [cos ψ; sin ψ] 전진, l = [−sin ψ; cos ψ] 왼쪽'],
            ['벽면 (운동모델)', 'x = −p₂ (오른쪽 +), y = p₁ (위 +), ψ_h = ψ_wall − π/2'],
            ['ZK 월드', '[x_zk 왼쪽; y_zk 벽 바깥; z_zk 위] = [p₂; 벽거리; p₁]']],
        5.75, 1.35, 7.13, [1.7, 5.4], 11.5, 0.36)
D.table(s, [['센서·출력', '주기', '제어 사용'],
            ['ZeroKey 위치·속도·쿼터니언', '약 20 Hz (지연 50 ms)', '위치 필터, heading, 요율'],
            ['Xsens IMU', '100 Hz', '미사용 (로그·경고 전용)'],
            ['스테이지 엔코더', '20 Hz', 'XY_PenCtrl 상태 확인'],
            ['제어 연산', 'T_s = 0.01 s', '모든 상자'],
            ['PWM·스테이지 명령', '20 Hz (Rate Transition)', '모터·스테이지 토픽']],
        5.75, 3.7, 7.13, [2.6, 2.2, 2.33], 11.5, 0.36)
D.flow(s, [B('R(ψ) = [cos ψ, −sin ψ; sin ψ, cos ψ] 를 (p₁, p₂) 평면에서 사용함. Xsens 는 heading·위치 어디에도 쓰지 않음')], x=5.75, y=6.3, w=7.13, size=11, bottom=6.92)

# =============================================================== A2 Simulink closed loop
s = D.slide('Simulink 폐루프 모델', '제어기 상자 + 로봇·스테이지 운동모델 + 센서 모델', ['improved_sim.slx'],
            note='폐루프 모델 최상위와 Controller 내부임. Controller 는 실험 모델과 같은 코드를 쓰고, 플랜트와 센서는 시뮬레이션 전용임.')
D.img(s, os.path.join(IMG10, 'improved_sim.png'), 0.45, 1.3, 6.3, 3.6, '최상위: Controller · RobotPlant · Sensors · StagePlant')
D.img(s, os.path.join(IMG10, 'improved_sim__Controller.png'), 6.9, 1.3, 5.98, 3.6, 'Controller 내부: 9 개 상자 + Logging')
D.table(s, [['블록', '내용'],
            ['RobotPlant', 'PWM → 가상 ESC(데드밴드) → 궤도 속도 1차 지연 → 내부 속도 PI → 궤도 힘 → Zou(2018) 궤도차량 동역학, 고정 스텝 0.5 ms'],
            ['Sensors', 'ZeroKey: 50 ms 지연, 20 Hz, 톱니파 위치 오차(1–2 s 고정 간격), heading 잡음 0.05°. Xsens 100 Hz. 스테이지 엔코더 20 Hz'],
            ['StagePlant', 'ZOH 0.04 s → 사다리꼴 궤적(104 mm/s, 500 mm/s²) → 서보 → 엔코더 (0–50.8 mm)'],
            ['PenTrace', '참값 펜·중심 위치의 WP1→WP2 직선 횡오차 e_pen, e_c (평가 전용)']],
        0.45, 5.0, 12.43, [1.6, 10.8], 11, 0.36)

# =============================================================== A3 architecture diagram
s = D.slide('제어기 구조: 9 개 상자와 SYS_BUS', '모든 상자는 SYS_BUS 하나를 읽고 자기 버스를 씀 (왼쪽 → 오른쪽 실행 흐름)', ['Controller'],
            note='원본 구조를 그대로 유지함. 각 상자는 9 개 상자 출력 버스를 묶은 SYS_BUS 를 입력으로 받고, 자기 이름의 버스를 출력함. 상자 사이의 대수 루프는 Unit Delay 로 끊음.')
names = ['ROS_IO', 'ZK_Input_PF', 'Guards', 'Mission_Chart', 'Line_Tracking', 'Turn_Control', 'Speed_Loop', 'PWM_Out', 'XY_PenCtrl']
roles = ['입출력 배선', '위치·heading 추정', '안전 게이트', '모드·WP', '토끼 추종', '요율·회전', '속도 PI+FF', 'PWM 배분', '펜 스테이지']
bw, gap, x0, by, bh = 1.2, 0.165, 0.62, 1.75, 0.82
busy = 3.35
D.rect(s, 0.55, busy - 0.05, 12.25, 0.1, fill=INK)
lab(s, 11.7, busy + 0.08, 1.2, 'SYS_BUS', 10, INK, MONO)
for i, (n, r) in enumerate(zip(names, roles)):
    x = x0 + i * (bw + gap)
    box(s, x, by, bw, bh, [n, r], 10 if len(n) < 12 else 9.5, fill=SHADE if n == 'Turn_Control' else WHITE)
    D.arrow(s, [(x + bw * 0.3, busy - 0.05), (x + bw * 0.3, by + bh)])            # reads SYS_BUS
    D.arrow(s, [(x + bw * 0.7, by + bh), (x + bw * 0.7, busy - 0.05)])            # writes its bus
lab(s, x0 - 0.1, busy + 0.08, 4.0, '↑ 읽기: SYS_BUS     ↓ 쓰기: <상자>_bus', 9.5, GREY)
D.arrow(s, [(0.15, by - 0.25), (x0 + 0.3, by - 0.25), (x0 + 0.3, by)]); lab(s, 0.1, by - 0.5, 1.4, 'sensors [32]', 9.5, INK, MONO)
D.arrow(s, [(x0 + 0.9, by), (x0 + 0.9, by - 0.25), (x0 + 1.75, by - 0.25)]); lab(s, x0 + 1.8, by - 0.37, 2.2, 'pwm, stage (20 Hz)', 9.5, INK, MONO)
D.table(s, [['상자', '주 입력', '주 출력', '핵심 연산'],
            ['ZK_Input_PF', 'ZK x y z, 속도, 쿼터니언, v_cmd_sc(지연)', 'p1_ctl, p2_ctl, yaw, u, rate_ctrl, zk_gstate', '게이트, 위치 필터, 비틀림 heading, 태그 오프셋'],
            ['Guards', 'zk_gstate, ori_age, abs_ok, mission_done', 'ig_ready, pwm_hold, vel_ok', 'READY 래치, PWM 중립 조건'],
            ['Mission_Chart', 'p_ctl, yaw, ready, dist_2, th_err_2, tc_exit_ok', '모드 4 개, WP1, WP2, wp_idx, V_cmd', 'Stateflow, 웨이포인트 관리, 명령 Merge'],
            ['Line_Tracking', 'WP1, WP2, p_ctl, yaw, time, t_state4_start', 'v_cmd, k_w·ω_cmd, dist_to_WP2', '시간 기반 토끼 추종'],
            ['Turn_Control', 'k_w·ω_cmd, k_w·ω_f, th_err, rate_ctrl, pwm_hold', 'tc_W, th_err_2, tc_exit_ok, turn_timeout', 'PID3 (I1), 회전 목표 (I2), turn_ctrl'],
            ['Speed_Loop', 'v_cmd, u, w_meas, vel_ok, turn_or_stop', 'V (speed_control), v_cmd_sc, W_cmd', '명령 평활, PI + FF, 요율 LPF'],
            ['PWM_Out', 'V, W, pwm_hold', 'left_out, right_out', '회전 우선 배분, 데드밴드 보상'],
            ['XY_PenCtrl', 'p_tag, yaw, mode, WP1, WP2, wp_idx', 's_cmd [mm]', '직선 위 수선의 발 → 스테이지 변위']],
        0.45, 3.75, 12.43, [1.55, 3.9, 3.7, 3.3], 10, 0.355)

# =============================================================== A4 equation chain
s = D.slide('측정에서 PWM 까지: 식 사슬', '한 제어 주기(0.01 s)에 계산되는 8 개 식', ['ZK → PWM'],
            note='전체 파이프라인을 8 개 식으로 요약함. 각 식의 세부는 B 부와 C 부의 해당 슬라이드에 있음.')
chain = [(r'\mathbf{p}_{raw}=\begin{bmatrix}z_{zk}\\ x_{zk}\end{bmatrix},\qquad \dot{\mathbf{p}}=\begin{bmatrix}\dot z_{zk}\\ \dot x_{zk}\end{bmatrix}', 'ZK_gate, plane_project', '게이트 통과 표본 유지, 제어기 평면 투영'),
         (r'\hat{\mathbf{p}}_{k+1}=\hat{\mathbf{p}}_k+T_s\,\dot{\mathbf{p}}\,[\,|v_{s,k-1}|\ge v_h\,],\qquad \hat{\mathbf{p}}\leftarrow\hat{\mathbf{p}}+\frac{T_{zk}}{\tau}\left(\mathbf{p}_{raw}-\hat{\mathbf{p}}\right)', 'PF_filter', '속도 적분 예측, 새 표본에서 보정 (|ν| < g)'),
         (r'\psi=\mathrm{wrap}(\theta_0+\Delta\psi_{bz}),\quad \Delta\psi_{bz}=2\ \mathrm{atan2}(q_{r,z},q_{r,w}),\quad \mathbf{q}_r=\mathbf{q}_0^{*}\otimes\mathbf{q},\quad \omega_m=\mathrm{LPF}_{\tau_r}\left(\frac{\Delta\psi}{\Delta t}\right)', 'heading_src', '쿼터니언 비틀림 heading, 요율'),
         (r'\mathbf{p}_c=\hat{\mathbf{p}}-R(\psi)\,\mathbf{r}_{tag}', 'tag_offset', '태그 → 회전중심'),
         (r'\mathbf{p}_r=\mathbf{w}_1+\min(V_rt_L,\,L)\,\mathbf{t},\quad \begin{bmatrix}e_x\\ e_y\end{bmatrix}=R(\psi)^{\top}(\mathbf{p}_r-\mathbf{p}_c),\quad e_\theta=\mathrm{wrap}(\psi_{line}+\psi_{ff}-\psi)', 'Line_Tracking', '토끼 위치, 차체 좌표 오차'),
         (r'v_{cmd}=v_r\cos e_\theta+K_x\,\mathrm{sat}_{e_{max}}(e_x),\qquad \omega_{cmd}=K_ye_y+K_\theta\sin e_\theta', 'Line_Tracking', '유도 법칙'),
         (r'W=\mathrm{sat}_{0.5}\left(K_Pe_\omega+K_IT_s\sum e_\omega\right),\quad e_\omega=k_w\left(\mathrm{sat}(\omega_{cmd})-\mathrm{LPF}_{f_c}(\omega_m)\right),\quad V=\mathrm{sat}\left(K_{FF}v_s+K_p(v_s-u)+x_i\right)', 'PID3, Speed_Loop', '요율 PI (I1), 속도 PI + FF'),
         (r'L=T-S,\ \ R=T+S,\ \ T=\frac{V}{0.5}P_e,\ \ S=\frac{W}{0.5}P_e,\qquad \mathrm{PWM}_L=1500+L+d_L,\ \ \mathrm{PWM}_R=1500-(R+d_R)', 'calc_pwm_v2', '배분, 데드밴드 보상')]
y = 1.32; rh = 0.68
for i, (src, blk, desc) in enumerate(chain, 1):
    lab(s, 0.45, y + 0.2, 0.45, '(%d)' % i, 12, BLUE, SERIF)
    png, ww, hh = tex(src)
    sc = min(1.45, 9.0 / (ww / 72), (rh - 0.06) / (hh / 72))
    D.eq(s, src, 0.95, y + (rh - hh / 72 * sc) / 2, sc)
    lab(s, 10.15, y + 0.1, 2.75, blk, 10, INK, MONO)
    lab(s, 10.15, y + 0.33, 2.75, desc, 9.5, GREY)
    if i < len(chain):
        D.rect(s, 0.45, y + rh + 0.005, 12.43, 0.006, fill=RULE)
    y += rh + 0.01

# =============================================================== A5 mode state machine
s = D.slide('모드 상태기계 (Mission_Chart)', 'Stateflow: 활성 모드 하나가 (v, k_w ω) 명령을 정하고 cmd_merge 가 선택', ['Stateflow'],
            note='모드 전이 조건은 모두 Unit Delay 를 거친 신호로 판정함. 기본 WP 2 개일 때 Turning 과 Line 을 두 번씩 거침.')
yb, hb = 1.85, 0.7
st = [('Wait_Ready', 0.5, 1.75), ('Goto_Start_Position', 2.95, 2.25), ('Turning_Straight', 5.95, 1.95), ('Line_Tracking', 8.85, 1.75)]
for n, x, w in st:
    box(s, x, yb, w, hb, n, 11, fill=SHADE if n == 'Turning_Straight' else WHITE)
box(s, 11.3, yb, 1.5, hb, 'Stop_Destination', 10)
jx, jy = 11.0, yb + hb + 0.75
D.rect(s, jx - 0.1, jy - 0.1, 0.2, 0.2, fill=WHITE, line=INK, lw=1, shape=MSO_SHAPE.OVAL); lab(s, jx - 0.06, jy + 0.12, 0.3, 'J', 10, INK, SERIF)
ym = yb + hb / 2
D.arrow(s, [(0.15, ym), (0.5, ym)])
D.arrow(s, [(2.25, ym), (2.95, ym)]); D.arrow(s, [(5.2, ym), (5.95, ym)]); D.arrow(s, [(7.9, ym), (8.85, ym)])
D.arrow(s, [(10.6, yb + hb), (10.6, jy), (jx - 0.1, jy)], head=True)
D.arrow(s, [(jx + 0.1, jy), (12.05, jy), (12.05, yb + hb)])
D.arrow(s, [(jx, jy + 0.1), (jx, jy + 0.55), (6.9, jy + 0.55), (6.9, yb + hb)])
lab(s, 2.48, ym - 0.32, 0.4, '①', 11, BLUE); lab(s, 5.45, ym - 0.32, 0.4, '②', 11, BLUE); lab(s, 8.25, ym - 0.32, 0.4, '③', 11, BLUE)
lab(s, 10.3, jy - 0.55, 0.4, '④', 11, BLUE); lab(s, 7.1, jy + 0.6, 1.4, '⑤ wp_idx ≤ n', 10, INK); lab(s, 11.35, jy + 0.12, 1.5, '⑥ wp_idx > n', 10, INK)
D.table(s, [['', '전이', '조건 (차트 입력은 모두 Unit Delay 경유)', '동작'],
            ['①', 'Wait_Ready → Goto', 'ready > 0.5 ∧ armed > 0.5', 'wp_idx = 1'],
            ['②', 'Goto → Turning', 'dist_to_WP1 < 0.015 m', '시작점 = p_start 이므로 거의 즉시 통과'],
            ['③', 'Turning → Line', 'after(1.0 s) ∧ duration(|th_err| < 2° ∧ exit_ok) > 0.3 s', 'exit 에서 t_state4_start = time'],
            ['④', 'Line → J', 'dist_to_WP2 = s_rem < 0.015 m', 'wp_idx = wp_idx + 1'],
            ['⑤ / ⑥', 'J → Turning / Stop', 'wp_idx ≤ num_wps / wp_idx > num_wps', 'Stop: 명령 0, mission_done → PWM 중립, 2 s 뒤 정지']],
        0.45, 4.15, 12.43, [0.8, 2.3, 5.4, 3.9], 11, 0.38)
D.flow(s, [B('실제 순서(WP 2 개): Wait → Goto → Turning(시작점→WP1) → Line(시작점→WP1, 펜 정지) → Turning(WP1→WP2) → Line(WP1→WP2, 펜 보정) → Stop')],
       y=6.55, size=11.5, bottom=6.95)

# =============================================================== PART B
D.section('Part B', '추정\nZK_Input_PF', ['ZK 게이트 상태기계', '위치 필터 (예측·보정)', '쿼터니언 비틀림 heading', '태그 → 회전중심'],
          pic=os.path.join(IMG10, 'improved_sim__Controller__ZK_Input_PF.png'), note='B 부는 ZeroKey 측정에서 제어용 위치·heading·요율을 만드는 과정임.')

# =============================================================== B1 ZK gate
s = D.slide('ZK_gate: 표본 검출·스텝 게이트·재획득', '새 표본 = 헤더 스탬프 변화, 상태 gstate 0–4', ['ZK_Input_PF'],
            note='기본 test 프리셋에서는 스텝 게이트가 로그 전용이고 벽 수직 좌표 띠 밖 표본만 버림. 실제 이상치 제거는 위치 필터의 혁신 게이트가 담당함.')
eqs(s, [E(r'\mathbf{p}_{pred}=\mathbf{p}_{lv}+\mathbf{v}_{lv}\,\Delta t,\qquad \Delta t=\max(\Delta t_{min},\ s-s_{lv})'),
        E(r'r_1:\ \|\mathbf{p}-\mathbf{p}_{pred}\|>g_p,\qquad r_2:\ \frac{\|\mathbf{p}-\mathbf{p}_{lv}\|}{\Delta t}>g_v,\qquad r_4:\ y_{zk}\notin[y_{min},\,y_{max}]')],
    0.45, 1.3, 7.0, 2.55, scale=1.5)
# gate state machine (right top)
gx = 7.75; gy = 1.45
box(s, gx, gy, 1.15, 0.45, 'NO_DATA', 9.5); box(s, gx + 1.65, gy, 1.15, 0.45, 'ACQUIRE', 9.5); box(s, gx + 3.3, gy, 1.15, 0.45, 'TRACK', 9.5, fill=SHADE)
box(s, gx + 1.65, gy + 1.0, 1.15, 0.45, 'STALE', 9.5); box(s, gx + 3.3, gy + 1.0, 1.15, 0.45, 'FAULT', 9.5)
D.arrow(s, [(gx + 1.15, gy + 0.22), (gx + 1.65, gy + 0.22)]); D.arrow(s, [(gx + 2.8, gy + 0.22), (gx + 3.3, gy + 0.22)])
D.arrow(s, [(gx + 3.6, gy + 0.45), (gx + 3.6, gy + 0.72), (gx + 2.55, gy + 0.72), (gx + 2.55, gy + 1.0)])
D.arrow(s, [(gx + 1.95, gy + 1.0), (gx + 1.95, gy + 0.45)])
D.arrow(s, [(gx + 2.8, gy + 1.22), (gx + 3.3, gy + 1.22)])
lab(s, gx + 1.02, gy - 0.25, 0.8, 'side_ok', 8.5, GREY, MONO); lab(s, gx + 2.85, gy - 0.25, 0.8, 'acq_T', 8.5, GREY, MONO)
lab(s, gx + 3.68, gy + 0.6, 1.3, 't − t_lv > stale_T', 8.5, GREY, MONO); lab(s, gx + 1.1, gy + 0.62, 0.8, '재획득', 8.5, GREY)
lab(s, gx + 2.78, gy + 1.47, 1.0, 'fault ≠ 0', 8.5, GREY, MONO)
D.table(s, [['기호', '의미', '값'],
            ['p_lv, v_lv, s_lv', '마지막 채택 표본 위치·속도·스탬프', '–'],
            ['g_p / g_v', 'gate_pos / gate_v', '0.03 m / 0.5 m/s'],
            ['∆t_min', 'dt_min', '0.04 s'],
            ['[y_min, y_max]', '벽 수직 좌표 띠 side_min/max', '[0, 0.4] m'],
            ['gate_stop', '1 표본 거부, 0 로그 전용', '0 (test)'],
            ['stale_T / ok_T', 'STALE 판정 / TRACK 진입', '3.0 s / 1.0 s']],
        0.45, 3.3, 5.6, [1.5, 2.7, 1.4], 10.5, 0.33)
code(s, 6.25, 3.3, 6.63, 3.6,
     ['every 0.01 s:',
      '  if new stamp:',
      '    side_ok = side_min <= y <= side_max',
      '    NO_DATA  : side_ok -> accept, st = ACQUIRE',
      '    ACQ/TRACK: flags r1,r2,r4',
      '               gate_stop ? accept iff flags == 0',
      '                         : accept iff side_ok',
      '    STALE    : plausible = |p-p_lv| <= reacq_pos0',
      '                           + reacq_vel*(t - t_lv)',
      '               side_ok && (plausible || !gate_stop)',
      '                 -> accept, st = ACQUIRE',
      '               jump > reacq_fault -> fault_code = 2',
      '    if accept: p_lv, v_lv, s_lv, t_lv <- sample',
      '  ACQUIRE for acq_T -> TRACK',
      '  (ACQ|TRACK) && t - t_lv > stale_T -> STALE',
      '  output p_lv, v_lv (zero before first sample)'], 9.5)
D.flow(s, [B('test 프리셋: 스텝 게이트 로그 전용, 띠 밖 표본만 버림. 이상치 제거는 PF 혁신 게이트가 담당')], y=5.85, w=5.6, size=11, bottom=6.9)

# =============================================================== B2 position filter
s = D.slide('PF_filter: 위치 추정기 (예측·보정)', 'ZK 톱니파 오차(1–2 s 마다 되돌아가는 표류)를 속도 적분 + 느린 위치 보정으로 억제', ['ZK_Input_PF'],
            note='매 스텝 속도를 적분해 예측하고, 새 ZK 표본이 오면 시정수 4 s 로 천천히 위치 쪽으로 보정함. 정지·회전 중에는 예측을 끄고 보정만 함.')
eqs(s, [H_('예측 (매 0.01 s)'),
        E(r'\mathbf{v}_w=\begin{cases}\dot{\mathbf{p}} & t_{st}\le t_{vs}\\ s_u\,\mathbf{f}(\psi) & t_{vs}<t_{st}\le t_{vs}+t_{fb}\\ \mathbf{0} & h_{pf}=1\ \text{or otherwise}\end{cases},\qquad \hat{\mathbf{p}}\leftarrow\hat{\mathbf{p}}+T_s\,\mathbf{v}_w,\qquad h_{pf}=\left[\,|v_s(k-1)|<v_h\,\right]'),
        H_('보정 (새 ZK 표본)'),
        E(r'\boldsymbol{\nu}=\mathbf{p}_{raw}-\hat{\mathbf{p}},\quad \alpha=\frac{T_{zk}}{\tau},\qquad \hat{\mathbf{p}}\leftarrow\begin{cases}\mathbf{p}_{raw} & \|\boldsymbol{\nu}\|>d_{reset}\\ \hat{\mathbf{p}}+\min(1,\,k_{rc}\alpha)\,\boldsymbol{\nu} & \text{reconverging}\\ \hat{\mathbf{p}}+\alpha\,\boldsymbol{\nu} & \|\boldsymbol{\nu}\|<g\\ \hat{\mathbf{p}} & \text{rejected}\end{cases}')],
    0.45, 1.3, 7.3, 4.25, scale=1.45)
code(s, 0.45, 4.3, 7.3, 2.6,
     ['every 0.01 s:',
      '  first valid sample: p_hat = p_raw',
      '  t_st = time since ZK velocity last changed',
      '  v_w = t_st<=0.3 ? p_dot : t_st<=2.3 ? s_u*f(yaw) : 0',
      '  if |v_cmd_sc(k-1)| < 0.01: v_w = 0      # h_pf, hold',
      '  p_hat += Ts*v_w                         # prediction',
      '  if new ZK sample:  nu = p_raw - p_hat',
      '    |nu| > 0.5   -> p_hat = p_raw         # reset',
      '    reconverging -> p_hat += min(1, 8*alpha)*nu',
      '    |nu| < 0.15  -> p_hat += alpha*nu     # alpha = 0.0125',
      '    else reject; rejected > 2 s -> reconverging',
      '  p_tag = use_pos_filter ? p_hat : p_raw  # PF_Switch, 1'], 9.5)
D.table(s, [['기호', '의미', '값'],
            ['t_st', 'ZK 속도 값이 변하지 않은 시간', '–'],
            ['t_vs / t_fb', 't_v_stale / 추측항법 허용', '0.3 s / 2.0 s'],
            ['s_u', '마지막 정상 표본의 차체축 속력', 'ṗᵀf(ψ)'],
            ['T_zk, τ', 'Ts_zk, pf.tau', '0.05 s, 4.0 s'],
            ['α', '보정 이득 T_zk/τ', '0.0125'],
            ['d_reset / g', 'reset_dist / pf.gate', '0.5 m / 0.15 m'],
            ['k_rc', 'k_reconverge', '8'],
            ['t_reject_max', '연속 거부 → 재수렴', '2.0 s'],
            ['v_s(k−1), v_h', '1 스텝 지연 v_cmd_sc, pf_hold_vmin', '0.01 m/s']],
        7.95, 1.35, 4.93, [1.25, 2.4, 1.3], 10.5, 0.36)
D.flow(s, [B('h_pf = 1: Turning(모서리 유지 명령이 작을 때)·Stop·대기 중 예측 정지, 보정만 수행'),
           B('ZK 속도(/zerokey/vel)를 그대로 사용. 위치 차분 속도 vdp_* 는 로그 전용')], x=7.95, y=5.1, w=4.93, size=11, bottom=6.9)

# =============================================================== B3 heading
s = D.slide('heading_src: 쿼터니언 비틀림 heading 과 요율', 'ARM 순간의 절대 heading θ₀ + 이후 body-z 비틀림 누적. Xsens 는 제어에 쓰지 않음', ['ZK_Input_PF'],
            note='절대 heading 은 ARM 직전 1 s 창의 원형 평균으로 한 번 정하고, 이후는 ARM 순간 쿼터니언에 대한 상대 회전의 body-z 비틀림 각을 누적함. 5 도 이상 점프는 2 표본 확인 후 받아들임.')
eqs(s, [E(r'\theta_{abs}=\mathrm{wrap}\left(s_a\,\mathrm{atan2}(R_{32},R_{31})+c_a\right),\quad R_{31}=2(q_xq_z-q_wq_y),\quad R_{32}=2(q_yq_z+q_wq_x)'),
        E(r'\theta_0=\mathrm{atan2}\left(\sum_{j=1}^{N_a}\sin\theta_{abs,j},\ \sum_{j=1}^{N_a}\cos\theta_{abs,j}\right)'),
        E(r'\mathbf{q}_r=\mathbf{q}_0^{*}\otimes\mathbf{q},\qquad \delta=\mathrm{wrap}_{180}\left(s_{bz}\cdot2\ \mathrm{atan2}(q_{r,z},q_{r,w})\cdot\frac{180}{\pi}\right)'),
        E(r'\psi=\mathrm{wrap}\left(\theta_0+a\,\frac{\pi}{180}\right),\qquad r\leftarrow r+\frac{\Delta t}{\tau_r+\Delta t}\left(\frac{\mathrm{wrap}(a-a_{old})\,\pi/180}{\Delta t}-r\right),\quad \omega_m=r'),
        E(r'u=\dot p_1\cos\psi+\dot p_2\sin\psi,\qquad v=-\dot p_1\sin\psi+\dot p_2\cos\psi')],
    0.45, 1.3, 7.4, 4.3, scale=1.4, gap=0.07)
code(s, 0.45, 4.35, 7.4, 2.55,
     ['every 0.01 s:',
      '  theta_abs <- M3(q); push into 100-sample ring buffer',
      '  am = circular mean of last abs_n; abs_ok = full && v <= 0.02',
      '  if !att_valid (!(ready && armed)): have_ref = 0',
      '  elif !have_ref: q0 = q; theta0 = am; acc = 0; r = 0  # ARM',
      '  elif new ZK stamp:  step = wrap(tw - acc)',
      '     |step| <= 5 deg               -> acc = tw',
      '     pending, |tw-pend| <= 5 deg   -> > 2 confirms: acc = tw',
      '     else                          -> hold candidate',
      '     r <- LPF(d acc / dt)',
      '  yaw = have_ref ? wrap(theta0 + acc) : am',
      '  rate_ctrl = have_ref ? r : 0 ;  u, v = [p1_dot p2_dot] on yaw'], 9.2)
D.table(s, [['기호', '의미', '값'],
            ['s_a, c_a', '절대 heading 부호·상수 (중력-위 M3)', '−1, 2.821°'],
            ['N_a', 'ARM 직전 창 abs_n', '100 (1.0 s)'],
            ['q₀', 'ARM 순간 ZK 쿼터니언', '–'],
            ['s_bz', 'body-z 비틀림 부호', '+1'],
            ['a', '점프 필터 통과 누적 비틀림 [°]', '–'],
            ['τ_r', '요율 LPF tau_rate_zk', '0.05 s'],
            ['Δt', '헤더 스탬프 간격 (하한)', '≥ 0.02 s'],
            ['점프 문턱', 'jump_deg, jump_confirm', '5°, 2 표본']],
        8.05, 1.35, 4.83, [1.1, 2.55, 1.2], 10.5, 0.36)
D.flow(s, [B('att_valid = ready · armed. 기준 래치 전에는 절대 heading 창 평균 am 을 출력'),
           B('Xsens 중력 heading·자이로 바이어스, hdg_warn 은 로그·경고 전용, hdg_fault = 0')], x=8.05, y=4.75, w=4.83, size=11, bottom=6.9)

# =============================================================== B4 plane + tag offset
s = D.slide('평면 투영과 태그 → 회전중심', 'ZK 월드 → 제어기 평면 (p₁, p₂), 태그 위치를 heading 으로 회전중심에 옮김', ['ZK_Input_PF'],
            note='(p1, p2) 순서를 지키지 않으면 좌수계가 되어 요율 피드백 부호가 뒤집힘. 태그는 회전중심 앞 164 mm 에 있으므로 heading 으로 보정하지 않으면 회전 중 위치가 원을 그림.')
eqs(s, [H_('plane_project'),
        E(r'p_1=z_{zk},\quad p_2=x_{zk},\quad \dot p_1=\dot z_{zk},\quad \dot p_2=\dot x_{zk},\quad n_{off}=y_{zk}'),
        B('p₁ × p₂ = +y_zk (벽 바깥) 이 되도록 순서를 고름. (x, z) 순서는 좌수계라 ω 피드백이 양되먹임이 됨'),
        H_('tag_offset'),
        E(r'\mathbf{p}_c=\mathbf{p}_{tag}-R(\psi)\,\mathbf{r}_{tag},\qquad R(\psi)=\begin{bmatrix}\cos\psi & -\sin\psi\\ \sin\psi & \cos\psi\end{bmatrix}'),
        E(r'p_{1c}=p_{1t}-(r_f\cos\psi-r_l\sin\psi),\qquad p_{2c}=p_{2t}-(r_f\sin\psi+r_l\cos\psi)'),
        B('ψ 는 heading_src 의 ZK yaw (코드 주석의 "Xsens" 표기는 낡은 것, 실제 배선은 ZK yaw)')],
    0.45, 1.3, 7.6, 5.0, scale=1.5, size=12.5)
D.table(s, [['기호', '의미', '값'],
            ['r_f, r_l', 'tag_offset [전진, 왼쪽]', '0.16425, −0.00129 m'],
            ['p_c', '회전중심 (p1_ctl, p2_ctl)', '→ 유도·WP'],
            ['p_tag', '태그 위치 = PF_Switch 출력', '→ XY_PenCtrl']],
        0.45, 5.5, 7.6, [1.2, 3.6, 2.8], 11, 0.33)
# small geometry
cx, cy = 10.45, 4.6
D.rect(s, cx - 0.55, cy - 1.6, 1.1, 2.2, fill=WHITE, line=INK, lw=1)
D.rect(s, cx - 0.8, cy - 1.65, 0.2, 2.3, fill=SHADE, line=INK, lw=0.75); D.rect(s, cx + 0.6, cy - 1.65, 0.2, 2.3, fill=SHADE, line=INK, lw=0.75)
dot(s, cx, cy, 0.06); dot(s, cx, cy - 1.15, 0.06, fill=WHITE)
D.arrow(s, [(cx, cy), (cx, cy - 1.08)]); D.sig(s, r'\mathbf{r}_{tag}', cx + 0.1, cy - 0.75, 1.1)
D.sig(s, r'\mathbf{p}_c', cx + 0.1, cy + 0.02, 1.1); D.sig(s, r'\mathbf{p}_{tag}', cx + 0.1, cy - 1.42, 1.1)
D.arrow(s, [(12.5, 2.6), (12.5, 1.8)]); D.sig(s, r'p_1', 12.58, 1.7, 1.1)
D.arrow(s, [(12.5, 2.6), (11.7, 2.6)]); D.sig(s, r'p_2', 11.62, 2.25, 1.1)
lab(s, 8.6, 1.4, 4.3, 'ψ = 0 (전진 = +p₁) 일 때의 배치', 10, GREY)
lab(s, 9.3, cy + 0.95, 3.6, '태그: 회전중심 앞 164.25 mm, 오른쪽 1.29 mm', 9.5, GREY)

# =============================================================== PART C
D.section('Part C', '유도와 제어', ['Guards · 웨이포인트', 'Line: 토끼 추종', 'Turning 목표 (I2)', 'PID3 요율 루프 (I1)', 'turn_ctrl · 속도 · PWM', 'XY 펜 보정'],
          pic=os.path.join(IMG10, 'improved_sim__Controller__Turn_Control.png'), note='C 부는 모드별 명령 생성부터 PWM 과 스테이지 명령까지임. v10 변경은 I1(PID3)과 I2(회전 목표) 두 곳임.')

# =============================================================== C1 Guards
s = D.slide('Guards: READY 래치와 PWM 중립 조건', 'pwm_hold = 1 이면 PWM 1500/1500, vel_ok = 0 이면 속도 루프는 피드포워드만', ['Guards'],
            note='READY 는 ZK TRACK, 자세 신선, 절대 heading 창 정지, WP 교시가 1 s 지속되면 래치됨. pwm_hold 는 아홉 조건의 OR 임. pacing 은 기본 warn 모드라 제어 영향 없음.')
eqs(s, [E(r'\mathrm{ready}=\mathrm{latch}\left(\int\left[\,g_s=2\ \wedge\ a_o\le A_r\ \wedge\ o_{abs}\ \wedge\ w_t\,\right]\;dt\ \ge T_R\right)'),
        E(r'h_{pwm}=\neg\,\mathrm{ready}\vee(f_c\ne0)\vee(g_s\ne2)\vee\neg\,\mathrm{armed}\vee\mathrm{done}\vee\neg\,w_t\vee o_{st}\vee p_{st}\vee t_{out}'),
        E(r'o_{st}=\mathrm{ready}\wedge(a_o>A_s)'),
        E(r'k_{vel}=\neg\left(\|\mathbf{v}_{zk}\|>V_{max}\ \vee\ \left(t_{same}>T_{st}\wedge|v_s|>v_{min}\right)\right)')],
    0.45, 1.3, 7.5, 3.9, scale=1.45)
code(s, 0.45, 4.0, 7.5, 1.85,
     ['ready latch: t_ok += Ts while (TRACK && ori fresh && abs_ok && taught)',
      '             else t_ok = 0 ;  t_ok >= 1 s -> ready = 1',
      'fault      : zk_fault_code != 0  (IMU fault off, hdg_fault = 0)',
      'pwm_hold   : any of {!ready, fault, !TRACK, !armed, mission_done,',
      '                     !taught, ori_stale, pace_stop, turn_timeout}',
      'vel_ok     : !(|v_zk| > 0.5 || (v_zk frozen > 0.5 s && |v_s| > 0.02))'], 9.2)
D.flow(s, [B('IMU 는 READY 조건·고장이 아님 (imu_req = false). reason 코드는 표시 전용'),
           B('pacing_check: 기본 MODE = warn, 배너만 표시. turn_timeout: PWM 이 풀린 Turning 누적 25 s 초과 시 래치')], y=5.95, w=7.5, size=11, bottom=6.9)
D.table(s, [['기호', '의미', '값'],
            ['g_s', 'zk_gstate (2 = TRACK)', '–'],
            ['a_o', 'ZK 자세 메시지 나이 ori_age', '–'],
            ['A_r / A_s', 'ORI_READY_AGE / ORI_STALE_T', '0.5 s / 3.0 s'],
            ['o_abs, w_t', 'abs_ok, wp_taught', '1 = 만족'],
            ['T_R', 'T_READY', '1.0 s'],
            ['f_c', 'zk_fault_code (1 띠, 2 재획득 점프)', '–'],
            ['p_st, t_out', 'pace_stop, turn_timeout', '래치'],
            ['k_vel', 'vel_ok', '–'],
            ['V_max, T_st, v_min', 'wd.V_MAX, T_STALE, V_CMD_MIN', '0.5 m/s, 0.5 s, 0.02 m/s']],
        8.15, 1.35, 4.73, [1.35, 2.2, 1.3], 10.5, 0.4)

# =============================================================== C2 waypoint manager, Goto, Stop
s = D.slide('웨이포인트 관리와 Goto · Stop 명령', 'waypoint_manager 는 1 스텝 지연된 wp_idx 로 현재 구간 (w₁, w₂) 를 정함', ['Mission_Chart'],
            note='첫 구간 시작점은 최초로 0 이 아닌 회전중심 위치로 한 번 고정됨. 그래서 Goto 는 거의 즉시 통과함. 모드 출력은 Merge 로 합쳐 하나의 명령이 됨.')
eqs(s, [H_('waypoint_manager'),
        E(r'(\mathbf{w}_1,\mathbf{w}_2)=\begin{cases}(\mathbf{p}_{start},\ \mathbf{W}_1) & i=1\\ (\mathbf{W}_{i-1},\ \mathbf{W}_i) & 2\le i\le n\end{cases},\qquad i=\min\left(n,\ \max(1,\ \mathrm{idx}_{k-1})\right)'),
        H_('Goto_Start_Position (mode_goto = 1, 단순 P)'),
        E(r'\mathbf{e}=\mathbf{w}_1-\mathbf{p}_c,\quad d=\|\mathbf{e}\|,\quad \alpha=\mathrm{wrap}\left(\mathrm{atan2}(e_2,e_1)-\psi\right),\qquad v_{cmd}=K_d\,d,\quad \omega_{cmd}=K_\psi\,\alpha'),
        H_('Stop_Destination_Mode'),
        E(r'v_{cmd}=\omega_{cmd}=0,\qquad \mathbf{V}_{cmd}=\begin{bmatrix}v_{cmd}\\ k_w\,\omega_{cmd}\end{bmatrix}')],
    0.45, 1.3, 7.4, 4.55, scale=1.45)
code(s, 0.45, 4.65, 7.4, 2.25,
     ['Wait_Ready : flags = 0 ; wait ready && armed',
      'Goto       : (v, w) = P-law to WP1 (= p_start for wp_idx 1)',
      '             dist < 0.015 -> Turning',
      'Turning    : stay >= 1.0 s ; exit |th_err| < 2 deg && exit_ok 0.3 s',
      'Line       : s_rem < 0.015 -> wp_idx++ -> (<= n ? Turning : Stop)',
      'Stop       : (v, w) = 0 ; mission_done -> pwm_hold ; 2 s -> stop',
      'WP update  : uses wp_idx of the previous step (one-step lag)'], 9.3)
D.table(s, [['기호', '의미', '값'],
            ['W', 'WP 표 wp_pad [p₁ p₂]', '[0.2 1.0; 0.2 −1.5] m'],
            ['n', N('n_wp = total_wps'), '2'],
            ['p_start', '처음으로 (0,0) 이 아닌 p_c (한 번 고정)', '–'],
            ['idx(k−1)', '차트 wp_idx 의 1 스텝 지연', 'IC 0'],
            ['K_d / K_ψ', N('K_dist / K_yaw'), '1.0 /s / 0.5 /s'],
            ['포화', 'v, ω (이후 × k_w)', '±0.15 m/s, ±45 °/s'],
            ['WP 도달', 'Goto, Line 공통', '0.015 m']],
        8.05, 1.35, 4.83, [1.15, 2.45, 1.4], 10.5, 0.4)
D.flow(s, [B('cmd_merge: 활성 Enabled Subsystem(Goto/Turning/Line/Stop)의 [v; k_w ω] 를 선택'),
           B('Stop 플래그 → 2 s 지연 → Stop Simulation')], x=8.05, y=4.75, w=4.83, size=11, bottom=6.9)

# =============================================================== C3 Line tracking
s = D.slide('Line_Tracking: 시간 기반 토끼 추종', 'WP1→WP2 위를 V_r 로 움직이는 기준점(토끼)을 차체 좌표 오차로 추종', ['Line_Tracking', 'LAW 3'],
            note='Line 진입 시각부터 토끼가 V_r 로 직선 위를 움직임. 차체 좌표의 전진 오차는 속도에, 횡오차와 heading 오차는 각속도에 들어감. heading 기준에는 crab FF 가 더해지지만 위치 기준은 직선 그대로임.')
eqs(s, [E(r'\psi_{line}=\mathrm{atan2}(d_2,d_1),\quad \mathbf{d}=\mathbf{w}_2-\mathbf{w}_1,\quad L=\|\mathbf{d}\|,\quad \mathbf{t}=\begin{bmatrix}\cos\psi_{line}\\ \sin\psi_{line}\end{bmatrix}'),
        E(r'd_r=\min\left(V_r\max(0,\ t-t_{L0}),\ L\right),\quad \mathbf{p}_r=\mathbf{w}_1+d_r\,\mathbf{t},\quad \theta_r=\psi_{line}+\psi_{ff},\quad v_r=\begin{cases}V_r & d_r<L\\ 0 & d_r=L\end{cases}'),
        E(r'\begin{bmatrix}e_x\\ e_y\end{bmatrix}=\begin{bmatrix}\cos\psi & \sin\psi\\ -\sin\psi & \cos\psi\end{bmatrix}(\mathbf{p}_r-\mathbf{p}_c),\qquad e_\theta=\mathrm{wrap}(\theta_r-\psi)'),
        E(r'v_{cmd}=v_r\cos e_\theta+K_x\,\mathrm{sat}_{[-e_{max},\,e_{max}]}(e_x),\qquad \omega_{cmd}=K_y\,e_y+K_\theta\sin e_\theta'),
        E(r's_{rem}=(\mathbf{w}_2-\mathbf{p}_c)^{\top}\mathbf{t},\qquad e_{ct}=\left|(\mathbf{p}_c-\mathbf{w}_1)^{\top}\begin{bmatrix}-\sin\psi_{line}\\ \cos\psi_{line}\end{bmatrix}\right|')],
    0.45, 1.3, 7.45, 4.6, scale=1.4, gap=0.06)
code(s, 0.45, 4.7, 7.45, 2.2,
     ['on Line enable: rabbit restarts at WP1 (t_traj = time - t_state4_start)',
      'every 0.01 s:',
      '  psi_line = atan2(WP2 - WP1) ; theta_r = psi_line + CRAB_FF',
      '  d = min(VREF*max(0,t_traj), L) ; rabbit = WP1 + d*t ; vr = d<L ? VREF : 0',
      '  [ex ey] = body-frame(rabbit - p_ctl) ; eth = wrap(theta_r - yaw)',
      '  v_cmd = vr*cos(eth) + KX*sat(ex, 0.05) ; w_cmd = KY*ey + KTH*sin(eth)',
      '  v_cmd -> sat[0, 0.15] ; w_cmd -> sat[+-45 deg/s] -> * k_w',
      '  dist_to_WP2 = s_rem -> Chart: < 0.015 m ends the leg'], 9.0)
# geometry (right top)
gx0, gy0 = 8.25, 2.55
D.arrow(s, [(gx0, gy0), (12.75, gy0)], head=False)
dot(s, gx0, gy0, 0.045); dot(s, 12.7, gy0, 0.045)
D.sig(s, r'\mathbf{w}_1', gx0 - 0.05, gy0 - 0.4, 1.1); D.sig(s, r'\mathbf{w}_2', 12.55, gy0 - 0.4, 1.1)
rx = 11.05; dot(s, rx, gy0, 0.055, fill=WHITE); D.sig(s, r'\mathbf{p}_r', rx - 0.12, gy0 - 0.42, 1.1)
D.arrow(s, [(gx0 + 0.05, gy0 - 0.5), (rx, gy0 - 0.5)], color=LGREY); D.sig(s, r'd_r=V_r(t-t_{L0})', gx0 + 0.65, gy0 - 0.85, 1.0)
pcx, pcy = 10.05, 3.2
dot(s, pcx, pcy, 0.055); D.sig(s, r'\mathbf{p}_c', pcx - 0.42, pcy + 0.0, 1.1)
ang = math.radians(20)
D.arrow(s, [(pcx, pcy), (pcx + 1.0 * math.cos(ang), pcy - 1.0 * math.sin(ang))]); D.sig(s, r'\mathbf{f}(\psi)', pcx + 0.95, pcy - 0.25, 1.0)
D.arrow(s, [(pcx, pcy), (rx - 0.06, gy0 + 0.04)], color=ORANGE, lw=1.0)
D.sig(s, r'(e_x,e_y)', pcx - 0.78, pcy - 0.45, 1.0)
lab(s, gx0, gy0 + 0.75, 1.8, 'e_ct: 직선 횡오차', 9.5, GREY)
D.table(s, [['기호', '의미', '값'],
            ['V_r', '토끼 속도 traj_vref', '0.15 m/s'],
            ['ψ_ff', 'CRAB_FF (heading FF)', '2.5°'],
            ['K_x, K_y, K_θ', '0.8 /s, 2 rad/s/m, 3.0 /s', 'LAW 3'],
            ['e_max', 'e_x 포화 (보정 ≤ 0.04 m/s)', '0.05 m'],
            ['t_L0', 'Line 진입 시각', 'Turning exit'],
            ['출력 포화', 'v ∈ [0, 0.15], ω ±45 °/s', '× k_w']],
        8.1, 4.0, 4.78, [1.3, 2.3, 1.2], 10.5, 0.36)
D.flow(s, [B('d_r = L 이후 v_r = 0, 위치 정지형 접근')], x=8.1, y=6.6, w=4.78, size=10.5, bottom=6.95)

# =============================================================== C4 Turning target (I2)
s = D.slide('Turning_Straight: 회전 목표와 crab FF (I2)', '목표 heading 에 ψ_ff 를 더해 Line 의 heading 기준과 일치시킴', ['Turn_Control', 'v10 I2'],
            note='v9 는 회전 목표가 atan2(d2, d1) 이었고 Line 의 heading 기준은 여기에 crab FF 를 더한 값이었음. 그래서 회전을 마치자마자 Line 에서 2.5 도의 heading 계단이 생겼음. v10 은 회전 목표에도 crab FF 를 더해 두 기준을 맞춤.')
eqs(s, [E(r'\psi_{line}=\mathrm{atan2}(d_2,d_1)+\psi_{ff}\quad(\text{v10 I2}),\qquad e_\psi=\mathrm{wrap}(\psi_{line}-\psi)'),
        E(r'|e_\psi|>\theta_{180}\ \wedge\ e_\psi\ge0\ \ \Rightarrow\ \ e_\psi\leftarrow e_\psi-2\pi'),
        B('CW 규칙: 150° 를 넘는 회전은 항상 시계방향. 이후 |e_ψ| < π/2 가 될 때까지 같은 가지에서 언랩 추적'),
        E(r'\omega_{turn}=\mathrm{sat}_{W_{max}}\left(\max\left(K_\psi|e_\psi|,\ \omega_{fl}\right)\mathrm{sgn}(e_\psi)\right),\qquad \omega_{fl}=\begin{cases}W_{min} & |e_\psi|>6^\circ\\ W_{min,f} & \text{otherwise}\end{cases}'),
        E(r'e_f=(\mathbf{w}_1-\mathbf{p}_c)^{\top}\mathbf{f}(\psi),\qquad v_{hold}=\mathrm{sat}_{V_{hm}}\left(K_h\,\mathrm{dz}_{\delta_h}(e_f)\right)'),
        B('ω_turn 은 Merge → PID3 경로로만 가고 Turning 중 W 는 turn_ctrl 이 덮어씀. 실효 회전 법칙은 th_err 기반 상태기계 (turn_ctrl 슬라이드)')],
    0.45, 1.3, 7.45, 4.85, scale=1.42, size=12)
code(s, 0.45, 4.95, 7.45, 1.95,
     ['psi_line = atan2(WP2 - WP1) + CRAB_FF          # v10 I2',
      'e = wrap(psi_line - yaw)',
      'if |e| > 150 deg and e >= 0: e -= 2*pi        # large turns CW',
      'th_err = e -> Chart (exit) and turn_ctrl (drive)',
      'e_f = (WP1 - p_ctl)\' * f(yaw)                  # corner hold',
      'v_hold = sat(0.5*deadzone(e_f, 0.005), +-0.03)'], 9.3)
D.table(s, [['항목', 'v9', 'v10'],
            ['회전 목표', 'atan2(d₂, d₁)', 'atan2(d₂, d₁) + ψ_ff'],
            ['Line heading 기준 θ_r', 'ψ_line + ψ_ff', 'ψ_line + ψ_ff'],
            ['Line 진입 heading 계단', '2.5°', '0°']],
        8.1, 1.35, 4.78, [1.9, 1.35, 1.55], 10.5, 0.4, hl={(1, 2): SHADE, (3, 2): SHADE})
D.table(s, [['기호', '의미', '값'],
            ['ψ_ff', 'CRAB_FF', '2.5°'],
            ['θ_180', 'DIR180_DEG', '150°'],
            ['K_ψ', N('K_yaw'), '0.5 /s'],
            ['W_min, W_min,f, W_max', N('turn.W_MIN, W_MIN_FINE, W_MAX'), '0.25, 0.12, 0.35 rad/s'],
            ['K_h, V_hm, δ_h', N('K_HOLD, V_HOLD_MAX, HOLD_DB'), '0.5 /s, 0.03 m/s, 5 mm'],
            ['종료', '차트 전이 ③', '1 s, 2°, 2 °/s, 0.3 s']],
        8.1, 3.15, 4.78, [1.55, 1.85, 1.4], 10, 0.4)
D.flow(s, [B('ψ_ff > 0: 기준 heading 을 +p₂(반시계) 쪽으로 기울임. 정상상태 횡미끄럼(crab)에 대한 heading 피드포워드')], x=8.1, y=6.05, w=4.78, size=10.5, bottom=6.95)

# =============================================================== C5 PID3 (I1)
s = D.slide('PID3_heading: 요 각속도 PI 루프 (I1)', 'Goto·Line 에서 ω_cmd 를 추종하는 조향 명령 W. v10 은 K_P 3 → 6, K_I 0.5 → 3', ['Turn_Control', 'v10 I1'],
            note='PID3 는 이산 병렬형 PI 이며 출력 제한 0.5, clamping 안티와인드업임. 측정은 ZK body-z 요율을 3 Hz 로 거른 값임. Line 진입·이탈 에지에서 적분기가 0 으로 리셋됨. v10 은 12-08 로그에서 요율 루프가 약하다는 판단으로 게인을 올렸음.')
y = 1.95; h = 0.72; yc = y + h / 2
D.arrow(s, [(0.5, yc), (1.0, yc)]); D.sig(s, r'\omega_{cmd}', 0.45, yc - 0.42, 1.0)
D.block(s, 1.0, y, 1.05, h, 'saturation', r'\pm45^\circ/\mathrm{s}', sc=0.95)
D.arrow(s, [(2.05, yc), (2.35, yc)]); D.block(s, 2.35, y, 0.7, h, None, r'k_w', sc=1.1)
D.arrow(s, [(3.05, yc), (3.47, yc)]); D.sumj(s, 3.6, yc, signs='+-')
D.arrow(s, [(3.73, yc), (4.25, yc)]); D.sig(s, r'e_\omega', 3.8, yc - 0.4, 1.0)
D.block(s, 4.25, y - 0.05, 1.7, h + 0.1, 'PI (I1)', r'K_P+\frac{K_IT_s}{z-1}', fill=GOLD, sc=0.95)
D.arrow(s, [(5.95, yc), (6.25, yc)]); D.block(s, 6.25, y, 0.95, h, 'limit', r'\pm0.5', sc=1.0)
D.arrow(s, [(7.2, yc), (7.65, yc)]); D.sig(s, r'W_{pid}', 7.25, yc - 0.42, 1.0)
box(s, 7.65, y, 1.55, h, ['turn_w_guard', 'Turning 밖 통과'], 9.5)
D.arrow(s, [(9.2, yc), (9.5, yc)])
box(s, 9.5, y, 1.45, h, ['turn_ctrl', 'Turning 중 대체'], 9.5)
D.arrow(s, [(10.95, yc), (11.45, yc)]); D.sig(s, r'W', 11.05, yc - 0.4, 1.1)
box(s, 11.45, y, 1.4, h, ['calc_pwm_v2', 'PWM 배분'], 9.5)
yl = y + h + 0.75
D.block(s, 3.85, yl, 0.6, 0.6, None, r'k_w', sc=1.1)
D.block(s, 4.75, yl, 1.25, 0.6, 'lpf_w', r'f_c=3\,\mathrm{Hz}', sc=0.9)
D.arrow(s, [(7.0, yl + 0.3), (6.0, yl + 0.3)]); D.sig(s, r'\omega_m', 6.35, yl + 0.32, 1.0)
D.arrow(s, [(4.75, yl + 0.3), (4.45, yl + 0.3)])
D.arrow(s, [(3.85, yl + 0.3), (3.6, yl + 0.3), (3.6, yc + 0.13)])
lab(s, 7.1, yl + 0.18, 3.5, 'rate_ctrl (ZK body-z 요율)', 9.5, INK, SERIF, italic=True)
D.arrow(s, [(5.55, y + h + 0.5), (5.55, y + h + 0.05)]); lab(s, 5.65, y + h + 0.2, 3.2, 'reset ← Line_Tracking_Mode 에지', 9, GREY)
eqs(s, [E(r'e_\omega[k]=k_w\,\mathrm{sat}_{45^\circ/s}\left(\omega_{cmd}[k]\right)-k_w\,\omega_f[k],\qquad \omega_f\leftarrow a\,\omega_f+(1-a)\,\omega_m,\quad a=e^{-2\pi f_cT_s}'),
        E(r'W_{pid}[k]=\mathrm{sat}_{[-\ell,\ \ell]}\left(K_Pe_\omega[k]+x_I[k]\right),\qquad x_I[k+1]=x_I[k]+K_IT_s\,e_\omega[k]\quad(\text{clamping})')],
    0.45, 4.15, 7.6, 5.4, scale=1.4)
D.flow(s, [B('단위: W = 0.5 가 PWM 차동 P_e = 340 µs 전부. k_w = 궤도폭/2 = 0.1443 m'),
           B('turn_w_guard 는 Turning 밖에서 통과, Turning 안 출력은 turn_ctrl 이 무시하므로 v10 에서 실효 없음')], y=5.45, w=7.6, size=11, bottom=6.9)
D.table(s, [['항목', 'v9', 'v10'],
            ['K_P', '3', '6'],
            ['K_I', '0.5 /s', '3 /s'],
            ['K_D', '0', '0'],
            ['출력 제한 ℓ', '0.5', '0.5'],
            ['안티와인드업', 'clamping', 'clamping'],
            ['리셋', 'Line 에지', 'Line 에지'],
            ['형식', '이산 병렬, Euler', '이산 병렬, Euler']],
        8.25, 4.15, 4.63, [1.5, 1.6, 1.5], 10.5, 0.33, hl={(1, 2): SHADE, (2, 2): SHADE})

# =============================================================== C6 turn_ctrl
s = D.slide('turn_ctrl: 제자리 회전 상태기계 KICK / RUN / PULSE / HOLD', 'Turning 중에는 PID3 대신 이 상태기계가 W 를 결정 (정지마찰을 넘는 킥 → 유지 → 예측 컷)', ['Turn_Control'],
            note='궤도 로봇은 제자리 회전의 정지마찰이 커서 작은 명령으로는 움직이지 않음. 그래서 큰 킥으로 출발하고, 움직이면 낮은 수준으로 유지하며, 남은 각이 예측 정지 거리보다 작아지면 끊음. 작은 오차는 펄스로 맞춤.')
bw = 1.0; bh = 0.48
dy = 0.25
P = {'ENTRY': (0.45, 2.25 + dy), 'KICK': (1.95, 1.45 + dy), 'RUN': (4.35, 1.45 + dy), 'PULSE': (1.95, 3.05 + dy), 'HOLD': (4.35, 3.05 + dy)}
for k, (x, y) in P.items():
    box(s, x, y, bw, bh, [k, '그 외 → HOLD'] if k == 'ENTRY' else k, 10.5, fill=SHADE if k == 'HOLD' else WHITE)
ex, ey = P['ENTRY']
D.arrow(s, [(ex + 0.5, ey), (ex + 0.5, 1.69 + dy), (1.95, 1.69 + dy)]); lab(s, 0.5, 1.4 + dy, 1.0, '|e| > 15°', 8.5, GREY)
D.arrow(s, [(ex + 0.5, ey + bh), (ex + 0.5, 3.29 + dy), (1.95, 3.29 + dy)]); lab(s, 0.5, 3.36 + dy, 1.4, '2° < |e| ≤ 15°', 8.5, GREY)
D.arrow(s, [(2.95, 1.58 + dy), (4.35, 1.58 + dy)]); lab(s, 3.0, 1.35 + dy, 1.4, 's·r > 3°/s ×2', 8.5, GREY)
D.arrow(s, [(4.35, 1.82 + dy), (2.95, 1.82 + dy)]); lab(s, 3.05, 1.84 + dy, 1.3, '정체 0.5 s', 8.5, GREY)
D.arrow(s, [(4.85, 1.93 + dy), (4.85, 3.05 + dy)]); lab(s, 4.9, 2.35 + dy, 0.6, 'CUT', 8.5, INK, MONO)
D.arrow(s, [(2.75, 1.93 + dy), (4.45, 3.05 + dy)]); lab(s, 3.2, 2.42 + dy, 0.6, 'CUT', 8.5, INK, MONO)
D.arrow(s, [(2.95, 3.2 + dy), (4.35, 3.2 + dy)]); lab(s, 3.05, 2.97 + dy, 1.4, 't_p 또는 CUT', 8.5, GREY)
D.arrow(s, [(4.35, 3.42 + dy), (2.95, 3.42 + dy)]); lab(s, 3.0, 3.45 + dy, 1.5, '재시작 |e| ≤ 15°', 8.5, GREY)
D.arrow(s, [(5.35, 3.29 + dy), (5.75, 3.29 + dy), (5.75, 1.3 + dy), (2.45, 1.3 + dy), (2.45, 1.45 + dy)]); lab(s, 3.6, 1.06 + dy, 1.75, '재시작 |e| > 15°', 8.5, GREY)
D.table(s, [['기호', '의미', '값'],
            ['u_k0, u̇_k, u_kmax', 'KICK 초기·램프·최대', '175 µs, 60 µs/s, 280 µs'],
            ['u_run', 'RUN 수준', '140 µs'],
            ['u_p, t_p, t_w', '펄스 수준·폭·HOLD 대기', '205 µs, 0.12 s, 0.35 s'],
            ['∆u_p, u_pmax', '펄스 상승폭(이동 < 0.3°)·최대', '15 µs, 250 µs'],
            ['e_l0, t_l', '예측 컷 기본각·리드 시간', '0.5°, 0.20 s'],
            ['r_b, r_st', '역회전 컷, 정지 판정', '2 °/s, 2 °/s'],
            ['c_ccw, c_cw, k_u', '역변환 상수 (데드밴드 평균, 2P_e)', '52.5, 57.5, 680 µs']],
        6.2, 1.35, 6.68, [1.7, 3.0, 1.98], 10, 0.3)
eqs(s, [E(r'\text{CUT}:\quad s\,e<e_{l0}+t_l\max(0,\ s\,r)\ \ \vee\ \ s\,r<-r_b'),
        E(r'u_{KICK}=\min\left(u_{k,max},\ u_{k0}+\dot u_k\,t_k\right),\quad u_{RUN}=u_{run},\quad u_{PULSE}=\min\left(u_{p,max},\ \max(u_p,\ \bar u)\right)'),
        E(r'W=s\,\frac{\max(0,\ u-c_s)}{k_u}\ \ (u>0),\qquad c_s=\begin{cases}c_{ccw}=(DB_{R,f}+DB_{L,r})/2 & s>0\\ c_{cw}=(DB_{L,f}+DB_{R,r})/2 & s<0\end{cases},\quad k_u=2P_e'),
        B('e = e_ψ [°], r = ω_m [°/s] (ZK 요율), s = sgn(e) 는 시작·재시작 때 고정')],
    0.45, 3.9, 6.3, 6.9, scale=1.3, size=11)
code(s, 6.9, 3.9, 5.98, 3.0,
     ['if !turning: phase = 0 ; W = W_guard ; return',
      'if pwm_hold: phase = ENTRY',
      'ENTRY: s = sgn(e); |e|>15 -> KICK; |e|>2 -> PULSE; else HOLD',
      'KICK : u = min(280, 175 + 60*t)',
      '       s*r > 3 deg/s on 2 new samples -> RUN; CUT -> HOLD',
      'RUN  : u = 140 ; s*r < 3 deg/s > 0.5 s -> KICK',
      '       CUT -> HOLD (u = 0)',
      'PULSE: u = level for 0.12 s (CUT -> u = 0) -> HOLD',
      'HOLD : u = 0 ; after 0.35 s, if |e| > 2 && |r| < 2 deg/s:',
      '       s = sgn(e); |e|>15 -> KICK; else PULSE (level += 15)',
      'W = u > 0 ? s*max(0, u - c_s)/680 : 0 ; exit_ok = |r| < 2'], 9.0)

# =============================================================== C7 Speed loop
s = D.slide('Speed_Loop: 명령 평활과 PI + 피드포워드', '전진 명령 v_cmd → 경사 제한 + 1.5 Hz LPF → v_s → PI + FF → V', ['Speed_Loop'],
            note='명령은 가속 한계와 저역통과로 모서리를 둥글게 만든 뒤 피드포워드와 PI 로 V 를 만듦. 회전·정지 중에는 적분기를 비우고 피드포워드만 씀. 같은 상자에서 요율을 3 Hz 로 걸러 PID3 에 줌.')
y = 1.95; h = 0.62; yc = y + h / 2
D.arrow(s, [(0.5, yc), (1.0, yc)]); D.sig(s, r'v_{cmd}', 0.45, yc - 0.4, 1.0)
D.block(s, 1.0, y, 1.45, h, 'rate limit', r'a_{up},\ a_{dn}', sc=0.95)
D.arrow(s, [(2.45, yc), (2.85, yc)]); D.sig(s, r'v_r', 2.5, yc - 0.38, 1.0)
D.block(s, 2.85, y, 1.25, h, 'LPF', r'f_v=1.5\,\mathrm{Hz}', sc=0.85)
D.arrow(s, [(4.1, yc), (5.0, yc)]); D.sig(s, r'v_s', 4.35, yc - 0.38, 1.0)
dot(s, 4.6, yc, 0.03)
D.arrow(s, [(4.6, yc), (4.6, y - 0.3), (7.25, y - 0.3), (7.25, yc - 0.13)])
D.block(s, 5.6, y - 0.62, 0.9, 0.5, None, r'K_{FF}', sc=1.0)
D.sumj(s, 5.13, yc, signs='+-'); D.arrow(s, [(5.26, yc), (5.75, yc)])
D.block(s, 5.75, y, 1.05, h, 'PI', r'K_p+\frac{K_i}{s}', sc=0.85, fill=WHITE)
D.arrow(s, [(6.8, yc), (7.12, yc)]); D.sumj(s, 7.25, yc, signs='++')
D.arrow(s, [(7.38, yc), (7.75, yc)]); D.block(s, 7.75, y, 1.1, h, 'sat', r'[-0.2,\ 0.5]', sc=0.85)
D.arrow(s, [(8.85, yc), (9.4, yc)]); D.sig(s, r'V', 9.0, yc - 0.38, 1.1)
D.arrow(s, [(6.1, yc + 0.95), (5.13, yc + 0.95), (5.13, yc + 0.13)]); D.sig(s, r'u', 6.15, yc + 0.8, 1.1)
lab(s, 9.5, y - 0.05, 3.4, 'reset (Turning ∨ Stop): x_i = 0, V = sat(K_FF v_s)\nvel_ok = 0: V = sat(K_FF v_s), 적분 정지', 9.5, GREY, h=0.5)
eqs(s, [E(r'v_r\leftarrow v_r+\mathrm{sat}_{[-a_{dn}T_s,\ a_{up}T_s]}(v_{cmd}-v_r),\qquad v_s\leftarrow a\,v_s+(1-a)\,v_r,\quad a=e^{-2\pi f_vT_s}'),
        E(r'V=\begin{cases}\mathrm{sat}(K_{FF}v_s) & \mathrm{reset},\ |v_s|\ge10^{-3}\\ 0 & \mathrm{reset},\ |v_s|<10^{-3}\\ \mathrm{sat}(K_{FF}v_s) & \neg\,k_{vel}\\ \mathrm{sat}\left(K_{FF}v_s+K_p(v_s-u)+x_i\right) & \text{otherwise}\end{cases}'),
        E(r'x_i\leftarrow\mathrm{sat}_{I_{max}}\left(x_i+K_iT_s(v_s-u)\right),\qquad W_{act}=k_w\,\omega_f')],
    0.45, 3.4, 7.3, 5.6, scale=1.32)
code(s, 0.45, 5.65, 7.3, 1.25,
     ['v_s = rate-limit(v_cmd; 0.15/0.30, 0.50 in Turn/Stop) -> LPF 1.5 Hz',
      'if turn_or_stop: xi = 0 ; V = |v_s| >= 1e-3 ? sat(KFF*v_s) : 0',
      'if !vel_ok     : V = sat(KFF*v_s)                (integrator held)',
      'V = sat(KFF*v_s + KP*(v_s - u) + xi, [-0.2, 0.5])',
      'if !pwm_hold, not pushing saturation: xi = sat(xi + KI*Ts*(v_s-u), 0.2)',
      'w_f = LPF_3Hz(rate_ctrl) ; W_cmd = [u ; k_w*w_f]'], 9.0)
D.table(s, [['기호', '의미', '값'],
            ['a_up, a_dn', '가속·감속 한계 (Goto/Line)', '0.15, 0.30 m/s²'],
            ['a_up = a_dn', N('Turning/Stop A_STOP'), '0.50 m/s²'],
            ['f_v', '모서리 둥글림 LPF', '1.5 Hz'],
            ['K_FF, K_p, K_i', 'spd.KFF, KP, KI', '1.0, 0.3, 0.5 /s'],
            ['V_pos, V_neg', '출력 한계 (제동 허용)', '0.5, 0.2'],
            ['I_max', '적분 한계', '0.2'],
            ['f_c', '요율 LPF ctrl.fc_w', '3 Hz'],
            ['스냅', '목표 0, |v_s| < 10⁻³', 'v_r = v_s = 0']],
        7.95, 3.4, 4.93, [1.35, 2.2, 1.38], 10.5, 0.33)
D.flow(s, [B('V = 0.5 가 PWM 진폭 P_e 전부 (calc_pwm_v2 에서 /0.5)')], x=7.95, y=6.5, w=4.93, size=10.5, bottom=6.95)

# =============================================================== C8 PWM
s = D.slide('PWM_Out: 회전 우선 배분과 데드밴드 보상', '(V, W) → 좌우 PWM [µs]. 회전이 진폭을 먼저 차지하고 전진은 남는 몫', ['PWM_Out', 'calc_pwm_v2'],
            note='W 가 양수이면 오른쪽 궤도가 빨라 반시계 회전함. 데드밴드 보상은 방향별 값이며 부호 전환 근처는 20 µs 램프로 연속하게 함. 오른쪽 모터는 장착 방향이 반대라 1500 에서 뺌.')
eqs(s, [E(r'P_e=P-\max(DB),\quad v=\mathrm{sat}_1\left(\frac{V}{0.5}\right),\quad w=\mathrm{sat}_1\left(\frac{W}{0.5}\right),\quad S=\mathrm{sat}_{c_tP_e}(\sigma_s\,w\,P_e),\quad T=\mathrm{sat}_{P_e-|S|}(\sigma_t\,v\,P_e)'),
        E(r'L=T-S,\quad R=T+S,\qquad L^{\prime}=L+DB_L(\mathrm{sgn}(L))\,\mathrm{sat}_1\left(\frac{L}{\varepsilon}\right),\quad R^{\prime}=R+DB_R(\mathrm{sgn}(R))\,\mathrm{sat}_1\left(\frac{R}{\varepsilon}\right)'),
        E(r'\mathrm{PWM}_L=\mathrm{sat}_{[1100,\,1900]}(1500+L^{\prime}),\qquad \mathrm{PWM}_R=\mathrm{sat}_{[1100,\,1900]}(1500-R^{\prime})')],
    0.45, 1.3, 12.43, 3.2, scale=1.5)
code(s, 0.45, 3.35, 7.3, 2.6,
     ['Pe = 400 - max(DB)                         # 340 us',
      'v = sat(V/0.5, 1) ; w = sat(W/0.5, 1)',
      'S = sat(steer_sign*w*Pe, turn_cap*Pe)      # turn first',
      'T = sat(throttle_sign*v*Pe, Pe - |S|)      # forward: the rest',
      'L = T - S ; R = T + S',
      "L' = L + DB_L(sgn L)*sat(L/20, 1) ; R' = R + DB_R(sgn R)*sat(R/20, 1)",
      "PWM_L = sat(1500 + L', 1100, 1900) ; PWM_R = sat(1500 - R', 1100, 1900)",
      'if pwm_hold: PWM_L = PWM_R = 1500',
      'publish at 20 Hz (Rate Transition 0.05 s)'], 9.2)
D.table(s, [['기호', '의미', '값'],
            ['P', '중립 주변 진폭 pwm.P', '400 µs'],
            ['DB', '[L 전진, L 후진, R 전진, R 후진]', '[60, 45, 60, 55] µs'],
            ['P_e', '보상 후 여유', '340 µs'],
            ['ε', '보상 부호 전환 램프 EPS', '20 µs'],
            ['c_t', 'turn_cap (회전 몫 상한)', '1'],
            ['σ_t, σ_s', 'throttle_sign, steer_sign', '+1, +1'],
            ['DB_L(·), DB_R(·)', 'L, R ≥ 0 이면 전진값, 아니면 후진값', '–']],
        7.95, 3.35, 4.93, [1.4, 2.3, 1.23], 10.5, 0.36)
D.flow(s, [B('W > 0 → 오른쪽 궤도가 빠름 → 반시계(CCW, ψ 증가). 오른쪽 모터는 1500 − R′ (반전)'),
           B('turn_track_fb 의 궤도 보정 dL = dR = 0 (로그 전용). PWM 범위 1100–1900 µs, 중립 1500')], y=6.05, w=7.3, size=11, bottom=6.9)

# =============================================================== C9 XY pen
s = D.slide('XY_PenCtrl: 펜 끝을 직선 위에 두는 스테이지 목표', '펜 명목점의 직선 위 수선의 발을 차체 좌표로 옮겨 Zaber XY 스테이지 변위 [mm] 로 지령', ['XY_PenCtrl'],
            note='로봇 제어와는 독립임. Line 중이고 두 번째 구간 이상일 때만 보정하고, 그 외에는 스테이지 중앙을 유지함. 명령은 0–50 mm 클램프와 30 mm/s 속도 제한을 거침. r_pen0 은 아직 실측 검증되지 않은 값임.')
eqs(s, [E(r'\mathbf{d}=\mathbf{r}_{pen0}-\mathbf{r}_{tag},\quad \mathbf{c}_0=\mathbf{p}_{tag}+R(\psi)\,\mathbf{d},\quad \hat{\mathbf{u}}=\frac{\mathbf{w}_2-\mathbf{w}_1}{\|\mathbf{w}_2-\mathbf{w}_1\|},\quad \mathbf{p}^{*}=\mathbf{w}_1+\left(\hat{\mathbf{u}}^{\top}(\mathbf{c}_0-\mathbf{w}_1)\right)\hat{\mathbf{u}}'),
        E(r'\mathbf{s}^{*}=\begin{cases}\mathbf{c}_s+1000\left(R(\psi)^{\top}(\mathbf{p}^{*}-\mathbf{p}_{tag})-\mathbf{d}\right) & \text{Line}\ \wedge\ \mathrm{idx}\ge i_{xy}\\ \mathbf{c}_s & \text{otherwise}\end{cases}'),
        E(r'\mathbf{s}_{cmd}[k]=\mathbf{s}_{cmd}[k-1]+\mathrm{sat}_{\rho T_s}\left(\mathrm{sat}_{[s_{lo},\,s_{hi}]}(\mathbf{s}^{*})-\mathbf{s}_{cmd}[k-1]\right)')],
    0.45, 1.3, 12.43, 3.75, scale=1.5)
code(s, 0.45, 3.95, 7.3, 2.1,
     ['md = mode ; if wp_idx < first_wp: md(Line) = 0',
      'if md(Line):',
      '   c0 = p_tag + R(yaw)*(r_pen0 - tag_offset)',
      '   p* = foot of c0 on line WP1-WP2',
      "   s* = c + 1000*(R(yaw)'*(p* - p_tag) - (r_pen0 - tag_offset))",
      'else: s* = c (stage centre)',
      's_cmd = s_last + sat(clamp(s*, 0..50) - s_last, +-30 mm/s * 0.01 s)'], 9.2)
D.table(s, [['기호', '의미', '값'],
            ['r_pen0', '스테이지 중앙일 때 펜 끝 [전진, 왼쪽]', '[0.02467, 0.00204] m'],
            ['c_s', '스테이지 중앙', '[25.4, 25.4] mm'],
            ['[s_lo, s_hi]', '명령 클램프', '[0, 50] mm'],
            ['ρ', '속도 제한', '30 mm/s'],
            ['i_xy', 'first_wp (시작점→WP1 펜 정지)', '2'],
            ['s*, s_cmd', '[X 전진; Y 왼쪽] mm', '20 Hz 발행']],
        7.95, 3.95, 4.93, [1.15, 2.45, 1.33], 10.5, 0.36)
D.flow(s, [B('p* 는 펜 명목점 c₀ 의 직선 위 수선의 발, s* 는 그 점을 차체 좌표로 옮긴 스테이지 변위'),
           B('입력 위치는 회전중심이 아닌 태그 위치 p_tag (PF_Switch 출력). 로봇 제어에는 영향 없음')], y=6.15, w=12.43, size=11, bottom=6.9)

# =============================================================== PART D
D.section('Part D', '파라미터와\n결과', ['주요 수치', 'v9 대 v10', '미확인 사항', '참고문헌'],
          pic=os.path.join(IMG10, 'v10_vs_v9.png'), note='D 부는 수치 요약과 시뮬레이션 비교임.')

# =============================================================== D1 parameters
s = D.slide('주요 파라미터', 'params_internal.m · setup_run.m 기본값 (v10)', ['v10'],
            note='모든 수치는 v10 파라미터 파일 기준임. 굵게 표시할 것은 v10 에서 바뀐 PID3 게인과 회전 목표 crab FF 두 가지임.')
D.table(s, [['상자', '항목', '값'],
            ['ZK_gate', 'gate_pos, gate_v, dt_min', '0.03 m, 0.5 m/s, 0.04 s'],
            ['ZK_gate', 'stale_T, ok_T, 띠', '3.0 s, 1.0 s, [0, 0.4] m'],
            ['PF_filter', 'τ, α, gate, reset', '4.0 s, 0.0125, 0.15 m, 0.5 m'],
            ['PF_filter', 't_v_stale, t_fb, k_rc, v_h', '0.3 s, 2.0 s, 8, 0.01 m/s'],
            ['heading_src', '창, 점프 필터, 요율 LPF', '1.0 s, 5° ×2, 0.05 s'],
            ['tag_offset', 'r_f, r_l', '164.25 mm, −1.29 mm'],
            ['Guards', 'T_READY, ORI_READY/STALE', '1.0 s, 0.5 s / 3.0 s'],
            ['Guards', '회전 타임아웃', '25 s'],
            ['Mission', 'WP 도달, 회전 체류/정착', '0.015 m, 1.0 s / 0.3 s, 2°'],
            ['Mission', N('K_dist, K_yaw'), '1.0 /s, 0.5 /s']],
        0.45, 1.35, 6.1, [1.45, 2.55, 2.1], 10.5, 0.45)
D.table(s, [['상자', '항목', '값'],
            ['Line', 'V_r, K_x, K_y, K_θ, e_max', '0.15 m/s, 0.8, 2, 3.0, 0.05 m'],
            ['Line / Turning', 'CRAB_FF ψ_ff (I2)', '2.5°'],
            ['PID3', 'K_P, K_I, 제한 (I1)', '6, 3 /s, ±0.5'],
            ['PID3', 'k_w, f_c', '0.1443, 3 Hz'],
            ['turn_ctrl', 'KICK / RUN / PULSE', '175→280 / 140 / 205→250 µs'],
            ['turn_ctrl', '예측 컷, 정지 판정', '0.5° + 0.20 s·r, 2 °/s'],
            ['Speed_Loop', 'K_FF, K_p, K_i, 범위', '1.0, 0.3, 0.5, [−0.2, 0.5]'],
            ['Speed_Loop', 'a_up / a_dn / ' + N('A_STOP') + ', f_v', '0.15 / 0.30 / 0.50 m/s², 1.5 Hz'],
            ['PWM_Out', 'P, P_e, DB, ε', '400, 340, [60 45 60 55], 20 µs'],
            ['XY_PenCtrl', '클램프, 속도 제한, first_wp', '0–50 mm, 30 mm/s, 2']],
        6.78, 1.35, 6.1, [1.45, 2.3, 2.35], 10.5, 0.45, hl={(2, 2): SHADE, (3, 2): SHADE})
D.flow(s, [T('음영: v10 에서 바뀐 값 (I1 PID3 게인, I2 crab FF 를 회전 목표에 적용). 나머지는 v9 와 동일함. 안전 프리셋은 test (스텝 게이트 로그 전용).')], y=6.45, size=11.5, bottom=6.9)

# =============================================================== D2 results
s = D.slide('결과: v9 대 v10', '동일 운동모델, ZK 톱니파 잡음 켬. 위: Line2 중심 횡오차, 가운데: 펜 끝, 아래: 첫 회전 heading', ['Simulation'],
            cite='v10_vs_v9.png: improved 폐루프 실행. 펜 오차는 PenTrace 의 참값 기준.',
            note='회전 시간은 2.62 s 에서 1.00 s 로, Line2 중심 횡오차 RMS 는 6.9 mm 에서 4.2 mm 로 줄었음. 펜 오차는 거의 같고, 최대값 8.17 mm 는 Line2 진입 순간의 값임. 잡음 0 에서 펜 RMS 는 0.76 대 0.77 mm.')
D.img(s, os.path.join(IMG10, 'v10_vs_v9.png'), 0.45, 1.3, 6.4, 5.6)
D.table(s, [['지표 (mm)', 'v9', 'v10'],
            ['첫 제자리 회전 시간', '2.62 s', '1.00 s'],
            ['회전 종료 heading', '−92.0°', '−87.7°'],
            ['Line2 중심 RMS / 최대', '6.9 / 13.2', '4.2 / 6.8'],
            ['펜 RMS / 최대', '2.22 / 6.19', '2.29 / 8.17'],
            ['펜 RMS (잡음 0)', '0.76', '0.77']],
        7.05, 1.35, 5.83, [2.6, 1.55, 1.6], 11, 0.34, hl={(1, 2): SHADE, (2, 2): SHADE, (3, 2): SHADE})
D.table(s, [['그림에서', '읽는 것'],
            ['위 (중심 횡오차)', 'v9 는 −13 mm 까지 벗어나 약 10 s 뒤 수렴. v10 은 0–7 mm 안에서 유지'],
            ['가운데 (펜 끝)', '두 판이 거의 겹침. 스테이지 보정 후 남는 오차는 ZK 톱니파가 지배. v10 최대 8.2 mm 는 Line2 시작 순간 값'],
            ['아래 (첫 회전)', 'v9 는 3.5 s 부터 계단식으로 −92° 까지 넘어감. v10 은 약 1 s 에 끝나고 목표 −87.5° (−90° + ψ_ff) 부근'],
            ['원인', 'I1: 요율 루프 강화로 Line 의 heading 정착이 빨라짐. I2: 회전 목표 = Line 기준이라 진입 계단 없음']],
        7.05, 3.6, 5.83, [1.5, 4.33], 10.5, 0.62)

# =============================================================== D3 open issues
s = D.slide('미확인 사항', '코드 대조에서 남은 모호점 (제어 동작에 관련된 것만)', ['Open issues'],
            note='ALGORITHMS_draft.md 12 절의 15 항목 중 제어 동작에 관련된 것만 추림. 실험 전에 확인할 항목은 PID3 리셋 설계, Goto 목표, crab FF 의 근거, r_pen0 실측임.')
D.table(s, [['#', '항목', '내용', '영향'],
            ['1', 'K_θ 값', '실제 3.0 (K_ptheta), 파라미터 주석·Line 코드 주석은 2.5', '문서 정합'],
            ['2', 'PID3 샘플 시간', 'SampleTime = −1 (상속), 0.01 s 로 가정', '이산 적분 해석'],
            ['3', 'PID3 리셋', 'Line 진입·이탈 에지에서만 x_I = 0. Goto 진입 리셋 없음, Turning 중 적분 계속', '의도 확인 필요'],
            ['4', 'Turning ω 법칙', 'K_ψ, W_MIN, W_MAX 와 turn_w_guard 는 turn_ctrl 이 W 를 대체하므로 구동 미사용', '로그·PID3 상태만'],
            ['5', 'Goto 목표', 'WP_prev = p_start (ARM 이전 고정). 대기 중 ZK 표류 > 0.015 m 이면 Goto 가 짧게 움직임', '이름과 동작 불일치'],
            ['6', 'wp_idx 지연', 'waypoint_manager 는 1 스텝 지연 wp_idx 사용, turn_ctrl ENTRY 1 스텝이 흡수', '정량 미확인'],
            ['7', 'crab FF 근거', '중력 크리프 보상 방향과 2.5° 의 출처가 코드에 없음', 'I2 의 물리적 근거'],
            ['8', 'r_pen0', 'setup_run 주석에 "not verified"', '펜 보정 정확도'],
            ['9', '안전 프리셋', 'test: 스텝 게이트 로그 전용, stale_T 3.0 s, 띠 고장 비활성. full 프리셋은 수치가 다름', '실험 설정']],
        0.45, 1.35, 12.43, [0.45, 1.9, 7.6, 2.5], 11, 0.5)

# =============================================================== D4 references
s = D.slide('참고문헌', '궤도차량 모델(강의 기준 문헌)과 제어기 원본', note='Zou 2018 과 Sabiha 2022 는 운동모델의 기준 문헌임. 제어기 원본 저장소는 URL 만 표기함.')
refs = ['W. Zou, J. Angeles, K. Hassani, "Dynamic modeling and trajectory tracking control of unmanned tracked vehicles," Robotics and Autonomous Systems 110, 2018, pp. 102-111. doi:10.1016/j.robot.2018.09.008',
        'M. Sabiha, M. A. Kamel, E. Said, W. M. Hussein, "ROS-based trajectory tracking control for autonomous tracked vehicle using optimized backstepping and sliding mode control," Robotics and Autonomous Systems 152, 2022, 104058. doi:10.1016/j.robot.2022.104058',
        '제어기 원본 (v9 Simulink): https://github.com/ThaiHoaBKDN/mc-robot-ins2v9-simulink',
        '본 자료의 수식·수치: MC_Handover/7_simulation/4_algorithms/ALGORITHMS_draft.md (improved_sim.slx 의 코드·파라미터 대조), 결과 그림: 3_improved/1_img/v10_vs_v9.png']
D.text(s, 0.45, 1.4, 12.43, 4.0, ['[%d] %s' % (i + 1, r) for i, r in enumerate(refs)], 13)

# ------------------------------------------------------------------ finish
out = os.path.join(HERE, sys.argv[1] if len(sys.argv) > 1 else 'v10_Algorithm_latex.pptx')
n = D.finish(out)
print('slides', n)
print('issues', D.issues)
with open(os.path.join(HERE, 'all_equations.tex'), 'w', encoding='utf-8') as f:
    f.write('% All equations of the v10 deck, in slide order.\n')
    for e in ALL_EQ:
        f.write('\\[ ' + e + ' \\]\n\n')
print('equations', len(ALL_EQ))
