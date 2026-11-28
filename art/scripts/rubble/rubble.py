"""Rubble (remnants) for the breeding pod and the incubator, made from a frame of each building's art.
Usage: python rubble.py <pod|incubator> <collapsed|heap> <out.png> [seed]"""
import sys, math, random
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

G = '/home/claude/abominable-ordnance/graphics/entity/'
WHAT, STYLE, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
SEED = int(sys.argv[4]) if len(sys.argv) > 4 else 3
rnd = random.Random(SEED); nrnd = np.random.default_rng(SEED)

if WHAT == 'pod':
    frame = Image.open(G + 'breeding-pod/pathogen-lab-animation.png').crop((0, 0, 500, 500)).convert('RGBA')
    frame = frame.resize((357, 357), Image.LANCZOS)  # drawn for 7x7, shown at 5x5
    CANVAS, GOO = 384, (0.32, 0.42, 0.12)
else:
    frame = Image.open(G + 'incubator/oxidizer-base.png').crop((0, 0, 275, 313)).convert('RGBA')
    CANVAS, GOO = 320, None


def burn(im, amount=0.55):
    """Darken, desaturate and soot the picture, unevenly."""
    a = np.asarray(im).astype(np.float32) / 255
    rgb, al = a[..., :3], a[..., 3:]
    grey = rgb.mean(axis=2, keepdims=True)
    rgb = rgb * 0.55 + grey * 0.45
    h, w = al.shape[:2]
    n = ndimage.gaussian_filter(nrnd.random((h, w)), 6); n = (n - n.min()) / (np.ptp(n) + 1e-6)
    soot = np.clip((n - 0.35) * 2.2, 0, 1)[..., None] * amount
    rgb = rgb * (1 - soot) * 0.78 + np.array([0.05, 0.04, 0.035]) * soot
    return Image.fromarray((np.concatenate([np.clip(rgb, 0, 1), al], 2) * 255).astype(np.uint8))


def shards(im, n):
    """Cut the picture into Voronoi pieces. Returns a list of (piece, centre)."""
    a = np.asarray(im); al = a[..., 3] > 20
    ys, xs = np.nonzero(al)
    idx = nrnd.choice(len(xs), n, replace=False)
    pts = np.stack([ys[idx], xs[idx]], 1)
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    d = (yy[..., None] - pts[:, 0]) ** 2 + (xx[..., None] - pts[:, 1]) ** 2
    lab = d.argmin(2)
    out = []
    for k in range(n):
        m = (lab == k) & al
        if m.sum() < 30:
            continue
        y0, y1 = np.nonzero(m.any(1))[0][[0, -1]]; x0, x1 = np.nonzero(m.any(0))[0][[0, -1]]
        piece = a[y0:y1 + 1, x0:x1 + 1].copy(); piece[..., 3] = piece[..., 3] * m[y0:y1 + 1, x0:x1 + 1]
        # ragged edges: erode the mask a little with noise
        pm = piece[..., 3] > 0
        er = ndimage.binary_erosion(pm, iterations=1) | (nrnd.random(pm.shape) > 0.5)
        piece[..., 3] = piece[..., 3] * (pm & er)
        out.append((Image.fromarray(piece), ((x0 + x1) / 2, (y0 + y1) / 2)))
    return out


def stain(canvas, c, r, color, alpha):
    h = w = canvas.size[0]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    n = ndimage.gaussian_filter(nrnd.random((h, w)), 10); n = (n - n.min()) / (np.ptp(n) + 1e-6)
    d = np.hypot((xx - c[0]) / r, (yy - c[1]) / (r * 0.8))
    m = np.clip((1.0 - d + (n - 0.5) * 0.9) * 2.5, 0, 1) * alpha
    layer = np.zeros((h, w, 4), np.float32); layer[..., :3] = color; layer[..., 3] = m
    canvas.alpha_composite(Image.fromarray((layer * 255).astype(np.uint8)))


def goo(canvas, c, r, color, alpha=0.92, flat=0.7, soft=3.5):
    """A wet, glossy pool of the pod's green culture: darker at the rim, with highlights."""
    h = w = canvas.size[0]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    n = ndimage.gaussian_filter(nrnd.random((h, w)), max(3, r / 6)); n = (n - n.min()) / (np.ptp(n) + 1e-6)
    d = np.hypot((xx - c[0]) / r, (yy - c[1]) / (r * flat)) + (n - 0.5) * 0.8
    m = np.clip((1.0 - d) * soft, 0, 1)
    depth = np.clip((1.0 - d) * 2.2, 0, 1)
    col = np.array(color)[None, None] * (0.45 + 0.5 * depth[..., None])
    hl = np.clip((ndimage.gaussian_filter(n, 2) - 0.62) * 9, 0, 1) * depth  # gloss
    col = col * (1 - hl[..., None] * 0.7) + np.array([0.85, 0.95, 0.6]) * hl[..., None] * 0.7
    layer = np.zeros((h, w, 4), np.float32); layer[..., :3] = np.clip(col, 0, 1); layer[..., 3] = m * alpha
    canvas.alpha_composite(Image.fromarray((layer * 255).astype(np.uint8)))


