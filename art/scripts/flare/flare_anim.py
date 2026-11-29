"""Three larva flare concepts as looping previews at 2x game zoom (1 tile = 64 px).
1 lure: a flare canister falls onto the crossmark, then burns with orange smoke.
2 dot: a red laser dot pulses and twitches on the crossmark.
3 both: the dot marks the spot, then the flare drops onto it."""
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

T = 64            # one tile
W = H = 5 * T     # 5x5 tiles
N = 90            # frames, 30 fps
CX, CY = W // 2, int(H * 0.56)
rng = np.random.default_rng(1)

# plain dirt ground, our own
g = ndimage.gaussian_filter(rng.random((H, W)), 3) * 0.6 + ndimage.gaussian_filter(rng.random((H, W)), 0.8) * 0.4
g = (g - g.min()) / np.ptp(g)
GROUND = np.stack([0.33 + 0.10 * g, 0.29 + 0.08 * g, 0.21 + 0.06 * g], 2)

stick = Image.open('/home/claude/icons/brief/flare-stick.png').convert('RGBA')
a = np.array(stick)[..., 3] > 8; ys, xs = np.where(a)
stick = stick.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
sh = int(0.42 * T); STICK = stick.resize((int(stick.width * sh / stick.height), sh), Image.LANCZOS)


def glow(img, x, y, r, color, k):
    yy, xx = np.mgrid[0:H, 0:W]
    d2 = ((xx - x) ** 2 + (yy - y) ** 2) / (r * r)
    img += np.exp(-d2)[..., None] * np.array(color) * k


def crossmark(draw, t, color=(235, 120, 40)):
    r = int(0.62 * T); p = 1 + 0.04 * math.sin(t * 2 * math.pi / 30)
    r = int(r * p)
    draw.ellipse((CX - r, CY - r * 0.62, CX + r, CY + r * 0.62), outline=color + (200,), width=3)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        x0, y0 = CX + dx * r * 0.55, CY + dy * r * 0.62 * 0.55
        x1, y1 = CX + dx * r * 1.25, CY + dy * r * 0.62 * 1.25
        draw.line((x0, y0, x1, y1), fill=color + (220,), width=3)


class Smoke:
    def __init__(self):
        self.p = []

    def step(self, emit, x, y):
        if emit:
            for _ in range(2):
                self.p.append([x + rng.normal(0, 1.5), y, rng.normal(0.3, 0.18), -rng.uniform(0.6, 1.0),
                               rng.uniform(4, 6), 0])
        for q in self.p:
            q[0] += q[2]; q[1] += q[3]; q[4] += 0.3; q[5] += 1
        self.p = [q for q in self.p if q[5] < 70]

    def draw(self, layer):
        d = ImageDraw.Draw(layer)
        for x, y, _, _, r, age in self.p:
            a = int(160 * (1 - age / 70) ** 0.7)
            c = (235, 150, 80) if age < 10 else (175, 165, 155)
            d.ellipse((x - r, y - r, x + r, y + r), fill=c + (a,))


