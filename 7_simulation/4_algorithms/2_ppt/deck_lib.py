# -*- coding: utf-8 -*-
"""Slide helpers: same look as the lab's open-lab deck (white, Cambria titles, thin grey rule, footer)."""
import hashlib, os, subprocess, tempfile, shutil
import fitz
from PIL import Image
from pptx import Presentation
from pptx.util import Inches, Pt, Emu
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE, MSO_CONNECTOR
from pptx.oxml.ns import qn
from lxml import etree

HERE = os.path.dirname(os.path.abspath(__file__))
EQ = os.path.join(HERE, 'eq')
os.makedirs(EQ, exist_ok=True)
PDFLATEX = r'C:\Users\admin\AppData\Roaming\TinyTeX\bin\windows\pdflatex.exe'
NAVY = RGBColor(0x0B, 0x25, 0x45); BLUE = RGBColor(0x1F, 0x4E, 0x79); GREY = RGBColor(0x4F, 0x5F, 0x73)
LGREY = RGBColor(0x8A, 0x97, 0xA8); RULE = RGBColor(0xC8, 0xD0, 0xDA); WHITE = RGBColor(255, 255, 255)
TINT = RGBColor(0xEA, 0xF1, 0xF8); GOLD = RGBColor(0xFF, 0xF4, 0xD6); ORANGE = RGBColor(0xC2, 0x5A, 0x12); BODY = RGBColor(0x1A, 0x24, 0x30)
INK = RGBColor(0x1A, 0x1A, 0x1A); SHADE = RGBColor(0xEE, 0xEE, 0xEE)   # diagrams
FONT = '맑은 고딕'; SERIF = 'Cambria'
LANG = os.environ.get('DECK_LANG', 'ko')     # 'en': every Korean string is looked up in en.TR
TR = {}
if LANG == 'en':
    from en import TR
    FONT = 'Calibri'


SMALL = {'a', 'an', 'and', 'of', 'the', 'to', 'with', 'for', 'in', 'on', 'at', 'by', 'from'}


def title_case(t):
    """English slide title: capitalise lowercase words and hyphen parts, except small words not at the start."""
    out = []
    for i, w in enumerate(t.split(' ')):
        parts = w.split('-')
        out.append('-'.join(p[:1].upper() + p[1:] if p[:1].islower() and (p not in SMALL or (i == 0 and j == 0)) else p
                            for j, p in enumerate(parts)))
    return ' '.join(out)


def sentence_case(t):
    """English chip label: plain capitalised words after the first become lowercase (ZeroKey, PWM, XY kept)."""
    ws = t.split(' ')
    return ' '.join([ws[0]] + [w.lower() if len(w) > 1 and w[0].isupper() and w[1:].islower() else w for w in ws[1:]])


def tr(t):
    """Text in the deck language (Korean strings are the keys of en.TR)."""
    return TR.get(t, t) if isinstance(t, str) else t


ALL_EQ = []
import re
SUBS = re.compile(u'(?<![\\w_.])([^\\W\\d_][\u0302\u0307]?)_(?!INDI)((?:[^\\W_]|,){1,4})(?![\\w_(])', re.UNICODE)


def add_rich(p, txt, size, bold, italic, color, font):
    txt = tr(txt)
    if font == '맑은 고딕': font = FONT
    pos = 0
    def run(t, it=None, sub=False):
        r = p.add_run(); r.text = t
        r.font.size = Pt(size); r.font.bold = bold; r.font.italic = italic if it is None else it
        r.font.color.rgb = color; r.font.name = font
        if sub: r._r.get_or_add_rPr().set('baseline', '-25000')
    for m in SUBS.finditer(txt):
        if m.start() > pos: run(txt[pos:m.start()])
        run(m.group(1), True); run(m.group(2), True, True)
        pos = m.end()
    if pos < len(txt): run(txt[pos:])


