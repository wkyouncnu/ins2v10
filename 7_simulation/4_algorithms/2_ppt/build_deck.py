# -*- coding: utf-8 -*-
"""Algorithm deck: straight-line tracking control of the magnet-adhesion wall-climbing tracked robot (final controller).
Korean body text in bullet style, all mathematics as LaTeX pictures (alt text 'LaTeX: <src>', replaced by MathType
objects in mt_replace.py), IEEE-style algorithm boxes and MATLAB code excerpts rendered by pdflatex (alg/*.tex),
geometry figures from figs.py, Stateflow chart exported off-screen (fig/stateflow_chart.png).
Usage: py build_deck.py [out.pptx]"""
import os, sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
from deck_lib import *
import figs

ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))                 # 7_simulation
IMG = os.path.join(ROOT, '3_improved', '1_img')
FIGD = os.path.join(HERE, 'fig')
CODE = os.path.join(HERE, 'code')
D = Deck()
B = lambda x: ('b', x); H_ = lambda x: ('h', x); T = lambda x: ('t', x)
TNR = 'Times New Roman'
EQN = [0]


def eqn(s, src, x, y, w, scale=1.4, maxh=None):
    EQN[0] += 1
    return D.eqn(s, src, x, y, w, EQN[0], scale, maxh)


def eqs(s, srcs, x, y, w, gap=0.12, scale=1.4, maxh=None):
    for src in srcs:
        y += eqn(s, src, x, y, w, scale, maxh) + gap
    return y


def bullets(s, items, x, y, w, size=12.5, bottom=6.9):
    return D.flow(s, [B(t) if not isinstance(t, tuple) else t for t in items], x=x, y=y, w=w, size=size, bottom=bottom)


def fig(s, png, lim, x, y, w, anchors, labels, sc=1.0):
    """Place a figs.py picture (covers exactly lim) and its LaTeX labels: labels = {anchor: (latex, ha, va)}."""
    x0, x1, y0, y1 = lim
    h = w * (y1 - y0) / (x1 - x0)
    pic = s.shapes.add_picture(png, Inches(x), Inches(y), Inches(w), Inches(h))
    pic._element.nvPicPr.cNvPr.set('descr', 'Figure')
    k = w / (x1 - x0)
    for key, v in labels.items():
        src, ha, va = (v + ('c', 'c'))[:3] if isinstance(v, tuple) else (v, 'c', 'c')
        ax, ay = anchors[key]
        D.lbl(s, src, x + (ax - x0) * k, y + (y1 - ay) * k, sc * 1.3, ha, va)
    return h


def cap(s, x, y, w, txt):
    D.text(s, x, y, w, 0.28, txt, 11, False, True, color=GREY, font=FONT, align=PP_ALIGN.CENTER)


def note(s, x, y, w, txt, size=10.5):
    D.text(s, x, y, w, 0.28, txt, size, False, False, color=GREY, font=FONT)


def blk(s, x, y, w, h, label, sub=None, shade=False, size=11.5):
    D.rect(s, x, y, w, h, fill=SHADE if shade else WHITE, line=INK, lw=1.0)
    D.text(s, x + 0.03, y + (0.04 if sub else 0), w - 0.06, h - (0.3 if sub else 0), label, size, False, color=INK,
           font=FONT, align=PP_ALIGN.CENTER, anchor=MSO_ANCHOR.MIDDLE)
    if sub:
        D.lbl(s, sub, x + w / 2, y + h - 0.2, 0.95)


def code_file(name):
    return open(os.path.join(CODE, name), encoding='utf-8').read()


def strip_comment(l):
    """MATLAB line without its % comment. A quote opens a string only where a transpose cannot stand."""
    q = False
    for i, ch in enumerate(l):
        if ch == "'":
            prev = l[:i].rstrip()[-1:] if not q else ''
            if q or not (prev.isalnum() or prev in ")]}_.'"):
                q = not q
        elif ch == '%' and not q:
            return l[:i]
    return l


def excerpt(name, start, end, tail=''):
    """Lines of a model MATLAB script from the line containing `start` to the line containing `end`, comments removed."""
    ls = code_file(name).split('\n')
    i = next(k for k, l in enumerate(ls) if start in l)
    j = next(k for k in range(i, len(ls)) if end in ls[k])
    out = []
    for l in ls[i:j + 1]:
        c = strip_comment(l).rstrip()
        if c.strip():
            out.append(c)
    ind = min(len(l) - len(l.lstrip()) for l in out)
    return '\n'.join(l[ind:] for l in out) + ('\n' + tail if tail else '')


def pf_code():
    """Prediction and correction of zk_filter_step.m; bookkeeping lines (flag resets, logging) omitted."""
    skip = ('s.reject = false', 's.t_reject = 0', 's.reconverge = false', 's.innov_norm', 'n = sqrt')
    ls = [l for l in excerpt('zk_filter_step.m', 'innov = z - s.p_hat;', 's.reject = true;').split('\n') if not any(k in l for k in skip)]
    ls = [l for l in ls if l not in ('    if n < P.gate', '    end')]
    ls = [l.replace('if n >', 'if norm(innov) >').replace('elseif n <', 'elseif norm(innov) <') for l in ls]
    head = 'if s.valid, s.p_hat = s.p_hat + P.Ts * v_wall; end   % prediction\n% new sample z:\n'
    return head + '\n'.join(ls) + '\nend   % flag resets omitted'


def title_like(s):
    D.text(s, 0.45, 7.18, 6, 0.25, D.footer, 9, color=LGREY)
    D.text(s, 11.88, 7.18, 1.0, 0.25, '', 9, color=GREY, align=PP_ALIGN.RIGHT)


# =============================================================== Title
s = D.p.slides.add_slide(D.blank)
s.background.fill.solid(); s.background.fill.fore_color.rgb = WHITE
D.text(s, 0.7, 1.35, 6.4, 0.4, 'AI Field Robotics Lab · Chungnam National University', 12, True, color=GREY)
D.text(s, 0.7, 1.9, 6.3, 1.8, ['자석 흡착식 벽면 궤도 로봇의', '직선 경로 추종 제어 알고리즘'], 30 if LANG != 'en' else 25, True, color=NAVY, font=SERIF)
D.text(s, 0.7, 3.55, 6.3, 0.9, 'Straight-Line Path Tracking Control of a Magnet-Adhesion Wall-Climbing Tracked Robot with an XY Pen Stage'
       if LANG != 'en' else 'Magnet-adhesion wall-climbing tracked robot with an XY pen stage: estimation, guidance, control and allocation',
       15, False, True, color=GREY, font=TNR)
D.text(s, 0.7, 4.65, 6.0, 1.3, ['· UWB/초음파 측위(ZeroKey) 기반 위치·heading 추정', '· 가상 기준점 추종 유도와 요 각속도 PI 제어',
                                '· 제자리 선회 구동 상태기계와 궤도 PWM 배분', '· XY 스테이지 펜 위치 보정'], 13, color=BODY)
h = fig(s, *figs.frames()[:2], 7.3, 1.2, 5.6, figs.frames()[2],
        {'xI': r'x_I', 'yI': r'y_I', 'zI': r'z_I', 'xB': r'x_B', 'yB': r'y_B', 'psi': r'\psi'})
title_like(s)
s.notes_slide.notes_text_frame.text = tr('벽면에서 직선을 따라 주행하며 펜으로 선을 그리는 궤도 로봇의 최종 제어 알고리즘 정리.')

# =============================================================== Outline
s = D.slide('목차', '추정 → 감시 → 유도 → 제어 → 배분의 순서로 정리함')
D.table(s, [['구분', '주제', '내용'],
            ['I', '시스템과 문제 정의', '로봇 구성·치수, 좌표계와 heading 정의, 기호, 제어 구조, 미션 상태기계'],
            ['II', '상태 추정', '측정 유효성 검사, 위치 추정기(상보 필터), heading 추정(쿼터니언 비틀림 각), 회전중심 변환'],
            ['III', '유도와 제어', '안전 감시, 웨이포인트 관리, 가상 기준점 추종, 제자리 선회 목표·구동, 요 각속도 PI, 속도 제어'],
            ['IV', '구동과 보조 장치', '궤도 PWM 배분, XY 스테이지 펜 보정, 주요 파라미터, 참고문헌']],
        0.45, 1.45, 12.43, [0.8, 2.8, 8.8], 13, 0.7)
bullets(s, ['모든 수식과 수치는 Simulink 모델의 MATLAB Function·Stateflow 코드와 파라미터 파일에서 확인한 값임',
            '제어 주기 0.01 s, 위치·자세 측정 약 20 Hz, 모터·스테이지 명령 발행 20 Hz'], 0.45, 5.2, 12.43, 13)

# =============================================================== PART I
D.section('Part I', '시스템과\n문제 정의', ['로봇 구성과 치수', '좌표계와 heading', '기호 정의', '제어 구조', '미션 상태기계'],
          pic=os.path.join(FIGD, 'g_frames.png'))

# ---------------------------------------------------------------- I-1 robot
s = D.slide('대상 시스템: 자석 흡착식 궤도 로봇과 펜 스테이지', '차체 좌표계 기준 센서·펜 장착 위치와 주요 치수 (CAD 윗면도)', ['AVT-3C'],
            note='회전중심은 좌우 궤도 중심선의 중점으로 둠. ZeroKey 모바일 태그는 회전중심 앞 164.25 mm, 펜은 스테이지 중앙일 때 앞 24.67 mm 에 있음.')
p, lim, A = figs.robot_body()
fig(s, p, lim, 0.55, 1.3, 5.3, A,
    {'xB': (r'x_B', 'l', 'c'), 'yB': (r'y_B', 'c', 'b'), 'pc': (r'O_B', 'l', 'c'), 'vL': (r'v_L', 'r', 'c'), 'vR': (r'v_R', 'l', 'c'),
     'rt': (r'\mathbf{r}_t', 'l', 'c'), 'tag': (r'\mathrm{ZK\ tag}', 'l', 'c'), 'pen': (r'\mathbf{r}_s', 'r', 'c'),
     'B': (r'2k_w=288.6\ \mathrm{mm}', 'c', 'b'), 'W': (r'342\ \mathrm{mm}', 'c', 't'), 'L': (r'420\ \mathrm{mm}', 'l', 'c'),
     'stage': (r'50.8\times50.8\ \mathrm{mm}', 'r', 'c')}, 0.85)
D.symtable(s, [['항목', '기호', '값 (차체 좌표 [전진, 왼쪽])'],
               ['회전중심 (차체 좌표 원점)', r'$O_B$', '좌우 궤도 중심선의 중점'],
               ['ZeroKey 모바일 태그', r'$\mathbf{r}_t$', '[164.25, −1.29] mm'],
               ['펜 끝 (스테이지 중앙)', r'$\mathbf{r}_s$', '[24.67, 2.04] mm'],
               ['궤도 중심 간 거리', r'$2k_w$', '288.6 mm'],
               ['XY 스테이지 행정', '', '50.8 mm × 50.8 mm (중앙 25.4 mm)'],
               ['차체 크기', '', '420 mm × 342 mm × 99 mm']],
            6.3, 1.35, 6.58, [2.3, 0.9, 3.4], 11, 0.37)
D.table(s, [['센서·출력', '주기', '제어 사용'],
            ['ZeroKey 위치·속도·쿼터니언', '약 20 Hz, 지연 약 50 ms', '위치·heading·요 각속도'],
            ['Xsens IMU', '100 Hz', '미사용 (기록 전용)'],
            ['스테이지 엔코더', '20 Hz', '스테이지 상태 확인'],
            ['제어 연산 / 명령 발행', '100 Hz / 20 Hz', '전 블록 / 모터·스테이지']],
        6.3, 4.15, 6.58, [2.6, 2.1, 1.88], 11, 0.37)
