# -*- coding: utf-8 -*-
"""Render EMF bytes to a PIL image at any size with Windows GDI (Pillow ignores dpi for EMF)."""
import ctypes, struct
from ctypes import wintypes as W
from PIL import Image

gdi, user = ctypes.windll.gdi32, ctypes.windll.user32
gdi.SetEnhMetaFileBits.restype = W.HANDLE
gdi.SetEnhMetaFileBits.argtypes = [W.UINT, ctypes.c_char_p]
gdi.CreateCompatibleDC.restype = W.HDC
gdi.CreateCompatibleDC.argtypes = [W.HDC]
gdi.CreateDIBSection.restype = W.HBITMAP
gdi.CreateDIBSection.argtypes = [W.HDC, ctypes.c_void_p, W.UINT, ctypes.POINTER(ctypes.c_void_p), W.HANDLE, W.DWORD]
gdi.SelectObject.restype = W.HGDIOBJ
gdi.SelectObject.argtypes = [W.HDC, W.HGDIOBJ]
gdi.PlayEnhMetaFile.argtypes = [W.HDC, W.HANDLE, ctypes.POINTER(W.RECT)]
gdi.DeleteEnhMetaFile.argtypes = [W.HANDLE]
gdi.DeleteObject.argtypes = [W.HGDIOBJ]
gdi.DeleteDC.argtypes = [W.HDC]
gdi.PatBlt.argtypes = [W.HDC, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, W.DWORD]


def emf_frame_mm(emf):
    """rclFrame of the EMF header, in mm."""
    l, t, r, b = struct.unpack_from('<4i', emf, 24)
    return (r - l) / 100.0, (b - t) / 100.0


def render(emf, px_per_mm=12.0):
    wmm, hmm = emf_frame_mm(emf)
    w, h = max(1, int(wmm * px_per_mm)), max(1, int(hmm * px_per_mm))
    hemf = gdi.SetEnhMetaFileBits(len(emf), emf)
    dc = gdi.CreateCompatibleDC(None)
    bmi = struct.pack('<IiiHHIIiiII', 40, w, -h, 1, 32, 0, 0, 0, 0, 0, 0)
    bits = ctypes.c_void_p()
    bmp = gdi.CreateDIBSection(dc, bmi, 0, ctypes.byref(bits), None, 0)
    old = gdi.SelectObject(dc, bmp)
    gdi.PatBlt(dc, 0, 0, w, h, 0x00FF0062)          # WHITENESS
    gdi.PlayEnhMetaFile(dc, hemf, ctypes.byref(W.RECT(0, 0, w, h)))
    buf = ctypes.string_at(bits, w * h * 4)
    im = Image.frombuffer('RGBA', (w, h), buf, 'raw', 'BGRA', 0, 1).convert('RGB')
    gdi.SelectObject(dc, old); gdi.DeleteObject(bmp); gdi.DeleteDC(dc); gdi.DeleteEnhMetaFile(hemf)
    return im