def tex(src):
    """Render a LaTeX math expression to PNG with pdflatex. Returns (path, width_pt, height_pt)."""
    if src not in ALL_EQ:
        ALL_EQ.append(src)
    key = hashlib.md5(src.encode('utf-8')).hexdigest()[:14]
    png = os.path.join(EQ, key + '.png')
    size = os.path.join(EQ, key + '.txt')
    if not os.path.exists(png):
        d = tempfile.mkdtemp()
        body = r'''\documentclass[border=1pt]{standalone}
\usepackage{amsmath,amssymb}
\begin{document}
$\displaystyle %s$
\end{document}
''' % src
        with open(os.path.join(d, 'e.tex'), 'w', encoding='utf-8') as f:
            f.write(body)
        r = subprocess.run([PDFLATEX, '-interaction=nonstopmode', '-halt-on-error', 'e.tex'], cwd=d,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=120)
        pdf = os.path.join(d, 'e.pdf')
        if not os.path.exists(pdf):
            log = r.stdout.decode('utf-8', 'ignore')
            i = log.find('\n!')
            raise RuntimeError('LaTeX failed: %s\n%s' % (src, log[i:i + 400]))
        doc = fitz.open(pdf)
        p = doc[0]
        p.get_pixmap(matrix=fitz.Matrix(6, 6), alpha=False).save(png)
        with open(size, 'w') as f:
            f.write('%f %f' % (p.rect.width, p.rect.height))
        doc.close()
        shutil.rmtree(d, ignore_errors=True)
    w, h = [float(v) for v in open(size).read().split()]
    return png, w, h