bullets(s, ['궤도 속도는 좌우 PWM 으로 개별 지령, 차체는 skid-steer 기구학',
            '펜 위치는 XY 스테이지가 차체 좌표에서 독립적으로 보정'], 6.3, 6.1, 6.58, 11.5)

# ---------------------------------------------------------------- I-2 frames
s = D.slide('좌표계와 heading 정의', '벽면을 바깥에서 볼 때의 관성 좌표계와 차체 좌표계', ['Frames'],
            note='관성 좌표계 x_I 는 위, y_I 는 왼쪽, z_I 는 벽 바깥. x_I × y_I = z_I 이므로 오른손 좌표계임. heading 은 x_I 에서 x_B 까지 z_I 축 기준 반시계 방향 각. Zou(2018)·Sabiha(2022) 의 궤도차량 정의(관성 좌표계 기준 차체 전진축의 각)와 같은 형식이며 축 이름만 벽면 배치에 맞춤.')
p, lim, A = figs.frames()
fig(s, p, lim, 0.45, 1.35, 5.9, A,
    {'xI': (r'x_I', 'l', 'c'), 'yI': (r'y_I', 'c', 'b'), 'zI': (r'z_I', 'l', 'c'), 'OI': (r'O_I', 'l', 'c'),
     'xB': (r'x_B', 'r', 'c'), 'yB': (r'y_B', 'r', 'c'), 'psi': (r'\psi', 'c', 'c'), 'p': (r'\mathbf{p}', 'l', 'c'),
     'tag': (r'\mathrm{ZK\ tag}', 'l', 'c'), 'pc': (r'O_B', 'l', 'c')}, 0.9)
y = eqs(s, [r'\mathbf{p}=\begin{bmatrix}p_1\\ p_2\end{bmatrix},\qquad \mathbf{f}(\psi)=\begin{bmatrix}\cos\psi\\ \sin\psi\end{bmatrix},\qquad \mathbf{l}(\psi)=\begin{bmatrix}-\sin\psi\\ \cos\psi\end{bmatrix}',
            r'R(\psi)=\begin{bmatrix}\cos\psi & -\sin\psi\\ \sin\psi & \cos\psi\end{bmatrix},\qquad \dot{\mathbf{p}}=u\,\mathbf{f}(\psi)+v_y\,\mathbf{l}(\psi),\qquad \dot\psi=\omega'],
        6.6, 1.35, 6.28, 0.1, 1.35)
D.symtable(s, [['좌표계', '축 정의', '관계'],
               ['관성 좌표계 (제어기)', '위, 왼쪽, 벽 바깥', r'$(x_I,\,y_I,\,z_I)$'],
               ['차체 좌표계', '전진, 왼쪽, 벽 바깥', r'$(x_B,\,y_B,\,z_B)$'],
               ['ZeroKey 월드', '왼쪽, 벽 바깥, 위', r'$(p_1,p_2)=(z_{zk},\,x_{zk})$'],
               ['벽면 (시뮬레이터)', '오른쪽, 위, 벽 바깥', r'$(x_w,y_w)=(-p_2,\,p_1)$']],
            6.6, y + 0.05, 6.28, [2.1, 1.9, 2.28], 11, 0.38)
bullets(s, ['heading 은 관성 좌표계 첫째 축에서 차체 전진축까지의 반시계 방향 각 (위 0, 왼쪽 90°, 아래 180°)',
            '첫째·둘째 축의 순서를 바꾸면 좌수계가 되어 요 각속도 되먹임의 부호가 반전됨',
            '궤도차량 문헌의 정의(관성 좌표계에 대한 차체 전진축 각)와 같은 형식이며 축 이름만 벽면 배치에 맞춤'],
        6.6, y + 2.05, 6.28, 11.5)

# ---------------------------------------------------------------- I-3 nomenclature
s = D.slide('기호 정의', '본 자료 전체에서 같은 기호를 같은 의미로 사용함', ['Nomenclature'])
L = [['기호', '의미', '단위'],
     [r'$\mathbf{p}=[p_1,\,p_2]^{\top}$', '회전중심 위치 (관성 좌표계)', 'm'],
     [r'$\mathbf{z},\ \mathbf{v}_{z}$', 'ZeroKey 태그 위치·속도 측정', 'm, m/s'],
     [r'$\hat{\mathbf{p}}_t$', '태그 위치 추정값', 'm'],
     [r'$\psi,\ \omega$', 'heading, 요 각속도', 'rad, rad/s'],
     [r'$\omega_m,\ \omega_f,\ \omega_c$', '요 각속도 측정·필터·명령', 'rad/s'],
     [r'$u,\ v_c,\ v_s$', '전진 속도 측정·명령·평활 명령', 'm/s'],
     [r'$V,\ W$', '전진·조향 구동량 (0.5 = PWM 진폭 전부)', '–'],
     [r'$T_s,\ T_z$', '제어 주기, 측정 주기', 's']]
R_ = [['기호', '의미', '단위'],
      [r'$\mathbf{w}_1,\ \mathbf{w}_2$', '현재 구간 시작·끝 웨이포인트', 'm'],
      [r'$\mathbf{d}=[d_1,\,d_2]^{\top}$', '구간 벡터, 관성 좌표 성분', 'm'],
      [r'$\psi_P,\ \psi_{ff}$', '경로각, crab 각 피드포워드', 'rad'],
      [r'$\mathbf{t},\ \mathbf{n}$', '경로 접선·법선 단위벡터', '–'],
      [r'$\mathbf{p}_r,\ v_{ref}$', '가상 기준점, 기준 속도', 'm, m/s'],
      [r'$e_x,\ e_y,\ e_\psi$', '차체 좌표 전·횡 오차, heading 오차', 'm, rad'],
      [r'$\mathbf{r}_t,\ \mathbf{r}_s$', '태그·펜 장착 위치 (차체 좌표)', 'm'],
      [r'$k_w$', '궤도 중심 간 거리의 절반', 'm']]
D.symtable(s, L, 0.45, 1.4, 6.1, [2.2, 2.9, 1.0], 11.5, 0.5)
D.symtable(s, R_, 6.78, 1.4, 6.1, [2.2, 2.9, 1.0], 11.5, 0.5)
bullets(s, ['연산자: 각도 정규화와 포화 함수를 다음과 같이 정의함'], 0.45, 6.15, 12.43, 11.5)
eqn(s, r'\mathrm{wrap}(a)=\mathrm{atan2}(\sin a,\,\cos a),\qquad \mathrm{sat}_{[a,\,b]}(x)=\min\left(b,\,\max(a,\,x)\right),\qquad \mathrm{sat}_c(x)=\mathrm{sat}_{[-c,\,c]}(x)',
    0.45, 6.5, 12.43, 1.3)

# ---------------------------------------------------------------- I-4 architecture
s = D.slide('제어 구조', '측정에서 궤도 PWM 까지 한 제어 주기 안의 신호 흐름', ['Architecture'],
            note='윗줄은 추정, 아랫줄은 감시·유도·제어·배분. 펜 스테이지 보정은 로봇 제어와 독립인 가지임.')
yt, hb = 1.65, 0.95
X = [0.5, 2.95, 5.45, 8.0, 10.6]
blk(s, X[0], yt, 1.85, hb, 'ZeroKey 측위', r'\mathbf{z},\ \mathbf{v}_z,\ \mathbf{q}')
blk(s, X[1], yt, 1.95, hb, '측정 유효성 검사', r'\mathrm{Alg.\ 1}')
blk(s, X[2], yt, 2.0, hb, '위치 추정기', r'\mathrm{Alg.\ 2}', shade=True)
blk(s, X[3], yt, 2.05, hb, '회전중심 변환', r'\mathbf{p}=\hat{\mathbf{p}}_t-R(\psi)\mathbf{r}_t')
blk(s, X[4], yt, 2.2, hb, '펜 스테이지 보정', r'\mathrm{Alg.\ 10}')
blk(s, X[2], yt + 1.35, 2.0, 0.8, 'heading 추정', r'\mathrm{Alg.\ 3}', shade=True)
for a, b in ((X[0] + 1.85, X[1]), (X[1] + 1.95, X[2]), (X[2] + 2.0, X[3])):
    D.arrow(s, [(a, yt + hb / 2), (b, yt + hb / 2)])
D.arrow(s, [(X[1] + 0.97, yt + hb), (X[1] + 0.97, yt + 1.75), (X[2], yt + 1.75)])
D.arrow(s, [(X[2] + 2.0, yt + 1.75), (X[3] + 0.6, yt + 1.75), (X[3] + 0.6, yt + hb)])
D.arrow(s, [(X[3] + 2.05, yt + 0.25), (X[4], yt + 0.25)])
D.lbl(s, r'\hat{\mathbf{p}}_t', X[2] + 2.25, yt + 0.28, 0.95); D.lbl(s, r'\psi,\ \omega_m', X[2] + 2.3, yt + 1.58, 0.95)
D.lbl(s, r'\mathbf{s}_{cmd}', X[4] + 1.1, yt + hb + 0.25, 0.95)
D.arrow(s, [(X[4] + 1.1, yt + hb), (X[4] + 1.1, yt + hb + 0.1)], head=False)
yb2 = 4.35
C = [0.5, 2.95, 5.45, 8.0, 10.6]
blk(s, C[0], yb2, 1.85, hb, '안전 감시', r'\mathrm{Alg.\ 4}')
blk(s, C[1], yb2, 1.95, hb, '미션 상태기계', r'\mathrm{Stateflow}', shade=True)
blk(s, C[2], yb2, 2.0, hb, '유도', r'\mathrm{Alg.\ 5,\ 6}')
blk(s, C[3], yb2, 2.05, hb, '요 각속도 PI · 속도 PI+FF', r'\mathrm{Alg.\ 7,\ 8}', size=11)
blk(s, C[4], yb2, 2.2, hb, '궤도 PWM 배분', r'\mathrm{Alg.\ 9}')
for a, b in ((C[0] + 1.85, C[1]), (C[1] + 1.95, C[2]), (C[2] + 2.0, C[3]), (C[3] + 2.05, C[4])):
    D.arrow(s, [(a, yb2 + hb / 2), (b, yb2 + hb / 2)])
D.arrow(s, [(X[3] + 1.4, yt + hb), (X[3] + 1.4, 3.98), (C[2] + 1.55, 3.98), (C[2] + 1.55, yb2)])
D.lbl(s, r'\mathbf{p},\ \psi', X[3] + 1.5, 3.2, 0.95, 'l')
D.lbl(s, r'\mathrm{mode}', C[1] + 2.25, yb2 + 0.25, 0.85); D.lbl(s, r'(v_c,\,\omega_c)', C[2] + 2.3, yb2 + 0.22, 0.85)
D.lbl(s, r'(V,\,W)', C[3] + 2.33, yb2 + 0.22, 0.85)
D.arrow(s, [(C[4] + 1.1, yb2 + hb), (C[4] + 1.1, yb2 + 1.45)]); D.lbl(s, r'\mathrm{PWM}_L,\ \mathrm{PWM}_R', C[4] + 1.25, yb2 + 1.25, 0.9, 'l')
blk(s, 5.45, 6.05, 4.6, 0.6, '로봇 (궤도 구동부)  ·  XY 스테이지', None)
D.arrow(s, [(C[4] + 1.1, yb2 + 1.45), (C[4] + 1.1, 6.35), (10.05, 6.35)])
D.arrow(s, [(5.45, 6.35), (0.25, 6.35), (0.25, yt + hb / 2), (X[0], yt + hb / 2)])
note(s, 0.35, 6.42, 4.9, '측정 (벽면 운동 → ZeroKey 측위)', 10)
note(s, 0.5, 1.28, 6.0, '추정', 11); note(s, 0.5, 3.98, 4.0, '감시 · 유도 · 제어 · 배분', 11)

