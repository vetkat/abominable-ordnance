"""Inventory sounds for eggs, larvae, loaded larvae and chow, from Freesound recordings (CC0 and CC BY).
For each item group: a pick-up sound and a drop sound, three variations each. Short (0.2-0.4 s) and quiet,
because the player hears them all the time. Writes items-snd/<group>-<pick|drop>-<n>.wav and used.json."""
import json, math, sys
import numpy as np, soundfile as sf
import build_real as B

for f in ('chosen2.json', 'chosen3.json', 'chosen4.json'):
    for c in json.load(open(f)):
        B.CH[c['id']] = c
SR = B.SR
rng = np.random.default_rng(53)
B.rng = rng


def norm(x):
    return x / (np.max(np.abs(x)) + 1e-9)


def fade(x, a=0.002, b=0.04):
    x = x.copy(); ka, kb = int(a * SR), min(len(x) // 2, int(b * SR))
    if ka: x[:ka] *= np.linspace(0, 1, ka)
    if kb: x[-kb:] *= np.linspace(1, 0, kb) ** 2
    return x


def trim_second(x, after=0.08, rel=0.8):
    """Cut a sound just before a second hit: the next sound in the recording, caught in the window."""
    env = np.abs(x); w = int(0.004 * SR)
    env = np.convolve(env, np.ones(w) / w, 'same')
    main = env[:int(0.03 * SR)].max() if len(env) > int(0.03 * SR) else env.max()
    start = int(after * SR)
    rise = np.nonzero(env[start:] > rel * main)[0]
    if len(rise):
        cut = start + rise[0] - int(0.006 * SR)
        x = x[:max(cut, start)].copy()
        k = min(len(x) // 3, int(0.025 * SR)); x[-k:] *= np.linspace(1, 0, k) ** 2
    return x


def ev(i, k, post, gap=0.12):
    e = B.events(B.load(i), gap, 0.003, post, top=12)
    return trim_second(e[k % len(e)])


def mix(n, *layers):
    out = np.zeros(int(n * SR))
    for x, t, g in layers:
        x = fade(norm(x)); i = int(t * SR); j = min(len(out), i + len(x)); out[i:j] += x[:j - i] * g
    return out


def egg_pick(v):   # lifting an egg: a light tick of shell on cardboard
    tick = B.filt(B.speed(ev(489547, v, 0.15), 1.15), 'high', 600)
    crk = B.filt(ev(401142, v + 3, 0.06, 0.05), 'high', 1500)
    return mix(0.25, (tick, 0.0, 1.0), (crk, 0.01, 0.25))


def egg_drop(v):   # setting an egg down: a small, hollow shell tap
    tap = B.filt(B.speed(ev(367704, v, 0.12), rng.uniform(1.25, 1.45)), 'low', 6000)
    card = B.filt(ev(249769, v, 0.15), 'low', 3000)
    return mix(0.3, (tap, 0.0, 1.0), (card, 0.004, 0.35))


def larva_pick(v):  # a larva lifted: a small, short squelch
    src = [447929, 447930, 211605][v]
    return mix(0.3, (B.filt(B.speed(ev(src, v, 0.22), rng.uniform(1.1, 1.25)), 'low', 7000), 0.0, 1.0))


def larva_drop(v):  # a larva dropped: a wet plop
    src = [445109, 271666, 447930][v]
    plop = B.filt(B.speed(ev(src, v, 0.3), rng.uniform(1.0, 1.15)), 'low', 6000)
    return mix(0.35, (plop, 0.0, 1.0))


def loaded_pick(v):  # a larva in its metal casing: a light clink, the larva shifting inside
    clink = B.filt(B.speed(ev([259553, 538859, 259553][v], v, 0.15), rng.uniform(1.0, 1.15)), 'high', 300)
    sq = B.filt(B.speed(ev(447929, v + 1, 0.18), 0.9), 'low', 2500)
    return mix(0.3, (clink, 0.0, 1.0), (sq, 0.03, 0.45))


def loaded_drop(v):  # set down: a dull metal clunk, a squelch inside
    clunk = B.filt(B.speed(ev([133101, 133101, 259553][v], v, 0.25), rng.uniform(0.8, 0.9)), 'low', 5000)
    sq = B.filt(B.speed(ev(445109, v, 0.25), 0.85), 'low', 2500)
    return mix(0.4, (clunk, 0.0, 1.0), (sq, 0.02, 0.5))


def chow_pick(v):   # a moist scoop of feed
    src = [711416, 538708, 711416][v]
    return mix(0.35, (B.filt(ev(src, v * 2, 0.3), 'low', 7000), 0.0, 1.0))


def chow_drop(v):   # a sloppy plop of feed
    blob = B.filt(B.speed(ev(181918, v, 0.3), rng.uniform(0.85, 0.95)), 'low', 5000)
    wet = B.filt(ev(711416, v * 2 + 1, 0.25), 'low', 6000)
    return mix(0.4, (blob, 0.0, 1.0), (wet, 0.01, 0.5))


GROUPS = {'egg': (egg_pick, egg_drop), 'larva': (larva_pick, larva_drop),
          'loaded-larva': (loaded_pick, loaded_drop), 'chow': (chow_pick, chow_drop)}

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'items-snd'
    used = {}
    for g, (pick, drop) in GROUPS.items():
        for kind, fn in (('pick', pick), ('drop', drop)):
            for v in range(3):
                B.USED.clear()
                x = fn(v)
                fr = int(0.1 * SR)
                loud = max(math.sqrt(float(np.mean(x[i:i + fr] ** 2))) for i in range(0, len(x) - fr, fr // 4))
                x = x * (10 ** (-20 / 20) / (loud + 1e-12))             # quiet: the loudest 0.1 s at -20 dBFS
                if np.max(np.abs(x)) > 0.7:
                    x = x * (0.7 / np.max(np.abs(x)))
                name = f'{g}-{kind}-{v + 1}'
                sf.write(f'{out}/{name}.wav', x.astype(np.float32), SR)
                used[name] = sorted(B.USED)
    json.dump(used, open(f'{out}/used.json', 'w'), indent=1)
    print(json.dumps(used))
