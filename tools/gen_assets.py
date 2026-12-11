#!/usr/bin/env python3
"""
Gold X9 v5.27 — UI asset pipeline (Phase 7)
============================================
Generates the complete BMP skin pack for the reference-locked dashboard:
  * brand header plate (brushed metal + gold bars logo + wordmark)
  * command-dock tray + 9 premium 3-state buttons (normal/hover/pressed)
  * chart toolbar: TF pills (off/on), view toggles, transport, zoom (3-state)
  * chart header icon buttons, generic chips (3-state, normal/active)
  * section header icons, KPI decorative icons, legend dots, footer glow

Palette + geometry are sampled from the approved reference image.
Output: MQL4/Images/GoldX9/*.bmp   (MT4 native 24-bit BMP, no alpha)

Usage:  .venv/bin/python tools/gen_assets.py
"""

import math
import os
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "MQL4", "Images", "GoldX9")
FONT_DIR = "/usr/share/fonts/truetype/dejavu"

# ----------------------------------------------------------------------------
# Palette sampled from the approved reference
# ----------------------------------------------------------------------------
PAGE_BG   = (4, 8, 14)
PANEL_BG  = (13, 18, 26)
BORDER    = (59, 65, 75)
BORDER_DK = (34, 40, 50)
GOLD      = (213, 172, 72)
GOLD_LT   = (244, 212, 123)
GOLD_DK   = (143, 113, 48)
GREEN     = (32, 217, 138)
RED       = (240, 68, 85)
AMBER     = (240, 166, 60)
CYAN      = (49, 200, 232)
PURPLE    = (164, 91, 255)
BLUE      = (90, 178, 255)
TURQUOISE = (45, 212, 191)
TEXT      = (230, 237, 245)
MUTED     = (138, 148, 166)

os.makedirs(OUT, exist_ok=True)
COUNT = 0


def font(size, bold=True):
    name = "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"
    return ImageFont.truetype(os.path.join(FONT_DIR, name), size)


def save(img, name, bg=PAGE_BG):
    """save as 24-bit BMP; RGBA layers are composited onto bg (no alpha in BMP)"""
    global COUNT
    if img.mode == "RGBA":
        base = Image.new("RGB", img.size, bg)
        base.paste(img, (0, 0), img)
        img = base
    img.convert("RGB").save(os.path.join(OUT, name), "BMP")
    COUNT += 1


def vgrad(size, top, bot, radius=0):
    """vertical gradient rounded-rect layer"""
    w, h = size
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(round(top[i] + (bot[i] - top[i]) * t)) for i in range(3))
        for x in range(w):
            px[x, y] = (c[0], c[1], c[2], 255)
    if radius > 0:
        mask = Image.new("L", size, 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, w - 1, h - 1], radius, fill=255)
        img.putalpha(mask)
    return img


def lighten(c, f):
    return tuple(min(255, int(round(v + (255 - v) * f))) for v in c)


def darken(c, f):
    return tuple(int(round(v * (1 - f))) for v in c)