# ---------------------------------------------------------------- I-5 Stateflow
s = D.slide('미션 상태기계 (Stateflow)', '활성 상태 하나가 유도 법칙을 선택하고 구간 번호를 관리함', ['Stateflow'],
            note='Simulink 모델의 Stateflow 차트를 그대로 내보낸 그림임. 전이 조건의 입력은 모두 1 스텝 지연을 거침.')
D.img(s, os.path.join(FIGD, 'stateflow_chart.png'), 0.45, 1.3, 6.2, 5.55)
cap(s, 0.45, 6.85, 6.2, 'Simulink 모델의 미션 차트 (오프스크린 내보내기)')
D.symtable(s, [['전이', '조건', '동작'],
               ['대기 → 시작점 접근', r'$\mathrm{ready}\wedge\mathrm{armed}$', '구간 번호 1'],
               ['시작점 접근 → 선회', r'$\|\mathbf{w}_1-\mathbf{p}\|<\epsilon_w$', '–'],
               ['선회 → 직선 추종', r'$t_{st}\ge1\,\mathrm{s}\ \wedge\ |e_\psi|<2^\circ\,\mathrm{for}\ 0.3\,\mathrm{s}$', '구간 시작 시각 기록'],
               ['직선 추종 → 분기', r'$s_{rem}<\epsilon_w$', '구간 번호 증가'],
               ['분기 → 선회', r'$i\le n$', '다음 구간'],
               ['분기 → 정지', r'$i>n$', '명령 0, 구동 중립']],
            6.85, 1.35, 6.03, [1.75, 2.95, 1.33], 10.5, 0.48)
bullets(s, ['선회 종료 조건에는 제자리 선회 상태기계의 정지 판정 (요 각속도 2°/s 미만) 이 함께 들어감',
            '도달 반경 15 mm. 웨이포인트 2 개일 때 선회와 직선 추종을 두 번씩 거친 뒤 정지',
            '각 상태의 출력은 하나의 명령 벡터로 병합되어 제어 블록에 전달됨'], 6.85, 4.85, 6.03, 11.5)

# =============================================================== PART II
D.section('Part II', '상태 추정', ['측정 유효성 검사', '위치 추정기 (상보 필터)', 'heading 추정', '회전중심 변환'],
          pic=os.path.join(FIGD, 'pf_result.png'))

# ---------------------------------------------------------------- II-1 gate
s = D.slide('측정 유효성 검사', '새 표본의 판정, 이상 표본의 기각, 측정 중단 뒤 재획득', ['Measurement gate'],
            note='기본 시험 설정에서는 스텝 검사가 기록 전용이고 벽 수직 거리 범위를 벗어난 표본만 버림. 실제 이상치 제거는 위치 추정기의 혁신 게이트가 담당함.')
y = eqs(s, [r'\mathbf{p}_{pred}=\mathbf{z}_{a}+\mathbf{v}_{a}\,\Delta t,\qquad \Delta t=\max\left(\Delta t_{min},\ t_k-t_a\right)',
            r'r_1:\ \|\mathbf{z}_k-\mathbf{p}_{pred}\|>g_p,\qquad r_2:\ \frac{\|\mathbf{z}_k-\mathbf{z}_a\|}{\Delta t}>g_v,\qquad r_3:\ n_{zk}\notin[n_{min},\,n_{max}]'],
        0.45, 1.35, 6.4, 0.12, 1.4)
D.symtable(s, [['기호', '의미', '값'],
               [r'$\mathbf{z}_a,\ \mathbf{v}_a,\ t_a$', '마지막 채택 표본의 위치·속도·시각', '–'],
               [r'$g_p,\ g_v$', '위치·속도 문턱', '0.03 m, 0.5 m/s'],
               [r'$\Delta t_{min}$', '표본 간격 하한', '0.04 s'],
               [r'$n_{zk}$', '벽 수직 방향 측정 (허용 범위)', '0 – 0.4 m'],
               [r'$T_{acq},\ T_{stale}$', '추적 진입 시간, 중단 판정 시간', '1.0 s, 3.0 s']],
            0.45, y + 0.05, 6.4, [1.7, 3.1, 1.6], 10.5, 0.4)
bullets(s, ['상태: 무측정 → 획득 → 추적, 측정 중단 시 정체, 재획득 위치 급변 시 고장',
            '시험 설정에서는 스텝 검사를 기록에만 사용하고 범위 밖 표본만 기각'], 0.45, y + 2.6, 6.4, 11.5)
D.alg(s, 'alg1', 1, 'Measurement validation (every $T_s$)',
      [r'\Require stamped sample $(\mathbf{z}_k,\mathbf{v}_{z,k},t_k)$, state $g\in\{$NoData, Acquire, Track, Stale$\}$',
       r'\If{a new stamp has arrived}',
       r'  \State $b\gets[\,n_{min}\le n_{zk}\le n_{max}\,]$',
       r'  \If{$g=$ NoData} \State accept if $b$; $g\gets$ Acquire',
       r'  \ElsIf{$g\in\{$Acquire, Track$\}$} \State accept if $b$ (and $\neg r_1\wedge\neg r_2$ when the step check is enabled)',
       r'  \ElsIf{$g=$ Stale} \State accept if $b$ and the jump is plausible; $g\gets$ Acquire',
       r'  \State fault if the re-acquisition jump is too large',
       r'  \EndIf',
       r'  \If{accepted} $(\mathbf{z}_a,\mathbf{v}_a,t_a)\gets(\mathbf{z}_k,\mathbf{v}_{z,k},t_k)$ \EndIf',
       r'\EndIf',
       r'\If{$g=$ Acquire for $T_{acq}$} $g\gets$ Track \EndIf',
       r'\If{$g\in\{$Acquire, Track$\}$ and $t-t_a>T_{stale}$} $g\gets$ Stale \EndIf',
       r'\Ensure held sample $(\mathbf{z}_a,\mathbf{v}_a)$, state $g$'],
      7.05, 1.35, 5.83, 5.5)

# ---------------------------------------------------------------- II-2 estimator principle
s = D.slide('위치 추정기의 원리: 고정 이득 상보 필터', '정확한 속도를 적분하고, 표류하는 위치 측정은 느리게만 반영함', ['Position estimator'],
            note='칼만 필터도 파티클 필터도 아님. 속도 적분(고주파 경로)과 위치 측정(저주파 경로)을 시정수 4 s 로 섞는 상보 필터이며, 공분산을 갱신하지 않는 정상상태 칼만 필터와 같은 구조임.')
bullets(s, [('h', '측정의 특성'),
            'ZeroKey 위치: 1–2 s 동안 서서히 표류한 뒤 초음파 재정렬 순간 되돌아가는 톱니파 오차',
            'ZeroKey 속도: 톱니파 성분이 거의 없어 단기 적분에 적합',
            ('h', '추정 방법'),
            '매 제어 주기 속도 적분으로 예측, 새 위치 표본마다 혁신의 일정 비율만 보정',
            '칼만 필터·파티클 필터가 아닌 고정 이득 관측기. 공분산 갱신이 없는 정상상태 칼만 필터와 같은 구조'],
        0.45, 1.3, 6.3, 12.5, 4.3)
y = eqs(s, [r'\dot{\hat{\mathbf{p}}}_t=\mathbf{v}_z+\frac{1}{\tau}\left(\mathbf{z}-\hat{\mathbf{p}}_t\right)',
            r'\hat{P}_t(s)=\underbrace{\frac{1}{\tau s+1}}_{\mathrm{low\ pass}}Z(s)+\underbrace{\frac{\tau s}{\tau s+1}}_{\mathrm{high\ pass}}\frac{V_z(s)}{s}',
            r'f_c=\frac{1}{2\pi\tau}=0.04\ \mathrm{Hz}\quad(\tau=4\ \mathrm{s})'],
        0.45, 4.35, 6.3, 0.1, 1.35)
# filter block diagram (right)
yy = 1.75
D.lbl(s, r'\mathbf{v}_z', 7.0, yy + 0.35, 1.0, 'l', 'c'); D.arrow(s, [(7.35, yy + 0.35), (8.35, yy + 0.35)])
D.sumj(s, 8.5, yy + 0.35, signs='++')
D.arrow(s, [(8.63, yy + 0.35), (9.25, yy + 0.35)])
D.block(s, 9.25, yy, 0.85, 0.7, None, r'\frac{1}{s}', sc=1.1)
D.arrow(s, [(10.1, yy + 0.35), (12.6, yy + 0.35)]); D.lbl(s, r'\hat{\mathbf{p}}_t', 12.65, yy + 0.35, 1.0, 'l', 'c')
D.arrow(s, [(11.3, yy + 0.35), (11.3, yy + 2.25), (10.5, yy + 2.25), (10.5, yy + 1.98)], head=True)
D.lbl(s, r'\mathbf{z}', 7.0, yy + 1.85, 1.0, 'l', 'c'); D.arrow(s, [(7.35, yy + 1.85), (10.37, yy + 1.85)])
D.sumj(s, 10.5, yy + 1.85, signs='+-')
D.arrow(s, [(10.5, yy + 1.72), (10.5, yy + 1.45), (9.7, yy + 1.45), (9.7, yy + 1.2)])
D.block(s, 9.3, yy + 0.85, 0.8, 0.35, None, r'\frac{1}{\tau}', sc=0.85)
D.arrow(s, [(9.3, yy + 1.02), (8.5, yy + 1.02), (8.5, yy + 0.48)])
D.lbl(s, r'\boldsymbol{\nu}=\mathbf{z}-\hat{\mathbf{p}}_t', 10.75, yy + 1.4, 0.9, 'l', 'c')
cap(s, 7.0, yy + 2.4, 5.88, '연속시간 등가 블록도: 속도 경로(고역)와 위치 경로(저역)의 합')
D.table(s, [['방법', '상태·공분산', '본 추정기와의 차이'],
            ['칼만 필터', '평균 + 공분산 갱신', '이득을 매 표본 계산. 본 방법은 이득 고정'],
            ['파티클 필터', '표본 집합', '비선형·다봉 분포용. 본 문제에 불필요'],
            ['본 추정기 (상보 필터)', '평균만', '이득 = 측정 주기 / 시정수 = 0.0125']],
        7.0, 4.6, 5.88, [1.75, 1.55, 2.58], 10.5, 0.42)
note(s, 7.0, 6.35, 5.88, '시정수보다 빠른 위치 변화는 속도로, 느린 표류는 위치 측정으로 따라감', 10.5)

# ---------------------------------------------------------------- II-3 estimator discrete
s = D.slide('위치 추정기: 이산 구현', '예측 (매 0.01 s), 보정 (새 표본), 기각·재수렴 처리', ['Position estimator'],
            note='정지·제자리 선회 중에는 예측을 멈추고 보정만 함. 2 s 동안 연속 기각되면 센서가 실제로 이동한 것으로 보고 큰 이득으로 재수렴함.')
