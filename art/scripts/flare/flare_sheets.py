"""Sprite sheets for the three larva flare versions.
Resolution: 128 px per tile, drawn at scale 0.25. Every sheet has 16 frames, 4 per line.
Out: /home/claude/icons/flare-sheets/ (see the table in README written at the end)."""
import math, json
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

OUT = '/home/claude/icons/flare-sheets/'
TILE = 128; FR = 16; LINE = 4
rng = np.random.default_rng(5)
spec = {}


def sheet(frames, name):
    w, h = frames[0].size
    s = Image.new('RGBA', (w * LINE, h * math.ceil(len(frames) / LINE)))
    for i, f in enumerate(frames):
        s.alpha_composite(f, ((i % LINE) * w, (i // LINE) * h))
    s.save(OUT + name, optimize=True)
    return w, h


def flicker(i, seed=0):
    return 0.82 + 0.18 * math.sin(i * 2 * math.pi / FR * 2 + seed) * math.sin(i * 2 * math.pi / FR * 3 + 1.3 + seed)


def radial(size, cx, cy, r, color, k, falloff=1.0):
    yy, xx = np.mgrid[0:size[1], 0:size[0]]
    d2 = ((xx - cx) ** 2 + ((yy - cy) / 0.75) ** 2) / (r * r)
    a = np.exp(-d2 * falloff) * k
    out = np.zeros((size[1], size[0], 4), np.float32)
    out[..., :3] = color; out[..., 3] = np.clip(a, 0, 1)
    return out


def to_img(a):
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


# ---------- lure flare: body, glow and shadow per variation ----------
FW, FH = 64, 96          # body frame
GX, GY = 32, 84          # where the stick meets the ground, in the frame
STICK_H = 0.42 * TILE    # the stick's height, fins included
for v in (1, 2, 3):
    im = Image.open(f'/home/claude/icons/brief/flare-stick-{v}.png').convert('RGBA')
    a = np.array(im)[..., 3] > 8; ys, xs = np.where(a)
    im = im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    im = im.resize((max(1, round(im.width * STICK_H / im.height)), round(STICK_H)), Image.LANCZOS)
    arr = np.asarray(im).astype(np.float32) / 255
    # the burning tip: bright, warm pixels
    lum = arr[..., :3].mean(2); tipmask = (lum > 0.6) & (arr[..., 0] > arr[..., 2] + 0.2) & (arr[..., 3] > 0.5)
    ty, tx = [c.mean() for c in np.nonzero(tipmask)] if tipmask.any() else (4, im.width / 2)
    # bottom of the stick sits on the ground point
    ox, oy = GX - im.width // 2, GY - im.height
    tip = (ox + tx, oy + ty)
    body, glow, shadow = [], [], []
    for i in range(FR):
        f = flicker(i, v)
        b = arr.copy(); b[..., :3] *= np.where(tipmask[..., None], f, 1.0)
        fr = Image.new('RGBA', (FW, FH)); fr.alpha_composite(to_img(b), (ox, oy)); body.append(fr)
        # glow: bloom around the tip, and a small warm halo on the ground (additive, also lit by day)
        g = radial((FW, FH), tip[0], tip[1], 7, (1.0, 0.55, 0.18), 0.9 * f)
        g2 = radial((FW, FH), GX, GY, 16, (1.0, 0.4, 0.1), 0.35 * f)
        g[..., :3] = (g[..., :3] * g[..., 3:] + g2[..., :3] * g2[..., 3:]) / np.maximum(g[..., 3:] + g2[..., 3:], 1e-6)
        g[..., 3] = np.clip(g[..., 3] + g2[..., 3], 0, 1); glow.append(to_img(g))
        # shadow: the stick laid on the ground towards the lower right (Factorio's sun is upper left)
        sil = np.array(fr)[..., 3].astype(np.float32) / 255
        sh = np.zeros((FH, FW * 2), np.float32)
        yy, xx = np.nonzero(sil > 0.05)
        hgt = GY - yy
        nx = (xx + hgt * 0.9).astype(int); ny = (GY - hgt * 0.32).astype(int)
        ok = (nx < FW * 2) & (ny >= 0)
        sh[ny[ok], nx[ok]] = np.maximum(sh[ny[ok], nx[ok]], sil[yy[ok], xx[ok]])
        sh = ndimage.grey_closing(sh, size=(2, 2))
        sh = ndimage.gaussian_filter(sh, 0.8)
        s = np.zeros((FH, FW * 2, 4), np.float32); s[..., 3] = np.clip(sh, 0, 1)
        shadow.append(to_img(s))
    sheet(body, f'larva-flare-lure-{v}.png')
    sheet(glow, f'larva-flare-lure-{v}-glow.png')
    sheet(shadow, f'larva-flare-lure-{v}-shadow.png')
# shift = frame centre minus the ground point, in pixels at 128 px per tile
spec['lure'] = dict(body=(FW, FH), shift_px=(FW / 2 - GX, FH / 2 - GY), shadow=(FW * 2, FH),
                    shadow_shift_px=(FW - GX, FH / 2 - GY))

# shared light for the lure flare (draw_as_light), 3 tiles wide
LW = 3 * TILE
light = []
for i in range(FR):
    f = flicker(i)
    light.append(to_img(radial((LW, LW), LW / 2, LW / 2, LW * 0.28, (1.0, 0.62, 0.32), 0.95 * f, 1.0)))
sheet(light, 'larva-flare-lure-light.png')
spec['lure_light'] = (LW, LW)

# ground glow for the lure flare (draw_as_glow, additive): a warm pool about 1.4 tiles round, seen by day too
GW = 3 * TILE
gg = []
for i in range(FR):
    f = flicker(i)
    gg.append(to_img(radial((GW, GW), GW / 2, GW / 2, 1.4 * TILE * 0.7, (1.0, 0.45, 0.12), 0.42 * f, 1.0)))
sheet(gg, 'larva-flare-lure-ground-glow.png')
spec['lure_ground_glow'] = (GW, GW)

# ---------- smoke puff for a trivial smoke prototype: sooty, brown-grey ----------
SW = 64
puffs = []
base = ndimage.gaussian_filter(rng.random((SW * 2, SW * 2)), 4)
for i in range(FR):
    t = i / FR
    yy, xx = np.mgrid[0:SW, 0:SW].astype(np.float32)
    n = ndimage.shift(base, (t * 9, -t * 6), mode='wrap')[:SW, :SW]
    n2 = ndimage.gaussian_filter(rng.random((SW, SW)), 1.5)
    n = (n - n.min()) / np.ptp(n)
    d = np.hypot(xx - SW / 2, yy - SW / 2) / (SW * 0.42)
    a = np.clip((1 - d) * 1.6 + (n - 0.5) * 1.1, 0, 1) ** 1.3
    shade = 0.62 + 0.3 * n + 0.12 * (n2 - 0.5)  # lumpy light and dark
    col = np.stack([0.74 * shade + 0.06, 0.69 * shade + 0.05, 0.63 * shade + 0.04], 2)  # soot brown-grey
    out = np.concatenate([col, a[..., None] * 0.95], 2)
    puffs.append(to_img(out))
sheet(puffs, 'larva-flare-smoke.png')
spec['smoke'] = (SW, SW)

# ---------- laser dot: glow (pulse and twitch), light, and a faint scorch ----------
DW = 64  # half a tile
dot, dlight, scorch = [], [], []
path = [(3 * math.sin(i * 0.9) + (5 if i in (5, 6, 11) else 0), 2 * math.cos(i * 1.3) - (3 if i in (6, 12) else 0))
        for i in range(FR)]
for i in range(FR):
    p = 0.75 + 0.25 * math.sin(i * 2 * math.pi / 8)
    jx, jy = path[i]
    g = radial((DW, DW), DW / 2 + jx, DW / 2 + jy, 15, (1.0, 0.1, 0.05), 1.0 * p, 1.1)
    core = radial((DW, DW), DW / 2 + jx, DW / 2 + jy, 5.5, (1.0, 0.78, 0.72), 1.0, 0.6)
    g[..., :3] = (g[..., :3] * g[..., 3:] + core[..., :3] * core[..., 3:]) / np.maximum(g[..., 3:] + core[..., 3:], 1e-6)
    g[..., 3] = np.clip(g[..., 3] + core[..., 3], 0, 1)
    dot.append(to_img(g))
    dlight.append(to_img(radial((TILE, TILE), TILE / 2 + jx, TILE / 2 + jy, 26, (1.0, 0.2, 0.12), 0.8 * p)))
# a small singed patch where the dot has been dancing: same in every frame
n = ndimage.gaussian_filter(rng.random((DW, DW)), 2); n = (n - n.min()) / np.ptp(n)
yy, xx = np.mgrid[0:DW, 0:DW]
d = np.hypot(xx - DW / 2, (yy - DW / 2) / 0.75) / 13
sc = np.zeros((DW, DW, 4), np.float32); sc[..., :3] = (0.06, 0.045, 0.035)
sc[..., 3] = np.clip((1 - d + (n - 0.5) * 0.9) * 1.2, 0, 0.4)
for i in range(FR):
    scorch.append(to_img(sc))
sheet(dot, 'larva-flare-dot.png'); sheet(dlight, 'larva-flare-dot-light.png'); sheet(scorch, 'larva-flare-dot-scorch.png')
spec['dot'] = (DW, DW); spec['dot_light'] = (TILE, TILE)
json.dump(spec, open(OUT + 'spec.json', 'w'), indent=1)
print(spec)