def blend(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def bevel_edge(img, radius=0, hi=(255, 255, 255, 60), lo=(0, 0, 0, 110)):
    """1px inner highlight top / shadow bottom for depth"""
    w, h = img.size
    d = ImageDraw.Draw(img)
    if radius:
        d.rounded_rectangle([0, 0, w - 1, h - 1], radius, outline=lo)
        d.line([(radius, 0), (w - 1 - radius, 0)], fill=hi)
    else:
        d.line([(0, 0), (w - 1, 0)], fill=hi)
        d.line([(0, h - 1), (w - 1, h - 1)], fill=lo)
    return img


# ============================================================================
# 1. BRAND HEADER — brushed metal plate with gold-bars logo + wordmark
# ============================================================================
def gold_bars(draw, x, y, s=1.0, small=False):
    """isometric gold ingot stack"""
    def bar(bx, by, bw, bh, top_c, face_c, side_c):
        # top face (parallelogram)
        draw.polygon([(bx, by + bh * 0.32), (bx + bw * 0.24, by),
                      (bx + bw, by), (bx + bw * 0.76, by + bh * 0.32)], fill=top_c)
        # front face
        draw.polygon([(bx, by + bh * 0.32), (bx + bw * 0.76, by + bh * 0.32),
                      (bx + bw * 0.76, by + bh), (bx, by + bh)], fill=face_c)
        # right face
        draw.polygon([(bx + bw * 0.76, by + bh * 0.32), (bx + bw, by),
                      (bx + bw, by + bh * 0.68), (bx + bw * 0.76, by + bh)], fill=side_c)

    if small:  # single row of three bars
        w = int(9 * s); h = int(7 * s)
        bar(x, y + int(9 * s), w, h, (250, 214, 110), (206, 150, 34), (150, 104, 20))
        bar(x + int(11 * s), y + int(9 * s), w, h, (250, 214, 110), (216, 160, 40), (156, 110, 22))
        bar(x + int(5 * s), y + int(1 * s), w, h, (255, 226, 130), (226, 170, 46), (162, 116, 24))
    else:
        w = int(16 * s); h = int(11 * s)
        bar(x, y + int(16 * s), w, h, (248, 210, 104), (202, 146, 32), (146, 100, 18))
        bar(x + int(19 * s), y + int(16 * s), w, h, (248, 210, 104), (212, 156, 38), (152, 106, 20))
        bar(x + int(38 * s), y + int(16 * s), w, h, (248, 210, 104), (206, 150, 34), (148, 102, 18))
        bar(x + int(9 * s), y + int(7 * s), w, h, (252, 220, 120), (220, 164, 42), (158, 112, 22))
        bar(x + int(28 * s), y + int(7 * s), w, h, (252, 220, 120), (226, 170, 46), (162, 116, 24))
        bar(x + int(18 * s), y - int(2 * s), w, h, (255, 230, 138), (234, 178, 52), (168, 120, 26))


def brushed_metal(w, h):
    """horizontal brushed graphite plate (tiles seamlessly in X: pure vertical profile)"""
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        # vertical profile: bright top edge, body, darker bottom
        if y == 0:
            base = (152, 157, 160)
        elif t < 0.14:
            base = blend((152, 157, 160), (86, 90, 93), (t - 0.02) / 0.12)
        elif t < 0.8:
            base = (97, 101, 104)
        else:
            base = blend((97, 101, 104), (58, 61, 63), (t - 0.8) / 0.2)
        # horizontal brushed streaks (constant along X -> seamless tiles)
        stripe = ((y * 7919) % 11) - 5
        stripe2 = ((y * 6151) % 7) - 3
        for x in range(w):
            j = stripe + stripe2 + (((x * 3571) % 3) - 1)
            v = (max(0, min(255, base[0] + j)),
                 max(0, min(255, base[1] + j)),
                 max(0, min(255, base[2] + j)))
            px[x, y] = v
    return img


def gen_brand():
    # --- brand_l: bullion badge + gold wordmark on brushed metal -----------
    W, H = 286, 70
    R = 10
    PAGE = PAGE_BG

    def rounded_left(img, radius):
        mask = Image.new("L", img.size, 255)
        md = ImageDraw.Draw(mask)
        md.rectangle([0, 0, radius, img.size[1]], fill=0)
        md.pieslice([0, 0, 2 * radius, 2 * radius], 180, 270, fill=255)
        md.pieslice([0, img.size[1] - 2 * radius, 2 * radius, img.size[1]], 90, 180, fill=255)
        md.rectangle([radius, 0, img.size[0], img.size[1]], fill=255)
        out = Image.new("RGB", img.size, PAGE)
        out.paste(img, (0, 0), mask)
        return out

    def rivet(d, cx, cy, r=5):
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(52, 55, 57),
                  outline=(146, 150, 154))
        d.ellipse([cx - r + 1, cy - r + 1, cx + r - 1, cy + r - 1],
                  outline=(96, 100, 104))
        d.line([(cx - 2, cy + 2), (cx + 2, cy - 2)], fill=(30, 32, 34), width=2)
        d.point((cx - 1, cy - 2), fill=(190, 194, 198))

    img = brushed_metal(W, H)
    img = rounded_left(img, R)
    d = ImageDraw.Draw(img)
    # border: top highlight, bottom shade, left arcs + edge
    d.line([(R, 0), (W - 1, 0)], fill=(178, 183, 186))
    d.line([(R, H - 1), (W - 1, H - 1)], fill=(34, 36, 38))
    d.line([(0, R), (0, H - R)], fill=(120, 125, 128))
    d.arc([0, 0, 2 * R, 2 * R], 180, 270, fill=(150, 155, 158))
    d.arc([0, H - 2 * R, 2 * R, H], 90, 180, fill=(90, 94, 97))
    d.line([(R, 1), (W - 2, 1)], fill=(160, 165, 168))
    # rivets
    rivet(d, 16, 15)
    rivet(d, 16, H - 15)
    # bullion badge directly on the plate
    gold_bars(d, 34, 15, s=1.05)
    # wordmark "Gold X9" gold gradient
    f = font(27)
    txt = "Gold X9"
    tb = d.textbbox((0, 0), txt, font=f)
    tw = tb[2] - tb[0]
    grad = Image.new("RGBA", (tw + 4, tb[3] - tb[1] + 6), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grad)
    gh = grad.size[1]
    for yy in range(gh):
        t = yy / max(1, gh - 1)
        c = blend((252, 226, 142), (186, 134, 34), min(1.0, t * 1.15))
        gd.line([(0, yy), (grad.size[0], yy)], fill=(c[0], c[1], c[2], 255))
    mask = Image.new("L", grad.size, 0)
    ImageDraw.Draw(mask).text((0, 0), txt, font=f, fill=255)
    grad.putalpha(mask)
    img.paste(grad, (94, 11), grad)
    d = ImageDraw.Draw(img)
    # subtitle
    f2 = font(11, bold=False)
    d.text((96, 45), "Multi-Strategy EA v5.27", font=f2, fill=(216, 221, 228))
    save(img, "brand_l.bmp")

    # --- brand_m: seamless brushed tile ------------------------------------
    save(brushed_metal(16, H), "brand_m.bmp")

    # --- brand_r: right bevel cap (rounded right corners + rivets) ---------
    r = brushed_metal(14, H)
    # round the RIGHT corners
    mask = Image.new("L", r.size, 255)
    md = ImageDraw.Draw(mask)
    rr = 10
    md.rectangle([r.size[0] - rr, 0, r.size[0], r.size[1]], fill=0)
    md.pieslice([r.size[0] - 2 * rr, 0, r.size[0], 2 * rr], 270, 360, fill=255)
    md.pieslice([r.size[0] - 2 * rr, r.size[1] - 2 * rr, r.size[0], r.size[1]], 0, 90, fill=255)
    md.rectangle([0, 0, r.size[0] - rr, r.size[1]], fill=255)
    rout = Image.new("RGB", r.size, PAGE)
    rout.paste(r, (0, 0), mask)
    rd = ImageDraw.Draw(rout)
    rd.line([(0, 0), (13 - rr, 0)], fill=(178, 183, 186))
    rd.line([(0, H - 1), (13 - rr, H - 1)], fill=(34, 36, 38))
    rd.arc([13 - 2 * rr, 0, 13, 2 * rr], 270, 360, fill=(150, 155, 158))
    rd.arc([13 - 2 * rr, H - 2 * rr, 13, H], 0, 90, fill=(90, 94, 97))
    rd.line([(13, rr), (13, H - rr)], fill=(60, 63, 66))
    rivet(rd, 7, 15)
    rivet(rd, 7, H - 15)
    save(rout, "brand_r.bmp")