y = eqs(s, [r'\hat{\mathbf{p}}_t[k+1]=\hat{\mathbf{p}}_t[k]+T_s\,\mathbf{v}_w[k],\qquad \mathbf{v}_w=\begin{cases}\mathbf{v}_z & t_{z}\le T_{v}\\ \bar{u}\,\mathbf{f}(\psi) & T_{v}<t_{z}\le T_{v}+T_{fb}\\ \mathbf{0} & \mathrm{otherwise\ or\ }|v_s[k-1]|<v_h\end{cases}',
            r'\boldsymbol{\nu}=\mathbf{z}-\hat{\mathbf{p}}_t,\qquad \hat{\mathbf{p}}_t\leftarrow\begin{cases}\mathbf{z} & \|\boldsymbol{\nu}\|>d_{r}\\ \hat{\mathbf{p}}_t+\min(1,\,k_{r}\alpha)\,\boldsymbol{\nu} & \mathrm{reconverging}\\ \hat{\mathbf{p}}_t+\alpha\,\boldsymbol{\nu} & \|\boldsymbol{\nu}\|<g\\ \hat{\mathbf{p}}_t & \mathrm{rejected}\end{cases},\qquad \alpha=\frac{T_z}{\tau}'],
        0.45, 1.35, 6.5, 0.15, 1.3)
D.symtable(s, [['기호', '의미', '값'],
               [r'$t_z$', '속도 측정값이 갱신되지 않은 시간', '–'],
               [r'$T_v,\ T_{fb}$', '속도 정체 판정, 추측항법 허용 시간', '0.3 s, 2.0 s'],
               [r'$\bar{u}$', '마지막 정상 표본의 차체축 속력', '–'],
               [r'$T_z,\ \tau,\ \alpha$', '측정 주기, 시정수, 보정 이득', '0.05 s, 4 s, 0.0125'],
               [r'$g,\ d_r$', '혁신 게이트, 초기화 거리', '0.15 m, 0.5 m'],
               [r'$k_r$', '재수렴 이득 배수 (연속 기각 2 s 후)', '8'],
               [r'$v_h$', '예측 정지 속도 (지난 주기 평활 명령)', '0.01 m/s']],
            0.45, y + 0.05, 6.5, [1.4, 3.4, 1.7], 10.5, 0.36)
D.alg(s, 'alg2', 2, 'Velocity-aided position estimator',
      [r'\Require held sample $\mathbf{z}$, velocity $\mathbf{v}_z$, heading $\psi$, previous smoothed command $v_s[k-1]$',
       r'\State $\mathbf{v}_w\gets\mathbf{v}_z$; use $\bar u\,\mathbf{f}(\psi)$ if $\mathbf{v}_z$ is stale, $\mathbf{0}$ after $T_v+T_{fb}$',
       r'\If{$|v_s[k-1]|<v_h$} $\mathbf{v}_w\gets\mathbf{0}$ \Comment{hold in turns and stops}\EndIf',
       r'\State $\hat{\mathbf{p}}_t\gets\hat{\mathbf{p}}_t+T_s\mathbf{v}_w$ \Comment{prediction}',
       r'\If{a new sample $\mathbf{z}$ has arrived}',
       r'  \State $\boldsymbol{\nu}\gets\mathbf{z}-\hat{\mathbf{p}}_t$',
       r'  \If{$\|\boldsymbol{\nu}\|>d_r$} $\hat{\mathbf{p}}_t\gets\mathbf{z}$ \Comment{re-initialise}',
       r'  \ElsIf{reconverging} $\hat{\mathbf{p}}_t\gets\hat{\mathbf{p}}_t+\min(1,k_r\alpha)\boldsymbol{\nu}$',
       r'  \ElsIf{$\|\boldsymbol{\nu}\|<g$} $\hat{\mathbf{p}}_t\gets\hat{\mathbf{p}}_t+\alpha\boldsymbol{\nu}$ \Comment{correction}',
       r'  \Else \ mark rejected; reconverge after 2 s of rejections',
       r'  \EndIf',
       r'\EndIf',
       r'\Ensure tag position estimate $\hat{\mathbf{p}}_t$'],
      7.15, 1.35, 5.73, 2.85)
D.code(s, 'code_pf', pf_code(), 7.15, 4.3, 5.73, 2.6,
       'Code excerpt: zk\\_filter\\_step (called by the PF\\_filter block)')

# ---------------------------------------------------------------- II-4 estimator result
s = D.slide('위치 추정기: 시뮬레이션 결과', '두 번째 직선 구간의 횡방향 위치, 톱니파 측정 오차 포함', ['Position estimator'],
            note='표준편차는 4.9 mm 에서 2.6 mm 로 줄었음. 평균 편차는 센서 톱니파 오차의 평균 성분으로 위치 측정만으로는 관측할 수 없음.')
D.img(s, os.path.join(FIGD, 'pf_result.png'), 0.45, 1.3, 12.43, 3.75)
cap(s, 0.45, 5.05, 12.43, '회색: ZeroKey 측정, 점선: 참값 (태그), 남색: 추정값. 동일 폐루프 시뮬레이션, 구간 길이 21.3 s')
D.table(s, [['오차 (추정 − 참값)', 'ZeroKey 측정', '추정값'],
            ['표준편차', '4.9 mm', '2.6 mm'],
            ['평균 편차', '−5.7 mm', '−6.5 mm'],
            ['RMS', '7.5 mm', '7.0 mm']],
        0.45, 5.45, 6.0, [2.4, 1.8, 1.8], 11, 0.36, hl={(1, 2): SHADE})
bullets(s, ['톱니파의 되돌림이 제거되어 변동 성분이 약 절반으로 감소',
            '평균 편차는 센서 오차의 평균 성분이며 위치 측정만으로는 관측 불가',
            '참값의 완만한 굴곡(로봇의 실제 횡이동)은 추정값이 따라감'], 6.75, 5.45, 6.13, 11.5)

# ---------------------------------------------------------------- II-5 heading
s = D.slide('heading 추정: 쿼터니언 비틀림 각', '출발 순간의 절대 heading 에 이후 차체 수직축 회전각을 누적함', ['Heading'],
            note='절대 heading 은 출발 직전 1 s 창의 원형 평균으로 한 번 정함. 이후에는 출발 순간 쿼터니언에 대한 상대 회전의 차체 수직축 비틀림 각을 누적함. 5° 이상 점프는 두 표본 확인 뒤 받아들임.')
y = eqs(s, [r'\theta_{abs}=\mathrm{wrap}\left(s_a\,\mathrm{atan2}(R_{32},\,R_{31})+c_a\right),\qquad R_{31}=2(q_xq_z-q_wq_y),\quad R_{32}=2(q_yq_z+q_wq_x)',
            r'\theta_0=\mathrm{atan2}\left(\sum_{j=1}^{N_a}\sin\theta_{abs,j},\ \sum_{j=1}^{N_a}\cos\theta_{abs,j}\right)',
            r'\mathbf{q}_r=\mathbf{q}_0^{*}\otimes\mathbf{q},\qquad \delta=\mathrm{wrap}\left(2\ \mathrm{atan2}(q_{r,z},\,q_{r,w})\right)',
            r'\psi=\mathrm{wrap}(\theta_0+\delta),\qquad \omega_m\leftarrow\omega_m+\frac{\Delta t}{\tau_r+\Delta t}\left(\frac{\mathrm{wrap}(\delta-\delta_{prev})}{\Delta t}-\omega_m\right)',
            r'u=\mathbf{f}(\psi)^{\top}\mathbf{v}_z,\qquad v_y=\mathbf{l}(\psi)^{\top}\mathbf{v}_z'],
        0.45, 1.35, 6.9, 0.1, 1.3)
D.symtable(s, [['기호', '의미', '값'],
               [r'$s_a,\ c_a$', '절대 heading 부호·보정 상수', '−1, 2.821°'],
               [r'$N_a$', '출발 직전 평균 창', '100 표본 (1 s)'],
               [r'$\mathbf{q}_0$', '출발 순간 쿼터니언', '–'],
               [r'$\tau_r$', '요 각속도 저역통과 시정수', '0.05 s'],
               [r'$\Delta t$', '측정 시각 간격 (하한)', '0.02 s']],
            0.45, y + 0.05, 6.9, [1.4, 3.6, 1.9], 10.5, 0.36)
D.alg(s, 'alg3', 3, 'Heading from the quaternion twist angle',
      [r'\Require ZeroKey quaternion $\mathbf{q}$, flags ready and armed',
       r'\State $\theta_{abs}\gets$ absolute heading of $\mathbf{q}$; push into the 1 s ring buffer',
       r'\If{not (ready and armed)} clear the reference',
       r'\ElsIf{no reference} $\mathbf{q}_0\gets\mathbf{q}$, $\theta_0\gets$ circular mean, $\delta\gets0$, $\omega_m\gets0$',
       r'\ElsIf{a new stamp has arrived}',
       r'  \State $\delta^{+}\gets$ twist angle of $\mathbf{q}_0^{*}\otimes\mathbf{q}$',
       r'  \If{$|\mathrm{wrap}(\delta^{+}-\delta)|\le5^\circ$ or confirmed by 2 samples} $\delta\gets\delta^{+}$ \EndIf',
       r'  \State update $\omega_m$ by the first-order filter',
       r'\EndIf',
       r'\State $\psi\gets\mathrm{wrap}(\theta_0+\delta)$ if referenced, else the circular mean',
       r'\Ensure heading $\psi$, yaw rate $\omega_m$, body-axis speed $u$'],
      7.55, 1.35, 5.33, 2.9)
D.code(s, 'code_head', excerpt('heading_src.m', 'if have_ref && qv', 'tw = wrd(', 'end'), 7.55, 4.35, 5.33, 1.2,
       'Code excerpt: heading\_src (Simulink)', 5.33)
bullets(s, ['Xsens IMU 는 heading·위치에 사용하지 않음 (기록과 경고 전용)',
            '쿼터니언 상대 회전의 수직축 성분만 사용하여 벽면 기울기의 영향을 줄임'], 7.55, 5.75, 5.33, 11)

# ---------------------------------------------------------------- II-6 plane + centre
s = D.slide('평면 투영과 회전중심 변환', '측위 좌표를 관성 좌표계로 옮기고 태그 위치를 회전중심으로 변환함', ['Transform'],
            note='태그는 회전중심 앞 164 mm 에 있으므로 heading 으로 보정하지 않으면 제자리 선회 중 위치가 반지름 164 mm 의 원을 그림.')
y = eqs(s, [r'p_{t,1}=z_{zk},\quad p_{t,2}=x_{zk},\qquad \dot p_{t,1}=\dot z_{zk},\quad \dot p_{t,2}=\dot x_{zk}',
            r'\mathbf{p}=\hat{\mathbf{p}}_t-R(\psi)\,\mathbf{r}_t',
            r'p_1=\hat p_{t,1}-(r_{t,1}\cos\psi-r_{t,2}\sin\psi),\qquad p_2=\hat p_{t,2}-(r_{t,1}\sin\psi+r_{t,2}\cos\psi)'],
        0.45, 1.4, 7.4, 0.15, 1.45)
D.symtable(s, [['기호', '의미', '값'],
               [r'$\mathbf{r}_t=[r_{t,1},\,r_{t,2}]^{\top}$', '태그 장착 위치 (차체 좌표)', '[0.16425, −0.00129] m'],
               [r'$\mathbf{p}$', '회전중심 → 유도·웨이포인트 판정', '–'],
               [r'$\hat{\mathbf{p}}_t$', '태그 위치 → 펜 스테이지 보정', '–']],
            0.45, y + 0.1, 7.4, [2.2, 3.2, 2.0], 11, 0.42)
