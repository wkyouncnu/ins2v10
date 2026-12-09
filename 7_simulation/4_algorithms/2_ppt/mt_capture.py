# -*- coding: utf-8 -*-
"""Convert LaTeX strings to MathType 6 equations by pasting them into a running MathType window
(MathType translates TeX on paste), then copy the result and build an Equation.DSMT4 OLE file.
Outputs per equation in PPT/eq_mt/<md5[:14]>.bin (OLE), .emf (preview), .mml (MathML check).
Usage: python mt_capture.py [all_equations.tex | list file]   (MathType must be open)."""
import os, sys, time, struct, uuid, hashlib, re, io
import win32clipboard as cb, win32gui, win32con, win32com.client, pythoncom
from win32com import storagecon as SC
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'eq_mt'); os.makedirs(OUT, exist_ok=True)
CF_MTEF = cb.RegisterClipboardFormat('MathType EF')
CF_MML = cb.RegisterClipboardFormat('MathML Presentation')
COPY, PASTE, CLEAR, SELECT_ALL = 504, 505, 506, 513   # MathType 6 Edit menu command IDs
CLSID = uuid.UUID('{0002CE03-0000-0000-C000-000000000046}')


def key(src):
    return hashlib.md5(src.encode('utf-8')).hexdigest()[:14]


def for_mathtype(src):
    """Rewrite constructs the MathType 6 TeX translator does not know."""
    s = src
    while r'\boxed{' in s:                 # no box template in the translator: keep the content
        i = s.index(r'\boxed{'); j = i + 7; d = 1
        while d:
            d += {'{': 1, '}': -1}.get(s[j], 0); j += 1
        s = s[:i] + s[i + 7:j - 1] + s[j:]
    # accent outside a bold group (\dot{\mathbf{x}}) becomes an over-template whose dot floats high
    # and left in MathType; inside the group (\mathbf{\dot{x}}) it is a proper char embellishment
    acc = r'\\(dot|ddot|hat|tilde|bar|vec)\{\\(mathbf|boldsymbol)\s*(?:\{([^{}]*)\}|(\\[A-Za-z]+|[A-Za-z]))\}'
    s = re.sub(acc, lambda m: '\\%s{\\%s{%s}}' % (m.group(2), m.group(1), m.group(3) or m.group(4)), s)
    # leading/trailing spacing: a final "\ " would join the closing $ into "\$", a literal dollar
    s = re.sub(r'^(?:\s|\\[ ,;:]|\\q?quad)+|(?:\s|\\[ ,;:]|\\q?quad)+$', '', s)
    # MathType's "\ " is narrow: "31\ \mathrm{1/s}" reads as "311/s". Double it before a digit unit.
    s = re.sub(r'(\d)\\ \s*\\mathrm\{(\d)', r'\1\\ \\ \\mathrm{\2', s)
    s = re.sub(r'(\d)\\,\s*\\mathrm\{(s|Hz|mm|m|ms)\}', r'\1\\ \\ \\mathrm{\2}', s)   # thin space before a unit
    # bare bars get relation spacing in MathType ("| e |>15"): fence them with \left \right
    s = re.sub(r'\\\|(.+?)\\\|', lambda m: '\\left\\|' + m.group(1) + '\\right\\|', s)
    s = re.sub(r'(?<!\\)\|([^|\\]*(?:\\[^|][^|\\]*)*?)(?<!\\)\|', lambda m: '\\left|' + m.group(1) + '\\right|', s)
    s = re.sub(r'\\(min|max|arg\s*min|arg\s*max)_', r'\\\1\\limits_', s)   # limits below, as in display LaTeX
    s = s.replace(r'\boldsymbol', r'\mathbf').replace(r'\texttt', r'\mathrm').replace(r'\dfrac', r'\frac')
    s = s.replace(r'\!', ' ')            # a space, not '': "\int\!e_h" must not become "\inte_h"
    return '$' + s.strip() + '$'          # delimiters make MathType always treat the paste as TeX


def is_sentence(src):
    """Mostly words (labels, captions): kept as the LaTeX picture, not worth a MathType object."""
    if re.fullmatch(r'\\(?:text|mbox|textrm)\{[^}]*\}', src.strip()):
        return True                        # a plain word such as \text{vehicle}
    words = ' '.join(re.findall(r'\\(?:text|mbox|textrm)\{([^}]*)\}', src))
    return len(re.findall(r'[A-Za-z]{2,}', words)) >= 3