# ============================================================================
# 2. COMMAND DOCK — tray + 9 premium buttons (n/h/p states)
# ============================================================================
DOCK = [
    # slug,        top (sampled from reference), bottom (near-black), icon, kind
    ("closeall",   (96, 22, 21),  (18, 12, 13), (255, 96, 108), "x"),
    ("closebuys",  (14, 62, 33),  (9, 18, 13),  (64, 226, 142), "cart_up"),
    ("closesells", (90, 20, 23),  (18, 12, 13), (255, 108, 116), "cart_dn"),
    ("delpend",    (100, 67, 19), (20, 15, 8),  (255, 186, 80),  "trash"),
    ("be",         (30, 66, 114), (9, 14, 26),  (94, 180, 255),  "scales"),
    ("trail",      (66, 19, 92),  (16, 10, 28), (168, 96, 255),  "trend"),
    ("pause",      (6, 46, 88),   (8, 14, 28),  (52, 204, 236),  "pause"),
    ("resume",     (14, 66, 34),  (9, 19, 14),  (34, 221, 140),  "play"),
    ("reset",      (2, 78, 84),   (7, 22, 24),  (48, 216, 199),  "reset"),
]


def dock_icon(d, kind, cx, cy, col, s=1.0):
    """draw a dock icon centered at (cx, cy)"""
    w = int(3 * s)
    if kind == "x":
        r = int(9 * s)
        d.line([(cx - r, cy - r), (cx + r, cy + r)], fill=col, width=w + 1)
        d.line([(cx + r, cy - r), (cx - r, cy + r)], fill=col, width=w + 1)
    elif kind in ("cart_up", "cart_dn"):
        # basket
        d.rounded_rectangle([cx - 10 * s, cy - 5 * s, cx + 8 * s, cy + 5 * s],
                            radius=int(2 * s), outline=col, width=max(2, int(2 * s)))
        d.line([(cx - 13 * s, cy - 8 * s), (cx - 10 * s, cy - 5 * s)], fill=col,
               width=max(2, int(2 * s)))
        d.ellipse([cx - 8 * s, cy + 6 * s, cx - 3 * s, cy + 11 * s], outline=col,
                  width=max(2, int(2 * s)))
        d.ellipse([cx + 2 * s, cy + 6 * s, cx + 7 * s, cy + 11 * s], outline=col,
                  width=max(2, int(2 * s)))
        # arrow up/down above basket
        ay = cy - 12 * s
        if kind == "cart_up":
            d.line([(cx - 1, cy - 6 * s), (cx - 1, ay + 4 * s)], fill=col, width=w)
            d.polygon([(cx - 1, ay - 2 * s), (cx - 5 * s, ay + 5 * s),
                       (cx + 3 * s, ay + 5 * s)], fill=col)
        else:
            d.line([(cx - 1, ay - 4 * s), (cx - 1, cy - 8 * s)], fill=col, width=w)
            d.polygon([(cx - 1, ay + 2 * s), (cx - 5 * s, ay - 5 * s),
                       (cx + 3 * s, ay - 5 * s)], fill=col)
    elif kind == "trash":
        d.rectangle([cx - 7 * s, cy - 5 * s, cx + 7 * s, cy + 10 * s],
                    outline=col, width=max(2, int(2 * s)))
        d.rectangle([cx - 9 * s, cy - 8 * s, cx + 9 * s, cy - 5 * s], fill=col)
        d.line([(cx - 3 * s, cy - 11 * s), (cx + 3 * s, cy - 11 * s)], fill=col,
               width=max(2, int(2 * s)))
        for i in (-3, 0, 3):
            d.line([(cx + i * s, cy - 2 * s), (cx + i * s, cy + 7 * s)],
                   fill=col, width=max(1, int(1.5 * s)))
    elif kind == "scales":
        d.line([(cx, cy - 10 * s), (cx, cy + 9 * s)], fill=col, width=w)
        d.line([(cx - 10 * s, cy - 6 * s), (cx + 10 * s, cy - 6 * s)], fill=col, width=w)
        d.line([(cx - 12 * s, cy + 9 * s), (cx + 12 * s, cy + 9 * s)], fill=col, width=w)
        for sx in (-10, 10):
            d.line([(cx + sx * s, cy - 6 * s), (cx + (sx - 4) * s, cy + 2 * s)],
                   fill=col, width=max(1, int(1.5 * s)))
            d.line([(cx + sx * s, cy - 6 * s), (cx + (sx + 4) * s, cy + 2 * s)],
                   fill=col, width=max(1, int(1.5 * s)))
            d.arc([cx + (sx - 5) * s, cy - 1 * s, cx + (sx + 5) * s, cy + 7 * s],
                  0, 180, fill=col, width=max(2, int(2 * s)))
        d.ellipse([cx - 2 * s, cy - 12 * s, cx + 2 * s, cy - 8 * s], fill=col)
    elif kind == "trend":
        pts = [(cx - 11 * s, cy + 8 * s), (cx - 3 * s, cy + 1 * s),
               (cx + 2 * s, cy + 5 * s), (cx + 11 * s, cy - 7 * s)]
        d.line(pts, fill=col, width=w + 1, joint="curve")
        d.polygon([(cx + 12 * s, cy - 9 * s), (cx + 3 * s, cy - 8 * s),
                   (cx + 11 * s, cy)], fill=col)
    elif kind == "pause":
        d.rectangle([cx - 7 * s, cy - 9 * s, cx - 2 * s, cy + 9 * s], fill=col)
        d.rectangle([cx + 2 * s, cy - 9 * s, cx + 7 * s, cy + 9 * s], fill=col)
    elif kind == "play":
        d.polygon([(cx - 6 * s, cy - 10 * s), (cx + 9 * s, cy), (cx - 6 * s, cy + 10 * s)],
                  fill=col)
    elif kind == "reset":
        box = [cx - 9 * s, cy - 9 * s, cx + 9 * s, cy + 9 * s]
        d.arc(box, start=300, end=200, fill=col, width=w + 1)
        # arrow head at top-right of arc
        ax, ay = cx + int(9 * s * math.cos(math.radians(300))), \
                 cy + int(9 * s * math.sin(math.radians(300)))
        d.polygon([(ax + 4 * s, ay - 1 * s), (ax - 4 * s, ay - 3 * s),
                   (ax + 1 * s, ay + 5 * s)], fill=col)


