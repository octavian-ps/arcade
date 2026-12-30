"""The village, the ruin and everything that stands around. blender -b --factory-startup -P village.py -- FOLDER [NAMES...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from carpentry import *
M = {}


def window(b, at, out, w=0.8, h=1.1, shutters=True, sill=True):
    """at: middle, out: direction it looks in (flat)."""
    a, o = V(*at), V(*out); s = np.cross(V(0, 0, 1), o)
    p = lambda x, y, z: a + s * x + V(0, 0, z) + o * y
    b.quad(p(-w / 2, 0.02, -h / 2), p(w / 2, 0.02, -h / 2), p(w / 2, 0.02, h / 2), p(-w / 2, 0.02, h / 2), M["window"], [(0, 0), (1, 0), (1, 1), (0, 1)])
    for x in (-1, 1): b.beam(p(x * (w / 2 + 0.03), 0.05, -h / 2 - 0.05), p(x * (w / 2 + 0.03), 0.05, h / 2 + 0.05), 0.11, 0.12, M["beam"], o)
    b.beam(p(-w / 2 - 0.12, 0.06, h / 2 + 0.06), p(w / 2 + 0.12, 0.06, h / 2 + 0.06), 0.14, 0.14, M["beam"], o)
    if sill: b.beam(p(-w / 2 - 0.16, 0.10, -h / 2 - 0.06), p(w / 2 + 0.16, 0.10, -h / 2 - 0.06), 0.10, 0.24, M["beam"], o)
    b.beam(p(0, 0.035, -h / 2), p(0, 0.035, h / 2), 0.05, 0.05, M["beam"], o, 0.006)
    if shutters:
        for x in (-1, 1):
            q = lambda u, z, y=0.06: p(x * (w / 2 + 0.09 + u), y + u * 0.12, z)
            for i in range(3): b.beam(q(0.06 + i * 0.125, -h / 2 + 0.02), q(0.06 + i * 0.125, h / 2 - 0.02), 0.118, 0.035, M["board2"], o, 0.008, 0.002, 1)
            for z in (-h * 0.3, h * 0.3): b.beam(q(0.0, z, 0.095), q(0.37, z, 0.095), 0.07, 0.03, M["beam"], o, 0.006, 0.0, 1)


def door(b, at, out, w=1.0, h=2.05):
    a, o = V(*at), V(*out); s = np.cross(V(0, 0, 1), o); p = lambda x, y, z: a + s * x + V(0, 0, z) + o * y
    n = 5
    for i in range(n): b.beam(p((i + 0.5) / n * w - w / 2, 0.02, 0.0), p((i + 0.5) / n * w - w / 2, 0.02, h - 0.10 * abs(i - 2)), w / n * 0.96, 0.07, M["board"], o, 0.01, 0.0, 1)
    for x in (-1, 1): b.beam(p(x * (w / 2 + 0.08), 0.05, -0.05), p(x * (w / 2 + 0.08), 0.05, h + 0.05), 0.18, 0.17, M["beam"], o, 0.02)
    b.beam(p(-w / 2 - 0.25, 0.06, h + 0.10), p(w / 2 + 0.25, 0.06, h + 0.10), 0.20, 0.20, M["beam"], o, 0.025)
    for z in (0.45, h - 0.5): b.beam(p(-w / 2 + 0.02, 0.07, z), p(w / 2 - 0.15, 0.07, z), 0.075, 0.03, M["iron"], o, 0.006, 0, 1)
    b.round([p(w / 2 - 0.14, 0.09, h * 0.47), p(w / 2 - 0.14, 0.13, h * 0.47)], 0.045, M["iron"], 8)
    b.box(p(0, 0.32, -0.12), (abs(s[0]) * 1.5 + abs(o[0]) * 0.7, abs(s[1]) * 1.5 + abs(o[1]) * 0.7, 0.24), M["stone"], 0, 0.05)


def walls(b, x0, x1, y0, y1, z0, z1, mat, posts=True, braces=True, skip=()):
    """Plaster with a frame of beams."""
    c = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    for i in range(4):
        p, q = c[i], c[(i + 1) % 4]
        b.panel([(p[0], p[1], z0), (q[0], q[1], z0), (q[0], q[1], z1), (p[0], p[1], z1)], mat)
        if not posts: continue
        d = V(q[0] - p[0], q[1] - p[1], 0); long = np.linalg.norm(d); d /= long; o = V(d[1], -d[0], 0)
        at = lambda t, z, out=0.03: V(p[0], p[1], z) + d * t + o * out
        n = max(2, int(round(long / 1.45)))
        for k in range(n + 1):
            wide = 0.24 if k in (0, n) else 0.16
            t = long * k / n
            if (i, k) not in skip: b.beam(at(t, z0), at(t, z1), wide, 0.16, M["beam"], o, 0.02, 0.012)
        for z in (z0 + 0.06, z1 - 0.06): b.beam(at(-0.08, z, 0.05), at(long + 0.08, z, 0.05), 0.20, 0.18, M["beam"], o, 0.02, 0.012)
        if braces:
            for k, s in ((0, 1), (n - 1, -1)):
                if n > 2 or k == 0:
                    a, e = long * k / n + 0.12, long * (k + 1) / n - 0.12
                    b.beam(at(a if s > 0 else e, z0 + 0.15), at(e if s > 0 else a, z0 + (z1 - z0) * 0.72), 0.13, 0.12, M["beam"], o, 0.015, 0.01)


def gable_roof(b, x0, x1, y0, y1, z, rise, mat, over=0.55, sag=0.10, side=0.55, wall=None):
    """The ridge runs along x."""
    ym = (y0 + y1) / 2; half = (y1 - y0) / 2; k = rise / half
    lo = z - over * k
    if wall:
        for x, s in ((x0, -1), (x1, 1)):
            t = [(x, y0, z), (x, y1, z), (x, ym, z + rise)]
            b.panel(t[::-1] if s < 0 else t, wall)
            b.beam((x + s * 0.05, ym, z), (x + s * 0.05, ym, z + rise - 0.1), 0.18, 0.14, M["beam"], (s, 0, 0))
            for e in (-1, 1): b.beam((x + s * 0.05, ym + e * half * 0.95, z + 0.1), (x + s * 0.05, ym + e * 0.10, z + rise * 0.62), 0.13, 0.12, M["beam"], (s, 0, 0))
    a, c = x0 - side, x1 + side
    lo += 0.17; z += 0.17                       # over the beams of the wall
    b.shingles((a, y0 - over, lo), (c, y0 - over, lo), (0, half + over, rise + over * k), mat, sag=sag)
    b.shingles((c, y1 + over, lo), (a, y1 + over, lo), (0, -half - over, rise + over * k), mat, sag=sag)
    # below: boards, so one sees no sky from under the eaves
    for s, y in ((1, y0 - over), (-1, y1 + over)):
        p = [(a, y, lo - 0.05 - sag * 0.3), (c, y, lo - 0.05 - sag * 0.3), (c, ym, z + rise - 0.05 - sag), (a, ym, z + rise - 0.05 - sag)]
        b.panel(p[::-1] if s > 0 else p, M["board"])
    for x in (a, c):
        s = -1 if x == a else 1
        for e in (-1, 1): b.beam((x + s * 0.03, ym + e * (half + over + 0.05), lo - 0.08), (x + s * 0.03, ym, z + rise + 0.02), 0.09, 0.24, M["beam"], (0, 0, 1), 0.015, 0.008)
    n = int((c - a) / 0.42)
    for i in range(n):                          # ridge
        x = a + (c - a) * (i + 0.5) / n; h = z + rise + 0.07 - sag * math.sin(math.pi * (i + 0.5) / n)
        for e in (-1, 1): b.beam((x - 0.25, ym + e * 0.10, h - 0.04), (x + 0.25, ym + e * 0.10, h - 0.02), 0.26, 0.05, mat, (0, e * 0.72, 1), 0.012, 0.0, 1)
    return lo


def chimney(b, x, y, z0, z1, w=0.75):
    b.box((x, y, (z0 + z1) / 2), (w, w, z1 - z0), M["stone"], 0, 0.05, lean=0.06)
    b.box((x, y, z1 + 0.05), (w * 1.12, w * 1.12, 0.16), M["stone"], 0, 0.05)
    for e in (-0.17, 0.17): b.round([(x + e, y, z1 + 0.1), (x + e, y, z1 + 0.42)], [0.13, 0.10], M["roof2"], 9)


def bracket_lamp(b, at, out, lit=True):
    a, o = V(*at), V(*out)
    b.beam(a, a + o * 0.55 + V(0, 0, 0.05), 0.05, 0.06, M["iron"], (0, 0, 1), 0.01, 0.0, 1); b.beam(a + V(0, 0, -0.35), a + o * 0.42, 0.035, 0.035, M["iron"], (0, 0, 1), 0.008, 0, 1)
    lantern(b, a + o * 0.50 + V(0, 0, -0.42), 0.75, lit)


def lantern(b, at, s=1.0, lit=True, glass=True):
    """Six-sided, hangs or stands; at: the middle of its floor."""
    a = V(*at); flame = M["flame"] if lit else M["dead"]
    six = [V(math.cos(k), math.sin(k), 0) for k in np.arange(6) * math.pi / 3]
    b.round([a, a + V(0, 0, 0.035 * s)], [0.15 * s, 0.13 * s], M["iron"], 6)
    for d in six: b.beam(a + d * 0.115 * s + V(0, 0, 0.03 * s), a + d * 0.135 * s + V(0, 0, 0.34 * s), 0.020 * s, 0.020 * s, M["iron"], d, 0.004, 0.0, 1)
    b.round([a + V(0, 0, z * s) for z in (0.335, 0.365, 0.44, 0.475, 0.50)], [0.165 * s, 0.175 * s, 0.075 * s, 0.045 * s, 0.045 * s], M["iron"], 6)
    b.round([a + V(0, 0, 0.50 * s), a + V(0, 0, 0.55 * s)], [0.018 * s, 0.018 * s], M["iron"], 6)
    if glass: b.round([a + V(0, 0, z * s) for z in (0.045, 0.10, 0.17, 0.25, 0.31)], [0.030 * s, 0.062 * s, 0.070 * s, 0.045 * s, 0.006 * s], flame, 8)


def boards2():
    M["board2"] = wood("board2", "#4f8f8a", "#2f5d62", 5, 1.6, 14)


def inn(b):
    """The largest house: stone below, timber above, a bay over the door."""
    walls(b, -3.4, 3.4, -2.5, 2.5, 0.35, 2.75, M["stone"], False)
    b.box((0, 0, 0.12), (7.1, 5.3, 0.55), M["stone"], 0, 0.06)
    for x in (-3.4, 3.4):
        for y in (-2.5, 2.5): b.box((x, y, 1.5), (0.5, 0.5, 2.7), M["stone"], 0, 0.07)
    for i in range(9): b.beam((-3.4 + i * 0.85, -2.95, 2.82), (-3.4 + i * 0.85, 2.95, 2.82), 0.17, 0.20, M["beam"], (0, 0, 1), 0.02)
    walls(b, -3.7, 3.7, -2.8, 2.8, 2.95, 5.25, M["plaster"])
    gable_roof(b, -3.7, 3.7, -2.8, 2.8, 5.25, 2.9, M["roof"], 0.6, 0.16, 0.6, M["plaster"])
    door(b, (-1.0, -2.5, 0.36), (0, -1, 0), 1.1, 2.0)
    window(b, (1.2, -2.5, 1.65), (0, -1, 0), 1.2, 1.0); window(b, (3.4, 0.2, 1.65), (1, 0, 0), 1.0, 1.0); window(b, (-3.4, -0.4, 1.65), (-1, 0, 0), 1.0, 1.0)
    for x in (-2.2, 2.2): window(b, (x, -2.8, 4.15), (0, -1, 0), 0.85, 1.05)
    for x in (-1.3, 1.3): window(b, (x, 2.8, 4.15), (0, 1, 0), 0.85, 1.05)
    window(b, (3.7, -0.0, 4.15), (1, 0, 0), 0.85, 1.05, False); window(b, (-3.7, 0.0, 4.15), (-1, 0, 0), 0.85, 1.05, False)
    window(b, (3.74, 0, 6.35), (1, 0, 0), 0.6, 0.8, False)
    # a small gable over the door
    n = Build(3)
    walls(n, -0.95, 0.95, -0.55, 0.9, 0, 1.9, M["plaster"], True, False); window(n, (0, -0.55, 1.05), (0, -1, 0), 0.9, 1.0, False)
    # its ridge runs towards the street
    n2 = Build(4); gable_roof(n2, -0.6, 2.6, -0.95, 0.95, 1.9, 1.15, M["roof"], 0.32, 0.04, 0.3, M["plaster"])
    put(b, n, (-0.0, -2.95, 3.0)); put(b, n2, (0.0, -2.95, 3.0), 90)
    for x in (-0.85, 0.85): b.beam((x, -2.75, 2.2), (x, -3.45, 2.95), 0.15, 0.15, M["beam"], (0, 0, 1), 0.02)
    chimney(b, 2.3, 1.2, 4.5, 8.5, 0.85); bracket_lamp(b, (-1.95, -2.66, 2.35), (0, -1, 0))
    b.beam((2.6, -2.9, 2.5), (2.6, -3.9, 2.55), 0.08, 0.09, M["iron"], (0, 0, 1))          # the sign
    b.box((2.6, -3.45, 2.05), (0.07, 0.8, 0.6), M["board"], 0, 0.03); b.round([(2.55, -3.45, 2.05), (2.65, -3.45, 2.05)], [0.20, 0.20], M["flame"], 10)


def put(b, n, at, turn_=0):
    """One building becomes a part of another."""
    a = math.radians(turn_); c, s = math.cos(a), math.sin(a); k = len(b.v)
    b.v += [(p[0] * c - p[1] * s + at[0], p[0] * s + p[1] * c + at[1], p[2] + at[2]) for p in n.v]
    for f, m in zip(n.f, n.m):
        mat = n.mats[m]
        if mat not in b.mats: b.mats.append(mat)
        b.f.append(tuple(i + k for i in f)); b.m.append(b.mats.index(mat))
    b.uv += n.uv


def cottage(b):
    walls(b, -2.6, 2.6, -2.0, 2.0, 0.55, 2.75, M["plaster"])
    b.box((0, 0, 0.22), (5.6, 4.4, 0.75), M["stone"], 0, 0.06)
    gable_roof(b, -2.6, 2.6, -2.0, 2.0, 2.75, 2.35, M["roof2"], 0.65, 0.14, 0.55, M["plaster"])
    door(b, (0.9, -2.0, 0.56), (0, -1, 0), 0.95, 1.85); window(b, (-1.1, -2.0, 1.65), (0, -1, 0), 0.95, 0.95); window(b, (2.6, 0.3, 1.65), (1, 0, 0), 0.8, 0.9); window(b, (-2.6, -0.2, 1.65), (-1, 0, 0), 0.8, 0.9); window(b, (0, 2.0, 1.65), (0, 1, 0), 0.9, 0.9)
    window(b, (-2.64, 0, 3.65), (-1, 0, 0), 0.5, 0.6, False); window(b, (2.64, 0, 3.65), (1, 0, 0), 0.5, 0.6, False)
    chimney(b, -1.7, 0.9, 2.9, 5.7, 0.7); bracket_lamp(b, (1.75, -2.15, 2.45), (0, -1, 0))
    b.box((-1.1, -2.32, 1.02), (1.15, 0.26, 0.24), M["board"], 0, 0.02)
    for i in range(9): b.round([(-1.6 + i * 0.125, -2.32, 1.10), (-1.6 + i * 0.125 + b.rng.normal(0, 0.03), -2.34, 1.26)], [0.02, 0.075], [M["roof2"], M["cloth_red"], M["plaster"]][i % 3], 6)


def smithy(b):
    """A closed half and an open one with the forge."""
    walls(b, -4.0, 0.2, -2.2, 2.2, 0.3, 2.9, M["stone"], False)
    b.box((-0.2, 0, 0.08), (8.2, 4.9, 0.42), M["stone"], 0, 0.06)
    for x in (2.1, 4.0):
        for y in (-2.2, 2.2): b.beam((x, y, 0.25), (x, y, 2.9), 0.24, 0.24, M["beam"], (0, 1, 0), 0.03); b.beam((x - 0.55, y, 2.9), (x - 0.02, y, 2.25), 0.13, 0.13, M["beam"], (0, 1, 0), 0.02)
    for y in (-2.2, 2.2): b.beam((-4.2, y, 2.95), (4.25, y, 2.95), 0.24, 0.26, M["beam"], (0, 0, 1), 0.03)
    for x in (-4.0, 0.2, 2.1, 4.0): b.beam((x, -2.4, 3.0), (x, 2.4, 3.0), 0.20, 0.22, M["beam"], (0, 0, 1), 0.03)
    gable_roof(b, -4.0, 4.0, -2.2, 2.2, 3.05, 2.1, M["roof"], 0.6, 0.18, 0.5, M["board"])
    door(b, (-1.0, -2.2, 0.30), (0, -1, 0), 1.0, 1.95); window(b, (-2.75, -2.2, 1.6), (0, -1, 0), 0.9, 0.9); window(b, (-4.0, 0, 1.6), (-1, 0, 0), 0.9, 0.9)
    b.box((1.0, 1.1, 0.75), (1.6, 1.5, 1.0), M["stone"], 0, 0.07); b.box((1.0, 1.45, 2.0), (1.5, 0.8, 1.6), M["stone"], 0, 0.07, lean=0.2)
    for i in range(22): b.box((1.0 + b.rng.uniform(-0.45, 0.45), 0.75 + b.rng.uniform(-0.25, 0.25), 1.28 + b.rng.uniform(0, 0.05)), [0.12] * 3, M["flame"] if i % 3 else M["iron"], b.rng.uniform(0, 90), 0.03)
    chimney(b, 1.0, 1.4, 2.6, 6.2, 0.85)
    b.round([(2.9, -0.6, 0.29), (2.9, -0.6, 0.78)], [0.30, 0.27], M["beam"], 10)                      # the anvil
    b.box((2.9, -0.6, 0.86), (0.40, 0.24, 0.16), M["iron"], 0, 0.03); b.box((2.9, -0.6, 1.02), (0.66, 0.26, 0.17), M["iron"], 0, 0.03); b.round([(2.60, -0.6, 1.03), (2.42, -0.6, 1.05), (2.25, -0.6, 1.07)], [0.11, 0.075, 0.015], M["iron"], 8)
    b.box((3.6, 1.6, 0.72), (0.8, 0.9, 0.9), M["board"], 0, 0.02)                                      # weapons on the wall
    for i in range(3): b.beam((0.34, -1.4 + i * 0.35, 1.2), (0.34, -1.4 + i * 0.35, 2.2), 0.06, 0.02, M["iron"], (1, 0, 0), 0.005, 0, 1)
    bracket_lamp(b, (0.0, -2.36, 2.55), (0, -1, 0))


def boathouse(b):
    """The fisher's hut on posts over the water; its floor is at 0, the lake below."""
    for x in (-2.0, 0, 2.0):
        for y in (-1.9, 1.9): b.round([(x, y, -3.0), (x + b.rng.normal(0, 0.05), y, 0.0)], [0.15, 0.13], M["beam"], 9)
    planks(b, -2.4, 2.4, -2.9, 2.2, 0.0)
    walls(b, -1.9, 1.9, -1.4, 1.6, 0.02, 2.2, M["board"], True, False)
    gable_roof(b, -1.9, 1.9, -1.4, 1.6, 2.2, 1.7, M["roof2"], 0.5, 0.12, 0.45, M["board"])
    door(b, (0.6, -1.4, 0.05), (0, -1, 0), 0.9, 1.75); window(b, (-0.95, -1.4, 1.25), (0, -1, 0), 0.75, 0.75, False); window(b, (-1.9, 0.1, 1.25), (-1, 0, 0), 0.75, 0.75, False); window(b, (1.9, 0.1, 1.25), (1, 0, 0), 0.75, 0.75, False)
    bracket_lamp(b, (1.45, -1.55, 2.05), (0, -1, 0))


