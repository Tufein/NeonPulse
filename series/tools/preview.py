#!/usr/bin/env python3
"""Draws previews of the series faces without the Connect IQ SDK.

A small Python copy of each FaceView.mc layout (same design units, same angles) on a
fake Dc built on Pillow, with fixed sample data. Use it for store images and quick
layout checks; the simulator stays the real reference.

Usage:
  python3 series/tools/preview.py OUTDIR                 store set for every face
  python3 series/tools/preview.py OUTDIR --size 390      one 390px screenshot per face
"""
import argparse
import math
import os

from PIL import Image, ImageDraw, ImageFont

BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
REG = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
for cand in ("/System/Library/Fonts/Supplemental/Arial Narrow Bold.ttf",):
    if os.path.exists(cand):
        BOLD = cand

PALETTE = [0xFFFFFF, 0x00E5A0, 0xFF3B5C, 0xFFB000, 0x2FA8FF, 0xFF4FA3, 0xB070FF, 0xFF7A1A, 0xFFE000, 0x808890]
SS = 3  # supersampling

# Sample data shown on every preview.
DATA = {
    "time": (10, 8, 36), "date": "TUE 24 NOV", "day": "TUE", "dayn": 24, "batt": 82,
    "sun": (8.2, 16.72), "now": 10.13, "epoch": 1795511280,  # 2026-11-24 10:08 local
}
FIELDS = {
    0: (-1.0, "", ""), 1: (0.82, "82%", "BATT"), 2: (0.16, "64", "BPM"), 3: (0.65, "6512", "STEPS"),
    4: (0.74, "1840", "KCAL"), 5: (0.8, "34", "ACTIVE"), 6: (0.72, "72", "ENERGY"), 7: (0.6, "6", "FLOORS"),
    8: (0.52, "5.2", "KM"), 9: (0.28, "28", "STRESS"), 10: (-1.0, "412", "ALT M"), 11: (-1.0, "7°", "TEMP"),
    12: (-1.0, "3", "ALERTS"), 13: (-1.0, "16:43", "SUNSET"),
}


def rgb(c):
    return ((c >> 16) & 255, (c >> 8) & 255, c & 255)


def dim(c, f):
    r, g, b = rgb(c)
    return (int(r * f) << 16) | (int(g * f) << 8) | int(b * f)


class Dc:
    """The parts of Toybox.Graphics.Dc the faces use, in device pixels."""

    def __init__(self, w, h, bg):
        self.w, self.h = w, h
        self.img = Image.new("RGB", (w * SS, h * SS), rgb(bg))
        self.d = ImageDraw.Draw(self.img)
        self.col = rgb(0xFFFFFF)
        self.pen = 1

    def setColor(self, c):
        self.col = rgb(c)

    def setPenWidth(self, p):
        self.pen = max(1, p)

    def fillRectangle(self, x, y, w, h):
        if w > 0 and h > 0:
            self.d.rectangle([x * SS, y * SS, (x + w) * SS - 1, (y + h) * SS - 1], fill=self.col)

    def fillRoundedRectangle(self, x, y, w, h, r):
        if w > 0 and h > 0:
            self.d.rounded_rectangle([x * SS, y * SS, (x + w) * SS, (y + h) * SS], radius=max(0, r * SS), fill=self.col)

    def drawRoundedRectangle(self, x, y, w, h, r):
        self.d.rounded_rectangle([x * SS, y * SS, (x + w) * SS, (y + h) * SS], radius=r * SS, outline=self.col, width=SS)

    def fillCircle(self, x, y, r):
        self.d.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS], fill=self.col)

    def drawCircle(self, x, y, r):
        R = r + self.pen / 2
        self.d.ellipse([(x - R) * SS, (y - R) * SS, (x + R) * SS, (y + R) * SS], outline=self.col, width=self.pen * SS)

    def drawArc(self, x, y, r, clockwise, a, b):
        """Garmin angles: degrees counter-clockwise from 3 o'clock."""
        R = r + self.pen / 2
        box = [(x - R) * SS, (y - R) * SS, (x + R) * SS, (y + R) * SS]
        start, end = (-a, -b) if clockwise else (-b, -a)
        self.d.arc(box, start % 360, end % 360, fill=self.col, width=self.pen * SS)

    def drawLine(self, x1, y1, x2, y2):
        self.d.line([x1 * SS, y1 * SS, x2 * SS, y2 * SS], fill=self.col, width=self.pen * SS)

    def fillPolygon(self, pts):
        self.d.polygon([(x * SS, y * SS) for x, y in pts], fill=self.col)

    def _font(self, font):
        bold, size = font
        return ImageFont.truetype(BOLD if bold else REG, max(6, int(size * SS * (0.84 if bold else 0.9))))

    def drawText(self, x, y, font, text, center_v=True, just="c"):
        anchor = {"c": "mm", "l": "lm", "r": "rm"}[just] if center_v else "mt"
        self.d.text((x * SS, y * SS), text, font=self._font(font), fill=self.col, anchor=anchor)

    def textWidth(self, text, font):
        return int(self.d.textlength(text, font=self._font(font)) / SS)

    def fillEllipse(self, x, y, a, b):
        self.d.ellipse([(x - a) * SS, (y - b) * SS, (x + a) * SS, (y + b) * SS], fill=self.col)

    def fillCircleClipped(self, x, y, r, clip):
        """fillCircle inside clip = (x, y, w, h), like Dc.setClip + fillCircle."""
        layer = Image.new("L", self.img.size, 0)
        ImageDraw.Draw(layer).ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS], fill=255)
        box = Image.new("L", self.img.size, 0)
        cx, cy, cw, ch = clip
        ImageDraw.Draw(box).rectangle([cx * SS, cy * SS, (cx + cw) * SS - 1, (cy + ch) * SS - 1], fill=255)
        from PIL import ImageChops
        self.img.paste(self.col, mask=ImageChops.multiply(layer, box))

    def drawEllipse(self, x, y, a, b):
        self.d.ellipse([(x - a) * SS, (y - b) * SS, (x + a) * SS, (y + b) * SS], outline=self.col, width=self.pen * SS)

    def clipped(self, clip, fn):
        """Runs fn() with drawing limited to clip = (x, y, w, h), like Dc.setClip."""
        old = self.img.copy()
        fn()
        cx, cy, cw, ch = clip
        mask = Image.new("L", self.img.size, 0)
        ImageDraw.Draw(mask).rectangle([cx * SS, cy * SS, (cx + cw) * SS - 1, (cy + ch) * SS - 1], fill=255)
        self.img = Image.composite(self.img, old, mask)
        self.d = ImageDraw.Draw(self.img)

    def image(self, round_):
        out = self.img.resize((self.w, self.h), Image.LANCZOS)
        if round_:
            mask = Image.new("L", (self.w * SS, self.h * SS), 0)
            ImageDraw.Draw(mask).ellipse([0, 0, self.w * SS - 1, self.h * SS - 1], fill=255)
            bg = Image.new("RGB", out.size, (0, 0, 0))
            out = Image.composite(out, bg, mask.resize(out.size, Image.LANCZOS))
        return out


class Screen:
    def __init__(self, w, h):
        self.w, self.h, self.cx, self.cy = w, h, w // 2, h // 2
        m = min(w, h)
        self.r, self.s = m // 2, m / 454.0
        self.round = w == h

    def n(self, v):
        return int(v * self.s)

    def half_width(self, dy):
        if not self.round:
            return self.cx
        d = dy * self.s
        return 0 if d * d >= self.r * self.r else int(math.sqrt(self.r * self.r - d * d))

    def font(self, bold, size):
        return (bold, size * self.s)


def px(cx, deg, r):
    return cx + math.cos(math.radians(deg)) * r


def py(cy, deg, r):
    return cy - math.sin(math.radians(deg)) * r


def arc_cw(dc, cx, cy, r, start, sweep):
    if sweep <= 0:
        return
    if sweep >= 360:
        dc.drawCircle(cx, cy, r)
        return
    dc.drawArc(cx, cy, r, True, start % 360, (start - sweep) % 360)


def hm(cfg):
    h, m, s = DATA["time"]
    return "%d:%02d" % (h, m)


# ---- Bitlevel --------------------------------------------------------------------

PIX_CHARS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ:%-/. "
PIX_BITS = [31599, 11415, 29671, 29647, 23497, 31183, 31215, 29266, 31727, 31695, 11245, 27566, 14627, 27502, 31143,
            31140, 14699, 23533, 29847, 4714, 23469, 18727, 24557, 27501, 11114, 27556, 11123, 27565, 14478, 29842,
            23407, 23402, 23549, 23213, 23186, 29351, 1040, 21157, 448, 4772, 2, 0]
HEART = [54, 127, 127, 62, 28, 8]


def pixel_text(dc, x, y, text, p):
    w = len(text) * 4 * p - p
    cx = x - w // 2
    for ch in text.upper():
        i = PIX_CHARS.find(ch)
        if i >= 0:
            bits = PIX_BITS[i]
            for row in range(5):
                for col in range(3):
                    if (bits >> (14 - row * 3 - col)) & 1:
                        dc.fillRectangle(cx + col * p, y + row * p, p, p)
        cx += 4 * p


