"""Splash art for Abominable Ordnance, composed from the mod's own renders.

Usage: python splash.py <renders_dir> <fonts_dir> <out_dir>
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

R, F, OUT = (Path(p) for p in sys.argv[1:4])
OUT.mkdir(parents=True, exist_ok=True)

ORANGE = (255, 128, 32)
CREAM = (246, 232, 204)
ACID = (176, 214, 72)
SOOT = (18, 12, 16)


def font(name, size):
    return ImageFont.truetype(str(F / name), size)


def open_shot(path):
    """An in-game screenshot in the 3840x2160 space the crop numbers use.

    The repository keeps the screenshots at 1920 px wide to save space, so
    scale them back up before cropping.
    """
    im = Image.open(path).convert("RGB")
    if im.size != (3840, 2160):
        im = im.resize((3840, 2160), Image.LANCZOS)
    return im


def asset(rel, size=None):
    im = Image.open(R / rel).convert("RGBA")
    im = im.crop(im.getbbox())
    if size:
        s = size / max(im.size)
        im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    return im


def to_f(im):
    return np.asarray(im.convert("RGB"), dtype=np.float32) / 255.0


def to_im(a):
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "RGB")


def glow(a, cx, cy, radius, color, strength=1.0, power=2.0):
    h, w, _ = a.shape
    y, x = np.ogrid[:h, :w]
    d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2) / radius
    m = np.clip(1 - d, 0, 1) ** power * strength
    a += m[..., None] * (np.array(color, np.float32) / 255.0)


def screen_glow(a, cx, cy, radius, color, strength=1.0, power=2.0):
    """Glow that saturates towards white like real fire."""
    h, w, _ = a.shape
    y, x = np.ogrid[:h, :w]
    d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2) / radius
    m = (np.clip(1 - d, 0, 1) ** power * strength)[..., None]
    c = np.array(color, np.float32) / 255.0
    a[:] = 1 - (1 - a) * (1 - np.clip(m * c, 0, 1))


def gradient(w, h, stops):
    """Vertical gradient from (pos, rgb) stops."""
    ys = np.linspace(0, 1, h)
    out = np.zeros((h, w, 3), np.float32)
    for ch in range(3):
        col = np.interp(ys, [s[0] for s in stops], [s[1][ch] / 255 for s in stops])
        out[:, :, ch] = col[:, None]
    return out


def grain(a, amount, seed):
    rng = np.random.default_rng(seed)
    a += rng.normal(0, amount, a.shape[:2])[..., None]


def vignette(a, strength):
    h, w, _ = a.shape
    y, x = np.ogrid[:h, :w]
    d = np.sqrt(((x - w / 2) / (w / 2)) ** 2 + ((y - h / 2) / (h / 2)) ** 2)
    a *= (1 - strength * np.clip(d - 0.55, 0, 1) ** 1.5)[..., None]


def paste(base, im, cx, cy, angle=0, shadow=True):
    if angle:
        im = im.rotate(angle, resample=Image.BICUBIC, expand=True)
    x, y = round(cx - im.width / 2), round(cy - im.height / 2)
    if shadow:
        sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
        sh.putalpha(im.getchannel("A").point(lambda v: v * 0.55))
        sh = sh.filter(ImageFilter.GaussianBlur(max(4, im.width // 40)))
        base.alpha_composite(sh, (x + im.width // 40, y + im.width // 25))
    base.alpha_composite(im, (x, y))


def smoke(base, pts, seed, col=(70, 58, 66)):
    """Lumpy smoke puffs along a list of (x, y, r, alpha)."""
    rng = random.Random(seed)
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for x, y, r, al in pts:
        for _ in range(5):
            ox, oy = rng.gauss(0, r * 0.35), rng.gauss(0, r * 0.35)
            rr = r * rng.uniform(0.55, 1.0)
            shade = rng.uniform(0.8, 1.25)
            c = tuple(min(255, int(v * shade)) for v in col)
            d.ellipse((x + ox - rr, y + oy - rr, x + ox + rr, y + oy + rr), fill=c + (int(al),))
    layer = layer.filter(ImageFilter.GaussianBlur(6))
    base.alpha_composite(layer)


def factory_skyline(d, w, ground, rng, x0, x1, col):
    x = x0
    while x < x1:
        bw = rng.randint(40, 120)
        bh = rng.randint(40, 150)
        d.rectangle((x, ground - bh, x + bw, ground), fill=col)
        if rng.random() < 0.45:
            cw = rng.randint(10, 18)
            cx = x + rng.randint(4, max(5, bw - cw - 4))
            d.rectangle((cx, ground - bh - rng.randint(60, 160), cx + cw, ground), fill=col)
        if rng.random() < 0.3:  # tank
            r = rng.randint(18, 34)
            d.ellipse((x + bw // 2 - r, ground - bh - r, x + bw // 2 + r, ground - bh + r), fill=col)
        x += bw + rng.randint(-10, 12)


def nest_skyline(d, ground, rng, x0, x1, col):
    for _ in range(26):
        cx = rng.uniform(x0, x1)
        r = rng.uniform(20, 70)
        d.ellipse((cx - r * 1.4, ground - r, cx + r * 1.4, ground + r), fill=col)
        for _ in range(rng.randint(1, 3)):  # spikes
            sx = cx + rng.uniform(-r, r)
            sh = rng.uniform(r * 0.8, r * 2.2)
            lean = rng.uniform(-18, 18)
            d.polygon([(sx - 7, ground - r * 0.5), (sx + 7, ground - r * 0.5), (sx + lean, ground - r * 0.5 - sh)], fill=col)


def hazard_band(d, box, stripe=28, c1=ORANGE, c2=SOOT):
    x0, y0, x1, y1 = box
    d.rectangle(box, fill=c2)
    h = y1 - y0
    x = x0 - h
    while x < x1:
        d.polygon([(x, y1), (x + stripe, y1), (x + stripe + h, y0), (x + h, y0)], fill=c1)
        x += stripe * 2


def text_centered(d, cx, y, s, fnt, fill, spacing=0):
    w = d.textlength(s, font=fnt) + spacing * (len(s) - 1)
    x = cx - w / 2
    if not spacing:
        d.text((x, y), s, font=fnt, fill=fill)
        return
    for ch in s:
        d.text((x, y), ch, font=fnt, fill=fill)
        x += d.textlength(ch, font=fnt) + spacing


def tracked(d, x, y, s, fnt, fill, spacing):
    for ch in s:
        d.text((x, y), ch, font=fnt, fill=fill)
        x += d.textlength(ch, font=fnt) + spacing
    return x


# ---------------------------------------------------------------- concept A
def launch_day(W=1920, H=1080, with_text=True):
    rng = random.Random(7)
    ground = int(H * 0.80)
    a = gradient(W, H, [(0, (14, 8, 30)), (0.42, (58, 22, 62)), (0.68, (176, 66, 44)),
                        (0.80, (236, 128, 58)), (0.801, (24, 14, 16)), (1, (10, 6, 8))])
    # stars
    srng = np.random.default_rng(3)
    for _ in range(260):
        x, y = srng.integers(0, W), srng.integers(0, int(H * 0.45))
        a[y, x] += srng.uniform(0.2, 0.7)
    boom = (1530, ground - 60)
    screen_glow(a, *boom, 820, (255, 120, 40), 0.75, 2.2)
    base = to_im(a).convert("RGBA")

    sil = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(sil)
    factory_skyline(d, W, ground, rng, -20, 760, (20, 12, 18, 255))
    nest_skyline(d, ground, rng, 1180, W + 60, (28, 10, 14, 255))
    base.alpha_composite(sil)

    # smoke trail from the base to the rocket, curved
    nozzle_target = (900, 640)
    pts = []
    for i in range(70):
        t = i / 69
        x = 300 + (nozzle_target[0] - 300) * t
        y = ground - 210 - math.sin(t * math.pi * 0.62) * 260 + (nozzle_target[1] - (ground - 210)) * t ** 2.2
        pts.append((x, y, 22 + 48 * (1 - t), 150 * (0.35 + 0.65 * t)))
    smoke(base, pts, 11)

    # the rocket
    rocket = asset("final/rocket/larva-rocket-biter-preview.png", 760)
    rx, ry = 1180, 420
    angle = -6  # tilt a touch more downwards: it is heading for the nest

    # exhaust fire behind the nozzle
    a = to_f(base)
    ang = math.radians(40.3 + angle)
    tail = (rx - math.cos(ang) * 330, ry + math.sin(ang) * 330)
    tail = (tail[0] - math.cos(ang) * 60, tail[1] + math.sin(ang) * 60)
    for k in range(14):
        t = k / 13
        cx = tail[0] - math.cos(ang) * 330 * t
        cy = tail[1] + math.sin(ang) * 330 * t
        screen_glow(a, cx, cy, 150 * (1 - 0.6 * t), (255, 150, 40), 1.1 * (1 - t) + 0.15, 1.5)
    screen_glow(a, *tail, 110, (255, 250, 220), 1.2, 1.1)
    # explosion
    for r, c, st in [(560, (255, 80, 20), 1.0), (340, (255, 150, 50), 1.2), (170, (255, 245, 210), 1.4)]:
        screen_glow(a, *boom, r, c, st, 1.4)
    frng = random.Random(4)
    for _ in range(22):  # billowing fireball lobes
        th = frng.uniform(math.pi * 1.05, math.pi * 1.95)
        rr = frng.uniform(60, 230)
        screen_glow(a, boom[0] + math.cos(th) * rr, boom[1] + math.sin(th) * rr,
                    frng.uniform(70, 140), (255, frng.randint(110, 200), 40), 1.1, 1.3)
    base = to_im(a).convert("RGBA")

    # explosion shards and flying larvae
    d = ImageDraw.Draw(base)
    for _ in range(46):
        th = rng.uniform(math.pi * 0.95, math.pi * 2.05)
        r0, r1 = rng.uniform(60, 140), rng.uniform(200, 420)
        x0, y0 = boom[0] + math.cos(th) * r0, boom[1] + math.sin(th) * r0
        x1, y1 = boom[0] + math.cos(th) * r1, boom[1] + math.sin(th) * r1
        d.line((x0, y0, x1, y1), fill=(255, 220, 150, 255), width=rng.choice([2, 3, 4]))
    smoke(base, [(boom[0] + rng.gauss(0, 120), boom[1] - rng.uniform(260, 420), rng.uniform(50, 100), 140)
                 for _ in range(16)], 21, (60, 40, 40))
    larva = asset("icons/bl/larva-biter.png", 150)
    lspit = asset("icons/bl/larva-spitter.png", 130)
    egg = asset("icons/bl/egg-spitter.png", 90)
    for im, x, y, rot in [(larva, 1310, 470, 35), (lspit, 1780, 520, -50), (egg, 1650, 330, 20),
                          (larva.resize((95, 76)), 1440, 300, 160), (lspit.resize((80, 60)), 1880, 700, 90)]:
        paste(base, im, x, y, rot)

    paste(base, rocket, rx, ry, angle)

    # speed lines behind the rocket
    d = ImageDraw.Draw(base)
    for i in range(7):
        off = (i - 3) * 34
        ox, oy = math.sin(ang) * off, math.cos(ang) * off
        L = rng.uniform(120, 260)
        sx = rx - math.cos(ang) * 420 + ox
        sy = ry + math.sin(ang) * 420 + oy
        d.line((sx, sy, sx - math.cos(ang) * L, sy + math.sin(ang) * L), fill=CREAM + (200,), width=3)

    # ground hazard band
    hazard_band(d, (0, H - 34, W, H), 30)

    if not with_text:
        a = to_f(base)
        vignette(a, 0.4)
        grain(a, 0.018, 5)
        return to_im(a)

    # title
    tf = font("BigShoulders-Bold.ttf", 196)
    x, y = 84, 70
    for word, yy in (("ABOMINABLE", y), ("ORDNANCE", y + 176)):
        d.text((x + 8, yy + 8), word, font=tf, fill=(120, 30, 20))
        d.text((x, yy), word, font=tf, fill=CREAM)
    sub = font("BigShoulders-Bold.ttf", 46)
    tracked(d, x + 4, y + 404, "BREED IT.  LOAD IT.  FIRE IT.", sub, ORANGE, 6)
    small = font("IBMPlexMono-Regular.ttf", 22)
    note = "* contents may hatch in flight. do not pet the ammunition."
    d.text((W - 60 - d.textlength(note, font=small), H - 82), note, font=small, fill=(240, 200, 170))

    a = to_f(base)
    vignette(a, 0.55)
    grain(a, 0.018, 5)
    return to_im(a)


# ---------------------------------------------------------------- concept B
def crest(S=1024, with_text=True):
    cx, cy = S / 2, S * (0.46 if with_text else 0.5)
    img = Image.new("RGBA", (S, S), SOOT + (255,))
    d = ImageDraw.Draw(img)
    # sunburst
    n = 36
    for i in range(n):
        t0 = 2 * math.pi * i / n
        t1 = 2 * math.pi * (i + 0.5) / n
        R_ = S * 1.2
        col = (196, 74, 22, 255) if i % 2 else (232, 112, 30, 255)
        d.polygon([(cx, cy), (cx + math.cos(t0) * R_, cy + math.sin(t0) * R_),
                   (cx + math.cos(t1) * R_, cy + math.sin(t1) * R_)], fill=col)
    for i in range(n):
        t0 = 2 * math.pi * (i + 0.5) / n
        t1 = 2 * math.pi * (i + 1) / n
        d.polygon([(cx, cy), (cx + math.cos(t0) * S * 1.2, cy + math.sin(t0) * S * 1.2),
                   (cx + math.cos(t1) * S * 1.2, cy + math.sin(t1) * S * 1.2)], fill=(92, 26, 20, 255))
    a = to_f(img)
    screen_glow(a, cx, cy, S * 0.55, (255, 210, 120), 0.9, 1.4)
    vignette(a, 0.9)
    img = to_im(a).convert("RGBA")
    d = ImageDraw.Draw(img)

    # riveted steel ring
    ro, ri = S * 0.36, S * 0.31
    d.ellipse((cx - ro - 6, cy - ro - 6, cx + ro + 6, cy + ro + 6), fill=SOOT + (255,))
    d.ellipse((cx - ro, cy - ro, cx + ro, cy + ro), fill=(96, 92, 96, 255))
    d.ellipse((cx - ri, cy - ri, cx + ri, cy + ri), fill=(34, 20, 30, 255))
    for i in range(28):
        t = 2 * math.pi * i / 28
        rr = (ro + ri) / 2
        x, y = cx + math.cos(t) * rr, cy + math.sin(t) * rr
        r = S * 0.009
        d.ellipse((x - r, y - r, x + r, y + r), fill=(150, 146, 150, 255))
        d.ellipse((x - r * 0.4, y - r * 0.6, x + r * 0.2, y - r * 0.1), fill=(220, 216, 220, 255))
    # inner acid glow
    a = to_f(img)
    mask = np.zeros(a.shape[:2], np.float32)
    yy, xx = np.ogrid[:S, :S]
    inside = (xx - cx) ** 2 + (yy - cy) ** 2 < (ri - 2) ** 2
    g = np.zeros_like(a)
    glow(g, cx, cy, ri, ACID, 0.55, 1.3)
    a[inside] += g[inside]
    img = to_im(a).convert("RGBA")

    # crossed rockets and the hero larva
    rocket = asset("final/rocket/larva-rocket-biter-preview.png", int(S * 0.66))
    # the render points at 40 degrees; rotate to 45 and to 135
    paste(img, rocket, cx - S * 0.02, cy + S * 0.02, 5)
    paste(img, rocket.transpose(Image.FLIP_LEFT_RIGHT), cx + S * 0.02, cy + S * 0.02, -5)
    larva = asset("icons/bl/larva-biter.png", int(S * 0.50))
    paste(img, larva, cx, cy + S * 0.03, 0)

    if with_text:
        d = ImageDraw.Draw(img)
        # name plate
        pw, ph = S * 0.84, S * 0.15
        px0, py0 = cx - pw / 2, S * 0.80
        d.rectangle((px0 - 6, py0 - 6, px0 + pw + 6, py0 + ph + 6), fill=SOOT + (255,))
        hazard_band(d, (px0, py0, px0 + pw, py0 + ph), 22)
        inner = (px0 + 20, py0 + 16, px0 + pw - 20, py0 + ph - 16)
        d.rectangle(inner, fill=SOOT + (255,))
        tf = font("BigShoulders-Bold.ttf", int(S * 0.085))
        text_centered(d, cx, inner[1] + S * 0.006, "ABOMINABLE ORDNANCE", tf, CREAM, int(S * 0.004))
        # top banner
        sf = font("BigShoulders-Bold.ttf", int(S * 0.05))
        s = "BREED  ·  LOAD  ·  FIRE"
        tw = d.textlength(s, font=sf) + S * 0.004 * (len(s) - 1)
        bx0, by0 = cx - tw / 2 - 30, S * 0.025
        d.rectangle((bx0, by0, cx + tw / 2 + 30, by0 + S * 0.075), fill=SOOT + (235,))
        text_centered(d, cx, by0 + S * 0.007, s, sf, ORANGE, int(S * 0.004))

    a = to_f(img)
    grain(a, 0.015, 9)
    return to_im(a)


def main():
    banner = launch_day()
    banner.save(OUT / "a-launch-day-1920x1080.png", optimize=True)
    # thumbnail A: crop the rocket and the blast
    sq = launch_day(with_text=False).crop((700, 60, 1680, 1040))
    sq.resize((144, 144), Image.LANCZOS).save(OUT / "a-launch-day-thumbnail-144.png", optimize=True)

    big = crest(1024)
    big.save(OUT / "b-crest-1024.png", optimize=True)
    crest(1024, with_text=False).crop((112, 112, 912, 912)).resize((144, 144), Image.LANCZOS).save(
        OUT / "b-crest-thumbnail-144.png", optimize=True)
if __name__ == "__main__":
    main()