def dock_button(slug, top, bot, icon_col, kind, state):
    W, H = 54, 72
    if state == "h":
        top, bot = lighten(top, 0.14), lighten(bot, 0.14)
    elif state == "p":
        top, bot = darken(top, 0.16), darken(bot, 0.10)
    img = vgrad((W, H), top, bot, radius=9)
    d = ImageDraw.Draw(img)
    # inner top highlight + bottom shade for bevel depth
    d.rounded_rectangle([1, 1, W - 2, H - 2], radius=8,
                        outline=lighten(top, 0.22) + (150,))
    d.line([(10, H - 3), (W - 11, H - 3)], fill=(0, 0, 0, 120))
    if state == "p":
        d.rounded_rectangle([0, 0, W - 1, H - 1], radius=9, outline=(0, 0, 0, 160))
    # soft inner glow behind icon
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([W // 2 - 20, 6, W // 2 + 20, 46], fill=icon_col + (36,))
    img = Image.alpha_composite(img, glow)
    d = ImageDraw.Draw(img)
    dock_icon(d, kind, W // 2, 26, icon_col, s=1.15)
    save(img, f"dbtn_{slug}_{state}.bmp", bg=(15, 19, 25))


def gen_dock():
    # tray: left cap / tile / right cap
    TW, TH = 18, 78
    for name, cap in (("tray_l", "l"), ("tray_m", "m"), ("tray_r", "r")):
        img = vgrad((TW if cap != "m" else 16, TH), (19, 24, 32), (11, 14, 20))
        d = ImageDraw.Draw(img)
        w = img.size[0]
        if cap == "l":
            d.line([(0, 0), (w - 1, 0)], fill=(52, 60, 72))
            d.line([(0, TH - 1), (w - 1, TH - 1)], fill=(5, 7, 10))
            d.line([(0, 0), (0, TH - 1)], fill=(64, 72, 84))
            d.rounded_rectangle([0, 0, w + 6, TH - 1], radius=8, outline=(44, 51, 62))
        elif cap == "r":
            d.line([(0, 0), (w - 1, 0)], fill=(52, 60, 72))
            d.line([(0, TH - 1), (w - 1, TH - 1)], fill=(5, 7, 10))
            d.line([(w - 1, 0), (w - 1, TH - 1)], fill=(30, 35, 44))
            d.rounded_rectangle([-6, 0, w - 1, TH - 1], radius=8, outline=(44, 51, 62))
        else:
            d.line([(0, 0), (w - 1, 0)], fill=(46, 53, 64))
            d.line([(0, TH - 1), (w - 1, TH - 1)], fill=(5, 7, 10))
        save(img, name + ".bmp", bg=PAGE_BG)

    for slug, top, bot, ic, kind in DOCK:
        for st in ("n", "h", "p"):
            dock_button(slug, top, bot, ic, kind, st)


# ============================================================================
# 3. CHART TOOLBAR — TF pills, view toggles, transport, zoom
# ============================================================================
def pill(w, h, top, bot, border, state, radius=6):
    if state == "h":
        top, bot = lighten(top, 0.15), lighten(bot, 0.15)
        border = lighten(border, 0.2)
    elif state == "p":
        top, bot = darken(top, 0.15), darken(bot, 0.08)
        border = darken(border, 0.2)
    img = vgrad((w, h), top, bot, radius=radius)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, w - 1, h - 1], radius=radius, outline=border)
    d.line([(radius, 1), (w - 1 - radius, 1)], fill=lighten(top, 0.25) + (160,))
    if state == "p":
        d.rounded_rectangle([0, 0, w - 1, h - 1], radius=radius, outline=(0, 0, 0, 150))
    return img


def gen_toolbar():
    # TF pills off / on
    for variant, top, bot, bd in (
            ("off", (24, 27, 32), (15, 17, 21), (48, 55, 64)),
            ("on", (236, 196, 96), (190, 141, 48), (248, 220, 140))):
        for st in ("n", "h", "p"):
            save(pill(40, 26, top, bot, bd, st, radius=6), f"tf_{variant}_{st}.bmp", bg=PAGE_BG)

    # view toggles (icon + room for caption below inside 46x40)
    def toggle_icon(kind, col, state="n"):
        top, bot, bd = (24, 28, 34), (15, 18, 23), (50, 57, 68)
        if state == "h":
            top, bot, bd = lighten(top, 0.2), lighten(bot, 0.2), (70, 80, 96)
        elif state == "p":
            top, bot, bd = darken(top, 0.15), darken(bot, 0.1), (36, 42, 52)
        img = Image.new("RGBA", (46, 40), (0, 0, 0, 0))
        base = vgrad((46, 40), top, bot, radius=7)
        img.paste(base, (0, 0), base)
        d = ImageDraw.Draw(img)
        d.rounded_rectangle([0, 0, 45, 39], radius=7, outline=bd)
        d.line([(8, 1), (38, 1)], fill=lighten(top, 0.25) + (150,))
        cx, cy = 23, 16
        if kind == "grid":
            for i in range(3):
                d.line([(cx - 9 + i * 9, cy - 8), (cx - 9 + i * 9, cy + 7)],
                       fill=col, width=2)
                d.line([(cx - 9, cy - 8 + i * 8), (cx + 9, cy - 8 + i * 8)],
                       fill=col, width=2)
        elif kind == "orders":
            d.rounded_rectangle([cx - 8, cy - 9, cx + 8, cy + 9], radius=2,
                                outline=col, width=2)
            for yy in (-4, 0, 4):
                d.line([(cx - 4, cy + yy), (cx + 5, cy + yy)], fill=col, width=2)
        elif kind == "swings":
            pts = [(cx - 10, cy + 6), (cx - 4, cy - 5), (cx + 1, cy + 2),
                   (cx + 7, cy - 7), (cx + 11, cy - 2)]
            d.line(pts, fill=col, width=2, joint="curve")
            for p in (pts[1], pts[3]):
                d.ellipse([p[0] - 2, p[1] - 2, p[0] + 2, p[1] + 2], fill=col)
        elif kind == "hilo":
            d.line([(cx - 10, cy - 7), (cx + 10, cy - 7)], fill=col, width=2)
            d.line([(cx - 10, cy + 6), (cx + 10, cy + 6)], fill=col, width=2)
            d.line([(cx, cy - 7), (cx, cy + 6)], fill=col, width=2)
            d.polygon([(cx, cy + 9), (cx - 3, cy + 4), (cx + 3, cy + 4)], fill=col)
            d.polygon([(cx, cy - 10), (cx - 3, cy - 5), (cx + 3, cy - 5)], fill=col)
        return img

    for kind, col in (("grid", (240, 176, 72)), ("orders", (49, 200, 232)),
                      ("swings", (32, 217, 138)), ("hilo", (240, 166, 60))):
        for st in ("n", "h", "p"):
            save(toggle_icon(kind, col, st), f"tbtn_{kind}_{st}.bmp", bg=PAGE_BG)

    # transport buttons (icon only)
    def transport(kind, col, state):
        w, h = 36, 28
        top, bot = (26, 30, 36), (16, 19, 24)
        if state == "h":
            top, bot = lighten(top, 0.18), lighten(bot, 0.18)
        elif state == "p":
            top, bot = darken(top, 0.15), darken(bot, 0.1)
        img = vgrad((w, h), top, bot, radius=6)
        d = ImageDraw.Draw(img)
        d.rounded_rectangle([0, 0, w - 1, h - 1], radius=6, outline=(52, 60, 72))
        cx, cy = w // 2, h // 2
        if kind == "rew":
            d.polygon([(cx + 3, cy - 7), (cx + 3, cy + 7), (cx - 6, cy)], fill=col)
            d.polygon([(cx + 11, cy - 7), (cx + 11, cy + 7), (cx + 2, cy)], fill=col)
        elif kind == "fwd":
            d.polygon([(cx - 3, cy - 7), (cx - 3, cy + 7), (cx + 6, cy)], fill=col)
            d.polygon([(cx - 11, cy - 7), (cx - 11, cy + 7), (cx - 2, cy)], fill=col)
        elif kind == "play":
            d.polygon([(cx - 5, cy - 8), (cx + 8, cy), (cx - 5, cy + 8)], fill=col)
        if state == "p":
            d.rounded_rectangle([0, 0, w - 1, h - 1], radius=6, outline=(0, 0, 0, 150))
        return img

    for kind in ("rew", "play", "fwd"):
        for st in ("n", "h", "p"):
            save(transport(kind, (214, 222, 232), st), f"tbtn_{kind}_{st}.bmp", bg=PAGE_BG)

    # zoom +/- buttons
    def zoom(state, plus=True):
        w, h = 28, 26
        top, bot = (26, 30, 36), (16, 19, 24)
        if state == "h":
            top, bot = lighten(top, 0.18), lighten(bot, 0.18)
        elif state == "p":
            top, bot = darken(top, 0.15), darken(bot, 0.1)
        img = vgrad((w, h), top, bot, radius=6)
        d = ImageDraw.Draw(img)
        d.rounded_rectangle([0, 0, w - 1, h - 1], radius=6, outline=(52, 60, 72))
        cx, cy = 12, 11
        col = (214, 222, 232)
        d.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], outline=col, width=2)
        d.line([(cx + 4, cy + 4), (cx + 9, cy + 9)], fill=col, width=3)
        d.line([(cx - 3, cy), (cx + 3, cy)], fill=col, width=2)
        if plus:
            d.line([(cx, cy - 3), (cx, cy + 3)], fill=col, width=2)
        if state == "p":
            d.rounded_rectangle([0, 0, w - 1, h - 1], radius=6, outline=(0, 0, 0, 150))
        return img

    for st in ("n", "h", "p"):
        save(zoom(st, True), f"tbtn_zin_{st}.bmp", bg=PAGE_BG)
        save(zoom(st, False), f"tbtn_zout_{st}.bmp", bg=PAGE_BG)