def mml_ok(mml):
    """True when MathType built real math: no TeX left as text, not one big text run."""
    if not mml:
        return False
    head = mml.split(b'<annotation')[0]
    if b'\\' in mml or b'&#x005C;' in mml or b'$' in head or b'&#x0024;' in head:
        return False
    body = mml.split(b'<annotation')[0]
    tags = set(re.findall(rb'<(m[a-z]+)', body)) - {b'math', b'mrow', b'semantics', b'mstyle'}
    return tags != {b'mtext'}


def mt_window():
    hs = []
    win32gui.EnumWindows(lambda h, _: hs.append(h) if win32gui.GetWindowText(h).startswith('MathType -') and win32gui.IsWindowVisible(h) else None, None)
    if not hs:
        raise SystemExit('MathType window not found: open MathType first')
    return hs[0]


SH = win32com.client.Dispatch('WScript.Shell')


def focus(h):
    for _ in range(10):
        if win32gui.GetForegroundWindow() == h:
            return True
        try:
            SH.SendKeys('%')          # lets SetForegroundWindow pass the foreground lock
            win32gui.ShowWindow(h, win32con.SW_RESTORE)
            win32gui.SetForegroundWindow(h)
        except Exception:
            pass
        time.sleep(0.15)
    return win32gui.GetForegroundWindow() == h


def set_text(t):
    for _ in range(20):
        try:
            cb.OpenClipboard(); cb.EmptyClipboard(); cb.SetClipboardText(t, win32con.CF_UNICODETEXT); cb.CloseClipboard(); return
        except Exception:
            time.sleep(0.1)
    raise RuntimeError('clipboard busy')


def get(fmt):
    for _ in range(20):
        try:
            cb.OpenClipboard()
            try:
                return cb.GetClipboardData(fmt) if cb.IsClipboardFormatAvailable(fmt) else None
            finally:
                cb.CloseClipboard()
        except Exception:
            time.sleep(0.1)
    return None


def ole_bin(mtef, path):
    def lpstr(s):
        b = s.encode('ascii') + b'\0'
        return struct.pack('<I', len(b)) + b
    compobj = struct.pack('<HHIi', 1, 0xFFFE, 0x00000A03, -1) + CLSID.bytes_le + lpstr('MathType 6.0 Equation') + lpstr('MathType EF') + lpstr('Equation.DSMT4') + struct.pack('<IIII', 0x71B239F4, 0, 0, 0)
    ole = struct.pack('<IIIII', 0x02000001, 0, 0, 0, 0)
    native = struct.pack('<HIHIIIII', 28, 0x00020000, CF_MTEF, len(mtef), 0, 0, 0, 0) + mtef
    mode = SC.STGM_CREATE | SC.STGM_READWRITE | SC.STGM_SHARE_EXCLUSIVE
    stg = pythoncom.StgCreateDocfile(path, mode, 0)
    stg.SetClass(pythoncom.MakeIID(str(CLSID).join('{}')))
    for name, data in (('\x01CompObj', compobj), ('\x01Ole', ole), ('\x03ObjInfo', b'\x00\x00\x03\x00\x04\x00'), ('Equation Native', native)):
        st = stg.CreateStream(name, SC.STGM_CREATE | SC.STGM_WRITE | SC.STGM_SHARE_EXCLUSIVE, 0, 0)
        st.Write(data); st = None
    stg.Commit(0); stg = None


import threading, win32process
DIALOGS = []          # (time, text) of every MathType message box closed by the watcher


def _dialog_text(d):
    parts = []
    win32gui.EnumChildWindows(d, lambda c, _: parts.append(win32gui.GetWindowText(c)), None)
    return ' | '.join(p for p in parts if p.strip())


def watch_dialogs(h, stop):
    """MathType raises modal boxes ("Can't delete this line", MathML translator errors) that block
    SendMessage. Close them (OK / Enter) and log their text, as the user asked: click through warnings."""
    _, pid = win32process.GetWindowThreadProcessId(h)
    while not stop.is_set():
        try:                     # never let one vanished window kill the watcher (it did once)
            found = []
            def cb_(w, _):
                try:
                    if win32gui.IsWindowVisible(w) and win32gui.GetClassName(w) == '#32770':
                        if win32process.GetWindowThreadProcessId(w)[1] == pid:
                            found.append(w)
                except Exception:
                    pass
                return True
            win32gui.EnumWindows(cb_, None)
            for d in found:
                try:
                    DIALOGS.append((time.time(), win32gui.GetWindowText(d) + ': ' + _dialog_text(d)))
                except Exception:
                    DIALOGS.append((time.time(), '?'))
                win32gui.PostMessage(d, win32con.WM_COMMAND, win32con.IDOK, 0)
        except Exception:
            pass
        time.sleep(0.15)


