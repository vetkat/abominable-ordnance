"""Concept A, take 2: "Launch day" over a real in-game nuke screenshot.

Usage: python realnuke.py <renders_dir> <fonts_dir> <out_dir> <screenshot>
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

shot = Path(sys.argv[4])
sys.argv = sys.argv[:4]
import splash as sp  # noqa: E402

OUT = Path(sys.argv[3])


def graded(src, box, W, H):
    """Crop the screenshot and grade it towards dusk without hiding the game."""
    im = sp.open_shot(src).crop(box).resize((W, H), Image.LANCZOS)
    a = sp.to_f(im)
    lum = a.mean(axis=2, keepdims=True)
    dusk = lum * sp.np.array([1.05, 0.78, 1.0]) + sp.np.array([0.02, 0.0, 0.05])  # violet shadows
    wgt = 0.45 * (1 - lum ** 1.5)  # leave the fireball its own colour
    a = a * (1 - wgt) + dusk * wgt
    a = a ** 1.15  # deeper midtones
    return a


def launch_day_real(W=1920, H=1080, with_text=True, crater=(1340, 560)):
    s = W / 2688
    x0 = 2280 - crater[0] / s
    y0 = 1020 - crater[1] / s
    a = graded(shot, (round(x0), round(y0), round(x0 + W / s), round(y0 + H / s)), W, H)
    # bloom on the fireball, and a warm glow on the ground around the crater
    sp.screen_glow(a, *crater, 620 * W / 1920, (255, 120, 40), 0.55, 1.8)
    sp.screen_glow(a, crater[0], crater[1] - 30 * W / 1920, 200 * W / 1920, (255, 230, 180), 0.6, 1.4)
    # darken the top-left so the title sits on night
    h, w, _ = a.shape
    yy, xx = sp.np.ogrid[:h, :w]
    shade = sp.np.clip(1 - (xx / w * 0.9 + yy / h * 0.9), 0, 1) ** 1.2
    a *= (1 - 0.6 * shade)[..., None]
    base = sp.to_im(a).convert("RGBA")

    rng = random.Random(9)
    k = W / 1920
    # the next rocket, already on its way in from the base on the left
    rocket = sp.asset("final/rocket/larva-rocket-biter-preview.png", int(600 * k))
    heading = 18  # degrees above horizontal, towards the crater
    angle = heading - 40.3
    rx, ry = (720 * k, 790 * k) if with_text else (800 * k, 840 * k)
    ang = math.radians(heading)
    a = sp.to_f(base)
    tail = (rx - math.cos(ang) * 290 * k, ry + math.sin(ang) * 290 * k)
    for i in range(14):
        t = i / 13
        sp.screen_glow(a, tail[0] - math.cos(ang) * 300 * k * t, tail[1] + math.sin(ang) * 300 * k * t,
                       130 * k * (1 - 0.6 * t), (255, 150, 40), 1.1 * (1 - t) + 0.15, 1.5)
    sp.screen_glow(a, *tail, 95 * k, (255, 250, 220), 1.2, 1.1)
    base = sp.to_im(a).convert("RGBA")
    sp.smoke(base, [(tail[0] - math.cos(ang) * d * k + rng.gauss(0, 6),
                     tail[1] + math.sin(ang) * d * k + rng.gauss(0, 6), (18 + d * 0.07) * k, 90 * (1 - d / 900))
                    for d in range(260, 900, 18)], 3, (120, 104, 110))
    # an egg flung out of the crater
    egg = sp.asset("icons/bl/egg-biter.png", int(52 * k))
    sp.paste(base, egg, crater[0] - 60 * k, crater[1] - 390 * k, 15)
    sp.paste(base, rocket, rx, ry, angle)
    d = ImageDraw.Draw(base)
    for i in range(6):
        off = (i - 2.5) * 30 * k
        ox, oy = math.sin(ang) * off, math.cos(ang) * off
        L = rng.uniform(110, 230) * k
        sx, sy = rx - math.cos(ang) * 380 * k + ox, ry + math.sin(ang) * 380 * k + oy
        d.line((sx, sy, sx - math.cos(ang) * L, sy + math.sin(ang) * L), fill=sp.CREAM + (190,), width=max(2, int(3 * k)))

    if with_text:
        sp.hazard_band(d, (0, H - 34, W, H), 30)
        tf = sp.font("BigShoulders-Bold.ttf", 176)
        x, y = 80, 60
        for word, yy_ in (("ABOMINABLE", y), ("ORDNANCE", y + 158)):
            d.text((x + 8, yy_ + 8), word, font=tf, fill=(120, 30, 20))
            d.text((x, yy_), word, font=tf, fill=sp.CREAM)
        sub = sp.font("BigShoulders-Bold.ttf", 44)
        sp.tracked(d, x + 4, y + 366, "BREED IT.  LOAD IT.  FIRE IT.", sub, sp.ORANGE, 6)
        small = sp.font("IBMPlexMono-Regular.ttf", 22)
        note = "* contents may hatch in flight. do not pet the ammunition."
        d.text((W - 60 - d.textlength(note, font=small), H - 82), note, font=small, fill=(240, 210, 180))
    a = sp.to_f(base)
    sp.vignette(a, 0.5)
    sp.grain(a, 0.012, 5)
    return sp.to_im(a)


if __name__ == "__main__":
    launch_day_real().save(OUT / "a2-launch-day-ingame-1920x1080.png", optimize=True)
    sq = launch_day_real(1920, 1080, with_text=False, crater=(1150, 470)).crop((440, 0, 1520, 1080))
    sq.save(OUT / "a2-launch-day-ingame-square-1080.png", optimize=True)
    sq.resize((144, 144), Image.LANCZOS).save(OUT / "a2-launch-day-ingame-thumbnail-144.png", optimize=True)