def planks(b, x0, x1, y0, y1, z, along="y"):
    n = int((x1 - x0) / 0.24)
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n; j = b.rng.normal(0, 0.05, 2)
        b.beam((x, y0 + j[0], z - 0.03 + b.rng.normal(0, 0.005)), (x, y1 + j[1], z - 0.03 + b.rng.normal(0, 0.005)), (x1 - x0) / n * 0.95, 0.06, M["board"], (0, 0, 1), 0.01, 0.003, 2)


def pier(b):
    """12 metres out into the lake along -y."""
    p = Build(5); planks(p, -12, 0, -0.95, 0.95, 0.0)
    put(b, p, (0, 0, 0), 90)
    for i in range(6):
        y = -0.4 - i * 2.25
        for x in (-0.98, 0.98): b.round([(x, y, -3.0), (x + b.rng.normal(0, 0.03), y, 0.55 + 0.25 * (i % 2))], [0.12, 0.105], M["beam"], 9)
        b.beam((-1.15, y, -0.14), (1.15, y, -0.14), 0.16, 0.18, M["beam"], (0, 0, 1), 0.02)


def boat(b):
    n = 11
    rib = lambda t: (0.62 * math.sin(math.pi * (0.10 + 0.86 * t)) ** 0.75, 0.42 + 0.30 * abs(t - 0.45) ** 2 * 4)
    for lay in range(4):
        for i in range(n - 1):
            for s in (-1, 1):
                q = []
                for t, k in ((i / (n - 1), lay), ((i + 1) / (n - 1), lay), ((i + 1) / (n - 1), lay + 1), (i / (n - 1), lay + 1)):
                    w, h = rib(t); a = k / 4 * 1.42
                    q.append(V(s * (w * math.sin(a) + 0.02 * (k == lay)), (t - 0.5) * 3.4, h * (1 - math.cos(a)) * 1.05))
                b.quad(*(q if s > 0 else q[::-1]), M["board"]); g = [V(p[0] * 0.93, p[1] * 0.97, p[2] + 0.03) for p in q]; b.quad(*(g[::-1] if s > 0 else g), M["board"])
    for i in range(n - 1):
        for s in (-1, 1):
            (w0, h0), (w1, h1) = rib(i / (n - 1)), rib((i + 1) / (n - 1))
            b.beam((s * w0 * 0.98, (i / (n - 1) - 0.5) * 3.4, h0 * 0.90), (s * w1 * 0.98, ((i + 1) / (n - 1) - 0.5) * 3.4, h1 * 0.90), 0.08, 0.06, M["beam"], (0, 0, 1), 0.012, 0, 1)
    for y in (-0.7, 0.55): b.beam((-0.52, y, 0.27), (0.52, y, 0.27), 0.26, 0.05, M["board"], (0, 0, 1), 0.01, 0, 1)
    b.beam((0.75, -0.9, 0.46), (-0.30, 0.9, 0.34), 0.05, 0.05, M["beam"]); b.box((0.82, -1.05, 0.47), (0.05, 0.5, 0.18), M["board"], 30, 0.01)


