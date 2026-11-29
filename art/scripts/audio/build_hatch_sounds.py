"""Hatching sounds from Freesound recordings (CC0 and CC BY), four variations each:
egg-hatch: an egg spoils and a wild monster comes out (shell cracks, then a wet membrane tears);
larva-burst: a loaded larva lands and the loaded monster comes out (a flesh tear, a gush, a squelch).
Writes hatch-snd/<name>.wav and used.json."""
import json, math, sys
import numpy as np, soundfile as sf
import build_real as B
from build_item_sounds import trim_second

for f in ('chosen.json', 'chosen2.json', 'chosen3.json', 'chosen4.json', 'chosen5.json'):
    for c in json.load(open(f)):
        B.CH[c['id']] = c
SR = B.SR
rng = np.random.default_rng(67)
B.rng = rng


def norm(x):
    return x / (np.max(np.abs(x)) + 1e-9)


def fade(x, a=0.002, b=0.15):
    x = x.copy(); ka, kb = int(a * SR), min(len(x) // 2, int(b * SR))
    if ka: x[:ka] *= np.linspace(0, 1, ka)
    if kb: x[-kb:] *= np.linspace(1, 0, kb) ** 2
    return x


def at(buf, x, t, gain=1.0):
    x = fade(norm(x)); i = int(t * SR); j = min(len(buf), i + len(x)); buf[i:j] += x[:j - i] * gain


def ev(i, k, post, gap=0.1, trim=True):
    e = B.events(B.load(i), gap, 0.003, post, top=16)
    e = e[k % len(e)]
    return trim_second(e) if trim else e


def egg_hatch(v):
    out = np.zeros(int(1.4 * SR))
    t = 0.0
    for c in range(3 + v % 2):                       # a quick run of shell cracks, faster towards the end
        src = [656049, 118608, 656049, 250133][(v + c) % 4]
        at(out, B.filt(ev(src, v * 3 + c, 0.12, 0.08), 'high', 500), t, rng.uniform(0.45, 0.7))
        t += rng.uniform(0.09, 0.16) * (1 - 0.15 * c)
    tear = B.speed(ev([530919, 530919, 530919, 30931][v], [0, 3, 1, 0][v], 0.45, 0.2, trim=False), rng.uniform(0.85, 0.95))
    at(out, B.filt(tear, 'low', 7000), t + 0.03, 0.9)            # the membrane gives way
    sq = B.speed(ev(649982, v, 0.3), 0.9)
    at(out, B.filt(sq, 'low', 5000), t + 0.18, 0.7)              # and something wet slides out
    return out


def larva_burst(v):
    out = np.zeros(int(1.2 * SR))
    tear = B.speed(ev([30931, 530919, 528263, 530919][v], v + 1, 0.5, 0.2, trim=False), rng.uniform(0.78, 0.88))
    at(out, B.filt(tear, 'low', 6500), 0.0, 1.0)
    gush = B.speed(ev([563315, 458894, 204041, 563315][v], v, 0.6, 0.2, trim=False), rng.uniform(0.85, 0.95))
    at(out, B.filt(gush, 'low', 6000), 0.06, 0.75)
    sq = B.speed(ev([649982, 447929, 649982, 447930][v], v + 2, 0.3), 0.85)
    at(out, B.filt(sq, 'low', 4500), 0.25, 0.6)
    return out


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'hatch-snd'
    used = {}
    for kind, fn in (('egg-hatch', egg_hatch), ('larva-burst', larva_burst)):
        for v in range(4):
            B.USED.clear()
            x = fn(v)
            fr = int(0.3 * SR)
            loud = max(math.sqrt(float(np.mean(x[i:i + fr] ** 2))) for i in range(0, len(x) - fr, fr // 4))
            x = x * (10 ** (-17 / 20) / (loud + 1e-12))
            if np.max(np.abs(x)) > 0.89:
                x = x * (0.89 / np.max(np.abs(x)))
            name = f'{kind}-{v + 1}'
            sf.write(f'{out}/{name}.wav', x.astype(np.float32), SR)
            used[name] = sorted(B.USED)
    json.dump(used, open(f'{out}/used.json', 'w'), indent=1)
    print(json.dumps(used))
