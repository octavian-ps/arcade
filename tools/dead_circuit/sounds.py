"""Every sound of Dead Circuit, calculated.   python3 sounds.py output_folder"""
import numpy as np, sys, os, wave
R = 22050
rng = np.random.default_rng(4)
t_ = lambda s: np.arange(int(s * R)) / R
noise = lambda n: rng.uniform(-1, 1, n)


def band(x, lo, hi, soft=0.3):
    """Keeps only the tones between lo and hi Hertz."""
    f = np.fft.rfftfreq(len(x), 1 / R) + 1e-6
    g = 1 / (1 + (lo / f) ** (2 / soft)) / (1 + (f / hi) ** (2 / soft))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def room(x, secs=1.6, wet=0.35, dark=2500):
    n = int(secs * R)
    ir = band(noise(n) * np.exp(-np.arange(n) / n * 6.5), 90, dark)
    ir /= np.sqrt((ir ** 2).sum())
    out = np.zeros(len(x) + n)
    out[:len(x)] += x
    size = len(out)
    return out + wet * np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)


def loop(x, over=0.5):
    """Fades the end into the beginning, so that it repeats without a click."""
    k = int(over * R)
    a = np.linspace(0, 1, k)
    out = x[:-k].copy()
    out[:k] = x[:k] * np.sqrt(a) + x[-k:] * np.sqrt(1 - a)
    return out


def add(x, y, at):
    i = int(at * R)
    n = min(len(y), len(x) - i)
    x[i:i + n] += y[:n]


def swing(freq):
    return np.sin(2 * np.pi * np.cumsum(freq) / R)


def saw(freq, start=0.0):
    return 2 * ((np.cumsum(freq) / R + start) % 1) - 1


def fall(n, half):
    return 0.5 ** (np.arange(n) / R / half)


def step(kind, k):
    n = int(0.4 * R)
    x = band(noise(n), 60, 500 + 60 * k) * fall(n, 0.022) * 3 + swing(np.linspace(95 - 6 * k, 48, n)) * fall(n, 0.035) * 0.7
    add(x, band(noise(n), 900, 4200) * fall(n, 0.012) * 0.5, 0.028 + 0.01 * k)
    if kind == "wet":
        add(x, band(noise(n), 500, 3500) * fall(n, 0.05) * np.abs(swing(np.full(n, 23.0 + 5 * k))) * 1.4, 0.02)
    if kind == "him":
        x = band(noise(n), 30, 240) * fall(n, 0.05) * 5 + swing(np.linspace(70, 32, n)) * fall(n, 0.07)
        add(x, band(noise(n), 1500, 5500) * fall(n, 0.06) * 0.35 * (rng.random(n) > 0.6), 0.09)
    return room(x, 0.9, 0.25)


def voice(secs, base, bend, growl, breath=0.5):
    """Torn, sliding voices on top of each other, driven into distortion."""
    n = int(secs * R)
    t = np.linspace(0, 1, n)
    wob = 1 + 0.05 * np.sin(2 * np.pi * 7.3 * t * secs) + 0.06 * band(noise(n), 2, 40) * 6
    f = base * bend(t) * wob
    x = sum(a * saw(f * r, r) for r, a in ((1, 1), (1.06, 0.8), (1.49, 0.6), (2.03, 0.5), (0.5, 0.9)))
    x *= 1 + growl * np.sign(swing(np.full(n, 31.0) * (1 + 0.3 * t)))
    mouth = band(x, 500, 1500) * 1.4 + band(x, 1900, 3600) + band(x, 100, 500) * 0.5
    return np.tanh((mouth + breath * band(noise(n), 1500, 6000) * 3) * 1.6)


def whisper(secs, seed):
    r = np.random.default_rng(seed)
    x = np.zeros(int(secs * R))
    at = 0.1
    while at < secs - 0.4:
        d = r.uniform(0.07, 0.24)
        n = int(d * R)
        lo = r.choice([600, 1000, 1700, 2600])
        s = band(r.uniform(-1, 1, n + 400), lo, lo * r.uniform(1.6, 2.6))[:n] * np.sin(np.linspace(0, np.pi, n)) ** 0.7
        add(x, s * r.uniform(0.5, 1), at)
        at += d * r.uniform(0.5, 0.95) + (r.random() < 0.18) * 0.25
    return room(x, 1.8, 0.5, 5000)


