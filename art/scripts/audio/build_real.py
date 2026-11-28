"""Pod and incubator loops from Freesound recordings (CC0 and CC BY).
Beds are long recordings, slowed, filtered and layered; events are single sounds cut from recordings
and scattered. Each loop is 12 s and seamless. Writes out/<name>.wav and used.json (the credits)."""
import json, math, sys
import numpy as np, soundfile as sf
from scipy import signal

SR = 44100; LOOP = 12.0; XF = 1.5
rng = np.random.default_rng(23)
CH = {c['id']: c for c in json.load(open('chosen.json'))}
USED = set()


def load(i):
    USED.add(i)
    x, _ = sf.read(CH[i]['wav'])
    return x / (np.max(np.abs(x)) + 1e-9)


def speed(x, f):
    """Play at f times the speed: f < 1 is slower and lower, which makes liquids sound thicker."""
    up, down = 100, int(round(100 * f))
    return signal.resample_poly(x, up, down)


def filt(x, kind, f, order=4):
    return signal.sosfilt(signal.butter(order, f, btype=kind, fs=SR, output='sos'), x)


def rms(x):
    return math.sqrt(float(np.mean(x ** 2)) + 1e-12)


def steady_segment(x, dur):
    """The stretch of x, dur seconds long, whose loudness changes least: good bed material."""
    n = int(dur * SR)
    if len(x) <= n:
        reps = int(math.ceil(n / len(x))) + 1
        x = np.concatenate([x] * reps)
        return x[:n]
    fr = int(0.25 * SR); m = len(x) // fr
    e = np.sqrt((x[:m * fr].reshape(m, fr) ** 2).mean(1)) + 1e-9
    w = n // fr; best, bi = 1e9, 0
    for s in range(0, m - w):
        seg = 20 * np.log10(e[s:s + w]); v = seg.std() - 0.02 * seg.mean()
        if v < best:
            best, bi = v, s
    off = bi * fr + int(rng.integers(0, fr))
    return x[off:off + n] if off + n <= len(x) else x[-n:]