def bitlevel(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    accent, heart_col = PALETTE[cfg.get("AccentColor", 1)], PALETTE[cfg.get("HeartColor", 2)]
    x0, y0 = cx - sc.n(227), cy - sc.n(227)
    stars = [70, 150, 120, 95, 330, 90, 390, 160, 250, 40, 175, 60, 300, 135, 95, 230, 365, 240]
    star = max(2, sc.n(4))
    dc.setColor(0x6A7090)
    for i in range(0, len(stars), 2):
        dc.fillRectangle(x0 + sc.n(stars[i]), y0 + sc.n(stars[i + 1]), star, star)
    hp = max(2, sc.n(4))
    full = (DATA["batt"] + 10) // 20
    step = hp * 9
    hx, hy = cx - (5 * step - 2 * hp) // 2, y0 + sc.n(58)
    for i in range(5):
        dc.setColor(heart_col if i < full else 0x3A3A48)
        for row in range(6):
            for col in range(7):
                if (HEART[row] >> (6 - col)) & 1:
                    dc.fillRectangle(hx + i * step + col * hp, hy + row * hp, hp, hp)
    tp = max(2, sc.n(4))
    dc.setColor(0xC8CCE0)
    pixel_text(dc, cx, cy - sc.n(100), DATA["date"], tp)
    dc.setColor(0xFFFFFF)
    pixel_text(dc, cx, cy - sc.n(62), hm(cfg), max(4, sc.n(16)))
    f = FIELDS[cfg.get("XpField", 3)]
    sp = max(2, sc.n(3))
    dc.setColor(accent)
    pixel_text(dc, cx, cy + sc.n(34), "XP " + f[1], sp)
    bw, bh = sc.n(240), sc.n(22)
    bx, by = cx - bw // 2, cy + sc.n(58)
    dc.setColor(0xC8CCE0)
    dc.fillRectangle(bx, by, bw, bh)
    dc.setColor(0)
    dc.fillRectangle(bx + sp, by + sp, bw - 2 * sp, bh - 2 * sp)
    inner = bw - 4 * sp
    blocks = int(max(0.0, f[0]) * (inner // (2 * sp)))
    dc.setColor(accent)
    for i in range(blocks):
        dc.fillRectangle(bx + 2 * sp + i * 2 * sp, by + 2 * sp, sp + sp // 2, bh - 4 * sp)
    f1, f2 = FIELDS[cfg.get("Field1", 2)], FIELDS[cfg.get("Field2", 6)]
    dc.setColor(0xC8CCE0)
    pixel_text(dc, cx - sc.n(82), cy + sc.n(104), f1[1] + " " + f1[2], sp)
    pixel_text(dc, cx + sc.n(82), cy + sc.n(104), f2[1] + " " + f2[2], sp)
    top, grass, brick = cy + sc.n(150), sc.n(12), max(6, sc.n(24))
    dc.setColor(0x7A4A21)
    dc.fillRectangle(0, top + grass, sc.w, sc.h - top - grass)
    dc.setColor(0x4E2E12)
    row, y = 0, top + grass
    while y < sc.h:
        dc.fillRectangle(0, y, sc.w, 2)
        for x in range(0 if row % 2 == 0 else brick, sc.w, brick * 2):
            dc.fillRectangle(x, y, 2, brick)
        row, y = row + 1, y + brick
    dc.setColor(0x3CB043)
    dc.fillRectangle(0, top, sc.w, grass)
    dc.setColor(0x2A8A30)
    for x in range(0, sc.w, grass * 2):
        dc.fillRectangle(x, top + grass - grass // 3, grass, grass // 3)


# ---- Ridgeline -------------------------------------------------------------------

BACK = [-240, 105, -185, 65, -140, 87, -95, 30, -55, 65, -10, 17, 40, 75, 85, 40, 135, 80, 180, 50, 240, 95]
FRONT = [-240, 145, -190, 120, -135, 137, -70, 105, -20, 127, 35, 101, 95, 131, 150, 111, 240, 143]


def ridgeline(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    accent = PALETTE[cfg.get("AccentColor", 3)]
    bg = 0x0A1028 if cfg.get("Sky", 0) == 1 else 0
    dc.setColor(0x9AA0AA)
    dc.drawText(cx, cy - sc.n(196), sc.font(True, 22), "%d%%" % DATA["batt"])
    dc.setColor(accent)
    dc.drawText(cx, cy - sc.n(160), sc.font(True, 28), DATA["date"])
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy - sc.n(92), sc.font(True, 118), hm(cfg))
    rise, set_ = DATA["sun"]
    now = DATA["now"]
    frac = (now - rise) / (set_ - rise)
    dc.setColor(0x3A4050)
    for i in range(21):
        f = i / 20.0
        dc.fillCircle(cx + sc.n(-190 + 380 * f), cy + sc.n(55 - math.sin(math.pi * f) * 70), max(1, sc.n(2)))
    x, y, r = cx + sc.n(-190 + 380 * frac), cy + sc.n(55 - math.sin(math.pi * frac) * 70), sc.n(16)
    dc.setColor(dim(0xFFB000, 0.3))
    dc.fillCircle(x, y, r + sc.n(8))
    dc.setColor(0xFFC830)
    dc.fillCircle(x, y, r)

    def poly(pts):
        out = [(cx + sc.n(pts[i]), cy + sc.n(pts[i + 1])) for i in range(0, len(pts), 2)]
        return out + [(cx + sc.n(240), sc.h), (cx - sc.n(240), sc.h)]

    def outline(pts):
        for i in range(0, len(pts) - 3, 2):
            dc.drawLine(cx + sc.n(pts[i]), cy + sc.n(pts[i + 1]), cx + sc.n(pts[i + 2]), cy + sc.n(pts[i + 3]))

    dc.setColor(dim(accent, 0.22))
    dc.fillPolygon(poly(BACK))
    dc.setColor(dim(accent, 0.7))
    dc.setPenWidth(max(1, sc.n(3)))
    outline(BACK)
    dc.setColor(0x10141A)
    dc.fillPolygon(poly(FRONT))
    dc.setColor(accent)
    outline(FRONT)
    dc.setPenWidth(1)
    for i, (k, d) in enumerate([("Field1", 10), ("Field2", 13), ("Field3", 11)]):
        m = FIELDS[cfg.get(k, d)]
        x = cx + sc.n((i - 1) * 100)
        dc.setColor(0xFFFFFF)
        dc.drawText(x, cy + sc.n(158), sc.font(True, 32), m[1])
        dc.setColor(0x9AA0AA)
        dc.drawText(x, cy + sc.n(186), sc.font(False, 17), m[2])
    return bg


# ---- Meridian Chrono ----------------------------------------------------------

def hand(dc, sc, deg, length, tail, width):
    a = math.radians(deg)
    dx, dy = math.sin(a), -math.cos(a)
    L, B, W = sc.n(length), sc.n(tail), max(1.0, sc.n(width) / 2.0)
    cx, cy = sc.cx, sc.cy
    dc.fillPolygon([
        (cx - dx * B - dy * W, cy - dy * B + dx * W),
        (cx + dx * L * 0.88 - dy * W * 0.6, cy + dy * L * 0.88 + dx * W * 0.6),
        (cx + dx * L, cy + dy * L),
        (cx + dx * L * 0.88 + dy * W * 0.6, cy + dy * L * 0.88 - dx * W * 0.6),
        (cx - dx * B + dy * W, cy - dy * B - dx * W)])


def meridian(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    accent = PALETTE[cfg.get("AccentColor", 7)]
    bg = [0x000000, 0x0B1A2E, 0x1A1410, 0x0E1116][cfg.get("DialColor", 0)]
    for i in range(60):
        deg = 90 - i * 6
        major = i % 5 == 0
        if major and i == 0:
            continue
        dc.setColor(0xD0D4DA if major else 0x6A707A)
        dc.setPenWidth(max(2, sc.n(7)) if major else max(1, sc.n(2)))
        inner = 192 if major else 212
        dc.drawLine(px(cx, deg, sc.n(inner)), py(cy, deg, sc.n(inner)), px(cx, deg, sc.n(222)), py(cy, deg, sc.n(222)))
    dc.setPenWidth(1)
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy - sc.n(168), sc.font(True, 40), "12")
    bw, bh = sc.n(96), sc.n(30)
    dc.setColor(0x2A2E36)
    dc.fillRoundedRectangle(cx - bw // 2, cy - sc.n(120) - bh // 2, bw, bh, sc.n(6))
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy - sc.n(120), sc.font(True, 22), "%s %d" % (DATA["day"], DATA["dayn"]))
    for (k, d), (ox, oy) in zip([("Field1", 1), ("Field2", 3), ("Field3", 2)], [(-112, 8), (112, 8), (0, 118)]):
        m = FIELDS[cfg.get(k, d)]
        x, y, r = cx + sc.n(ox), cy + sc.n(oy), sc.n(50)
        dc.setPenWidth(max(2, sc.n(6)))
        dc.setColor(0x2A2E36)
        dc.drawCircle(x, y, r)
        if m[0] > 0:
            dc.setColor(accent)
            arc_cw(dc, x, y, r, 90, int(m[0] * 360))
        dc.setPenWidth(1)
        dc.setColor(0xFFFFFF)
        dc.drawText(x, y - sc.n(6), sc.font(True, 26), m[1])
        dc.setColor(0x9AA0AA)
        dc.drawText(x, y + sc.n(20), sc.font(False, 14), m[2])
    h, mi, s = DATA["time"]
    hd, md = ((h % 12) + mi / 60.0) * 30.0, (mi + s / 60.0) * 6.0
    dc.setColor(0xFFFFFF)
    hand(dc, sc, hd, 128, 22, 16)
    hand(dc, sc, md, 196, 26, 12)
    dc.setColor(accent)
    hand(dc, sc, hd, 100, -30, 4)
    a = math.radians(s * 6.0)
    dx, dy = math.sin(a), -math.cos(a)
    dc.setPenWidth(max(1, sc.n(3)))
    dc.drawLine(cx - dx * sc.n(40), cy - dy * sc.n(40), cx + dx * sc.n(206), cy + dy * sc.n(206))
    dc.setPenWidth(1)
    dc.fillCircle(cx - dx * sc.n(40), cy - dy * sc.n(40), sc.n(7))
    dc.setColor(0xFFFFFF)
    dc.fillCircle(cx, cy, sc.n(11))
    dc.setColor(accent)
    dc.fillCircle(cx, cy, sc.n(5))
    return bg


# ---- Stacked Hours ---------------------------------------------------------------

def stacked(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    accent, min_col = PALETTE[cfg.get("AccentColor", 4)], PALETTE[cfg.get("MinuteColor", 0)]
    h, m, s = DATA["time"]
    dx = cx - sc.n(40)
    dc.setColor(accent)
    dc.drawText(dx, cy - sc.n(80), sc.font(True, 176), "%02d" % h)
    dc.setColor(min_col)
    dc.drawText(dx, cy + sc.n(80), sc.font(True, 176), "%02d" % m)
    col = cx + sc.n(124)
    dc.setColor(accent)
    dc.drawText(col, cy - sc.n(96), sc.font(True, 24), DATA["day"])
    dc.setColor(0xFFFFFF)
    dc.drawText(col, cy - sc.n(58), sc.font(True, 48), str(DATA["dayn"]))
    dc.setColor(0x3A3E46)
    dc.fillRectangle(col - sc.n(28), cy - sc.n(24), sc.n(56), max(1, sc.n(3)))
    f1, f2 = FIELDS[cfg.get("Field1", 3)], FIELDS[cfg.get("Field2", 2)]
    dc.setColor(0xFFFFFF)
    dc.drawText(col, cy + sc.n(10), sc.font(True, 30), f1[1])
    dc.drawText(col, cy + sc.n(80), sc.font(True, 30), f2[1])
    dc.setColor(0x8A909A)
    dc.drawText(col, cy + sc.n(36), sc.font(False, 15), f1[2])
    dc.drawText(col, cy + sc.n(106), sc.font(False, 15), f2[2])
    r = sc.r - sc.n(12)
    dc.setPenWidth(max(2, sc.n(6)))
    dc.setColor(0x24282E)
    dc.drawArc(cx, cy, r, True, 135, 45)
    dc.drawArc(cx, cy, r, False, 225, 315)
    dc.setColor(accent)
    arc_cw(dc, cx, cy, r, 135, int(FIELDS[3][0] * 90))
    dc.setColor(min_col)
    dc.drawArc(cx, cy, r, False, 225, 225 + DATA["batt"] * 90 // 100)
    dc.setPenWidth(1)


# ---- Gridwork --------------------------------------------------------------------

def gridwork(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    accent = PALETTE[cfg.get("AccentColor", 1)]
    dc.setColor(0x9AA0AA)
    dc.drawText(cx, cy - sc.n(168), sc.font(True, 26), DATA["date"])
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy - sc.n(104), sc.font(True, 112), hm(cfg))
    bw, bh, by = sc.n(150), max(2, sc.n(6)), cy - sc.n(42)
    dc.setColor(0x24282E)
    dc.fillRoundedRectangle(cx - bw // 2, by, bw, bh, bh // 2)
    dc.setColor(accent)
    dc.fillRoundedRectangle(cx - bw // 2, by, bw * DATA["batt"] // 100, bh, bh // 2)
    gap, tile_h = sc.n(8), sc.n(74)
    top1 = cy - sc.n(22)
    top2 = top1 + tile_h + gap
    half = min(sc.half_width((top2 + tile_h - cy) / sc.s) - sc.n(14), sc.n(200))
    tile_w = (2 * half - 2 * gap) // 3
    defs = [3, 2, 6, 4, 11, 13]
    for i in range(6):
        m = FIELDS[cfg.get("Field%d" % (i + 1), defs[i])]
        x, y = cx - half + (i % 3) * (tile_w + gap), top1 if i < 3 else top2
        rad = sc.n(10)
        dc.setColor(0x161A20)
        dc.fillRoundedRectangle(x, y, tile_w, tile_h, rad)
        strip = max(2, sc.n(5))
        dc.setColor(dim(accent, 0.3))
        dc.fillRectangle(x + rad, y + sc.n(6), tile_w - 2 * rad, strip)
        dc.setColor(accent)
        fw = tile_w - 2 * rad if m[0] < 0 else int((tile_w - 2 * rad) * m[0])
        dc.fillRectangle(x + rad, y + sc.n(6), fw, strip)
        dc.setColor(0xFFFFFF)
        dc.drawText(x + tile_w // 2, y + tile_h // 2 + sc.n(2), sc.font(True, 30), m[1])
        dc.setColor(0x8A909A)
        dc.drawText(x + tile_w // 2, y + tile_h - sc.n(13), sc.font(False, 15), m[2])


# ---- Sunpath 24 ------------------------------------------------------------------

def sunpath(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    day_col = PALETTE[cfg.get("AccentColor", 3)]
    rise, set_ = DATA["sun"]
    now = DATA["now"]
    ang = lambda hrs: 270.0 - hrs * 15.0
    r = sc.n(204)
    dc.setPenWidth(max(4, sc.n(16)))
    dc.setColor(0x16244A)
    dc.drawCircle(cx, cy, r)
    dc.setColor(day_col)
    arc_cw(dc, cx, cy, r, ang(rise), int((set_ - rise) * 15))
    dc.setPenWidth(1)
    for h in range(24):
        a = ang(h)
        major = h % 6 == 0
        dc.setColor(0xFFFFFF if major else 0x5A6070)
        dc.fillCircle(px(cx, a, sc.n(224)), py(cy, a, sc.n(224)), sc.n(3) + 1 if major else sc.n(2) + 1)
        if major:
            dc.setColor(0xB0B6C2)
            dc.drawText(px(cx, a, sc.n(174)), py(cy, a, sc.n(174)), sc.font(True, 22), str(h))
    a = ang(now)
    mx, my, mr = px(cx, a, r), py(cy, a, r), sc.n(15)
    dc.setColor(0)
    dc.fillCircle(mx, my, mr + sc.n(5))
    dc.setColor(dim(0xFFC830, 0.35))
    dc.fillCircle(mx, my, mr + sc.n(4))
    dc.setColor(0xFFD84A)
    dc.fillCircle(mx, my, mr)
    dc.setColor(0x9AA0AA)
    dc.drawText(cx, cy - sc.n(78), sc.font(True, 24), DATA["date"])
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy - sc.n(18), sc.font(True, 100), hm(cfg))
    fmt = lambda hf: "%d:%02d" % (int(hf * 60) // 60, int(hf * 60) % 60)
    dc.drawText(cx - sc.n(62), cy + sc.n(52), sc.font(True, 26), fmt(rise))
    dc.drawText(cx + sc.n(62), cy + sc.n(52), sc.font(True, 26), fmt(set_))
    dc.setColor(day_col)
    dc.drawText(cx - sc.n(62), cy + sc.n(76), sc.font(False, 15), "SUNRISE")
    dc.drawText(cx + sc.n(62), cy + sc.n(76), sc.font(False, 15), "SUNSET")
    mins = int((set_ - now) * 60)
    dc.setColor(0x8A909A)
    dc.drawText(cx, cy + sc.n(106), sc.font(False, 15), "DAYLIGHT %d:%02d" % (mins // 60, mins % 60))
    f = FIELDS[cfg.get("Field1", 1)]
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy + sc.n(138), sc.font(True, 26), f[1] + " " + f[2])


# ---- Tidewave --------------------------------------------------------------------

def tidewave(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    water = PALETTE[cfg.get("AccentColor", 4)]
    m = FIELDS[cfg.get("WaterField", 1)]
    f = m[0] if m[0] >= 0 else 0.5
    top = cy + sc.n(190 - 210 * f)
    phase = DATA["time"][1] * 0.35

    def wave(top_, ph, amp):
        step = max(4, sc.n(14))
        pts = [(x, top_ + int(math.sin(x / (sc.s * 58.0) + ph) * sc.n(amp))) for x in range(0, sc.w + step + 1, step)]
        return pts + [(sc.w, sc.h), (0, sc.h)]

    dc.setColor(dim(water, 0.45))
    dc.fillPolygon(wave(top - sc.n(8), phase + 1.7, 9))
    dc.setColor(dim(water, 0.8))
    dc.fillPolygon(wave(top, phase, 12))
    dc.setColor(water)
    for i, (bx, by) in enumerate(zip([-120, -40, 60, 135, -85, 20], [40, 95, 60, 120, 150, 175])):
        y = top + sc.n(by)
        if y < sc.h:
            dc.setPenWidth(1)
            dc.drawCircle(cx + sc.n(bx), y, sc.n(4 + (i % 3) * 2))
    dc.setColor(0xC8D2E0)
    dc.drawText(cx, cy - sc.n(140), sc.font(True, 26), DATA["date"])
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy - sc.n(62), sc.font(True, 124), hm(cfg))
    dc.drawText(cx, cy + sc.n(36), sc.font(True, 40), m[1])
    dc.setColor(0xD8E4F0)
    dc.drawText(cx, cy + sc.n(68), sc.font(False, 17), m[2])
    f1, f2 = FIELDS[cfg.get("Field1", 3)], FIELDS[cfg.get("Field2", 2)]
    for x, fl in ((cx - sc.n(82), f1), (cx + sc.n(82), f2)):
        dc.setColor(0xFFFFFF)
        dc.drawText(x, cy + sc.n(128), sc.font(True, 28), fl[1])
        dc.setColor(0xD8E4F0)
        dc.drawText(x, cy + sc.n(154), sc.font(False, 15), fl[2])


# ---- Lunaris ---------------------------------------------------------------------

def moon(dc, x, y, r, p, lit, dark):
    dc.setColor(dark)
    dc.fillCircle(x, y, r)
    dc.setColor(lit)
    clip = (x, y - r - 1, r + 2, 2 * r + 2) if p < 0.5 else (x - r - 1, y - r - 1, r + 1, 2 * r + 2)
    dc.fillCircleClipped(x, y, r, clip)
    e = abs(int(math.cos(2 * math.pi * p) * r))
    dc.setColor(dark if (p < 0.25 or p > 0.75) else lit)
    if e > 0:
        dc.fillEllipse(x, y, e, r)
    dc.setColor(0x3A3E4A)
    dc.setPenWidth(1)
    dc.drawCircle(x, y, r)


def lunaris(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    accent = PALETTE[cfg.get("AccentColor", 0)]
    syn = 29.530588853
    cyc = (DATA["epoch"] - 947182440) / 86400.0 / syn
    p = cfg.get("_phase", cyc - math.floor(cyc))
    stars = [60, 120, 110, 70, 345, 80, 395, 150, 300, 40, 150, 175, 40, 220, 410, 235, 220, 30]
    dc.setColor(0x5A6078)
    for i in range(0, len(stars), 2):
        dc.fillCircle(cx - sc.n(227) + sc.n(stars[i]), cy - sc.n(227) + sc.n(stars[i + 1]), 2 if i % 4 == 0 else 1)
    moon(dc, cx, cy - sc.n(92), sc.n(82), p, 0xE8E4D8, 0x1C1E26)
    names = ["NEW MOON", "WAXING CRESCENT", "FIRST QUARTER", "WAXING GIBBOUS", "FULL MOON",
             "WANING GIBBOUS", "LAST QUARTER", "WANING CRESCENT"]
    idx = int(p * 8 + 0.5) % 8
    lit = int((1 - math.cos(2 * math.pi * p)) / 2 * 100)
    to_full = (0.5 - p) * syn
    if to_full < 0:
        to_full += syn
    dc.setColor(accent)
    dc.drawText(cx, cy + sc.n(12), sc.font(True, 22), names[idx])
    dc.setColor(0x9AA0B4)
    dc.drawText(cx, cy + sc.n(36), sc.font(False, 17), "%d%% LIT · FULL IN %dD" % (lit, int(to_full)))
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy + sc.n(94), sc.font(True, 88), hm(cfg))
    f = FIELDS[cfg.get("Field1", 13)]
    dc.setColor(0x9AA0B4)
    dc.drawText(cx, cy + sc.n(152), sc.font(True, 20), DATA["date"] + "  ·  " + f[1] + " " + f[2])


# ---- Synthline 84 ----------------------------------------------------------------

def mix(a, b, f):
    ra, ga, ba = rgb(a)
    rb, gb, bb = rgb(b)
    return (int(ra * (1 - f) + rb * f) << 16) | (int(ga * (1 - f) + gb * f) << 8) | int(ba * (1 - f) + bb * f)


def synthline(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    grid = PALETTE[cfg.get("AccentColor", 5)]
    horizon = cy + sc.n(50)
    dc.setColor(0x8A7AB8)
    for sx, sy in zip([-170, -120, -60, 70, 140, 185, -150, 160], [-120, -175, -205, -200, -160, -95, -60, -40]):
        dc.fillCircle(cx + sc.n(sx), cy + sc.n(sy), 1)
    r = sc.n(100)
    y = horizon - r
    bands = 8
    for i in range(bands):
        gap = 0 if i < 3 else sc.n(i - 2) + 1
        hgt = max(1, r // bands - gap)
        dc.setColor(mix(0xFFD23F, 0xFF3D9A, i / (bands - 1.0)))
        dc.fillCircleClipped(cx, horizon, r, (cx - r, y, 2 * r, hgt))
        y += hgt + gap
    dc.setColor(0x0A0018)
    dc.fillRectangle(0, horizon, sc.w, sc.h - horizon)
    dc.setColor(grid)
    dc.setPenWidth(max(1, sc.n(2)))
    dc.drawLine(0, horizon, sc.w, horizon)
    dc.setPenWidth(1)
    depth = sc.h - horizon
    for k in range(1, 8):
        gy = horizon + depth * k * k // 49
        dc.drawLine(0, gy, sc.w, gy)
    for k in range(-6, 7):
        dc.drawLine(cx + k * sc.n(14), horizon, cx + k * sc.n(110), sc.h)
    off = sc.n(5)
    dc.setColor(0x00E5FF)
    dc.drawText(cx + off, cy - sc.n(112) + off, sc.font(True, 112), hm(cfg))
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy - sc.n(112), sc.font(True, 112), hm(cfg))
    dc.setColor(grid)
    dc.drawText(cx, cy - sc.n(184), sc.font(True, 24), DATA["date"])
    for i, (k, d) in enumerate([("Field1", 3), ("Field2", 2)]):
        m = FIELDS[cfg.get(k, d)]
        x = cx + sc.n(-78 if i == 0 else 78)
        dc.setColor(0x0A0018)
        dc.fillRoundedRectangle(x - sc.n(54), cy + sc.n(104), sc.n(108), sc.n(58), sc.n(8))
        dc.setColor(0xFFFFFF)
        dc.drawText(x, cy + sc.n(124), sc.font(True, 28), m[1])
        dc.setColor(grid)
        dc.drawText(x, cy + sc.n(148), sc.font(False, 14), m[2])
    return 0x12052A


# ---- Rackclock -------------------------------------------------------------------

def rackclock(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    led = PALETTE[cfg.get("AccentColor", 1)]
    h, mi, s = DATA["time"]
    digits = [h // 10, h % 10, mi // 10, mi % 10]
    bits = [2, 4, 3, 4]
    size, gap, split = sc.n(44), sc.n(14), sc.n(34)
    left = cx - (4 * size + 2 * gap + split) // 2
    top = cy - sc.n(124)
    dc.setColor(0x9AA0AA)
    dc.drawText(cx, cy - sc.n(170), sc.font(True, 24), DATA["date"])
    dc.setColor(0x5A606A)
    for row, lab in enumerate("8421"):
        dc.drawText(left - sc.n(24), top + row * (size + gap) + size // 2, sc.font(False, 16), lab)
    for col in range(4):
        x = left + col * (size + gap) + (split - gap if col >= 2 else 0)
        for row in range(4 - bits[col], 4):
            y = top + row * (size + gap)
            if (digits[col] >> (3 - row)) & 1:
                dc.setColor(dim(led, 0.25))
                dc.fillRoundedRectangle(x - sc.n(5), y - sc.n(5), size + sc.n(10), size + sc.n(10), sc.n(12))
                dc.setColor(led)
                dc.fillRoundedRectangle(x, y, size, size, sc.n(9))
            else:
                dc.setColor(0x1E222A)
                dc.fillRoundedRectangle(x, y, size, size, sc.n(9))
                dc.setColor(0x343A44)
                dc.drawRoundedRectangle(x, y, size, size, sc.n(9))
    sep = left + 2 * size + gap + split // 2
    dc.setColor(led)
    dc.fillCircle(sep, top + (size + gap) + size // 2, sc.n(4))
    dc.fillCircle(sep, top + 2 * (size + gap) + size // 2, sc.n(4))
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy + sc.n(130), sc.font(True, 34), hm(cfg))
    f1, f2 = FIELDS[cfg.get("Field1", 1)], FIELDS[cfg.get("Field2", 2)]
    dc.setColor(0xB0B6C0)
    dc.drawText(cx - sc.n(72), cy + sc.n(174), sc.font(True, 24), f1[1] + " " + f1[2])
    dc.drawText(cx + sc.n(72), cy + sc.n(174), sc.font(True, 24), f2[1] + " " + f2[2])


# ---- Plain Words -----------------------------------------------------------------

def words(hour, minute):
    hours = ["TWELVE", "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT", "NINE", "TEN", "ELEVEN"]
    mins = ["", "FIVE", "TEN", "QUARTER", "TWENTY", "TWENTY FIVE", "HALF"]
    five = (minute + 2) // 5
    h = hour % 12
    if five > 6:
        h = (h + 1) % 12
    if five == 12:
        five = 0
    if five == 0:
        return [hours[h], "O'CLOCK"]
    if five <= 6:
        return [mins[five], "PAST", hours[h]]
    return [mins[12 - five], "TO", hours[h]]


def plainwords(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    accent = PALETTE[cfg.get("AccentColor", 3)]
    h, mi, s = cfg.get("_time", DATA["time"])
    lines = words(h, mi)
    step = sc.n(70)
    y = cy - sc.n(30) - (len(lines) - 1) * step // 2
    for i, w in enumerate(lines):
        linking = w in ("PAST", "TO")
        dc.setColor(accent if i == len(lines) - 1 else (0x8A909A if linking else 0xFFFFFF))
        dc.drawText(cx, y + i * step, sc.font(not linking, 40 if linking else 66), w)
    extra = (mi + 2) % 5 - 2
    dy = cy + sc.n(88)
    for i in range(2):
        dc.setColor(accent if i < abs(extra) else 0x2A2E36)
        side = -1 if extra < 0 else 1
        dc.fillCircle(cx + side * sc.n(14 + i * 22), dy, sc.n(6))
    dc.setColor(0x5A606A)
    dc.fillCircle(cx, dy, sc.n(3))
    dc.setColor(0x9AA0AA)
    dc.drawText(cx, cy - sc.n(172), sc.font(True, 24), DATA["date"])
    dc.drawText(cx, cy + sc.n(130), sc.font(True, 24), "%d:%02d" % (h, mi))
    f = FIELDS[cfg.get("Field1", 3)]
    dc.drawText(cx, cy + sc.n(174), sc.font(False, 20), f[1] + " " + f[2])


# ---- Phosphor Term ---------------------------------------------------------------

def phosphor(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    ink = [0x33FF66, 0xFFB000, 0xE8F0F0][cfg.get("Phosphor", 0)]
    faint = dim(ink, 0.45)
    if cfg.get("Scanlines", True):
        dc.setColor(dim(ink, 0.07))
        dc.setPenWidth(1)
        for y in range(0, sc.h, max(3, sc.n(6))):
            dc.drawLine(0, y, sc.w, y)
    x = cx - sc.n(158)
    small, bold = sc.font(False, 22), sc.font(True, 22)
    dc.setColor(faint)
    px0 = cx - sc.n(130)
    dc.drawText(px0, cy - sc.n(160), small, "user@watch:~$", just="l")
    dc.setColor(ink)
    dc.drawText(px0 + dc.textWidth("user@watch:~$ ", small), cy - sc.n(160), bold, "date", just="l")
    dc.drawText(x, cy - sc.n(126), bold, DATA["date"], just="l")
    tf = sc.font(True, 96)
    dc.drawText(x, cy - sc.n(62), tf, hm(cfg), just="l")
    tw = dc.textWidth(hm(cfg), tf)
    dc.fillRectangle(x + tw + sc.n(10), cy - sc.n(96), sc.n(22), sc.n(64))
    for k, (key, d) in enumerate([("Field1", 1), ("Field2", 2), ("Field3", 3), ("Field4", 6)]):
        m = FIELDS[cfg.get(key, d)]
        y = cy + sc.n(10) + k * sc.n(34)
        lx = x + sc.n(30 if k == 3 else 0)
        dc.setColor(faint)
        dc.drawText(lx, y, small, "> " + m[2].lower(), just="l")
        dc.setColor(ink)
        dc.drawText(cx + sc.n(128 if k == 3 else 158), y, bold, m[1], just="r")
    dc.setColor(faint)
    dc.drawText(cx - sc.n(60), cy + sc.n(158), small, "user@watch:~$", just="l")
    return 0x020802


# ---- Segment Seven ---------------------------------------------------------------

SEG_DIGITS = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F]


def seg_digit(dc, sc, x, y, w, h, thick, value, ink, ghost):
    mask = SEG_DIGITS[value] if 0 <= value <= 9 else 0
    W, H, hh, g = sc.n(w), sc.n(h), max(1, sc.n(thick) // 2), max(1, sc.n(2))
    mid = y + H // 2

    def hseg(x0, x1, yc):
        return [(x0, yc), (x0 + hh, yc - hh), (x1 - hh, yc - hh), (x1, yc), (x1 - hh, yc + hh), (x0 + hh, yc + hh)]

    def vseg(xc, y0, y1):
        return [(xc, y0), (xc + hh, y0 + hh), (xc + hh, y1 - hh), (xc, y1), (xc - hh, y1 - hh), (xc - hh, y0 + hh)]

    segs = [hseg(x + g, x + W - g, y + hh), vseg(x + W - hh, y + g, mid - g), vseg(x + W - hh, mid + g, y + H - g),
            hseg(x + g, x + W - g, y + H - hh), vseg(x + hh, mid + g, y + H - g), vseg(x + hh, y + g, mid - g),
            hseg(x + g, x + W - g, mid)]
    for i, pts in enumerate(segs):
        on = (mask >> i) & 1
        if not on and ghost is None:
            continue
        dc.setColor(ink if on else ghost)
        dc.fillPolygon([(px_ + int((mid - py_) * 0.08), py_) for px_, py_ in pts])


def segment(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    st = cfg.get("LcdStyle", 0)
    bg, ink, ghost = [0xB4C0A2, 0xA8C4D4, 0][st], [0x161C14, 0x0E1A24, 0x7CFFB0][st], [0xA2AE90, 0x96B2C2, 0x0E2418][st]
    h, mi, sec = cfg.get("_time", DATA["time"])
    dc.setColor(ink)
    dc.drawText(cx, cy - sc.n(150), sc.font(True, 26), DATA["date"])
    dc.drawText(cx - sc.n(150), cy - sc.n(106), sc.font(True, 18), "24H")
    top = cy - sc.n(84)
    for x, v in ((-178, h // 10), (-92, h % 10), (18, mi // 10), (104, mi % 10)):
        seg_digit(dc, sc, cx + sc.n(x), top, 74, 136, 16, v, ink, ghost)
    dc.setColor(ink)
    dc.fillRectangle(cx - sc.n(7), cy - sc.n(46), sc.n(14), sc.n(14))
    dc.fillRectangle(cx - sc.n(7), cy + sc.n(2), sc.n(14), sc.n(14))
    secs = cfg.get("ShowSeconds", False)
    seg_digit(dc, sc, cx - sc.n(34), cy + sc.n(70), 28, 50, 7, sec // 10 if secs else -1, ink, ghost)
    seg_digit(dc, sc, cx + sc.n(6), cy + sc.n(70), 28, 50, 7, sec % 10 if secs else -1, ink, ghost)
    dc.setColor(ghost)
    dc.fillRectangle(cx - sc.n(150), cy + sc.n(128), sc.n(300), max(1, sc.n(3)))
    f1, f2 = FIELDS[cfg.get("Field1", 3)], FIELDS[cfg.get("Field2", 1)]
    dc.setColor(ink)
    for x, f in ((-86, f1), (86, f2)):
        dc.drawText(cx + sc.n(x), cy + sc.n(152), sc.font(True, 30), f[1])
        dc.drawText(cx + sc.n(x), cy + sc.n(178), sc.font(False, 16), f[2])
    return bg


# ---- Radarscope ------------------------------------------------------------------

def radar(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    accent = PALETTE[cfg.get("AccentColor", 1)]
    faint = dim(accent, 0.28)
    h, mi, sec = DATA["time"]
    R = sc.n(222)
    dc.setColor(faint)
    dc.setPenWidth(1)
    for k in range(1, 4):
        dc.drawCircle(cx, cy, sc.n(74 * k))
    dc.drawLine(cx - R, cy, cx + R, cy)
    dc.drawLine(cx, cy - R, cx, cy + R)
    for a in range(0, 360, 10):
        g = 90 - a
        ln = sc.n(14 if a % 30 == 0 else 7)
        dc.drawLine(px(cx, g, R), py(cy, g, R), px(cx, g, R - ln), py(cy, g, R - ln))
    sweep = sec * 6
    pen = max(1, sc.n(2))
    for k in range(8, -1, -1):
        f = 1.0 if k == 0 else 0.5 * (1.0 - k / 9.0)
        dc.setColor(dim(accent, f))
        dc.setPenWidth(pen + 1 if k == 0 else pen)
        g = 90 - (sweep - k * 3)
        dc.drawLine(cx, cy, px(cx, g, R), py(cy, g, R))
    dc.setPenWidth(1)
    for i, (key, d, bearing) in enumerate([("Field1", 3, 305), ("Field2", 2, 55), ("Field3", 6, 180)]):
        m = FIELDS[cfg.get(key, d)]
        if not m[2]:
            continue
        p = m[0] if m[0] >= 0 else 0.5
        dist = sc.n(140 + 50 * p)
        g = 90 - bearing
        bx, by = px(cx, g, dist), py(cy, g, dist)
        dc.setColor(dim(accent, 0.35))
        dc.fillCircle(bx, by, sc.n(12))
        dc.setColor(accent)
        dc.fillCircle(bx, by, sc.n(6))
        dc.setColor(0xD8F0E0)
        dc.drawText(bx, by + sc.n(-26 if i == 2 else 24), sc.font(True, 18), m[1] + " " + m[2])
    dc.setColor(accent)
    dc.drawText(cx, cy + sc.n(58), sc.font(True, 22), DATA["date"])
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy, sc.font(True, 96), hm(cfg))
    return 0x000A05


# ---- Odometer --------------------------------------------------------------------

def odometer(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    last = PALETTE[cfg.get("AccentColor", 0)]
    h, mi, sec = DATA["time"]
    dc.setColor(0xB0B0B0)
    dc.drawText(cx, cy - sc.n(150), sc.font(True, 24), DATA["date"])
    dc.setColor(0x2A2A2E)
    dc.fillRoundedRectangle(cx - sc.n(186), cy - sc.n(108), sc.n(372), sc.n(136), sc.n(14))
    dc.setColor(0x44444A)
    dc.drawRoundedRectangle(cx - sc.n(186), cy - sc.n(108), sc.n(372), sc.n(136), sc.n(14))
    font = sc.font(True, 84)
    top, w, dh, step = cy - sc.n(95), sc.n(72), sc.n(110), sc.n(92)
    roll = step * (sec - 49) // 11 if cfg.get("Rolling", True) and sec >= 50 else 0

    def drum(x, d, rl, bg, fg, faint):
        def inner():
            dc.setColor(bg)
            dc.fillRectangle(x, top, w, dh)
            mid = top + dh // 2 - rl
            dc.setColor(faint)
            dc.drawText(x + w // 2, mid - step, font, str((d + 9) % 10))
            dc.setColor(fg if rl else faint)
            dc.drawText(x + w // 2, mid + step, font, str((d + 1) % 10))
            dc.setColor(fg)
            dc.drawText(x + w // 2, mid, font, str(d))
        dc.clipped((x, top, w, dh), inner)
        dc.setColor(0)
        dc.fillRectangle(x, top, w, 2)
        dc.fillRectangle(x, top + dh - 2, w, 2)

    drum(cx - sc.n(172), h // 10, 0, 0x141414, 0xF2F2F2, 0x5A5A5A)
    drum(cx - sc.n(90), h % 10, 0, 0x141414, 0xF2F2F2, 0x5A5A5A)
    drum(cx + sc.n(18), mi // 10, 0, 0x141414, 0xF2F2F2, 0x5A5A5A)
    drum(cx + sc.n(100), mi % 10, roll, last, 0x101010, dim(last, 0.6))
    dc.setColor(0xBBBBBB)
    dc.fillCircle(cx, cy - sc.n(58), sc.n(6))
    dc.fillCircle(cx, cy - sc.n(22), sc.n(6))
    m = FIELDS[cfg.get("Field1", 3)]
    v = m[1]
    cells, cw, ch, gap = 6, sc.n(38), sc.n(46), sc.n(6)
    left = cx - (cells * cw + (cells - 1) * gap) // 2
    y = cy + sc.n(50)
    dc.setColor(0x2A2A2E)
    dc.fillRoundedRectangle(left - sc.n(8), y - sc.n(8), cells * cw + (cells - 1) * gap + sc.n(16), ch + sc.n(16), sc.n(10))
    pad = "0" if v.isdigit() else " "
    for i in range(cells):
        idx = len(v) - cells + i
        c = v[idx] if idx >= 0 else pad
        x = left + i * (cw + gap)
        dc.setColor(0x141414)
        dc.fillRectangle(x, y, cw, ch)
        dc.setColor(0xF2F2F2)
        dc.drawText(x + cw // 2, y + ch // 2, sc.font(True, 36), c)
    dc.setColor(0x8A8A8A)
    dc.drawText(cx, cy + sc.n(124), sc.font(False, 17), m[2])
    f2 = FIELDS[cfg.get("Field2", 1)]
    dc.setColor(0xB0B0B0)
    dc.drawText(cx, cy + sc.n(160), sc.font(True, 24), f2[1] + " " + f2[2])
    return 0x0C0C0C


# ---- Redline ---------------------------------------------------------------------

def redline(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    needle = PALETTE[cfg.get("AccentColor", 7)]

    def ang(v):
        return 90.0 - (-120.0 + v * 30.0)

    dc.setColor(0xD81E1E)
    dc.setPenWidth(max(2, sc.n(12)))
    arc_cw(dc, cx, cy, sc.n(206), int(ang(6.5)), 45)
    for i in range(41):
        v = i * 0.2
        g = ang(v)
        major = i % 5 == 0
        dc.setColor(0xFF5A5A if v >= 6.5 else 0xD0D0D0)
        dc.setPenWidth(max(2, sc.n(4)) if major else max(1, sc.n(2)))
        r0, r1 = sc.n(184 if major else 198), sc.n(214)
        dc.drawLine(px(cx, g, r0), py(cy, g, r0), px(cx, g, r1), py(cy, g, r1))
    dc.setPenWidth(1)
    dc.setColor(0xFFFFFF)
    for n in range(9):
        g = ang(n)
        dc.drawText(px(cx, g, sc.n(158)), py(cy, g, sc.n(158)), sc.font(True, 30), str(n))
    batt = DATA["batt"]
    fr = sc.n(212)
    dc.setPenWidth(max(2, sc.n(8)))
    dc.setColor(0x2A2A2A)
    dc.drawArc(cx, cy, fr, False, 230, 310)
    dc.setColor(0xFF3B3B if batt < 20 else 0xE0E0E0)
    dc.drawArc(cx, cy, fr, False, 230, 230 + batt * 80 // 100)
    dc.setPenWidth(1)
    dc.setColor(0x9A9A9A)
    dc.drawText(px(cx, 222, sc.n(186)), py(cy, 222, sc.n(186)), sc.font(True, 18), "E")
    dc.drawText(px(cx, 318, sc.n(186)), py(cy, 318, sc.n(186)), sc.font(True, 18), "F")
    m = FIELDS[cfg.get("NeedleField", 2)]
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy + sc.n(46), sc.font(True, 34), m[1])
    dc.setColor(0x9A9A9A)
    dc.drawText(cx, cy + sc.n(72), sc.font(False, 15), m[2])
    bw, bh, by = sc.n(236), sc.n(66), cy + sc.n(86)
    dc.setColor(0x15181E)
    dc.fillRoundedRectangle(cx - bw // 2, by, bw, bh, sc.n(10))
    dc.setColor(0x2E333C)
    dc.drawRoundedRectangle(cx - bw // 2, by, bw, bh, sc.n(10))
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, by + bh // 2, sc.font(True, 58), hm(cfg))
    dc.setColor(0x9A9A9A)
    dc.drawText(cx, cy + sc.n(172), sc.font(True, 20), DATA["date"])
    p = cfg.get("_needle", m[0] if m[0] >= 0 else 0.0)
    a = math.radians(ang(p * 8.0))
    ux, uy = math.cos(a), -math.sin(a)
    tip, tail, w = sc.n(192), sc.n(30), sc.n(7)
    dc.setColor(needle)
    dc.fillPolygon([(cx + ux * tip, cy + uy * tip), (cx - uy * w, cy + ux * w), (cx - ux * tail, cy - uy * tail),
                    (cx + uy * w, cy - ux * w)])
    dc.setColor(0x2A2A2A)
    dc.fillCircle(cx, cy, sc.n(18))
    dc.setColor(needle)
    dc.fillCircle(cx, cy, sc.n(7))


# ---- Orrery ----------------------------------------------------------------------

def orrery(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    accent = PALETTE[cfg.get("AccentColor", 7)]
    h, mi, sec = DATA["time"]
    stars = [60, 120, 110, 70, 345, 80, 395, 150, 300, 40, 150, 175, 40, 220, 410, 235, 220, 30,
             80, 330, 380, 360, 300, 420, 140, 410]
    dc.setColor(0x4A5068)
    for i in range(0, len(stars), 2):
        dc.fillCircle(cx - sc.n(227) + sc.n(stars[i]), cy - sc.n(227) + sc.n(stars[i + 1]), 2 if i % 4 == 0 else 1)
    dc.setColor(0x23283A)
    dc.setPenWidth(max(1, sc.n(2)))
    for r in (100, 158, 208):
        dc.drawCircle(cx, cy, sc.n(r))
    dc.setPenWidth(1)
    dc.setColor(0x9AA0B4)
    dc.drawText(cx, cy - sc.n(129), sc.font(True, 20), DATA["date"])
    f = FIELDS[cfg.get("Field1", 13)]
    dc.drawText(cx, cy + sc.n(129), sc.font(True, 20), f[1] + " " + f[2])
    dc.setColor(0x5A3A08)
    dc.fillCircle(cx, cy, sc.n(68))
    dc.setColor(0xFFC23A)
    dc.fillCircle(cx, cy, sc.n(58))
    dc.setColor(0x2A1800)
    dc.drawText(cx, cy, sc.font(True, 40), hm(cfg))
    hg = 90.0 - ((h % 12) * 30.0 + mi / 2.0)
    hx, hy = px(cx, hg, sc.n(100)), py(cy, hg, sc.n(100))
    dc.setColor(accent)
    dc.fillCircle(hx, hy, sc.n(15))
    dc.setColor(dim(accent, 0.7))
    dc.setPenWidth(max(1, sc.n(3)))
    dc.drawEllipse(hx, hy, sc.n(27), sc.n(8))
    dc.setPenWidth(1)
    mg = 90 - mi * 6
    dc.setColor(0xC8D2E0)
    dc.fillCircle(px(cx, mg, sc.n(158)), py(cy, mg, sc.n(158)), sc.n(11))
    sg = 90 - sec * 6
    dc.setColor(0x8AA0FF)
    dc.fillCircle(px(cx, sg, sc.n(208)), py(cy, sg, sc.n(208)), sc.n(6))


# ---- Splitflap -------------------------------------------------------------------

def flap(dc, x, y, w, h, text, font, color, line):
    r = h // 10
    dc.setColor(0x262A31)
    dc.fillRoundedRectangle(x, y, w, h, r)

    def lower():
        dc.setColor(0x1B1E23)
        dc.fillRoundedRectangle(x, y, w, h, r)
    dc.clipped((x, y + h // 2, w, h - h // 2), lower)
    if text:
        dc.setColor(color)
        dc.drawText(x + w // 2, y + h // 2, font, text)
    dc.setColor(0)
    dc.fillRectangle(x, y + h // 2 - line // 2, w, line)
    dc.setColor(0x3A3E46)
    dc.fillRectangle(x - 1, y + h // 2 - line, 2, line * 2)
    dc.fillRectangle(x + w - 1, y + h // 2 - line, 2, line * 2)


def flap_row(dc, sc, x, y, text, cells, font, color):
    n = cells if cells > 0 else len(text)
    pitch = sc.n(29)
    left = x - (n * pitch - sc.n(3)) // 2
    line = max(1, sc.n(2))
    for i in range(n):
        idx = len(text) - cells + i if cells > 0 else i
        c = text[idx] if 0 <= idx < len(text) else ""
        if cells == 0 and c == " ":
            continue
        flap(dc, left + i * pitch, y, sc.n(26), sc.n(34), c, font, color, line)


def splitflap(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    accent = PALETTE[cfg.get("AccentColor", 3)]
    h, mi, sec = DATA["time"]
    line = max(1, sc.n(3))
    sf = sc.font(True, 24)
    flap_row(dc, sc, cx, cy - sc.n(142), DATA["date"], 0, sf, accent)
    for x, dgt in zip((-182, -94, 12, 100), (h // 10, h % 10, mi // 10, mi % 10)):
        flap(dc, cx + sc.n(x), cy - sc.n(70), sc.n(82), sc.n(124), str(dgt), sc.font(True, 104), 0xFFFFFF, line)
    f1, f2 = FIELDS[cfg.get("Field1", 3)], FIELDS[cfg.get("Field2", 2)]
    flap_row(dc, sc, cx - sc.n(95), cy + sc.n(76), f1[1], 5, sf, 0xFFFFFF)
    flap_row(dc, sc, cx + sc.n(95), cy + sc.n(76), f2[1], 5, sf, 0xFFFFFF)
    dc.setColor(0x8A8E96)
    dc.drawText(cx - sc.n(95), cy + sc.n(132), sc.font(False, 16), f1[2])
    dc.drawText(cx + sc.n(95), cy + sc.n(132), sc.font(False, 16), f2[2])
    if cfg.get("ShowSeconds", False):
        flap_row(dc, sc, cx, cy + sc.n(152), "%02d" % sec, 2, sf, accent)


# ---- Bauform ---------------------------------------------------------------------

def bauform(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    s = cfg.get("Scheme", 0)
    paper, circle = [0xEEE7D7, 0, 0xEEE7D7][s], [0xD7322B, 0xE03A2F, 0x111111][s]
    block, disc, ink = [0x1F4E9C, 0x2A64C8, 0x6A6A6A][s], [0xF2B705, 0xF2B705, 0xB8B2A4][s], [0x111111, 0xEEE7D7, 0x111111][s]
    h, mi, sec = DATA["time"]
    dc.setColor(block)
    dc.fillRectangle(cx + sc.n(30), cy - sc.n(200), sc.n(190), sc.n(170))
    dc.setColor(0xFFFFFF)
    dc.drawText(cx + sc.n(110), cy - sc.n(124), sc.font(True, 28), DATA["day"])
    dc.drawText(cx + sc.n(110), cy - sc.n(90), sc.font(False, 22), DATA["date"][4:])

    def half():
        dc.setColor(disc)
        dc.fillCircle(cx - sc.n(64), cy + sc.n(72), sc.n(124))
    dc.clipped((0, cy + sc.n(72), cx + sc.n(30), sc.h), half)
    dc.setColor(ink)
    dc.fillRectangle(cx + sc.n(18), 0, sc.n(12), cy + sc.n(72))
    dc.fillRectangle(0, cy + sc.n(60), sc.w, sc.n(12))
    dc.setColor(circle)
    dc.fillCircle(cx - sc.n(72), cy - sc.n(62), sc.n(118))
    dc.setColor(0xFFFFFF)
    dc.drawText(cx - sc.n(72), cy - sc.n(62), sc.font(True, 140), "%02d" % h)
    dc.setColor(ink)
    dc.drawText(cx + sc.n(100), cy + sc.n(130), sc.font(True, 104), "%02d" % mi)
    f = FIELDS[cfg.get("Field1", 3)]
    dc.setColor(0x111111)
    dc.drawText(cx - sc.n(64), cy + sc.n(118), sc.font(True, 32), f[1])
    dc.drawText(cx - sc.n(64), cy + sc.n(146), sc.font(False, 16), f[2])
    return paper


# ---- Ringstack -------------------------------------------------------------------

def ringstack(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    colors = [PALETTE[cfg.get("Ring1Color", 2)], PALETTE[cfg.get("Ring2Color", 1)], PALETTE[cfg.get("Ring3Color", 4)]]
    width = max(4, sc.n(22))
    for i, (r0, key, d) in enumerate(((208, "Field1", 3), (182, "Field2", 5), (156, "Field3", 6))):
        c, r = colors[i], sc.n(r0)
        m = FIELDS[cfg.get(key, d)]
        dc.setPenWidth(width)
        dc.setColor(dim(c, 0.22))
        dc.drawCircle(cx, cy, r)
        if m[0] > 0:
            sweep = int(m[0] * 360)
            dc.setColor(c)
            arc_cw(dc, cx, cy, r, 90, sweep)
            dc.fillCircle(cx, cy - r, width // 2)
            end = 90 - sweep
            dc.fillCircle(px(cx, end, r), py(cy, end, r), width // 2)
        dc.setPenWidth(1)
        if m[2]:
            dc.setColor(c)
            dc.drawText(cx, cy + sc.n(54 + i * 26), sc.font(True, 20), m[1] + " " + m[2])
    dc.setColor(0x9AA0AA)
    dc.drawText(cx, cy - sc.n(92), sc.font(True, 22), DATA["date"])
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy - sc.n(20), sc.font(True, 96), hm(cfg))


# ---- Pulseline -------------------------------------------------------------------

ECG_X = [0, 10, 14, 18, 26, 29, 33, 37, 40, 52, 58, 66, 100]
ECG_Y = [0, 0, -8, 0, 0, 10, -70, 22, 0, 0, -14, 0, 0]


def pulseline(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    accent = PALETTE[cfg.get("AccentColor", 2)]
    h, mi, sec = DATA["time"]
    dc.setColor(0x10161C)
    g = max(8, sc.n(38))
    for x in range(cx % g, sc.w, g):
        dc.drawLine(x, 0, x, sc.h)
    for y in range(cy % g, sc.h, g):
        dc.drawLine(0, y, sc.w, y)
    bpm = int(FIELDS[2][1])
    beat = max(10, min(sc.n(220), max(sc.n(80), sc.n(9000 // bpm))))
    base = cy + sc.n(40)
    head = sc.w * sec // 60
    gap = sc.n(24)
    dc.setPenWidth(max(2, sc.n(3)))
    head_y = base
    x0 = -((mi * 37) % beat) - beat
    while x0 < sc.w:
        px_, py_ = x0, base
        for j in range(1, len(ECG_X)):
            nx, ny = x0 + beat * ECG_X[j] // 100, base + sc.n(ECG_Y[j])
            if px_ <= head < nx:
                head_y = py_ + (ny - py_) * (head - px_) // (nx - px_)
            if not (head < px_ < head + gap):
                dc.setColor(dim(accent, 0.35) if px_ >= head + gap else accent)
                dc.drawLine(px_, py_, nx, ny)
            px_, py_ = nx, ny
        x0 += beat
    dc.setPenWidth(1)
    dc.setColor(0xFFFFFF)
    dc.fillCircle(head, head_y, sc.n(6))
    dc.setColor(0x9AA0AA)
    dc.drawText(cx, cy - sc.n(168), sc.font(True, 24), DATA["date"])
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy - sc.n(98), sc.font(True, 100), hm(cfg))
    f1, f2 = FIELDS[cfg.get("Field1", 1)], FIELDS[cfg.get("Field2", 9)]
    for x, val, lab, col in ((-112, str(bpm), "BPM", accent), (0, f1[1], f1[2], 0xFFFFFF), (112, f2[1], f2[2], 0xFFFFFF)):
        dc.setColor(col)
        dc.drawText(cx + sc.n(x), cy + sc.n(130), sc.font(True, 34), val)
        dc.setColor(0x8A909A)
        dc.drawText(cx + sc.n(x), cy + sc.n(160), sc.font(False, 15), lab)


# ---- Contour ---------------------------------------------------------------------

def contour(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    accent = PALETTE[cfg.get("AccentColor", 7)]
    sx, sy = cx - sc.n(95), cy - sc.n(135)
    for k in range(1, 16):
        index = k % 5 == 0
        dc.setColor(dim(accent, 0.75 if index else 0.38))
        dc.setPenWidth(max(2, sc.n(3)) if index else 1)
        base = float(sc.n(30 * k))
        pts = []
        for j in range(49):
            a = j * 2.0 * math.pi / 48
            r = base * (1.0 + 0.13 * math.sin(3.0 * a + k * 0.4) + 0.06 * math.sin(5.0 * a - k * 0.9))
            pts.append((sx + int(math.cos(a) * r), sy + int(math.sin(a) * r)))
        for j in range(1, len(pts)):
            dc.drawLine(pts[j - 1][0], pts[j - 1][1], pts[j][0], pts[j][1])
    dc.setPenWidth(1)
    m = FIELDS[cfg.get("Field1", 10)]
    s = sc.n(10)
    dc.setColor(accent)
    dc.fillPolygon([(sx, sy - s), (sx + s, sy + s), (sx - s, sy + s)])
    dc.setColor(0xFFFFFF)
    dc.drawText(sx + sc.n(20), sy, sc.font(True, 22), m[1] + " " + m[2], just="l")
    dc.setColor(0xC8CCD4)
    dc.drawText(cx, cy - sc.n(86), sc.font(True, 24), DATA["date"])
    dc.setColor(0xFFFFFF)
    dc.drawText(cx, cy - sc.n(10), sc.font(True, 104), hm(cfg))
    f2, f3 = FIELDS[cfg.get("Field2", 11)], FIELDS[cfg.get("Field3", 13)]
    for x, f in ((-85, f2), (85, f3)):
        dc.setColor(0xFFFFFF)
        dc.drawText(cx + sc.n(x), cy + sc.n(112), sc.font(True, 28), f[1])
        dc.setColor(0xC8CCD4)
        dc.drawText(cx + sc.n(x), cy + sc.n(138), sc.font(False, 15), f[2])


# ---- Marquee ---------------------------------------------------------------------

BIG5X7 = [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E, 0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E,
          0x0E, 0x11, 0x01, 0x02, 0x04, 0x08, 0x1F, 0x1F, 0x02, 0x04, 0x02, 0x01, 0x11, 0x0E,
          0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02, 0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E,
          0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E, 0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08,
          0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E, 0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C]


def marquee(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    led = PALETTE[cfg.get("AccentColor", 3)]
    off = dim(led, 0.13)
    h, mi, sec = DATA["time"]
    cols = [0] * 27

    def glyph(col, d):
        for gr in range(7):
            row = BIG5X7[d * 7 + gr]
            for gc in range(5):
                if (row >> (4 - gc)) & 1:
                    cols[col + gc] |= 1 << (gr + 1)
    glyph(1, h // 10)
    glyph(7, h % 10)
    glyph(15, mi // 10)
    glyph(21, mi % 10)
    cols[13] = (1 << 3) | (1 << 5)
    if cfg.get("ShowSeconds", True):
        for c in range(1, min(26, sec * 25 // 59 + 1)):
            cols[c] |= 1 << 8
    p = max(3, sc.n(14))
    r = max(1, p * 34 // 100)
    left = cx - (27 * p) // 2 + p // 2
    top = cy - sc.n(40) - (9 * p) // 2 + p // 2
    for c in range(27):
        for row in range(9):
            dc.setColor(led if (cols[c] >> row) & 1 else off)
            dc.fillCircle(left + c * p, top + row * p, r)
    sp = max(2, sc.n(8))
    dc.setColor(dim(led, 0.8))
    text = DATA["date"]
    lft = cx - (len(text) * 4 - 1) * sp // 2 + sp // 2
    rr = max(1, sp * 38 // 100)
    for i, ch in enumerate(text):
        k = PIX_CHARS.find(ch)
        if k < 0:
            continue
        for row in range(5):
            for col in range(3):
                if (PIX_BITS[k] >> (14 - row * 3 - col)) & 1:
                    dc.fillCircle(lft + (i * 4 + col) * sp, cy - sc.n(160) + row * sp, rr)
    f1, f2 = FIELDS[cfg.get("Field1", 3)], FIELDS[cfg.get("Field2", 2)]
    tick = (f1[1] + " " + f1[2] + "  " + f2[1] + " " + f2[2] + "   ").upper()
    glyphs = [PIX_BITS[PIX_CHARS.find(ch)] if PIX_CHARS.find(ch) >= 0 else 0 for ch in tick]
    total = len(glyphs) * 4
    tp = max(2, sc.n(10))
    tr = max(1, tp * 34 // 100)
    shift = cfg.get("_shift", 0)
    tl = cx - (32 * tp) // 2 + tp // 2
    tt = cy + sc.n(92) - 3 * tp
    for c in range(32):
        src = (c + shift) % total
        gc = src % 4
        g = glyphs[src // 4] if gc < 3 else 0
        for row in range(7):
            on = 1 <= row <= 5 and gc < 3 and (g >> (14 - (row - 1) * 3 - gc)) & 1
            dc.setColor(led if on else off)
            dc.fillCircle(tl + c * tp, tt + row * tp, tr)


# ---- Vinyl 33 --------------------------------------------------------------------

def vinyl(dc, sc, cfg):
    cx, cy = sc.cx, sc.cy
    label = PALETTE[cfg.get("AccentColor", 7)]
    h, mi, sec = DATA["time"]
    R = sc.n(206)
    dc.setColor(0x121212)
    dc.fillCircle(cx, cy, R)
    step = max(2, sc.n(5))
    for k, r in enumerate(range(sc.n(96), R - sc.n(4), step)):
        dc.setColor(0x1E1E1E if k % 2 == 0 else 0x171717)
        dc.setPenWidth(1)
        dc.drawCircle(cx, cy, r)
    dc.setPenWidth(max(2, sc.n(3)))
    dc.setColor(0x050505)
    for r in (128, 158, 184):
        dc.drawCircle(cx, cy, sc.n(r))
    rot = 90 - sec * 12
    dc.setPenWidth(max(2, sc.n(5)))
    dc.setColor(0x343434)
    for r in range(112, 197, 14):
        arc_cw(dc, cx, cy, sc.n(r), rot + 14, 28)
        arc_cw(dc, cx, cy, sc.n(r), rot + 194, 28)
    dc.setPenWidth(1)
    dc.setColor(label)
    dc.fillCircle(cx, cy, sc.n(90))
    dc.setColor(dim(label, 0.75))
    dc.drawCircle(cx, cy, sc.n(80))
    dc.setColor(0x1A1A1A)
    dc.drawText(cx, cy - sc.n(48), sc.font(True, 17), DATA["date"])
    dc.drawText(cx, cy - sc.n(4), sc.font(True, 56), hm(cfg))
    f = FIELDS[cfg.get("Field1", 3)]
    dc.drawText(cx, cy + sc.n(42), sc.font(False, 16), f[1] + " " + f[2])
    m = FIELDS[cfg.get("ArmField", 1)]
    p = m[0] if m[0] >= 0 else 1.0
    rn = 104.0 + 92.0 * p
    PX, PY, ARM = 150, -150, 200.0
    d = math.sqrt(PX * PX + PY * PY)
    cos_a = max(-1.0, min(1.0, (rn * rn + d * d - ARM * ARM) / (2.0 * rn * d)))
    theta = math.atan2(-PY, PX) - math.acos(cos_a)
    nx, ny = cx + math.cos(theta) * rn * sc.s, cy - math.sin(theta) * rn * sc.s
    pvx, pvy = cx + sc.n(PX), cy + sc.n(PY)
    dc.setColor(0x4A4A4A)
    dc.fillCircle(pvx + (pvx - nx) * 0.22, pvy + (pvy - ny) * 0.22, sc.n(15))
    dc.setColor(0xB8B8B8)
    dc.setPenWidth(max(2, sc.n(7)))
    dc.drawLine(pvx, pvy, nx, ny)
    dc.setPenWidth(1)
    dc.setColor(0xD8D8D8)
    dc.fillCircle(nx, ny, sc.n(9))
    dc.setColor(label)
    dc.fillCircle(nx, ny, sc.n(4))
    dc.setColor(0x2A2A2A)
    dc.fillCircle(pvx, pvy, sc.n(24))
    dc.setColor(0x9A9A9A)
    dc.fillCircle(pvx, pvy, sc.n(11))
    dc.setColor(0xC8C8C8)
    dc.drawText(pvx - sc.n(34), pvy, sc.font(True, 18), m[1] + " " + m[2], just="r")


FACES = {
    "bitlevel": ("Bitlevel", bitlevel, [{}, {"AccentColor": 8, "HeartColor": 5}, {"AccentColor": 4, "XpField": 6}]),
    "ridgeline": ("Ridgeline", ridgeline, [{}, {"AccentColor": 1, "Sky": 1}, {"AccentColor": 4, "Sky": 1}]),
    "meridian": ("Meridian Chrono", meridian, [{}, {"AccentColor": 2, "DialColor": 1}, {"AccentColor": 3, "DialColor": 2}]),
    "stacked": ("Stacked Hours", stacked, [{}, {"AccentColor": 7}, {"AccentColor": 5, "MinuteColor": 9}]),
    "gridwork": ("Gridwork", gridwork, [{}, {"AccentColor": 4}, {"AccentColor": 3}]),
    "sunpath": ("Sunpath 24", sunpath, [{}, {"AccentColor": 7}, {"AccentColor": 5}]),
    "tidewave": ("Tidewave", tidewave, [{}, {"AccentColor": 1, "WaterField": 3}, {"AccentColor": 6, "WaterField": 6}]),
    "lunaris": ("Lunaris", lunaris, [{}, {"AccentColor": 3, "_phase": 0.12}, {"AccentColor": 4, "_phase": 0.62}]),
    "synthline": ("Synthline 84", synthline, [{}, {"AccentColor": 4}, {"AccentColor": 6}]),
    "rackclock": ("Rackclock", rackclock, [{}, {"AccentColor": 2}, {"AccentColor": 3}]),
    "plainwords": ("Plain Words", plainwords, [{}, {"AccentColor": 1, "_time": (11, 44, 0)}, {"AccentColor": 5, "_time": (7, 30, 0)}]),
    "phosphor": ("Phosphor Term", phosphor, [{}, {"Phosphor": 1}, {"Phosphor": 2, "Scanlines": False}]),
    "segment": ("Segment Seven", segment, [{}, {"LcdStyle": 1, "ShowSeconds": True}, {"LcdStyle": 2, "ShowSeconds": True}]),
    "radar": ("Radarscope", radar, [{}, {"AccentColor": 3}, {"AccentColor": 4, "Field3": 1}]),
    "odometer": ("Odometer", odometer, [{}, {"AccentColor": 2}, {"AccentColor": 3, "Field1": 4}]),
    "redline": ("Redline", redline, [{}, {"AccentColor": 4, "_needle": 0.85}, {"AccentColor": 8, "NeedleField": 3}]),
    "orrery": ("Orrery", orrery, [{}, {"AccentColor": 4}, {"AccentColor": 6, "Field1": 1}]),
    "splitflap": ("Splitflap", splitflap, [{}, {"AccentColor": 0, "ShowSeconds": True}, {"AccentColor": 1}]),
    "bauform": ("Bauform", bauform, [{}, {"Scheme": 1}, {"Scheme": 2}]),
    "ringstack": ("Ringstack", ringstack, [{}, {"Ring1Color": 7, "Ring2Color": 8, "Ring3Color": 6}, {"Ring1Color": 0, "Ring2Color": 9, "Ring3Color": 9}]),
    "pulseline": ("Pulseline", pulseline, [{}, {"AccentColor": 1}, {"AccentColor": 4}]),
    "contour": ("Contour", contour, [{}, {"AccentColor": 1}, {"AccentColor": 4}]),
    "marquee": ("Marquee", marquee, [{}, {"AccentColor": 2, "_shift": 20}, {"AccentColor": 1, "_shift": 44}]),
    "vinyl": ("Vinyl 33", vinyl, [{}, {"AccentColor": 2, "ArmField": 6}, {"AccentColor": 4, "ArmField": 9}]),
}


def render(face_id, cfg, w=454, h=454):
    _, fn, _ = FACES[face_id]
    sc = Screen(w, h)
    # The background depends on settings for some faces; draw once to learn it.
    probe = Dc(w, h, 0)
    bg = fn(probe, sc, cfg) or 0
    dc = Dc(w, h, bg)
    fn(dc, sc, cfg)
    return dc.image(sc.round)


def hero(face_id, shots, accent):
    name = FACES[face_id][0]
    img = Image.new("RGB", (1440, 720), (0, 0, 0))
    img.paste(shots[0].resize((660, 660), Image.LANCZOS), (30, 30))
    for i, s in enumerate(shots[1:3]):
        img.paste(s.resize((260, 260), Image.LANCZOS), (1150, 70 + i * 300))
    d = ImageDraw.Draw(img)
    words = name.upper().split()
    room = 410  # text column between the big face and the two thumbnails

    def fit(text, size):
        while size > 12 and d.textlength(text, font=ImageFont.truetype(BOLD, size)) > room:
            size -= 2
        return size

    size = min(fit(w, 110) for w in words)
    f = ImageFont.truetype(BOLD, size)
    y = 360 - len(words) * size // 2 - 40
    for i, word in enumerate(words):
        d.text((720, y + i * (size + 8)), word, font=f, fill=rgb(accent if i == 0 else 0xFFFFFF))
    lines = ["Fenix 8 & Venu watch face", "Customizable in Garmin Connect"]
    small = ImageFont.truetype(BOLD, min(fit(l, 28) for l in lines))
    y2 = y + len(words) * (size + 8) + 30
    for i, line in enumerate(lines):
        d.text((722, y2 + i * 42), line, font=small, fill=(138, 144, 154))
    return img


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("outdir")
    ap.add_argument("--size", type=int, default=0, help="only one screenshot per face at this size")
    ap.add_argument("--only", nargs="*", help="face ids to draw (default: all)")
    args = ap.parse_args()
    for fid, (name, _, variants) in FACES.items():
        if args.only and fid not in args.only:
            continue
        out = os.path.join(args.outdir, fid)
        os.makedirs(out, exist_ok=True)
        if args.size:
            render(fid, {}, args.size, args.size).save(os.path.join(out, "preview-%d.png" % args.size))
            continue
        shots = [render(fid, v) for v in variants]
        for i, (s, label) in enumerate(zip(shots, ["default", "variant-a", "variant-b"])):
            s.save(os.path.join(out, "screenshot-%d-%s.png" % (i + 1, label)))
        accent = PALETTE[variants[0].get("AccentColor", 3)] if variants[0] else 0x00E5A0
        accent = {"bitlevel": 0x00E5A0, "ridgeline": 0xFFB000, "meridian": 0xFF7A1A, "stacked": 0x2FA8FF,
                  "gridwork": 0x00E5A0, "sunpath": 0xFFB000, "tidewave": 0x2FA8FF, "lunaris": 0xE8E4D8,
                  "synthline": 0xFF4FA3, "rackclock": 0x00E5A0, "plainwords": 0xFFB000, "phosphor": 0x33FF66,
                  "segment": 0xB4C0A2, "radar": 0x00E5A0, "odometer": 0xF2F2F2, "redline": 0xFF7A1A,
                  "orrery": 0xFFC23A, "splitflap": 0xFFB000, "bauform": 0xD7322B, "ringstack": 0xFF3B5C,
                  "pulseline": 0xFF3B5C, "contour": 0xFF7A1A, "marquee": 0xFFB000, "vinyl": 0xFF7A1A}[fid]
        hero(fid, shots, accent).save(os.path.join(out, "hero-1440x720.png"))
        icon = Image.new("RGB", (512, 512), (0, 0, 0))
        icon.paste(shots[0].resize((512, 512), Image.LANCZOS), (0, 0))
        icon.save(os.path.join(out, "icon-512.png"))
        icon.resize((256, 256), Image.LANCZOS).save(os.path.join(out, "icon-256.png"))
        print("wrote", out)


if __name__ == "__main__":
    main()
