"""All pictures of the template Moss Hollow. python3 art.py <folder for the pictures>"""
import sys, numpy as np
from math import sin, cos, pi
from PIL import Image, ImageFilter
from paint import *
from hero import frames_file, pip, frames as hero_frames, S as HERO
OUT = sys.argv[1]
INK = hexa('0b1a1c')
def save(im, name): im.save(OUT + '/' + name, optimize=True)
def solo(p, name, bump=False):
    save(p.picture(), name + '.png')
    if bump: save(p.normals(), name + '_n.png')

# ---- far away ----
def sky():
    w, h = 1024, 768; y = np.linspace(0, 1, h)[:, None]; x = np.linspace(-1, 1, w)[None]
    c = mix(hexa('0a1d2b')[None, None], hexa('1d5560')[None, None], smooth(0, .62, y)[..., None]); c = mix(c, hexa('5fa596')[None, None], smooth(.45, 1.0, y)[..., None] * .75)
    X, Y = np.meshgrid(np.arange(w), np.arange(h)); d = np.hypot(X - 690, Y - 230)
    c = c + hexa('9fe0c8') * (np.exp(-d / 150) * .38)[..., None] + hexa('f4f2d0') * (np.clip(0.5 - (d - 58) / 3, 0, 1) * .34)[..., None]
    c = c + (noise(w, h, 260, 3, 4)[..., None] * smooth(.1, .8, y)[..., None]) * hexa('2a6a66') * .55
    r = np.random.default_rng(5)
    for _ in range(150):
        a, b = r.integers(0, w), int(r.uniform(0, .5) ** 1 * h); c[b:b + 2, a:a + 2] += r.uniform(.1, .5)
    c += r.uniform(-.006, .006, c.shape)       # no stripes in the soft colours
    save(Image.fromarray((np.clip(c, 0, 1) * 255).astype('uint8')), 'sky.png')
def forest(name, color, fade, count, thick, seed, high=768, wide=1536, hills=.24, leaves=True, light=None):
    """A row of old trees that repeats. Its foot melts into mist of the colour fade."""
    r = np.random.default_rng(seed); p = Paper(wide, high); far = np.full((high, wide), 1e3)
    X, Y = p.X, p.Y; ground = high * (1 - hills) + 26 * np.sin(X / wide * 2 * pi * 2 + seed) + 15 * np.sin(X / wide * 2 * pi * 5) + noise(wide, high, 90, seed) * 16
    far = np.minimum(far, (ground - Y) * .9)
    def add(d):
        nonlocal far; far = Paper.join(far, d, 14)
    def trunk(cx, w, lean):
        for shift in (-wide, 0, wide):
            if -260 < cx + shift < wide + 260:
                x = cx + shift + lean * (Y - high) / high * -120 + np.sin(Y / 90 + cx) * w * .28; t = np.clip(Y / high, 0, 1)
                add((np.abs(X - x) - w * (.55 + .32 * t + 1.5 * np.clip(t - .62, 0, 1) ** 1.7)) * .9)
                rr = np.random.default_rng(int(cx * 7) + seed)
                for k in range(4):
                    y0 = rr.uniform(.04, .5) * high; s = rr.choice([-1, 1]); long = rr.uniform(90, 210) * (.6 + w / 60); x0 = cx + shift + lean * (y0 - high) / high * -120
                    add(p.curve([(x0, y0), (x0 + s * long * .5, y0 - 10), (x0 + s * long * .8, y0 - 70), (x0 + s * long, y0 - 95 - long * .2)], w * .34, 2.5))
    for i in range(count): trunk((i + r.uniform(.15, .85)) * wide / count, thick * r.uniform(.7, 1.35), r.uniform(-1, 1))
    if leaves:                                    # crowns that hang in from above
        for i in range(int(wide / 42)):
            cx = i * 42 + r.uniform(-16, 16); cy = r.uniform(-34, 40) + 46 * sin(i * 42 / wide * 2 * pi * 3 + seed); rx = r.uniform(46, 88)
            for shift in (-wide, 0, wide):
                if -120 < cx + shift < wide + 120: far = Paper.join(far, p.oval(cx + shift, cy, rx, rx * .6), 10)
    far += noise(wide, high, 26, seed + 9, 3) * 5
    a = np.clip(.5 - far / 2.4, 0, 1); c = mix(hexa(color), hexa(fade), (smooth(high * .42, high * .98, Y) * .85)[..., None])
    if light: c = c + hexa(light) * (smooth(-9, -1, far) * .2 * (1 - Y / high * .5))[..., None]
    p.lay(np.clip(c + noise(wide, high, 40, seed + 4, 4)[..., None] * .022, 0, 1), a); save(p.picture(), name + '.png')
def mist():
    w, h = 1024, 256; n = noise(w, h, 256, 8, 4) * .5 + .5; y = np.linspace(0, 1, h)[:, None]; a = np.clip(n * 1.5 - .35, 0, 1) * np.sin(y * pi) ** 1.6
    save(Image.fromarray((np.dstack([np.ones((h, w, 3)) * hexa('a9dccb'), a * .55]) * 255).astype('uint8'), 'RGBA'), 'mist.png')
