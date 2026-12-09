# -*- coding: utf-8 -*-
"""Render every slide to PNG (and optionally the PDF) with PowerPoint COM.
Only for use when PowerPoint is not open with other files. Usage: py render_slides.py deck.pptx outdir [pdf]"""
import os, sys, win32com.client
src, out = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
os.makedirs(out, exist_ok=True)
app = win32com.client.DispatchEx('PowerPoint.Application')
pres = app.Presentations.Open(src, True, False, False)   # read-only, untitled, no window
try:
    for i in range(1, pres.Slides.Count + 1):
        pres.Slides(i).Export(os.path.join(out, 's%02d.png' % i), 'PNG', 1600, 900)
    if len(sys.argv) > 3:
        pres.SaveAs(os.path.abspath(sys.argv[3]), 32)      # ppSaveAsPDF
finally:
    pres.Close()
    if app.Presentations.Count == 0:
        app.Quit()
print('rendered', pres and out)
