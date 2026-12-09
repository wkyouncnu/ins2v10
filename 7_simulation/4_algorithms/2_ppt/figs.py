# -*- coding: utf-8 -*-
"""Geometry figures for the deck, drawn to scale with matplotlib and WITHOUT text.
Every function returns (png, lim, anchors): lim = (x0, x1, y0, y1) of the scene (the PNG covers exactly lim),
anchors = {name: (x, y)} in scene units for the labels that build_deck.py places as LaTeX (MathType) pictures.
Scene axes: image right = -y_I (= -p2), image up = x_I (= p1); the wall is seen from outside, z_I toward the viewer."""
import os, math
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch, Arc, Rectangle, Polygon, Circle
from matplotlib.transforms import Affine2D

HERE = os.path.dirname(os.path.abspath(__file__))
FIG = os.path.join(HERE, 'fig')
INK = '#1a1a1a'; NAVY = '#1f3a5f'; GREY = '#8a8a8a'; RED = '#b23a1e'
TAG = (0.16425, -0.00129)            # ZeroKey tag in {B}: forward, left [m]
PEN = (0.02467, 0.00204)             # pen at stage centre in {B} [m]
KW = 0.1443                          # half track width [m]


def _canvas(lim, scale=7.0):
    x0, x1, y0, y1 = lim
    f = plt.figure(figsize=((x1 - x0) * scale, (y1 - y0) * scale), dpi=300)
    ax = f.add_axes([0, 0, 1, 1]); ax.set_xlim(x0, x1); ax.set_ylim(y0, y1); ax.set_aspect('equal'); ax.axis('off')
    return f, ax


def _arrow(ax, a, b, color=INK, lw=1.0, ls='-', ms=9, both=False):
    ax.add_patch(FancyArrowPatch(a, b, arrowstyle=('<|-|>' if both else '-|>'), mutation_scale=ms, color=color, lw=lw,
                                 linestyle=ls, shrinkA=0, shrinkB=0, zorder=4))


def _save(f, name):
    p = os.path.join(FIG, name); f.savefig(p, dpi=300); plt.close(f); return p


def _body2img(c, psi_img_deg, fwd, left):
    """Body point (forward, left) of a robot at centre c whose x_B points at image angle psi_img_deg."""
    a = math.radians(psi_img_deg)
    xb = np.array([math.cos(a), math.sin(a)]); yb = np.array([-math.sin(a), math.cos(a)])
    return np.array(c) + fwd * xb + left * yb


def robot_body():
    """Top view in {B} (x_B up, y_B left) on the STL render: frame, tag, pen and stage travel, track width, dimensions."""
    lim = (-0.34, 0.34, -0.36, 0.36)
    f, ax = _canvas(lim)
    im = plt.imread(os.path.join(FIG, 'robot_body.png'))
    ax.imshow(im, extent=(-0.24, 0.24, -0.26, 0.26), alpha=0.65, zorder=0)
    A = {}
    # body frame at the rotation centre
    _arrow(ax, (0, 0), (0, 0.31), lw=1.3); A['xB'] = (0.025, 0.30)
    _arrow(ax, (0, 0), (-0.31, 0), lw=1.3); A['yB'] = (-0.30, 0.03)
    ax.add_patch(Circle((0, 0), 0.008, color=INK, zorder=5)); A['pc'] = (0.035, -0.022)
    # track centre lines and track speeds
    for sx in (-1, 1):
        ax.plot([sx * KW, sx * KW], [-0.25, 0.25], color=GREY, lw=0.7, ls=(0, (6, 2, 1, 2)))
        _arrow(ax, (sx * KW, -0.17), (sx * KW, -0.07), color=NAVY, lw=1.3)
    A['vL'] = (-KW - 0.035, -0.12); A['vR'] = (KW + 0.035, -0.12)
    # ZeroKey tag (forward 164.25 mm) and pen at the stage centre
    tx, ty = -TAG[1], TAG[0]
    ax.add_patch(Circle((tx, ty), 0.012, fill=False, ec=RED, lw=1.3, zorder=6))
    ax.plot([tx - 0.012, tx + 0.012], [ty, ty], color=RED, lw=0.9, zorder=6); ax.plot([tx, tx], [ty - 0.012, ty + 0.012], color=RED, lw=0.9, zorder=6)
    _arrow(ax, (0.06, 0.0), (0.06, ty), color=RED, lw=0.8, both=True, ms=6)
    for yy in (0.0, ty):
        ax.plot([0.012, 0.07], [yy, yy], color=RED, lw=0.5)
    A['rt'] = (0.095, 0.085); A['tag'] = (0.06, ty + 0.012)
    px, py = -PEN[1], PEN[0]
    ax.add_patch(Rectangle((px - 0.0254, py - 0.0254), 0.0508, 0.0508, fill=False, ec=NAVY, lw=0.9, ls='--', zorder=6))
    ax.plot(px, py, marker='^', color=NAVY, ms=4, zorder=7); A['pen'] = (-0.034, py + 0.0); A['stage'] = (-0.03, py + 0.042)
    # dimensions: track width (bottom), body length (right), body width (bottom)
    _arrow(ax, (-KW, -0.285), (KW, -0.285), lw=0.8, both=True, ms=7); A['B'] = (0, -0.265)
    _arrow(ax, (-0.171, -0.325), (0.171, -0.325), lw=0.8, both=True, ms=7); A['W'] = (0, -0.345)
    for xx in (-0.171, 0.171):
        ax.plot([xx, xx], [-0.26, -0.335], color=GREY, lw=0.5)
    _arrow(ax, (0.29, -0.21), (0.29, 0.21), lw=0.8, both=True, ms=7); A['L'] = (0.315, 0.0)
    for yy in (-0.21, 0.21):
        ax.plot([0.24, 0.30], [yy, yy], color=GREY, lw=0.5)
    return _save(f, 'g_robot_body.png'), lim, A


