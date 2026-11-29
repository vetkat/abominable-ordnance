"""Preview the three larva flare versions from the real sprite sheets, at 2x game zoom (64 px per tile).
Simulates what the game does: the flare falls from a height, plays its 16-frame animation,
trivial smoke puffs rise, grow and fade, and the light layer shows at night."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

S = '/home/claude/icons/flare-sheets/'
T = 64; K = 0.5            # sheets are 128 px per tile; the preview is 64
W = H = 4 * T; N = 96      # 4x4 tiles, 96 ticks shown at 30 fps
CX, CY = W // 2, int(H * 0.6)
rng = np.random.default_rng(2)


def frames(name, fw, fh, n=16, line=4):
    sh = Image.open(S + name).convert('RGBA')
    out = []
    for i in range(n):
        f = sh.crop(((i % line) * fw, (i // line) * fh, (i % line + 1) * fw, (i // line + 1) * fh))
        out.append(f.resize((round(fw * K), round(fh * K)), Image.LANCZOS))
    return out


LURE = {v: (frames(f'larva-flare-lure-{v}.png', 64, 96), frames(f'larva-flare-lure-{v}-glow.png', 64, 96),
            frames(f'larva-flare-lure-{v}-shadow.png', 128, 96)) for v in (1, 2, 3)}
LIGHT = frames('larva-flare-lure-light.png', 384, 384)
GGLOW = frames('larva-flare-lure-ground-glow.png', 384, 384)
SMOKE = frames('larva-flare-smoke.png', 64, 64)
DOT = frames('larva-flare-dot.png', 64, 64); DLIGHT = frames('larva-flare-dot-light.png', 128, 128)
SCORCH = frames('larva-flare-dot-scorch.png', 64, 64)[0]

g = ndimage.gaussian_filter(rng.random((H, W)), 3) * 0.6 + ndimage.gaussian_filter(rng.random((H, W)), 0.8) * 0.4
g = (g - g.min()) / np.ptp(g)
GROUND = Image.fromarray((np.stack([0.33 + 0.1 * g, 0.29 + 0.08 * g, 0.21 + 0.06 * g], 2) * 255).astype(np.uint8)).convert('RGBA')


def put(canvas, im, x, y, shift=(0, 0)):
    """Draw im centred on (x, y) plus shift (in preview pixels)."""
    canvas.alpha_composite(im, (round(x - im.width / 2 + shift[0]), round(y - im.height / 2 + shift[1])))


def add(base, im, x, y, k=1.0):
    """Additive blend, as draw_as_glow and light layers do."""
    a = np.asarray(base).astype(np.float32)
    l = np.asarray(im).astype(np.float32)
    x0, y0 = round(x - im.width / 2), round(y - im.height / 2)
    xs, ys = max(0, x0), max(0, y0); xe, ye = min(W, x0 + im.width), min(H, y0 + im.height)
    if xe <= xs or ye <= ys:
        return base
    sub = l[ys - y0:ye - y0, xs - x0:xe - x0]
    a[ys:ye, xs:xe, :3] += sub[..., :3] * (sub[..., 3:] / 255) * k
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def crossmark(d, color=(235, 120, 40)):
    r = int(0.55 * T)
    d.ellipse((CX - r, CY - r * 0.62, CX + r, CY + r * 0.62), outline=color + (210,), width=2)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        d.line((CX + dx * r * 0.55, CY + dy * r * 0.34, CX + dx * r * 1.25, CY + dy * r * 0.78), fill=color + (220,), width=2)


class Smoke:
    """A trivial smoke: spawned at the tip, rises, drifts with the wind, grows, fades."""
    def __init__(self):
        self.p = []

    def tick(self, emit_at, falling=False):
        for _ in range(2 if emit_at else 0):
            # in the air the puffs hang where they were made, so they draw a trail above the falling flare
            self.p.append(dict(x=emit_at[0] + rng.normal(0, 1.5), y=emit_at[1], vx=rng.normal(0.25, 0.1),
                               vy=-rng.uniform(0.1, 0.25) if falling else -rng.uniform(0.55, 0.8),
                               age=0, f=int(rng.integers(16))))
        for q in self.p:
            q['x'] += q['vx']; q['y'] += q['vy']; q['vy'] *= 0.985; q['age'] += 1
        self.p = [q for q in self.p if q['age'] < 75]

    def draw(self, canvas):
        for q in self.p:
            t = q['age'] / 75
            sc = 0.45 + 2.0 * t
            im = SMOKE[(q['f'] + q['age'] // 3) % 16]
            im = im.resize((max(1, int(im.width * sc)), max(1, int(im.height * sc))), Image.LANCZOS)
            a = np.asarray(im).astype(np.float32); a[..., 3] *= min(1, q['age'] / 6) * (1 - t) ** 1.2 * 0.8
            put(canvas, Image.fromarray(a.astype(np.uint8)), q['x'], q['y'])


def scene(kind, tick, smoke, night):
    v = 1 + (tick // N) % 3 if False else 1
    c = GROUND.copy(); d = ImageDraw.Draw(c)
    crossmark(d)
    dot = kind in ('dot', 'both'); lure = kind in ('lure', 'both')
    fx, fy = (CX - 8, CY - 6) if kind == 'both' else (CX, CY)
    drop0, land = (0, 22) if kind == 'lure' else (18, 40)
    if dot:
        put(c, SCORCH, CX, CY)
    height = None
    if lure and tick >= drop0:
        f = min(1.0, (tick - drop0) / (land - drop0)); height = (1 - f * f) * 3 * T
    body = glow = None
    if lure and tick == 0:
        smoke.p.clear()  # the last flare has burnt out: its smoke goes with it
    if height is not None:
        fr = (tick // 2) % 16
        b, gl, sh = LURE[v]
        # shadow on the ground, pushed right by the height, like a projectile's
        put(c, sh[fr], fx + height * 0.35, fy, (round(32 * K), round(-36 * K)))
        smoke.tick((fx + 2, fy - 20 - height), falling=tick < land)
        smoke.draw(c)
        put(c, b[fr], fx, fy - height, (0, round(-36 * K)))
        glow = (gl[fr], fx, fy - height + round(-36 * K))
    else:
        smoke.tick(None); smoke.draw(c)
    if dot:
        c = add(c, DOT[(tick // 2) % 16], CX, CY, 1.0)
    if glow:
        c = add(c, GGLOW[(tick // 2) % 16], fx, fy - height, 1.0)
        c = add(c, glow[0], glow[1], glow[2], 1.0)
    if night:  # darkness, then the light layers
        a = np.asarray(c).astype(np.float32); a[..., :3] *= 0.22
        c = Image.fromarray(a.astype(np.uint8))
        if height is not None:
            l = LIGHT[(tick // 2) % 16]
            a = np.asarray(c).astype(np.float32); base = a.copy()
            lim = np.asarray(l).astype(np.float32)
            x0, y0 = round(fx - l.width / 2), round(fy - height - l.height / 2)
            xs, ys = max(0, x0), max(0, y0); xe, ye = min(W, x0 + l.width), min(H, y0 + l.height)
            sub = lim[ys - y0:ye - y0, xs - x0:xe - x0]
            if xe <= xs or ye <= ys:
                sub = None
        if height is not None and sub is not None:
            # light multiplies the scene back up (lit areas show their real colour)
            lit = np.asarray(GROUND).astype(np.float32)[ys:ye, xs:xe, :3]
            orig = np.asarray(c).astype(np.float32)[ys:ye, xs:xe, :3] / 0.22
            m = sub[..., 3:] / 255 * (sub[..., :3] / 255)
            a[ys:ye, xs:xe, :3] = base[ys:ye, xs:xe, :3] * (1 - m) + orig * m * 1.15
            c = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
        if dot:
            c = add(c, DLIGHT[(tick // 2) % 16], CX, CY, 0.9)
            c = add(c, DOT[(tick // 2) % 16], CX, CY, 1.0)
        if glow:
            c = add(c, glow[0], glow[1], glow[2], 1.0)
    return c


F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 15)
kinds = [('lure', '1  Lure flare'), ('dot', '2  Laser dot'), ('both', '3  Both')]
smokes = {(k, n): Smoke() for k, _ in kinds for n in (0, 1)}
out = []
for loop in range(2):  # the second loop has smoke already in the air at the start
    for t in range(N):
        fr = Image.new('RGB', (3 * W + 40, 2 * H + 60), (40, 39, 37)); dd = ImageDraw.Draw(fr)
        for i, (k, lab) in enumerate(kinds):
            dd.text((14 + i * (W + 10), 5), lab, fill=(255, 200, 120), font=F)
            for n in (0, 1):
                fr.paste(scene(k, t, smokes[(k, n)], n).convert('RGB'), (10 + i * (W + 10), 26 + n * (H + 30)))
        dd.text((14, H + 32), 'At night', fill=(200, 195, 185), font=F)
        if loop:
            out.append(fr)
out[70].save('/home/claude/out/larva-flare-sheets-still.png')
pal = out[70].quantize(colors=160, method=Image.Quantize.MEDIANCUT)
q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in out[::2]]
q[0].save('/home/claude/out/larva-flare-ingame.gif', save_all=True, append_images=q[1:], duration=66, loop=0)
print(len(out))
