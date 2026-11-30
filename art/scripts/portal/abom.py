"""Concept C: "Who's that Abomination?!" silhouette reveal.

Usage: python abom.py <renders_dir> <fonts_dir> <out_dir>
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

sys.argv_extra = sys.argv[4:]
sys.argv = sys.argv[:4]
import splash as sp  # noqa: E402  reuse helpers (same argv)

R, F, OUT = (Path(p) for p in sys.argv[1:4])
SS = 2  # supersampling for the silhouette mask


def alpha_of(rel, size, angle=0, flip=False):
    im = sp.asset(rel, size)
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    if angle:
        im = im.rotate(angle, resample=Image.BICUBIC, expand=True)
    return im.getchannel("A")


def stamp(mask, a, cx, cy):
    tmp = Image.new("L", mask.size, 0)
    tmp.paste(a, (round(cx - a.width / 2), round(cy - a.height / 2)))
    return ImageChops.lighter(mask, tmp)


def limb(d, pts, w0, w1):
    """Tapered jointed limb through pts."""
    n = len(pts) - 1
    for i in range(n):
        wa = w0 + (w1 - w0) * i / n
        wb = w0 + (w1 - w0) * (i + 1) / n
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        ang = math.atan2(y1 - y0, x1 - x0) + math.pi / 2
        dx0, dy0 = math.cos(ang) * wa / 2, math.sin(ang) * wa / 2
        dx1, dy1 = math.cos(ang) * wb / 2, math.sin(ang) * wb / 2
        d.polygon([(x0 + dx0, y0 + dy0), (x1 + dx1, y1 + dy1), (x1 - dx1, y1 - dy1), (x0 - dx0, y0 - dy0)], fill=255)
        r = wb * 0.62
        d.ellipse((x1 - r, y1 - r, x1 + r, y1 + r), fill=255)  # knobbly joint
    x, y = pts[-1]
    px, py = pts[-2]
    ang = math.atan2(y - py, x - px)
    L = w1 * 3.2
    d.polygon([(x + math.cos(ang + 1.57) * w1 / 2, y + math.sin(ang + 1.57) * w1 / 2),
               (x + math.cos(ang) * L, y + math.sin(ang) * L),
               (x + math.cos(ang - 1.57) * w1 / 2, y + math.sin(ang - 1.57) * w1 / 2)], fill=255)


def abomination_mask(w, h):
    """The silhouette: all five species bolted into one, with its three payloads."""
    s = SS
    m = Image.new("L", (w * s, h * s), 0)
    d = ImageDraw.Draw(m)
    rng = random.Random(42)
    # demolisher-like segmented body, curling from back-left up to the head on the right
    segs = []
    for i in range(11):
        t = i / 10
        x = (0.16 + 0.56 * t) * w * s
        y = (0.70 - 0.38 * math.sin(t * math.pi * 0.85) + 0.06 * t) * h * s
        r = (0.075 + 0.085 * math.sin(t * math.pi * 0.9)) * h * s
        segs.append((x, y, r))
        d.ellipse((x - r * 1.15, y - r, x + r * 1.15, y + r), fill=255)
        # dorsal plates and spikes
        for k in range(2):
            sx = x + rng.uniform(-r * 0.5, r * 0.5)
            sh = r * rng.uniform(0.6, 1.2)
            lean = rng.uniform(-0.3, 0.15) * sh
            d.polygon([(sx - r * 0.22, y - r * 0.7), (sx + r * 0.22, y - r * 0.7), (sx + lean, y - r * 0.7 - sh)], fill=255)
    # tail tip
    tx, ty, tr = segs[0]
    limb(d, [(tx, ty), (tx - 0.06 * w * s, ty + 0.04 * h * s), (tx - 0.11 * w * s, ty - 0.02 * h * s), (tx - 0.13 * w * s, ty - 0.09 * h * s)], tr * 1.3, tr * 0.35)
    # worm head with a ring of teeth, mouth open towards the viewer-right
    hx, hy, hr = segs[-1]
    hx += hr * 0.9
    hy -= hr * 0.15
    HR = hr * 1.25
    d.ellipse((hx - HR, hy - HR, hx + HR, hy + HR), fill=255)
    mouth_r = HR * 0.62
    mx, my = hx + HR * 0.55, hy + HR * 0.1
    d.ellipse((mx - mouth_r * 0.55, my - mouth_r, mx + mouth_r * 0.55, my + mouth_r), fill=0)
    for i in range(14):  # teeth around the maw
        a = 2 * math.pi * i / 14
        bx, by = mx + math.cos(a) * mouth_r * 0.55, my + math.sin(a) * mouth_r
        L = mouth_r * rng.uniform(0.35, 0.6)
        d.polygon([(bx + math.cos(a + 1.6) * mouth_r * 0.12, by + math.sin(a + 1.6) * mouth_r * 0.12),
                   (bx - math.cos(a) * L * 0.6, by - math.sin(a) * L),
                   (bx + math.cos(a - 1.6) * mouth_r * 0.12, by + math.sin(a - 1.6) * mouth_r * 0.12)], fill=255)
    for i in range(7):  # spitter frill / tendrils from the head
        a = math.radians(-150 + i * 22)
        sx, sy = hx + math.cos(a) * HR * 0.9, hy + math.sin(a) * HR * 0.9
        pts = [(sx, sy)]
        for k in range(1, 4):
            pts.append((sx + math.cos(a + 0.25 * k) * HR * 0.38 * k, sy + math.sin(a + 0.25 * k) * HR * 0.38 * k))
        limb(d, pts, HR * 0.16, HR * 0.06)
    # five pentapod legs, long and jointed, planted on the ground
    ground = 0.93 * h * s
    for i, si in enumerate([2, 4, 5, 7, 9]):
        x, y, r = segs[si]
        side = -1 if i % 2 == 0 else 1
        knee = (x + side * r * 1.6 + rng.uniform(-r * 0.3, r * 0.3), y - r * 1.7)
        ankle = (x + side * r * 2.4, y + (ground - y) * 0.45)
        foot = (x + side * r * 1.7 + rng.uniform(-0.02, 0.02) * w * s, ground)
        limb(d, [(x, y), knee, ankle, foot], r * 0.42, r * 0.12)
    # biter claws reaching forward under the head
    for off in (-0.3, 0.35):
        bx, by = hx - HR * 0.2, hy + HR * 0.75
        limb(d, [(bx, by), (bx + HR * 0.9, by + HR * 0.5 + off * HR), (bx + HR * 1.6, by + HR * 0.2 + off * HR),
                 (bx + HR * 2.1, by + HR * 0.55 + off * HR)], HR * 0.32, HR * 0.1)
    # three payload rockets strapped to the back, and larvae as tumours
    for si, ang in ((3, 30), (5, 40), (7, 52)):
        x, y, r = segs[si]
        a = alpha_of("final/rocket/larva-rocket-biter-preview.png", int(r * 2.6), ang - 40)
        m = stamp(m, a, x + r * 0.2, y - r * 1.15)
    for si, size, ang in ((1, 0.9, 20), (6, 0.8, -30), (8, 0.7, 60)):
        x, y, r = segs[si]
        a = alpha_of("icons/bl/larva-spitter.png", int(r * 2 * size), ang)
        m = stamp(m, a, x, y + r * 0.55)
    eye = (hx / s - HR / s * 0.1, hy / s - HR / s * 0.45, HR / s * 0.13)
    return m.filter(ImageFilter.GaussianBlur(0.6 * s)).resize((w, h), Image.LANCZOS), eye


def burst(w, h, cx, cy, n=28, c1=(255, 214, 90), c2=(255, 150, 40)):
    img = Image.new("RGB", (w, h), c2)
    d = ImageDraw.Draw(img)
    R_ = math.hypot(w, h)
    for i in range(n):
        t0 = 2 * math.pi * i / n
        t1 = 2 * math.pi * (i + 0.5) / n
        d.polygon([(cx, cy), (cx + math.cos(t0) * R_, cy + math.sin(t0) * R_),
                   (cx + math.cos(t1) * R_, cy + math.sin(t1) * R_)], fill=c1)
    a = sp.to_f(img)
    sp.screen_glow(a, cx, cy, w * 0.45, (255, 255, 235), 1.0, 1.3)
    return a


def outlined(d, xy, s, fnt, fill, outline, ow, shadow=None, so=(10, 10)):
    x, y = xy
    if shadow:
        d.text((x + so[0], y + so[1]), s, font=fnt, fill=shadow, stroke_width=ow, stroke_fill=shadow)
    d.text((x, y), s, font=fnt, fill=fill, stroke_width=ow, stroke_fill=outline)


SHOT = None  # set to an in-game screenshot to use it as the backdrop


def ingame_backdrop(W, H, cx, cy):
    """The nuke frame, crater behind the creature, graded dark, faint quiz rays."""
    crater, side_w = (2190, 1010), 2700 * W / 1920
    s = W / side_w
    x0, y0 = crater[0] - cx / s, crater[1] - cy / s
    im = sp.open_shot(SHOT).crop((round(x0), round(y0), round(x0 + W / s), round(y0 + H / s)))
    a = sp.to_f(im.resize((W, H), Image.LANCZOS))
    lum = a.mean(axis=2, keepdims=True)
    w = 0.45 * (1 - lum ** 1.5)
    a = (a * (1 - w) + (lum * np.array([1.05, 0.78, 1.0]) + np.array([0.02, 0.0, 0.05])) * w) ** 1.2
    a *= 0.75
    yy, xx = np.ogrid[:H, :W]
    th = np.arctan2(yy - cy, xx - cx)
    rays = (np.sin(th * 14) > 0).astype(np.float32)
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / W
    a += rays[..., None] * np.array([0.16, 0.10, 0.03]) * np.clip(0.9 - dist, 0, 1)[..., None]
    sp.screen_glow(a, cx, cy, W * 0.45, (255, 200, 120), 0.8, 1.6)
    return a


def whos_that(W=1920, H=1080, with_text=True):
    cx, cy = (W * 0.36, H * 0.5) if with_text else (W * 0.5, H * 0.5)
    a = ingame_backdrop(W, H, cx, cy) if SHOT else burst(W, H, cx, cy)
    # a dark acid-green wedge on the right for the text, cut on a diagonal
    img = sp.to_im(a).convert("RGBA")
    if with_text:
        panel = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        pd = ImageDraw.Draw(panel)
        pd.polygon([(W * 0.60, 0), (W, 0), (W, H), (W * 0.52, H)], fill=(16, 20, 12, 225 if SHOT else 255))
        img.alpha_composite(panel)
    sw, sh = (int(W * 0.56), int(H * 0.86)) if with_text else (int(W * 0.84), int(H * 0.80))
    core, eye = abomination_mask(sw, sh)
    pad = 60
    mask = Image.new("L", (sw + 2 * pad, sh + 2 * pad), 0)
    mask.paste(core, (pad, pad))
    ox, oy = round(cx - sw / 2) - pad, round(H - sh - H * 0.05) - pad
    # white rim glow behind the silhouette, then the silhouette itself
    rim = mask.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(10))
    img.paste((255, 255, 240, 255), (ox, oy), rim.point(lambda v: int(v * 0.85)))
    img.paste((14, 10, 22, 255), (ox, oy), mask)
    # two glowing eyes, the only detail you get
    a = sp.to_f(img)
    ex, ey, er = ox + pad + eye[0], oy + pad + eye[1], eye[2]
    for dx in (0, er * 2.6):
        sp.screen_glow(a, ex + dx, ey + dx * 0.15, er * 3.2, sp.ACID, 1.2, 1.6)
        sp.screen_glow(a, ex + dx, ey + dx * 0.15, er * 1.0, (240, 255, 200), 1.3, 1.0)
    img = sp.to_im(a).convert("RGBA")
    if with_text:
        d2 = ImageDraw.Draw(img)
        x0, x1 = W * 0.62, W - 80
        txt = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        td = ImageDraw.Draw(txt)

        def fit(word, maxw):
            size = 300
            while td.textlength(word, font=sp.font("BigShoulders-Bold.ttf", size)) + 24 > maxw:
                size -= 4
            return sp.font("BigShoulders-Bold.ttf", size)

        f2 = fit("ABOMINATION?!", x1 - x0)
        f1 = sp.font("BigShoulders-Bold.ttf", int(f2.size * 0.78))
        y = 250
        outlined(td, (x0 + 12, y), "WHO'S THAT", f1, sp.CREAM, sp.SOOT, 9, (120, 30, 20), (9, 9))
        y += int(f1.size * 1.02)
        xq = x0 + 12 + td.textlength("ABOMINATION", font=f2)
        outlined(td, (x0 + 12, y), "ABOMINATION", f2, sp.ORANGE, sp.SOOT, 10, (120, 30, 20), (9, 9))
        outlined(td, (xq, y), "?!", f2, sp.ACID, sp.SOOT, 10, (120, 30, 20), (9, 9))
        txt = txt.rotate(5, resample=Image.BICUBIC, center=((x0 + x1) / 2, 300))
        img.alpha_composite(txt)
        small = sp.font("IBMPlexMono-Regular.ttf", 23)
        lines = ["It's a biter. It's a spitter. It's a worm,",
                 "a pentapod and a demolisher. It's all of them.",
                 "It has three rockets. Nobody knows why."]
        y = 760
        for ln in lines:
            d2.text((W - 70 - d2.textlength(ln, font=small), y), ln, font=small, fill=(220, 230, 190))
            y += 40
        sp.hazard_band(d2, (0, H - 30, W, H), 26)
    a = sp.to_f(img)
    sp.vignette(a, 0.35)
    sp.grain(a, 0.014, 12)
    return sp.to_im(a)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    if len(sys.argv_extra) > 0:
        SHOT = sys.argv_extra[0]
        whos_that().save(OUT / "c2-whos-that-ingame-1920x1080.png", optimize=True)
        sq = whos_that(1080, 1080, with_text=False)
        sq.save(OUT / "c2-whos-that-ingame-square-1080.png", optimize=True)
        sq.resize((144, 144), Image.LANCZOS).save(OUT / "c2-whos-that-ingame-thumbnail-144.png", optimize=True)
        sys.exit(0)
    whos_that().save(OUT / "c-whos-that-1920x1080.png", optimize=True)
    sq = whos_that(1080, 1080, with_text=False)
    sq.save(OUT / "c-whos-that-square-1080.png", optimize=True)
    sq.resize((144, 144), Image.LANCZOS).save(OUT / "c-whos-that-thumbnail-144.png", optimize=True)
