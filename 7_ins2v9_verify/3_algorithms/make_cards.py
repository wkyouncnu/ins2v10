# -*- coding: utf-8 -*-
"""Equation cards for the Simulink boxes of INS2v10 (one PNG per box).

Each card: title, the core equations (LaTeX, pdflatex), and the per-step logic as
pseudocode. The builders put the card at the top-left of the box (image annotation),
so the algorithm is the first thing seen when the box is opened.
Source of every equation: ALGORITHMS_draft.md (checked against the model code).

Simulink 상자마다 수식 카드 PNG 하나: 제목, 핵심 수식(LaTeX), 의사코드.
빌더가 상자 왼쪽 위에 그림 주석으로 넣는다. 수식 출처는 ALGORITHMS_draft.md.

    py make_cards.py            -> cards/<box>.png
"""
import os, subprocess, tempfile, shutil
import fitz  # PyMuPDF

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'cards')
PDFLATEX = r'C:\Users\admin\AppData\Roaming\TinyTeX\bin\windows\pdflatex.exe'
ZOOM = 1.9            # px per pt in the PNG / PNG 해상도

CARDS = {
'ZK_Input_PF': dict(
 title='ZK\\_Input\\_PF --- position and heading estimate',
 eqs=[r'\text{gate: } \lVert\mathbf p-(\mathbf p_{lv}+\mathbf v_{lv}\Delta t)\rVert>g_p,\quad \frac{\lVert\mathbf p-\mathbf p_{lv}\rVert}{\Delta t}>g_v,\quad y_{zk}\notin[y_{min},y_{max}]',
      r'\hat{\mathbf p}\leftarrow\hat{\mathbf p}+T_s\,\mathbf v_w,\qquad \hat{\mathbf p}\leftarrow\hat{\mathbf p}+\tfrac{T_{zk}}{\tau}\,(\mathbf p_{raw}-\hat{\mathbf p})\ \ \text{if }\lVert\cdot\rVert<g',
      r'\mathbf q_r=\mathbf q_0^{*}\otimes\mathbf q,\quad \psi=\mathrm{wrap}\big(\theta_0+2\,\mathrm{atan2}(q_{r,z},q_{r,w})\big),\quad \omega_m=\mathrm{LPF}_{\tau_r}\!\big(\Delta\psi/\Delta t\big)',
      r'\mathbf p_c=\hat{\mathbf p}-R(\psi)\,\mathbf r_{tag},\qquad u=\dot p_1\cos\psi+\dot p_2\sin\psi'],
 code=['new ZK stamp -> gate (NO_DATA/ACQUIRE/TRACK/STALE/FAULT), keep last accepted p, v',
       'PF: predict with ZK velocity (off when |v_cmd_sc| < 0.01), correct by 1/80 per sample',
       'ARM: q0, theta0 = mean abs heading of last 1 s; then psi = theta0 + twist about body z',
       'twist jump > 5 deg needs 2 confirming samples; rate = LPF 0.05 s of d(psi)/dt',
       'p_ctl = tag position - R(psi) r_tag   (tag -> rotation centre)'],
 note=r'$g_p$ 0.03 m, $g_v$ 0.5 m/s, $\tau$ 4 s, $g$ 0.15 m, $\mathbf r_{tag}=[0.164;\,-0.001]$ m'),
'Guards': dict(
 title='Guards --- ready latch and PWM hold',
 eqs=[r'\mathrm{ready}=\mathrm{latch}\Big(\textstyle\int\big[g_s{=}2\wedge a_o\le A_r\wedge \mathrm{abs\_ok}\wedge\mathrm{taught}\big]\,dt\ \ge T_R\Big)',
      r'\mathrm{pwm\_hold}=\lnot\mathrm{ready}\vee f_c\neq0\vee g_s\neq2\vee\lnot\mathrm{armed}\vee\mathrm{done}\vee\mathrm{ori\_stale}\vee\mathrm{pace\_stop}\vee\mathrm{turn\_timeout}',
      r'\mathrm{vel\_ok}=\lnot\big(\lVert\mathbf v_{zk}\rVert>V_{max}\ \vee\ (t_{same}>T_{st}\wedge|v_s|>v_{min})\big)'],
 code=['t_ok += Ts while (ZK TRACK && attitude fresh && abs_ok && WP taught), else 0',
       't_ok >= 1 s -> ready = 1 (latched)',
       'pwm_hold = 1 -> PWM 1500/1500 (PWM_Out)',
       'vel_ok = 0 -> speed loop uses feed-forward only'],
 note=r'$T_R$ 1 s, $A_r$ 0.5 s, $V_{max}$ 0.5 m/s, $T_{st}$ 0.5 s, turn timeout 25 s'),
'Mission_Chart': dict(
 title='Mission\\_Chart --- modes and waypoints',
 eqs=[r'(\mathbf w_1,\mathbf w_2)=\begin{cases}(\mathbf p_{start},\ \mathbf W_1) & i=1\\(\mathbf W_{i-1},\ \mathbf W_i) & 2\le i\le n\end{cases}',
      r'\text{Goto: }\ v=K_d\,\lVert\mathbf w_1-\mathbf p_c\rVert,\quad \omega=K_\psi\,\mathrm{wrap}\big(\mathrm{atan2}(\mathbf w_1-\mathbf p_c)-\psi\big)'],
 code=['Wait_Ready --(ready && armed)--> Goto --(dist < 0.015 m)--> Turning',
       'Turning --(after 1 s && |th_err| < 2 deg && exit_ok for 0.3 s)--> Line',
       'Line --(s_rem < 0.015 m) / wp_idx++--> Turning if wp_idx <= n, else Stop',
       'Stop: v = w = 0, mission_done -> pwm_hold, simulation stops after 2 s',
       'cmd_merge: [v; k_w*omega] of the active mode box'],
 note=r'$K_d$ 1 /s, $K_\psi$ 0.5 /s, WP table \texttt{wp\_pad}'),
'Line_Tracking': dict(
 title='Line\\_Tracking --- time-based rabbit on WP1$\\to$WP2',
 eqs=[r'\mathbf t=\frac{\mathbf w_2-\mathbf w_1}{L},\quad d_r=\min\big(V_r\max(0,t-t_{L0}),\,L\big),\quad \mathbf p_r=\mathbf w_1+d_r\,\mathbf t,\quad \theta_r=\psi_{line}+\psi_{ff}',
      r'\begin{bmatrix}e_x\\e_y\end{bmatrix}=R(\psi)^{\mathsf T}(\mathbf p_r-\mathbf p_c),\qquad e_\theta=\mathrm{wrap}(\theta_r-\psi)',
      r'v_{cmd}=v_r\cos e_\theta+K_x\,\mathrm{sat}_{0.05}(e_x),\qquad \omega_{cmd}=K_y\,e_y+K_\theta\sin e_\theta',
      r's_{rem}=(\mathbf w_2-\mathbf p_c)^{\mathsf T}\mathbf t\quad(\text{leg ends at } s_{rem}<0.015\ \mathrm{m})'],
 code=['rabbit restarts at WP1 when Line starts; moves at V_r, stops at WP2 (v_r = 0)',
       'errors in the body frame; v_cmd -> [0, 0.15] m/s, omega -> +-45 deg/s, x k_w'],
 note=r'$V_r$ 0.15 m/s, $K_x$ 0.8, $K_y$ 2, $K_\theta$ 3.0, $\psi_{ff}$ = CRAB\_FF 2.5$^\circ$'),
'Turn_Control': dict(
 title='Turn\\_Control --- yaw-rate PI (I1) and in-place turn (I2)',
 eqs=[r'\text{I2: }\ \psi_{line}=\mathrm{atan2}(d_2,d_1)+\psi_{ff},\qquad e_\psi=\mathrm{wrap}(\psi_{line}-\psi)\ \ (|e_\psi|>150^\circ\Rightarrow\text{clockwise})',
      r'\text{I1: }\ e_\omega=k_w\big(\mathrm{sat}(\omega_{cmd})-\omega_f\big),\qquad W=\mathrm{sat}_{0.5}\big(K_P e_\omega+K_I T_s\textstyle\sum e_\omega\big)',
      r'\text{turn: }\ W=s\,\frac{\max(0,\,u-c_s)}{2P_e},\qquad \text{CUT: } s\,e<0.5^\circ+0.2\,\max(0,s\,r)'],
 code=['outside Turning: W = PID3 (P 6, I 3, clamping, reset on Line edges)',
       'Turning: ENTRY -> KICK (175->280 us) if |e| > 15 deg, PULSE (205 us, 0.12 s) if > 2 deg',
       'KICK -> RUN (140 us) once turning; CUT -> HOLD (u = 0)',
       'HOLD 0.35 s: |e| > 2 deg && |r| < 2 deg/s -> PULSE again (+15 us if it did not move)',
       'exit_ok = |r| < 2 deg/s; turn_timeout after 25 s of turning'],
 note=r'$K_P$ 6, $K_I$ 3 /s (v9: 3, 0.5); $\psi_{ff}$ 2.5$^\circ$; $k_w$ 0.1443'),
'Speed_Loop': dict(
 title='Speed\\_Loop --- smoothed command and PI + feed-forward',
 eqs=[r'v_r\leftarrow v_r+\mathrm{sat}_{[-a_{dn}T_s,\,a_{up}T_s]}(v_{cmd}-v_r),\qquad v_s\leftarrow a\,v_s+(1-a)\,v_r',
      r'V=\mathrm{sat}_{[-0.2,\,0.5]}\big(K_{FF}v_s+K_p(v_s-u)+x_i\big),\qquad x_i\leftarrow\mathrm{sat}_{0.2}\big(x_i+K_iT_s(v_s-u)\big)',
      r'\omega_f\leftarrow a\,\omega_f+(1-a)\,\omega_m,\qquad W_{act}=k_w\,\omega_f'],
 code=['Turning or Stop: x_i = 0, V = K_FF v_s (corner hold) ; vel_ok = 0: V = K_FF v_s',
       'integrator held while pwm_hold or pushing into the limit'],
 note=r'$a_{up}/a_{dn}$ 0.15/0.30 m/s$^2$ (turn/stop 0.5), LPF 1.5 Hz; $K_{FF}$ 1, $K_p$ 0.3, $K_i$ 0.5; $\omega$ LPF 3 Hz'),
'PWM_Out': dict(
 title='PWM\\_Out --- turn-first allocation and deadband',
 eqs=[r'S=\mathrm{sat}_{P_e}\!\big(\tfrac{W}{0.5}P_e\big),\quad T=\mathrm{sat}_{P_e-|S|}\!\big(\tfrac{V}{0.5}P_e\big),\quad L=T-S,\quad R=T+S',
      r'L^{\prime}=L+DB_L\,\mathrm{sat}_1(L/\varepsilon),\quad R^{\prime}=R+DB_R\,\mathrm{sat}_1(R/\varepsilon)',
      r'\mathrm{PWM}_L=1500+L^{\prime},\qquad \mathrm{PWM}_R=1500-R^{\prime}\quad\in[1100,\,1900]\ \mu\mathrm{s}'],
 code=['pwm_hold -> 1500/1500 ; published at 20 Hz on /motor_pwm (x = left, y = right)'],
 note=r'$P_e=400-60=340\ \mu$s; $DB$ L 60/45, R 60/55 $\mu$s; $\varepsilon$ 20 $\mu$s'),
'XY_PenCtrl': dict(
 title='XY\\_PenCtrl --- pen kept on the line (stage target)',
 eqs=[r'\mathbf c_0=\mathbf p_{tag}+R(\psi)(\mathbf r_{pen0}-\mathbf r_{tag}),\qquad \mathbf p^{*}=\mathbf w_1+\big(\hat{\mathbf u}^{\mathsf T}(\mathbf c_0-\mathbf w_1)\big)\hat{\mathbf u}',
      r'\mathbf s^{*}=\mathbf c_s+1000\big(R(\psi)^{\mathsf T}(\mathbf p^{*}-\mathbf p_{tag})-(\mathbf r_{pen0}-\mathbf r_{tag})\big)\ \ [\mathrm{mm}]'],
 code=['only on Line legs from wp_idx >= i_xy; otherwise s* = stage centre',
       'clamp to [0, 50] mm, rate limit 30 mm/s; no effect on the robot control'],
 note=r'$\hat{\mathbf u}$ = unit vector WP1$\to$WP2'),
'ROS_IO': dict(
 title='ROS\\_IO --- sensor unpacking and output messages',
 eqs=[],
 code=['sensors[32] -> named signals (acc, gyro, ZK quaternion, Xsens quaternion, ZK x y z and rates, stamps)',
       'pwm   = PWM_Out (20 Hz) -> /motor_pwm      stage = XY_PenCtrl (20 Hz) -> /stage/target_pos',
       'no computation (wiring and type conversion only)'],
 note=''),
'Controller': dict(
 title='INS2v10 controller --- signal chain',
 eqs=[r'\mathbf p_{raw}\xrightarrow{\ \text{gate, PF}\ }\hat{\mathbf p},\ \ \psi\ \to\ \mathbf p_c=\hat{\mathbf p}-R(\psi)\mathbf r_{tag}\ \to\ (e_x,e_y,e_\theta)\ \to\ (v_{cmd},\omega_{cmd})',
      r'\omega_{cmd}\xrightarrow{\ \text{PID3 (I1)}\ }W,\qquad v_{cmd}\xrightarrow{\ \text{PI+FF}\ }V,\qquad (V,W)\to(\mathrm{PWM}_L,\mathrm{PWM}_R)'],
 code=['every box reads SYS_BUS (all box outputs) and writes its own bus',
       'v10 = v9 + I1 (PID3 P 6, I 3) + I2 (turn target + CRAB_FF 2.5 deg)'],
 note=''),
}


