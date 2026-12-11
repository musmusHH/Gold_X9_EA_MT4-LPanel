#!/usr/bin/env python3
"""
Gold X9 UI preview renderer — faithful Python port of GoldX9_UI.mqh.

Renders the reconstructed dashboard chrome (skin mode, real BMP assets)
with simulated but reference-aligned data, so the layout can be compared
pixel-for-pixel against the approved reference image. Chart content in the
hole (candles/grid) is preview-only scaffolding — the EA itself keeps a
live native chart.

Usage:  .venv/bin/python tools/preview_ui.py [width] [height]
Output: preview/goldx9_<w>x<h>.png  (+ side-by-side vs reference)
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, "MQL4", "Images", "GoldX9")
FDIR = "/usr/share/fonts/truetype/dejavu"
REF = "/tmp/arena-coding-uploads/z3QbSjYKq0HCfOYYU4UQnVH_si9Aor2Y8nwLFEcvKvE.png"

# ---------------------------------------------------------------- palette
PAGE      = (4, 8, 14)
PANEL     = (13, 18, 26)
PANEL2    = (16, 21, 29)
CARD      = (18, 24, 33)
BORDER    = (59, 65, 75)
BORDER2   = (36, 42, 52)
HILITE    = (44, 51, 63)
SHADOW    = (6, 8, 12)
GOLD      = (213, 172, 72)
GOLD_LT   = (244, 212, 123)
TEXT      = (230, 237, 245)
WHITE     = (255, 255, 255)
MUTED     = (138, 148, 166)
DIM       = (96, 106, 122)
GREEN     = (32, 217, 138)
RED       = (240, 68, 85)
AMBER     = (240, 166, 60)
CYAN      = (49, 200, 232)
ROW       = (15, 21, 29)
ROW_ALT   = (19, 26, 35)
HEADBG    = (19, 27, 40)
TELEBG    = (7, 11, 17)
HAIR      = (26, 33, 44)
COLHDR    = (16, 22, 30)
LABEL_L   = (206, 212, 222)

GUI_PREFIX = "GoldX9_GUI_"
GUI_EQ_PREFIX = "GoldX9_EQ_"
GUI_PA_PREFIX = "GoldX9_PA_"

# ---------------------------------------------------------------- fonts
_fc = {}


def font(px, bold=False, mono=False):
    key = (px, bold, mono)
    if key not in _fc:
        if mono:
            name = "DejaVuSansMono-Bold.ttf" if bold else "DejaVuSansMono.ttf"
        else:
            name = "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"
        _fc[key] = ImageFont.truetype(os.path.join(FDIR, name), px)
    return _fc[key]


def fs_px(fs):
    return max(7, int(round(fs * 96.0 / 72.0)))


# ---------------------------------------------------------------- assets
_ac = {}


def asset(name):
    if name not in _ac:
        _ac[name] = Image.open(os.path.join(IMG, name)).convert("RGB")
    return _ac[name]


# ---------------------------------------------------------------- canvas
class Canvas:
    def __init__(self, w, h, bg=PAGE):
        self.img = Image.new("RGB", (w, h), bg)
        self.d = ImageDraw.Draw(self.img)

    def rect(self, x, y, w, h, bg, bd):
        if w <= 0 or h <= 0:
            return
        if bg is not None:
            self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=bg)
        if bd is not None:
            self.d.rectangle([x, y, x + w - 1, y + h - 1], outline=bd)

    def txt(self, s, x, y, clr, fs, bold=False, mono=False, anchor="la"):
        if s == "":
            return
        self.d.text((x, y), s, font=font(fs_px(fs), bold, mono), fill=clr, anchor=anchor)

    def blit_asset(self, name, x, y, w=None, h=None):
        im = asset(name)
        if w is not None and h is not None and (im.width != w or im.height != h):
            im = im.resize((w, h), Image.LANCZOS)
        elif w is not None and im.width != w:
            im = im.resize((w, im.height), Image.LANCZOS)
        elif h is not None and im.height != h:
            im = im.resize((im.width, h), Image.LANCZOS)
        self.img.paste(im, (x, y))

    def rgba(self, im, x, y):
        """paste an RGBA image (alpha composited)"""
        self.img.paste(im, (x, y), im)


def money(v):
    neg = v < 0
    iv = int(round(abs(v) * 100))
    whole, frac = divmod(iv, 100)
    t = f"{whole:,}"
    return ("-" if neg else "") + t + f".{frac:02d}"


def clamp(v, lo, hi):
    return lo if v < lo else (hi if v > hi else v)


# ---------------------------------------------------------------- layout
class L:
    pass


def x9layout(cw, ch):
    m = L()
    k = ch / 768.0
    k = clamp(k, 0.82, 1.30)
    M, G = 10, 10
    gap = max(7, int(round(10 * k)))

    col_min = (cw - 330) // 2
    col_min = clamp(col_min, 200, 320)
    lw = clamp(int(round(cw * 0.275)), col_min, 440)
    rw = clamp(int(round(cw * 0.275)), col_min, 470)
    m.lx, m.lw = M, lw
    m.rx, m.rw = cw - M - rw, rw
    m.cx0 = M + lw + G
    m.cx1 = cw - M - rw - G
    if m.cx1 - m.cx0 < 300:
        m.cx1 = m.cx0 + 300

    m.foot_h = clamp(int(round(35 * k)), 26, 48)
    m.foot_y = ch - m.foot_h
    m.bot = m.foot_y - 14
    m.pbot = m.bot - 12

    m.tele_h = clamp(int(round(64 * k)), 48, 84)
    m.tele_y = M
    m.hdr_h = clamp(int(round(38 * k)), 30, 50)
    m.hdr_y = m.tele_y + m.tele_h + G
    m.dk_h = clamp(int(round(78 * k)), 58, 100)
    m.dk_y = m.bot - m.dk_h
    m.tb_h = clamp(int(round(42 * k)), 32, 54)
    m.tb_y = m.dk_y - G - m.tb_h
    m.hole_y0 = m.hdr_y + m.hdr_h
    m.hole_y1 = m.tb_y - G
    if m.hole_y1 < m.hole_y0 + 80:
        m.hole_y1 = m.hole_y0 + 80

    m.brand_h = clamp(int(round(70 * k)), 54, 88)
    m.acct_h = clamp(int(round(111 * k)), 84, 142)
    m.risk_h = clamp(int(round(110 * k)), 90, 142)
    m.strat_h = clamp(int(round(237 * k)), 176, 300)

    m.brand_y = M
    m.acct_y = m.brand_y + m.brand_h + gap
    m.risk_y = m.acct_y + m.acct_h + gap
    used = m.risk_y + m.risk_h + gap + m.strat_h + gap
    m.trade_h = m.pbot - used
    m.trade_y = m.risk_y + m.risk_h + gap
    m.strat_y = m.trade_y + m.trade_h + gap
    if m.trade_h < 66:
        deficit = 66 - m.trade_h
        take1 = min(deficit, max(0, m.acct_h - 84)); m.acct_h -= take1; deficit -= take1
        take2 = min(deficit, max(0, m.risk_h - 90)); m.risk_h -= take2; deficit -= take2
        take3 = min(deficit, max(0, m.strat_h - 176)); m.strat_h -= take3
        m.acct_y = m.brand_y + m.brand_h + gap
        m.risk_y = m.acct_y + m.acct_h + gap
        m.trade_y = m.risk_y + m.risk_h + gap
        m.trade_h = 66
        m.strat_y = m.trade_y + m.trade_h + gap
    if m.strat_y + m.strat_h > m.pbot:
        m.strat_h = m.pbot - m.strat_y

    r_avail = m.pbot - M
    if r_avail < 470:
        m.pa_h = r_avail // 2 - 5
    else:
        m.pa_h = clamp(int(round((r_avail - G) * 0.545)), 300, r_avail - 150)
    m.pa_y = M
    m.eq_y = m.pa_y + m.pa_h + G
    m.eq_h = m.pbot - m.eq_y
    if m.eq_h < 140:
        m.eq_h = 140
    m.cw, m.ch = cw, ch
    return m


# ---------------------------------------------------------------- helpers
def panel_box(c, pfx, x, y, w, h):
    c.rect(x, y, w, h, PANEL, BORDER)
    c.rect(x + 1, y + 1, w - 2, 1, HILITE, HILITE)
    c.rect(x + 1, y + h - 2, w - 2, 1, SHADOW, SHADOW)


def section_head(c, pfx, x, y, w, icon, title):
    c.blit_asset(icon, x + 9, y + 5, 18, 18)
    c.txt(title, x + 33, y + 6, GOLD, 8, bold=True)


# ---------------------------------------------------------------- gauges
def gauge_raster():
    """port of X9GClear + two X9GaugeAt calls (186x58 ARGB)"""
    W, H = 186, 58
    im = Image.new("RGBA", (W, H), PANEL + (255,))

    def arc(cx, cy, r, a0, a1, thick, col):
        a = a0
        while a <= a1:
            rad = math.radians(a)
            ca, sa = math.cos(rad), math.sin(rad)
            for t in range(-(thick // 2), thick // 2 + 1):
                px = int(round(cx + (r + t) * ca))
                py = int(round(cy + (r + t) * sa))
                if 0 <= px < W and 0 <= py < H:
                    im.putpixel((px, py), col)
            a += 0.6

    def gauge_at(cx, ratio, fill):
        cy, r, th, N = 38, 27, 6, 22
        track = (34, 40, 50, 255)
        fc = fill + (255,)
        ratio = clamp(ratio, 0.0, 1.0)
        for i in range(N):
            f0 = 160.0 + (220.0 * i) / N
            f1 = 160.0 + (220.0 * (i + 1)) / N - 2.2
            c = fc if ((i + 0.5) / N) <= ratio else track
            arc(cx, cy, r, f0, f1, th, c)

    dd_d, dd_t = 1.24, 4.87
    r_d, r_t = dd_d / 2.0, dd_t / 6.5
    fill_d = GREEN if r_d < 0.7 else (AMBER if r_d < 1.0 else RED)
    fill_t = GREEN if r_t < 0.7 else (AMBER if r_t < 1.0 else RED)
    gauge_at(46, r_d, fill_d)
    gauge_at(140, r_t, fill_t)
    return im, dd_d, dd_t


def donut_raster(wr):
    """port of X9RenderDonut (44x44)"""
    S = 44
    im = Image.new("RGBA", (S, S), (18, 24, 33, 255))
    a = -90.0
    while a < 270.0:
        frac = (a + 90.0) / 360.0
        col = GREEN + (255,) if frac <= wr / 100.0 else (34, 40, 50, 255)
        rad = math.radians(a)
        ca, sa = math.cos(rad), math.sin(rad)
        rr = 13.0
        while rr <= 20.0:
            px = int(round(22 + rr * ca))
            py = int(round(22 + rr * sa))
            if 0 <= px < S and 0 <= py < S:
                im.putpixel((px, py), col)
            rr += 0.5
        a += 0.7
    # play glyph
    for ty in range(-6, 7):
        half = 6 - abs(ty) // 2
        for tx2 in range(0, half + 1):
            px, py = 20 + tx2, 22 + ty
            if 0 <= px < S and 0 <= py < S:
                im.putpixel((px, py), CYAN + (255,))
    return im


# ---------------------------------------------------------------- EQ raster
class EqRaster:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = Image.new("RGBA", (w, h), (0, 0, 0, 255))

    def put(self, x, y, argb):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px.putpixel((x, y), argb)

    def fill(self, argb):
        self.px.paste(argb, (0, 0, self.w, self.h))

    def blend(self, x, y, r, g, b, alpha):
        if not (0 <= x < self.w and 0 <= y < self.h):
            return
        dst = self.px.getpixel((x, y))
        inv = 255 - alpha
        nr = (r * alpha + dst[0] * inv) // 255
        ng = (g * alpha + dst[1] * inv) // 255
        nb = (b * alpha + dst[2] * inv) // 255
        self.px.putpixel((x, y), (nr, ng, nb, 255))

    def rect(self, x, y, w, h, argb):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.put(xx, yy, argb)

    def outline(self, x, y, w, h, argb):
        for xx in range(x, x + w):
            self.put(xx, y, argb); self.put(xx, y + h - 1, argb)
        for yy in range(y, y + h):
            self.put(x, yy, argb); self.put(x + w - 1, yy, argb)

    def hdash(self, x1, x2, py, argb, dash, gap):
        step = max(1, dash + gap)
        xx = x1
        while xx <= x2:
            end = min(xx + dash - 1, x2)
            for dx in range(xx, end + 1):
                self.put(dx, py, argb)
            xx += step

    def vdash(self, px, y1, y2, argb, dash, gap):
        step = max(1, dash + gap)
        yy = y1
        while yy <= y2:
            end = min(yy + dash - 1, y2)
            for dy in range(yy, end + 1):
                self.put(px, dy, argb)
            yy += step

    def line(self, x0, y0, x1, y1, argb, thick=1):
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx = 1 if x0 < x1 else -1
        sy = 1 if y0 < y1 else -1
        err = dx + dy
        while True:
            self.put(x0, y0, argb)
            if thick >= 2:
                self.put(x0, y0 + 1, argb)
                self.put(x0 + 1, y0, argb)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy; x0 += sx
            if e2 <= dx:
                err += dx; y0 += sy


def eq_num(v):
    iv = int(round(v))
    neg = iv < 0
    t = str(abs(iv))
    out = ""
    for i, ch in enumerate(t):
        if i > 0 and (len(t) - i) % 3 == 0:
            out += ","
        out += ch
    return ("-" if neg else "") + out


# ---------------------------------------------------------------- simulated data
def sim_data():
    d = {}
    d["balance"], d["equity"], d["free"] = 1248.75, 1265.40, 1220.15
    d["margin_level"] = 612.2
    d["daily_dd"], d["total_dd"] = 1.24, 4.87
    d["trades"] = [dict(tk=48271, tp="BUY", lots=0.10, op=2654.72,
                        sl=2651.20, tp_=2663.30, pf=24.80)]
    d["strats"] = [
        ("D1", 0, 0, 0, "2650.12", "2644.20", "2658.80", "OK"),
        ("D1", 1, 0, 0, "2651.20", "2647.30", "2658.80", "PEND"),
        ("H4", 0, 1, 0, "2652.10", "2648.30", "2660.70", "OK"),
        ("H4", 0, 0, 1, "2650.95", "2647.30", "2653.30", "OK"),
        ("H1", 0, 1, 0, "2651.70", "2647.90", "2660.00", "OK"),
        ("M5", 0, 0, 0, "2651.90", "2648.60", "2659.40", "OK"),
        ("M15", 1, 0, 1, "2653.10", "2649.50", "2662.20", "PEND"),
        ("M15", 0, 1, 0, "2653.30", "2649.90", "2663.70", "OK"),
        ("M15", 0, 0, 1, "2654.30", "2650.70", "2664.40", "OK"),
    ]
    d["pa_rows"] = [
        ("Today", 12, 10, 2, 185.50, 83.3),
        ("This Week", 64, 55, 9, 872.20, 85.9),
        ("This Month", 128, 108, 20, 1584.20, 84.4),
        ("Total", 247, 209, 38, 2847.60, 84.6),
    ]
    d["kpi"] = (247, 84.6, 2.15, 2847.60)
    return d


# ---------------------------------------------------------------- chart hole
def draw_chart_hole(c, m):
    """PREVIEW ONLY: synthetic candles + grid standing in for the native chart."""
    hx0, hx1 = m.cx0, m.cx1
    hy0, hy1 = m.hole_y0, m.hole_y1
    ps_w, ts_h = 58, 24
    ps_x = hx1 - ps_w
    ts_y = hy1 - ts_h
    hole_r = ps_x
    c.rect(hx0, hy0, hole_r - hx0, ts_y - hy0, (8, 14, 14), None)

    p_min, p_max = 2637.4, 2667.9

    def p2y(p):
        return hy0 + (p_max - p) / (p_max - p_min) * (ts_y - hy0)

    # grid
    gy = p_min
    while gy <= p_max:
        yy = int(round(p2y(gy)))
        if hy0 <= yy < ts_y:
            c.rect(hx0, yy, hole_r - hx0, 1, (22, 30, 32), None)
        gy += 5.0
    gx = hx0 + 40
    while gx < hole_r:
        c.rect(gx, hy0, 1, ts_y - hy0, (22, 30, 32), None)
        gx += 62

    # synthetic candles (preview-only)
    import random
    random.seed(9)
    n = 46
    bw_px = (hole_r - hx0 - 8) / n
    price = 2643.0
    bars = []
    for i in range(n):
        drift = 0.28 if i > 10 else 0.10
        o = price
        cl = o + random.uniform(-1.6, 2.1) + drift
        hi = max(o, cl) + random.uniform(0.2, 1.1)
        lo = min(o, cl) - random.uniform(0.2, 1.1)
        bars.append((o, cl, hi, lo))
        price = cl
    # steer the last close near the reference entry level
    adj = 2654.2 - bars[-1][1]
    bars = [(o + adj * (i + 1) / n, cl + adj * (i + 1) / n,
             hi + adj * (i + 1) / n, lo + adj * (i + 1) / n)
            for i, (o, cl, hi, lo) in enumerate(bars)]
    for i, (o, cl, hi, lo) in enumerate(bars):
        cx = int(hx0 + 4 + i * bw_px + bw_px / 2)
        up = cl >= o
        col = (32, 190, 130) if up else (235, 74, 86)
        yh, yl = int(round(p2y(hi))), int(round(p2y(lo)))
        c.rect(cx, yh, 1, yl - yh + 1, col, None)
        yo, yc = int(round(p2y(o))), int(round(p2y(cl)))
        top, bot = min(yo, yc), max(yo, yc)
        c.rect(cx - 3, top, 6, max(1, bot - top + 1), col, None)

    # dashed order lines (native trade levels in the EA)
    def dash_line(y, col):
        x = hx0
        while x < hole_r:
            c.rect(x, y, 5, 1, col, None)
            x += 9

    def tag(x_r, y, text, bg, fg):
        w = 8 + len(text) * 5
        c.rect(x_r - w, y - 7, w, 14, bg, bg)
        c.txt(text, x_r - w / 2, y, fg, 7, bold=True, mono=True, anchor="mm")

    y_tp, y_en, y_sl = int(round(p2y(2663.50))), int(round(p2y(2654.20))), int(round(p2y(2650.70)))
    dash_line(y_tp, AMBER)
    dash_line(y_en, CYAN)
    dash_line(y_sl, RED)
    tag(hole_r - 4, y_tp, "TP 2663.50", AMBER, (24, 16, 4))
    tag(hole_r - 4, y_en, "Entry 2654.20", CYAN, (6, 16, 20))
    tag(hole_r - 4, y_sl, "SL 2650.70", RED, WHITE)

    # ---- price scale
    c.rect(ps_x, hy0, ps_w, ts_y - hy0, TELEBG, BORDER2)
    c.rect(ps_x, hy0, 1, ts_y - hy0, BORDER2, BORDER2)
    step = 5.0
    p0 = math.ceil(p_min / step) * step
    pp = p0
    guard = 0
    while pp <= p_max and guard < 40:
        yy = int(round(p2y(pp)))
        if hy0 + 6 <= yy <= ts_y - 8:
            c.rect(ps_x, yy, 4, 1, DIM, DIM)
            c.txt(f"{pp:.2f}", hx1 - 6, yy - 5, MUTED, 7, mono=True, anchor="ra")
        pp += step
        guard += 1

    # ---- time scale
    c.rect(hx0, ts_y, ps_x - hx0, ts_h, TELEBG, BORDER2)
    c.rect(hx0, ts_y, ps_x - hx0, 1, BORDER2, BORDER2)
    labels = ["09 Dec 16:30", "09 Dec 17:30", "09 Dec 19:30", "09 Dec 19:30"]
    span = ps_x - hx0
    for i, s in enumerate(labels):
        lx = hx0 + int(span * (0.12 + 0.25 * i))
        c.txt(s, lx, ts_y + ts_h / 2, MUTED, 7, mono=True, anchor="lm")
    return ps_x, ts_y, ps_w, ts_h


# ---------------------------------------------------------------- left column
def render_brand(c, m):
    x, y, w, h = m.lx, m.brand_y, m.lw, m.brand_h
    tile_w = w - 286 - 14
    if tile_w < 8:
        c.blit_asset("brand_l.bmp", x, y, w - 14, h)
    else:
        c.blit_asset("brand_l.bmp", x, y, 286, h)
        c.blit_asset("brand_m.bmp", x + 286, y, tile_w, h)
    c.blit_asset("brand_r.bmp", x + w - 14, y, 14, h)


def render_account(c, m, d):
    x, y, w, h = m.lx, m.acct_y, m.lw, m.acct_h
    panel_box(c, "Acct", x, y, w, h)
    section_head(c, "AcctH", x, y, w, "ico_account.bmp", "ACCOUNT OVERVIEW")

    l1 = ["Balance", "Equity", "Free Margin"]
    v1 = ["$" + money(d["balance"]), "$" + money(d["equity"]), "$" + money(d["free"])]
    l2 = ["Margin Level", "Daily DD", "Total DD"]
    v2 = [f"{d['margin_level']:.1f}%", f"-{d['daily_dd']:.2f}%", f"-{d['total_dd']:.2f}%"]
    c2 = [GREEN if d["margin_level"] >= 100 else RED,
          RED if d["daily_dd"] > 0.005 else GREEN,
          RED if d["total_dd"] > 0.005 else GREEN]

    top = y + 30
    rows = 3
    pitch = max(18, (h - 34 - 6) // rows)
    mid_x = x + int(w * 0.50)
    val1 = x + int(w * 0.47)
    lab2 = x + int(w * 0.53)
    val2 = x + w - 12
    for i in range(rows):
        ry = top + i * pitch
        c.txt(l1[i], x + 12, ry, LABEL_L, 7)
        c.txt(v1[i], val1, ry, TEXT, 8, bold=True, mono=True, anchor="ra")
        c.txt(l2[i], lab2, ry, LABEL_L, 7)
        c.txt(v2[i], val2, ry, c2[i], 8, bold=True, mono=True, anchor="ra")
    c.rect(mid_x - 4, top - 2, 1, rows * pitch - 8, HAIR, HAIR)


def render_risk(c, m, d):
    x, y, w, h = m.lx, m.risk_y, m.lw, m.risk_h
    panel_box(c, "Risk", x, y, w, h)
    section_head(c, "RiskH", x, y, w, "ico_risk.bmp", "RISK TELEMETRY")

    g_im, dd_d, dd_t = gauge_raster()
    gx, gy = x + 10, y + 28
    c.rgba(g_im, gx, gy)
    c.txt(f"{dd_d:.2f}%", gx + 46, gy + 40, WHITE, 11, bold=True, anchor="mm")
    c.txt(f"{dd_t:.2f}%", gx + 140, gy + 40, WHITE, 11, bold=True, anchor="mm")
    c.txt("Daily DD", gx + 46, gy + 58 + 4, MUTED, 7, anchor="ma")
    c.txt("Total DD", gx + 140, gy + 58 + 4, MUTED, 7, anchor="ma")

    sx = x + 208
    sw = w - 208 - 12
    sy = y + 34
    pitch = 22
    rows = [
        ("Risk Status", "SAFE", GREEN, "dot_green.bmp"),
        ("Max Risk", "2.0%", TEXT, "dot_cyan.bmp"),
        ("SL Protection", "ON", GREEN, "dot_green.bmp"),
    ]
    for i, (lab, val, vc, dot) in enumerate(rows):
        ry = sy + i * pitch
        c.blit_asset(dot, sx, ry + 3, 8, 8)
        c.txt(lab, sx + 13, ry + 2, MUTED, 7)
        c.txt(val, sx + sw, ry + 1, vc, 8, bold=True, mono=True, anchor="ra")


def render_trades(c, m, d):
    x, y, w, h = m.lx, m.trade_y, m.lw, m.trade_h
    panel_box(c, "Trd", x, y, w, h)
    section_head(c, "TrdH", x, y, w, "ico_trades.bmp", "OPEN TRADES")

    x0 = x + 10
    iw = w - 20
    hy = y + 28
    c.rect(x0, hy, iw, 15, COLHDR, COLHDR)
    c.rect(x0, hy + 15, iw, 1, BORDER2, BORDER2)
    hc = DIM
    c.txt("Ticket", x0 + 6, hy + 3, hc, 7, bold=True)
    c.txt("Type", x0 + int(iw * 0.21), hy + 3, hc, 7, bold=True)
    c.txt("Lots", x0 + int(iw * 0.33), hy + 3, hc, 7, bold=True)
    c.txt("Open Price", x0 + int(iw * 0.52), hy + 3, hc, 7, bold=True, anchor="ra")
    c.txt("SL", x0 + int(iw * 0.68), hy + 3, hc, 7, bold=True, anchor="ra")
    c.txt("TP", x0 + int(iw * 0.82), hy + 3, hc, 7, bold=True, anchor="ra")
    c.txt("Profit", x0 + iw - 6, hy + 3, hc, 7, bold=True, anchor="ra")

    row_top = hy + 16
    pitch = 18
    for r, t in enumerate(d["trades"]):
        ry = row_top + r * pitch
        c.rect(x0, ry, iw, pitch - 1, ROW, ROW)
        c.rect(x0, ry + pitch - 1, iw, 1, HAIR, HAIR)
        tc = GREEN if t["tp"] == "BUY" else RED
        c.txt(f"#{t['tk']}", x0 + 6, ry + 4, TEXT, 7, mono=True)
        c.txt(t["tp"], x0 + int(iw * 0.21), ry + 4, tc, 7, bold=True)
        c.txt(f"{t['lots']:.2f}", x0 + int(iw * 0.33), ry + 4, TEXT, 7, mono=True)
        c.txt(f"{t['op']:.2f}", x0 + int(iw * 0.52), ry + 4, TEXT, 6, mono=True, anchor="ra")
        c.txt(f"{t['sl']:.2f}", x0 + int(iw * 0.68), ry + 4, TEXT, 6, mono=True, anchor="ra")
        c.txt(f"{t['tp_']:.2f}", x0 + int(iw * 0.82), ry + 4, TEXT, 6, mono=True, anchor="ra")
        c.txt("+$" + money(t["pf"]), x0 + iw - 6, ry + 4, GREEN, 7, bold=True, mono=True, anchor="ra")


def render_strategies(c, m, d):
    x, y, w, h = m.lx, m.strat_y, m.lw, m.strat_h
    panel_box(c, "Str", x, y, w, h)
    section_head(c, "StrH", x, y, w, "ico_strat.bmp", "9 STRATEGIES STATUS")

    x0 = x + 8
    iw = w - 16
    hy = y + 28
    c.rect(x0, hy, iw, 15, COLHDR, COLHDR)
    c.rect(x0, hy + 15, iw, 1, BORDER2, BORDER2)
    hc = DIM
    c.txt("#", x0 + int(iw * 0.035), hy + 3, hc, 7, bold=True)
    c.txt("TF", x0 + int(iw * 0.105), hy + 3, hc, 7, bold=True)
    c.txt("Pending", x0 + int(iw * 0.235), hy + 7, hc, 7, bold=True, anchor="mm")
    c.txt("Buy", x0 + int(iw * 0.335), hy + 7, hc, 7, bold=True, anchor="mm")
    c.txt("Sell", x0 + int(iw * 0.435), hy + 7, hc, 7, bold=True, anchor="mm")
    c.txt("Entry", x0 + int(iw * 0.600), hy + 3, hc, 7, bold=True, anchor="ra")
    c.txt("SL", x0 + int(iw * 0.760), hy + 3, hc, 7, bold=True, anchor="ra")
    tp_hdr_r = min(x0 + int(iw * 0.890), x0 + iw - 4 - 36)
    c.txt("TP", tp_hdr_r, hy + 3, hc, 7, bold=True, anchor="ra")
    c.txt("Status", x0 + iw - 4, hy + 3, hc, 7, bold=True, anchor="ra")

    row_top = hy + 16
    pitch = (y + h - row_top - 5) // 9
    pitch = max(13, pitch)
    c_num = x0 + int(iw * 0.035)
    c_tf = x0 + int(iw * 0.105)
    c_pend = x0 + int(iw * 0.235)
    c_buy = x0 + int(iw * 0.335)
    c_sell = x0 + int(iw * 0.435)
    c_ent = x0 + int(iw * 0.600)
    c_sl = x0 + int(iw * 0.760)
    c_tp = x0 + int(iw * 0.890)
    c_st = x0 + iw - 4

    for i, (tf, pend, buy, sell, ent, sl, tp, st) in enumerate(d["strats"]):
        if row_top + i * pitch + pitch > y + h:
            break
        ry = row_top + i * pitch
        bg = ROW if i % 2 == 0 else ROW_ALT
        c.rect(x0, ry, iw, pitch - 1, bg, bg)
        c.rect(x0, ry + pitch - 1, iw, 1, HAIR, HAIR)
        ty = ry + (pitch - 9) // 2
        cy = ry + (pitch - 11) // 2
        c.txt(str(i + 1), c_num, ty, MUTED, 7, mono=True)
        c.txt(tf, c_tf, ty, TEXT, 7, mono=True)
        # check / dash marks
        c.blit_asset("chk_a.bmp" if pend else "chk_dash.bmp", c_pend - 5, cy, 11, 11)
        c.blit_asset("chk_g.bmp" if buy else "chk_dash.bmp", c_buy - 5, cy, 11, 11)
        c.blit_asset("chk_g.bmp" if sell else "chk_dash.bmp", c_sell - 5, cy, 11, 11)
        c.txt(ent, c_ent, ty, TEXT, 7, mono=True, anchor="ra")
        c.txt(sl, c_sl, ty, TEXT, 7, mono=True, anchor="ra")
        c.txt(tp, c_tp, ty, TEXT, 7, mono=True, anchor="ra")
        stc = {"OK": GREEN, "PEND": AMBER, "SALV": RED, "OFF": DIM}[st]
        c.txt(st, c_st, ty, stc, 7, bold=True, anchor="ra")


# ---------------------------------------------------------------- center
def render_telemetry(c, m):
    x, y, w, h = m.cx0, m.tele_y, m.cx1 - m.cx0, m.tele_h
    c.rect(x, y, w, h, TELEBG, BORDER)
    c.rect(x + 1, y + 1, w - 2, 1, HILITE, HILITE)
    c.rect(x + 1, y + h - 2, w - 2, 1, SHADOW, SHADOW)
    fr = [0.0, 0.21, 0.43, 0.58, 0.78, 1.0]
    for s in range(1, 5):
        sx = x + int(w * fr[s])
        c.rect(sx, y + 10, 1, h - 20, BORDER2, BORDER2)
    lbl = ["MARKET CLOCK", "MARKET DATE", "TIME FRAME", "TRADING SESSION", "COUNTDOWN"]
    for i, s in enumerate(lbl):
        c.txt(s, x + int(w * fr[i]) + 12, y + 11, MUTED, 7, bold=True)
    c.txt("18:42:17", x + int(w * fr[0]) + 12, y + 27, WHITE, 13, bold=True, mono=True)
    c.txt("2026.12.09", x + int(w * fr[1]) + 12, y + 27, WHITE, 13, bold=True, mono=True)
    c.txt("M5", x + int(w * fr[2]) + 12, y + 27, GOLD, 13, bold=True, mono=True)
    c.txt("New York", x + int(w * fr[3]) + 12, y + 27, GREEN, 12, bold=True)
    c.txt("00:17:43", x + int(w * fr[4]) + 12, y + 27, WHITE, 13, bold=True, mono=True)


def render_header(c, m):
    x, y, w, h = m.cx0, m.hdr_y, m.cx1 - m.cx0, m.hdr_h
    c.rect(x, y, w, h, HEADBG, BORDER2)
    c.rect(x + 1, y + 1, w - 2, 1, (40, 52, 70), (40, 52, 70))
    c.rect(x + 1, y + h - 2, w - 2, 1, SHADOW, SHADOW)
    c.blit_asset("ico_bars.bmp", x + 8, y + (h - 18) // 2, 18, 18)
    ttl = "XAUUSD – M5"
    c.txt(ttl, x + 34, y + h // 2 - 7, WHITE, 10, bold=True)
    t1w = int(len(ttl) * 7.6) + 12
    c.txt("|", x + 34 + t1w, y + h // 2 - 7, DIM, 10)
    c.txt("Gold X9 Simulator", x + 44 + t1w, y + h // 2 - 6, MUTED, 9)

    bw, bh, bgap = 26, 24, 4
    btn_x0 = x + w - 8 - (3 * bw + 2 * bgap)
    # replay chip
    chip_w = 78
    chip_x = btn_x0 - 10 - chip_w
    c.blit_asset("dot_green_h.bmp", chip_x + 2, y + (h - 8) // 2, 8, 8)
    c.txt("Replay", chip_x + 16, y + h // 2 - 6, (226, 234, 240), 8, bold=True)

    c.blit_asset("hbtn_zout_n.bmp", btn_x0, y + (h - bh) // 2, bw, bh)
    c.blit_asset("hbtn_full_n.bmp", btn_x0 + bw + bgap, y + (h - bh) // 2, bw, bh)
    c.blit_asset("hbtn_set_n.bmp", btn_x0 + 2 * (bw + bgap), y + (h - bh) // 2, bw, bh)


def render_toolbar(c, m, active_tf="M5"):
    x, y, w, h = m.cx0, m.tb_y, m.cx1 - m.cx0, m.tb_h
    c.rect(x, y, w, h, TELEBG, BORDER2)
    c.rect(x + 1, y + 1, w - 2, 1, HILITE, HILITE)

    pad = 8
    avail = w - 2 * pad
    tf_gap, grp, dv = 3, 3, 16
    tg_w, tg_gap = 42, 4
    tr_w, tr_gap = 32, 4
    fixed = 6 * tf_gap + 2 * grp + 2 * dv + (4 * tg_w + 3 * tg_gap) + (3 * tr_w + 2 * tr_gap)
    tf_w = clamp((avail - fixed) // 7, 26, 40)
    tf_total = 7 * tf_w + 6 * tf_gap + 2 * grp
    tg_total = 4 * tg_w + 3 * tg_gap
    tr_total = 3 * tr_w + 2 * tr_gap
    row_w = tf_total + dv + tg_total + dv + tr_total
    cx = x + (w - row_w) // 2
    ty = y + (h - 26) // 2

    tfns = ["M1", "M5", "M15", "M30", "H1", "H4", "D1"]
    tf_x = cx
    for i, t in enumerate(tfns):
        act = (t == active_tf)
        c.blit_asset(f"tf_{'on' if act else 'off'}_n.bmp", tf_x, ty, tf_w, 26)
        c.txt(t, tf_x + tf_w // 2, ty + 13, (26, 20, 8) if act else TEXT,
              7, bold=True, anchor="mm")
        tf_x += tf_w + tf_gap
        if i == 3 or i == 5:
            tf_x += grp
    c.rect(tf_x + dv // 2 - 8, ty - 3, 1, 32, BORDER2, BORDER2)
    gx = tf_x + dv
    gy = y + (h - 38) // 2

    tgs = [("tbtn_grid_", "Grid", True), ("tbtn_orders_", "Orders", False),
           ("tbtn_swings_", "Swings", False), ("tbtn_hilo_", "High-Low", False)]
    for i, (slug, cap, on) in enumerate(tgs):
        bx = gx + i * (tg_w + tg_gap)
        c.blit_asset(slug + "n.bmp", bx, gy, tg_w, 38)
        c.txt(cap, bx + tg_w // 2, gy + 31, TEXT, 7, anchor="mm")
        if on:
            c.rect(bx, gy, tg_w, 38, None, GOLD)
    dv2x = gx + tg_total
    c.rect(dv2x + dv // 2 - 8, ty - 3, 1, 32, BORDER2, BORDER2)
    tx = dv2x + dv
    for i, slug in enumerate(["tbtn_rew_", "tbtn_play_", "tbtn_fwd_"]):
        bx = tx + i * (tr_w + tr_gap)
        c.blit_asset(slug + "n.bmp", bx, ty, tr_w, 26)


def render_dock(c, m):
    x, y, w, h = m.cx0, m.dk_y, m.cx1 - m.cx0, m.dk_h
    cap = 18
    c.blit_asset("tray_l.bmp", x, y, cap, h)
    tile_w = w - 2 * cap
    if tile_w > 0:
        c.blit_asset("tray_m.bmp", x + cap, y, tile_w, h)
    c.blit_asset("tray_r.bmp", x + w - cap, y, cap, h)

    slugs = ["dbtn_closeall_", "dbtn_closebuys_", "dbtn_closesells_", "dbtn_delpend_",
             "dbtn_be_", "dbtn_trail_", "dbtn_pause_", "dbtn_resume_", "dbtn_reset_"]
    cap1 = ["Close", "Close", "Close", "Delete", "Breakeven", "Trailing", "Pause", "Resume", "Reset"]
    cap2 = ["All", "Buys", "Sells", "Pending", "", "I-line", "", "", "Halt"]
    n = 9
    bgap = 10
    inner = w - 16
    bw = (inner - (n - 1) * bgap) // n
    bw = clamp(bw, 34, 58)
    total = n * bw + (n - 1) * bgap
    bx0 = x + (w - total) // 2
    bh = h - 10
    by = y + 5
    for i in range(n):
        bxx = bx0 + i * (bw + bgap)
        c.blit_asset(slugs[i] + "n.bmp", bxx, by, bw, bh)
        if cap2[i]:
            c.txt(cap1[i], bxx + bw // 2, by + bh - 24, WHITE, 7, bold=True, anchor="mm")
            c.txt(cap2[i], bxx + bw // 2, by + bh - 13, WHITE, 7, bold=True, anchor="mm")
        else:
            c.txt(cap1[i], bxx + bw // 2, by + bh - 18, WHITE, 7, bold=True, anchor="mm")


def render_footer(c, m):
    c.blit_asset("footer_glow.bmp", 0, m.foot_y, m.cw, m.foot_h)


# ---------------------------------------------------------------- right column
def render_pa(c, m, d):
    px, py, pw, ph = m.rx, m.pa_y, m.rw, m.pa_h
    panel_box(c, "PA", px, py, pw, ph)
    c.blit_asset("ico_pa.bmp", px + 10, py + 7, 18, 18)
    c.txt("PROFIT ANALYZER", px + 34, py + 9, GOLD, 9, bold=True)

    per = ["ALL", "TDAY", "W1", "MN"]
    chip_w, chip_h, chip_g = 44, 18, 4
    chips_w = 4 * chip_w + 3 * chip_g
    chip_x0 = px + pw - 10 - chips_w
    for i, s in enumerate(per):
        bx = chip_x0 + i * (chip_w + chip_g)
        act = (i == 0)
        c.blit_asset(f"chip_{'on' if act else 'off'}.bmp" if False else
                     ("chip_on_n.bmp" if act else "chip_n.bmp"), bx, py + 8, chip_w, chip_h)
        c.txt(s, bx + chip_w // 2, py + 17, (26, 20, 8) if act else MUTED,
              7, bold=True, anchor="mm")

    ky = py + 36
    kh = clamp(int(ph * 0.27), 78, 104)
    kg = 6
    kw = (pw - 24 - 3 * kg) // 4
    k_lbl = ["Total Trades", "Win Rate", "Profit Factor", "Net Profit"]
    trd, wr, pf, net = d["kpi"]
    k_val = [str(trd), f"{wr:.1f}%", f"{pf:.2f}", "+$" + money(net)]
    k_clr = [TEXT, GREEN if wr >= 50 else AMBER, GREEN if pf >= 1.2 else AMBER, GREEN]
    for i2 in range(4):
        kx = px + 12 + i2 * (kw + kg)
        c.rect(kx, ky, kw, kh, CARD, BORDER2)
        c.rect(kx + 1, ky + 1, kw - 2, 1, HILITE, HILITE)
        c.txt(k_lbl[i2], kx + 8, ky + 7, MUTED, 7)
        vfs = 11 if (i2 == 3 and kw < 92) else 13
        c.txt(k_val[i2], kx + 8, ky + 22, k_clr[i2], vfs, bold=True, mono=True)
        if i2 == 1:
            dn = donut_raster(wr)
            dx = kx + kw // 2 - 22
            dy = ky + kh - 44 - 4
            if dy < ky + 42:
                dy = ky + 42
            c.rgba(dn, dx, dy)
        else:
            c.blit_asset(f"kpi_{i2 + 1 if i2 < 1 else i2 + 1}.bmp" if i2 != 1 else "",
                         kx + 8, ky + kh - 28, 30, 24) if False else None
            icon = {0: "kpi_1.bmp", 2: "kpi_3.bmp", 3: "kpi_4.bmp"}[i2]
            c.blit_asset(icon, kx + 8, ky + kh - 28, 30, 24)

    sy = ky + kh + 12
    c.txt("RECENT PERFORMANCE", px + 12, sy, GOLD, 8, bold=True)
    hy = sy + 20
    x0 = px + 12
    iw = pw - 24
    c.rect(x0, hy, iw, 16, COLHDR, COLHDR)
    c_trd = x0 + int(iw * 0.34)
    c_win = x0 + int(iw * 0.50)
    c_los = x0 + int(iw * 0.655)
    c_pro = x0 + int(iw * 0.86)
    c_wr = x0 + iw - 6
    hc = DIM
    c.txt("Period", x0 + 6, hy + 4, hc, 7, bold=True)
    c.txt("Trades", c_trd, hy + 4, hc, 7, bold=True, anchor="ra")
    c.txt("Wins", c_win, hy + 4, hc, 7, bold=True, anchor="ra")
    c.txt("Losses", c_los, hy + 4, hc, 7, bold=True, anchor="ra")
    c.txt("Profit", c_pro, hy + 4, hc, 7, bold=True, anchor="ra")
    c.txt("Win %", c_wr, hy + 4, hc, 7, bold=True, anchor="ra")

    r_top = hy + 17
    foot_y = py + ph - 18
    pitch = clamp((foot_y - r_top - 4) // 4, 20, 34)
    for r, (lab, tr, wi, lo, pnl, wpc) in enumerate(d["pa_rows"]):
        ry = r_top + r * pitch
        if ry + pitch > foot_y:
            break
        is_tot = (r == 3)
        bg = ROW_ALT if (is_tot or r % 2) else ROW
        c.rect(x0, ry, iw, pitch - 1, bg, bg)
        c.rect(x0, ry + pitch - 1, iw, 1, HAIR, HAIR)
        if is_tot:
            c.rect(x0, ry, iw, 1, GOLD, GOLD)
        ty = ry + (pitch - 9) // 2
        pnl_c = GREEN if pnl > 0.005 else (RED if pnl < -0.005 else MUTED)
        wr_c = GREEN if wpc >= 50 else AMBER
        c.txt(lab, x0 + 6, ty, WHITE if is_tot else TEXT, 7, bold=is_tot)
        c.txt(str(tr), c_trd, ty, TEXT, 7, mono=True, anchor="ra")
        c.txt(str(wi), c_win, ty, GREEN, 7, mono=True, anchor="ra")
        c.txt(str(lo), c_los, ty, RED, 7, mono=True, anchor="ra")
        c.txt("+$" + money(pnl), c_pro, ty, pnl_c, 7, bold=True, mono=True, anchor="ra")
        c.txt(f"{wpc:.1f}%", c_wr, ty, wr_c, 7, bold=True, mono=True, anchor="ra")


def render_eq(c, m):
    ex = m.rx + 12
    ey = m.eq_y
    ew = m.rw - 24
    eh = m.eq_h
    panel_box(c, "EQ", m.rx, ey, m.rw, eh)
    c.blit_asset("ico_eq.bmp", ex, ey + 7, 18, 18)
    c.txt("EQUITY CURVE", ex + 24, ey + 9, GOLD, 9, bold=True)
    lg_x = ex + ew - 150
    c.blit_asset("dot_cyan.bmp", lg_x, ey + 13, 8, 8)
    c.blit_asset("dot_gold.bmp", lg_x + 74, ey + 13, 8, 8)
    c.txt("Equity", lg_x + 12, ey + 11, TEXT, 7)
    c.txt("HWM", lg_x + 86, ey + 11, GOLD, 7)

    pad_r, pad_b, plot_pad_t = 54, 20, 10
    canvas_y = ey + 30
    bh = eh - 30 - 42
    if bh < 70:
        bh = 70
    bw = ew
    canvas_x = ex

    # synthetic equity curve (preview-only)
    import random
    random.seed(4)
    n = 110
    raw = []
    v = 950.0
    for i in range(n):
        v += random.uniform(-2.5, 7.5) + (2.2 if i % 17 == 0 else 0)
        if v < 930:
            v = 930 + random.uniform(0, 4)
        raw.append(v)
    lo, hi = min(raw), max(raw)
    # affine-map so the padded range lands on round hundreds (900..1300)
    s_eq = [933.33 + (x - lo) / (hi - lo) * (1266.66 - 933.33) for x in raw]
    s_hwm = [min(v2 + 18 + i * 0.35, 1258.0) for i, v2 in enumerate(s_eq)]

    v_min, v_max = min(s_eq), max(s_eq)
    if m.eq_show_hwm if hasattr(m, "eq_show_hwm") else True:
        v_max = max(v_max, max(s_hwm))
    span = v_max - v_min
    start_eq, cur_eq = s_eq[0], s_eq[-1]
    if span < max(10.0, start_eq * 0.002):
        pad = max(10.0, start_eq * 0.002)
        v_min -= pad; v_max += pad
    else:
        v_min -= span * 0.10; v_max += span * 0.10

    plot_x, plot_y = 8, plot_pad_t
    plot_w = bw - pad_r - plot_x
    plot_h = bh - pad_b - plot_y
    if plot_w < 20 or plot_h < 20:
        plot_w = plot_h = 20

    eq = EqRaster(bw, bh)
    eq.fill((11, 16, 24, 255))
    eq.outline(0, 0, bw, bh, (35, 43, 54, 255))
    grid_steps = 4
    for g in range(grid_steps + 1):
        gy2 = plot_y + int(round(g / grid_steps * plot_h))
        eq.hdash(plot_x, plot_x + plot_w, gy2, (26, 34, 48, 255), 2, 4)
    for vg in range(1, 5):
        vx = plot_x + int(round(vg / 5.0 * plot_w))
        eq.vdash(vx, plot_y, plot_y + plot_h, (26, 34, 48, 255), 2, 4)

    def val2y(val):
        denom = max(1e-6, v_max - v_min)
        frac = clamp((val - v_min) / denom, 0.0, 1.0)
        return plot_y + plot_h - int(round(frac * plot_h))

    base_y = val2y(start_eq)
    eq.hdash(plot_x, plot_x + plot_w, base_y, (86, 94, 114, 255), 4, 4)

    pxs = [plot_x + int(round(i / (n - 1) * plot_w)) for i in range(n)]
    py_eq = [val2y(v) for v in s_eq]
    py_hw = [val2y(v) for v in s_hwm]

    bottom_y = plot_y + plot_h
    fill = (40, 110, 190)
    for i in range(n - 1):
        x0a, y0a = pxs[i], py_eq[i]
        x1a, y1a = pxs[i + 1], py_eq[i + 1]
        dxa = max(1, x1a - x0a)
        for px2 in range(x0a, x1a + 1):
            frac = (px2 - x0a) / dxa
            py_top = int(round(y0a + frac * (y1a - y0a)))
            col_h = max(1, bottom_y - py_top)
            for yy in range(py_top, bottom_y + 1):
                vfrac = (yy - py_top) / col_h
                alpha = int(round(78.0 * (1 - vfrac) ** 2))
                if alpha > 2:
                    eq.blend(px2, yy, fill[0], fill[1], fill[2], alpha)

    for i in range(0, n - 1, 2):
        eq.line(pxs[i], py_hw[i], pxs[i + 1], py_hw[i + 1], (213, 172, 72, 255), 1)
    for i in range(n - 1):
        eq.line(pxs[i], py_eq[i], pxs[i + 1], py_eq[i + 1], (49, 200, 232, 255), 2)
    lx, ly = pxs[-1], py_eq[-1]
    eq.rect(lx - 3, ly - 3, 7, 7, (49, 200, 232, 255))
    eq.outline(lx - 3, ly - 3, 7, 7, (255, 255, 255, 255))

    c.rgba(eq.px, canvas_x, canvas_y)

    for g2 in range(grid_steps + 1):
        gy3 = plot_y + int(round(g2 / grid_steps * plot_h))
        gv = v_max - g2 / grid_steps * (v_max - v_min)
        c.txt(eq_num(gv), canvas_x + plot_x + plot_w + 48, canvas_y + gy3 - 5,
              MUTED, 7, mono=True, anchor="ra")

    emons = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
             "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    xs = [("Nov", 15), ("Nov", 29), ("Dec", 6), ("Dec", 9)]
    for dd, (mon, day) in enumerate(xs):
        dtxt = f"{mon} {day:02d}"
        lxx = canvas_x + plot_x + int(round(dd / 3.0 * plot_w))
        if dd == 0:
            c.txt(dtxt, lxx, canvas_y + bh - 15, MUTED, 7, mono=True)
        elif dd == 3:
            c.txt(dtxt, canvas_x + plot_x + plot_w, canvas_y + bh - 15, MUTED,
                  7, mono=True, anchor="ra")
        else:
            c.txt(dtxt, lxx, canvas_y + bh - 9, MUTED, 7, mono=True, anchor="mm")

    by2 = ey + eh - 30
    c.blit_asset("chip_on_n.bmp", ex, by2, 52, 20)
    c.txt("ALL", ex + 26, by2 + 10, (26, 20, 8), 7, bold=True, anchor="mm")
    c.blit_asset("chip_n.bmp", ex + 58, by2, 58, 20)
    c.txt("TODAY", ex + 87, by2 + 10, MUTED, 7, bold=True, anchor="mm")
    c.blit_asset("chip_n.bmp", ex + 122, by2, 52, 20)
    c.txt("HWM", ex + 148, by2 + 10, MUTED, 7, bold=True, anchor="mm")
    c.blit_asset("hbtn_full_n.bmp", ex + ew - 26, by2 - 1, 26, 22)


# ---------------------------------------------------------------- main
def render(w=1365, h=768):
    m = x9layout(w, h)
    c = Canvas(w, h, PAGE)
    d = sim_data()

    # native chart shows through the hole (preview scaffolding)
    draw_chart_hole(c, m)

    # center chrome
    render_header(c, m)
    render_telemetry(c, m)
    render_toolbar(c, m)
    render_dock(c, m)
    render_footer(c, m)

    # left column
    render_brand(c, m)
    render_account(c, m, d)
    render_risk(c, m, d)
    render_trades(c, m, d)
    render_strategies(c, m, d)

    # right column
    render_pa(c, m, d)
    render_eq(c, m)

    return c.img, m


def main():
    w = int(sys.argv[1]) if len(sys.argv) > 1 else 1365
    h = int(sys.argv[2]) if len(sys.argv) > 2 else 768
    out_dir = os.path.join(ROOT, "preview")
    os.makedirs(out_dir, exist_ok=True)
    img, m = render(w, h)
    out = os.path.join(out_dir, f"goldx9_{w}x{h}.png")
    img.save(out)
    print(f"saved {out}")

    # side-by-side against the reference (same size only)
    if os.path.exists(REF) and (w, h) == (1365, 768):
        ref = Image.open(REF).convert("RGB")
        sheet = Image.new("RGB", (w, h * 2 + 8), (30, 30, 30))
        sheet.paste(ref, (0, 0))
        sheet.paste(img, (0, h + 8))
        cmp_out = os.path.join(out_dir, "compare_ref_vs_preview.png")
        sheet.save(cmp_out)
        print(f"saved {cmp_out}")


if __name__ == "__main__":
    main()