def frames():
    """Inertial frame {I} (x_I up, y_I left, z_I out of the wall) and the robot at heading psi = 30 deg."""
    lim = (-0.60, 0.46, -0.42, 0.50)
    f, ax = _canvas(lim)
    c = (-0.15, 0.08)
    im = plt.imread(os.path.join(FIG, 'robot_rot30.png'))
    ax.imshow(im, extent=(c[0] - 0.30, c[0] + 0.30, c[1] - 0.30, c[1] + 0.30), alpha=0.6, zorder=0)
    ax.add_patch(Rectangle((lim[0], lim[2]), lim[1] - lim[0], lim[3] - lim[2], fill=False, ec='none'))
    A = {}
    o = (0.33, -0.31)
    _arrow(ax, o, (o[0], o[1] + 0.24), lw=1.3); A['xI'] = (o[0] + 0.03, o[1] + 0.23)
    _arrow(ax, o, (o[0] - 0.24, o[1]), lw=1.3); A['yI'] = (o[0] - 0.23, o[1] + 0.03)
    ax.add_patch(Circle(o, 0.016, fill=False, ec=INK, lw=1.0)); ax.add_patch(Circle(o, 0.004, color=INK)); A['zI'] = (o[0] + 0.045, o[1] - 0.03)
    A['OI'] = (o[0] + 0.02, o[1] - 0.055)
    _arrow(ax, o, (c[0] + 0.012, c[1] - 0.008), color=GREY, lw=1.0, ls='--', ms=8); A['p'] = (0.10, -0.07)
    ax.add_patch(Circle(c, 0.008, color=INK, zorder=5))
    psi = 30.0; a = 90 + psi
    ax.plot([c[0], c[0]], [c[1], c[1] + 0.33], color=GREY, lw=0.8, ls='--')
    xb = (c[0] + 0.36 * math.cos(math.radians(a)), c[1] + 0.36 * math.sin(math.radians(a)))
    yb = (c[0] + 0.28 * math.cos(math.radians(a + 90)), c[1] + 0.28 * math.sin(math.radians(a + 90)))
    _arrow(ax, c, xb, lw=1.3); A['xB'] = (xb[0] - 0.02, xb[1] + 0.025)
    _arrow(ax, c, yb, lw=1.3); A['yB'] = (yb[0] - 0.03, yb[1] - 0.01)
    ax.add_patch(Arc(c, 0.24, 0.24, theta1=90, theta2=a, color=RED, lw=1.2))
    tip = (c[0] + 0.12 * math.cos(math.radians(a)), c[1] + 0.12 * math.sin(math.radians(a)))
    _arrow(ax, (c[0] + 0.12 * math.cos(math.radians(a - 8)), c[1] + 0.12 * math.sin(math.radians(a - 8))), tip, color=RED, lw=1.2, ms=8)
    A['psi'] = (c[0] - 0.02, c[1] + 0.085)
    t = _body2img(c, a, *TAG)
    ax.add_patch(Circle(t, 0.011, fill=False, ec=RED, lw=1.2, zorder=6)); A['tag'] = (t[0] - 0.03, t[1] + 0.03)
    A['pc'] = (c[0] + 0.04, c[1] - 0.025)
    return _save(f, 'g_frames.png'), lim, A