class Deck:
    def __init__(self, footer='AI Field Robotics Lab · Chungnam National University'):
        self.p = Presentation()
        self.p.slide_width = Inches(13.333); self.p.slide_height = Inches(7.5)
        self.blank = self.p.slide_layouts[6]
        self.footer = footer
        self.issues = []

    def text(self, s, x, y, w, h, txt, size=14, bold=False, italic=False, color=BODY, font=FONT, align=None, anchor=None, margin=0):
        t = s.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
        tf = t.text_frame; tf.word_wrap = True
        tf.margin_left = tf.margin_right = tf.margin_top = tf.margin_bottom = Inches(margin)
        if anchor: tf.vertical_anchor = anchor
        lines = txt if isinstance(txt, list) else [txt]
        for i, ln in enumerate(lines):
            p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
            if align: p.alignment = align
            add_rich(p, ln, size, bold, italic, color, font)
            if i: p.space_before = Pt(4)
        return t

    def rect(self, s, x, y, w, h, fill=None, line=None, lw=0.75, shape=MSO_SHAPE.RECTANGLE):
        r = s.shapes.add_shape(shape, Inches(x), Inches(y), Inches(w), Inches(h))
        if fill is None: r.fill.background()
        else:
            r.fill.solid(); r.fill.fore_color.rgb = fill
        if line is None: r.line.fill.background()
        else:
            r.line.color.rgb = line; r.line.width = Pt(lw)
        r.shadow.inherit = False
        return r

    def slide(self, title, sub=None, tags=(), cite=None, note=None):
        title, sub, cite, note, tags = tr(title), tr(sub), tr(cite), tr(note), [tr(t) for t in tags]
        if LANG == 'en': title = title_case(title)
        s = self.p.slides.add_slide(self.blank)
        bg = s.background.fill; bg.solid(); bg.fore_color.rgb = WHITE
        wt = 12.43 - sum(0.11 * len(t) + 0.28 for t in tags)
        self.text(s, 0.45, 0.28, wt, 0.5, title, 24 if len(title) < 52 else 21, True, color=NAVY, font=SERIF)
        if sub: self.text(s, 0.45, 0.76, 12.4, 0.35, sub, 14, False, True, color=GREY, font=SERIF)
        self.rect(s, 0.45, 1.16, 12.43, 0.012, fill=RULE)
        self.text(s, 0.45, 7.18, 6, 0.25, self.footer, 9, color=LGREY)
        self._pg = self.text(s, 11.88, 7.18, 1.0, 0.25, '', 9, color=GREY, align=PP_ALIGN.RIGHT)
        x = 12.88
        for t in reversed(list(tags)):
            w = 0.09 * len(t) + 0.26
            x -= w
            r = self.rect(s, x, 0.34, w, 0.28, fill=WHITE, line=RULE)
            tf = r.text_frame; tf.margin_left = tf.margin_right = Inches(0.03); tf.margin_top = tf.margin_bottom = 0
            tf.vertical_anchor = MSO_ANCHOR.MIDDLE
            p = tf.paragraphs[0]; p.alignment = PP_ALIGN.CENTER
            rr = p.add_run(); rr.text = t; rr.font.size = Pt(10); rr.font.bold = True; rr.font.color.rgb = GREY; rr.font.name = FONT
            x -= 0.08
        if cite: self.text(s, 0.45, 6.93, 12.4, 0.24, cite, 9.5, color=LGREY)
        if note: s.notes_slide.notes_text_frame.text = note
        return s

    def section(self, num, title, chips=(), note=None, pic=None):
        num, title, note, chips = tr(num), tr(title), tr(note), [tr(c) for c in chips]
        if LANG == 'en': chips = [sentence_case(c) for c in chips]
        s = self.p.slides.add_slide(self.blank)
        bg = s.background.fill; bg.solid(); bg.fore_color.rgb = WHITE
        self.text(s, 0.8, 2.2, 5.4, 0.5, num, 20, True, color=BLUE)
        self.text(s, 0.8, 2.75, 5.6, 1.6, title, 34, True, color=NAVY, font=SERIF)
        y = 4.55
        for c in chips:
            w = sum(0.165 if ord(ch) >= 0x1100 else 0.095 for ch in c) + 0.35   # local copy: Hangul-aware width
            r = self.rect(s, 0.8, y, w, 0.32, fill=WHITE, line=RULE)
            tf = r.text_frame; tf.margin_top = tf.margin_bottom = 0; tf.vertical_anchor = MSO_ANCHOR.MIDDLE
            p = tf.paragraphs[0]; p.alignment = PP_ALIGN.CENTER
            rr = p.add_run(); rr.text = c; rr.font.size = Pt(11); rr.font.bold = True; rr.font.color.rgb = BLUE; rr.font.name = FONT
            y += 0.4
        self.rect(s, 6.67, 0.6, 0.012, 6.3, fill=RULE)
        if pic: self.img(s, pic, 6.85, 0.9, 6.2, 5.7)
        self.text(s, 0.45, 7.18, 6, 0.25, self.footer, 9, color=LGREY)
        self.text(s, 11.88, 7.18, 1.0, 0.25, '', 9, color=GREY, align=PP_ALIGN.RIGHT)
        if note: s.notes_slide.notes_text_frame.text = note
        return s

    def img(self, s, path, x, y, w, h, cap=None, alt=None):
        """Picture fitted without cropping. Optional caption band under it."""
        cap = tr(cap)
        if cap:
            h2 = h - 0.32
        else:
            h2 = h
        im = Image.open(path); iw, ih = im.size; im.close()
        k = min(w / iw, h2 / ih)
        W, H = iw * k, ih * k
        pic = s.shapes.add_picture(path, Inches(x + (w - W) / 2), Inches(y + (h2 - H) / 2), Inches(W), Inches(H))
        if alt: pic._element.nvPicPr.cNvPr.set('descr', alt)
        if cap:
            self.text(s, x + 0.08, y + h - 0.3, w - 0.1, 0.3, '▸ ' + cap, 11, True, color=BLUE)
        return pic

    def eq(self, s, src, x, y, scale=1.7, maxw=None, center=False):
        """Place one equation; returns its height in inches."""
        png, w, h = tex(src)
        W, H = w / 72 * scale, h / 72 * scale
        if maxw and W > maxw:
            k = maxw / W; W *= k; H *= k
        X = x + (maxw - W) / 2 if (center and maxw) else x
        pic = s.shapes.add_picture(png, Inches(X), Inches(y), Inches(W), Inches(H))
        pic._element.nvPicPr.cNvPr.set('descr', 'LaTeX: ' + src)
        return H

    def _lines(self, txt, w, size):
        # local copy: Hangul is about one em wide, Latin about half (the original counted every
        # character as half an em, which under-counted Korean lines and let paragraphs overlap)
        txt = tr(txt)
        avail = int(w * 72 * 0.96)
        n = 0
        for para in txt.split('\n'):
            tot = sum(size * (0.98 if ord(c) >= 0x1100 and not (0x2000 <= ord(c) < 0x2400) else 0.53) for c in para)
            n += max(1, -(-int(tot) // avail))
        return n

    def flow(self, s, items, x=0.45, y=1.3, w=12.43, bottom=6.9, scale=1.75, size=14, gap=0.09):
        """items: ('h',text) heading, ('t',text) paragraph, ('b',text) bullet, ('e',latex) equation. Scales equations to fit."""
        items = [(k, v if k == 'e' else tr(v)) for k, v in items]
        def height(sc):
            t = 0
            for k, v in items:
                if k == 'e':
                    _, ww, hh = tex(v)
                    W = ww / 72 * sc; H = hh / 72 * sc
                    if W > w: H *= w / W
                    t += H + gap
                elif k == 'h':
                    t += size * 1.28 / 72 + gap * 0.7
                else:
                    t += self._lines(v, w - (0.2 if k == 'b' else 0), size) * size * 1.36 / 72 + gap * 0.7
            return t
        sc = scale
        while height(sc) > bottom - y and sc > 1.05:
            sc -= 0.03
        if height(sc) > bottom - y + 0.02:
            self.issues.append('overflow flow on slide %d: %.2f in over' % (len(self.p.slides), height(sc) - (bottom - y)))
        yy = y
        for k, v in items:
            if k == 'e':
                yy += self.eq(s, v, x + 0.1, yy, sc, maxw=w - 0.1) + gap
            elif k == 'h':
                self.text(s, x, yy, w, size * 1.3 / 72, v, size, True, color=BLUE)
                yy += size * 1.28 / 72 + gap * 0.7
            elif k == 't':
                n = self._lines(v, w, size)
                self.text(s, x, yy, w, n * size * 1.36 / 72, v, size)
                yy += n * size * 1.36 / 72 + gap * 0.7
            elif k == 'b':
                n = self._lines(v, w - 0.2, size)
                self.text(s, x, yy, 0.2, 0.3, '▸', size, color=BLUE)
                self.text(s, x + 0.2, yy, w - 0.2, n * size * 1.36 / 72, v, size)
                yy += n * size * 1.36 / 72 + gap * 0.7
        return yy

    def table(self, s, rows, x, y, w, colw=None, size=11, rowh=0.3, head=True, hl=None):
        nr, nc = len(rows), len(rows[0])
        g = s.shapes.add_table(nr, nc, Inches(x), Inches(y), Inches(w), Inches(rowh * nr))
        t = g.table
        tblPr = t._tbl.tblPr
        sid = tblPr.find(qn('a:tableStyleId'))
        if sid is not None: sid.text = '{5940675A-B579-460E-94D1-54222C63F5DA}'   # no style, table grid
        tblPr.set('bandRow', '0'); tblPr.set('firstRow', '0')
        if colw:
            k = w / sum(colw)
            for i, c in enumerate(colw): t.columns[i].width = Inches(c * k)
        for i in range(nr):
            t.rows[i].height = Inches(rowh)
            for j in range(nc):
                c = t.cell(i, j)
                c.margin_left = c.margin_right = Inches(0.06); c.margin_top = c.margin_bottom = Inches(0.015)
                c.vertical_anchor = MSO_ANCHOR.MIDDLE
                c.fill.solid()
                isH = head and i == 0
                c.fill.fore_color.rgb = TINT if isH else WHITE
                if hl and (i, j) in hl: c.fill.fore_color.rgb = hl[(i, j)]
                tf = c.text_frame; tf.word_wrap = True
                p = tf.paragraphs[0]
                add_rich(p, str(rows[i][j]), size, isH, False, NAVY if isH else BODY, FONT)
                tcPr = c._tc.get_or_add_tcPr()
                for tag in ('a:lnL', 'a:lnR', 'a:lnT', 'a:lnB'):
                    ln = etree.SubElement(tcPr, qn(tag), w='6350', cap='flat', cmpd='sng', algn='ctr')
                    sf = etree.SubElement(ln, qn('a:solidFill')); etree.SubElement(sf, qn('a:srgbClr'), val='C8D0DA')
                # keep the schema order: borders before the fill
                fills = [e for e in tcPr if e.tag in (qn('a:solidFill'), qn('a:noFill'))]
                for e in fills:
                    tcPr.remove(e); tcPr.append(e)
        return t

    # ---- native block diagrams -------------------------------------------------
    # Academic (ICRA/IROS) look: white blocks, thin black lines, serif labels, light grey for highlighted blocks.
    def block(self, s, x, y, w, h, label=None, tex_label=None, fill=TINT, line=BLUE, size=12, sc=1.25, sub=None):
        fill = SHADE if fill == GOLD else WHITE
        self.rect(s, x, y, w, h, fill=fill, line=INK, lw=1)
        if tex_label:
            png, ww, hh = tex(tex_label)
            W, H = ww / 72 * sc, hh / 72 * sc
            if W > w - 0.08:
                k = (w - 0.08) / W; W *= k; H *= k
            yy = y + (h - H) / 2 - (0.1 if label else 0)
            pic = s.shapes.add_picture(png, Inches(x + (w - W) / 2), Inches(yy), Inches(W), Inches(H))
            pic._element.nvPicPr.cNvPr.set('descr', 'LaTeX: ' + tex_label)
            if label:
                self.text(s, x, y + h - 0.26, w, 0.24, label, 9.5, False, True, color=INK, font=SERIF, align=PP_ALIGN.CENTER)
        elif label:
            self.text(s, x + 0.03, y, w - 0.06, h, label, size, False, color=INK, font=SERIF, align=PP_ALIGN.CENTER, anchor=MSO_ANCHOR.MIDDLE)
        if sub:
            self.text(s, x, y + h + 0.01, w, 0.22, sub, 9.5, False, True, color=INK, font=SERIF, align=PP_ALIGN.CENTER)

    def sumj(self, s, x, y, r=0.13, signs='+-'):
        """Summing junction; signs[0] is the left input, signs[1] the lower input."""
        self.rect(s, x - r, y - r, 2 * r, 2 * r, fill=WHITE, line=INK, lw=1, shape=MSO_SHAPE.OVAL)
        a, b = (signs + '+')[:2]
        self.text(s, x - r - 0.17, y - r - 0.24, 0.2, 0.22, '+' if a == '+' else '−', 11, False, color=INK, font=SERIF)
        self.text(s, x + 0.03, y + r - 0.03, 0.2, 0.22, '+' if b == '+' else '−', 11, False, color=INK, font=SERIF)

    def arrow(self, s, pts, color=None, lw=1.0, head=True):
        color = INK if color in (None, BLUE, GREY) else color
        for i in range(len(pts) - 1):
            (x1, y1), (x2, y2) = pts[i], pts[i + 1]
            c = s.shapes.add_connector(MSO_CONNECTOR.STRAIGHT, Inches(x1), Inches(y1), Inches(x2), Inches(y2))
            c.line.color.rgb = color; c.line.width = Pt(lw)
            if head and i == len(pts) - 2:
                ln = c.line._get_or_add_ln()
                etree.SubElement(ln, qn('a:tailEnd'), type='triangle', w='med', len='med')

    def sig(self, s, src, x, y, sc=1.1):
        """Signal label from LaTeX at (x, y) top-left."""
        png, ww, hh = tex(src)
        pic = s.shapes.add_picture(png, Inches(x), Inches(y), Inches(ww / 72 * sc), Inches(hh / 72 * sc))
        pic._element.nvPicPr.cNvPr.set('descr', 'LaTeX: ' + src)

    def finish(self, path):
        n = len(self.p.slides)
        for i, s in enumerate(self.p.slides, 1):
            for sh in s.shapes:
                if sh.has_text_frame and sh.left == Inches(11.88) and sh.top == Inches(7.18):
                    pp = sh.text_frame.paragraphs[0]
                    if pp.runs: pp.runs[0].text = '%d / %d' % (i, n)
                    else:
                        add_rich(pp, '%d / %d' % (i, n), 9, False, False, GREY, FONT)
        self.p.save(path)
        return n


# ---- academic additions: IEEE algorithm boxes, code listings, symbol tables, figure overlays ----
ALG = os.path.join(HERE, 'alg')
os.makedirs(ALG, exist_ok=True)
ALG_PRE = r'''\documentclass[border=1pt]{standalone}
\usepackage{newtxtext,newtxmath}
\usepackage{amsmath,algpseudocode,listings,xcolor}
\algrenewcommand\algorithmicrequire{\textbf{Input:}}
\algrenewcommand\algorithmicensure{\textbf{Output:}}
\lstset{language=Matlab,basicstyle=\ttfamily\scriptsize,keywordstyle=\color[rgb]{0.0,0.2,0.6}\bfseries,
  commentstyle=\color[rgb]{0.2,0.45,0.2}\itshape,stringstyle=\color[rgb]{0.6,0.1,0.1},numbers=left,numberstyle=\tiny\color{gray},
  numbersep=5pt,columns=fullflexible,keepspaces=true,showstringspaces=false,frame=lines,framerule=0.4pt,xleftmargin=12pt,
  morekeywords={persistent,max,min,abs,atan2,sqrt,hypot,sin,cos}}
\begin{document}
'''


def _latex_png(name, body, zoom=6):
    """Compile a standalone LaTeX body (name.tex kept in alg/) to alg/name.png; returns (png, w_pt, h_pt)."""
    texf = os.path.join(ALG, name + '.tex')
    src = ALG_PRE + body + '\n\end{document}\n'
    png = os.path.join(ALG, name + '.png'); szf = os.path.join(ALG, name + '.txt')
    old = open(texf, encoding='utf-8').read() if os.path.exists(texf) else None
    if old != src or not os.path.exists(png):
        with open(texf, 'w', encoding='utf-8') as f:
            f.write(src)
        r = subprocess.run([PDFLATEX, '-interaction=nonstopmode', '-halt-on-error', name + '.tex'], cwd=ALG,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=120)
        pdf = os.path.join(ALG, name + '.pdf')
        if r.returncode != 0 or not os.path.exists(pdf):
            log = r.stdout.decode('utf-8', 'ignore'); i = log.find('\n!')
            raise RuntimeError('LaTeX failed: %s\n%s' % (name, log[i:i + 600]))
        doc = fitz.open(pdf); p = doc[0]
        p.get_pixmap(matrix=fitz.Matrix(zoom, zoom), alpha=False).save(png)
        with open(szf, 'w') as f:
            f.write('%f %f' % (p.rect.width, p.rect.height))
        doc.close()
        for ext in ('.aux', '.log'):
            try: os.remove(os.path.join(ALG, name + ext))
            except OSError: pass
    w, h = [float(v) for v in open(szf).read().split()]
    return png, w, h


def alg_body(num, title, lines, width_in=5.6):
    """IEEE-style algorithm box: top rule, 'Algorithm N  title', thin rule, numbered algorithmic lines, bottom rule."""
    return (r'\begin{minipage}{%.2fin}\hrule height 0.8pt\vspace{2.5pt}\noindent\textbf{Algorithm %d}\ \ %s\par'
            r'\vspace{2.5pt}\hrule height 0.4pt\vspace{1pt}' % (width_in, num, title) +
            r'\begin{algorithmic}[1]' + '\n' + '\n'.join(lines) + '\n' +
            r'\end{algorithmic}\vspace{1pt}\hrule height 0.8pt\end{minipage}')


def code_body(code, width_in=5.6, title=None):
    t = (r'\noindent{\footnotesize\textbf{%s}}\par\vspace{1pt}' % title) if title else ''
    return r'\begin{minipage}{%.2fin}%s\begin{lstlisting}' % (width_in, t) + '\n' + code.strip('\n') + '\n\end{lstlisting}\end{minipage}'


def _place_box(self, s, png, w, h, x, y, maxw, maxh, alt):
    k = min(maxw / (w / 72), maxh / (h / 72))
    W, H = w / 72 * k, h / 72 * k
    pic = s.shapes.add_picture(png, Inches(x), Inches(y), Inches(W), Inches(H))
    pic._element.nvPicPr.cNvPr.set('descr', alt)
    return W, H, k


def _alg(self, s, name, num, title, lines, x, y, maxw, maxh, width_in=None):
    width_in = width_in or maxw
    png, w, h = _latex_png(name, alg_body(num, title, lines, width_in))
    W, H, k = _place_box(self, s, png, w, h, x, y, maxw, maxh, 'Algorithm %d: %s' % (num, title))
    if k * 10 < 9.0:
        self.issues.append('algorithm %s printed at %.1f pt (< 9 pt)' % (name, k * 10))
    return W, H


def _code(self, s, name, code, x, y, maxw, maxh, title=None, width_in=None):
    width_in = width_in or maxw
    png, w, h = _latex_png(name, code_body(code, width_in, title))
    return _place_box(self, s, png, w, h, x, y, maxw, maxh, 'Code excerpt: ' + (title or name))[:2]


def _lbl(self, s, src, X, Y, sc=1.0, ha='c', va='c'):
    """LaTeX label (MathType after mt_replace) anchored at slide point (X, Y) inches. A label that is only a word
    in \mathrm{...} is not mathematics and becomes a plain Times New Roman text box."""
    m = re.fullmatch(r'\\mathrm\{((?:[A-Za-z]|\\ )+)\}', src)
    if m:
        t = m.group(1).replace('\\ ', ' ')
        W, H = 0.075 * len(t) * sc + 0.1, 0.24 * sc
        x = X - (W / 2 if ha == 'c' else (W if ha == 'r' else 0))
        y = Y - (H / 2 if va == 'c' else (H if va == 'b' else 0))
        self.text(s, x, y, W, H, t, 10.5 * sc, color=INK, font='Times New Roman',
                  align={'c': PP_ALIGN.CENTER, 'r': PP_ALIGN.RIGHT}.get(ha, PP_ALIGN.LEFT), anchor=MSO_ANCHOR.MIDDLE)
        return W, H
    png, ww, hh = tex(src)
    W, H = ww / 72 * sc, hh / 72 * sc
    x = X - (W / 2 if ha == 'c' else (W if ha == 'r' else 0))
    y = Y - (H / 2 if va == 'c' else (H if va == 'b' else 0))
    pic = s.shapes.add_picture(png, Inches(x), Inches(y), Inches(W), Inches(H))
    pic._element.nvPicPr.cNvPr.set('descr', 'LaTeX: ' + src)
    return W, H


def _symtable(self, s, rows, x, y, w, colw=None, size=11, rowh=0.3, sc=1.15, hl=None):
    """Table whose cells written as $...$ are rendered as LaTeX pictures (MathType later) centred in the cell."""
    plain = [[('' if (isinstance(c, str) and len(c) > 1 and c[0] == '$' and c[-1] == '$') else c) for c in r] for r in rows]
    t = self.table(s, plain, x, y, w, colw, size, rowh, hl=hl)
    xs = [x]
    for j in range(len(rows[0])):
        xs.append(xs[-1] + t.columns[j].width / 914400)
    for i, r in enumerate(rows):
        yc = y + rowh * i + rowh / 2
        for j, c in enumerate(r):
            if isinstance(c, str) and len(c) > 1 and c[0] == '$' and c[-1] == '$':
                src = c[1:-1]
                png, ww, hh = tex(src)
                k = min(sc, (rowh * 0.78) / (hh / 72), (xs[j + 1] - xs[j] - 0.1) / (ww / 72))
                _lbl(self, s, src, xs[j] + 0.08, yc, k, ha='l', va='c')
    return t


def _eqn(self, s, src, x, y, w, num=None, scale=1.4, maxh=None):
    """Displayed equation with an IEEE-style number (n) at the right margin. Returns the height used."""
    png, ww, hh = tex(src)
    W, H = ww / 72 * scale, hh / 72 * scale
    lim = w - (0.55 if num else 0)
    if W > lim:
        k = lim / W; W *= k; H *= k
    if maxh and H > maxh:
        k = maxh / H; W *= k; H *= k
    pic = s.shapes.add_picture(png, Inches(x), Inches(y), Inches(W), Inches(H))
    pic._element.nvPicPr.cNvPr.set('descr', 'LaTeX: ' + src)
    if num:
        self.text(s, x + w - 0.5, y + H / 2 - 0.13, 0.5, 0.26, '(%d)' % num, 12, color=INK, font='Times New Roman', align=PP_ALIGN.RIGHT)
    return H


Deck.alg = _alg
Deck.code = _code
Deck.lbl = _lbl
Deck.symtable = _symtable
Deck.eqn = _eqn
