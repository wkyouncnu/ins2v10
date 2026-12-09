# -*- coding: utf-8 -*-
"""Replace every LaTeX equation picture (alt text 'LaTeX: ...') in a deck by the MathType 6 OLE
object made by mt_capture.py. Position and height are kept; width follows the MathType preview.
Usage: python mt_replace.py in.pptx out.pptx"""
import os, sys, io, struct, copy
from pptx import Presentation
from pptx.oxml.ns import qn
from mt_capture import key, OUT   # mt_capture already sets UTF-8 stdout


EQ = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'eq')
EMU_IN = 914400


def emf_size_in(path):
    b = open(path, 'rb').read(40)
    l, t, r, bt = struct.unpack('<iiii', b[24:40])     # rclFrame, 0.01 mm
    return (r - l) / 2540, (bt - t) / 2540


def new_size(pic, k, e):
    """MathType 12 pt equation scaled like the 10 pt LaTeX picture it replaces."""
    w_mt, h_mt = emf_size_in(e)
    try:
        w_pt, h_pt = [float(v) for v in open(os.path.join(EQ, k + '.txt')).read().split()]
        sc = (pic.height / EMU_IN) / (h_pt / 72)
    except Exception:
        sc = (pic.height / EMU_IN) / h_mt * 1.2
    f = sc * 10 / 12
    W, H = w_mt * f, h_mt * f
    wmax = pic.width / EMU_IN * 1.12            # never much wider than the space the layout gave
    if W > wmax:
        H *= wmax / W; W = wmax
    return int(W * EMU_IN), int(H * EMU_IN)


def main(src, dst):
    p = Presentation(src)
    n = miss = 0
    missing = set()
    for s in p.slides:
        for pic in [sh for sh in s.shapes if sh.shape_type == 13]:
            d = pic._element.nvPicPr.cNvPr.get('descr', '')
            if not d.startswith('LaTeX: '):
                continue
            tex = d[7:]
            k = key(tex)
            b, e = os.path.join(OUT, k + '.bin'), os.path.join(OUT, k + '.emf')
            if not (os.path.exists(b) and os.path.exists(e)):
                miss += 1; missing.add(tex); continue
            W, H = new_size(pic, k, e)
            cx = pic.left + pic.width // 2
            small = pic.width < 2.5 * EMU_IN          # labels in diagrams: keep the centre
            left = cx - W // 2 if small else pic.left
            top = pic.top + (pic.height - H) // 2
            gf = s.shapes.add_ole_object(b, 'Equation.DSMT4', left, top, W, H, icon_file=e, icon_width=W, icon_height=H)
            el = gf._element
            ole = el.find('.//' + qn('p:oleObj'))
            if 'showAsIcon' in ole.attrib:
                del ole.attrib['showAsIcon']
            ole.set('name', 'Equation')
            el.find('.//' + qn('p:cNvPr')).set('descr', d)
            el.find('.//' + qn('p:cNvPr')).set('name', 'MathType ' + k)
            pic._element.addprevious(el)          # same z-order as the picture
            pic._element.getparent().remove(pic._element)
            n += 1
    p.save(dst)
    print('replaced', n, 'missing', miss)
    for t in sorted(missing):
        print('  missing:', t[:90])


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
