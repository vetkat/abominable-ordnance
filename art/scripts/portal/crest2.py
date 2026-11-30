"""Concept B, take 2: the crest as a riveted porthole onto a real in-game nuke.

Usage: python crest2.py <renders_dir> <fonts_dir> <out_dir> <shots_dir>
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SHOTS = Path(sys.argv[4])
HEROES = sys.argv[5:]
sys.argv = sys.argv[:4]
import splash as sp  # noqa: E402

OUT = Path(sys.argv[3])
WIDE = ("run1-frame-00330-blast-z0.6.jpg", (2443, 1080), 2160)   # crater centre, crop side
CLOSE = ("run2-frame-00320-blast-z0.9.jpg", (2190, 1010), 2000)


def shot(spec, size):
    name, (x, y), side = spec
    im = sp.open_shot(SHOTS / name)
    return im.crop((x - side // 2, y - side // 2, x + side // 2, y + side // 2)).resize((size, size), Image.LANCZOS)


def grade(a, amount):
    lum = a.mean(axis=2, keepdims=True)
    dusk = lum * np.array([1.05, 0.78, 1.0]) + np.array([0.02, 0.0, 0.05])
    w = amount * (1 - lum ** 1.5)
    return (a * (1 - w) + dusk * w) ** 1.1


def laser(img, S, cx, cy):
    """The larva targeting remote (a cat laser pointer) painting the blast."""
    src = Image.open(sp.R / "brief/remote-laser.png").convert("RGBA")
    src = src.crop(src.getbbox())
    # erase the rendered beam: everything up-left of the emitter
    arr = np.asarray(src).copy()
    h, w = arr.shape[:2]
    yy, xx = np.ogrid[:h, :w]
    arr[(xx + yy) < 134 + 127 - 6] = 0
    src = Image.fromarray(arr)
    scale = S * 0.34 / max(src.size)
    src = src.resize((round(src.width * scale), round(src.height * scale)), Image.LANCZOS)
    ex, ey = 134 * scale, 127 * scale  # emitter in the scaled image
    native = math.degrees(math.atan2(127 - 7, 134 - 2))  # beam points up-left at this angle
    E = (cx + S * 0.19, cy + S * 0.09)
    T = (cx + S * 0.0, cy - S * 0.03)
    want = math.degrees(math.atan2(E[1] - T[1], E[0] - T[0]))
    rot = native - want
    big = Image.new("RGBA", (src.width * 3, src.height * 3), (0, 0, 0, 0))
    big.paste(src, (src.width, src.height))
    # rotate about the emitter so it stays put
    big = big.rotate(rot, resample=Image.BICUBIC, center=(src.width + ex, src.height + ey))
    ox, oy = round(E[0] - src.width - ex), round(E[1] - src.height - ey)
    # the beam and the dot first, the remote on top
    a = sp.to_f(img)
    n = 60
    for i in range(n + 1):
        t = i / n
        sp.screen_glow(a, E[0] + (T[0] - E[0]) * t, E[1] + (T[1] - E[1]) * t, S * 0.012, (255, 40, 30), 0.9, 1.2)
    sp.screen_glow(a, *T, S * 0.07, (255, 30, 20), 0.9, 1.5)
    sp.screen_glow(a, *T, S * 0.018, (255, 220, 210), 1.3, 1.0)
    img = sp.to_im(a).convert("RGBA")
    sh = Image.new("RGBA", big.size, (0, 0, 0, 0))
    sh.putalpha(big.getchannel("A").point(lambda v: v * 0.5))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(S / 80)), (ox + S // 80, oy + S // 50))
    img.alpha_composite(big, (ox, oy))
    return img


def skull(size, fg=(16, 14, 18, 255)):
    """A plain skull and crossbones, drawn from circles and bars."""
    k = 4
    n = size * k
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = n / 2
    for sgn in (1, -1):  # crossbones
        x0, y0, x1, y1 = c - n * 0.40, c + sgn * n * 0.30, c + n * 0.40, c - sgn * n * 0.05
        d.line((x0, y0 + n * 0.08, x1, y1 + n * 0.08), fill=fg, width=int(n * 0.09))
        for bx, by in ((x0, y0 + n * 0.08), (x1, y1 + n * 0.08)):
            for o in (-1, 1):
                r = n * 0.055
                d.ellipse((bx - r + o * r * 0.7, by - r - o * r * 0.7, bx + r + o * r * 0.7, by + r - o * r * 0.7), fill=fg)
    r = n * 0.27
    d.ellipse((c - r, c - n * 0.36, c + r, c - n * 0.36 + 2 * r), fill=fg)
    d.rounded_rectangle((c - n * 0.16, c + n * 0.02, c + n * 0.16, c + n * 0.2), radius=n * 0.04, fill=fg)
    hole = (0, 0, 0, 0)
    for o in (-1, 1):
        d.ellipse((c + o * n * 0.11 - n * 0.075, c - n * 0.16, c + o * n * 0.11 + n * 0.075, c - n * 0.01), fill=hole)
    d.polygon([(c, c + n * 0.0), (c - n * 0.035, c + n * 0.07), (c + n * 0.035, c + n * 0.07)], fill=hole)
    for i in range(-1, 2):
        d.line((c + i * n * 0.055, c + n * 0.11, c + i * n * 0.055, c + n * 0.2), fill=hole, width=int(n * 0.02))
    return im.resize((size, size), Image.LANCZOS)


def poison(img, S, cx, cy):
    """A poison canister in front of the porthole, leaking gas over the blast."""
    jar = sp.asset("icons/bl3/jar-std.png", int(S * 0.30))
    jx, jy = cx, cy + S * 0.20
    # the gas: acid-green clouds rolling out of the lid, across the bottom of the window
    a = sp.to_f(img)
    sp.screen_glow(a, jx, jy - S * 0.05, S * 0.30, (120, 230, 40), 0.55, 1.5)
    img = sp.to_im(a).convert("RGBA")
    rng = sp.random.Random(5)
    pts = []
    for i in range(70):
        t = i / 69
        side = -1 if i % 2 else 1
        x = jx + side * t * S * 0.30 + rng.gauss(0, S * 0.02)
        y = jy - S * 0.13 - math.sin(t * math.pi) * S * 0.08 + t * S * 0.10 + rng.gauss(0, S * 0.015)
        pts.append((x, y, S * (0.025 + 0.045 * t), 120 * (1 - 0.6 * t)))
    sp.smoke(img, pts, 8, (110, 190, 50))
    sp.smoke(img, [(p[0], p[1] - S * 0.01, p[2] * 0.6, p[3] * 0.7) for p in pts[::3]], 9, (190, 240, 120))
    sp.paste(img, jar, jx, jy, 0)
    # a hazard label with the skull on the jar
    lw, lh = int(S * 0.13), int(S * 0.11)
    lab = Image.new("RGBA", (lw, lh), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lab)
    ld.rounded_rectangle((0, 0, lw - 1, lh - 1), radius=S * 0.008, fill=(236, 226, 196, 245), outline=sp.SOOT + (255,), width=max(2, S // 400))
    sk = skull(int(lh * 0.82))
    lab.alpha_composite(sk, ((lw - sk.width) // 2, (lh - sk.height) // 2))
    img.alpha_composite(lab, (round(jx - lw / 2), round(jy - lh / 2 + S * 0.035)))
    return img


def crest2(S=1024, with_text=True, hero="larva"):
    cx, cy = S / 2, S * (0.46 if with_text else 0.5)
    # outside: the wide shot, dark and soft, with faint rays from the blast
    a = grade(sp.to_f(shot(WIDE, S).filter(ImageFilter.GaussianBlur(S / 400))), 0.5)
    yy, xx = np.ogrid[:S, :S]
    th = np.arctan2(yy - cy, xx - cx)
    rays = (np.sin(th * 18) > 0).astype(np.float32)
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / S
    a = a * 0.8 + rays[..., None] * np.array([0.13, 0.05, 0.01]) * np.clip(1.1 - dist, 0, 1)[..., None]
    sp.screen_glow(a, cx, cy, S * 0.7, (255, 140, 50), 0.45, 1.6)
    sp.vignette(a, 0.6)
    img = sp.to_im(a).convert("RGBA")

    ro, ri = S * 0.37, S * 0.315
    # inside: the close shot through the glass
    inner = sp.to_f(shot(CLOSE, int(ri * 2)))
    inner = grade(inner, 0.25)
    n = inner.shape[0]
    y2, x2 = np.ogrid[:n, :n]
    d2 = np.sqrt((x2 - n / 2) ** 2 + (y2 - n / 2) ** 2) / (n / 2)
    inner *= (1 - 0.55 * np.clip(d2 - 0.55, 0, 1) / 0.45)[..., None]  # glass falloff
    # a soft glass reflection across the top left
    refl = np.clip(1 - np.abs((x2 + y2) / n - 0.55) / 0.12, 0, 1) * (d2 < 1) * 0.10
    inner += refl[..., None]
    win = sp.to_im(inner).convert("RGBA")
    m = Image.new("L", (n, n), 0)
    ImageDraw.Draw(m).ellipse((0, 0, n - 1, n - 1), fill=255)
    win.putalpha(m)

    # the steel ring, shaded like a bevel
    ring = np.zeros((S, S, 3), np.float32)
    rr = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    lit = (-(xx - cx) - (yy - cy)) / (rr + 1e-6)  # light from top left
    t = np.clip((rr - ri) / (ro - ri), 0, 1)
    profile = np.sin(t * math.pi)  # rounded rim
    base = 0.30 + 0.16 * lit * (1 - 2 * t) + 0.12 * profile
    ring[:] = base[..., None] * np.array([1.0, 0.97, 1.0])
    ring_im = sp.to_im(ring).convert("RGBA")
    rm = Image.new("L", (S, S), 0)
    rd = ImageDraw.Draw(rm)
    rd.ellipse((cx - ro, cy - ro, cx + ro, cy + ro), fill=255)
    rd.ellipse((cx - ri, cy - ri, cx + ri, cy + ri), fill=0)
    ring_im.putalpha(rm.filter(ImageFilter.GaussianBlur(0.8)))
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse((cx - ro, cy - ro + 10, cx + ro + 8, cy + ro + 16), fill=(0, 0, 0, 170))
    rocket = sp.asset("final/rocket/larva-rocket-biter-preview.png", int(S * 0.86))
    sp.paste(img, rocket, cx - S * 0.03, cy + S * 0.02, 5)
    sp.paste(img, rocket.transpose(Image.FLIP_LEFT_RIGHT), cx + S * 0.03, cy + S * 0.02, -5)
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(S / 60)))
    img.alpha_composite(win, (round(cx - n / 2), round(cy - n / 2)))
    img.alpha_composite(ring_im)
    d = ImageDraw.Draw(img)
    for i in range(28):
        th_ = 2 * math.pi * i / 28
        r_ = (ro + ri) / 2
        x, y = cx + math.cos(th_) * r_, cy + math.sin(th_) * r_
        r = S * 0.0085
        d.ellipse((x - r + 1.5, y - r + 2, x + r + 1.5, y + r + 2), fill=(20, 16, 20, 255))
        d.ellipse((x - r, y - r, x + r, y + r), fill=(128, 124, 130, 255))
        d.ellipse((x - r * 0.55, y - r * 0.65, x + r * 0.1, y - r * 0.05), fill=(214, 210, 216, 255))
    d.ellipse((cx - ri, cy - ri, cx + ri, cy + ri), outline=(14, 10, 14, 255), width=max(2, S // 300))

    # crossed rockets and the larva, lower so the fireball shows between the noses
    if hero == "larva":
        larva = sp.asset("icons/bl/larva-biter.png", int(S * 0.40))
        sp.paste(img, larva, cx, cy + S * 0.175, 0)  # climbing out over the rim
    elif hero == "egg":
        egg = sp.asset("icons/bl/egg-spitter.png", int(S * 0.30))
        a = sp.to_f(img)
        sp.screen_glow(a, cx, cy + S * 0.20, S * 0.2, (150, 220, 80), 0.35, 1.4)  # it glows a bit
        img = sp.to_im(a).convert("RGBA")
        sp.paste(img, egg, cx + S * 0.0, cy + S * 0.19, -8)
    elif hero == "rockets":
        r = sp.asset("final/rocket/larva-rocket-biter-preview.png", int(S * 0.62))
        sp.paste(img, r, cx - S * 0.03, cy + S * 0.12, 5)
        sp.paste(img, r.transpose(Image.FLIP_LEFT_RIGHT), cx + S * 0.03, cy + S * 0.12, -5)
    elif hero == "machine":
        m_ = sp.asset("tech/final/ordnance-loading.png", int(S * 0.40))
        sp.paste(img, m_, cx, cy + S * 0.19, 0)
    elif hero == "cryo":
        c_ = sp.asset("icons/bl3/canister-cryo.png", int(S * 0.30))
        a = sp.to_f(img)
        sp.screen_glow(a, cx, cy + S * 0.18, S * 0.22, (90, 200, 255), 0.6, 1.4)
        img = sp.to_im(a).convert("RGBA")
        sp.paste(img, c_, cx, cy + S * 0.19, 0)
    elif hero == "poison":
        img = poison(img, S, cx, cy)
    elif hero == "laser":
        img = laser(img, S, cx, cy)
    d = ImageDraw.Draw(img)

    if with_text:
        pw, ph = S * 0.84, S * 0.15
        px0, py0 = cx - pw / 2, S * 0.80
        d.rectangle((px0 - 6, py0 - 6, px0 + pw + 6, py0 + ph + 6), fill=sp.SOOT + (255,))
        sp.hazard_band(d, (px0, py0, px0 + pw, py0 + ph), 22)
        inner_box = (px0 + 20, py0 + 16, px0 + pw - 20, py0 + ph - 16)
        d.rectangle(inner_box, fill=sp.SOOT + (255,))
        tf = sp.font("BigShoulders-Bold.ttf", int(S * 0.085))
        sp.text_centered(d, cx, inner_box[1] + S * 0.006, "ABOMINABLE ORDNANCE", tf, sp.CREAM, int(S * 0.004))
        sf = sp.font("BigShoulders-Bold.ttf", int(S * 0.05))
        s = "BREED  ·  LOAD  ·  FIRE"
        tw = d.textlength(s, font=sf) + S * 0.004 * (len(s) - 1)
        by0 = S * 0.025
        d.rectangle((cx - tw / 2 - 30, by0, cx + tw / 2 + 30, by0 + S * 0.075), fill=sp.SOOT + (235,))
        sp.text_centered(d, cx, by0 + S * 0.007, s, sf, sp.ORANGE, int(S * 0.004))
    a = sp.to_f(img)
    sp.grain(a, 0.012, 9)
    return sp.to_im(a)


if __name__ == "__main__":
    for hero in HEROES or ("egg", "laser"):
        crest2(1024, hero=hero).save(OUT / f"b3-crest-{hero}-1024.png", optimize=True)
        crest2(1024, with_text=False, hero=hero).crop((112, 112, 912, 912)).resize(
            (144, 144), Image.LANCZOS).save(OUT / f"b3-crest-{hero}-thumbnail-144.png", optimize=True)
