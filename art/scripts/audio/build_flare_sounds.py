"""Larva flare sounds from Freesound recordings (CC0 and CC BY): the remote's click, the flare landing
(a clink, then it catches light), and the burning hiss as chunks.
The hiss chunks are 1.25 s long with 0.25 s equal-power fades. Started once a second, each chunk fades out
while the next fades in, so together they sound like one steady hiss, and the hiss ends within about
a second after the flare stops making chunks. Writes flare-snd/<name>.wav and flare-snd/used.json."""
import json, math, sys
import numpy as np, soundfile as sf
from scipy import signal
import build_real as B

for c in json.load(open('chosen3.json')):
    B.CH[c['id']] = c
SR = B.SR
rng = np.random.default_rng(41)
B.rng = rng


def norm(x):
    return x / (np.max(np.abs(x)) + 1e-9)


def fade(x, a=0.002, b=0.05):
    x = x.copy(); ka, kb = int(a * SR), min(len(x) // 2, int(b * SR))
    if ka: x[:ka] *= np.linspace(0, 1, ka)
    if kb: x[-kb:] *= np.linspace(1, 0, kb) ** 2
    return x


def at(buf, x, t, gain=1.0):
    i = int(t * SR); j = min(len(buf), i + len(x))
    buf[i:j] += x[:j - i] * gain


def first_event(i, pre=0.003, post=0.3, k=0, gap=0.15):
    ev = B.events(B.load(i), gap, pre, post, top=8)
    return ev[min(k, len(ev) - 1)]


def loudest(x, win=0.4):
    fr = int(win * SR)
    if len(x) <= fr:
        return math.sqrt(float(np.mean(x ** 2)))
    return max(math.sqrt(float(np.mean(x[i:i + fr] ** 2))) for i in range(0, len(x) - fr, fr // 4))


CLICKS = [164643, 431492, 487213, 85066]


def click(v):
    c = first_event(CLICKS[v], 0.002, 0.08, 0, 0.05)
    c = B.speed(c, rng.uniform(0.82, 0.9))              # a little lower: a chunky pointer button, not a biro
    c = B.filt(c, 'high', 300)
    out = np.zeros(int(0.2 * SR)); at(out, fade(norm(c), 0.001, 0.02), 0.005)
    return out


CLINKS = [259553, 213124, 133101, 369708]
IGNITES = [348767, 348767, 524306, 248236]


def landing(v):
    out = np.zeros(int(1.6 * SR))
    clink = B.filt(B.speed(first_event(CLINKS[v], 0.003, 0.35), rng.uniform(1.05, 1.2)), 'high', 150)   # small, light
    at(out, fade(norm(clink), 0.001, 0.12), 0.0, 0.9)
    ig = B.load(348767)                                  # the road flare catching light, at a different point each time
    st = int(rng.uniform(0.0, 0.35) * SR); ig = B.speed(ig[st:st + int(1.4 * SR)], rng.uniform(0.9, 1.1))[:int(1.2 * SR)]
    ig = B.filt(ig, 'high', 250)
    env = np.minimum(1, np.arange(len(ig)) / (0.02 * SR))
    at(out, fade(norm(ig) * env, 0.003, 0.4), 0.22, 0.7)
    if IGNITES[v] != 348767:                            # a match strike as the spark that lights it
        strike = B.filt(B.events(B.load(IGNITES[v]), 0.3, 0.005, 0.25, top=3)[0], 'high', 400)
        at(out, fade(norm(strike), 0.002, 0.08), 0.2, 0.35)
    return out


HISS = [348766, 317834]
SPARK = [316682, 102264]


def hiss_chunk(v):
    n = int(1.25 * SR)
    h = B.load(HISS[v % 2]); s = B.steady_segment(h, 6.0)
    off = int(rng.uniform(0, 4.5) * SR); h = B.filt(s[off:off + n], 'high', 200)
    sp = B.load(SPARK[(v // 2) % 2]); s2 = B.steady_segment(sp, 6.0)
    off = int(rng.uniform(0, 4.5) * SR); sp = B.filt(s2[off:off + n], 'high', 1500)
    x = B.lvl(h, 0.1) + B.lvl(sp, 0.035)
    k = int(0.25 * SR); t = np.linspace(0, math.pi / 2, k)
    x[:k] *= np.sin(t); x[-k:] *= np.cos(t)            # equal-power fades: overlapping chunks keep a steady level
    return x


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'flare-snd'
    used = {}
    targets = {'larva-remote-click': -18, 'larva-flare-landing': -16, 'larva-flare-hiss': -28}
    for kind, fn in (('larva-remote-click', click), ('larva-flare-landing', landing), ('larva-flare-hiss', hiss_chunk)):
        for v in range(4):
            B.USED.clear()
            x = fn(v)
            win = 0.1 if kind == 'larva-remote-click' else 0.4
            x = x * (10 ** (targets[kind] / 20) / (loudest(x, win) + 1e-12))
            if np.max(np.abs(x)) > 0.89:
                x = x * (0.89 / np.max(np.abs(x)))
            name = f'{kind}-{v + 1}'
            sf.write(f'{out}/{name}.wav', x.astype(np.float32), SR)
            used[name] = sorted(B.USED)
            print(name, used[name])
    json.dump(used, open(f'{out}/used.json', 'w'), indent=1)