def ferns():                                      # dark leaves right before the eye
    w, h = 1536, 320; p = Paper(w, h); r = np.random.default_rng(12)
    for i in range(17):
        cx = i * w / 17 + r.uniform(-30, 30)
        if r.uniform() < .35: continue
        for k in range(r.integers(4, 8)):
            s = r.uniform(-1, 1); long = r.uniform(120, 260); top = (cx + s * long * .85, h - long * (1 - abs(s) * .45))
            for shift in (-w, 0, w):
                if not -300 < cx + shift < w + 300: continue
                P = [np.array((cx + shift, h + 20)), np.array((cx + shift + s * long * .3, h - long * .9)), np.array((top[0] + shift, top[1]))]
                d = p.curve(P, 5, 1.5)
                for q in np.linspace(.25, .97, 11):
                    a = P[0] * (1 - q) ** 2 + 2 * P[1] * q * (1 - q) + P[2] * q * q; b = (P[1] - P[0]) * (1 - q) + (P[2] - P[1]) * q; b = b / np.hypot(*b); n = np.array((-b[1], b[0])); l = 46 * (1.12 - q)
                    for side in (-1, 1): e = a + n * side * l + b * l * .5; d = np.minimum(d, p.stick(*a, *e, 5.5, 1))
                p.lay(hexa('061314'), np.clip(.5 - d / 5, 0, 1))
    save(p.picture(), 'ferns.png')