bullets(s, ['측위 월드 좌표의 위·왼쪽 성분을 관성 좌표계 첫째·둘째 성분으로 사용 (오른손 좌표계 유지)',
            '벽 수직 거리 성분은 측정 유효성 검사에만 사용'], 0.45, y + 2.0, 7.4, 12)
p, lim, A = figs.robot_body()
fig(s, p, lim, 8.3, 1.35, 4.4, A, {'xB': (r'x_B', 'l', 'c'), 'yB': (r'y_B', 'c', 'b'), 'pc': (r'O_B', 'l', 'c'),
                                   'rt': (r'\mathbf{r}_t', 'l', 'c'), 'tag': (r'\mathrm{ZK\ tag}', 'l', 'c'),
                                   'B': (r'2k_w', 'c', 'b'), 'W': (r'342\ \mathrm{mm}', 'c', 't'), 'L': (r'420\ \mathrm{mm}', 'l', 'c')}, 0.7)

# =============================================================== PART III
D.section('Part III', '유도와 제어', ['안전 감시', '웨이포인트 관리', '가상 기준점 추종', '제자리 선회', '요 각속도 PI · 속도 제어'],
          pic=os.path.join(FIGD, 'g_line.png'))

# ---------------------------------------------------------------- III-1 guards
s = D.slide('안전 감시: 준비 판정과 구동 중립 조건', '조건 하나라도 위반하면 좌우 PWM 을 중립으로 유지함', ['Safety supervisor'],
            note='준비 판정은 측위 추적 상태, 자세 메시지 신선도, 출발 전 heading 정지, 웨이포인트 교시가 1 s 동안 함께 만족될 때 래치됨.')
y = eqs(s, [r'\mathrm{ready}=\mathrm{latch}\left(\int\left[\,g=\mathrm{Track}\ \wedge\ a_o\le A_r\ \wedge\ b_{abs}\ \wedge\ b_{wp}\,\right]dt\ \ge T_R\right)',
            r'h=\neg\,\mathrm{ready}\vee(c_f\ne0)\vee(g\ne\mathrm{Track})\vee\neg\,\mathrm{armed}\vee b_{done}\vee\neg\,b_{wp}\vee(a_o>A_s)\vee b_{to}',
            r'b_{vel}=\neg\left(\|\mathbf{v}_z\|>V_{max}\ \vee\ \left(t_{z}>T_{z,st}\wedge|v_s|>v_{min}\right)\right)'],
        0.45, 1.35, 7.0, 0.15, 1.35)
D.symtable(s, [['기호', '의미', '값'],
               [r'$a_o$', '자세 메시지 경과 시간', '–'],
               [r'$A_r,\ A_s$', '준비 허용 / 정체 판정 경과 시간', '0.5 s / 3.0 s'],
               [r'$b_{abs},\ b_{wp}$', '출발 전 heading 정지, 웨이포인트 교시', '논리값'],
               [r'$T_R$', '준비 판정 지속 시간', '1.0 s'],
               [r'$c_f$', '측위 고장 코드', '0 = 정상'],
               [r'$b_{to}$', '선회 시간 초과 (누적 25 s)', '래치'],
               [r'$V_{max},\ T_{z,st},\ v_{min}$', '속도 측정 감시 문턱', '0.5 m/s, 0.5 s, 0.02 m/s']],
            0.45, y + 0.05, 7.0, [1.9, 3.4, 1.7], 10.5, 0.37)
D.alg(s, 'alg4', 4, 'Safety supervisor (every $T_s$)',
      [r'\Require gate state $g$, message age $a_o$, flags $b_{abs}, b_{wp}$, armed, mission done',
       r'\If{$g=$ Track $\wedge\ a_o\le A_r\wedge b_{abs}\wedge b_{wp}$} $t_{ok}\gets t_{ok}+T_s$',
       r'\Else\ $t_{ok}\gets0$ \EndIf',
       r'\If{$t_{ok}\ge T_R$} ready $\gets1$ \Comment{latched}\EndIf',
       r'\State $h\gets$ OR of the hold conditions in (20)',
       r'\If{$h$} $\mathrm{PWM}_L,\mathrm{PWM}_R\gets1500\ \mu\mathrm{s}$ \EndIf',
       r'\State $b_{vel}\gets$ velocity-measurement check',
       r'\If{$\neg b_{vel}$} speed loop uses the feedforward term only \EndIf',
       r'\Ensure ready, hold flag $h$, velocity flag $b_{vel}$'],
      7.65, 1.35, 5.23, 3.4)
bullets(s, ['IMU 는 준비 조건과 고장 판정에 들어가지 않음',
            '실시간 지연 감시는 기본 설정에서 경고 표시만 함'], 7.65, 4.95, 5.23, 11)

# ---------------------------------------------------------------- III-2 waypoint manager
s = D.slide('웨이포인트 관리와 시작점 접근', '구간 번호로 현재 구간의 시작·끝 웨이포인트를 정함', ['Waypoints'],
            note='첫 구간 시작점은 출발 시 회전중심 위치로 한 번 고정되므로 시작점 접근 상태는 거의 즉시 통과함.')
y = eqs(s, [r'(\mathbf{w}_1,\mathbf{w}_2)=\begin{cases}(\mathbf{p}_{0},\ \mathbf{W}_1) & i=1\\ (\mathbf{W}_{i-1},\ \mathbf{W}_i) & 2\le i\le n\end{cases},\qquad i=\min\left(n,\ \max(1,\ i[k-1])\right)',
            r'\mathbf{e}=\mathbf{w}_1-\mathbf{p},\quad \beta=\mathrm{wrap}\left(\mathrm{atan2}(e_2,\,e_1)-\psi\right),\qquad v_c=K_d\|\mathbf{e}\|,\quad \omega_c=K_t\,\beta',
            r'\mathrm{stop}:\quad v_c=\omega_c=0'],
        0.45, 1.4, 7.4, 0.18, 1.4)
D.symtable(s, [['기호', '의미', '값'],
               [r'$\mathbf{W}_i$', '교시 웨이포인트 (관성 좌표)', '(0.2, 1.0), (0.2, −1.5) m'],
               [r'$n$', '웨이포인트 수', '2'],
               [r'$\mathbf{p}_0$', '출발 시 회전중심 위치 (한 번 고정)', '–'],
               [r'$K_d,\ K_t$', '시작점 접근 거리·방향 이득', '1.0 /s, 0.5 /s'],
               [r'$\epsilon_w$', '도달 반경', '0.015 m'],
               [r'$v_c,\ \omega_c$', '명령 포화', '±0.15 m/s, ±45°/s']],
            0.45, y + 0.1, 7.4, [1.3, 3.6, 2.5], 11, 0.38)
bullets(s, [('h', '구성'),
            '구간 번호는 미션 상태기계가 직선 구간 종료마다 1 씩 증가',
            '웨이포인트 선택은 한 주기 전 구간 번호를 사용 (대수 루프 차단)',
            '각 상태의 명령은 병합 블록에서 하나만 선택',
            ('h', '정지'),
            '마지막 구간 종료 시 명령 0, 구동 중립, 2 s 뒤 실행 종료'], 8.1, 1.4, 4.78, 12)

# ---------------------------------------------------------------- III-3 line geometry
s = D.slide('직선 경로 추종: 기하와 오차 정의', '구간 위를 기준 속도로 이동하는 가상 기준점을 차체 좌표 오차로 추종함', ['Line tracking'],
            note='경로각은 구간 벡터의 관성 좌표 성분 d1(위), d2(왼쪽)로 정함. 기준점은 구간 진입 시각부터 기준 속도로 움직임. 그림의 crab 각은 보이도록 과장해 그림.')
p, lim, A = figs.line_geometry()
h = fig(s, p, lim, 0.4, 1.3, 7.3, A,
        {'w1': (r'\mathbf{w}_1', 'l', 'c'), 'w2': (r'\mathbf{w}_2', 'c', 'b'), 'd1': (r'd_1', 'r', 'c'), 'd2': (r'd_2', 'c', 't'),
         'psiP': (r'\psi_P', 'r', 'c'), 'pr': (r'\mathbf{p}_r', 'l', 'c'), 'vref': (r'v_{ref}\,\mathbf{t}', 'c', 'c'), 'n': (r'\mathbf{n}', 'r', 'c'),
         'pc': (r'\mathbf{p}', 'l', 'c'), 'xB': (r'x_B', 'l', 'c'), 'yB': (r'y_B', 'r', 'c'), 'ex': (r'e_x', 'c', 'c'), 'ey': (r'e_y', 'l', 'c'),
         'psi': (r'\psi', 'r', 'c'), 'psid': (r'\psi_P+\psi_{ff}', 'c', 'b'), 'xI': (r'x_I', 'l', 'c'), 'yI': (r'y_I', 'c', 't')}, 0.95)
cap(s, 0.4, 1.3 + h + 0.02, 7.3, '구간 벡터의 성분, 경로각, 가상 기준점, 차체 좌표 오차 (crab 각은 과장 표시)')
y = eqs(s, [r'\mathbf{d}=\mathbf{w}_2-\mathbf{w}_1=\begin{bmatrix}d_1\\ d_2\end{bmatrix},\quad L=\|\mathbf{d}\|,\quad \psi_P=\mathrm{atan2}(d_2,\,d_1)',
            r'\mathbf{t}=\begin{bmatrix}\cos\psi_P\\ \sin\psi_P\end{bmatrix},\quad \mathbf{n}=\begin{bmatrix}-\sin\psi_P\\ \cos\psi_P\end{bmatrix}',
            r's_r=\min\left(v_{ref}\max(0,\,t-t_0),\ L\right),\quad \mathbf{p}_r=\mathbf{w}_1+s_r\,\mathbf{t}',
            r'\begin{bmatrix}e_x\\ e_y\end{bmatrix}=R(\psi)^{\top}(\mathbf{p}_r-\mathbf{p}),\quad e_\psi=\mathrm{wrap}(\psi_P+\psi_{ff}-\psi)',
            r's_{rem}=(\mathbf{w}_2-\mathbf{p})^{\top}\mathbf{t},\quad e_{ct}=(\mathbf{p}-\mathbf{w}_1)^{\top}\mathbf{n}'],
        7.95, 1.35, 4.93, 0.13, 1.25)
bullets(s, ['구간 벡터 성분: 첫째 성분은 위, 둘째 성분은 왼쪽 방향',
            '경로각: 관성 좌표계 첫째 축에서 구간 방향까지의 반시계 방향 각',
            '목표 heading 에는 정상상태 횡미끄럼을 보상하는 crab 각 피드포워드를 더함'], 7.95, y + 0.05, 4.93, 11)

# ---------------------------------------------------------------- III-4 line law
s = D.slide('직선 경로 추종: 유도 법칙', '전진 오차는 속도 명령, 횡오차와 heading 오차는 요 각속도 명령에 반영함', ['Line tracking'],
            note='기준점이 구간 끝에 도달하면 기준 속도를 0 으로 두어 위치 정지형으로 접근함. 출력 포화 뒤 요 각속도 명령에 궤도 반폭을 곱해 조향 단위로 바꿈.')
y = eqs(s, [r'v_c=v_r\cos e_\psi+K_x\,\mathrm{sat}_{e_{max}}(e_x),\qquad v_r=\begin{cases}v_{ref} & s_r<L\\ 0 & s_r=L\end{cases}',
            r'\omega_c=K_y\,e_y+K_\psi\sin e_\psi',
            r'v_c\leftarrow\mathrm{sat}_{[0,\ 0.15]}(v_c),\qquad \omega_c\leftarrow\mathrm{sat}_{45^\circ/\mathrm{s}}(\omega_c)'],
        0.45, 1.35, 6.4, 0.15, 1.4)
