# -*- coding: utf-8 -*-
"""Approximate slide preview without PowerPoint (python-pptx + Pillow): pictures, rectangles, connectors and text
boxes with word wrap. For layout review while PowerPoint is in use; the final PDF still comes from PowerPoint.
Usage: py preview.py deck.pptx outdir [first last]"""
import os, sys
from pptx import Presentation
from pptx.util import Emu
from PIL import Image, ImageDraw, ImageFont

DPI = 120
F = {False: r'C:\Windows\Fonts\malgun.ttf', True: r'C:\Windows\Fonts\malgunbd.ttf'}
TNR = r'C:\Windows\Fonts\times.ttf'
_fc = {}


def font(sz, bold, name, txt=''):
    if name in ('Cambria', 'Times New Roman') and any(ord(c) >= 0x1100 for c in txt):
        name = None
    key = (round(sz), bold, name)
    if key not in _fc:
        path = TNR if name and ('Times' in name) else (r'C:\Windows\Fonts\cambria.ttc' if name == 'Cambria' else F[bool(bold)])
        _fc[key] = ImageFont.truetype(path, max(6, round(sz)))
    return _fc[key]


def px(e):
    return Emu(e).inches * DPI


def wrap(d, txt, f, w):
    out = []
    for para in txt.split('\n'):
        line = ''
        for ch in para:
            if d.textlength(line + ch, font=f) > w and line:
                cut = line.rfind(' ')
                if cut > 0 and ' ' in line:
                    out.append(line[:cut]); line = line[cut + 1:] + ch
                else:
                    out.append(line); line = ch
            else:
                line += ch
        out.append(line)
    return out


def render(path, outdir, a=1, b=999):
    p = Presentation(path)
    W, H = px(p.slide_width), px(p.slide_height)
    os.makedirs(outdir, exist_ok=True)
    for i, s in enumerate(p.slides, 1):
        if i < a or i > b:
            continue
        im = Image.new('RGB', (round(W), round(H)), 'white'); d = ImageDraw.Draw(im)
        for sh in s.shapes:
            x, y, w, h = px(sh.left or 0), px(sh.top or 0), px(sh.width or 0), px(sh.height or 0)
            t = sh.shape_type
            if getattr(sh, 'has_table', False) and sh.has_table:
                tb = sh.table; yy = y
                for r in tb.rows:
                    xx = x; rh = px(r.height)
                    for j, c in enumerate(r.cells):
                        cw = px(tb.columns[j].width)
                        try:
                            if c.fill.type == 1: d.rectangle([xx, yy, xx + cw, yy + rh], fill='#' + str(c.fill.fore_color.rgb))
                        except Exception: pass
                        d.rectangle([xx, yy, xx + cw, yy + rh], outline='#c8d0da')
                        tx = c.text_frame.text
                        if tx:
                            rr = c.text_frame.paragraphs[0].runs
                            sz = (rr[0].font.size.pt if rr and rr[0].font.size else 11) * DPI / 72
                            ff = font(sz, rr[0].font.bold if rr else False, None)
                            ls = wrap(d, tx, ff, cw - 8)
                            ty = yy + (rh - len(ls) * sz * 1.2) / 2
                            for ln in ls:
                                d.text((xx + 5, ty), ln, font=ff, fill='black'); ty += sz * 1.2
                            if len(ls) * sz * 1.2 > rh + 2: d.rectangle([xx, yy, xx + cw, yy + rh], outline='#ff00ff', width=2)
                        xx += cw
                    yy += rh
                continue
            if t == 13:   # picture
                try:
                    from io import BytesIO
                    pic = Image.open(BytesIO(sh.image.blob)).convert('RGB').resize((max(1, round(w)), max(1, round(h))))
                    im.paste(pic, (round(x), round(y)))
                except Exception:
                    d.rectangle([x, y, x + w, y + h], outline='red')
                continue
            if sh.shape_type == 9 or sh.__class__.__name__ == 'Connector':
                x1, y1, x2, y2 = px(sh.begin_x), px(sh.begin_y), px(sh.end_x), px(sh.end_y)
                d.line([x1, y1, x2, y2], fill='black', width=1)
                if 'tailEnd' in sh._element.xml:
                    import math
                    ang = math.atan2(y2 - y1, x2 - x1)
                    for da in (2.7, -2.7):
                        d.line([x2, y2, x2 + 7 * math.cos(ang + da), y2 + 7 * math.sin(ang + da)], fill='black', width=2)
                continue
            try:
                if sh.fill.type == 1:
                    c = sh.fill.fore_color.rgb
                    d.rectangle([x, y, x + w, y + h], fill='#' + str(c))
            except Exception:
                pass
            try:
                if sh.line.fill.type == 1:
                    d.rectangle([x, y, x + w, y + h], outline='#' + str(sh.line.color.rgb))
            except Exception:
                pass
            if sh.has_text_frame and sh.text_frame.text.strip():
                tf = sh.text_frame
                ml = px(tf.margin_left or 0); mt = px(tf.margin_top or 0)
                yy = y + mt
                lines_all = []
                for para in tf.paragraphs:
                    runs = para.runs
                    if not runs:
                        continue
                    r0 = runs[0].font
                    sz = (r0.size.pt if r0.size else 14) * DPI / 72
                    txt0 = ''.join(r.text for r in runs); f = font(sz, r0.bold, r0.name, txt0)
                    col = ('#' + str(r0.color.rgb)) if (r0.color and r0.color.type is not None) else '#000000'
                    txt = ''.join(r.text for r in runs)
                    for ln in wrap(d, txt, f, w - 2 * ml):
                        lines_all.append((ln, f, col, sz, para.alignment))
                tot = sum(l[3] * 1.2 for l in lines_all)
                if tf.vertical_anchor == 3:   # middle
                    yy = y + (h - tot) / 2
                for ln, f, col, sz, al in lines_all:
                    tw = d.textlength(ln, font=f)
                    xx = x + ml if al not in (2, 3) else (x + (w - tw) / 2 if al == 2 else x + w - ml - tw)
                    d.text((xx, yy), ln, font=f, fill=col)
                    yy += sz * 1.2
                if yy > y + h + 4 and h > 0.3 * DPI:
                    d.rectangle([x, y, x + w, yy], outline='#ff00ff')   # overflow marker
        im.save(os.path.join(outdir, 's%02d.png' % i))
    return len(p.slides)


if __name__ == '__main__':
    args = sys.argv[1:]
    print(render(args[0], args[1], *(int(v) for v in args[2:4])))
