# -*- coding: utf-8 -*-
"""Review sheets: every equation as MathType preview (left) next to the LaTeX rendering (right).
Usage: python mt_sheet.py [all_equations.tex]  ->  PPT/_qa_eq/sheet_NN.png"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
from mt_capture import load, key, is_sentence, mml_ok, OUT, HERE
from emf_render import render
QA = os.path.join(HERE, '_qa_eq'); os.makedirs(QA, exist_ok=True)
EQ = os.path.join(HERE, 'eq')
ROW_H, COL_W, PER = 120, 900, 16
font = ImageFont.truetype('arial.ttf', 15)


def fit(im, w, h):
    k = min(w / im.width, h / im.height, 1.0)
    return im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)


def mt_image(k):
    e = os.path.join(OUT, k + '.emf')
    if not os.path.exists(e):
        return None
    return render(open(e, 'rb').read(), 14.0)     # GDI render: Pillow draws EMF at screen size only


srcs = load(sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, 'all_equations.tex'))
pages = [srcs[i:i + PER] for i in range(0, len(srcs), PER)]
summary = {'mathtype': 0, 'sentence': 0, 'failed': 0}
for pi, page in enumerate(pages, 1):
    sh = Image.new('RGB', (2 * COL_W + 60, ROW_H * len(page) + 40), 'white')
    d = ImageDraw.Draw(sh)
    d.text((70, 10), 'MathType object', fill='black', font=font); d.text((COL_W + 70, 10), 'LaTeX original', fill='black', font=font)
    for r, s in enumerate(page):
        idx = (pi - 1) * PER + r + 1
        y = 40 + r * ROW_H
        k = key(s)
        d.line([(0, y), (sh.width, y)], fill=(210, 210, 210))
        if is_sentence(s):
            tag, col = 'kept as LaTeX picture (sentence)', (90, 90, 90); summary['sentence'] += 1
        else:
            m = os.path.join(OUT, k + '.mml')
            ok = os.path.exists(os.path.join(OUT, k + '.bin')) and os.path.exists(m) and mml_ok(open(m, 'rb').read())
            tag, col = ('MathType', (20, 110, 40)) if ok else ('FAILED', (200, 30, 30))
            summary['mathtype' if ok else 'failed'] += 1
        d.text((6, y + 6), str(idx), fill='black', font=font)
        d.text((6, y + ROW_H - 22), tag, fill=col, font=font)
        im = mt_image(k) if tag == 'MathType' else None
        if im:
            sh.paste(fit(im, COL_W - 80, ROW_H - 30), (60, y + 8))
        png = os.path.join(EQ, k + '.png')
        if os.path.exists(png):
            sh.paste(fit(Image.open(png).convert('RGB'), COL_W - 40, ROW_H - 12), (COL_W + 60, y + 6))
    sh.save(os.path.join(QA, 'sheet_%02d.png' % pi))
print(summary, 'sheets', len(pages), QA)