D.symtable(s, [['기호', '의미', '값'],
               [r'$v_{ref}$', '기준 속도', '0.15 m/s'],
               [r'$\psi_{ff}$', 'crab 각 피드포워드', '2.5°'],
               [r'$K_x,\ K_y,\ K_\psi$', '전진·횡·heading 이득', '0.8 /s, 2 rad/(s·m), 3.0 /s'],
               [r'$e_{max}$', '전진 오차 포화', '0.05 m'],
               [r'$t_0$', '구간 진입 시각 (선회 종료)', '–']],
            0.45, y + 0.05, 6.4, [1.6, 2.6, 2.2], 10.5, 0.37)
D.alg(s, 'alg5', 5, 'Virtual reference point tracking (every $T_s$)',
      [r'\Require $\mathbf{w}_1,\mathbf{w}_2$, pose $(\mathbf{p},\psi)$, time $t$, segment start $t_0$',
       r'\State $\mathbf{d}\gets\mathbf{w}_2-\mathbf{w}_1$; $L\gets\|\mathbf{d}\|$; $\psi_P\gets\mathrm{atan2}(d_2,d_1)$',
       r'\State $s_r\gets\min(v_{ref}\max(0,t-t_0),L)$; $\mathbf{p}_r\gets\mathbf{w}_1+s_r\mathbf{t}$',
       r'\State $v_r\gets v_{ref}$ \textbf{if} $s_r<L$ \textbf{else} $0$',
       r'\State $[e_x,e_y]^{\top}\gets R(\psi)^{\top}(\mathbf{p}_r-\mathbf{p})$; $e_\psi\gets\mathrm{wrap}(\psi_P+\psi_{ff}-\psi)$',
       r'\State $v_c\gets v_r\cos e_\psi+K_x\,\mathrm{sat}_{e_{max}}(e_x)$',
       r'\State $\omega_c\gets K_ye_y+K_\psi\sin e_\psi$',
       r'\State saturate $v_c,\omega_c$; $s_{rem}\gets(\mathbf{w}_2-\mathbf{p})^{\top}\mathbf{t}$',
       r'\Ensure $(v_c,\omega_c)$; the segment ends when $s_{rem}<\epsilon_w$'],
      7.05, 1.35, 5.83, 3.2)
D.code(s, 'code_line', excerpt('Line_Tracking_ModeTBH.m', 'd_traj     = min(', 'omega_cmd = KY'), 7.05, 4.3, 5.83, 2.6,
       'MATLAB Function excerpt: Line\\_Tracking\\_Mode (Simulink)')

# ---------------------------------------------------------------- III-5 point turn target
s = D.slide('제자리 선회: 목표 heading 과 선회 방향', '다음 구간의 목표 heading 을 직선 추종과 같은 기준으로 정함', ['Point turn'],
            note='150° 를 넘는 선회는 항상 시계 방향으로 수행함. 이후 오차가 90° 안으로 들어올 때까지 같은 가지를 따라 연속 추적함.')
y = eqs(s, [r'\psi_d=\mathrm{atan2}(d_2,\,d_1)+\psi_{ff},\qquad e_\psi=\mathrm{wrap}(\psi_d-\psi)',
            r'e_\psi>\frac{5\pi}{6}\ \ \Rightarrow\ \ e_\psi\leftarrow e_\psi-2\pi\quad(\mathrm{clockwise\ until}\ |e_\psi|<\pi/2)',
            r'e_f=(\mathbf{w}_1-\mathbf{p})^{\top}\mathbf{f}(\psi),\qquad v_c=\mathrm{sat}_{V_h}\left(K_h\,\mathrm{dz}_{\delta_h}(e_f)\right)'],
        0.45, 1.35, 6.6, 0.15, 1.4)
D.symtable(s, [['기호', '의미', '값'],
               [r'$\psi_d$', '목표 heading (= 직선 추종 기준)', '–'],
               [r'$5\pi/6$', '시계 방향 강제 문턱', '150°'],
               [r'$K_h,\ V_h,\ \delta_h$', '모서리 위치 유지 이득·속도 한계·불감대', '0.5 /s, 0.03 m/s, 5 mm'],
               [r'$\mathrm{dz}_\delta(\cdot)$', '불감대 함수 (구간 안 0)', '–']],
            0.45, y + 0.1, 6.6, [1.6, 3.3, 1.7], 10.5, 0.4)
bullets(s, ['목표 heading 과 직선 추종의 heading 기준이 같으므로 선회 종료 직후 heading 계단이 없음',
            '선회 중 차체 전진축 방향의 모서리 위치 오차만 작은 속도로 보정',
            '선회 구동 자체는 다음 장의 상태기계가 담당'], 0.45, y + 2.3, 6.6, 11.5)
D.alg(s, 'alg6', 6, 'Point-turn target and direction',
      [r'\Require $\mathbf{w}_1,\mathbf{w}_2$, pose $(\mathbf{p},\psi)$',
       r'\State $\psi_d\gets\mathrm{atan2}(d_2,d_1)+\psi_{ff}$; $e\gets\mathrm{wrap}(\psi_d-\psi)$',
       r'\If{forced clockwise}',
       r'  \State follow $e$ unwrapped; release when $|e|<\pi/2$',
       r'\ElsIf{$e>5\pi/6$}',
       r'  \State $e\gets e-2\pi$; set forced clockwise',
       r'\EndIf',
       r'\State $e_f\gets(\mathbf{w}_1-\mathbf{p})^{\top}\mathbf{f}(\psi)$; $v_c\gets\mathrm{sat}_{V_h}(K_h\,\mathrm{dz}_{\delta_h}(e_f))$',
       r'\Ensure heading error $e_\psi=e$, hold speed $v_c$'],
      7.3, 1.35, 5.58, 2.9)
D.code(s, 'code_turn', excerpt('Turning_Straight_Mode.m', 'raw = th_err;', 'fz_e = raw - sgn(raw)', '    th_err = fz_e;\nend'),
       7.3, 4.2, 5.58, 2.7, 'MATLAB Function excerpt: Turning\\_Straight\\_Mode (Simulink)')

# ---------------------------------------------------------------- III-6 turn actuation state machine
s = D.slide('제자리 선회: 구동 상태기계', '정지마찰을 넘는 출발 펄스, 유지 구동, 예측 정지, 미세 펄스', ['Point turn'],
            note='궤도 로봇은 제자리 선회의 정지마찰이 커서 작은 명령으로는 움직이지 않음. 큰 출발 구동량으로 시작하고, 움직이면 낮은 수준으로 유지하며, 남은 각이 예측 정지각보다 작으면 끊음. 작은 오차는 펄스로 맞춤.')
bw, bh = 1.15, 0.5
oy = 0.3
P = {'ENTRY': (0.6, 2.35 + oy), 'KICK': (2.4, 1.55 + oy), 'RUN': (5.0, 1.55 + oy), 'PULSE': (2.4, 3.15 + oy), 'HOLD': (5.0, 3.15 + oy)}
for k_, (x, y_) in P.items():
    D.rect(s, x, y_, bw, bh, fill=SHADE if k_ == 'HOLD' else WHITE, line=INK, lw=1.0)
    D.text(s, x, y_, bw, bh, k_, 11.5, True, color=INK, font=TNR, align=PP_ALIGN.CENTER, anchor=MSO_ANCHOR.MIDDLE)
ex_, ey_ = P['ENTRY']
D.arrow(s, [(ex_ + 0.55, ey_), (ex_ + 0.55, 1.8 + oy), (2.4, 1.8 + oy)]); D.lbl(s, r'|e_\psi|>15^\circ', 1.75, 1.62 + oy, 0.85, 'c')
D.arrow(s, [(ex_ + 0.55, ey_ + bh), (ex_ + 0.55, 3.4 + oy), (2.4, 3.4 + oy)]); D.lbl(s, r'2^\circ<|e_\psi|\le15^\circ', 1.6, 3.6 + oy, 0.85, 'c')
D.arrow(s, [(3.55, 1.68 + oy), (5.0, 1.68 + oy)]); D.lbl(s, r's\,\omega_m>3^\circ/\mathrm{s}', 4.27, 1.5 + oy, 0.8)
D.arrow(s, [(5.0, 1.93 + oy), (3.55, 1.93 + oy)]); D.text(s, 3.6, 1.95 + oy, 1.4, 0.25, '정체 0.5 s', 9.5, color=GREY, align=PP_ALIGN.CENTER)
D.arrow(s, [(5.55, 2.05 + oy), (5.55, 3.15 + oy)]); D.text(s, 5.6, 2.45 + oy, 0.8, 0.25, '정지 예측', 9.5, color=GREY)
D.arrow(s, [(3.3, 2.05 + oy), (5.1, 3.15 + oy)]); D.text(s, 3.0, 2.6 + oy, 0.9, 0.25, '정지 예측', 9.5, color=GREY)
D.arrow(s, [(3.55, 3.3 + oy), (5.0, 3.3 + oy)]); D.text(s, 3.6, 3.03 + oy, 1.4, 0.25, '펄스 폭 경과', 9.5, color=GREY, align=PP_ALIGN.CENTER)
D.arrow(s, [(5.0, 3.52 + oy), (3.55, 3.52 + oy)]); D.text(s, 3.6, 3.55 + oy, 1.4, 0.25, '재시작 (소각)', 9.5, color=GREY, align=PP_ALIGN.CENTER)
D.arrow(s, [(6.15, 3.4 + oy), (6.5, 3.4 + oy), (6.5, 1.3 + oy), (2.95, 1.3 + oy), (2.95, 1.55 + oy)]); D.text(s, 4.9, 1.33, 1.6, 0.25, '재시작 (대각)', 9.5, color=GREY, align=PP_ALIGN.CENTER)
y = eqs(s, [r'\mathrm{cut}:\ \ s\,e_\psi<e_{l}+t_{l}\max(0,\,s\,\omega_m)\ \ \vee\ \ s\,\omega_m<-r_b',
            r'u_{K}=\min\left(u_{K,max},\ u_{K,0}+\dot u_K\,t_K\right),\quad u_{R}=u_{run},\quad u_{P}=\min\left(u_{P,max},\ u_{P,0}+j\,\Delta u_P\right)',
            r'W=s\,\frac{\max(0,\ u-c_s)}{k_u},\qquad k_u=2P_e,\qquad s=\mathrm{sgn}(e_\psi)\ \ (\mathrm{fixed\ at\ start})'],
        0.45, 4.45, 6.6, 0.12, 1.25)
D.symtable(s, [['기호', '의미', '값'],
               [r'$u_{K,0},\ \dot u_K,\ u_{K,max}$', '출발 구동량 초기·증가율·최대', '175 µs, 60 µs/s, 280 µs'],
               [r'$u_{run}$', '유지 구동량', '140 µs'],
               [r'$u_{P,0},\ \Delta u_P,\ u_{P,max}$', '펄스 구동량 초기·증가·최대', '205, 15, 250 µs'],
               [r'$e_l,\ t_l,\ r_b$', '예측 정지 기본각·예측 시간·역회전 문턱', '0.5°, 0.20 s, 2°/s'],
               [r'$c_s$', '방향별 불감대 보상 (반시계·시계)', '52.5, 57.5 µs'],
               [r'$P_e$', '유효 PWM 진폭', '340 µs']],
            7.3, 1.35, 5.58, [2.1, 2.3, 1.18], 10, 0.38)
