"""All sounds and the music of Moss Hollow, made of sine waves and noise. python3 sounds.py <folder>"""
import sys, wave, numpy as np
OUT, R = sys.argv[1], 22050; rng = np.random.default_rng(1)
def t(s): return np.arange(int(R * s)) / R
def env(s, a, d): x = t(s); return np.minimum(x / max(a, 1e-4), 1) * np.exp(-np.maximum(x - a, 0) / d)
def sweep(f0, f1, s, k=1.0): f = f0 + (f1 - f0) * (t(s) / s) ** k; return np.sin(2 * np.pi * np.cumsum(f) / R)
def low(x, f):                                    # takes the high parts away, forwards and backwards in the spectrum
    X = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(X / (1 + (q / f) ** 4), len(x))
def high(x, f): return x - low(x, f)
def noise(s): return rng.uniform(-1, 1, int(R * s))
def add(a, b, at, k=1.0):
    i = int(at * R); n = min(len(b), len(a) - i)
    if n > 0: a[i:i + n] += b[:n] * k
def save(name, x, loud=.8, ends=True):
    x = x / (np.abs(x).max() + 1e-9) * loud
    if ends: n = min(300, len(x) // 4); x[-n:] *= np.linspace(1, 0, n); x[:40] *= np.linspace(0, 1, 40)
    w = wave.open(OUT + '/' + name + '.wav', 'wb'); w.setparams((1, 2, R, 0, 'NONE', '')); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
def note(n): return 440 * 2 ** ((n - 69) / 12)
def pluck(f, s=1.2, d=.35): x = t(s); return env(s, .004, d) * (np.sin(2 * np.pi * f * x) + .35 * np.sin(2 * np.pi * f * 2.997 * x) * np.exp(-x / .08) + .18 * np.sin(2 * np.pi * f * 5.4 * x) * np.exp(-x / .03))   # a thumb piano
def pad(f, s): x = t(s); e = np.sin(np.pi * np.clip(x / s, 0, 1)) ** .8; return e * sum(np.sin(2 * np.pi * f * (1 + d) * x + p) for d, p in ((0, 0), (.003, 1), (-.0035, 2))) / 3 + e * .25 * np.sin(2 * np.pi * f * 2 * x)
save('hop', sweep(260, 620, .16, .6) * env(.16, .005, .07) + .25 * low(noise(.16), 1800) * env(.16, .002, .03), .5)
save('whoosh', low(high(noise(.32), 500), 3800) * env(.32, .05, .09), .6)
for i in (1, 2): save('step%d' % i, low(noise(.09), 900 + 300 * i) * env(.09, .002, .02) + .4 * sweep(150, 90, .09) * env(.09, .002, .02), .35)
x = np.zeros(int(R * .7)); add(x, pluck(note(84), .6, .12), 0); add(x, pluck(note(91), .6, .18), .07); save('seed', x, .5)
save('ouch', (sweep(520, 190, .3, .7) + .4 * np.sign(sweep(518, 188, .3, .7))) * env(.3, .005, .12), .5)
save('squash', low(noise(.2), 1400) * env(.2, .002, .05) + sweep(300, 90, .2, .5) * env(.2, .002, .08), .7)
save('boing', sweep(170, 520, .42, .5) * (1 + .5 * np.sin(2 * np.pi * 26 * t(.42))) * env(.42, .004, .16), .7)
x = np.zeros(int(R * 1.8)); [add(x, pluck(note(n), 1.4, .4), i * .09) for i, n in enumerate((67, 71, 74, 79))]; save('lantern', x, .6)
x = np.zeros(int(R * 2.6)); [add(x, pluck(note(n), 1.6, .5), i * .11) for i, n in enumerate((62, 66, 69, 74, 78, 81))]; add(x, pad(note(62), 2.4), 0, .5); save('wind_leaf', x, .7)
save('spit', sweep(420, 160, .16, .5) * env(.16, .004, .05) + .5 * low(noise(.16), 2600) * env(.16, .002, .03), .5)
save('thud', sweep(110, 38, .5, .5) * env(.5, .003, .16) + .5 * low(noise(.5), 500) * env(.5, .003, .1), .95)
x = t(.9); g = np.sign(np.sin(2 * np.pi * np.cumsum(92 + 26 * np.sin(2 * np.pi * 1.1 * x)) / R)) * (.55 + .45 * np.sign(np.sin(2 * np.pi * 27 * x))); save('croak', low(g, 900) * np.sin(np.pi * x / .9) ** .5, .8)
save('gate', low(noise(1.1), 420) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 13 * t(1.1)))) * env(1.1, .05, .5) + sweep(70, 50, 1.1) * env(1.1, .02, .4), .7)
x = np.zeros(int(R * 5)); [add(x, pluck(note(n), 2.4, .7), i * .16) for i, n in enumerate((62, 66, 69, 74, 78, 81, 86, 90))]; [add(x, pad(note(n), 4.6), .3, .5) for n in (50, 57, 62, 66, 69)]; save('bloom', x, .8)
def song(name, chords, tune, beat, loud, seed, drums=False):         # what rings on at the end comes back at the beginning, so it repeats without a gap
    r = np.random.default_rng(seed); bar = 4 * beat; long = bar * len(chords); x = np.zeros(int(R * long)); n = len(x); tail = np.zeros(n + R * 5)
    for i, c in enumerate(chords):
        for q in c: add(tail, pad(note(q), bar * 1.35), i * bar, .32)
        add(tail, pad(note(c[0] - 12), bar * 1.2), i * bar, .5)
        for k in range(8):
            if r.uniform() < tune: add(tail, pluck(note(r.choice(c) + r.choice((12, 12, 24))), 1.8, .45), i * bar + k * beat / 2 + r.uniform(0, .012), r.uniform(.22, .5))
            if drums: add(tail, sweep(120, 46, .2, .5) * env(.2, .002, .07), i * bar + k * beat / 2, [.8, .22, .4, .22][k % 4]); add(tail, high(noise(.05), 3000) * env(.05, .001, .012), i * bar + (k + .5) * beat / 2, .12)
    x = tail[:n].copy(); m = len(tail) - n; x[:m] += tail[n:]
    wet = np.zeros(n)                              # a soft echo of a wood
    for d, k in ((.13, .3), (.29, .24), (.47, .17), (.71, .11)): wet += np.roll(x, int(d * R)) * k
    save(name, low(x + wet, 5200), loud, False)
D = [(50, 57, 62, 66, 69), (47, 54, 59, 62, 66), (43, 50, 55, 59, 66), (45, 52, 57, 61, 64)]
song('hollow', D + [(50, 57, 62, 64, 69), (54, 57, 61, 66, 69), (43, 50, 55, 59, 62), (45, 52, 57, 59, 64)], .5, .72, .55, 4)
song('bramble', [(38, 50, 53, 57, 62), (38, 50, 53, 58, 62), (36, 48, 52, 55, 60), (45, 49, 52, 57, 61)], .75, .42, .6, 9, True)