def post(b, lit=False):
    """A village lantern on a crooked post. The flame comes extra."""
    b.box((0, 0, 0.12), (0.52, 0.52, 0.34), M["stone"], 0, 0.06)
    b.beam((0, 0, 0.2), (0.03, 0, 2.75), 0.17, 0.17, M["beam"], (0, 1, 0), 0.03, 0.014, 4)
    b.beam((0.02, 0, 2.55), (0.82, 0, 2.72), 0.11, 0.12, M["beam"], (0, 0, 1), 0.02, 0.006); b.beam((0.03, 0, 2.05), (0.52, 0, 2.62), 0.08, 0.08, M["beam"], (0, 0, 1), 0.015, 0.004)
    b.round([(0.70, 0, 2.66), (0.70, 0, 2.55)], 0.012, M["iron"], 6); lantern(b, (0.70, 0, 2.00), 1.05, False, False)
    b.round([(0.03, 0, 2.72), (0.03, 0, 2.86), (0.03, 0, 2.93)], [0.12, 0.10, 0.02], M["iron"], 8)


def flame(b):
    b.round([(0, 0, z) for z in (0.0, 0.05, 0.12, 0.20, 0.27, 0.33)], [0.02, 0.070, 0.082, 0.058, 0.026, 0.003], M["flame"], 10)


