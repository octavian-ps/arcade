"""Faces, hair and eyes. Everything is measured from the middle of the head; the caller moves it to its place."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from clay import *

LID = 1                                # marks what the bones of the eyelids move
EYE = V(0.0405, -0.0655, -0.003)
EYE_R = 0.0300


def eye_opening(up, low, wide, tilt, r=EYE_R, grow=0.0, only_top=False):
    """The space between the lids, on both sides."""
    def f(x, y, z):
        a, b, c = np.abs(x) - EYE[0], y - EYE[1], z - EYE[2]
        ro = np.sqrt(a * a + b * b + c * c)
        az = np.arctan2(a, -b)
        el = np.arctan2(c, np.sqrt(a * a + b * b)) - tilt * az
        k = np.clip(1 - np.abs((az - 0.04) / wide) ** 2.3, 0, 1)
        top, bot = up * k ** 0.62 + grow, -low * k ** 0.8 - grow
        d = np.maximum(el - top, bot - el)
        if only_top:
            d = np.maximum(np.abs(el - top) - 0.055 - 0.05 * np.clip(az, 0, 1), np.abs(az - 0.16) - wide * 0.86)
        d = np.maximum(d, np.abs(az - 0.04) - wide - grow)
        return np.maximum(np.maximum(d * r, r * 0.86 - ro), ro - r * 1.75)
    big = r * 1.8
    return f, V(-EYE[0] - big, EYE[1] - big, EYE[2] - big), V(EYE[0] + big, EYE[1] + big, EYE[2] + big)


def head(name, skin="#e0a07c", lip="#b9604f", brow="#5a2f1c", age=0.0, wide=1.0, jaw=1.0, nose=1.0, eyes=(0.47, 0.42, 0.76, 0.12), blush=1.0, brows=(0.0, 1.0), smile=0.004, ear=1.0):
    """brows: how angry (up inside is below 0), how thick."""
    c = Clay(name)
    w = wide
    c.add(ball((0, 0.012, 0.036), (0.097 * w, 0.110, 0.102)), skin, 0, 0.55)
    c.add(ball((0, -0.030, -0.030), (0.071 * w, 0.068, 0.084)), skin, 0.045, 0.5)
    c.add(both(tube([(0.058 * w * jaw, 0.012, -0.045), (0.036 * w * jaw, -0.045, -0.090), (0.008, -0.074, -0.108)], [0.026, 0.022, 0.018])), skin, 0.035, 0.5)
    c.add(ball((0, -0.083, -0.106), (0.018 * jaw, 0.015, 0.014)), skin, 0.022, 0.5)
    c.add(both(ball((0.042 * w, -0.068, -0.044), (0.025, 0.022, 0.022))), skin, 0.035, 0.45)
    c.add(both(tube([(0.010, -0.092, 0.024 - 0.004 * brows[0]), (0.036, -0.090, 0.031), (0.064 * w, -0.066, 0.024)], [0.010, 0.011, 0.009])), skin, 0.028, 0.5)
    c.cut(both(ball((0.037, -0.108, -0.004), (0.024, 0.018, 0.017))), 0.022)
    n = nose
    c.add(tube([(0, -0.092, 0.012), (0, -0.103, -0.010), (0, -0.1095 - 0.006 * (n - 1), -0.029)], [0.0058 * n, 0.0066 * n, 0.0088 * n]), skin, 0.014, 0.45)
    c.add(ball((0, -0.1145 - 0.007 * (n - 1), -0.0315), (0.0094 * n, 0.0092 * n, 0.0082 * n)), skin, 0.010, 0.4)
    c.add(both(ball((0.0095 * n, -0.1035, -0.0345), (0.0056 * n, 0.0075, 0.0052 * n))), skin, 0.006, 0.45)
    c.cut(both(ball((0.0052 * n, -0.1080, -0.0412), (0.0028, 0.0040, 0.0026))), 0.004, "#5b2a22")
    c.add(ball((0, -0.080, -0.068), (0.034, 0.021, 0.026)), skin, 0.030, 0.5)
    s = smile
    c.add(tube([(-0.0235, -0.0935, -0.0700 + s), (-0.011, -0.1005, -0.0672), (-0.0035, -0.1022, -0.0655), (0, -0.1020, -0.0670), (0.0035, -0.1022, -0.0655), (0.011, -0.1005, -0.0672), (0.0235, -0.0935, -0.0700 + s)],
               [0.0022, 0.0046, 0.0054, 0.0050, 0.0054, 0.0046, 0.0022]), lip, 0.004, 0.38, edge=0.0045)
    c.add(tube([(-0.0215, -0.0935, -0.0730 + s), (-0.010, -0.0995, -0.0772), (0, -0.1010, -0.0780), (0.010, -0.0995, -0.0772), (0.0215, -0.0935, -0.0730 + s)], [0.0022, 0.0056, 0.0068, 0.0056, 0.0022]), lip, 0.005, 0.36, edge=0.0045)

    def slit(x, y, z):
        h = -0.0719 + s * np.clip(np.abs(x) / 0.024, 0, 1.2) ** 2
        return np.maximum(np.maximum(np.abs(z - h) - 0.0012 * np.clip(1.15 - np.abs(x) / 0.0225, 0, 1), np.abs(x) - 0.0225), y + 0.080)
    c.cut((slit, V(-0.026, -0.115, -0.080), V(0.026, -0.078, -0.060)), 0.0015, "#4a1a1a")
    e = ear
    c.add(both(turned(ball((0.101 * w, 0.014, -0.012), (0.010, 0.021 * e, 0.032 * e)), (0, -14, 24), (0.098 * w, 0.0, -0.012))), skin, 0.008, 0.5)
    c.cut(both(turned(ball((0.112 * w, 0.012, -0.008), (0.009, 0.012 * e, 0.021 * e)), (0, -14, 24), (0.098 * w, 0.0, -0.012))), 0.006)
    up, low, ew, tilt = eyes
    c.add(both(ball(EYE, EYE_R + 0.0042)), skin, 0.010, 0.42, tag=LID)
    c.cut(eye_opening(up, low, ew, tilt), 0.0012)
    c.paint(eye_opening(up, low, ew, tilt, grow=0.03, only_top=True), "#2a1410", 0.0012, 0.4, tag=LID)
    if age:
        for a, b, r in (((0.022, -0.100, -0.038), (0.034, -0.086, -0.068), 0.0020), ((0.064, -0.066, 0.004), (0.074, -0.052, 0.012), 0.0014), ((0.064, -0.068, -0.004), (0.076, -0.052, -0.006), 0.0014), ((0.022, -0.093, -0.031), (0.044, -0.088, -0.036), 0.0014)):
            c.cut(both(tube([a, b], [r * age, r * age * 0.6])), 0.006)
        for z in (0.050, 0.062):
            c.cut(tube([(-0.04, -0.086, z), (0, -0.100 + (z - 0.05) * 0.5, z + 0.003), (0.04, -0.086, z)], 0.0013 * age), 0.005)
    ang, thick = brows
    c.add(both(tube([(0.013, -0.1010, 0.0330 - 0.008 * ang), (0.029, -0.1015, 0.0415 - 0.001 * ang), (0.047, -0.0925, 0.0430 + 0.002 * ang), (0.066, -0.0740, 0.0340)], [0.0042 * thick, 0.0056 * thick, 0.0048 * thick, 0.0018], 0.85, (0, -0.9, 0.3), 0.2, 2.5)), brow, 0.002, 0.8)

    def painter(p, nor, hollow, colour, paint):
        def spot(x, y, z, r, tint, much):
            d = np.sqrt((np.abs(p[:, 0]) - x) ** 2 + (p[:, 1] - y) ** 2 + (p[:, 2] - z) ** 2) / r
            k = (np.clip(1 - d, 0, 1) ** 1.2 * much * (paint[:, 3] < 0.6))[:, None]
            colour[:] = colour * (1 - k) + np.array(rgb(tint)) * k
        spot(0.050, -0.080, -0.038, 0.036, "#d8604c", 0.45 * blush)
        spot(0.0, -0.118, -0.031, 0.020, "#d8654c", 0.26 * blush)
        spot(0.100, 0.005, -0.01, 0.036, "#cf5c48", 0.35 * blush)
        spot(0.040, -0.098, 0.014, 0.026, "#8a4038", 0.22)
        spot(0.0, -0.09, 0.075, 0.05, "#f3c39c", 0.22)
    c.painter = painter
    return c


def eye_material(name, iris="#3f8f8a", white="#f1ebe2"):
    n = 256
    y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
    r, a = np.hypot(x, y), np.arctan2(y, x)
    c = np.ones((n, n, 3)) * np.array(rgb(white))
    c *= (1 - 0.45 * np.clip((r - 0.45) / 0.5, 0, 1) ** 2)[:, :, None] * np.array([1, 0.97, 0.95])
    c *= (1 - 0.55 * np.clip((y - 0.10) / 0.55, 0, 1))[:, :, None]                  # the shade of the lid
    ir = np.array(rgb(iris))
    ring_ = 0.55 + 0.2 * np.sin(a * 23) * np.sin(a * 11 + 1) + 0.75 * np.clip(-y * 1.6 + 0.35, 0, 1)
    k = np.clip((0.53 - r) / 0.02, 0, 1)[:, :, None]
    c = c * (1 - k) + (ir * ring_[:, :, None] * (1 - 0.75 * np.clip((r - 0.41) / 0.10, 0, 1))[:, :, None]) * k
    k = np.clip((0.235 - r) / 0.02, 0, 1)[:, :, None]
    c = c * (1 - k) + np.array([0.004, 0.004, 0.006]) * k
    for hx, hy, hr, much in ((-0.15, 0.19, 0.085, 1.0), (0.17, -0.20, 0.045, 0.55)):
        k = (np.clip((hr - np.hypot(x - hx, y - hy)) / 0.02, 0, 1) * much)[:, :, None]
        c = c * (1 - k) + k
    m = bpy.data.materials.new(name); m.use_nodes = True
    return finish(m, name, to_srgb(c), None, np.dstack([np.full((n, n), 0.12), np.zeros((n, n)), np.zeros((n, n))]))


def eyeballs(name, at, scale, mat, cross=0.03):
    """Two balls, the picture laid on from the front."""
    v, f, uv = [], [], []
    for s in (-1, 1):
        base, rows, cols = len(v), 9, 20
        turn = s * (0.06 - cross)
        for i in range(rows):
            for j in range(cols):
                e, a = math.pi * 0.5 * i / (rows - 1) * 1.15, 2 * math.pi * j / cols
                d = V(math.sin(e) * math.cos(a), -math.cos(e), math.sin(e) * math.sin(a))
                u = d.copy()
                d = V(d[0] * math.cos(turn) - d[1] * math.sin(turn), d[0] * math.sin(turn) + d[1] * math.cos(turn), d[2])
                v.append((V(s * EYE[0], EYE[1], EYE[2]) + d * EYE_R) * scale + at)
                uv.append((0.5 + u[0] * 0.5, 0.5 + u[2] * 0.5))
        for i in range(rows - 1):
            for j in range(cols):
                k = [base + i * cols + j, base + i * cols + (j + 1) % cols, base + (i + 1) * cols + (j + 1) % cols, base + (i + 1) * cols + j]
                f.append(tuple(k[::-1]) if i else (k[0], k[3], k[2]))
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in v], [], f)
    l = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        p.use_smooth = True
        for i in p.loop_indices:
            l.data[i].uv = uv[me.loops[i].vertex_index]
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    return o


# ---- hair: locks that grow from the scalp ----
SCALP = V(0, 0.012, 0.036)
SCALP_R = V(0.099, 0.112, 0.104)


def lock(start, crown, long, wide, lift=0.10, swirl=0.0, part=None, curl=0.0, seed=0, steps=9, flat=0.55, fall=0.0, end_lift=0.0):
    """start: direction from the middle of the head. It flows away from the crown (or from the parting) along the head."""
    rng = np.random.default_rng(seed)
    d = V(*start) / np.linalg.norm(start)
    cr = V(*crown) / np.linalg.norm(crown)
    pts, sides, r = [], [], []
    bend = rng.normal(0, 0.25)
    for i in range(steps + 1):
        t = i / steps
        off = 1 + lift * math.sin(min(1, t * 1.5) * math.pi / 2) + end_lift * t * t
        p = SCALP + d * SCALP_R * off
        p[2] -= fall * t * t
        pts.append(p); sides.append(d.copy())
        r.append(wide * (0.62 + 0.55 * math.sin(math.pi * min(1, t * 1.25)) if t < 0.72 else 1.05 * ((1 - t) / 0.28) ** 0.9 + 0.02))
        away = d - cr if part is None else V(part * 1.0, -0.15, -0.35)
        away = away - d * (away @ d)
        away /= max(np.linalg.norm(away), 1e-6)
        across = np.cross(d, away)
        way = away + across * (swirl + bend * t + curl * math.sin(t * 5))
        d = d + way / np.linalg.norm(way) * long / steps
        d /= np.linalg.norm(d)
    return tube(pts, r, flat, sides, 0.13, 3.0)


def shade_of(colour, k):
    return tuple(np.clip(np.array(rgb(colour)) * k, 0, 1))


def tousled(name, colour, seed=4):
    """Short, thick and a little wild, combed to one side."""
    c = Clay(name)
    rng = np.random.default_rng(seed)
    c.add(ball(SCALP, SCALP_R * 1.045), shade_of(colour, 0.7), 0, 0.55)
    face = lambda x, y, z: np.maximum(y + 0.022 + 0.45 * np.maximum(z - 0.055, 0) * 0, np.maximum(z - 0.088 + 1.2 * np.abs(x + 0.01) ** 1.5 * 3, -9))
    c.cut((face, V(-0.2, -0.2, -0.2), V(0.2, 0.02, 0.1)), 0.004)
    c.cut((lambda x, y, z: np.maximum(z + 0.040, y - 0.035), V(-0.2, -0.2, -0.2), V(0.2, 0.05, -0.02)), 0.004)
    c.cut(half_space((0, 0.05, -0.070), (0, 0.1, -1)), 0.004)
    crown = (0.18, 0.45, 1.0)
    for layer, (n, lo, hi, long, wide, lift) in enumerate(((22, -0.40, -0.05, 0.55, 0.0165, 0.09), (22, -0.05, 0.35, 0.75, 0.0175, 0.13), (19, 0.35, 0.72, 0.95, 0.0185, 0.17), (12, 0.72, 0.95, 1.05, 0.019, 0.20))):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * (layer % 2) + rng.uniform(-0.2, 0.2)) / n
            z = rng.uniform(lo, hi)
            x, y = math.cos(a) * math.sqrt(max(0, 1 - z * z)), math.sin(a) * math.sqrt(max(0, 1 - z * z))
            if y < -0.35 and z < 0.62:         # the face stays free, the fringe comes extra
                continue
            if y < 0.12 and z < 0.05:
                continue
            k = rng.uniform(0.80, 1.18)
            c.add(lock((x, y, z), crown, long * rng.uniform(0.8, 1.15), wide * rng.uniform(0.85, 1.1), lift, rng.normal(0.15, 0.25), None, 0, int(rng.integers(1e6)), end_lift=0.10), shade_of(colour, k), 0.0035, 0.5, edge=0.004)
    for i, (x, long, wide) in enumerate(((-0.74, 0.50, 0.016), (-0.58, 0.52, 0.018), (-0.42, 0.60, 0.019), (-0.26, 0.54, 0.019), (-0.10, 0.58, 0.020), (0.06, 0.48, 0.019), (0.20, 0.46, 0.018), (0.34, 0.54, 0.018), (0.50, 0.64, 0.017))):
        c.add(lock((x * 0.8 + 0.12, -0.55, 0.80), crown, long, wide, 0.12, -0.50 + 0.10 * i, None, 0.2, 50 + i, end_lift=0.12), shade_of(colour, (1.12, 0.9, 1.2, 1.0, 1.15, 0.88, 1.1, 0.95, 1.1)[i]), 0.0035, 0.5, edge=0.004)
    for s in (-1, 1):                          # in front of the ears
        c.add(lock((s * 0.92, -0.30, 0.30), crown, 0.62, 0.017, 0.05, 0.12 * s, None, 0, 70 + s), shade_of(colour, 0.95), 0.003, 0.5)
    for i, x in enumerate((-0.35, 0.05, 0.4)):   # one that never lies down
        c.add(lock((x * 0.4, 0.35, 0.95), (0, -0.9, 0.6), 0.42, 0.018, 0.10, x, None, 0, 80 + i, end_lift=0.42), shade_of(colour, 1.1), 0.004, 0.5)
    c.painter = hair_painter
    return c


def bun(name, colour):
    """Combed back into a knot."""
    c = Clay(name)
    c.add(ball(SCALP, SCALP_R * 1.045), shade_of(colour, 0.72), 0, 0.55)
    c.cut((lambda x, y, z: np.maximum(y + 0.028, z - 0.086 + 0.9 * np.abs(x)), V(-0.2, -0.2, -0.2), V(0.2, 0.02, 0.1)), 0.004)
    c.cut((lambda x, y, z: np.maximum(z + 0.030, y - 0.030), V(-0.2, -0.2, -0.2), V(0.2, 0.05, 0)), 0.004)
    c.cut(half_space((0, 0.05, -0.055), (0, 0.1, -1)), 0.004)
    rng = np.random.default_rng(3)
    knot = V(0, 0.80, 0.62)
    for i in range(26):
        a = math.pi * (i + 0.5) / 26 * 2
        d = V(math.sin(a), -0.62 * math.cos(a) - 0.02, 0.60 * math.cos(a) + 0.30 if math.cos(a) > 0 else 0.50 * math.cos(a) + 0.22)
        if math.cos(a) < -0.2: d[1] = 0.55
        c.add(lock(d, -knot, 1.05 if math.cos(a) > -0.2 else 0.8, 0.0165, 0.075, 0.03 * rng.normal(), None, 0, i, flat=0.6), shade_of(colour, rng.uniform(0.85, 1.12)), 0.004, 0.5, edge=0.004)
    k = SCALP + knot / np.linalg.norm(knot) * SCALP_R * 1.30
    c.add(ball(k, 0.036), shade_of(colour, 0.8), 0.006, 0.5)
    for i in range(9):
        t = np.linspace(0, 1, 10); a0 = i * 0.70
        up = knot / np.linalg.norm(knot); u = np.cross(up, V(1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(up, u)
        pts = [k + (u * math.cos(a0 + q * 3.0) + w * math.sin(a0 + q * 3.0)) * 0.036 * math.sin(0.35 + q * 1.5) + up * 0.036 * math.cos(0.35 + q * 1.5) for q in t]
        c.add(tube(pts, [0.006] + [0.0125] * 8 + [0.006], 0.6, [(q - k) / np.linalg.norm(q - k) for q in pts], 0.12, 3), shade_of(colour, 0.9 + 0.2 * (i % 2)), 0.003, 0.5)
    c.painter = hair_painter
    return c


def beard(name, colour):
    c = Clay(name)
    rng = np.random.default_rng(5)
    for layer, (out, long, wide) in enumerate(((0.0, 0.085, 0.017), (0.012, 0.070, 0.0165), (0.022, 0.050, 0.015))):
        for i in range(13 - layer * 2):
            a = (i / (12 - layer * 2) - 0.5) * (2.6 - layer * 0.35)
            x, y = math.sin(a) * 0.082, -0.020 - math.cos(a) * 0.066
            z = -0.030 - 0.062 * math.cos(a) ** 1.0 + (0.012 if abs(a) > 1.0 else 0)
            o = V(math.sin(a), -math.cos(a), 0)
            p0 = V(x, y, z) + o * out * 0.4 + V(0, 0, 0.02 * layer * 0)
            down = long * (0.55 + 0.75 * math.cos(a)) * rng.uniform(0.9, 1.1)
            pts = [p0 + V(-x * 0.35 * q * q, 0, 0) + o * (0.012 * math.sin(q * 2.4) + out * 0.5) + V(rng.normal(0, 0.002), 0, -down * q) for q in np.linspace(0, 1, 7)]
            c.add(tube(pts, [wide * 0.75, wide, wide * 1.05, wide * 0.95, wide * 0.75, wide * 0.45, 0.002], 0.6, o, 0.14, 3), shade_of(colour, rng.uniform(0.8, 1.35)), 0.004, 0.6, edge=0.004)
    for s in (-1, 1):                          # moustache and the sides up to the ears
        pts = [V(s * q[0], q[1], q[2]) for q in ((0.002, -0.106, -0.052), (0.016, -0.108, -0.056), (0.032, -0.100, -0.066), (0.044, -0.088, -0.084), (0.050, -0.080, -0.100))]
        c.add(tube(pts, [0.006, 0.0095, 0.0100, 0.0075, 0.002], 0.75, (0, -1, 0.1), 0.14, 3), shade_of(colour, 1.25), 0.002, 0.6)
        pts = [V(s * q[0], q[1], q[2]) for q in ((0.097, -0.004, 0.020), (0.096, -0.014, -0.012), (0.088, -0.024, -0.044), (0.074, -0.042, -0.075))]
        c.add(tube(pts, [0.006, 0.012, 0.016, 0.018], 0.5, (s, -0.3, 0), 0.14, 3), shade_of(colour, 1.0), 0.004, 0.6)
    c.painter = lambda p, nor, hollow, colour_, paint: None
    return c


def straw_hat():
    c = Clay("Hat")
    straw = "#e3bd6a"
    tilt = lambda b: turned(b, (-10, 4, 0), (0, 0.02, 0.10))
    weave = lambda x, y, z: 0.0010 * np.sin(np.hypot(x, y - 0.02) * 900) + 0.0007 * np.sin(np.arctan2(y - 0.02, x) * 70)

    def brim(x, y, z):
        r = np.hypot(x, y - 0.02); a = np.arctan2(y - 0.02, x)
        h = 0.100 - 0.16 * np.maximum(r - 0.11, 0) + 0.010 * np.sin(a * 3 + 1) * np.clip((r - 0.1) / 0.1, 0, 1)
        return np.maximum(np.maximum(np.abs(z - h) - 0.0055, r - 0.215 - 0.004 * np.sin(a * 17)), 0.085 - r) * 0.8
    c.add(tilt((brim, V(-0.23, -0.21, 0.06), V(0.23, 0.25, 0.13))), straw, 0, 0.85)
    c.add(tilt(loft([(0.092, 0, 0.02, 0.121, 0.131), (0.135, 0, 0.02, 0.116, 0.125), (0.175, 0, 0.02, 0.098, 0.106), (0.192, 0, 0.02, 0.070, 0.076)])), straw, 0.006, 0.85)
    c.cut(tilt(loft([(0.05, 0, 0.02, 0.114, 0.124), (0.130, 0, 0.02, 0.110, 0.119), (0.168, 0, 0.02, 0.085, 0.093)])), 0.003, "#8a6a36")
    c.rough_up(weave)
    c.add(tilt(ring((0, 0.02, 0.112), 0.1215, 0.1315, 0.006, 0.0125)), "#c0503c", 0.002, 0.8)
    c.painter = lambda p, nor, hollow, colour, paint: None
    return c


def hair_painter(p, nor, hollow, colour, paint):
    """A band of light around the head, as painters do it."""
    z = p[:, 2] - SCALP[2]
    band = np.exp(-((z - 0.055 - 0.012 * np.sin(np.arctan2(p[:, 0], -p[:, 1]) * 9)) / 0.016) ** 2) * np.clip(1 - np.clip(hollow, 0, 1) * 2, 0, 1)
    colour += (colour * 1.1 + 0.02) * band[:, None] * 0.55
    colour *= (0.72 + 0.34 * np.clip((z + 0.09) / 0.18, 0, 1))[:, None]


def placed(clay, at, scale=1.0):
    """The same sculpture at its place on the body."""
    at = V(*at)
    out = Clay(clay.name)
    for what, (f, lo, hi), soft, *rest in clay.steps:
        g = lambda x, y, z, f=f: f((x - at[0]) / scale, (y - at[1]) / scale, (z - at[2]) / scale) * scale
        if len(rest) and rest[-2]:
            rest[-2] = rest[-2] * scale
        out.steps.append((what, (g, np.maximum(lo, -9) * scale + at, np.minimum(hi, 9) * scale + at), soft * scale if what != "paint" else soft, *rest))
    if hasattr(clay, "painter"):
        old = clay.painter
        out.painter = lambda p, *a: old((p - at) / scale, *a)
    return out


if __name__ == "__main__":
    begin()
    h, t = head("Face"), tousled("Hair", "#a8482a")
    a, b = h.fine(0.0018, h.painter), t.fine(0.0018, t.painter)
    m = fine_material("skin")
    m.node_tree.links.new(m.node_tree.nodes[m["colour"]].outputs[0], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    for o in (a, b):
        o.data.materials.append(m)
    e = eyeballs("Eyes", V(0, 0, 0), 1.0, eye_material("Eye"))
    print("FINE", len(a.data.vertices), len(b.data.vertices))
    picture(sys.argv[-1], [a, b, e], [(0, 0.02, (0, 0, 0.0), 0.75), (35, 0.05, (0, 0, 0.0), 0.75), (90, 0.03, (0, 0, 0.0), 0.75), (180, 0.10, (0, 0, 0.0), 0.75)], (640, 760), 70)
