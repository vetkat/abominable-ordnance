"""Sounds for a loaded monster going feral, from Freesound animal recordings (CC0 and CC BY), slowed and
filtered so they no longer sound like the animal. Three variations of each part:
feral-sting: the shared warning (a wet snap and a short rising screech);
feral-biter: a snarl rising into a roar; feral-spitter: an angry hiss with a wet gurgle.
Writes feral-snd/<name>.wav and used.json."""
import json, math, sys
import numpy as np, soundfile as sf
from scipy import signal
import build_real as B

for f in ('chosen.json', 'chosen2.json', 'chosen3.json', 'chosen4.json', 'chosen5.json', 'chosen6.json'):
    for c in json.load(open(f)):
        B.CH[c['id']] = c
SR = B.SR
rng = np.random.default_rng(79)
B.rng = rng


def norm(x):
    return x / (np.max(np.abs(x)) + 1e-9)


def fade(x, a=0.005, b=0.15):
    x = x.copy(); ka, kb = int(a * SR), min(len(x) // 2, int(b * SR))
    if ka: x[:ka] *= np.linspace(0, 1, ka)
    if kb: x[-kb:] *= np.linspace(1, 0, kb) ** 2
    return x


def at(buf, x, t, gain=1.0):
    x = fade(norm(x)); i = int(t * SR); j = min(len(buf), i + len(x)); buf[i:j] += x[:j - i] * gain


def loud_part(i, dur, k=0, skip=None):
    """The k-th loudest stretch of dur seconds in a recording (stretches do not overlap)."""
    x = B.load(i); n = int(dur * SR)
    if len(x) <= n:
        return x
    fr = int(0.05 * SR); m = len(x) // fr
    e = np.sqrt((x[:m * fr].reshape(m, fr) ** 2).mean(1))
    w = n // fr
    score = np.convolve(e, np.ones(w), 'valid')
    picks = []
    for s in np.argsort(-score):
        if all(abs(s - p) >= w for p in picks):
            picks.append(s)
        if len(picks) > k:
            break
    s = picks[min(k, len(picks) - 1)] * fr
    return x[s:s + n]


def swell(n, rise=0.35, hold=0.4):
    t = np.arange(n) / SR; d = n / SR
    return np.clip(t / rise, 0, 1) * np.clip((d - t) / max(0.05, d - rise - hold), 0, 1) ** 0.7


def sting(v):
    out = np.zeros(int(0.8 * SR))
    snaps = B.events(B.load([528263, 30931, 528263][v]), 0.1, 0.002, 0.12, top=6)
    snap = B.speed(snaps[v % len(snaps)], 0.9)
    at(out, B.filt(snap, 'high', 200), 0.0, 0.8)                               # a wet snap
    scr = B.speed(loud_part([697363, 413826, 697363][v], 0.7, v), [0.62, 0.55, 0.7][v])[:int(0.6 * SR)]
    scr = B.filt(B.filt(scr, 'high', 300), 'low', 6000)
    scr = scr * np.clip(np.arange(len(scr)) / (0.18 * SR), 0, 1) ** 1.5             # rising: the warning builds
    at(out, scr, 0.03, 0.75)
    return out


def biter(v):
    out = np.zeros(int(1.6 * SR))
    snarl = B.speed(loud_part([338674, 121565, 338674][v], 0.8, v), rng.uniform(0.7, 0.8))
    at(out, B.filt(B.filt(snarl, 'high', 60), 'low', 4500) * swell(len(snarl), 0.25, 0.5), 0.0, 0.8)
    roar = B.speed(loud_part(212764, 0.9, v), rng.uniform(0.72, 0.82))
    at(out, B.filt(B.filt(roar, 'high', 50), 'low', 5000) * swell(len(roar), 0.2, 0.5), 0.3, 1.0)
    rumble = B.speed(loud_part(527845, 0.8, v % 2), 0.55)                       # an elephant, slowed: a deep rumble
    at(out, B.filt(rumble, 'low', 900) * swell(len(rumble), 0.3, 0.5), 0.2, 0.55)
    return out


def spitter(v):
    out = np.zeros(int(1.5 * SR))
    hiss = B.speed(loud_part([706977, 553374, 540162][v], 1.1, v), rng.uniform(0.8, 0.9))
    at(out, B.filt(B.filt(hiss, 'high', 700), 'low', 9000) * swell(len(hiss), 0.08, 0.6), 0.05, 0.85)
    cat = B.speed(loud_part(146963, 0.5, v % 2), rng.uniform(0.7, 0.8))           # the hissing attack
    at(out, B.filt(B.filt(cat, 'high', 250), 'low', 7000), 0.0, 0.8)
    gurgle = B.speed(loud_part([523824, 90644, 523824][v], 1.0, v), 0.75)          # a wet throat
    at(out, B.filt(gurgle, 'low', 1500) * swell(len(gurgle), 0.15, 0.5), 0.12, 0.6)
    return out


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'feral-snd'
    used = {}
    for kind, fn, target in (('feral-sting', sting, -16), ('feral-biter', biter, -15), ('feral-spitter', spitter, -15)):
        for v in range(3):
            B.USED.clear()
            x = fn(v)
            fr = int(0.3 * SR)
            loud = max(math.sqrt(float(np.mean(x[i:i + fr] ** 2))) for i in range(0, len(x) - fr, fr // 4))
            x = x * (10 ** (target / 20) / (loud + 1e-12))
            if np.max(np.abs(x)) > 0.89:
                x = x * (0.89 / np.max(np.abs(x)))
            name = f'{kind}-{v + 1}'
            sf.write(f'{out}/{name}.wav', x.astype(np.float32), SR)
            used[name] = sorted(B.USED)
    json.dump(used, open(f'{out}/used.json', 'w'), indent=1)
    print(json.dumps(used))