# ============================================================================
# 4. CHART HEADER ICON BUTTONS + GENERIC CHIPS
# ============================================================================
def header_btn(kind, state):
    w, h = 26, 24
    top, bot = (27, 33, 45), (17, 21, 30)
    if state == "h":
        top, bot = lighten(top, 0.2), lighten(bot, 0.2)
    elif state == "p":
        top, bot = darken(top, 0.15), darken(bot, 0.1)
    img = vgrad((w, h), top, bot, radius=6)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, w - 1, h - 1], radius=6, outline=(56, 66, 82))
    col = (208, 218, 232)
    cx, cy = w // 2, h // 2
    if kind == "zoom":
        d.ellipse([cx - 7, cy - 7, cx + 3, cy + 3], outline=col, width=2)
        d.line([(cx + 2, cy + 2), (cx + 7, cy + 7)], fill=col, width=3)
        d.line([(cx - 4, cy - 2), (cx + 0, cy - 2)], fill=col, width=2)
        d.line([(cx - 2, cy - 4), (cx - 2, cy + 0)], fill=col, width=2)
    elif kind == "zout":
        d.ellipse([cx - 7, cy - 7, cx + 3, cy + 3], outline=col, width=2)
        d.line([(cx + 2, cy + 2), (cx + 7, cy + 7)], fill=col, width=3)
        d.line([(cx - 4, cy - 2), (cx + 0, cy - 2)], fill=col, width=2)
    elif kind == "full":
        r, L = 4, 6
        for ox, oy, sx, sy in ((-1, -1, 1, 1), (1, -1, -1, 1),
                               (-1, 1, 1, -1), (1, 1, -1, -1)):
            x0, y0 = cx + ox * (w // 2 - 4), cy + oy * (h // 2 - 4)
            d.line([(x0, y0), (x0 - sx * L, y0)], fill=col, width=2)
            d.line([(x0, y0), (x0, y0 - sy * L)], fill=col, width=2)
    elif kind == "set":
        # gear
        R = 7
        for i in range(8):
            a = math.radians(i * 45)
            x0, y0 = cx + math.cos(a) * (R - 1), cy + math.sin(a) * (R - 1)
            x1, y1 = cx + math.cos(a) * (R + 3), cy + math.sin(a) * (R + 3)
            d.line([(x0, y0), (x1, y1)], fill=col, width=3)
        d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=col, width=2)
        d.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], fill=col)
    if state == "p":
        d.rounded_rectangle([0, 0, w - 1, h - 1], radius=6, outline=(0, 0, 0, 160))
    return img