def send_cmd(h, i):
    """Menu command with a timeout, so a modal box can never hang the run."""
    try:
        win32gui.SendMessageTimeout(h, win32con.WM_COMMAND, i, 0, win32con.SMTO_NORMAL, 10000)
    except Exception:
        pass


def mtef_has_tex(mtef):
    """Fallback check when MathType gives no MathML: an untranslated paste keeps '\\' and '$'
    as 16-bit character codes in the MTEF char records."""
    return b'\x5c\x00' in mtef or b'$\x00' in mtef


# lowercase only: LaTeX \boldsymbol keeps uppercase Greek (Theta) upright, like MathType's Vector style
GREEK = set(range(0x03B1, 0x03CA)) | {0x03D1, 0x03D5, 0x03D6, 0x03F5, 0x03F1}
VEC, USER2, SYM = 0x87, 0x8A, 0x86   # MTEF typeface bytes: Vector-Matrix, User 2, Symbol styles


def bold_italic_greek(mtef):
    """Patch MathType's MTEF after the TeX translation. CHAR record = 02 <opts> <typeface> <mtcode16>.
    1) LaTeX writes \\boldsymbol{\\nu} bold ITALIC; MathType's Vector style is bold upright, so a bold
       nu looks like a bold v. Lowercase Greek moves to User 2 (registry: Symbol,B,I while converting).
    2) \\cdot comes in as U+00B7 in a Times style; on this Korean-locale PC GDI draws it in an ANSI run
       where 0xB7 is a DBCS lead byte, so it prints '?' next to ')' or a subscript. Use Symbol U+22C5."""
    b = bytearray(mtef); n = 0
    for i in range(len(b) - 4):
        if b[i] != 0x02:
            continue
        code = b[i + 3] | b[i + 4] << 8
        if b[i + 2] == VEC and code in GREEK:
            b[i + 2] = USER2; n += 1
        elif 0x81 <= b[i + 2] <= 0x83 and code == 0x00B7:
            b[i + 2] = SYM; b[i + 3:i + 5] = b'\xc5\x22'; n += 1
    return bytes(b), n


LAST = [None]       # MTEF of the previous equation
SENTINEL = [None]   # MTEF of a marker equation pasted before every real one (stale-copy guard)


def prime(h):
    """local copy: a MathType started without ever being activated ignores Paste (no insertion point).
    Synthetic activation messages give it one without touching the real foreground window."""
    import ctypes
    u = ctypes.windll.user32
    u.SendMessageW(h, win32con.WM_NCACTIVATE, 1, 0)
    u.SendMessageW(h, win32con.WM_ACTIVATE, 1, 0)
    u.SendMessageW(h, win32con.WM_SETFOCUS, 0, 0)


def paste_copy(h, payload, fmt, wait):
    cmd = lambda i: send_cmd(h, i)
    prime(h)
    for _ in range(20):
        try:
            cb.OpenClipboard(); cb.EmptyClipboard(); cb.SetClipboardData(fmt, payload); cb.CloseClipboard(); break
        except Exception:
            time.sleep(0.1)
    cmd(SELECT_ALL); cmd(PASTE); time.sleep(wait)
    set_text('__empty__')
    cmd(SELECT_ALL); cmd(COPY)
    mtef = None
    for _ in range(30):
        time.sleep(0.1)
        mtef = get(CF_MTEF)
        if mtef: break
    return mtef


def sentinel(h):
    if SENTINEL[0] is None:
        SENTINEL[0] = paste_copy(h, '$\\mathrm{QZQ}$', win32con.CF_UNICODETEXT, 0.5)
    return SENTINEL[0]


def convert(src, h, force=False):
    for attempt in range(4):
        r = _convert(src, h, force, wait=0.3 + 0.4 * attempt)
        if r == 'ok' or r == 'cached' or r.startswith('skipped'):
            return r if attempt == 0 else r + ' (retry %d)' % attempt
    return r