def line_geometry():
    """Segment w1 -> w2 with d = [d1, d2], path angle psi_P, reference point p_r, robot body frame and errors e_x, e_y."""
    lim = (-0.48, 0.80, -0.42, 0.42)
    f, ax = _canvas(lim)
    A = {}
    w1 = np.array([0.62, -0.28]); d = np.array([-0.85, 0.45]); w2 = w1 + d          # image: d2 = 0.85 (left), d1 = 0.45 (up)
    t = d / np.linalg.norm(d); n = np.array([-t[1], t[0]])
    ax.plot(*zip(w1 - 0.08 * t, w2 + 0.08 * t), color=INK, lw=1.4)
    for p in (w1, w2):
        ax.add_patch(Circle(p, 0.011, color=INK, zorder=5))
    A['w1'] = (w1[0] + 0.045, w1[1] - 0.03); A['w2'] = (w2[0] - 0.02, w2[1] + 0.045)
    k = np.array([w2[0], w1[1]])
    ax.plot([w1[0], k[0]], [w1[1], k[1]], color=GREY, lw=0.9, ls='--'); ax.plot([k[0], w2[0]], [k[1], w2[1]], color=GREY, lw=0.9, ls='--')
    ax.add_patch(Rectangle((k[0], k[1]), 0.025, 0.025, fill=False, ec=GREY, lw=0.6))
    A['d2'] = ((w1[0] + k[0]) / 2, k[1] - 0.04); A['d1'] = (k[0] - 0.045, (k[1] + w2[1]) / 2)
    ax.plot([w1[0], w1[0]], [w1[1], w1[1] + 0.25], color=GREY, lw=0.8, ls=':')
    ang = math.degrees(math.atan2(d[1], d[0]))
    ax.add_patch(Arc(w1, 0.30, 0.30, theta1=90, theta2=ang, color=RED, lw=1.1)); A['psiP'] = (w1[0] - 0.05, w1[1] + 0.20)
    pr = w1 + 0.55 * d
    ax.add_patch(Circle(pr, 0.012, fc='white', ec=INK, lw=1.2, zorder=6)); A['pr'] = (pr[0] + 0.035, pr[1] + 0.045)
    _arrow(ax, pr + 0.05 * n, pr + 0.05 * n + 0.20 * t, color=NAVY, lw=1.3); A['vref'] = tuple(pr + 0.12 * t + 0.10 * n)
    _arrow(ax, pr, pr + 0.11 * n, color=GREY, lw=0.9, ms=7); A['n'] = tuple(pr + 0.13 * n + 0.02 * t)
    # robot behind and to the right of the path, heading 15 deg to the right of the path
    a = ang - 15.0
    pc = pr - 0.24 * t - 0.24 * n
    xb = np.array([math.cos(math.radians(a)), math.sin(math.radians(a))]); yb = np.array([-xb[1], xb[0]])
    body = np.array([pc + 0.06 * xb + 0.045 * yb, pc - 0.06 * xb + 0.045 * yb, pc - 0.06 * xb - 0.045 * yb, pc + 0.06 * xb - 0.045 * yb])
    ax.add_patch(Polygon(body, closed=True, fc='#eeeeee', ec=INK, lw=0.9, zorder=1))
    for sg in (-1, 1):
        tr = np.array([pc + 0.068 * xb + sg * 0.045 * yb, pc - 0.068 * xb + sg * 0.045 * yb, pc - 0.068 * xb + sg * 0.062 * yb, pc + 0.068 * xb + sg * 0.062 * yb])
        ax.add_patch(Polygon(tr, closed=True, fc='#bbbbbb', ec=INK, lw=0.7, zorder=1))
    ax.add_patch(Circle(pc, 0.009, color=INK, zorder=6)); A['pc'] = tuple(pc + np.array([0.045, -0.03]))
    _arrow(ax, pc, pc + 0.27 * xb, lw=1.3); A['xB'] = tuple(pc + 0.30 * xb + 0.02 * yb)
    _arrow(ax, pc, pc + 0.17 * yb, lw=1.3); A['yB'] = tuple(pc + 0.20 * yb - 0.01 * xb)
    # errors: projection of p_r - p_c on x_B and y_B
    e = pr - pc; ex = e @ xb; ey = e @ yb
    foot = pc + ex * xb
    _arrow(ax, pc, pr, color=RED, lw=1.0, ls='--', ms=8)
    ax.plot([foot[0], pr[0]], [foot[1], pr[1]], color=NAVY, lw=1.0, ls='--')
    ax.plot(*zip(pc + 0.004 * yb, foot + 0.004 * yb), color=NAVY, lw=2.4, solid_capstyle='butt')
    A['ex'] = tuple(pc + 0.75 * ex * xb - 0.06 * yb); A['ey'] = tuple((foot + pr) / 2 + 0.05 * xb)
    # heading psi and desired heading psi_d = psi_P + psi_ff (psi_ff drawn enlarged)
    ax.plot([pc[0], pc[0]], [pc[1], pc[1] + 0.20], color=GREY, lw=0.8, ls=':')
    ax.add_patch(Arc(pc, 0.13, 0.13, theta1=90, theta2=a, color=INK, lw=0.9)); A['psi'] = (pc[0] - 0.025, pc[1] + 0.095)
    ad = ang + 8.0
    dd = np.array([math.cos(math.radians(ad)), math.sin(math.radians(ad))])
    _arrow(ax, pc, pc + 0.24 * dd, color=RED, lw=1.0, ls=(0, (4, 2)), ms=8); A['psid'] = tuple(pc + 0.25 * dd + np.array([0.0, 0.015]))
    # small {I} inset
    o = np.array([0.72, 0.18])
    _arrow(ax, o, o + np.array([0, 0.14]), lw=1.0, ms=7); _arrow(ax, o, o + np.array([-0.14, 0]), lw=1.0, ms=7)
    A['xI'] = (o[0] + 0.035, o[1] + 0.13); A['yI'] = (o[0] - 0.13, o[1] - 0.03)
    return _save(f, 'g_line.png'), lim, A


if __name__ == '__main__':
    for fn in (robot_body, frames, line_geometry):
        print(fn()[0])
