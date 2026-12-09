# -*- coding: utf-8 -*-
"""QA: every distinct LaTeX source must have its own MTEF (stale-copy guard) and a MathML that passes.
Usage: py qa_unique.py [all_equations.tex]"""
import os, sys, hashlib
from mt_capture import load, key, is_sentence, mml_ok, OUT, HERE

srcs = load(sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, 'all_equations.tex'))
seen, dup, fail, sent, conv = {}, [], [], [], 0
for s in dict.fromkeys(srcs):
    k = key(s)
    if is_sentence(s):
        sent.append(s); continue
    m, f = os.path.join(OUT, k + '.mml'), os.path.join(OUT, k + '.mtef')
    if not (os.path.exists(f) and os.path.exists(m) and os.path.exists(os.path.join(OUT, k + '.bin')) and mml_ok(open(m, 'rb').read())):
        fail.append(s); continue
    conv += 1
    h = hashlib.md5(open(f, 'rb').read()).hexdigest()
    if h in seen:
        dup.append((seen[h][:50], s[:50]))
    seen[h] = s
print('distinct sources', len(dict.fromkeys(srcs)), 'converted', conv, 'unique MTEF', len(seen), 'sentence (LaTeX picture)', len(sent), 'failed', len(fail))
for d in dup:
    print('  DUPLICATE MTEF:', d)
for f in fail:
    print('  FAILED:', f[:90])
for t in sent:
    print('  sentence:', t[:90])