def _convert(src, h, force=False, wait=0.3):
    k = key(src)
    b = os.path.join(OUT, k + '.bin')
    m = os.path.join(OUT, k + '.mml')
    if is_sentence(src):
        if os.path.exists(b): os.replace(b, b + '.unused')
        return 'skipped (sentence, stays LaTeX picture)'
    if os.path.exists(b) and not force and os.path.exists(m) and mml_ok(open(m, 'rb').read()):
        return 'cached'
    # Menu commands sent to the MathType window itself: no keystrokes, works while the user types elsewhere.
    # No CLEAR: on an empty document it pops a modal "Can't delete this line" that blocks SendMessage.
    # Paste replaces the selection anyway. A marker equation goes in first: if the real paste is
    # dropped, the copy returns the marker (not the previous equation, which once slipped through).
    sent = sentinel(h)
    paste_copy(h, '$\\mathrm{QZQ}$', win32con.CF_UNICODETEXT, 0.2)
    mtef = paste_copy(h, for_mathtype(src), win32con.CF_UNICODETEXT, wait)
    if not mtef:
        return 'FAIL no MathType data'
    if mtef == sent or mtef == LAST[0]:
        return 'STALE (paste dropped)'
    patched, n = bold_italic_greek(mtef)
    if n:   # paste the patched MTEF back so the preview (EMF) and MathML match the stored object
        mtef2 = paste_copy(h, patched, CF_MTEF, wait)
        if not mtef2 or bold_italic_greek(mtef2)[1]:     # MathType must keep every patched char
            return 'FAIL greek patch'
        mtef = mtef2
    LAST[0] = mtef
    mml = get(CF_MML) or b''
    emf = get(win32con.CF_ENHMETAFILE)
    if isinstance(mml, str): mml = mml.encode('utf-8')
    if mml.strip():
        ok = mml_ok(mml)
    else:   # MathML translator refused a symbol (e.g. U+2016 for \|): judge from the MTEF itself
        ok = not mtef_has_tex(mtef)
        mml = b'<!-- no MathML from MathType; MTEF checked: no TeX characters left -->'
    with open(m, 'wb') as f: f.write(mml)
    if not ok:
        if os.path.exists(b): os.replace(b, b + '.bad')     # never used by mt_replace
        return 'UNTRANSLATED'
    if emf:
        with open(os.path.join(OUT, k + '.emf'), 'wb') as f: f.write(emf)
    with open(os.path.join(OUT, k + '.mtef'), 'wb') as f: f.write(mtef)
    ole_bin(mtef, b)
    return 'ok'


def load(path):
    t = open(path, encoding='utf-8').read()
    return [m.strip() for m in re.findall(r'\\\[(.*?)\\\]', t, re.S)]


if __name__ == '__main__':
    srcs = load(sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, 'all_equations.tex'))
    force = '--force' in sys.argv
    h = mt_window()
    # dialog closer in its own process (a thread could not run while SendMessageTimeout held the GIL)
    import subprocess
    QA = os.path.join(HERE, '_qa_eq'); os.makedirs(QA, exist_ok=True)
    dlog = os.path.join(QA, 'dialogs_log.txt'); plog = os.path.join(QA, 'convert_log.txt')
    open(dlog, 'w').close()
    watcher = subprocess.Popen([sys.executable, os.path.join(HERE, 'mt_dialog_watch.py'),
                                str(win32process.GetWindowThreadProcessId(h)[1]), dlog])
    bad = []
    try:
        with open(plog, 'w', encoding='utf-8') as P:
            for i, s in enumerate(srcs, 1):
                t0 = time.time()
                r = convert(s, h, force)
                if not (r.startswith('ok') or r.startswith('cached') or r.startswith('skipped')):
                    bad.append((key(s), r, s))
                line = '%d/%d %.1fs %s %s' % (i, len(srcs), time.time() - t0, r, s[:70])
                print(line); P.write(line + '\n'); P.flush()
            P.write('failed %d\n' % len(bad))
            for b in bad:
                P.write('  %r\n' % (b,))
    finally:
        watcher.kill()
    print('dialogs closed', sum(1 for _ in open(dlog, encoding='utf-8')))
    print('failed', len(bad))
    for b in bad:
        print(' ', b)