D.alg(s, 'alg7', 7, 'Point-turn actuation state machine',
      [r'\Require heading error $e_\psi$, yaw rate $\omega_m$, hold flag $h$',
       r'\State Entry: $s\gets\mathrm{sgn}(e_\psi)$; Kick if $|e_\psi|>15^\circ$, Pulse if $|e_\psi|>2^\circ$, else Hold',
       r'\State Kick: ramp $u$; Run after two samples of $s\,\omega_m>3^\circ/$s; Hold on cut',
       r'\State Run: $u\gets u_{run}$; Kick if stalled for 0.5 s; Hold on cut',
       r'\State Pulse: $u\gets u_P$ for 0.12 s, then Hold',
       r'\State Hold: $u\gets0$; after 0.35 s restart if $|e_\psi|>2^\circ$ and $|\omega_m|<2^\circ/$s',
       r'\Ensure steering effort $W$ (replaces the yaw-rate PI output during the turn)'],
      7.3, 4.15, 5.58, 2.75)

# ---------------------------------------------------------------- III-7 yaw-rate PI
s = D.slide('요 각속도 PI 제어', '시작점 접근과 직선 추종에서 요 각속도 명령을 추종하는 조향 구동량', ['Yaw-rate loop'],
            note='이산 병렬형 PI, 출력 제한 0.5, 적분 clamping. 측정은 쿼터니언 비틀림 각 미분을 3 Hz 로 거른 값. 직선 추종 진입·이탈 순간 적분기를 0 으로 둠.')
y0 = 1.95; hh = 0.75; yc = y0 + hh / 2
D.lbl(s, r'\omega_c', 0.55, yc - 0.32, 1.0, 'l'); D.arrow(s, [(0.5, yc), (1.0, yc)])
D.block(s, 1.0, y0, 1.15, hh, None, r'\mathrm{sat}_{45^\circ/\mathrm{s}}', sc=0.9)
D.arrow(s, [(2.15, yc), (2.45, yc)]); D.block(s, 2.45, y0, 0.75, hh, None, r'k_w', sc=1.1)
D.arrow(s, [(3.2, yc), (3.62, yc)]); D.sumj(s, 3.75, yc, signs='+-')
D.arrow(s, [(3.88, yc), (4.45, yc)]); D.lbl(s, r'e_\omega', 4.15, yc - 0.3, 1.0)
D.block(s, 4.45, y0 - 0.05, 1.8, hh + 0.1, None, r'K_P+\frac{K_IT_s}{z-1}', fill=GOLD, sc=0.95)
D.arrow(s, [(6.25, yc), (6.6, yc)]); D.block(s, 6.6, y0, 1.0, hh, None, r'\mathrm{sat}_{0.5}', sc=1.0)
D.arrow(s, [(7.6, yc), (8.2, yc)]); D.lbl(s, r'W', 7.9, yc - 0.3, 1.1)
blk(s, 8.2, y0, 1.9, hh, '선회 중 대체', None, size=10.5)
D.arrow(s, [(10.1, yc), (10.5, yc)]); blk(s, 10.5, y0, 2.0, hh, '궤도 PWM 배분', None, size=10.5)
yl = y0 + hh + 0.7
D.block(s, 4.05, yl, 0.7, 0.6, None, r'k_w', sc=1.1)
D.block(s, 5.05, yl, 1.45, 0.6, None, r'\frac{1}{\tau_fs+1}', sc=0.9)
D.arrow(s, [(7.5, yl + 0.3), (6.5, yl + 0.3)]); D.lbl(s, r'\omega_m', 7.6, yl + 0.3, 1.0, 'l')
D.arrow(s, [(5.05, yl + 0.3), (4.75, yl + 0.3)]); D.arrow(s, [(4.05, yl + 0.3), (3.75, yl + 0.3), (3.75, yc + 0.13)])
D.lbl(s, r'\omega_f', 4.9, yl - 0.18, 0.85)
note(s, 8.2, y0 + hh + 0.12, 4.3, '제자리 선회 중에는 Alg. 7 의 구동량으로 대체', 10)
y = eqs(s, [r'e_\omega[k]=k_w\left(\mathrm{sat}_{45^\circ/\mathrm{s}}(\omega_c[k])-\omega_f[k]\right),\qquad \omega_f[k]=a\,\omega_f[k-1]+(1-a)\,\omega_m[k],\quad a=e^{-2\pi f_cT_s}',
            r'W[k]=\mathrm{sat}_{0.5}\left(K_Pe_\omega[k]+\xi_\omega[k]\right),\qquad \xi_\omega[k+1]=\xi_\omega[k]+K_IT_s\,e_\omega[k]\quad(\mathrm{clamping})'],
        0.45, 4.3, 7.8, 0.15, 1.35)
D.symtable(s, [['기호', '의미', '값'],
               [r'$K_P,\ K_I$', '비례·적분 이득', '6, 3 /s'],
               [r'$k_w$', '궤도 반폭 (각속도 → 궤도 속도차)', '0.1443 m'],
               [r'$f_c$', '측정 저역통과 차단 주파수', '3 Hz'],
               [r'$W=0.5$', 'PWM 차동 진폭 전부', '340 µs']],
            8.45, 4.3, 4.43, [1.2, 2.1, 1.13], 10.5, 0.4)
bullets(s, ['적분기 초기화: 직선 추종 진입·이탈 순간', '안티와인드업: 출력 포화 시 적분 정지 (clamping)'], 0.45, 5.75, 7.8, 11.5)

# ---------------------------------------------------------------- III-8 speed loop
s = D.slide('속도 제어: 명령 평활과 PI + 피드포워드', '가속 한계와 저역통과로 명령을 다듬은 뒤 피드포워드와 PI 로 전진 구동량 생성', ['Speed loop'],
            note='선회·정지 중에는 적분기를 비우고 피드포워드만 사용함. 속도 측정 감시가 실패하면 적분을 멈추고 피드포워드만 사용함.')
y0 = 1.95; hh = 0.65; yc = y0 + hh / 2
D.lbl(s, r'v_c', 0.55, yc - 0.3, 1.0, 'l'); D.arrow(s, [(0.5, yc), (1.0, yc)])
D.block(s, 1.0, y0, 1.5, hh, 'rate limit', None, size=11)
D.arrow(s, [(2.5, yc), (2.9, yc)]); D.block(s, 2.9, y0, 1.35, hh, None, r'\frac{1}{\tau_vs+1}', sc=0.85)
D.arrow(s, [(4.25, yc), (5.1, yc)]); D.lbl(s, r'v_s', 4.5, yc - 0.3, 1.0)
D.rect(s, 4.67, yc - 0.03, 0.06, 0.06, fill=INK, line=INK, shape=MSO_SHAPE.OVAL)
D.arrow(s, [(4.7, yc), (4.7, y0 - 0.35), (7.4, y0 - 0.35), (7.4, yc - 0.13)])
D.block(s, 5.7, y0 - 0.62, 0.9, 0.5, None, r'K_{FF}', sc=1.0)
D.sumj(s, 5.23, yc, signs='+-'); D.arrow(s, [(5.36, yc), (5.85, yc)])
D.block(s, 5.85, y0, 1.1, hh, None, r'K_{P,v}+\frac{K_{I,v}}{s}', sc=0.8)
D.arrow(s, [(6.95, yc), (7.27, yc)]); D.sumj(s, 7.4, yc, signs='++')
D.arrow(s, [(7.53, yc), (7.9, yc)]); D.block(s, 7.9, y0, 1.2, hh, None, r'\mathrm{sat}_{[-0.2,\,0.5]}', sc=0.85)
D.arrow(s, [(9.1, yc), (9.6, yc)]); D.lbl(s, r'V', 9.7, yc, 1.1, 'l')
D.arrow(s, [(6.2, yc + 0.95), (5.23, yc + 0.95), (5.23, yc + 0.13)]); D.lbl(s, r'u', 6.3, yc + 0.95, 1.1, 'l')
y = eqs(s, [r'v_r[k]=v_r[k-1]+\mathrm{sat}_{[-a_{dn}T_s,\ a_{up}T_s]}\left(v_c[k]-v_r[k-1]\right),\qquad v_s[k]=a_v\,v_s[k-1]+(1-a_v)\,v_r[k]',
            r'V=\begin{cases}\mathrm{sat}(K_{FF}v_s) & \mathrm{turn\ or\ stop},\ \mathrm{or}\ \neg b_{vel}\\ \mathrm{sat}\left(K_{FF}v_s+K_{P,v}(v_s-u)+\xi_v\right) & \mathrm{otherwise}\end{cases}',
            r'\xi_v\leftarrow\mathrm{sat}_{I_{max}}\left(\xi_v+K_{I,v}T_s(v_s-u)\right)'],
        0.45, 3.45, 7.6, 0.13, 1.3)
D.symtable(s, [['기호', '의미', '값'],
               [r'$a_{up},\ a_{dn}$', '가속·감속 한계 (선회·정지 시 0.5)', '0.15, 0.30 m/s²'],
               [r'$f_v$', '명령 저역통과 차단 주파수', '1.5 Hz'],
               [r'$K_{FF},\ K_{P,v},\ K_{I,v}$', '피드포워드·비례·적분 이득', '1.0, 0.3, 0.5 /s'],
               [r'$I_{max}$', '적분 한계', '0.2'],
               [r'$V=0.5$', 'PWM 진폭 전부', '340 µs']],
            8.3, 3.45, 4.58, [1.6, 2.0, 0.98], 10.5, 0.42)
D.alg(s, 'alg8', 8, 'Speed loop',
      [r'\Require command $v_c$, measured speed $u$, mode, flag $b_{vel}$',
       r'\State rate-limit and low-pass $v_c$ to $v_s$',
       r'\If{turn or stop} $\xi_v\gets0$; $V\gets\mathrm{sat}(K_{FF}v_s)$',
       r'\ElsIf{$\neg b_{vel}$} $V\gets\mathrm{sat}(K_{FF}v_s)$ \Comment{integrator held}',
       r'\Else\ $V\gets\mathrm{sat}(K_{FF}v_s+K_{P,v}(v_s-u)+\xi_v)$; update $\xi_v$',
       r'\EndIf',
       r'\Ensure throttle effort $V$'],
      0.45, 4.9, 7.6, 2.0)

# =============================================================== PART IV
D.section('Part IV', '구동과\n보조 장치', ['궤도 PWM 배분', 'XY 스테이지 펜 보정', '주요 파라미터', '참고문헌'],
          pic=os.path.join(FIGD, 'g_robot_body.png'))

# ---------------------------------------------------------------- IV-1 PWM
s = D.slide('궤도 PWM 배분: 조향 우선 배분과 불감대 보상', '조향이 PWM 진폭을 먼저 차지하고 전진은 남는 몫을 사용함', ['Allocation'],
            note='조향 구동량이 양수이면 오른쪽 궤도가 빨라 반시계 방향으로 회전함. 불감대 보상은 방향별 값이며 부호 전환 부근은 20 µs 구간에서 선형으로 이어 붙임. 오른쪽 모터는 장착 방향이 반대라 1500 에서 뺌.')
