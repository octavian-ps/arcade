"""Rocks, the old abbey, the great tree and what stands in the wood. blender -b --factory-startup -P stones.py -- FOLDER [NAMES...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from carpentry import *
GREY = ["#8c8a92", "#7c7c88", "#9a9490", "#858994", "#a19a90"]


def mossy(much=0.8, dark=1.0, low=0.0):
    """Moss lies on top of everything, dirt climbs up from below."""
    def painter(p, nor, hollow, colour, paint):
        k = np.clip((nor[:, 2] - 0.45) * 2.6 + noise(p[:, 0], p[:, 1], p[:, 2], 0.45, 3, 5) * 1.3, 0, 1) * much
        k = k * (paint[:, 5] < 0.5)
        green = np.array(rgb("#6f7f3e")) * (1 + 0.5 * noise(p[:, 0], p[:, 1], p[:, 2], 0.05, 2, 6))[:, None]
        colour[:] = colour * (1 - k[:, None]) + green * k[:, None]
        colour *= (dark * (1 - low * np.clip(1 - p[:, 2] / 0.8, 0, 1)))[:, None]
    return painter


def chipped(seed=0, fine_=0.010, big=0.035, size=0.35):
    return lambda x, y, z: noise(x, y, z, size, 2, seed) * big + noise(x, y, z, 0.07, 2, seed + 1) * fine_


def block(c, at, size, rng, turn_=0, tilt=0.6, colour=None, soft=0.035):
    b = box((0, 0, 0), V(*size) / 2 * rng.uniform(0.97, 1.0, 3), soft)
    b = turned(b, (rng.normal(0, tilt), rng.normal(0, tilt), turn_ + rng.normal(0, tilt)))
    k = rng.uniform(0.86, 1.14)
    c.add(moved(b, V(*at) + rng.normal(0, 0.008, 3)), tuple(np.array(rgb(colour or GREY[int(rng.integers(len(GREY)))])) * k), 0.006, 0.88)


def stone_model(folder, name, clay, tris, cell, size=1024, painter=None, extra=(), kind="stone", reach=0.05, ao=0.6):
    f = clay.fine(cell, painter or mossy())
    l = light(f, tris)
    bake("Stone", [(f, l)], size, kind, reach, ao_far=ao, shade=0.95)
    bpy.data.objects.remove(f)
    ship(folder, name, [l, *extra])


def rock(seed, size, tall):
    c = Clay("Rock"); rng = np.random.default_rng(seed)
    c.add(ball((0, 0, tall * 0.25), (size * 0.8, size * 0.7, tall * 0.7)), GREY[seed % 5], 0, 0.9)
    for i in range(4): c.add(ball((rng.uniform(-0.5, 0.5) * size, rng.uniform(-0.45, 0.45) * size, tall * rng.uniform(0.05, 0.35)), (size * rng.uniform(0.35, 0.6), size * rng.uniform(0.3, 0.5), tall * rng.uniform(0.3, 0.6))), GREY[(seed + i) % 5], 0.12 * size, 0.9, edge=0.1)
    for i in range(26):                            # flat faces, as if it had been split
        d = rng.normal(0, 1, 3); d[2] = abs(d[2]) * 0.7; d /= np.linalg.norm(d)
        far = (size * 0.80 * math.hypot(d[0], d[1] * 0.9) + tall * 0.72 * d[2]) * rng.uniform(0.72, 0.93)
        c.cut(half_space(V(0, 0, tall * 0.2) + d * far, d), 0.018 * size)
    c.cut(half_space((0, 0, -0.35), (0, 0, -1)), 0.01)
    c.rough_up(lambda x, y, z: noise(x, y, z * 1.3, 0.5 * size, 3, seed) * 0.045 * size + noise(x, y, z, 0.10, 2, seed) * 0.012)
    return c


def rocks(folder, name, seed, size, tall, tris, cell):
    stone_model(folder, name, rock(seed, size, tall), tris, cell, 1024, mossy(0.85, 1.0, 0.35), reach=0.08 * size, ao=0.8 * size)


def arch_blocks(c, x, z0, r, deep, y, rng, n=9, wide=0.42, point=0.35):
    """A pointed arch over the opening from -x to x."""
    for s in (-1, 1):
        R = x * (1 + point); cx = -s * (R - x)
        a1 = math.acos(np.clip((R - x) / R, -1, 1))
        for i in range(n):
            a = a1 * (i + 0.5) / n; w = R * a1 / n
            at = V(cx + s * math.cos(a) * (R + wide / 2), y, z0 + math.sin(a) * (R + wide / 2))
            b = turned(box((0, 0, 0), (wide / 2 * rng.uniform(0.95, 1.08), deep / 2 * rng.uniform(0.96, 1.03), w * 0.56), 0.035), (0, -s * math.degrees(a), 0))
            c.add(moved(b, at), tuple(np.array(rgb(GREY[int(rng.integers(5))])) * rng.uniform(0.9, 1.15)), 0.006, 0.88)


def gate(folder):
    """The front of the abbey in the rock."""
    c = Clay("Gate"); rng = np.random.default_rng(4)
    for s in (-1, 1):
        z = 0.0
        for i in range(9):
            h = rng.uniform(0.42, 0.58)
            for x, w in ((1.95, 0.95), (2.85, 0.90)) if i % 2 else ((2.15, 1.30), (3.02, 0.55)): block(c, (s * x, 0, z + h / 2), (w, 1.25 if x < 2.5 else 1.0, h - 0.015), rng)
            z += h
        for i in range(5): block(c, (s * 3.55, 0.05, 0.4 + i * 0.75), (0.75 - 0.05 * i, 1.7 - 0.24 * i, 0.74), rng)
        for i in range(4): block(c, (s * (3.45 - 0.45 * i), 0.05, 4.65 + 0.42 * i), (1.0, 1.0, 0.42), rng)
        c.add(tube([(s * 1.62, -0.62, 0.0), (s * 1.62, -0.62, 2.9)], 0.15), GREY[2], 0.004, 0.85); block(c, (s * 1.62, -0.62, 3.0), (0.45, 0.45, 0.26), rng, 0, 0.3); block(c, (s * 1.62, -0.62, 0.14), (0.48, 0.48, 0.30), rng, 0, 0.3)
    arch_blocks(c, 1.50, 3.05, 1.0, 1.15, 0, rng, 7, 0.55); arch_blocks(c, 2.05, 3.10, 1.0, 0.95, 0.25, rng, 8, 0.50)
    for i in range(7):
        w = 2.9 - 0.38 * i
        for j in range(2 if i < 5 else 1): block(c, ((j - 0.5) * w * 0.9 if i < 5 else 0, 0.1, 5.45 + 0.34 * i), (w * 0.9 if i < 5 else w * 0.9, 0.85, 0.34), rng)
    # a lantern cut into the stone above the door
    for a in np.linspace(0, 2 * math.pi, 20, endpoint=False): c.add(ball((0.42 * math.cos(a), -0.36, 6.15 + 0.42 * math.sin(a)), 0.085), "#b0a890", 0.03, 0.8, tag=1)
    c.add(turned(box((0, -0.36, 6.15), (0.16, 0.07, 0.16), 0.02), (0, 45, 0), (0, -0.36, 6.15)), "#c8b890", 0.01, 0.8, tag=1)
    c.add(turned(box((0, 0.62, 6.0), (0.03, 0.03, 0.03), 0.01), (0, 0, 0)), GREY[0], 0.0)
    for i, x in enumerate((-1.35, -0.45, 0.45, 1.35)): block(c, (x, -0.55, 0.05), (0.92, 1.4, 0.22), rng, 0, 0.8)
    c.rough_up(chipped(3))
    stone_model(folder, "gate", c, 14000, 0.024, 2048, mossy(0.85, 1.0, 0.3), reach=0.06, ao=0.9)


def column(folder, name="column", tall=5.2, broken=False):
    c = Clay("Column"); rng = np.random.default_rng(11 + broken)
    block(c, (0, 0, 0.17), (1.30, 1.30, 0.36), rng, 0, 0.3); block(c, (0, 0, 0.45), (1.08, 1.08, 0.24), rng, 0, 0.3)
    n = 5 if not broken else 3; h = (tall - 1.35) / 5
    for i in range(n):
        z = 0.58 + h * i
        for a in np.arange(8) * math.pi / 4:      # a bundle of eight shafts
            c.add(tube([(0.25 * math.cos(a), 0.25 * math.sin(a), z + 0.02), (0.25 * math.cos(a), 0.25 * math.sin(a), z + h - 0.02)], 0.145), GREY[(i * 2) % 5], 0.02, 0.85)
        c.add(box((0, 0, z + h / 2), (0.25, 0.25, h / 2 - 0.02), 0.05), GREY[(i * 2) % 5], 0.02, 0.85)
        c.add(ring((0, 0, z + h), 0.385, 0.385, 0.03, 0.035), GREY[2], 0.006, 0.85) if i < n - 1 else None
    if broken: c.cut(turned(half_space((0, 0, 0.58 + h * 2.35), (0.25, 0.1, 1)), (0, 0, 0)), 0.05); c.rough_up(lambda x, y, z: np.where(z > 1.8, noise(x, y, z, 0.22, 2, 9) * 0.10, 0))
    else:
        z = 0.58 + h * n
        for i, (w, q) in enumerate(((0.95, 0.20), (1.15, 0.20), (1.38, 0.24))): block(c, (0, 0, z + 0.1 + i * 0.21), (w, w, q), rng, 0, 0.25)
    c.rough_up(chipped(8, 0.008, 0.022, 0.3))
    stone_model(folder, name, c, 4200 if not broken else 3200, 0.018, 1024, mossy(0.7, 1.0, 0.4), reach=0.045, ao=0.5)


def bay(folder):
    """A piece of wall, 4 metres wide, with a tall window."""
    c = Clay("Bay"); rng = np.random.default_rng(21)
    z = 0.0
    for r in range(13):
        h = 0.46; x = -2.0 + (0.0 if r % 2 else -0.0)
        ws = [0.95, 1.05, 1.0, 1.0] if r % 2 else [0.5, 1.0, 1.05, 0.95, 0.5]
        for w in ws:
            mid = x + w / 2
            open_ = abs(mid) < 0.95 + w * 0.0 and 1.6 < z + h / 2 < 5.1 - max(0, abs(mid)) * 0.9
            if not open_: block(c, (mid, 0, z + h / 2), (w - 0.012, 0.70, h - 0.012), rng, 0, 0.35)
            x += w
        z += h
    c.cut(box((0, 0, 2.9), (0.72, 1.0, 1.35), 0.02), 0.01)
    c.cut((lambda x, y, z: np.maximum(np.maximum(np.hypot(np.abs(x) + 0.60, z - 4.2) - 1.32, 4.2 - z), np.abs(y) - 1), V(-0.8, -1, 4.2), V(0.8, 1, 5.5)), 0.01)
    arch_blocks(c, 0.72, 4.2, 1.0, 0.82, 0, rng, 6, 0.26, 0.83)
    for x in (-0.72, 0.72):
        for i in range(6): block(c, (x * 1.17, 0, 1.60 + (i + 0.5) * 0.44), (0.26, 0.82, 0.43), rng, 0, 0.3)
    block(c, (0, -0.04, 1.50), (1.95, 0.95, 0.18), rng, 0, 0.3)
    c.add(tube([(0, 0, 1.5), (0, 0, 4.35)], 0.065), "#a39c94", 0.005, 0.85)
    for s in (-1, 1): c.add(tube([(0, 0, 4.0), (s * 0.12, 0, 4.42), (s * 0.36, 0, 4.72), (s * 0.45, 0, 4.85)], 0.055), "#a39c94", 0.01, 0.85); c.add(tube([(s * 0.72, 0, 4.0), (s * 0.60, 0, 4.42), (s * 0.36, 0, 4.72)], 0.055), "#a39c94", 0.01, 0.85)
    block(c, (0, 0, 6.05), (4.05, 0.95, 0.16), rng, 0, 0.1)
    c.rough_up(chipped(13, 0.008, 0.024))
    stone_model(folder, "bay", c, 7500, 0.022, 2048, mossy(0.7, 1.0, 0.4), reach=0.05, ao=0.7)


def broken_wall(folder):
    c = Clay("Broken"); rng = np.random.default_rng(31); z = 0
    for r in range(8):
        h = 0.46; x = -2.0
        for w in ([0.95, 1.05, 1.0, 1.0] if r % 2 else [0.5, 1.0, 1.05, 0.95, 0.5]):
            if z < 1.3 + 1.9 * math.exp(-((x + w / 2 + 1.2) / 1.1) ** 2) + rng.uniform(-0.2, 0.3): block(c, (x + w / 2, 0, z + h / 2), (w - 0.012, 0.70, h - 0.012), rng, 0, 0.8)
            x += w
        z += h
    for i in range(7): block(c, (rng.uniform(-2, 2.2), rng.choice([-1, 1]) * rng.uniform(0.6, 1.1), 0.14), rng.uniform(0.25, 0.62, 3), rng, rng.uniform(0, 90), 14)
    c.rough_up(chipped(23, 0.010, 0.040))
    stone_model(folder, "broken", c, 4200, 0.022, 1024, mossy(0.9, 1.0, 0.35), reach=0.05, ao=0.6)


def slabs(folder):
    """A floor, 4 by 4 metres. Every edge fits to every other."""
    c = Clay("Slabs"); rng = np.random.default_rng(41)
    c.add(box((0, 0, -0.16), (2.0, 2.0, 0.10), 0.0), "#3e3a42", 0, 0.95)
    y = -2.0
    for r, h in enumerate((0.8, 0.95, 0.75, 0.8, 0.7)):
        x = -2.0
        for w in ([1.1, 0.8, 1.2, 0.9] if r % 2 else [0.7, 1.2, 0.9, 1.2]):
            b = turned(box((0, 0, 0), (w / 2 - 0.012, h / 2 - 0.012, 0.12), 0.022), (rng.normal(0, 0.45), rng.normal(0, 0.45), 0))
            c.add(moved(b, (x + w / 2, y + h / 2, -0.12 + rng.normal(0, 0.008))), tuple(np.array(rgb(GREY[int(rng.integers(5))])) * rng.uniform(0.82, 1.1)), 0.0, 0.7); x += w
        y += h
    c.rough_up(lambda x, y, z: noise(x, y, z, 0.4, 2, 5) * 0.012 * np.clip((2 - np.abs(x)) * 5, 0, 1) * np.clip((2 - np.abs(y)) * 5, 0, 1) + noise(x, y, z, 0.05, 2, 6) * 0.004)
    f = c.fine(0.016, mossy(0.0, 0.9))
    # flat, so that nobody stumbles: the stones are only in the picture
    b = Build(); m = bpy.data.materials.new("x"); m["metres"] = 4.0
    b.face([(-2, -2, 0), (2, -2, 0), (2, 2, 0), (-2, 2, 0)], [(0, 0), (1, 0), (1, 1), (0, 1)], m); l = b.object("Slabs")
    n = 2048
    keep = globals()["unfold_"] if "unfold_" in globals() else None
    import clay
    was = clay.unfold; clay.unfold = lambda lows, margin=0: None
    bake("Slabs", [(f, l)], 1024, "stone", 0.30, ao_far=0.25, shade=0.95)
    clay.unfold = was
    bpy.data.objects.remove(f)
    ship(folder, "slabs", [l])


def altar(folder):
    """The bowl of the First Flame."""
    c = Clay("Altar"); rng = np.random.default_rng(51)
    for i, (r, z, h) in enumerate(((1.75, 0.0, 0.24), (1.35, 0.24, 0.24), (0.95, 0.48, 0.24))):
        n = 10
        for k in range(n):
            a = 2 * math.pi * (k + 0.5 * (i % 2)) / n; block(c, (math.cos(a) * (r - 0.35), math.sin(a) * (r - 0.35), z + h / 2), (0.72, 2 * math.pi * r / n * 0.98, h), rng, math.degrees(a), 0.5)
        c.add(loft([(z, 0, 0, r - 0.45, r - 0.45), (z + h - 0.03, 0, 0, r - 0.45, r - 0.45)]), GREY[1], 0, 0.88)
    c.add(loft([(0.70, 0, 0, 0.42, 0.42), (0.95, 0, 0, 0.26, 0.26), (1.25, 0, 0, 0.24, 0.24), (1.42, 0, 0, 0.42, 0.42), (1.62, 0, 0, 0.70, 0.70), (1.74, 0, 0, 0.74, 0.74)]), "#a59c8c", 0.02, 0.8)
    c.cut(ball((0, 0, 1.82), (0.62, 0.62, 0.32)), 0.02, "#2c2622")
    for a in np.arange(8) * math.pi / 4: c.add(ball((0.72 * math.cos(a), 0.72 * math.sin(a), 1.68), 0.075), "#c9a45a", 0.01, 0.5, tag=1)
    c.rough_up(chipped(33, 0.007, 0.016))
    stone_model(folder, "altar", c, 5200, 0.016, 1024, mossy(0.5, 1.0, 0.3), reach=0.04, ao=0.4)


def shrine(folder):
    """Where one rests: a standing stone with a niche and a small light in it."""
    c = Clay("Shrine"); rng = np.random.default_rng(61)
    block(c, (0, 0, 0.12), (1.25, 1.0, 0.30), rng, 0, 0.6); block(c, (0, 0.02, 0.38), (0.98, 0.78, 0.26), rng, 0, 0.6)
    c.add(loft([(0.45, 0, 0.03, 0.40, 0.28), (1.2, 0, 0.03, 0.36, 0.25), (1.62, 0, 0.03, 0.27, 0.21), (1.82, 0, 0.03, 0.10, 0.10)]), "#98949a", 0.02, 0.88)
    c.cut(tube([(0, -0.24, 0.95), (0, -0.24, 1.25)], 0.17), 0.02, "#6a6068")
    c.add(ring((0, -0.10, 0.84), 0.20, 0.17, 0.03, 0.035), "#c9a45a", 0.008, 0.5, 0.0, tag=1)
    for a in np.linspace(0.3, math.pi - 0.3, 7): c.add(ball((math.cos(a) * 0.235, -0.225, 1.25 + math.sin(a) * 0.235), 0.030), "#c9a45a", 0.008, 0.5, tag=1)
    c.rough_up(chipped(43, 0.007, 0.020))
    b = Build(2); import village; b.round([(0, -0.20, 0.86 + z) for z in (0.0, 0.05, 0.12, 0.20, 0.27, 0.33)], [0.02, 0.055, 0.065, 0.045, 0.020, 0.003], shiny("vale_flame", "#ffb347", 12.0), 10)
    stone_model(folder, "shrine", c, 3000, 0.012, 1024, mossy(0.8, 1.0, 0.35), [b.object("f")], reach=0.03, ao=0.35)


def candles(folder):
    c = Clay("Candles"); rng = np.random.default_rng(71); fl = Build(3); m = shiny("vale_flame", "#ffb347", 12.0); m["metres"] = 1.0
    for i in range(9):
        a, r = rng.uniform(0, 6.28), 0.34 * math.sqrt(i / 9); x, y = math.cos(a + i * 2.4) * r, math.sin(a + i * 2.4) * r
        h = (0.46 - r * 0.7) * rng.uniform(0.7, 1.15); w = rng.uniform(0.045, 0.065)
        c.add(tube([(x, y, 0), (x, y, h)], w), "#ead9b8", 0.012, 0.42); c.cut(ball((x, y, h + w), w * 0.8), 0.008, "#f7d79a")
        for k in range(4):
            b = rng.uniform(0, 6.28); z = np.linspace(h + w * 0.4, h * rng.uniform(0.3, 0.75), 4); c.add(tube([(x + math.cos(b) * w * 0.98, y + math.sin(b) * w * 0.98, q) for q in z], [0.009, 0.010, 0.011, 0.015]), "#f3e6c9", 0.008, 0.4)
        fl.round([(x, y, h + w * 0.3 + q) for q in (0, 0.02, 0.05, 0.085, 0.12)], [0.006, 0.019, 0.023, 0.012, 0.001], m, 7)
    c.add(ball((0, 0, 0.0), (0.42, 0.42, 0.035)), "#dccaa8", 0.02, 0.45); c.cut(half_space((0, 0, 0), (0, 0, -1)), 0)
    f = c.fine(0.006, lambda p, n, h, colour, paint: colour.__imul__((0.65 + 0.5 * np.clip(p[:, 2] / 0.4, 0, 1))[:, None])); l = light(f, 2600); bake("Wax", [(f, l)], 512, "wax", 0.015, ao_far=0.15); bpy.data.objects.remove(f)
    ship(folder, "candles", [l, fl.object("f")])


def bark_tube(c, pts, r, colour="#6e5040"): c.add(tube(pts, r), colour, 0.12, 0.92, edge=0.08)


def leaf_picture(name, colours, seed=0, n=512, count=46, long=0.17):
    """A bunch of painted leaves on nothing."""
    rng = np.random.default_rng(seed); y, x = np.mgrid[0:n, 0:n] / n * 2 - 1
    c, a, deep = np.zeros((n, n, 3)) + np.array(rgb(colours[0])), np.zeros((n, n)), np.zeros((n, n))
    nor = np.zeros((n, n, 3)) + [0, 0, 1.0]
    for i in range(count):
        t = i / count; w = rng.uniform(0, 6.28); r = 0.78 * math.sqrt(1 - t) * rng.uniform(0.75, 1.0)
        px, py = math.cos(w) * r, math.sin(w) * r; d = math.atan2(py, px) + rng.normal(0, 0.5)
        u, v = (x - px) * math.cos(d) + (y - py) * math.sin(d), -(x - px) * math.sin(d) + (y - py) * math.cos(d)
        L = long * rng.uniform(0.8, 1.2); q = np.clip(u / L * 0.5 + 0.5, 0, 1); wide = L * 0.52 * np.sin(math.pi * q ** 0.8) ** 0.85
        on = (np.abs(v) < wide) & (np.abs(u) < L)
        k = np.array(rgb(colours[int(rng.integers(len(colours)))])) * (0.55 + 0.65 * t) * rng.uniform(0.85, 1.15)
        s = 1 + 0.35 * np.clip(v / np.maximum(wide, 1e-6), -1, 1) - 0.5 * np.exp(-(v / 0.006) ** 2) * 0.5 + 0.2 * q
        shadow = (np.abs(v + 0.012) < wide * 1.25) & (np.abs(u + 0.01) < L * 1.12) & ~on; c[shadow] *= 0.72
        c[on] = (k * s[:, :, None])[on]; a[on] = 1
        nx = np.clip(v / np.maximum(wide, 1e-6), -1, 1) * 0.35; nor[on] = np.dstack([-math.sin(d) * nx, math.cos(d) * nx, np.ones_like(nx)])[on]
    nor /= np.linalg.norm(nor, axis=2, keepdims=True)
    c = (c * 0.85 + c.dot([0.2126, 0.7152, 0.0722])[:, :, None] * 0.15)
    m = bpy.data.materials.new(name); m.use_nodes = True
    finish(m, name, np.dstack([to_srgb(c), a]), nor * 0.5 + 0.5, np.dstack([np.full((n, n), 0.75), np.zeros((n, n)), np.zeros((n, n))]))
    m.use_backface_culling = False; m["metres"] = 1.0
    return m


def cards(clumps, mat, count, size, seed=0):
    """Leaves on balls: small sheets that look outwards and are lit as if the ball were smooth."""
    rng = np.random.default_rng(seed); v, f, uv, nn = [], [], [], []
    for (c, r) in clumps:
        c, r = V(*c), np.broadcast_to(np.array(r, float), 3)
        n = int(count * r.mean() ** 2)
        for i in range(n):
            z = 1 - 2 * (i + 0.5) / n * 0.86; a = i * 2.39996; d = V(math.cos(a) * math.sqrt(1 - z * z), math.sin(a) * math.sqrt(1 - z * z), z)
            p = c + d * r * rng.uniform(0.72, 1.03)
            o = d + rng.normal(0, 0.38, 3); o /= np.linalg.norm(o); u = np.cross(o, rng.normal(0, 1, 3)); u /= np.linalg.norm(u); w = np.cross(o, u); s = size * rng.uniform(0.75, 1.2)
            k = len(v); v += [p + (-u - w) * s / 2, p + (u - w) * s / 2, p + (u + w) * s / 2, p + (-u + w) * s / 2]; f.append((k, k + 1, k + 2, k + 3)); uv += [(0, 0), (1, 0), (1, 1), (0, 1)]
            nn += [d * 0.8 + V(0, 0, 0.25)] * 4
    me = bpy.data.meshes.new("leaves"); me.from_pydata([tuple(p) for p in v], [], f); me.uv_layers.new(name="UVMap").uv.foreach_set("vector", np.array(uv, np.float32).ravel()); me.materials.append(mat)
    me.polygons.foreach_set("use_smooth", np.ones(len(f), bool)); me.normals_split_custom_set([tuple(q / np.linalg.norm(q)) for q in nn]); me.update()
    o = bpy.data.objects.new("leaves", me); bpy.context.scene.collection.objects.link(o)
    return o


def great_tree(folder):
    c = Clay("Bark"); rng = np.random.default_rng(3)
    bark_tube(c, [(0, 0, -0.3), (0.05, 0, 0.9), (0.18, 0.05, 2.2), (0.10, 0.10, 3.6), (0.0, 0.05, 4.8)], [0.72, 0.56, 0.47, 0.42, 0.30])
    for i in range(7):
        a = 2 * math.pi * i / 7 + rng.uniform(-0.2, 0.2); d = V(math.cos(a), math.sin(a), 0); L = rng.uniform(1.3, 2.1)
        bark_tube(c, [d * 0.25 + V(0, 0, 0.75), d * 0.65 + V(0, 0, 0.28), d * L * 0.75 + V(0, 0, 0.02), d * L + V(0, 0, -0.18)], [0.30, 0.22, 0.13, 0.05])
    clumps = [((0, 0, 7.0), (2.0, 2.0, 1.4))]
    for i, (a, z, L, up) in enumerate(((0.3, 3.1, 3.3, 1.7), (1.5, 3.7, 2.9, 2.1), (2.6, 3.0, 3.4, 1.8), (3.7, 3.6, 3.0, 2.0), (4.6, 2.9, 3.5, 1.7), (5.6, 3.9, 2.7, 2.2))):
        d = V(math.cos(a), math.sin(a), 0); s = V(0.1, 0.07, z)
        bark_tube(c, [s, s + d * L * 0.35 + V(0, 0, up * 0.25), s + d * L * 0.7 + V(0, 0, up * 0.65), s + d * L + V(0, 0, up)], [0.27, 0.20, 0.14, 0.06])
        for q in (-1, 1):
            e = V(-d[1], d[0], 0) * q; m_ = s + d * L * 0.6 + V(0, 0, up * 0.52); bark_tube(c, [m_, m_ + e * 0.8 + d * 0.3 + V(0, 0, 0.5), m_ + e * 1.4 + d * 0.5 + V(0, 0, 1.1)], [0.12, 0.08, 0.04])
        clumps.append((s + d * L * 0.95 + V(0, 0, up + 0.35), (1.55, 1.55, 1.05))); clumps.append((s + d * L * 0.55 + V(0, 0, up + 1.15), (1.35, 1.35, 1.0)))
    c.rough_up(lambda x, y, z: 0.035 * np.sin(np.arctan2(y, x) * 9 + 3 * noise(x, y, z, 0.8, 2, 1)) * np.clip(1.2 - np.hypot(x, y), 0, 1) + noise(x, y, z * 0.35, 0.16, 2, 2) * 0.05)
    f = c.fine(0.030, mossy(0.55, 1.0, 0.25)); l = light(f, 5200); bake("Bark", [(f, l)], 1024, "bark", 0.08, ao_far=0.7); bpy.data.objects.remove(f)
    leaves = leaf_picture("Leaves", ["#e08a2c", "#f0a83a", "#d56a28", "#f3bf4c", "#c8532a"], 5)
    ship(folder, "great_tree", [l, cards(clumps, leaves, 62, 0.95, 4)])


def reeds(folder):
    b = Build(5); g = painted("reed", mixed("#5d7040", "#8c9450", np.mgrid[0:N, 0:N][0] / N), 0.001 * tile_noise(8, 3, 2, 20), 1.0, 0.8, 0.3); br = painted("tail", mixed("#5b3a26", "#7a5232", np.clip(0.5 + tile_noise(40, 2, 2), 0, 1)), 0.003 * tile_noise(90, 3, 1), 1.0, 0.9, 0.3); g["metres"] = br["metres"] = 1.0
    g.use_backface_culling = False
    for i in range(30):
        a, r = b.rng.uniform(0, 6.28), 0.55 * math.sqrt(b.rng.random()); p = V(math.cos(a) * r, math.sin(a) * r, -0.4); h = b.rng.uniform(1.1, 2.0); l = V(*b.rng.normal(0, 0.16, 2), 0) * h; s = V(math.cos(a * 3), math.sin(a * 3), 0) * 0.022
        q = [p, p + l * 0.2 + V(0, 0, h * 0.5), p + l * 0.6 + V(0, 0, h * 0.85), p + l * 1.1 + V(0, 0, h)]
        for k in range(3): w0, w1 = 1 - k * 0.3, 0.7 - k * 0.33; b.quad(q[k] - s * w0, q[k] + s * w0, q[k + 1] + s * w1, q[k + 1] - s * w1, g, [(0.4, k / 3), (0.6, k / 3), (0.6, k / 3 + 0.33), (0.4, k / 3 + 0.33)])
        if i % 4 == 0: t = p + V(0, 0, h + 0.1); b.round([p, t], [0.010, 0.007], g, 5); b.round([t, t + V(0, 0, 0.02), t + V(0, 0, 0.2), t + V(0, 0, 0.22)], [0.008, 0.028, 0.028, 0.006], br, 7)
    ship(folder, "reeds", [b.object("reeds")])


def sword(folder, name, blade, gold, gem, wide=1.0):
    """Grip in the zero point, the blade looks up."""
    c = Clay("Sword")
    prof = lambda z: np.interp(z, [0.09, 0.14, 0.45, 0.70, 0.80], [0.026 * wide, 0.030 * wide, 0.026 * wide, 0.024 * wide, 0.001])
    c.add((lambda x, y, z: np.maximum(np.maximum((np.abs(x) + np.abs(y) * 3.4 - prof(z)) * 0.28, 0.08 - z), z - 0.80), V(-0.05, -0.02, 0.08), V(0.05, 0.02, 0.80)), blade, 0, 0.22, 0.95)
    c.paint((lambda x, y, z: np.maximum(np.abs(x) - 0.0045, z - 0.62), V(-0.01, -0.03, 0.1), V(0.01, 0.03, 0.62)), gold, 0.002, 0.3, 0.9)
    c.add(tube([(-0.115, 0, 0.115), (-0.06, 0, 0.085), (0, 0, 0.080), (0.06, 0, 0.085), (0.115, 0, 0.115)], [0.012, 0.014, 0.019, 0.014, 0.012]), gold, 0.004, 0.3, 0.95)
    for s in (-1, 1): c.add(ball((s * 0.118, 0, 0.120), 0.017), gold, 0.003, 0.3, 0.95)
    c.add(tube([(0, 0, -0.085), (0, 0, 0.07)], 0.0155), "#5a3524", 0.0, 0.75)
    c.rough_up(lambda x, y, z: np.where(np.abs(z + 0.008) < 0.075, 0.0016 * np.sin(z * 420 + np.arctan2(y, x)), 0))
    c.add(ball((0, 0, -0.105), 0.025), gold, 0.004, 0.3, 0.95)
    f = c.fine(0.0022); l = light(f, 1800); bake("Steel", [(f, l)], 512, "none", 0.006, ao_far=0.04); bpy.data.objects.remove(f)
    o = [l]
    if gem: b = Build(1); m = shiny("Gem", gem, 5.0); m["metres"] = 1.0; b.round([(0, y, 0.083) for y in (-0.026, -0.018, 0.018, 0.026)], [0.004, 0.013, 0.013, 0.004], m, 8); o.append(b.object("g"))
    ship(folder, name, o)


ALL = dict(rock1=lambda f: rocks(f, "rock1", 3, 0.9, 1.0, 900, 0.022), rock2=lambda f: rocks(f, "rock2", 7, 1.4, 2.2, 1300, 0.032), rock3=lambda f: rocks(f, "rock3", 12, 3.4, 5.5, 2600, 0.075),
           gate=gate, column=column, stump=lambda f: column(f, "stump", 5.2, True), bay=bay, broken=broken_wall, slabs=slabs, altar=altar, shrine=shrine, candles=candles, great_tree=great_tree, reeds=reeds,
           sword=lambda f: sword(f, "sword", "#c9ced6", "#b98a45", None), dawn=lambda f: sword(f, "dawn", "#ffe2a8", "#e0a640", "#ffb347", 1.2))

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(a[0], exist_ok=True)
    for n in a[1:] or ALL:
        begin(); ALL[n](a[0])