def events(x, min_gap=0.25, pre=0.03, post=0.5, top=40):
    """Cut single sounds out of a recording: the loudest onsets, each with soft edges."""
    env = np.abs(signal.hilbert(filt(x, 'high', 80, 2)))
    env = signal.savgol_filter(env, 441, 2)
    peaks, props = signal.find_peaks(env, distance=int(min_gap * SR), prominence=np.percentile(env, 90) * 0.5)
    order = np.argsort(-props['prominences'])[:top]
    out = []
    for p in peaks[order]:
        a, b = max(0, p - int(pre * SR)), min(len(x), p + int(post * SR))
        ev = x[a:b].copy(); k = min(len(ev) // 3, int(0.01 * SR))
        kb = min(len(ev) // 2, k * 4)  # a short sound near the end of a recording gets a shorter fade
        ev[:k] *= np.linspace(0, 1, k); ev[-kb:] *= np.linspace(1, 0, kb)
        out.append(ev / (np.max(np.abs(ev)) + 1e-9))
    return out


def scatter(n, pool, per_sec, gain, spread=0.5, regular=None):
    out = np.zeros(n)
    # a regular rhythm keeps exact time, so it lines up across the loop point and in both stereo takes
    times = np.arange(0, n / SR, regular) if regular else np.sort(rng.random(rng.poisson(per_sec * n / SR)) * n / SR)
    for at in times:
        ev = pool[int(rng.integers(len(pool)))] * gain * rng.uniform(1 - spread, 1)
        i = int(max(0, at) * SR); j = min(n, i + len(ev))
        if i < n:
            out[i:j] += ev[:j - i]
    return out


def lvl(x, target_rms):
    return x * (target_rms / rms(x))


def bed(i, n, f=1.0, hp=None, lp=None, level=0.1):
    x = load(i)
    if f != 1.0:
        x = speed(x, f)
    x = steady_segment(x, n / SR)
    if hp: x = filt(x, 'high', hp)
    if lp: x = filt(x, 'low', lp)
    return lvl(x, level)


def muffle(x, lp=900):
    """As if heard through a wall of liquid or shell: dull, with a short dark reflection."""
    y = filt(x, 'low', lp)
    d = int(0.023 * SR); y2 = np.zeros_like(y); y2[d:] = y[:-d] * 0.35
    return y + filt(y2, 'low', lp * 0.6)


def swell(n, period=4.0, depth=0.45):
    t = np.arange(n) / SR
    return 1 - depth + depth * (0.5 + 0.5 * np.sin(2 * math.pi * t / period - math.pi / 2)) ** 1.5


# ---------- the loops ----------
def pod_a(n):
    big = [muffle(speed(e, 0.6), 1400) for e in events(load(95052), 0.4, 0.02, 0.9)]
    return (bed(412843, n, 0.62, hp=40, lp=2500, level=0.09)          # boiling water, slowed: a thick boil
            + bed(456806, n, 0.8, hp=40, lp=3000, level=0.07)         # hot bubbling mud
            + bed(101278, n, 1.0, hp=35, lp=1200, level=0.035)        # air pump hum under it
            + scatter(n, big, 0.7, 0.16))                             # big slow bubbles


def pod_b(n):
    beat = load(249716)
    beats = [muffle(speed(e, 0.85), 500) for e in events(beat, 0.5, 0.05, 0.9, top=12)]
    return (bed(415608, n, 0.85, hp=40, lp=2000, level=0.06)          # mud volcano field, slowed
            + bed(181616, n, 1.0, hp=35, lp=1500, level=0.03)         # fridge hum
            + scatter(n, [muffle(speed(e, 0.6), 1200) for e in events(load(95052), 0.4, 0.02, 0.9)], 0.35, 0.09)
            + scatter(n, beats, 0, 0.45, 0.15, regular=60 / 45))      # a slow heartbeat: 45 a minute, 9 beats a loop


def pod_c(n):
    groans = [speed(e, 0.8) for e in events(load(204362), 0.6, 0.05, 1.2, top=6)]
    wet = [filt(e, 'low', 2500) for e in events(load(211605), 0.15, 0.01, 0.35)]
    return (bed(523824, n, 0.8, hp=40, lp=2500, level=0.07)           # digestion
            + bed(90644, n, 0.85, hp=40, lp=2000, level=0.05)         # belly gurgles
            + bed(680447, n, 0.75, hp=60, lp=3500, level=0.035)       # slime squishing
            + bed(144046, n, 1.0, hp=35, lp=600, level=0.02)          # a low room hum
            + scatter(n, groans, 0.25, 0.12) + scatter(n, wet, 0.5, 0.05))


def pod_a_idle(n):  # waiting: the vat settles; slow mud bubbles and a faint pump, no boil
    return (bed(456806, n, 0.7, hp=40, lp=2200, level=0.06)
            + bed(101278, n, 1.0, hp=35, lp=1000, level=0.02))


def knocks():
    pool = events(load(367704), 0.3, 0.005, 0.35) + events(load(825183), 0.05, 0.002, 0.3, top=4)
    return [muffle(speed(e, 0.7), 1600) for e in pool]


def inc_a(n):
    return (bed(672903, n, 1.0, hp=40, lp=4000, level=0.06)           # fan heater
            + bed(133827, n, 1.0, hp=35, lp=1500, level=0.04)         # fridge hum, tonal
            + scatter(n, knocks(), 0.35, 0.38))


def inc_b(n):
    squirm = bed(528196, n, 0.9, hp=300, lp=6000, level=0.03)
    return (bed(90960, n, 1.0, hp=40, lp=3000, level=0.05)            # heater mechanism
            + bed(181616, n, 1.0, hp=35, lp=1500, level=0.025)
            + squirm + bed(211605, n, 0.85, hp=150, lp=3000, level=0.018)
            + scatter(n, knocks(), 0.15, 0.25))


def inc_c(n):
    crack = [filt(e, 'high', 600) for e in events(load(401142), 0.08, 0.002, 0.12, top=60)]
    heater = (bed(672903, n, 0.95, hp=40, lp=3500, level=0.06) + bed(133827, n, 1.0, hp=35, lp=1200, level=0.035)) * swell(n)
    return heater + scatter(n, crack, 3.0, 0.05, 0.8) + scatter(n, knocks(), 0.2, 0.4)


def inc_c_idle(n):  # waiting: the fridge hum and a low, steady heater, no swelling, a rare crackle
    crack = [filt(e, 'high', 600) for e in events(load(401142), 0.08, 0.002, 0.12, top=60)]
    return (bed(133827, n, 1.0, hp=35, lp=1200, level=0.035) + bed(672903, n, 0.95, hp=40, lp=2000, level=0.025)
            + scatter(n, crack, 0.6, 0.035, 0.8))


def seamless(fn):
    n = int((LOOP + XF) * SR)
    left, right = fn(n), fn(n)
    mid = 0.5 * (left + right)
    st = np.stack([mid * 0.7 + left * 0.3, mid * 0.7 + right * 0.3], 1)
    st = filt(st.T, 'high', 30, 2).T
    k = int(XF * SR); body = st[:-k].copy()
    w = np.sin(np.linspace(0, math.pi / 2, k))[:, None]
    body[:k] = body[:k] * w + st[-k:] * np.cos(np.linspace(0, math.pi / 2, k))[:, None]
    return body


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'out'
    used = {}
    for name, fn in (('pod-a', pod_a), ('pod-b', pod_b), ('pod-c', pod_c),
                     ('incubator-a', inc_a), ('incubator-b', inc_b), ('incubator-c', inc_c),
                     ('pod-a-idle', pod_a_idle), ('incubator-c-idle', inc_c_idle)):
        USED.clear()
        x = seamless(fn); x = x / np.max(np.abs(x)) * 0.5
        sf.write(f'{out}/{name}.wav', x.astype(np.float32), SR)
        used[name] = sorted(USED)
        print(name, used[name])
    json.dump(used, open(f'{out}/used.json', 'w'), indent=1)