def frame(kind, t, smoke):
    img = GROUND.copy()
    land = 24 if kind == 'lure' else 40
    fall0 = 0 if kind == 'lure' else 16
    dot_on = kind in ('dot', 'both')
    flare_on = kind in ('lure', 'both')
    # dot position: twitches like a cat toy, but stays on the crossmark
    jx = jy = 0.0
    if dot_on:
        jx = 3 * math.sin(t * 0.9) + (6 if (t // 11) % 4 == 1 else 0) * math.sin(t * 2.3)
        jy = 2 * math.cos(t * 1.3)
    landed = flare_on and t >= land
    global FX, FY
    FX, FY = (CX - 9, CY - 7) if kind == 'both' else (CX, CY)
    if landed:  # light pool around the burning flare
        flick = 0.85 + 0.15 * math.sin(t * 1.7) * math.sin(t * 0.63)
        glow(img, FX, FY, 1.4 * T, (1.0, 0.45, 0.12), 0.36 * flick)
    if dot_on:
        pulse = 0.75 + 0.25 * math.sin(t * 2 * math.pi / 15)
        glow(img, CX + jx, CY + jy, 0.26 * T, (1.0, 0.08, 0.05), 0.5 * pulse)
    im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).convert('RGBA')
    layer = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(layer)
    crossmark(d, t)
    if flare_on:
        if t < fall0:
            height = None
        elif t < land:
            f = (t - fall0) / (land - fall0); height = (1 - f * f) * 3.2 * T
        else:
            height = 0.0
        if height is not None:
            # shadow on the ground, to the lower right like Factorio's sun; sharper as it nears the ground
            s = 1 + height / T * 0.5
            sx, sy = FX + 3 + height * 0.25, FY + 2
            d.ellipse((sx - 5 * s, sy - 2 * s, sx + 5 * s, sy + 2 * s), fill=(0, 0, 0, int(150 / s)))
            if t == land or t == land + 1:  # a puff of dust when it lands
                for k in range(8):
                    a = k / 8 * 2 * math.pi
                    d.ellipse((FX + math.cos(a) * 8 - 3, FY + math.sin(a) * 3.5 - 2, FX + math.cos(a) * 8 + 3,
                               FY + math.sin(a) * 3.5 + 2), fill=(150, 130, 100, 150))
            smoke.step(landed, FX, FY - STICK.height + 5)
            smoke.draw(layer)
            layer.alpha_composite(STICK, (int(FX - STICK.width / 2), int(FY - STICK.height + 3 - height)))
    if dot_on:  # the dot itself, bright core, in front of the flare
        for r, c in ((5, (255, 40, 30, 150)), (3, (255, 120, 100, 255)), (1.5, (255, 230, 220, 255))):
            d.ellipse((CX + jx - r, CY + jy - r * 0.8, CX + jx + r, CY + jy + r * 0.8), fill=c)
    im.alpha_composite(layer)
    if landed:  # the burning tip glows over the sprite
        tip = np.zeros((H, W, 3))
        glow(tip, FX, FY - STICK.height + 7, 9, (1.0, 0.55, 0.2), 1.0 * (0.85 + 0.15 * math.sin(t * 1.9)))
        im = Image.fromarray(np.clip(np.asarray(im)[..., :3] + tip * 255, 0, 255).astype(np.uint8)).convert('RGBA')
    return im


F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 16)
labels = [('lure', '1  Lure flare'), ('dot', '2  Laser dot'), ('both', '3  Both')]
smokes = {k: Smoke() for k, _ in labels}
frames = []
# warm the smoke up for one loop so the loop has no visible seam
for loop in range(2):
    for t in range(N):
        row = Image.new('RGB', (3 * W + 40, H + 28 + H // 2 + 34), (40, 39, 37))
        dd = ImageDraw.Draw(row)
        for i, (k, lab) in enumerate(labels):
            fr = frame(k, t, smokes[k]).convert('RGB')
            row.paste(fr, (10 + i * (W + 10), 28))
            row.paste(fr.resize((W // 2, H // 2), Image.LANCZOS), (10 + i * (W + 10) + W // 4, H + 28 + 30))
            dd.text((14 + i * (W + 10), 5), lab, fill=(255, 200, 120), font=F)
        dd.text((14, H + 34), 'At game size (zoom 1):', fill=(200, 195, 185), font=F)
        if loop:
            frames.append(row)
frames[60].save('/home/claude/out/larva-flare-still-3.png')
half = frames[::2]
pal = half[45 // 2].quantize(colors=128, method=Image.Quantize.MEDIANCUT)
q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in half]
q[0].save('/home/claude/out/larva-flare-concepts-3.gif', save_all=True, append_images=q[1:], duration=66, loop=0)
print(len(frames))
