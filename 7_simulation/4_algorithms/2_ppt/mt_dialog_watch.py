# -*- coding: utf-8 -*-
"""Separate process: close every MathType message box (OK) and log its text.
Started by mt_capture.py; a thread in the same process could not run while the main thread sat in
SendMessageTimeout. Usage: python mt_dialog_watch.py <mathtype_pid> <log_file>"""
import sys, time, win32gui, win32process, win32con

pid, log = int(sys.argv[1]), sys.argv[2]


def text(d):
    parts = []
    try:
        win32gui.EnumChildWindows(d, lambda c, _: parts.append(win32gui.GetWindowText(c)), None)
    except Exception:
        pass
    return ' | '.join(p.replace('\r', ' ').replace('\n', ' ') for p in parts if p.strip())


seen = {}
while True:
    found = []
    def cb(w, _):
        try:
            if win32gui.IsWindowVisible(w) and win32gui.GetClassName(w) == '#32770' \
                    and win32process.GetWindowThreadProcessId(w)[1] == pid:
                found.append(w)
        except Exception:
            pass
        return True
    try:
        win32gui.EnumWindows(cb, None)
    except Exception:
        pass
    for d in found:
        try:
            if seen.get(d, 0) < time.time() - 1:
                with open(log, 'a', encoding='utf-8') as f:
                    f.write('%.2f\t%s: %s\n' % (time.time(), win32gui.GetWindowText(d), text(d)))
                seen[d] = time.time()
            win32gui.PostMessage(d, win32con.WM_COMMAND, win32con.IDOK, 0)
        except Exception:
            pass
    time.sleep(0.1)
