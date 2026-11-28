"""Larva launcher shot and larva landing sounds, from Freesound recordings (CC0 and CC BY).
Four variations of each, so repeated shots do not sound the same. Writes shots/<name>.wav and shots/used.json."""
import json, math, sys
import numpy as np, soundfile as sf
from scipy import signal
import build_real as B

for c in json.load(open('chosen2.json')):
    B.CH[c['id']] = c
SR = B.SR
rng = np.random.default_rng(31)
B.rng = rng


def at(buf, x, t, gain=1.0):
    i = int(t * SR); j = min(len(buf), i + len(x))
    buf[i:j] += x[:j - i] * gain


def fade(x, a=0.002, b=0.05):
    x = x.copy(); ka, kb = int(a * SR), min(len(x) // 2, int(b * SR))
    if ka: x[:ka] *= np.linspace(0, 1, ka)
    if kb: x[-kb:] *= np.linspace(1, 0, kb) ** 2
    return x


def norm(x):
    return x / (np.max(np.abs(x)) + 1e-9)


def first_event(i, pre=0.01, post=1.5, k=0):
    ev = B.events(B.load(i), 0.3, pre, post, top=6)
    return ev[min(k, len(ev) - 1)]


def segment(i, start_frac, dur):
    x = B.load(i); s = int(start_frac * max(0, len(x) - dur * SR)); return x[s:s + int(dur * SR)]


THUMPS = [(249298, 0), (249298, 1), (249298, 2), (163458, 0), (187542, 0), (187542, 1)]
AIRS = [140578, 25709, 131302]
WETS = [447929, 447930, 445109, 198829]
HISSES = [428360, 840511, 100772, 428360]  # the longer ones, so the rocket audibly flies off


def shot(v):
    n = int(2.6 * SR); out = np.zeros(n)
    ti, tk = THUMPS[v % len(THUMPS)]
    thump = B.speed(first_event(ti, 0.005, 0.9, tk), rng.uniform(0.62, 0.72))      # slower, lower: a heavy tube, not a gun
    thump = B.filt(B.filt(thump, 'low', 2600), 'high', 35)
    at(out, fade(norm(thump), 0.001, 0.55), 0.0, 1.0)
    air = segment(AIRS[v % len(AIRS)], rng.uniform(0.1, 0.6), 0.6)                  # the burst of air behind it
    air = B.filt(B.filt(air, 'high', 400), 'low', 7000)
    env = np.exp(-np.arange(len(air)) / SR / 0.12)
    at(out, fade(norm(air) * env, 0.004, 0.2), 0.01, 0.35)
    wet = B.speed(first_event(WETS[v % len(WETS)], 0.005, 0.5), rng.uniform(0.75, 0.9))   # the larva squelching out
    at(out, fade(norm(B.filt(wet, 'low', 4500))), 0.02, 0.4)
    hiss = B.load(HISSES[v % len(HISSES)])                                        # the rocket hissing away
    hiss = B.filt(hiss[int(0.05 * len(hiss)):], 'high', 700)[:int(2.2 * SR)]
    he = np.minimum(1, np.arange(len(hiss)) / (0.12 * SR)) * np.exp(-np.arange(len(hiss)) / SR / 0.95)
    at(out, fade(norm(hiss) * he, 0.01, 0.7), 0.09, 0.5)
    return out


BODIES = [626405, 504626, 203040, 641046]
SPLATS = [360942, 446115, 133968, 445109, 42962]


def landing(v):
    n = int(1.0 * SR); out = np.zeros(n)
    body = B.speed(first_event(BODIES[v % len(BODIES)], 0.005, 0.42), rng.uniform(0.75, 0.85))  # one impact, no bounces
    at(out, fade(norm(B.filt(body, 'high', 35)), 0.002, 0.2), 0.0, 1.0)
    sp = first_event(SPLATS[(v + 1) % len(SPLATS)], 0.005, 0.4, int(rng.integers(0, 3)))
    at(out, fade(norm(B.filt(B.speed(sp, rng.uniform(0.85, 0.95)), 'low', 6000)), 0.002, 0.15), 0.012, 0.6)
    return out


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'shots'
    used = {}
    for kind, fn in (('launcher-shot', shot), ('larva-landing', landing)):
        for v in range(4):
            B.USED.clear()
            x = fn(v)
            # every variation equally loud: the loudest 0.4 s at the same level (shots -13 dBFS, landings -15),
            # and never above -1 dB peak. The game sets the final volume.
            fr = int(0.4 * SR)
            loud = max(math.sqrt(float(np.mean(x[i:i + fr] ** 2))) for i in range(0, len(x) - fr, fr // 4))
            x = x * (10 ** ((-13 if kind == 'launcher-shot' else -15) / 20) / loud)
            if np.max(np.abs(x)) > 0.89:
                x = x * (0.89 / np.max(np.abs(x)))
            st = np.stack([x, x], 1)
            name = f'{kind}-{v + 1}'
            sf.write(f'{out}/{name}.wav', st.astype(np.float32), SR)
            used[name] = sorted(B.USED)
            print(name, used[name])
    json.dump(used, open(f'{out}/used.json', 'w'), indent=1)