def render(name, c):
    eqs = '\n'.join(r'\[\displaystyle %s\]' % e for e in c['eqs'])
    code = '\n'.join(c['code'])
    note = (r'\par\smallskip{\small %s}' % c['note']) if c['note'] else ''
    body = r'''\documentclass[border=6pt]{standalone}
\usepackage{amsmath,amssymb,xcolor}
\usepackage[T1]{fontenc}
\begin{document}
\newsavebox{\cardbox}
\begin{lrbox}{\cardbox}\begin{minipage}{17cm}
{\large\bfseries\color[HTML]{0B2545} %s}\par\vspace{-2pt}
\color{black}
%s
\vspace{2pt}\hrule\vspace{4pt}
\small\begin{verbatim}
%s
\end{verbatim}%s
\end{minipage}\end{lrbox}
\fcolorbox{black!35}{white}{\usebox{\cardbox}}
\end{document}
''' % (c['title'], eqs, code, note)
    d = tempfile.mkdtemp()
    with open(os.path.join(d, 'c.tex'), 'w', encoding='utf-8') as f:
        f.write(body)
    r = subprocess.run([PDFLATEX, '-interaction=nonstopmode', '-halt-on-error', 'c.tex'], cwd=d,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=180)
    pdf = os.path.join(d, 'c.pdf')
    if not os.path.exists(pdf):
        log = r.stdout.decode('utf-8', 'ignore'); i = log.find('\n!')
        raise RuntimeError('%s: %s' % (name, log[i:i + 600]))
    doc = fitz.open(pdf)
    doc[0].get_pixmap(matrix=fitz.Matrix(ZOOM, ZOOM), alpha=False).save(os.path.join(OUT, name + '.png'))
    doc.close()
    shutil.rmtree(d, ignore_errors=True)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for k, v in CARDS.items():
        render(k, v)
        print('card', k)
