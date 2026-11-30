"""Concept B, take 3: the porthole onto a poisoned nest that then gets nuked.

The poison cloud keeps the game's own teal.
Usage: python crest3.py <renders_dir> <fonts_dir> <out_dir> <shots_dir> [variant...]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SHOTS = Path(sys.argv[4])
VARIANTS = sys.argv[5:] or ["combo", "fog"]
sys.argv = sys.argv[:5]
import crest2 as c2  # noqa: E402
import splash as sp  # noqa: E402

OUT = Path(sys.argv[3])
c2.SHOTS = SHOTS


def green_fog(im, hue=92):
    """Move the teal poison cloud to acid green, leave the rest alone."""
    hsv = np.asarray(im.convert("HSV")).astype(np.float32)
    h = hsv[..., 0] * 360 / 255
    s = hsv[..., 1]
    m = np.clip(1 - np.abs(h - 188) / 34, 0, 1) * np.clip((s - 40) / 60, 0, 1)
    m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize(im.size).filter(
        __import__("PIL.ImageFilter", fromlist=["x"]).GaussianBlur(2))).astype(np.float32) / 255
    hsv[..., 0] = hsv[..., 0] * (1 - m) + (hue * 255 / 360) * m
    hsv[..., 1] = np.clip(hsv[..., 1] * (1 + 0.25 * m), 0, 255)
    return Image.fromarray(hsv.astype(np.uint8), "HSV").convert("RGB")


_orig_shot = c2.shot


def shot(spec, size):
    im = _orig_shot(spec, size)  # keep the game's own teal poison
    if spec[0].startswith("run4"):  # the flash lights the ground yellow; pull it back to dusk
        a = sp.to_f(im)
        lum = a.mean(axis=2, keepdims=True)
        a = a * np.where(lum > 0.85, 1.0, 0.62) ** 1 
        im = sp.to_im(a)
    return im


c2.shot = shot
c2.WIDE = ("run3-poison-00467-z0.9.jpg", (2157, 1092), 2160)
CLOSES = {"combo": ("run4-combo-00387-z0.9.jpg", (2080, 1080), 1600),
          "fog": ("run3-poison-00383-z1.2.jpg", (2157, 1092), 1500)}

if __name__ == "__main__":
    for v in VARIANTS:
        hero = None
        c2.CLOSE = CLOSES[v]
        c2.crest2(1024, hero=hero).save(OUT / f"b4-crest-poison-{v}-1024.png", optimize=True)
        c2.crest2(1024, with_text=False, hero=hero).crop((112, 112, 912, 912)).resize(
            (144, 144), Image.LANCZOS).save(OUT / f"b4-crest-poison-{v}-thumbnail-144.png", optimize=True)