def gen_header():
    for kind in ("zoom", "zout", "full", "set"):
        for st in ("n", "h", "p"):
            save(header_btn(kind, st), f"hbtn_{kind}_{st}.bmp", bg=(19, 27, 40))
    # generic chip (46x20): normal dark / active gold
    for variant, top, bot, bd in (
            ("chip", (26, 31, 39), (17, 20, 26), (54, 62, 74)),
            ("chip_on", (236, 196, 96), (192, 143, 50), (248, 222, 146))):
        for st in ("n", "h", "p"):
            save(pill(46, 20, top, bot, bd, st, radius=5), f"{variant}_{st}.bmp", bg=PANEL_BG)


# ============================================================================
# 5. SECTION / KPI / LEGEND ICONS  (composited on panel bg #0D121A)
# ============================================================================
def icon_canvas(w, h):
    return Image.new("RGBA", (w, h), PANEL_BG + (255,))


def gen_icons():
    # --- section header icons 18x18 on panel bg ---------------------------
    def ico_base():
        return icon_canvas(18, 18), ImageDraw.Draw(icon_canvas(18, 18))

    # account: green bar chart (reference hue)
    img = icon_canvas(18, 18); d = ImageDraw.Draw(img)
    for i, (hh, c) in enumerate(((6, (18, 96, 66)), (11, (32, 217, 138)), (8, (120, 235, 180)),
                                 (14, (56, 205, 145)))):
        d.rectangle([2 + i * 4, 16 - hh, 5 + i * 4, 16], fill=c)
    d.line([(1, 16), (16, 16)], fill=(90, 98, 110), width=1)
    save(img, "ico_account.bmp")

    # risk: gold shield with check (reference hue)
    img = icon_canvas(18, 18); d = ImageDraw.Draw(img)
    pts = [(9, 1), (16, 4), (16, 9), (9, 17), (2, 9), (2, 4)]
    d.polygon(pts, fill=(66, 52, 16), outline=GOLD)
    d.line([(5, 9), (8, 12), (13, 6)], fill=(255, 232, 160), width=2, joint="curve")
    save(img, "ico_risk.bmp")

    # trades: orange briefcase (reference hue)
    img = icon_canvas(18, 18); d = ImageDraw.Draw(img)
    ORG = (240, 140, 50)
    d.rounded_rectangle([2, 5, 16, 15], radius=2, fill=(66, 40, 16), outline=ORG)
    d.rounded_rectangle([6, 2, 12, 6], radius=1, fill=(78, 48, 18), outline=ORG)
    d.rectangle([7, 9, 11, 12], fill=ORG)
    save(img, "ico_trades.bmp")

    # strategies: gear
    img = icon_canvas(18, 18); d = ImageDraw.Draw(img)
    cx, cy, R = 9, 9, 5.5
    for i in range(8):
        a = math.radians(i * 45)
        x0, y0 = cx + math.cos(a) * (R - 1), cy + math.sin(a) * (R - 1)
        x1, y1 = cx + math.cos(a) * (R + 3), cy + math.sin(a) * (R + 3)
        d.line([(x0, y0), (x1, y1)], fill=GOLD, width=3)
    d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=GOLD, width=2)
    d.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], fill=GOLD)
    save(img, "ico_strat.bmp")

    # profit analyzer: trophy
    img = icon_canvas(18, 18); d = ImageDraw.Draw(img)
    d.polygon([(4, 2), (14, 2), (13, 8), (5, 8)], fill=GOLD_LT)
    d.ellipse([4, 1, 14, 6], fill=GOLD_LT)
    d.rectangle([7, 8, 11, 11], fill=GOLD)
    d.rectangle([5, 11, 13, 13], fill=GOLD_DK)
    d.rectangle([4, 13, 14, 15], fill=GOLD)
    d.arc([1, 3, 6, 10], 250, 110, fill=GOLD, width=2)
    d.arc([12, 3, 17, 10], 70, 290, fill=GOLD, width=2)
    save(img, "ico_pa.bmp")

    # equity: rising green chart (reference hue)
    img = icon_canvas(18, 18); d = ImageDraw.Draw(img)
    d.line([(2, 15), (6, 10), (9, 12), (13, 5), (16, 7)], fill=(32, 217, 138), width=2,
           joint="curve")
    d.polygon([(16, 3), (16, 9), (11, 6)], fill=(32, 217, 138))
    d.line([(2, 16), (16, 16)], fill=(80, 90, 104), width=1)
    save(img, "ico_eq.bmp")

    # small brand bars (chart header emblem) 18x18
    img = icon_canvas(18, 18); d = ImageDraw.Draw(img)
    gold_bars(d, 1, 3, s=0.62, small=True)
    save(img, "ico_bars.bmp", bg=(19, 27, 40))

    # --- KPI decorative icons 30x24 ---------------------------------------
    def kpi_base():
        img = Image.new("RGBA", (30, 24), (0, 0, 0, 0))
        return img, ImageDraw.Draw(img)

    img, d = kpi_base()   # 1: bar chart (green)
    for i, hh in enumerate((7, 13, 10, 17)):
        c = blend(GREEN, (10, 40, 30), i * 0.12)
        d.rectangle([3 + i * 7, 21 - hh, 7 + i * 7, 21], fill=c)
    d.line([(2, 22), (28, 22)], fill=(70, 80, 92), width=1)
    save(img, "kpi_1.bmp", bg=(18, 24, 33))

    img, d = kpi_base()   # 2: play circle (cyan) — sits under win-rate donut slot
    d.ellipse([4, 2, 26, 22], outline=CYAN, width=2)
    d.polygon([(12, 7), (21, 12), (12, 17)], fill=CYAN)
    save(img, "kpi_2.bmp", bg=(18, 24, 33))

    img, d = kpi_base()   # 3: paired bars (amber)
    for i, hh in enumerate((16, 9, 13, 7)):
        c = blend(AMBER, (50, 34, 8), i * 0.14)
        d.rectangle([3 + i * 7, 21 - hh, 7 + i * 7, 21], fill=c)
    d.line([(2, 22), (28, 22)], fill=(70, 80, 92), width=1)
    save(img, "kpi_3.bmp", bg=(18, 24, 33))

    img, d = kpi_base()   # 4: coins
    for i, (cx, cy) in enumerate(((10, 17), (19, 17), (14, 10))):
        d.ellipse([cx - 7, cy - 4, cx + 7, cy + 4],
                  fill=blend(GOLD, (60, 44, 10), i * 0.1), outline=GOLD_DK)
        d.ellipse([cx - 4, cy - 2, cx + 4, cy + 2], outline=lighten(GOLD, 0.25))
    save(img, "kpi_4.bmp", bg=(18, 24, 33))

    # --- strategy-table check marks 11x11 on row bg ------------------------
    def check(col):
        img = Image.new("RGBA", (11, 11), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.line([(2, 6), (4, 8), (9, 2)], fill=col, width=2, joint="curve")
        return img

    for name, col in (("chk_g", (32, 217, 138)), ("chk_a", (240, 166, 60)),
                      ("chk_r", (240, 68, 85))):
        save(check(col), name + ".bmp", bg=(15, 21, 29))
    # inactive-cell dash (same shape family as the checks)
    dash_img = Image.new("RGBA", (11, 11), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dash_img)
    dd.line([(2, 5), (8, 5)], fill=(118, 128, 144), width=2)
    save(dash_img, "chk_dash.bmp", bg=(15, 21, 29))

    # --- legend/status dots 8x8 (transparent) -----------------------------
    # panel variants sit on X9C_PANEL (13,18,26); _h variants on header bg (19,27,40)
    for name, col, bgc in (("dot_cyan", CYAN, PANEL_BG), ("dot_gold", GOLD, PANEL_BG),
                           ("dot_green", GREEN, PANEL_BG), ("dot_amber", AMBER, PANEL_BG),
                           ("dot_red", (240, 68, 85), PANEL_BG),
                           ("dot_green_h", GREEN, (19, 27, 40)),
                           ("dot_gold_h", GOLD, (19, 27, 40))):
        img = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.ellipse([0, 0, 7, 7], fill=col)
        d.ellipse([1, 1, 5, 5], fill=lighten(col, 0.35))
        save(img, name + ".bmp", bg=bgc)


# ============================================================================
# 6. FOOTER GLOW BAND (covers native time scale, subtle ambient light)
# ============================================================================
def gen_footer():
    W, H = 400, 35
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    for y in range(H):
        for x in range(W):
            # vertical fade from top
            vt = 1.0 - y / (H - 1)
            # soft central bloom (cyan/amber ambience like the reference)
            dx = (x - W * 0.5) / (W * 0.42)
            dy = (y - H * 0.15) / (H * 1.2)
            g = math.exp(-(dx * dx + dy * dy) * 2.2)
            r = int(14 + 10 * g * vt + 4 * vt)
            gg = int(20 + 22 * g * vt + 6 * vt)
            b = int(30 + 34 * g * vt + 8 * vt)
            a = int(235 * (0.55 + 0.45 * vt))
            px[x, y] = (min(255, r), min(255, gg), min(255, b), a)
    save(img, "footer_glow.bmp", bg=PAGE_BG)


def main():
    gen_brand()
    gen_dock()
    gen_toolbar()
    gen_header()
    gen_icons()
    gen_footer()
    print(f"generated {COUNT} BMP assets -> {OUT}")


if __name__ == "__main__":
    main()