# ---- the ground: 4 x 4 tiles for every kind. The place is the sum of the sides where it goes on: 1 above, 2 right, 4 below, 8 left ----
T = 96
def tiles():
    sheet_im = Image.new('RGBA', (T * 4, T * 12)); bump = Image.new('RGB', (T * 4, T * 12), (128, 128, 255))
    def block(row0, body, deep, top, top2, kind, seed):
        for m in range(16):
            p = Paper(T, T); X, Y = p.X, p.Y; far = np.full((T, T), 1e3)       # how far inside
            wob = lambda v, k: 3.0 * np.sin(v / T * 2 * pi * 2 + k) + 1.6 * np.sin(v / T * 2 * pi * 5 + k * 2)     # goes on in the next tile
            up, right, down, left = m & 1, m & 2, m & 4, m & 8
            sides = []
            if not up: sides.append(Y - 7 - wob(X, seed) * .7)
            if not down: sides.append(T - 5 - Y - wob(X, seed + 3))
            if not left: sides.append(X - 6 - wob(Y, seed + 1))
            if not right: sides.append(T - 6 - X - wob(Y, seed + 2))
            for i, a in enumerate(sides): far = a if i == 0 else np.where((far < 20) & (a < 20), 20 - np.hypot(np.clip(20 - far, 0, None), np.clip(20 - a, 0, None)), np.minimum(far, a))
            n = noise(T, T, 32, seed, 3); n2 = noise(T, T, 12, seed + 5, 2); inside = smooth(4, 60, far)
            c = mix(hexa(body), hexa(deep), inside[..., None]) * (1 + n[..., None] * .16 + n2[..., None] * .07)
            stones = np.zeros((T, T))
            if kind == 'stone':                   # flat broken rocks
                gx = np.floor((X + 48 * (np.floor(Y / 32) % 2)) / 48); lx = (X + 48 * (np.floor(Y / 32) % 2)) % 48; ly = Y % 32
                e = np.minimum(np.minimum(lx, 48 - lx), np.minimum(ly, 32 - ly)) + n2 * 3; stones = smooth(0, 7, e) * 5; c *= (1 - .42 * (1 - smooth(0, 4, e)) * (1 - inside * .7))[..., None]
            else:
                for q in range(5):                # a few buried stones
                    r = np.random.default_rng(seed * 10 + q); d = p.oval(r.uniform(18, 78), r.uniform(26, 80), r.uniform(5, 11), r.uniform(4, 8), r.uniform(-30, 30)); c = mix(c, hexa(body) * 1.55, (np.clip(.5 - d, 0, 1) * .5 * (1 - inside * .75))[..., None]); stones += np.clip(-d, 0, 5)
            c = c + hexa('7fc9b8') * (smooth(9, 0, far) * .10)[..., None]
            p.put(-far, np.clip(c, 0, 1), 16, .5, line=INK, wide=2.2, bump=stones * .8 + n2 * 1.2)
            if not up:                            # a thick coat of moss with tongues that hang down
                hang = 19 + 7 * np.sin(X / T * 2 * pi * 3 + seed) + 5 * np.sin(X / T * 2 * pi * 7 + 1) + 6 * np.abs(np.sin(X / T * 2 * pi * 5.0))
                moss = np.maximum(Y - hang, 3 - Y + wob(X, seed) * .7)
                if not left: moss = np.maximum(moss, 1.5 - X + wob(Y, seed + 1) * .5)
                if not right: moss = np.maximum(moss, X - T + 1.5 + wob(Y, seed + 2) * .5)
                tuft = noise(T, T, 8, seed + 7, 2); cc = mix(hexa(top), hexa(top2), smooth(4, 26, Y)[..., None]) * (1 + tuft[..., None] * .28)
                p.put(moss, np.clip(cc, 0, 1), 11, .6, line=hexa(top2) * .42, wide=2.2, rim=hexa('d8ff9a') * .5, bump=tuft * 2.4)
            at = (m % 4 * T, (row0 + m // 4) * T); sheet_im.paste(p.picture(), at); bump.paste(p.normals(), at)
    block(0, '3d3a34', '0f1a1c', '8fc24a', '3f7a3c', 'earth', 2)
    block(4, '3b4a55', '0e171d', '3fa08a', '1f5f5c', 'stone', 6)
    save(sheet_im.crop((0, 0, T * 4, T * 8)), 'ground.png'); save(bump.crop((0, 0, T * 4, T * 8)), 'ground_n.png')

def cave():                                       # the back of the cave repeats in both directions, its mouth only upwards
    n = noise(192, 192, 64, 31, 4); p = Paper(192, 192); X, Y = p.X, p.Y
    r = np.random.default_rng(17); pts = [(a, b) for a, b in zip(r.uniform(0, 192, 15), r.uniform(0, 192, 15))]     # slabs of rock with cracks between them
    d = np.sort([np.hypot((X - a + 96) % 192 - 96 + n * 14, ((Y - b + 96) % 192 - 96) * 1.5) for a, b in pts], axis=0); e = d[1] - d[0]; which = np.argmin([np.hypot((X - a + 96) % 192 - 96 + n * 14, ((Y - b + 96) % 192 - 96) * 1.5) for a, b in pts], axis=0)
    c = hexa('2c3f47') * (.85 + .3 * r.uniform(size=15)[which] + n * .35)[..., None] * (.62 + .38 * smooth(0, 9, e))[..., None]; p.put(np.full((192, 192), -40.), np.clip(c, 0, 1), 8, .5, bump=smooth(0, 16, e) * 7 + n * 7); solo(p, 'cave_wall', True)
    m = Paper(128, 192); m.lay(p.rgb[:, 64:], np.clip(.5 + (m.X - 70 - noise(128, 192, 48, 3, 3) * 46 - 16 * np.sin(m.Y / 192 * 2 * pi)) / 5, 0, 1), p.n[:, 64:]); solo(m, 'cave_mouth', True)

# ---- things that stand around. Parts of 192 x 192 pixels, 96 for one metre, standing on the lower edge ----
P = 192
def props():
    out, names = [], []
    def new(name): p = Paper(P, P); out.append(p); names.append(name); return p, np.random.default_rng(len(out) * 13)
    def blade(p, x, y, s, long, w, c): p.put(p.curve([(x, y), (x + s * long * .2, y - long * .7), (x + s * long * .75, y - long)], w, .8), c, 5, .5, line=INK, wide=1.4)
    for name, n, cols in (('grass', 13, ('6fae3f', '4b8a3a', '9bd052')), ('grass blue', 11, ('2f8f86', '236d70', '5cc2a8'))):
        p, r = new(name)
        for i in range(n): blade(p, 96 + (i - n / 2) * 8 + r.uniform(-4, 4), 194, r.uniform(-.8, .8), r.uniform(28, 66), r.uniform(3, 4.6), hexa(cols[i % 3]))
    p, r = new('fern')
    for s in (-1, -.55, .05, .6, 1.05):
        A = [np.array((96., 194.)), np.array((96 + s * 34, 100.)), np.array((96 + s * 88, 84 + abs(s) * 44))]
        d = p.curve(A, 3, 1.2)
        for q in np.linspace(.18, .96, 10):
            a = A[0] * (1 - q) ** 2 + 2 * A[1] * q * (1 - q) + A[2] * q * q; b = (A[1] - A[0]) * (1 - q) + (A[2] - A[1]) * q; b = b / np.hypot(*b); n = np.array((-b[1], b[0])); l = 27 * (1.1 - q)
            for side in (-1, 1): e = a + n * side * l + b * l * .5; d = np.minimum(d, p.stick(*a, *e, 3.8, .8))
        p.put(d, hexa('3f8f4c') * (1 - .16 * abs(s)), 5, .6, line=INK, wide=1.3)
    def shroom(p, x, y, h, w, cap, stem, glow=None):
        p.put(p.curve([(x, y), (x + 3, y - h * .5), (x, y - h)], w * .2, w * .15), hexa(stem), 8, .5, line=INK, wide=2)
        d = np.maximum(p.oval(x, y - h, w * .62, w * .52), p.Y - (y - h + 4 + 3 * np.cos((p.X - x) / 7))); p.put(d, hexa(cap), 15, .6, line=INK, wide=2.2, rim=hexa('ffffff') * .25)
        for q, v, s in ((-.3, -.22, .09), (.06, -.34, .12), (.36, -.16, .08)): p.on(p.oval(x + q * w, y - h + v * w, s * w, s * w * .75), hexa(glow or 'fff3d8'), .9)
    p, r = new('mushrooms'); shroom(p, 122, 193, 40, 46, 'c8503c', 'ecdcbc'); shroom(p, 78, 193, 68, 74, 'd8603f', 'f2e4c6')
    p, r = new('glow mushrooms'); shroom(p, 134, 193, 46, 44, '2f9fb0', 'bfeee6', 'd9fff4'); shroom(p, 60, 193, 34, 36, '2a8ca8', 'bfeee6', 'd9fff4'); shroom(p, 92, 193, 84, 70, '37b6b8', 'cff6ec', 'e6fff8')
    for lit in (0, 1):                            # the lantern of a checkpoint
        p, r = new(['lantern', 'lantern lit'][lit]); wood = hexa('5a4030')
        p.put(p.curve([(80, 194), (76, 120), (84, 60), (96, 34)], 7, 5), wood, 8, .6, line=INK, wide=2.2); p.put(p.curve([(92, 38), (112, 24), (132, 38)], 5, 3.5), wood, 6, .6, line=INK, wide=2); p.put(p.stick(132, 40, 132, 56, 1.8), hexa('8a7a5a'), 3, line=INK, wide=1)
        glass = p.oval(132, 82, 22, 26); p.put(glass, hexa(['3b5a5c', 'ffd27a'][lit]), 20, [.6, .15][lit], line=INK, wide=2.6)
        if lit: p.on(p.oval(132, 86, 9, 14), hexa('fff6d8'), 1, 5)
        p.put(np.maximum(p.oval(132, 62, 22, 12), p.Y - 64), wood * 1.1, 8, line=INK, wide=2); p.put(p.stick(120, 108, 144, 108, 4), wood * 1.1, 5, line=INK, wide=2); blade(p, 74, 194, -.7, 34, 4, hexa('5a9a3f')); blade(p, 88, 194, .6, 28, 4, hexa('6fae3f'))
    p, r = new('thorns')
    for i in range(9):
        x = 12 + i * 21; s = r.uniform(-.5, .5); p.put(p.curve([(x, 200), (x + s * 20, 160), (x + s * 48, 118 + r.uniform(0, 30))], 8, .6), hexa(['6a3350', '4d2a48'][i % 2]), 8, .7, line=INK, wide=2, rim=hexa('ff8a9a') * .25)
    p.put(p.curve([(-6, 176), (50, 150), (130, 196), (198, 168)], 7, 7), hexa('57304c'), 8, .7, line=INK, wide=2)
    for x, y, s in ((20, 160, -1), (58, 158, 1), (104, 172, -1), (150, 176, 1), (176, 166, -1)): p.put(p.stick(x, y, x + s * 9, y - 18, 4, .6), hexa('c98a94'), 4, line=INK, wide=1.2)
    p, r = new('vines')                           # hangs down: its upper edge is the middle of what holds it
    for i in range(6):
        x = 22 + i * 30 + r.uniform(-8, 8); long = r.uniform(80, 176); A = [(x, -4), (x + 10, long * .5), (x - 4, long)]; p.put(p.curve(A, 3.4, 1.5), hexa('3a6b3c'), 4, .6, line=INK, wide=1.2)
        for q in np.arange(.16, 1, 26 / long):
            a = (1 - q) ** 2 * np.array(A[0]) + 2 * q * (1 - q) * np.array(A[1]) + q * q * np.array(A[2]); s = 1 if int(q * 100) % 2 else -1; p.put(p.oval(a[0] + s * 7, a[1] + 3, 7.5, 4, s * 35), hexa(['5c9a45', '7ab84e'][i % 2]), 5, .5, line=INK, wide=1.2)
    p, r = new('sign'); w = hexa('7a5636'); p.put(p.stick(96, 196, 94, 110, 6.5), w * .8, 7, .6, line=INK, wide=2.2); p.put(p.poly([(42, 70), (136, 64), (160, 88), (138, 114), (44, 116)], 4), w * 1.15, 10, .6, line=INK, wide=2.6, bump=noise(P, P, 14, 5) * 2)
    p.on(p.stick(66, 92, 118, 90, 3.6), hexa('3a2618')); p.on(np.minimum(p.stick(118, 90, 102, 79, 3.6), p.stick(118, 90, 103, 102, 3.6)), hexa('3a2618')); blade(p, 104, 194, .6, 34, 4, hexa('6fae3f')); blade(p, 86, 194, -.5, 26, 4, hexa('5a9a3f'))
    p, r = new('crystals')
    for x, h, s, c in ((66, 70, -.35, '3f8fd0'), (122, 86, .3, '49a8dc'), (94, 128, -.03, '63c8ea')):
        q = [(x - 15, 198), (x - 13 + s * h * .8, 198 - h * .82), (x + s * h, 198 - h), (x + 13 + s * h * .8, 198 - h * .78), (x + 15, 198)]; p.put(p.poly(q, 1), hexa(c), 14, .9, line=INK, wide=2.2, rim=hexa('ffffff') * .4); p.on(p.poly([(x - 8, 194), (x - 7 + s * h * .8, 198 - h * .78), (x + s * h, 198 - h * .95), (x - 1 + s * h * .3, 194)]), hexa('d8f6ff'), .35)
    p, r = new('stump'); p.put(Paper.join(p.poly([(58, 200), (64, 128), (130, 128), (138, 200)], 5), p.oval(96, 198, 72, 18), 22), hexa('5c4430'), 18, .7, line=INK, wide=2.6, bump=np.sin(p.X / 3.2 + noise(P, P, 40, 4) * 3) * 1.5); p.put(p.oval(97, 126, 38, 12), hexa('c69a62'), 9, .3, line=INK, wide=2.2)
    for q in (.66, .36): p.on(np.abs(p.oval(97, 126, 38 * q, 12 * q)) - 1, hexa('8a6238'))
    p.put(p.oval(66, 134, 20, 8, -14), hexa('7db648'), 7, .6, line=INK, wide=1.8)
    p, r = new('flowers')
    for x, h, s in ((58, 60, -.3), (96, 88, .1), (134, 54, .4), (78, 40, .2)):
        p.put(p.curve([(x, 196), (x + s * 16, 196 - h * .6), (x + s * h, 196 - h)], 2.6, 1.8), hexa('4f8f45'), 3, line=INK, wide=1.1); X, Y = x + s * h, 192 - h
        for k in range(5): p.put(p.oval(X + 8 * cos(k * 1.257 - .4), Y + 8 * sin(k * 1.257 - .4), 7, 5, k * 72 - 23), hexa('e9d7ff'), 5, .4, line=hexa('5a4a7a'), wide=1.4)
        p.put(p.oval(X, Y, 4.5, 4.5), hexa('ffcf5a'), 4, line=INK, wide=1)
    p, r = new('leaf')                            # the wind leaf that teaches to dash
    p.put(p.curve([(60, 146), (92, 110), (140, 52)], 34, 3), hexa('8fe8d8'), 18, .6, line=hexa('1f6f70'), wide=3, rim=hexa('ffffff') * .5); p.on(p.curve([(48, 160), (92, 108), (138, 54)], 3, 1.2), hexa('2f8f8a'), .9)
    for q in (.3, .5, .7): x, y = 60 + 76 * q, 146 - 90 * q; p.on(p.stick(x, y, x + 24 * (1.1 - q), y + 5, 1.8), hexa('2f8f8a'), .7); p.on(p.stick(x, y, x - 3, y - 22 * (1.1 - q), 1.8), hexa('2f8f8a'), .7)
    sheet(out, 5, OUT + '/props')
    t = 'arcade-frames 1\npicture props.png\npixels 96\nnormal props_n.png\n'
    for i, n in enumerate(names): t += 'part %d %d %d %d 0.5 %g %s\n' % (i % 5 * P, i // 5 * P, P, P, {'vines': 1, 'leaf': .5}.get(n, 0), n)
    open(OUT + '/props.frames', 'w').write(t)

def small():                                      # what the scripts use: seeds, hearts, shots
    ps = []
    for i in range(6):                            # a seed that turns
        p = Paper(64, 64); k = abs(cos(i * pi / 6)) * .85 + .15; p.lay(hexa('ffe48a'), np.exp(-np.hypot(p.X - 32, p.Y - 32) ** 2 / 210) * .38); p.put(Paper.join(p.oval(32, 36, 12 * k, 13), p.stick(32, 28, 32, 15, 4 * k, 1), 6), hexa('ffc83e'), 9, .5, line=hexa('8a4a10'), wide=2.2, rim=hexa('ffffff') * .6); p.on(p.oval(32 - 4 * k, 32, 2.6 * k, 5), hexa('fffbe0')); ps.append(p)
    for full in (1, 0):                           # a heart like two leaves
        p = Paper(64, 64); d = Paper.join(Paper.join(p.oval(22, 25, 13, 12, 20), p.oval(42, 25, 13, 12, -20), 3), p.poly([(12, 30), (52, 30), (32, 54)], 3), 4); p.put(d, hexa(['27393a', '7fd05a'][full]), 13, .6, line=INK, wide=3, rim=hexa('ffffff') * [.1, .5][full])
        if full: p.on(p.stick(32, 50, 32, 24, 1.4), hexa('3f7a34'), .8)
        ps.append(p)
    p = Paper(64, 64); p.put(p.oval(32, 32, 14, 12), hexa('b4552f'), 12, .8, line=INK, wide=2.4, rim=hexa('ffcf9a') * .5)
    for k in range(6): a = k * pi / 3 + .3; p.put(p.stick(32 + 12 * cos(a), 32 + 11 * sin(a), 32 + 23 * cos(a), 32 + 21 * sin(a), 3.4, .5), hexa('e0a070'), 3, line=INK, wide=1.2)
    ps.append(p); p = Paper(64, 64); p.lay(hexa('ffffff'), np.clip(1 - np.hypot(p.X - 32, p.Y - 32) / 31, 0, 1) ** 2); ps.append(p)
    sheet(ps, 10, OUT + '/small', False); t = 'arcade-frames 1\npicture small.png\npixels 96\n'
    for i, n in enumerate(['seed', '', '', '', '', '', 'heart', 'no heart', 'shot', 'spark']): t += 'part %d 0 64 64 0.5 0.5 %s\n' % (i * 64, n)
    open(OUT + '/small.frames', 'w').write(t + 'move 10 loop 0,1,2,3,4,5 turn\n')
def platforms():
    p = Paper(320, 96); bark = hexa('6b4c33'); p.put(p.stick(36, 34, 284, 34, 24), bark, 20, .7, line=INK, wide=3, bump=np.sin(p.Y / 2.6 + noise(320, 96, 50, 3) * 4) * 1.4); p.put(p.oval(286, 34, 13, 23), hexa('c79d66'), 9, .3, line=INK, wide=2.4)
    for q in (.66, .33): p.on(np.abs(p.oval(286, 34, 13 * q, 23 * q)) - 1, hexa('8a6238'))
    hang = 22 + 6 * np.sin(p.X / 13) + 4 * np.sin(p.X / 5.3); d = np.maximum(np.maximum(p.Y - hang, 8 - p.Y + 2 * np.sin(p.X / 9)), np.abs(p.X - 150) - 122); p.put(d, mix(hexa('9acb4e'), hexa('437f3d'), smooth(8, 28, p.Y)[..., None]), 9, .6, line=hexa('1c3a1c'), wide=2, rim=hexa('e4ffa8') * .5, bump=noise(320, 96, 9, 2) * 2)
    solo(p, 'log', True)
    ps = []                                       # the mushroom one can bounce on: still, pressed, stretched
    for k in (0, .75, -.45):
        p = Paper(288, 192); top = 78 + 42 * k; p.put(p.curve([(144, 196), (140, 150), (144, top + 20)], 26, 20), hexa('e9dcc0'), 18, .5, line=INK, wide=2.8); d = np.maximum(p.oval(144, top + 22, 118 + 14 * k, 66 - 24 * k), p.Y - (top + 30 + 5 * np.cos((p.X - 144) / 13))); p.put(d, hexa('d5566a'), 34, .65, line=INK, wide=3.2, rim=hexa('ffd0c8') * .5)
        for x, y, s in ((-66, .30, 11), (-24, .62, 15), (30, .52, 12), (72, .22, 10)): p.on(p.oval(144 + x, top + 22 - (66 - 24 * k) * y, s, s * .62), hexa('ffe9d2'), .95)
        ps.append(p)
    sheet(ps, 3, OUT + '/bouncer'); open(OUT + '/bouncer.frames', 'w').write(frames_file('bouncer.png', 'bouncer_n.png', 3, 3, 288, 192, 96, (.5, 0), [('stand', 1, 'loop', [0], ()), ('bounce', 14, 'once', [1, 1, 2, 2, 0], ())]))
    p = Paper(192, 480)                           # the gate of roots
    for i, x in enumerate((40, 78, 116, 152)): p.put(p.curve([(x, 490), (x + 26 * (-1) ** i, 320), (x - 26 * (-1) ** i, 160), (x + 4, -10)], 15, 12), hexa(['5b4030', '6d4d38'][i % 2]), 14, .75, line=INK, wide=3, rim=hexa('b8e08a') * .2)
    for y, s in ((120, 1), (250, -1), (380, 1)): p.put(p.curve([(30, y), (96, y + 34 * s), (166, y - 8)], 9, 8), hexa('4d3628'), 9, .7, line=INK, wide=2.6)
    solo(p, 'gate', True)
    ps = []                                       # the heart of the hollow: asleep, and open
    for k in (0, .3, .65, 1):
        p = Paper(384, 384); p.put(p.curve([(190, 392), (178, 320), (192, 250)], 12, 9), hexa('4c8a4a'), 10, .6, line=INK, wide=3)
        for s in (-1, 1): p.put(p.oval(192 + s * 50, 346, 52, 15, s * -24), hexa('4f964c'), 13, .6, line=INK, wide=2.8)
        for i, a in enumerate((-78, 78, -52, 52, -26, 26, 0)): t = np.radians(a * (.22 + .78 * k)); long = 104 + 34 * k; x, y = 192 + sin(t) * long * .55, 246 - cos(t) * long * .55; p.put(p.oval(x, y, 22 + 9 * k, long * .56, np.degrees(t)), mix(hexa('4a7a8a'), hexa(['ff9ec0', 'ffb8cf', 'ffd2dc'][min(i // 2, 2)]), k), 24, .55, line=mix(INK, hexa('7a2a50'), k), wide=3, rim=hexa('ffffff') * .4)
        if k > .5: p.put(p.oval(192, 236, 26 * k, 22 * k), hexa('ffe27a'), 20, .3, line=hexa('8a5a1a'), wide=2.6)
        ps.append(p)
    sheet(ps, 4, OUT + '/bloom'); open(OUT + '/bloom.frames', 'w').write(frames_file('bloom.png', 'bloom_n.png', 4, 4, 384, 384, 96, (.5, 0), [('asleep', 1, 'loop', [0], ()), ('open', 5, 'once', [0, 1, 2, 3], ())]))

# ---- who lives here ----
def eye(p, x, y, r, look=(0, 0), lid=0, c='ffffff'):
    p.put(p.oval(x, y, r, r * 1.1), hexa(c), r, .3, line=INK, wide=2); p.on(p.oval(x + look[0], y + look[1], r * .48, r * .62), hexa('1a1016')); p.on(p.oval(x + look[0] + r * .16, y + look[1] - r * .25, r * .17, r * .2), hexa('ffffff'))
    if lid: p.on(np.maximum(p.oval(x, y, r - 1, r * 1.1 - 1), p.Y - (y - r + 2 * r * lid)), hexa('3d5a4a'), 1)
def creatures():
    ps = []                                       # a snail with a mossy stone as its house, looks to the right
    for i in range(5):
        p = Paper(144, 112); a = i * pi / 2; f = sin(a) * 6 if i < 4 else 0; flat = i == 4; body = hexa('d9a25f'); y = 104
        if flat: p.put(p.oval(70, 100, 50, 9), body, 8, .6, line=INK, wide=2.4); p.put(np.maximum(p.oval(64, 92, 42, 16), p.Y - 98), hexa('5f7a5e'), 14, .8, line=INK, wide=2.6); ps.append(p); continue
        p.put(Paper.join(p.stick(22 - f * .5, y, 116 + f, y, 8), p.curve([(98 + f, y - 4), (118 + f, 84), (112 + f, 66)], 11, 9), 10), body, 11, .6, line=INK, wide=2.6)
        for s, h in ((-6, 44), (8, 40)): p.put(p.stick(112 + f + s * .3, 64, 114 + f + s, h + 2 * cos(a), 2.6), body, 3, line=INK, wide=1.6); eye(p, 114 + f + s, h - 3 + 2 * cos(a), 6.5, (1.6, 0))
        h = 60 - 2 * abs(cos(a)); X, Y = p.X - 62, p.Y - h; swirl = np.sin(np.arctan2(Y, X) + np.hypot(X, Y) / 5.2); p.put(p.oval(62, h, 38, 34), hexa('6f8b78') * (1 - .22 * smooth(.3, .8, swirl))[..., None], 26, .75, line=INK, wide=3, bump=swirl * -1.6)
        p.put(np.maximum(p.oval(58, h - 10, 36, 25), p.Y - (h - 14 + 5 * np.sin(p.X / 6))), hexa('7fb84a'), 11, .6, line=hexa('24421f'), wide=2, rim=hexa('e4ffa8') * .4); p.on(p.curve([(112 + f, 80), (118 + f, 84), (123 + f, 79)], 1.4, 1.4), hexa('5a2f1a')); ps.append(p)
    sheet(ps, 5, OUT + '/snail'); open(OUT + '/snail.frames', 'w').write(frames_file('snail.png', 'snail_n.png', 5, 5, 144, 112, 96, (.48, 0), [('stand', 6, 'loop', [0, 1, 2, 3], ()), ('flat', 1, 'once', [4], ())]))
    ps = []                                       # a dusk moth
    for i in range(5):
        p = Paper(160, 144); k = [1, .35, -.55, .2, -.8][i]
        for s, dark in ((-1, .72), (1, 1)):
            for size, yy, lo in ((1, 0, 0), (.7, 22, 1)):
                w = p.oval(80 + s * 34 * size, 66 + yy - 30 * k * size, 37 * size, 23 * size, s * (-34 * k + lo * 24)); p.put(w, hexa(['a77fd0', '8a5fb8'][lo]) * dark, 14, .5, line=INK, wide=2.6, rim=hexa('ffffff') * .25); p.on(p.oval(80 + s * 44 * size, 64 + yy - 36 * k * size, 10 * size, 8 * size), hexa('ffdf9a') * dark, .95); p.on(p.oval(80 + s * 44 * size, 64 + yy - 36 * k * size, 5 * size, 4 * size), hexa('5a2f6a'), .95)
        p.put(p.oval(80, 78, 15, 27), hexa('5a4468'), 14, .6, line=INK, wide=2.6, bump=np.sin(p.Y / 3) * 1.2)
        for s in (-1, 1): p.put(p.curve([(80 + s * 5, 48), (80 + s * 12, 30), (80 + s * 26, 26)], 2, 1), hexa('d8c0e8'), 3, line=INK, wide=1.2)
        for s in (-1, 1): eye(p, 80 + s * 8, 60, 7.5, (1, 1), .55 if i == 4 else 0, 'ffe9a0')
        ps.append(p)
    sheet(ps, 5, OUT + '/moth'); open(OUT + '/moth.frames', 'w').write(frames_file('moth.png', 'moth_n.png', 5, 5, 160, 144, 96, (.5, .5), [('stand', 14, 'loop', [0, 1, 2, 3], ()), ('flat', 1, 'once', [4], ())]))
    ps = []                                       # a plant that spits
    for k in (0, .5, 1, -.7, -1):
        p = Paper(160, 176); hx, hy = 84 + 8 * max(k, 0) - 14 * max(-k, 0) * .4, 72 + 22 * max(-k, 0)
        if k == -1: hy = 126; hx = 106
        p.put(p.curve([(76, 180), (54, 140), (72, 108), (hx - 14, hy + 8)], 9, 7), hexa('4c8a4a'), 9, .6, line=INK, wide=2.6)
        for s in (-1, 1): p.put(p.oval(76 + s * 34, 164, 36, 11, s * -18), hexa('57a04e'), 10, .6, line=INK, wide=2.4)
        for a in (150, 185, 220, 255): t = np.radians(a); p.put(p.oval(hx + 27 * cos(t), hy + 27 * sin(t), 19, 9, a), hexa('e8a23f'), 8, .6, line=INK, wide=2.2)
        p.put(p.oval(hx, hy, 33 + 5 * max(-k, 0), 30 + 4 * max(-k, 0)), hexa('b94a6a'), 24, .65, line=INK, wide=3, rim=hexa('ffd0d8') * .4); m = 8 + 7 * max(k, 0); p.put(p.oval(hx + 27, hy + 4, 9 + 2 * max(k, 0), m), hexa('3a0f22'), 5, .2, line=hexa('f2a0a8'), wide=3.4)
        eye(p, hx + 4, hy - 12, 8, (3, 1), .8 if k == -1 else .25); ps.append(p)
    sheet(ps, 5, OUT + '/spitter'); open(OUT + '/spitter.frames', 'w').write(frames_file('spitter.png', 'spitter_n.png', 5, 5, 160, 176, 96, (.48, 0), [('stand', 3, 'back', [0, 1], ()), ('aim', 5, 'once', [3], ()), ('spit', 12, 'once', [2, 2, 1, 0], ()), ('flat', 1, 'once', [4], ())]))
    ps = []                                       # Old Bramble, a toad as old as the wood
    def toad(sq=0, mouth=0, blink=0, up=0, sad=0):
        p = Paper(384, 320); g = 312; skin = hexa('5d7a4a'); belly = hexa('c9c58a'); w = 1 + .13 * sq; h = 1 - .17 * sq; cy = g - 92 * h - up * 10
        for s, c in ((-1, .7), (1, 1)):          # back legs
            p.put(Paper.join(p.oval(192 + s * 104 * w, g - 40 * h + up * 14, 48, 38 + up * 10, s * 16), p.stick(192 + s * 110 * w, g - 10 + up * 8, 192 + s * (150 - up * 30) * w, g - 9 + up * 8, 10), 12), skin * .85, 24, .7, line=INK, wide=4)
        body = Paper.join(p.oval(192, cy + 14 * h, 124 * w, 82 * h), p.oval(192, cy - 34 * h, 98 * w, 58 * h), 26); warts = noise(384, 320, 30, 21, 2); p.put(body, skin * (1 + .22 * smooth(.25, .5, warts))[..., None], 62, .75, line=INK, wide=4.4, rim=hexa('d8ff9a') * .25, bump=smooth(.25, .5, warts) * 5)
        p.on(np.maximum(p.oval(192, cy + 52 * h, 84 * w, 58 * h), body + 8), belly, .9, 5)
        if mouth: p.put(p.oval(192, cy + 6 * h, 66 * w, 26 * mouth), hexa('4a1428'), 10, .2, line=INK, wide=3.6); p.on(np.maximum(p.oval(192, cy + 6 * h + 18 * mouth, 40 * w, 14 * mouth), p.oval(192, cy + 6 * h, 62 * w, 23 * mouth)), hexa('d0607a'))
        else: p.on(p.curve([(192 - 84 * w, cy - 2 * h), (192, cy + (26 - 44 * sad) * h), (192 + 84 * w, cy - 2 * h)], 2.8, 2.8), hexa('22301c'))
        for s in (-1, 1): p.put(p.stick(192 + s * 74 * w, cy + 50 * h, 192 + s * (88 + 14 * up) * w, g - 10 + up * 6, 17, 13), skin, 14, .7, line=INK, wide=4); [p.put(p.stick(192 + s * (88 + 14 * up) * w, g - 9 + up * 6, 192 + s * (88 + 14 * up) * w + d, g - 5 + up * 6, 7, 5), skin * 1.1, 6, line=INK, wide=2.4) for d in (-20, 0, 20)]
        r = np.random.default_rng(3)              # brambles grow on its back, and one flower
        for i in range(9):
            a = -168 + i * 19.5; t = np.radians(a); x, y = 192 + 96 * w * cos(t), cy - 20 * h + 62 * h * sin(t)
            if 1 < i < 7: continue
            p.put(p.stick(x, y, x + 26 * cos(t), y + 34 * sin(t) - 4, 8, .8), hexa('7a4a5a'), 7, .7, line=INK, wide=2.4)
        for x, y, rr in ((0, -86, 30),): p.put(p.oval(192 + x * w, cy + y * h, rr, rr * .5), hexa('7fb84a'), 9, .6, line=hexa('24421f'), wide=2.4, rim=hexa('e4ffa8') * .4)
        for s in (-1, 1):
            ex, ey = 192 + s * 58 * w, cy - 84 * h; p.put(p.oval(ex, ey, 36, 33), skin * 1.05, 24, .7, line=INK, wide=4); eye(p, ex, ey + 1, 23, (0, 4), 0, 'ffd65a')
            if blink == 0: p.on(np.maximum(p.oval(ex, ey, 25, 27), (p.Y - ey) + 12 + (s * (p.X - ex)) * (.45 if not sad else -.45)), skin * .75)
            elif blink == 1: p.on(p.oval(ex, ey + 1, 25, 27), skin * .8); p.on(p.curve([(ex - 15, ey + 3), (ex, ey + 9), (ex + 15, ey + 3)], 2.4, 2.4), INK)
        for k in range(5): p.put(p.oval(196 + 11 * cos(k * 1.257), cy - 106 * h + 9 * sin(k * 1.257), 10, 7, k * 72), hexa('ff9ec0'), 6, .4, line=hexa('6a2a48'), wide=1.8)
        p.put(p.oval(196, cy - 106 * h, 6, 5), hexa('ffe27a'), 5, line=INK, wide=1.2); return p
    ps = [toad(0), toad(.35), toad(1), toad(-.7, 0, 0, 1), toad(-.3, 1), toad(.6, .55, 1), toad(1.2, 0, 1, 0, 1)]
    sheet(ps, 4, OUT + '/toad'); open(OUT + '/toad.frames', 'w').write(frames_file('toad.png', 'toad_n.png', 7, 4, 384, 320, 96, (.5, 8 / 320), [('stand', 3, 'back', [0, 1], ()), ('crouch', 1, 'loop', [2], ()), ('leap', 1, 'loop', [3], ()), ('spit', 1, 'loop', [4], ()), ('hurt', 1, 'loop', [5], ()), ('sleep', 1, 'loop', [6], ())]))

sky(); forest('trees_far', '2b6a6e', '6fb3a4', 9, 17, 4, light='6fc0ae'); forest('trees_mid', '17444c', '3f8480', 6, 30, 7, light='4fa898'); forest('trees_near', '0c272d', '1d4c4e', 4, 48, 11, light='2f7a70')
mist(); ferns(); tiles(); cave(); props(); small(); platforms(); creatures()
cells, moves = hero_frames(); sheet(cells, 7, OUT + '/pip'); open(OUT + '/pip.frames', 'w').write(frames_file('pip.png', 'pip_n.png', len(cells), 7, HERO, HERO, 96, (66 / 144, 5 / 144), moves))