def make():
    out = {}
    n = 12 * R
    t = np.arange(n) / R
    k = lambda f: np.round(f * 12) / 12                    # fits a whole number of times
    out["drone"] = sum(a * np.sin(2 * np.pi * k(f) * t + p) for f, a, p in ((33, .3, 0), (50, .25, 1), (51.1, .16, 2), (66, .08, 3), (74, .06, 4), (100, .06, 5), (149, .03, 1), (211, .018, 3), (297, .012, 2))) * (0.72 + 0.28 * np.sin(2 * np.pi * t / 6)) \
        + 0.35 * band(np.tile(noise(n // 2), 2), 40, 170) * (0.6 + 0.4 * np.sin(2 * np.pi * t / 4 + 1))
    n = 2 * R
    t = np.arange(n) / R
    out["hum"] = 0.5 * np.clip(np.sin(2 * np.pi * 100 * t) * 3, -1, 1) * 0.6 + 0.2 * np.sin(2 * np.pi * 600 * t) + 0.1 * np.sin(2 * np.pi * 1200 * t) + 0.10 * band(noise(n), 2000, 7000)
    x = np.zeros(4 * R)
    for at in np.sort(rng.uniform(0, 3.6, 9)):
        for j in range(rng.integers(2, 14)):
            m = int(rng.uniform(0.004, 0.03) * R)
            add(x, band(noise(m + 60), 1200, 9000)[:m] * fall(m, 0.004) * rng.uniform(0.6, 2.2), at + rng.uniform(0, 0.16))
    out["sparks"] = x + 0.05 * np.sin(2 * np.pi * 100 * np.arange(len(x)) / R)
    for i in range(3):
        out["step%d" % (i + 1)] = step("dry", i)
        out["wet%d" % (i + 1)] = step("wet", i)
    for i in range(2):
        out["him%d" % (i + 1)] = step("him", i)
    n = int(3.6 * R)
    s = np.linspace(0, 1, n)
    env = np.where(s < .4, np.sin(np.clip(s / .4, 0, 1) * np.pi) * .55, np.where((s > .47) & (s < .97), np.sin(np.clip((s - .47) / .5, 0, 1) * np.pi), 0))
    rattle = np.maximum(0, np.sin(2 * np.pi * 27 * s * 3.6 + 3 * np.sin(2 * np.pi * 2.9 * s * 3.6)))
    out["breath"] = env * (band(noise(n), 260, 1300) * (0.7 + 3.2 * rattle) + 0.18 * np.sin(2 * np.pi * 74 * s * 3.6) * rattle * 3)
    out["scream"] = room(np.concatenate([voice(1.7, 300, lambda t: 0.7 + 1.9 * np.sin(np.minimum(t * 1.7, 1) * np.pi / 2) - 0.7 * t, 0.35, 0.9) * np.minimum(1, np.linspace(0, 30, int(1.7 * R))) * np.linspace(1, 0.5, int(1.7 * R))]), 1.2, 0.3, 6000)
    out["screech"] = room(voice(1.3, 190, lambda t: 1.0 + 1.2 * np.sin(t * np.pi) + 0.4 * t, 0.6) * np.sin(np.linspace(0.05, np.pi, int(1.3 * R))) ** 0.5, 2.4, 0.6, 4000)
    out["growl"] = room(voice(1.6, 62, lambda t: 1.0 - 0.3 * t, 0.7, 0.3) * np.sin(np.linspace(0, np.pi, int(1.6 * R))), 2.0, 0.5, 1800)
    n = int(1.2 * R)
    out["sizzle"] = (band(noise(n), 2500, 9000) * (0.4 + (rng.random(n) > 0.93) * 1.6) + 0.15 * band(noise(n), 200, 700))
    out["whisper1"], out["whisper2"] = whisper(2.6, 3), whisper(3.2, 11)
    n = int(1.6 * R)
    x = band(noise(n), 40, 900) * fall(n, 0.06) * 6
    for f, a, h in ((87, 1, .5), (143, .7, .4), (231, .6, .35), (377, .45, .3), (613, .3, .2), (988, .2, .12)):
        x += a * np.sin(2 * np.pi * f * np.arange(n) / R + a) * fall(n, h * 0.6)
    out["bang"] = room(np.tanh(x * 1.2), 3.0, 0.7, 1800)
    n = int(2.6 * R)
    x = band(noise(n), 300, 1500) * (0.3 + 0.7 * np.abs(band(noise(n), 1, 9) * 8)) + saw(np.linspace(170, 240, n) * (1 + 0.1 * band(noise(n), 2, 12) * 6)) * 0.12
    out["creak"] = room(band(x, 200, 3000) * np.sin(np.linspace(0, np.pi, n)), 2.6, 0.8, 2000)
    n = 4 * R
    s = np.arange(n) / R
    f = 380 + 230 * np.abs(((s / 2) % 1) * 2 - 1)
    ph = np.cumsum(f)
    f *= np.round(ph[-1] / R) / (ph[-1] / R)
    out["siren"] = np.tanh(band(np.sign(swing(f)) + 0.6 * saw(f * 1.005), 250, 2600) * 1.1) * 0.8
    n = int(3.2 * R)
    s = np.linspace(0, 1, n)
    out["powerup"] = room(np.tanh((saw(20 + 80 * s ** 0.5) * 0.7 + swing(40 + 160 * s ** 0.5) + 0.4 * swing(600 * s ** 2 + 60)) * np.minimum(1, s * 8) * np.minimum(1, (1 - s) * 5) * 1.4), 2, 0.4)
    n = int(1.4 * R)
    s = np.arange(n) / R
    out["blackout"] = room(np.tanh((saw(100 * np.exp(-s * 2.2)) + swing(200 * np.exp(-s * 2.5))) * np.exp(-s * 2.4) * 1.4 + band(noise(n), 100, 3000) * fall(n, 0.02) * 4), 2.2, 0.5)
    n = int(0.7 * R)
    x = np.zeros(n)
    add(x, band(noise(n), 700, 4000) * fall(n, 0.010) * 3, 0)
    add(x, (np.sin(2 * np.pi * 1870 * np.arange(n) / R) + 0.6 * np.sin(2 * np.pi * 2790 * np.arange(n) / R)) * fall(n, 0.06) * 0.5, 0.05)
    add(x, band(noise(n), 200, 2500) * fall(n, 0.02) * 3, 0.17)
    out["fuse"] = room(x, 1.2, 0.3, 4000)
    x = np.zeros(int(1.0 * R))
    add(x, band(noise(R), 300, 2200) * np.sin(np.linspace(0, np.pi, R)) * 0.5, 0)
    add(x, band(noise(R // 2), 40, 1500) * fall(R // 2, 0.05) * 7, 0.42)
    out["lever"] = room(np.tanh(x), 2.4, 0.6, 2500)
    n = int(0.12 * R)
    out["switch"] = band(noise(n), 900, 6000) * fall(n, 0.006) * 2.5
    n = int(0.6 * R)
    out["paper"] = band(noise(n), 1800, 8000) * np.abs(band(noise(n), 4, 30) * 9) * np.sin(np.linspace(0, np.pi, n))
    n = 4 * R
    s = np.arange(n) / R
    out["lift"] = loop(0.5 * band(saw(np.full(n, 48.0)) + 0.5 * saw(np.full(n, 96.5)), 30, 500) + 0.5 * band(noise(n), 80, 600) * (1 + 0.5 * np.sin(2 * np.pi * 3 * s)))
    n = int(2.4 * R)
    s = np.linspace(0, 1, n)
    x = band(noise(n), 200, 1800) * 0.7 * np.sin(s * np.pi) ** 0.4 + 0.25 * saw(120 + 30 * np.sin(s * 9)) * np.sin(s * np.pi)
    add(x, band(noise(n), 40, 700) * fall(n, 0.05) * 5, 2.1)
    out["door"] = room(x, 1.6, 0.4)
    n = int(1.4 * R)
    out["ding"] = room(sum(np.sin(2 * np.pi * f * np.arange(n) / R) * a for f, a in ((880, 1), (1762, .4), (2650, .2))) * fall(n, 0.28), 2.0, 0.4, 5000)
    x = np.zeros(R)
    for at, f in ((0, 56), (0.24, 47)):
        m = int(0.3 * R)
        add(x, swing(np.linspace(f * 1.3, f * 0.8, m)) * fall(m, 0.06) * np.minimum(1, np.linspace(0, 20, m)), at)
    out["heart"] = x
    n = 8 * R
    s = np.arange(n) / R
    x = sum(a * band(saw(f * (1 + 0.006 * np.sin(2 * np.pi * v * s))), 200, 5000) for f, a, v in ((415, .5, 5.1), (440, .5, 4.7), (466, .4, 5.6), (622, .3, 5.0), (659, .3, 4.4)))
    out["dread"] = loop(x * (0.7 + 0.3 * np.sin(2 * np.pi * s * 0.25)) + 0.25 * band(noise(n), 2000, 6000), 1.0)
    x = np.zeros(8 * R)                                  # the Weeper: sobs, a long breath, sobs again
    for at, m, f in ((0.2, .42, 520), (0.72, .36, 480), (1.2, .7, 560), (2.9, .5, 500), (3.5, .34, 470), (3.95, .9, 590), (5.9, .3, 450), (6.3, .8, 530)):
        m = int(m * R)
        s = np.linspace(0, 1, m)
        tone = f * (1.12 - 0.3 * s + 0.05 * np.sin(2 * np.pi * 6.5 * s * m / R) * s)
        x_ = band(saw(tone) + 0.4 * noise(m), 450, 1300) * 1.5 + band(saw(tone), 2300, 3300) * 0.5 + band(noise(m), 900, 5000) * 0.25
        add(x, x_ * np.sin(np.pi * s ** 0.6) * (0.75 + 0.25 * np.sin(2 * np.pi * 9 * s * m / R)), at)
    for at in (2.1, 5.1, 7.3):
        m = int(0.6 * R)
        add(x, band(noise(m), 900, 4500) * np.sin(np.linspace(0, np.pi, m)) ** 2 * 0.5, at)
    x = room(x, 1.8, 0.6, 3500)
    x[:len(x) - 8 * R] += x[8 * R:]
    out["weep"] = x[:8 * R]
    out["shriek"] = room(voice(1.6, 520, lambda t: 0.8 + 1.0 * np.sin(np.minimum(t * 2.2, 1) * np.pi / 2) - 0.35 * t, 0.2, 0.8) * np.minimum(1, np.linspace(0, 40, int(1.6 * R))) * np.linspace(1, 0.3, int(1.6 * R)), 2.2, 0.5, 7000)
    x = np.zeros(6 * R)
    for at in (0.3, 1.45, 2.2, 3.7, 4.35, 5.2):
        m = int(0.25 * R)
        f = rng.uniform(900, 1700)
        add(x, swing(f * (1 + 0.5 * np.linspace(0, 1, m) ** 0.4)) * fall(m, 0.02) * np.minimum(1, np.linspace(0, 30, m)) * rng.uniform(0.4, 1), at)
    x = room(x, 0.8, 0.8, 5000)
    x[:len(x) - 6 * R] += x[6 * R:]
    out["drip"] = x[:6 * R]
    return out


if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    loud = {"hum": 0.35, "drone": 0.7, "drip": 0.6, "breath": 0.8, "switch": 0.5, "paper": 0.4, "weep": 0.6, "dread": 0.6}
    for name, x in make().items():
        x = x / np.abs(x).max() * loud.get(name, 0.92)
        assert np.isfinite(x).all(), name
        with wave.open(os.path.join(sys.argv[1], name + ".wav"), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(R)
            w.writeframes((x * 32767).astype("<i2").tobytes())