y = eqs(s, [r'P_e=P-\max(DB),\qquad \bar v=\mathrm{sat}_1\left(\frac{V}{0.5}\right),\qquad \bar w=\mathrm{sat}_1\left(\frac{W}{0.5}\right)',
            r'S=\mathrm{sat}_{P_e}\left(\bar w\,P_e\right),\qquad T=\mathrm{sat}_{P_e-|S|}\left(\bar v\,P_e\right),\qquad L=T-S,\quad R=T+S',
            r'L^{\prime}=L+DB_L(\mathrm{sgn}\,L)\,\mathrm{sat}_1\left(\frac{L}{\varepsilon}\right),\qquad R^{\prime}=R+DB_R(\mathrm{sgn}\,R)\,\mathrm{sat}_1\left(\frac{R}{\varepsilon}\right)',
            r'\mathrm{PWM}_L=\mathrm{sat}_{[1100,\,1900]}\left(1500+L^{\prime}\right),\qquad \mathrm{PWM}_R=\mathrm{sat}_{[1100,\,1900]}\left(1500-R^{\prime}\right)'],
        0.45, 1.35, 7.4, 0.15, 1.35)
D.symtable(s, [['기호', '의미', '값'],
               [r'$P$', '중립 주변 PWM 진폭', '400 µs'],
               [r'$DB$', '불감대 [좌 전진, 좌 후진, 우 전진, 우 후진]', '[60, 45, 60, 55] µs'],
               [r'$P_e$', '불감대 보상 뒤 유효 진폭', '340 µs'],
               [r'$\varepsilon$', '보상 부호 전환 구간', '20 µs']],
            0.45, y + 0.1, 7.4, [1.2, 4.2, 2.0], 10.5, 0.4)
D.alg(s, 'alg9', 9, 'Track allocation with dead-band compensation',
      [r'\Require throttle $V$, steering $W$, hold flag $h$',
       r'\State $\bar v\gets\mathrm{sat}_1(V/0.5)$, $\bar w\gets\mathrm{sat}_1(W/0.5)$',
       r'\State $S\gets\mathrm{sat}_{P_e}(\bar wP_e)$ \Comment{steering first}',
       r'\State $T\gets\mathrm{sat}_{P_e-|S|}(\bar vP_e)$ \Comment{throttle takes the rest}',
       r'\State $L\gets T-S$, $R\gets T+S$; add the direction-dependent dead band',
       r'\State $\mathrm{PWM}_L\gets1500+L^{\prime}$, $\mathrm{PWM}_R\gets1500-R^{\prime}$, clip to $[1100,1900]$',
       r'\If{$h$} $\mathrm{PWM}_L,\mathrm{PWM}_R\gets1500$ \EndIf',
       r'\Ensure motor commands, published at 20 Hz'],
      8.05, 1.35, 4.83, 3.4)
bullets(s, ['조향 구동량 양수 → 오른쪽 궤도가 빠름 → 반시계 방향 선회 (heading 증가)',
            '오른쪽 모터는 장착 방향이 반대이므로 중립값에서 뺌'], 8.05, 3.45, 4.83, 11)

# ---------------------------------------------------------------- IV-2 pen stage
s = D.slide('XY 스테이지 펜 보정', '펜 명목점의 경로 위 수선의 발을 차체 좌표 스테이지 변위로 지령함', ['Pen stage'],
            note='로봇 제어와 독립임. 두 번째 구간 이후 직선 추종 중에만 보정하고 그 외에는 스테이지 중앙을 유지함. 펜 장착 위치는 실측 검증이 남아 있음.')
y = eqs(s, [r'\boldsymbol{\delta}=\mathbf{r}_s-\mathbf{r}_t,\qquad \mathbf{c}_0=\hat{\mathbf{p}}_t+R(\psi)\,\boldsymbol{\delta},\qquad \mathbf{p}^{*}=\mathbf{w}_1+\left(\mathbf{t}^{\top}(\mathbf{c}_0-\mathbf{w}_1)\right)\mathbf{t}',
            r'\mathbf{s}^{*}=\begin{cases}\mathbf{s}_0+10^{3}\left(R(\psi)^{\top}(\mathbf{p}^{*}-\hat{\mathbf{p}}_t)-\boldsymbol{\delta}\right) & \mathrm{line\ tracking},\ i\ge2\\ \mathbf{s}_0 & \mathrm{otherwise}\end{cases}',
            r'\mathbf{s}_{cmd}[k]=\mathbf{s}_{cmd}[k-1]+\mathrm{sat}_{\rho T_s}\left(\mathrm{sat}_{[0,\,50]}(\mathbf{s}^{*})-\mathbf{s}_{cmd}[k-1]\right)'],
        0.45, 1.35, 7.6, 0.15, 1.35)
D.symtable(s, [['기호', '의미', '값'],
               [r'$\mathbf{r}_s$', '스테이지 중앙일 때 펜 끝 (차체 좌표)', '[24.67, 2.04] mm'],
               [r'$\mathbf{s}_0$', '스테이지 중앙', '[25.4, 25.4] mm'],
               [r'$\rho$', '스테이지 명령 속도 제한', '30 mm/s'],
               [r'$\mathbf{s}^{*},\ \mathbf{s}_{cmd}$', '스테이지 목표·명령 [전진, 왼쪽]', 'mm, 20 Hz 발행']],
            0.45, y + 0.1, 7.6, [1.6, 4.0, 2.0], 10.5, 0.4)
D.alg(s, 'alg10', 10, 'Pen-stage compensation',
      [r'\Require tag estimate $\hat{\mathbf{p}}_t$, heading $\psi$, segment $(\mathbf{w}_1,\mathbf{w}_2)$, mode, index $i$',
       r'\If{line tracking and $i\ge2$}',
       r'  \State $\mathbf{c}_0\gets\hat{\mathbf{p}}_t+R(\psi)\boldsymbol{\delta}$ \Comment{nominal pen point}',
       r'  \State $\mathbf{p}^{*}\gets$ foot of $\mathbf{c}_0$ on the segment',
       r'  \State $\mathbf{s}^{*}\gets\mathbf{s}_0+10^3(R(\psi)^{\top}(\mathbf{p}^{*}-\hat{\mathbf{p}}_t)-\boldsymbol{\delta})$',
       r'\Else\ $\mathbf{s}^{*}\gets\mathbf{s}_0$',
       r'\EndIf',
       r'\State clip to $[0,50]$ mm and rate-limit to $\rho$',
       r'\Ensure stage command $\mathbf{s}_{cmd}$'],
      8.25, 1.35, 4.63, 3.4)
bullets(s, ['입력 위치는 회전중심이 아닌 태그 위치 추정값', '시작점에서 첫 웨이포인트까지는 펜을 쓰지 않으므로 보정하지 않음'], 8.25, 3.45, 4.63, 11)

# ---------------------------------------------------------------- IV-3 parameters
s = D.slide('주요 파라미터', '최종 제어기의 기본값', ['Parameters'])
D.symtable(s, [['블록', '기호', '값'],
               ['측정 유효성 검사', r'$g_p,\ g_v,\ \Delta t_{min}$', '0.03 m, 0.5 m/s, 0.04 s'],
               ['위치 추정기', r'$\tau,\ \alpha,\ g,\ d_r$', '4 s, 0.0125, 0.15 m, 0.5 m'],
               ['위치 추정기', r'$T_v,\ T_{fb},\ k_r,\ v_h$', '0.3 s, 2.0 s, 8, 0.01 m/s'],
               ['heading 추정', r'$N_a,\ \tau_r$', '1.0 s, 0.05 s'],
               ['회전중심 변환', r'$\mathbf{r}_t$', '[164.25, −1.29] mm'],
               ['안전 감시', r'$T_R,\ A_r,\ A_s$', '1.0 s, 0.5 s, 3.0 s'],
               ['웨이포인트', r'$\epsilon_w,\ K_d,\ K_t$', '15 mm, 1.0 /s, 0.5 /s'],
               ['직선 추종', r'$v_{ref},\ e_{max}$', '0.15 m/s, 0.05 m']],
            0.45, 1.4, 6.1, [1.8, 2.4, 1.9], 10.5, 0.5)
D.symtable(s, [['블록', '기호', '값'],
               ['직선 추종', r'$K_x,\ K_y,\ K_\psi,\ \psi_{ff}$', '0.8, 2, 3.0, 2.5°'],
               ['요 각속도 PI', r'$K_P,\ K_I,\ f_c,\ k_w$', '6, 3 /s, 3 Hz, 0.1443 m'],
               ['제자리 선회', r'$u_{K,0},\ u_{run},\ u_{P,0}$', '175, 140, 205 µs'],
               ['제자리 선회', r'$e_l,\ t_l$', '0.5°, 0.20 s'],
               ['속도 제어', r'$K_{FF},\ K_{P,v},\ K_{I,v}$', '1.0, 0.3, 0.5 /s'],
               ['속도 제어', r'$a_{up},\ a_{dn},\ f_v$', '0.15, 0.30 m/s², 1.5 Hz'],
               ['PWM 배분', r'$P,\ P_e,\ \varepsilon$', '400, 340, 20 µs'],
               ['펜 스테이지', r'$\mathbf{s}_0,\ \rho$', '25.4 mm, 30 mm/s']],
            6.78, 1.4, 6.1, [1.8, 2.4, 1.9], 10.5, 0.5)
bullets(s, ['제어 주기 0.01 s, 측정 주기 0.05 s, 명령 발행 0.05 s'], 0.45, 6.15, 12.43, 11.5)

# ---------------------------------------------------------------- IV-4 references
s = D.slide('참고문헌', '궤도차량 동역학·추종 제어와 측위 관련 문헌')
refs = ['W. Zou, J. Angeles, K. Hassani, "Dynamic modeling and trajectory tracking control of unmanned tracked vehicles," Robotics and Autonomous Systems, vol. 110, pp. 102–111, 2018. doi:10.1016/j.robot.2018.09.008',
        'M. Sabiha, M. A. Kamel, E. Said, W. M. Hussein, "ROS-based trajectory tracking control for autonomous tracked vehicle using optimized backstepping and sliding mode control," Robotics and Autonomous Systems, vol. 152, 104058, 2022. doi:10.1016/j.robot.2022.104058',
        'Y. Kanayama, Y. Kimura, F. Miyazaki, T. Noguchi, "A stable tracking control method for an autonomous mobile robot," Proc. IEEE ICRA, pp. 384–389, 1990. doi:10.1109/ROBOT.1990.126006',
        'R. Mahony, T. Hamel, J.-M. Pflimlin, "Nonlinear complementary filters on the special orthogonal group," IEEE Trans. Automatic Control, vol. 53, no. 5, pp. 1203–1218, 2008. doi:10.1109/TAC.2008.923738',
        '제어기 원본 Simulink 모델: https://github.com/ThaiHoaBKDN/mc-robot-ins2v9-simulink']
D.text(s, 0.45, 1.4, 12.43, 4.8, ['[%d] %s' % (i + 1, tr(r)) for i, r in enumerate(refs)], 13, font=TNR)
bullets(s, ['[3] 의 차체 좌표 오차 기반 추종 법칙이 가상 기준점 추종의 기본형이며, 본 제어기는 전진 오차 포화와 crab 각 피드포워드를 더한 형태',
            '[4] 의 상보 필터 구조(고역 경로 적분 + 저역 경로 보정)를 위치 추정에 적용'], 0.45, 5.4, 12.43, 12)

# ------------------------------------------------------------------ finish
out = os.path.join(HERE, sys.argv[1] if len(sys.argv) > 1 else 'v10_Algorithm_latex.pptx')
n = D.finish(out)
print('slides', n)
print('issues', D.issues)
with open(os.path.join(HERE, 'all_equations.tex'), 'w', encoding='utf-8') as f:
    f.write('% All equations of the algorithm deck, in slide order.\n')
    for e in ALL_EQ:
        f.write('\\[ ' + e + ' \\]\n\n')
print('equations', len(ALL_EQ))
