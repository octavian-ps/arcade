"""All sounds and the music of Lantern Vale, made of strings, breath and noise. python3 sounds.py FOLDER"""
import sys, wave, numpy as np
OUT, R = sys.argv[1], 22050
rng = np.random.default_rng(3)
TAU = 2 * np.pi


def t(s): return np.arange(int(R * s)) / R
def env(s, a, d): x = t(s); return np.minimum(x / max(a, 1e-4), 1) * np.exp(-np.maximum(x - a, 0) / d)
def sweep(f0, f1, s, k=1.0): return np.sin(TAU * np.cumsum(f0 + (f1 - f0) * (t(s) / s) ** k) / R)
def noise(s): return rng.uniform(-1, 1, int(R * s))
def note(n): return 440 * 2 ** ((n - 69) / 12)


def low(x, f):
    X = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R)
    return np.fft.irfft(X / (1 + (q / f) ** 4), len(x))
def high(x, f): return x - low(x, f)


def add(a, b, at, k=1.0):
    i = int(at * R); n = min(len(b), len(a) - i)
    if n > 0: a[i:i + n] += b[:n] * k


def save(name, x, loud=.8, ends=True):
    x = x / (np.abs(x).max() + 1e-9) * loud
    if ends: n = min(300, len(x) // 4); x[-n:] *= np.linspace(1, 0, n); x[:40] *= np.linspace(0, 1, 40)
    w = wave.open(OUT + "/" + name + ".wav", "wb"); w.setparams((1, 2, R, 0, "NONE", "")); w.writeframes((x * 32767).astype("<i2").tobytes()); w.close()


def string(n, s=2.2, soft=.5):
    """A plucked gut string: a burst of noise that runs around in a loop and gets duller."""
    f = note(n); long = int(R / f); b = low(rng.uniform(-1, 1, long * 4), 1200 + 3500 * (1 - soft))[:long]
    out = np.empty(int(R * s)); keep = .5 ** (1 / (f * (1.1 - n * .006)))
    for i in range(0, len(out), long):
        m = min(long, len(out) - i); out[i:i + m] = b[:m]; b = keep * (.5 * b + .5 * np.roll(b, 1))
    return out / (np.abs(out).max() + 1e-9)


def flute(n, s):
    x = t(s); f = note(n) * (1 + .004 * np.sin(TAU * 5.1 * x) * np.clip(x * 2 - .4, 0, 1)); p = TAU * np.cumsum(f) / R
    e = np.clip(x / .09, 0, 1) * np.clip((s - x) / .16, 0, 1)
    return e * (np.sin(p) + .28 * np.sin(2 * p) + .08 * np.sin(3 * p) + .05 * low(rng.uniform(-1, 1, len(x)), 3000))


def choir(n, s):
    x = t(s); f = note(n); e = np.sin(np.pi * np.clip(x / s, 0, 1)) ** .7
    return e * sum(np.sin(TAU * f * (1 + d) * x * m + p) * a for m, a in ((1, 1), (2, .35), (3, .12)) for d, p in ((0, 0), (.0035, 1), (-.004, 2))) / 4


def bell(n, s=2.4, d=.8): x = t(s); f = note(n); return env(s, .003, d) * (np.sin(TAU * f * x) + .5 * np.sin(TAU * f * 2.76 * x) * np.exp(-x / .3) + .25 * np.sin(TAU * f * 5.4 * x) * np.exp(-x / .12))
def drum(f=70, s=.7): return sweep(f * 1.7, f, s, .3) * env(s, .003, .18) + .25 * low(noise(s), 600) * env(s, .002, .05)


def echoing(x, much=.35, wrap=True):
    wet = np.zeros(len(x))
    for i in range(14):
        d = int((.05 + .11 * i + .013 * (i * 7 % 5)) * R); k = much * .82 ** i
        y = np.roll(x, d)
        if not wrap: y[:d] = 0
        wet += y * k * (1 if i % 2 else -1)
    return x + low(wet, 3200)


def song(name, beat, chords, tune, loud, strings=True, drums=None, voice=.30, high_=5200):
    bar = beat * 4; n = int(R * bar * len(chords)); x = np.zeros(n + R * 6); r = np.random.default_rng(len(name))
    for i, c in enumerate(chords):
        for q in c[1:]: add(x, choir(q, bar * 1.3), i * bar, voice)
        add(x, choir(c[0], bar * 1.2), i * bar, voice * 1.5)
        if strings:
            for k, j in enumerate((0, 2, 3, 1, 4, 3, 2, 3)): add(x, string(c[j % len(c)] + 12, 2.4, .55), i * bar + k * beat / 2 + r.uniform(0, .012), .30 + .12 * (k % 4 == 0))
        if drums:
            for k, v in enumerate(drums):
                if v: add(x, drum(58 if v > .7 else 82), i * bar + k * bar / len(drums), v)
    for at, p, s in tune: add(x, flute(p, s * beat), at * beat, .33)
    y = x[:n].copy(); y[:len(x) - n] += x[n:]
    save(name, low(echoing(y), high_), loud, False)


Dm, C, B, F, G, Am, Gm, A = (38, 50, 53, 57, 62), (36, 48, 55, 60, 64), (34, 46, 53, 58, 62), (41, 53, 57, 60, 65), (43, 55, 59, 62, 67), (45, 52, 57, 60, 64), (43, 50, 55, 58, 62), (45, 52, 57, 61, 64)
song("vale", .62, [Dm, C, B, F, Gm, Dm, B, C, F, C, Dm, B, Gm, F, C, Dm],
     [(16, 69, 1.5), (17.5, 72, .5), (18, 74, 2), (20, 77, 1), (21, 76, 1), (22, 74, 1), (23, 72, 1), (24, 69, 3), (28, 67, 1.5), (29.5, 69, .5), (30, 70, 1), (31, 72, 1), (32, 72, 1.5), (33.5, 77, .5), (34, 81, 2), (36, 79, 1), (37, 77, 1), (38, 76, 1), (39, 72, 1), (40, 74, 3), (44, 70, 1), (45, 74, 1), (46, 77, 2), (48, 74, 1.5), (49.5, 72, .5), (50, 70, 2), (52, 69, 1), (53, 72, 1), (54, 77, 2), (56, 76, 1.5), (57.5, 74, .5), (58, 72, 2), (60, 74, 3.5)], .55)
song("abbey", .85, [Dm, Dm, B, Am, Gm, Dm, B, A], [(4, 74, 2), (6, 72, 1), (7, 70, 1), (12, 69, 3), (20, 77, 2), (22, 76, 1), (23, 74, 1), (28, 73, 3)], .5, False, None, .45, 2600)
song("snuffer", .40, [Dm, Dm, B, Gm, Dm, C, B, A], [(8, 74, 1), (9, 77, 1), (10, 76, 2), (12, 70, 1), (13, 74, 1), (14, 72, 2), (24, 77, 1), (25, 81, 1), (26, 79, 2), (28, 76, 1), (29, 79, 1), (30, 73, 2)], .62, True, (1, 0, .35, .35, .8, 0, .35, 0), .36)

for i in range(1, 4): save("step%d" % i, low(noise(.11), 1100 + 350 * i) * env(.11, .004, .022) + .4 * high(noise(.11), 2500) * env(.11, .015, .02) + .5 * sweep(140, 80, .11) * env(.11, .002, .02), .30)
save("swing", low(high(noise(.30), 700), 4200) * env(.30, .07, .06) * (1 + .4 * np.sin(TAU * 9 * t(.3))), .5)
save("cut", low(noise(.22), 2600) * env(.22, .001, .035) + .7 * sweep(210, 70, .22, .5) * env(.22, .002, .05) + .12 * bell(98, .22, .05), .75)
save("heavy", low(noise(.55), 1400) * env(.55, .002, .08) + sweep(150, 42, .55, .4) * env(.55, .002, .16), .9)
save("ouch", (sweep(430, 220, .24, .6) + .5 * sweep(860, 440, .24, .6)) * env(.24, .012, .08) + .3 * low(noise(.24), 1500) * env(.24, .003, .04), .45)
x = np.zeros(int(R * 2.6)); [add(x, bell(n, 2.2, .7), i * .08, .8) for i, n in enumerate((74, 81, 86, 89))]; add(x, low(noise(.6), 900) * env(.6, .12, .16), 0, 1.6); save("lamp", x, .55)
save("hiss", high(noise(.5), 1800) * env(.5, .05, .12) * (.6 + .4 * np.sin(TAU * 31 * t(.5))) + .3 * sweep(520, 260, .5) * env(.5, .02, .1), .45)
save("melt", low(noise(.9), 900) * env(.9, .05, .25) + sweep(380, 60, .9, .6) * env(.9, .01, .25) * (1 + .5 * np.sin(TAU * 17 * t(.9))), .55)
save("spit", sweep(900, 300, .3, .5) * env(.3, .004, .08) + .5 * high(noise(.3), 2500) * env(.3, .004, .05), .4)
save("flutter", low(noise(.7), 1600) * np.clip(np.sin(TAU * 14 * t(.7)), 0, 1) * env(.7, .1, .3), .35)
save("slam", drum(38, 1.4) + .9 * low(noise(1.4), 420) * env(1.4, .002, .3) + .1 * bell(52, 1.4, .5), .95)
x = t(1.9); g = low(np.sign(np.sin(TAU * np.cumsum(62 + 14 * np.sin(TAU * .7 * x) - 10 * x) / R)) + .8 * noise(1.9)[:len(x)], 520) * np.sin(np.pi * x / 1.9) ** .6; save("roar", g + .35 * low(np.sin(TAU * 41 * x) * g, 900), .9)
x = np.zeros(int(R * 5.5)); [add(x, bell(n, 3.4, 1.2), i * .16, .7) for i, n in enumerate((62, 69, 74, 77, 81, 86, 89, 93))]; [add(x, choir(n, 5.2), .3, .7) for n in (38, 50, 57, 62, 65, 69)]; save("flame", echoing(x, .3, False), .8)
x = np.zeros(int(R * 1.6)); add(x, drum(60, .5), 0, .5); add(x, low(noise(1.2), 500) * env(1.2, .2, .35) * (.6 + .4 * np.sin(TAU * 9 * t(1.2))), .1); add(x, bell(81, 1.2, .3), .55, .25); save("open", x, .55)
s = 12.0; x = low(noise(s), 260) * (.5 + .3 * np.sin(TAU * t(s) / s * 2)) * 1.6 + .02 * high(noise(s), 3000)
for i in range(26):
    at = rng.uniform(0, s - .7); f = rng.uniform(3900, 4700); c = np.sin(TAU * f * t(.42)) * np.clip(np.sin(TAU * 28 * t(.42)), 0, 1) * np.sin(np.pi * t(.42) / .42); add(x, c, at, rng.uniform(.03, .10))
k = int(R * .8); x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k); save("evening", x[:-k], .4, False)
s = 9.0; x = low(noise(s), 300) * (.6 + .4 * np.sin(TAU * t(s) / s)) + .12 * choir(33, s) + .10 * choir(40, s); x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k); save("hollow_wind", x[:-k], .4, False)
s = 6.0; x = low(noise(s), 700) * np.clip(.35 + .5 * np.sin(TAU * t(s) / s * 3) + .3 * np.sin(TAU * t(s) / s * 5), .05, 1); x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k); save("shore", x[:-k], .4, False)