def place(canvas, piece, x, y, rot, shade=None):
    """Draw a piece with its own small shadow and a random brightness, so the heap reads as 3D."""
    p = piece.rotate(rot, resample=Image.BICUBIC, expand=True)
    shade = rnd.uniform(0.72, 1.08) if shade is None else shade
    a = np.asarray(p).astype(np.float32); a[..., :3] = np.clip(a[..., :3] * shade, 0, 255)
    p = Image.fromarray(a.astype(np.uint8))
    sil = np.zeros_like(a); sil[..., 3] = a[..., 3] * 0.65
    sh = Image.fromarray(sil.astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6))
    x0, y0 = int(x - p.width / 2), int(y - p.height / 2)
    canvas.alpha_composite(sh, (x0 + 3, y0 + 4))
    canvas.alpha_composite(p, (x0, y0))


def bed(canvas, src, cx, cy, R, n=260):
    """A dense bed of small dark scrap, so the gaps between the big pieces show wreckage, not ground."""
    for p, _ in shards(src, n):
        r = R * math.sqrt(rnd.random()); a = rnd.uniform(0, 2 * math.pi)
        p = p.resize((max(2, int(p.width * 0.6)), max(2, int(p.height * 0.6))))
        place(canvas, p, cx + math.cos(a) * r, cy + math.sin(a) * r * 0.78, rnd.uniform(0, 360), rnd.uniform(0.45, 0.75))


def build():
    C = CANVAS; cx = cy = C / 2
    debris = Image.new('RGBA', (C, C))
    src = burn(frame)
    bed(debris, src, cx, cy + C * 0.03, C * 0.38)
    if STYLE == 'collapsed':
        # the building slumps: squash it towards the ground, then break it apart in place
        sq = src.resize((src.width, int(src.height * 0.62)), Image.LANCZOS)
        pieces = shards(sq, 46)
        ox, oy = cx - sq.width / 2, cy - sq.height / 2 + C * 0.04
        rnd.shuffle(pieces)
        for k, (p, (px, py)) in enumerate(pieces):
            if rnd.random() < 0.04:
                continue  # a gap where a piece fell in
            dx, dy = px - sq.width / 2, py - sq.height / 2
            push = rnd.uniform(1.0, 1.07)
            place(debris, p, ox + sq.width / 2 + dx * push + rnd.uniform(-5, 5),
                  oy + sq.height / 2 + dy * push + rnd.uniform(-3, 6), rnd.uniform(-14, 14))
        small = shards(src, 140)
        for p, _ in small[:45]:  # loose scrap around the edge
            a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(0.36, 0.45) * C
            p = p.resize((max(2, int(p.width * 0.55)), max(2, int(p.height * 0.55))))
            place(debris, p, cx + math.cos(a) * r, cy + math.sin(a) * r * 0.8, rnd.uniform(0, 360))
    else:
        # a heap of broken parts: big pieces in the middle, small ones spread out
        pieces = shards(src, 120)
        pieces.sort(key=lambda t: -(t[0].width * t[0].height))
        n = len(pieces)
        order = []
        for k, (p, _) in enumerate(pieces):
            big = k < n * 0.18
            spread = 0.12 if big else 0.24
            r = abs(nrnd.normal(0, spread)) * C * 0.75
            r = min(r, C * 0.4)
            a = rnd.uniform(0, 2 * math.pi)
            s = 1.0 if big else rnd.uniform(0.6, 0.9)
            order.append((cy + math.sin(a) * r * 0.8, p.resize((max(2, int(p.width * s)), max(2, int(p.height * s)))),
                          cx + math.cos(a) * r))
        # far edge first, so nearer scrap overlaps it; big pieces on top in the middle
        order.sort(key=lambda t: t[0])
        for y, p, x in order:
            place(debris, p, x, y, rnd.uniform(0, 360))
    out = Image.new('RGBA', (C, C))
    stain(out, (cx, cy + C * 0.03), C * 0.44, (0.06, 0.05, 0.04), 0.45)  # scorched ground
    if GOO:  # the pod's culture spills out from under the wreck
        goo(out, (cx - C * 0.16, cy + C * 0.33), C * 0.2, (0.36, 0.52, 0.10), flat=0.5)
    sh = np.asarray(debris)[..., 3].astype(np.float32) / 255
    sh = ndimage.gaussian_filter(ndimage.shift(sh, (C * 0.012, C * 0.02)), 2) * 0.45
    shadow = np.zeros((C, C, 4), np.uint8); shadow[..., 3] = (sh * 255).astype(np.uint8)
    out.alpha_composite(Image.fromarray(shadow))
    out.alpha_composite(debris)
    if GOO:  # and pools on top of the wreck
        for gx, gy, gr in ((-0.12, 0.12, 0.07), (0.05, -0.02, 0.05), (0.18, 0.15, 0.045), (-0.22, -0.08, 0.04)):
            goo(out, (cx + gx * C, cy + gy * C), gr * C, (0.30, 0.44, 0.08), 0.6, soft=2.0)
    out.save(OUT, optimize=True)


build()