def fence(b):
    for x in (-1.0, 1.0): b.beam((x, 0, -0.4), (x + b.rng.normal(0, 0.03), 0, 1.05 + b.rng.uniform(-0.05, 0.08)), 0.13, 0.13, M["beam"], (0, 1, 0), 0.03)
    for z in (0.45, 0.82): b.beam((-1.12, -0.07, z + b.rng.normal(0, 0.03)), (1.12, -0.07, z + b.rng.normal(0, 0.03)), 0.11, 0.06, M["board"], (0, 0, 1), 0.015, 0.012)


def barrel(b):
    n = 14
    prof = [(0.0, 0.27), (0.16, 0.315), (0.42, 0.345), (0.68, 0.315), (0.84, 0.27)]
    for i in range(n):
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 0.96) / n; o = b.rng.random()
        for (z0, r0), (z1, r1) in zip(prof, prof[1:]):
            P_ = lambda a, r, z: (math.cos(a) * r, math.sin(a) * r, z)
            b.face([P_(a0, r0, z0), P_(a1, r0, z0), P_(a1, r1, z1), P_(a0, r1, z1)], [(o, z0 / 1.6), (o + 0.08, z0 / 1.6), (o + 0.08, z1 / 1.6), (o, z1 / 1.6)], M["board"])
    for z, r in ((0.13, 0.312), (0.30, 0.340), (0.55, 0.340), (0.72, 0.312)): b.round([(0, 0, z - 0.025), (0, 0, z - 0.024), (0, 0, z + 0.024), (0, 0, z + 0.025)], [r - 0.03, r + 0.008, r + 0.008, r - 0.03], M["iron"], 20, False)
    b.panel([(math.cos(a) * 0.262, math.sin(a) * 0.262, 0.80) for a in np.linspace(0, 2 * math.pi, 14, endpoint=False)], M["board"])


def crate(b):
    s = 0.36
    b.box((0, 0, s), (s * 1.9, s * 1.9, s * 1.9), M["board"], 0, 0.01)
    for x in (-1, 1):
        for y in (-1, 1): b.beam((x * s, y * s, 0), (x * s, y * s, 2 * s), 0.09, 0.09, M["beam"], (0, 1, 0), 0.012, 0, 1)
        for z in (0.05, 2 * s - 0.05): b.beam((-s, x * s, z), (s, x * s, z), 0.09, 0.085, M["beam"], (0, 0, 1), 0.012, 0, 1); b.beam((x * s, -s, z), (x * s, s, z), 0.09, 0.085, M["beam"], (0, 0, 1), 0.012, 0, 1)


def stall(b):
    for x in (-1.3, 1.3):
        for y, h in ((-0.8, 2.05), (0.8, 2.45)): b.beam((x, y, 0), (x, y, h), 0.11, 0.11, M["beam"], (0, 1, 0), 0.02)
    b.box((0, -0.45, 0.85), (2.6, 0.85, 0.09), M["board"], 0, 0.015); b.box((0, -0.82, 0.45), (2.55, 0.06, 0.8), M["board"], 0, 0.01)
    n = 12
    for i in range(n):                              # the awning hangs a little
        x0, x1 = -1.55 + 3.1 * i / n, -1.55 + 3.1 * (i + 1) / n
        rows = [(1.02, 2.56), (0.3, 2.36), (-0.4, 2.13), (-1.05, 1.96), (-1.10, 1.78)]
        for (y0, z0), (y1, z1) in zip(rows, rows[1:]):
            q = [(x0, y1, z1), (x1, y1, z1), (x1, y0, z0), (x0, y0, z0)]; uv = [(x0 / 1.5, y1), (x1 / 1.5, y1), (x1 / 1.5, y0), (x0 / 1.5, y0)]
            b.face(q, uv, M["cloth_red"] if i % 2 else M["plaster"]); b.face([V(*p) - V(0, 0, 0.012) for p in q[::-1]], uv[::-1], M["cloth_red"] if i % 2 else M["plaster"])
    for i in range(16): b.round([(-1.1 + (i % 8) * 0.13 + b.rng.normal(0, 0.01), -0.62 + 0.15 * (i // 8), 0.90), (-1.1 + (i % 8) * 0.13, -0.62 + 0.15 * (i // 8), 0.96), (-1.1 + (i % 8) * 0.13, -0.62 + 0.15 * (i // 8), 1.01)], [0.03, 0.06, 0.02], M["roof2"], 7)
    for i in range(4): b.round([(0.35 + i * 0.24, -0.5, 0.90), (0.35 + i * 0.24, -0.5, 1.05), (0.35 + i * 0.24, -0.5, 1.13), (0.35 + i * 0.24, -0.5, 1.18)], [0.075, 0.075, 0.03, 0.035], [M["board2"], M["roof"]][i % 2], 9)


def well(b):
    n = 12
    for lay in range(3):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * (lay % 2)) / n; b.box((math.cos(a) * 0.80, math.sin(a) * 0.80, 0.14 + lay * 0.27), (0.30, 0.43, 0.27), M["stone"], math.degrees(a) + b.rng.normal(0, 3), 0.05)
    b.round([(0, 0, 0.05), (0, 0, 0.30)], 0.7, M["dark_water"], 16)
    for x in (-0.95, 0.95): b.beam((x, 0, 0), (x, 0, 2.15), 0.15, 0.15, M["beam"], (0, 1, 0), 0.02)
    b.round([(-0.95, 0, 1.55), (0.95, 0, 1.55)], 0.085, M["beam"], 9); b.round([(-0.2, 0, 1.55), (0.25, 0, 1.55)], 0.115, M["board"], 10); b.round([(0.0, 0.06, 1.5), (0.0, 0.06, 0.95)], 0.012, M["iron"], 5)
    b.round([(0, 0.06, 0.70), (0, 0.06, 0.95)], [0.12, 0.15], M["board"], 10)
    n_ = Build(8); gable_roof(n_, -1.0, 1.0, -0.65, 0.65, 2.1, 0.65, M["roof"], 0.18, 0.03, 0.18, M["board"]); put(b, n_, (0, 0, 0))


def signpost(b):
    b.beam((0, 0, -0.3), (0.03, 0, 2.2), 0.13, 0.13, M["beam"], (0, 1, 0), 0.025, 0.012)
    for z, a, s in ((1.85, 18, 1), (1.5, -28, -1), (1.18, 70, 1)):
        c, q = math.cos(math.radians(a)), math.sin(math.radians(a)); d = V(c, q, 0) * s; o = V(-q, c, 0)
        b.beam(V(0, 0, z) - d * 0.25 - o * 0.08, V(0, 0, z) + d * 0.75 - o * 0.08, 0.22, 0.045, M["board"], o, 0.02, 0.0, 1); b.box(V(0, 0, z) + d * 0.80 - o * 0.08, (0.15, 0.044, 0.15), M["board"], a, 0.02)


def chest(b):
    b.box((0, 0, 0.27), (0.95, 0.60, 0.50), M["board"], 0, 0.02)
    for i in range(7):
        a0, a1 = math.pi * i / 7, math.pi * (i + 1) / 7
        q = lambda x, a: (x, -math.cos(a) * 0.31, 0.53 + math.sin(a) * 0.24)
        b.quad(q(-0.48, a0), q(0.48, a0), q(0.48, a1), q(-0.48, a1), M["board"])
    for s in (-1, 1): b.panel([(s * 0.475, -math.cos(a) * 0.31 * (s), 0.53 + math.sin(a) * 0.24) for a in np.linspace(0, math.pi, 9)][:: 1 if s > 0 else 1], M["board"])
    for x in (-0.40, 0.0, 0.40):
        b.beam((x, -0.31, 0.02), (x, -0.31, 0.53), 0.08, 0.03, M["brass"], (0, -1, 0), 0.008, 0, 1); b.beam((x, 0.31, 0.02), (x, 0.31, 0.53), 0.08, 0.03, M["brass"], (0, 1, 0), 0.008, 0, 1)
        for i in range(7):
            a0, a1 = math.pi * i / 7, math.pi * (i + 1) / 7; b.beam((x, -math.cos(a0) * 0.322, 0.53 + math.sin(a0) * 0.252), (x, -math.cos(a1) * 0.322, 0.53 + math.sin(a1) * 0.252), 0.08, 0.025, M["brass"], (0, -math.cos((a0 + a1) / 2), math.sin((a0 + a1) / 2)), 0.006, 0, 1)
    b.box((0, -0.335, 0.50), (0.17, 0.05, 0.20), M["brass"], 0, 0.015); b.beam((-0.49, -0.31, 0.51), (0.49, -0.31, 0.51), 0.05, 0.03, M["brass"], (0, -1, 0), 0.008, 0, 1)


def brass():
    M["brass"] = painted("brass", mixed("#9a6a2c", "#d9a648", np.clip(0.55 + 0.6 * tile_noise(7, 3, 3), 0, 1)), 0.002 * tile_noise(24, 6, 3), 1.0, 0.36, 0.5, 0.95)
    m = bpy.data.materials.new("vale_dark_water"); m.use_nodes = True; b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (0.01, 0.02, 0.03, 1); b.inputs["Roughness"].default_value = 0.05; m["metres"] = 1.0; M["dark_water"] = m


BUILT = dict(inn=inn, cottage=cottage, smithy=smithy, boathouse=boathouse, pier=pier, boat=boat, post=post, flame=flame, fence=fence, barrel=barrel, crate=crate, stall=stall, well=well, signpost=signpost, chest=chest)

if __name__ == "__main__":
    begin()
    a = sys.argv[sys.argv.index("--") + 1:]
    folder = a[0]; os.makedirs(folder, exist_ok=True)
    M.update(pictures()); boards2(); brass()
    for n in a[1:] or BUILT:
        b = Build(sum(map(ord, n))); BUILT[n](b); o = b.object(n); ship(folder, n, [o])
