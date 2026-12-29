"""All the things in Dead Circuit except the Lineman.   blender -b -P props.py -- output_folder [names...]"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

GREEN = (0.075, 0.13, 0.105)
GREY = (0.16, 0.175, 0.18)
YELLOW = (0.60, 0.36, 0.02)
RED = (0.35, 0.025, 0.02)
CREAM = (0.42, 0.40, 0.32)
BAND = (1.25, (0.085, 0.15, 0.125))
MODELS = {}


def model(size=1024):
    def deco(f):
        MODELS[f.__name__] = (f, size)
        return f
    return deco


# ---- the building: every piece is 3 metres wide, walls are 3.2 high; the wall's front is y = 0 and looks to -Y ----
def wall_body(seed=0.0, holes=()):
    box((0, 0.10, 1.6), (3.0, 0.2, 3.2), concrete(band=BAND, seed=seed), 0.004)
    box((0, -0.02, 0.09), (3.0, 0.05, 0.18), concrete((0.16, 0.16, 0.155), seed=seed + 3), 0.012)
    for x in (-1.49, 1.49):                         # the joint between two plates
        box((x, -0.004, 1.65), (0.03, 0.02, 3.1), concrete((0.10, 0.10, 0.10), seed=3), 0.003)


@model()
def wall_plain():
    wall_body(1.0)
    bolts([(x, -0.006, z) for x in (-0.75, 0.75) for z in (0.8, 1.6, 2.4)], 0.028, concrete((0.08, 0.08, 0.08)))


@model()
def wall_pipes():
    wall_body(5.0)
    for i, (z, r, m) in enumerate(((2.75, 0.085, paint((0.30, 0.06, 0.04), 0.55, seed=2.0)), (2.50, 0.055, paint(CREAM, 0.4, seed=4.0)), (2.36, 0.035, steel()))):
        cyl((0, -0.16, z), r, 3.0, m, "x", 0, 20)
        for x in (-0.9, 0.9):
            ring((x, -0.16, z), r + 0.008, 0.012, steel(rusty=0.6), "x", 20, 6)
    for x in (-0.9, 0.9):
        box((x, -0.075, 2.58), (0.05, 0.13, 0.62), steel(rusty=0.6, seed=2.0), 0.006)
    ring((0.25, -0.16, 2.75), 0.12, 0.026, paint((0.30, 0.06, 0.04), 0.6, seed=2.0), "x")
    cyl((0.25, -0.30, 2.75), 0.018, 0.22, steel(), "y")
    ring((0.25, -0.41, 2.75), 0.10, 0.013, paint(RED, 0.3), "y")
    for a in range(3):
        box((0.25, -0.41, 2.75), (0.19, 0.012, 0.018), paint(RED, 0.3), 0.003, (0, a * math.pi / 3, 0))


@model()
def wall_cables():
    wall_body(9.0)
    tray = steel((0.28, 0.29, 0.30), 0.45, 0.45)
    box((0, -0.16, 2.62), (3.0, 0.26, 0.012), tray, 0.002)
    for y in (-0.29, -0.03):
        box((0, y, 2.66), (3.0, 0.012, 0.09), tray, 0.002)
    for x in (-1.0, 0.0, 1.0):
        box((x, -0.14, 2.55), (0.045, 0.28, 0.05), tray, 0.004)
    for i in range(6):
        r = random.uniform(0.012, 0.022)
        y = -0.26 + i * 0.04
        hang((-1.5, y, 2.65), (1.5, y + random.uniform(-0.01, 0.01), 2.65), random.uniform(-0.012, 0.004), r, (rubber(), rubber((0.10, 0.02, 0.015)), rubber((0.02, 0.03, 0.07)))[i % 3], 5)
    b = paint(GREY, 0.4, seed=3.0)
    box((0.7, -0.07, 1.55), (0.34, 0.15, 0.44), b, 0.012)
    box((0.7, -0.152, 1.55), (0.30, 0.012, 0.40), b, 0.006)
    bolts([(0.7 + a * 0.13, -0.16, 1.55 + c * 0.18) for a in (-1, 1) for c in (-1, 1)], 0.011, steel())
    words("400 V", (0.7, -0.16, 1.60), 0.07, flat((0.55, 0.50, 0.38)))
    for i in range(3):
        pipe([(0.62 + i * 0.08, -0.09, 1.76), (0.62 + i * 0.08, -0.09, 2.3), (0.62 + i * 0.08, -0.10 - i * 0.05, 2.6)], 0.016, rubber(), 0.4)


@model()
def wall_broken():
    seed = 14.0
    wall_body(seed)
    random.seed(4)
    hole = concrete((0.13, 0.125, 0.12), stain=0.8, seed=2.0)

    def deep(x, y):
        d = (x * x * 1.3 + y * y * 0.8) ** 0.5 + 0.10 * math.sin(x * 9 + y * 4) + 0.06 * math.sin(y * 17 - x * 6)
        return 0.018 - 0.0 if d > 0.62 else 0.012 + 0.03 * math.sin(x * 23) * math.sin(y * 19)
    grid((-0.45, 0.004, 1.75), 1.35, 1.75, 26, 32, hole, lambda x, y: 0.012 if (x * x * 2.6 + y * y * 1.5) ** 0.5 + 0.09 * math.sin(x * 9 + y * 5) + 0.05 * math.sin(y * 17) < 0.80 else -0.03, "y")
    bar = steel((0.22, 0.13, 0.08), 0.7, 0.9)
    for i in range(5):
        x = -0.95 + i * 0.25
        pipe([(x, -0.03, 1.10 + random.uniform(0, 0.2)), (x + 0.01, -0.045, 1.8), (x - 0.02, -0.03, 2.35 - random.uniform(0, 0.2))], 0.010, bar, 0.4, 2, 2)
    for z in (1.4, 1.75, 2.1):
        pipe([(-1.05, -0.035, z), (-0.5, -0.05, z + 0.02), (0.12, -0.035, z)], 0.010, bar, 0.4, 2, 2)
    for i in range(16):
        s = random.uniform(0.04, 0.16)
        o = ball((random.uniform(-1.1, 0.5), random.uniform(-0.38, -0.06), s * 0.35), s, concrete((0.27, 0.265, 0.25), seed=7.0), (1, random.uniform(0.6, 1), random.uniform(0.5, 0.8)), 6)
        o.rotation_euler = (random.random(), random.random(), random.random() * 6)


@model()
def wall_vent():
    wall_body(20.0)
    m = paint(GREEN, 0.45, seed=7.0)
    box((0, -0.03, 0.72), (1.15, 0.07, 0.75), m, 0.012)
    box((0, -0.068, 0.72), (1.0, 0.01, 0.60), flat((0.004, 0.004, 0.004), 1.0), 0)
    for i in range(9):
        box((0, -0.08, 0.46 + i * 0.065), (1.0, 0.045, 0.012), m, 0.003, (0.6, 0, 0))
    bolts([(x, -0.07, z) for x in (-0.54, 0.54) for z in (0.40, 1.04)], 0.014, steel())
    pipe([(-1.1, -0.06, 0.0), (-1.1, -0.06, 3.2)], 0.045, paint(CREAM, 0.45, seed=4.0), 0)
    for z in (0.6, 1.7, 2.8):
        box((-1.1, -0.06, z), (0.13, 0.11, 0.035), steel(rusty=0.6), 0.004)


@model()
def floor_plain():
    m = concrete((0.20, 0.20, 0.195), 0.35, seed=30.0, stain=0.7)
    box((0, 0, -0.1), (3, 3, 0.2), m, 0.0)
    for x in (-1.495, 1.495):
        box((x, 0, -0.0015), (0.016, 3, 0.004), concrete((0.05, 0.05, 0.05)), 0)
        box((0, x, -0.0015), (3, 0.016, 0.004), concrete((0.05, 0.05, 0.05)), 0)


@model()
def floor_wet():
    n = concrete((0.15, 0.15, 0.15), 1.0, seed=36.0, stain=0.9)
    box((0, 0, -0.1), (3, 3, 0.2), n, 0.0)


@model()
def floor_grate():
    s = steel((0.25, 0.25, 0.25), 0.5, 0.55)
    box((0, 0, -0.19), (3, 3, 0.02), flat((0.006, 0.006, 0.007), 0.3), 0)
    for i in range(31):
        box((-1.45 + i * 2.9 / 30, 0, -0.02), (0.010, 2.9, 0.04), s, 0)
    for i in range(9):
        box((0, -1.45 + i * 2.9 / 8, -0.012), (2.9, 0.014, 0.024), s, 0)
    for a in (-1.46, 1.46):
        box((a, 0, -0.05), (0.08, 3, 0.10), paint(YELLOW, 0.6), 0.004)
        box((0, a, -0.05), (3, 0.08, 0.10), paint(YELLOW, 0.6), 0.004)
    pipe([(-1.4, 0.5, -0.12), (1.4, 0.3, -0.12)], 0.04, rubber(), 0)
    pipe([(-1.4, 0.6, -0.12), (1.4, 0.45, -0.12)], 0.03, paint(RED), 0)


@model()
def ceiling_plain():
    m = concrete((0.22, 0.22, 0.215), seed=41.0, stain=0.8)
    box((0, 0, 0.1), (3, 3, 0.2), m, 0)
    box((0, 0, -0.09), (0.26, 3.0, 0.20), concrete((0.24, 0.24, 0.235), seed=44.0), 0.015)


@model()
def ceiling_pipes():
    box((0, 0, 0.1), (3, 3, 0.2), concrete((0.22, 0.22, 0.215), seed=47.0, stain=0.9), 0)
    m = steel((0.30, 0.31, 0.32), 0.42, 0.4)
    box((-0.75, 0, -0.20), (0.62, 3.0, 0.36), m, 0.01)
    for y in (-1.0, 0.0, 1.0):
        box((-0.75, y, -0.20), (0.68, 0.045, 0.42), m, 0.006)
    for i, (x, r) in enumerate(((0.45, 0.07), (0.66, 0.045), (0.80, 0.03))):
        cyl((x, 0, -0.16), r, 3.0, (paint((0.30, 0.06, 0.04), 0.6, seed=8.0), paint(CREAM, 0.5), steel())[i], "y", 0)
    for y in (-0.8, 0.8):
        box((0.62, y, -0.25), (0.62, 0.05, 0.03), steel(rusty=0.6), 0.004)
        for x in (0.33, 0.91):
            cyl((x, y, -0.12), 0.007, 0.25, steel(rusty=0.6), sides=8)


@model(512)
def pillar():
    box((0, 0, 1.6), (0.5, 0.5, 3.2), concrete((0.27, 0.27, 0.26), seed=50.0), 0.03, seg=3)
    for z in (0.45, 0.62, 0.79):
        box((0, 0, z), (0.508, 0.508, 0.09), stripes(), 0.03, seg=3)
    box((0, 0, 0.05), (0.62, 0.62, 0.10), concrete((0.15, 0.15, 0.15)), 0.02)


@model()
def door_frame():
    """Stands across a corridor, 3 metres wide with an opening of 1.7 by 2.35."""
    c = concrete(band=BAND, seed=60.0)
    for s in (-1, 1):
        box((s * 1.175, 0, 1.6), (0.65, 0.36, 3.2), c, 0.01)
        box((s * 0.86, 0, 1.18), (0.07, 0.44, 2.36), stripes(), 0.008)
    box((0, 0, 2.775), (1.7, 0.36, 0.85), c, 0.01)
    box((0, 0, 2.385), (1.79, 0.44, 0.07), paint(YELLOW, 0.5), 0.008)
    for y, r in ((-0.24, (math.pi / 2, 0, 0)), (0.24, (math.pi / 2, 0, math.pi))):
        box((0, y * 0.86, 2.72), (0.62, 0.05, 0.22), paint(GREEN, 0.3), 0.008)
        words("EXIT", (0, y, 2.72), 0.15, flat((0.55, 0.58, 0.50)), r)
    box((0, 0, 0.006), (1.7, 0.40, 0.014), steel(rusty=0.5), 0.003)


# ---- what stands around ----
@model(512)
def lamp():
    """A fluorescent lamp, hangs with its top at z = 0. The tubes shine with the glow of the object."""
    m = paint(CREAM, 0.45, seed=3.0)
    box((0, 0, -0.05), (1.3, 0.20, 0.07), m, 0.015)
    for s in (-1, 1):
        box((0, s * 0.125, -0.075), (1.3, 0.07, 0.012), m, 0.003, (s * -0.6, 0, 0))
        box((s * 0.63, 0, -0.10), (0.035, 0.16, 0.06), m, 0.005)
        cyl((s * 0.5, 0, 0.02), 0.006, 0.08, steel(), sides=8)
        cyl((0, s * 0.045, -0.105), 0.019, 1.22, light((1.0, 0.94, 0.78)), "x", 0, 14)


@model(512)
def alarm_lamp():
    m = paint(GREY, 0.4)
    cyl((0, 0, 0.03), 0.10, 0.06, m)
    ball((0, 0, 0.07), 0.075, light((1.0, 0.05, 0.02)), (1, 1, 1.25))
    for a in range(4):
        o = ring((0, 0, 0.075), 0.095, 0.005, steel(), "x", 24, 6)
        o.rotation_euler = (0, math.pi / 2, a * math.pi / 4)


@model()
def cabinet():
    """Switchgear, 1.1 wide, 2.2 high."""
    m = paint(GREY, 0.42, seed=12.0)
    box((0, 0, 0.05), (1.08, 0.56, 0.10), paint((0.03, 0.03, 0.03), 0.3), 0.008)
    box((0, 0, 1.15), (1.1, 0.6, 2.1), m, 0.015)
    for s in (-1, 1):
        box((s * 0.272, -0.308, 1.15), (0.525, 0.025, 2.0), m, 0.008)
        for i in range(7):
            box((s * 0.272, -0.325, 0.32 + i * 0.045), (0.34, 0.02, 0.012), m, 0.003, (0.5, 0, 0))
        box((s * 0.06, -0.34, 1.15), (0.025, 0.04, 0.16), steel(), 0.006)
    for i in range(3):
        x = -0.40 + i * 0.13
        cyl((x, -0.325, 1.95), 0.05, 0.025, steel((0.1, 0.1, 0.1)), "y")
        cyl((x, -0.34, 1.95), 0.043, 0.004, flat((0.55, 0.53, 0.45)), "y", 0)
        box((x + 0.008, -0.343, 1.96), (0.004, 0.003, 0.05), flat((0.3, 0.02, 0.02)), 0, (0, 0.6 - i * 0.7, 0))
    for i, c in enumerate(((0.8, 0.05, 0.02), (0.05, 0.7, 0.12), (0.9, 0.5, 0.05))):
        cyl((0.17 + i * 0.09, -0.327, 1.95), 0.020, 0.02, light(c) if i == 0 else flat(c, 0.3), "y")
        ring((0.17 + i * 0.09, -0.325, 1.95), 0.023, 0.004, steel(), "y", 16, 6)
    o = box((0.272, -0.324, 1.55), (0.21, 0.004, 0.21), flat(YELLOW, 0.5), 0, (0, math.pi / 4, 0))
    o.scale = (0.8, 1, 0.8)
    words("!", (0.272, -0.33, 1.55), 0.17, flat((0.01, 0.01, 0.01)))
    words("SECTION  4", (-0.272, -0.324, 1.72), 0.05, flat((0.5, 0.5, 0.45)))


@model()
def cabinet_open():
    """The same one, torn open."""
    m = paint(GREY, 0.6, seed=15.0)
    inside = flat((0.05, 0.05, 0.05), 0.7)
    box((0, 0.285, 1.15), (1.1, 0.03, 2.1), m, 0.006)
    for s in (-1, 1):
        box((s * 0.535, 0, 1.15), (0.03, 0.6, 2.1), m, 0.006)
    for z in (0.10, 2.185):
        box((0, 0, z), (1.1, 0.6, 0.03), m, 0.006)
    box((0, 0.26, 1.15), (1.0, 0.02, 2.0), inside, 0)
    for r in range(4):
        z = 0.55 + r * 0.42
        box((0, 0.22, z), (0.92, 0.05, 0.05), steel(), 0.004)
        for i in range(6):
            box((-0.38 + i * 0.15, 0.17, z), (0.09, 0.10, 0.17), flat((0.03, 0.03, 0.035) if (i + r) % 4 else (0.30, 0.28, 0.22), 0.5), 0.006)
            box((-0.38 + i * 0.15, 0.115, z + 0.02), (0.03, 0.03, 0.045), flat(RED if (i * r) % 3 == 0 else (0.02, 0.02, 0.02)), 0.004)
    random.seed(9)
    for i in range(13):
        x, z = random.uniform(-0.42, 0.42), random.choice((0.97, 1.39, 1.81))
        x2, z2 = x + random.uniform(-0.35, 0.35), z - random.uniform(0.3, 0.8)
        pipe([(x, 0.12, z), (x * 0.9, -0.05 - random.random() * 0.25, z - 0.1), (x2, -0.1 - random.random() * 0.25, max(z2, 0.2))], 0.007, (rubber(), rubber((0.15, 0.02, 0.015)), rubber((0.02, 0.04, 0.12)), rubber((0.2, 0.15, 0.02)))[i % 4], 0.5, 2, 3)
    o = box((-0.86, -0.42, 1.15), (0.525, 0.025, 2.0), m, 0.008, (0, 0.03, 1.15))
    o = box((0.55, -0.72, 0.05), (0.525, 0.025, 2.0), m, 0.008, (1.5, 0.0, 0.35))


@model()
def transformer():
    """The big one: 2.6 wide, 1.5 deep, 2.5 high."""
    m = paint((0.10, 0.14, 0.13), 0.45, seed=22.0)
    box((0, 0, 0.12), (2.4, 1.1, 0.24), steel((0.12, 0.12, 0.12), 0.6, 0.6), 0.02)
    box((0, 0, 1.0), (2.0, 0.85, 1.6), m, 0.03)
    box((0, 0, 1.84), (2.14, 0.98, 0.08), m, 0.012)
    bolts([(-1.0 + i * 0.2, s * 0.45, 1.89) for i in range(11) for s in (-1, 1)], 0.018, steel(), "z")
    for s in (-1, 1):
        for i in range(12):
            box((-0.88 + i * 0.16, s * 0.60, 0.98), (0.028, 0.34, 1.25), m, 0.008)
        for z in (0.5, 1.46):
            cyl((0, s * 0.72, z), 0.035, 1.9, m, "x")
    porcelain = flat((0.20, 0.07, 0.035), 0.18)
    for i in range(3):
        x = -0.6 + i * 0.6
        cyl((x, 0, 1.92), 0.12, 0.08, steel())
        for k in range(6):
            cyl((x, 0, 2.0 + k * 0.075), 0.105 - k * 0.006, 0.05, porcelain, bevel=0.018, r2=0.055)
        cyl((x, 0, 2.48), 0.025, 0.14, steel((0.45, 0.25, 0.12), 0.35))
        ball((x, 0, 2.56), 0.035, steel((0.45, 0.25, 0.12), 0.35))
    cyl((1.02, 0, 1.72), 0.20, 0.7, m, "y")
    box((-0.55, -0.79, 1.02), (0.50, 0.01, 0.34), flat(YELLOW, 0.5), 0.003)
    words("DANGER", (-0.55, -0.80, 1.10), 0.10, flat((0.01, 0.01, 0.01)))
    words("10 000 VOLT", (-0.55, -0.80, 0.96), 0.055, flat((0.01, 0.01, 0.01)))


@model(512)
def barrel():
    m = paint((0.05, 0.11, 0.20), 0.62, seed=31.0)
    cyl((0, 0, 0.44), 0.29, 0.86, m, bevel=0.01, sides=32)
    for z in (0.02, 0.30, 0.58, 0.87):
        ring((0, 0, z), 0.292, 0.012, m, major=32)
    cyl((0, 0, 0.865), 0.275, 0.02, paint((0.05, 0.11, 0.20), 0.8, seed=31.0), sides=32)
    cyl((0.16, 0.05, 0.885), 0.035, 0.025, steel())
    cyl((-0.17, -0.06, 0.882), 0.02, 0.02, steel())


@model(512)
def crate():
    w = wood(seed=2.0)
    for s in (-1, 1):
        for i in range(5):
            z = 0.09 + i * 0.165
            box((0, s * 0.40, z), (0.86, 0.022, 0.15), w, 0.005)
            box((s * 0.42, 0, z), (0.022, 0.80, 0.15), w, 0.005)
        for t in (-1, 1):
            box((s * 0.39, t * 0.425, 0.42), (0.09, 0.025, 0.84), wood((0.30, 0.18, 0.09)), 0.005)
        o = box((0, s * 0.425, 0.42), (0.95, 0.022, 0.09), wood((0.30, 0.18, 0.09)), 0.005, (0, 0.78, 0))
    for i in range(5):
        box((0, -0.34 + i * 0.17, 0.845), (0.88, 0.155, 0.024), w, 0.005)
    bolts([(x, -0.44, z) for x in (-0.39, 0.39) for z in (0.08, 0.42, 0.76)], 0.010, steel(rusty=0.8))


@model()
def shelf():
    m = steel((0.20, 0.22, 0.24), 0.5, 0.5)
    for x in (-0.9, 0.9):
        for y in (-0.25, 0.25):
            box((x, y, 1.0), (0.045, 0.045, 2.0), m, 0.004)
    random.seed(3)
    for r, z in enumerate((0.15, 0.78, 1.40, 1.96)):
        box((0, 0, z), (1.86, 0.56, 0.03), m, 0.005)
        x = -0.8
        while x < 0.75 and r < 3:
            k, w = random.random(), random.uniform(0.18, 0.36)
            if k < 0.45:
                box((x + w / 2, random.uniform(-0.05, 0.05), z + 0.12), (w, 0.36, 0.21), flat((0.24, 0.16, 0.09), 0.9), 0.006, (0, 0, random.uniform(-0.2, 0.2)))
            elif k < 0.7:
                cyl((x + 0.1, 0, z + 0.14), 0.085, 0.25, paint((0.25, 0.06, 0.04) if k < 0.6 else (0.06, 0.12, 0.10), 0.5))
            elif k < 0.85:
                for i in range(3):
                    ring((x + 0.15, 0, z + 0.04 + i * 0.045), 0.13, 0.022, rubber(), "z", 20, 6)
            x += w + 0.06


@model()
def desk():
    """An old control desk with a screen, a chair pushed back."""
    top, leg = wood((0.20, 0.13, 0.08), 5.0), paint(GREY, 0.35, seed=2.0)
    box((0, 0, 0.74), (1.5, 0.72, 0.04), top, 0.008)
    for s in (-1, 1):
        box((s * 0.55, 0, 0.36), (0.38, 0.66, 0.72), leg, 0.01)
        for i in range(3):
            box((s * 0.55, -0.335, 0.14 + i * 0.225), (0.34, 0.015, 0.20), leg, 0.006)
            box((s * 0.55, -0.35, 0.17 + i * 0.225), (0.12, 0.02, 0.02), steel(), 0.004)
    grey = flat((0.32, 0.30, 0.25), 0.5)
    box((-0.25, 0.08, 1.02), (0.46, 0.36, 0.40), grey, 0.03, seg=3)
    box((-0.25, 0.28, 1.0), (0.34, 0.22, 0.30), grey, 0.03)
    box((-0.25, -0.103, 1.04), (0.37, 0.012, 0.29), light((0.05, 0.28, 0.14)), 0.012)
    for i, t in enumerate(("LINE 4   NO LOAD", "FUSES    0 / 5", "HELP HIM")):
        words(t, (-0.25, -0.112, 1.12 - i * 0.06), 0.034, light((0.45, 1.0, 0.6), 2.0), deep=0.0005)
    box((-0.25, -0.22, 0.775), (0.42, 0.16, 0.025), grey, 0.008)
    for r in range(4):
        for i in range(11):
            box((-0.42 + i * 0.034, -0.275 + r * 0.036, 0.792), (0.026, 0.027, 0.014), flat((0.22, 0.21, 0.18)), 0.003)
    for i in range(4):
        box((0.40 + random.uniform(-0.1, 0.1), -0.05 + random.uniform(-0.15, 0.15), 0.764 + i * 0.002), (0.21, 0.29, 0.0015), flat((0.50, 0.47, 0.38), 0.9), 0, (0, 0, random.uniform(-0.6, 0.6)))
    cyl((0.62, 0.2, 0.81), 0.04, 0.10, flat((0.35, 0.33, 0.30), 0.3))
    seat = rubber((0.06, 0.035, 0.02), 0.5)
    box((0.35, -0.85, 0.47), (0.44, 0.44, 0.07), seat, 0.025, (0, 0, 0.5), 3)
    box((0.46, -1.05, 0.82), (0.42, 0.05, 0.40), seat, 0.02, (-0.15, 0, 0.5), 3)
    cyl((0.35, -0.85, 0.25), 0.025, 0.40, steel())
    for a in range(5):
        t = a * math.tau / 5
        pipe([(0.35, -0.85, 0.10), (0.35 + 0.26 * math.cos(t), -0.85 + 0.26 * math.sin(t), 0.06)], 0.018, steel(), 0)
        ball((0.35 + 0.26 * math.cos(t), -0.85 + 0.26 * math.sin(t), 0.03), 0.03, rubber(), seg=10)


@model(512)
def locker():
    m = paint((0.10, 0.15, 0.19), 0.38, seed=26.0)
    for i in range(3):
        x = (i - 1) * 0.40
        box((x, 0, 0.98), (0.395, 0.48, 1.86), m, 0.008)
        a = 0.35 if i == 2 else 0
        box((x - 0.19 * (1 - math.cos(a)), -0.245 - 0.19 * math.sin(a), 0.98), (0.375, 0.018, 1.80), m, 0.006, (0, 0, -a))
        if not a:
            for k in range(5):
                box((x, -0.257, 1.55 + k * 0.035), (0.20, 0.012, 0.010), flat((0.01, 0.01, 0.01)), 0)
            box((x + 0.14, -0.265, 1.05), (0.02, 0.03, 0.10), steel(), 0.004)
            words(str(11 + i), (x, -0.257, 1.42), 0.07, flat((0.5, 0.48, 0.40)))
    box((0, 0, 0.03), (1.18, 0.44, 0.06), flat((0.02, 0.02, 0.02)), 0)


@model()
def pump():
    """For the flooded room: 1.9 long, 1.2 high."""
    m, r = paint((0.07, 0.13, 0.22), 0.5, seed=33.0), paint((0.30, 0.06, 0.04), 0.55, seed=2.0)
    box((0, 0, 0.10), (1.9, 0.75, 0.20), concrete((0.2, 0.2, 0.195), 0.5), 0.02)
    cyl((-0.45, 0, 0.60), 0.29, 0.75, m, "x", 0.02, 32)
    for i in range(16):
        t = i * math.tau / 16
        box((-0.45, 0.30 * math.cos(t), 0.60 + 0.30 * math.sin(t)), (0.62, 0.014, 0.05), m, 0.003, (t + math.pi / 2, 0, 0))
    cyl((-0.86, 0, 0.60), 0.27, 0.08, steel(rusty=0.5), "x")
    box((-0.45, 0, 0.98), (0.24, 0.20, 0.12), m, 0.012)
    cyl((0.02, 0, 0.60), 0.05, 0.25, steel(), "x")
    cyl((0.38, 0, 0.60), 0.36, 0.30, r, "x", 0.04, 32)
    cyl((0.58, 0, 0.60), 0.15, 0.20, r, "x")
    for x, a in ((0.68, "x"),):
        cyl((x, 0, 0.60), 0.21, 0.035, r, a)
        bolts([(x + 0.02, 0.17 * math.cos(t * 0.785), 0.60 + 0.17 * math.sin(t * 0.785)) for t in range(8)], 0.018, steel(rusty=0.6), "x", 0.02)
    pipe([(0.38, 0.0, 0.9), (0.38, 0.0, 1.20), (0.38, 0.60, 1.20)], 0.10, r, 0.6)
    pipe([(0.68, 0, 0.60), (0.95, 0, 0.60)], 0.12, r, 0)
    for s in (-0.7, -0.2):
        box((s, 0, 0.27), (0.08, 0.5, 0.16), m, 0.01)


@model(512)
def chairs():
    random.seed(12)
    for k, (x, r) in enumerate(((0, 0), (0.75, 0.6))):
        lie = (1.45, 0, r) if k else (0, 0, 0.3)
        parts = len(made)
        leg = steel((0.25, 0.25, 0.26), 0.4, 0.4)
        for sx in (-0.19, 0.19):
            pipe([(sx, -0.20, 0), (sx, -0.18, 0.44), (sx, 0.20, 0.44), (sx, 0.24, 0.0)], 0.012, leg, 0.25)
            pipe([(sx, 0.18, 0.44), (sx, 0.24, 0.86)], 0.012, leg, 0)
        box((0, 0, 0.455), (0.42, 0.42, 0.025), flat((0.30, 0.12, 0.05), 0.5), 0.01)
        box((0, 0.235, 0.74), (0.42, 0.025, 0.22), flat((0.30, 0.12, 0.05), 0.5), 0.01, (0.1, 0, 0))
        turn = Matrix.Translation((x, 0, 0.24 if k else 0)) @ Matrix.Rotation(lie[2], 4, "Z") @ Matrix.Rotation(lie[0], 4, "X")
        bpy.context.view_layer.update()
        for o in made[parts:]:
            o.matrix_world = turn @ o.matrix_world


# ---- what one can use ----
@model()
def fuse_box():
    """Hangs on a wall, back at y = 0. The fuse sits at (0, -0.10, 0)."""
    m = paint(YELLOW, 0.42, seed=17.0)
    box((0, -0.012, 0), (0.50, 0.024, 0.66), m, 0.004)
    for s in (-1, 1):
        box((s * 0.24, -0.08, 0), (0.02, 0.16, 0.66), m, 0.005)
        box((0, -0.08, s * 0.32), (0.50, 0.16, 0.02), m, 0.005)
        box((0, -0.05, s * 0.155), (0.13, 0.055, 0.05), flat((0.03, 0.03, 0.03), 0.35), 0.008)
        for t in (-1, 1):
            box((t * 0.028, -0.09, s * 0.155), (0.012, 0.045, 0.045), steel((0.5, 0.28, 0.12), 0.3, 0.1), 0.003)
        pipe([(s * 0.08, -0.05, 0.31), (s * 0.08, -0.06, 0.24), (s * 0.03, -0.06, 0.17)], 0.009, rubber((0.15, 0.02, 0.015)), 0.5)
    box((0, -0.03, 0), (0.40, 0.012, 0.56), flat((0.05, 0.05, 0.055), 0.5), 0)
    box((-0.45, -0.19, 0), (0.02, 0.50, 0.65), m, 0.006, (0, 0, 0.98))
    words("DO NOT WORK ALONE", (0, -0.038, -0.245), 0.032, flat((0.5, 0.45, 0.32)))
    cyl((0, -0.08, 0.45), 0.03, 0.26, steel(rusty=0.5))


@model(256)
def fuse():
    """A high voltage fuse, 34 cm long, upright."""
    cyl((0, 0, 0), 0.036, 0.22, light((1.0, 0.42, 0.07)), sides=20)
    for s in (-1, 1):
        cyl((0, 0, s * 0.125), 0.042, 0.05, steel((0.55, 0.32, 0.14), 0.25, 0.1), sides=20, bevel=0.006)
        box((0, 0, s * 0.165), (0.045, 0.010, 0.05), steel((0.55, 0.32, 0.14), 0.25, 0.1), 0.003)
    for i in range(4):
        t = i * math.pi / 2 + 0.4
        cyl((0.039 * math.cos(t), 0.039 * math.sin(t), 0), 0.004, 0.22, steel(), sides=8)


@model()
def breaker():
    """The main breaker, 1.7 wide, 2.2 high, back at y = 0. The lever turns around (0.45, -0.25, 1.25)."""
    m = paint(GREY, 0.4, seed=19.0)
    box((0, -0.10, 1.1), (1.7, 0.20, 2.2), m, 0.015)
    box((-0.25, -0.21, 1.25), (0.95, 0.03, 1.3), paint((0.07, 0.075, 0.08), 0.3), 0.01)
    for i in range(5):
        x = -0.61 + i * 0.18
        box((x, -0.235, 1.30), (0.11, 0.03, 0.55), flat((0.02, 0.02, 0.02), 0.5), 0.006)
        for s in (-1, 1):
            box((x, -0.26, 1.30 + s * 0.19), (0.075, 0.05, 0.05), steel((0.5, 0.28, 0.12), 0.3, 0.1), 0.005)
        words(str(i + 1), (x, -0.23, 1.68), 0.07, flat((0.55, 0.5, 0.4)))
    box((0.45, -0.21, 1.25), (0.30, 0.03, 0.80), stripes(), 0.008)
    cyl((0.45, -0.23, 1.25), 0.09, 0.06, steel(rusty=0.4), "y")
    words("MAIN BREAKER", (0, -0.203, 2.05), 0.12, flat((0.55, 0.52, 0.42)))
    words("LIFT   LINE 4", (0.45, -0.203, 0.72), 0.05, flat((0.5, 0.48, 0.4)))
    for i in range(4):
        pipe([(-0.6 + i * 0.35, -0.08, 2.18), (-0.6 + i * 0.35, -0.08, 2.75), (-0.6 + i * 0.35, 0.0, 3.1)], 0.035, rubber(), 0.4)


@model(256)
def lever():
    """Turns around its lower end, which is at the middle of the breaker's axle."""
    s = steel((0.4, 0.4, 0.42), 0.3, 0.2)
    box((0, -0.02, 0.17), (0.045, 0.03, 0.36), s, 0.006)
    cyl((0, -0.01, 0), 0.05, 0.05, s, "y")
    cyl((0, -0.02, 0.42), 0.032, 0.17, paint(RED, 0.15, gloss=0.3), bevel=0.012)
    box((0, -0.02, -0.42), (0.01, 0.01, 0.01), s, 0)          # keeps the axle in the middle of the model


@model()
def lift_frame():
    """Stands in a wall opening, 3 wide and 3.2 high, opening 1.5 by 2.4."""
    c, s = concrete(band=BAND, seed=70.0), steel((0.36, 0.37, 0.38), 0.32, 0.3)
    for k in (-1, 1):
        box((k * 1.15, 0.10, 1.6), (0.70, 0.2, 3.2), c, 0.004)
        box((k * 0.79, 0.04, 1.2), (0.10, 0.34, 2.4), s, 0.01)
    box((0, 0.10, 2.85), (1.6, 0.2, 0.7), c, 0.004)
    box((0, 0.04, 2.46), (1.68, 0.34, 0.12), s, 0.01)
    box((1.12, -0.02, 1.25), (0.14, 0.05, 0.26), s, 0.01)
    cyl((1.12, -0.05, 1.30), 0.026, 0.02, light((1.0, 0.25, 0.05)), "y")
    cyl((1.12, -0.05, 1.20), 0.026, 0.02, flat((0.2, 0.2, 0.2)), "y")
    box((0, -0.03, 2.72), (0.50, 0.05, 0.20), flat((0.015, 0.015, 0.015), 0.3), 0.01)
    words("-4", (0, -0.058, 2.72), 0.15, light((1.0, 0.15, 0.03), 2.0), deep=0.001)


@model(512)
def lift_door():
    m = steel((0.33, 0.34, 0.36), 0.30, 0.35, seed=4.0)
    box((0, 0, 1.2), (0.76, 0.05, 2.4), m, 0.006)
    for x in (-0.22, 0.0, 0.22):
        for s in (-1, 1):
            box((x, s * 0.028, 1.2), (0.012, 0.008, 2.2), m, 0.002)
    random.seed(5)
    for i in range(9):                                   # someone wanted out
        x, z = random.uniform(-0.25, 0.25), random.uniform(1.0, 1.6)
        box((x, -0.026, z), (0.007, 0.004, random.uniform(0.15, 0.4)), steel((0.75, 0.75, 0.78), 0.2, 0.0), 0, (0, random.uniform(-0.3, 0.3), 0))


@model()
def lift_cabin():
    """Open at the front (-Y), inside 2.0 by 1.8, 2.5 high. The lamp shines with the glow of the object."""
    s = steel((0.30, 0.31, 0.32), 0.35, 0.35, seed=6.0)
    box((0, 0, -0.05), (2.2, 2.0, 0.10), stripes(width=0.3), 0)
    box((0, 0, 0.005), (2.0, 1.8, 0.01), rubber(rough=0.8), 0)
    box((0, 0, 2.55), (2.2, 2.0, 0.10), s, 0.01)
    box((0, 0.95, 1.25), (2.2, 0.10, 2.5), s, 0.01)
    for k in (-1, 1):
        box((k * 1.05, 0, 1.25), (0.10, 2.0, 2.5), s, 0.01)
        for y in (-0.45, 0.45):
            box((k * 0.99, y, 1.35), (0.02, 0.80, 1.9), paint(CREAM, 0.35, seed=8.0), 0.01)
        pipe([(k * 0.93, -0.8, 0.95), (k * 0.93, 0.8, 0.95)], 0.022, s, 0)
    box((0, 0, 2.485), (1.0, 0.35, 0.03), light((1.0, 0.93, 0.78)), 0.008)
    box((0.985, -0.75, 1.3), (0.02, 0.18, 0.5), steel((0.5, 0.5, 0.5), 0.25, 0.1), 0.006)
    for i in range(5):
        cyl((0.968, -0.75, 1.12 + i * 0.09), 0.025, 0.02, flat((0.45, 0.42, 0.35), 0.4), "x")


@model(512)
def torch():
    """Points along +Y, that is forwards in Arcade."""
    b = rubber((0.03, 0.03, 0.032), 0.45)
    cyl((0, -0.06, 0), 0.022, 0.20, b, "y", 0.004, 20)
    for i in range(9):
        ring((0, -0.13 + i * 0.016, 0), 0.0222, 0.0022, b, "y", 20, 5)
    cyl((0, 0.065, 0), 0.036, 0.06, b, "y", 0.004, 24, r2=0.024)
    cyl((0, 0.105, 0), 0.037, 0.03, steel((0.4, 0.4, 0.4), 0.25, 0.1), "y", 0.004, 24)
    cyl((0, 0.121, 0), 0.031, 0.004, light((1.0, 0.95, 0.8)), "y", 0, 24)
    box((0, 0.0, 0.024), (0.012, 0.03, 0.008), flat(RED, 0.4), 0.003)
    cyl((0, -0.165, 0), 0.020, 0.012, steel(), "y")


@model(256)
def battery():
    b = paint((0.06, 0.12, 0.07), 0.15, 0.3)
    box((0, 0, 0.075), (0.18, 0.12, 0.15), b, 0.012)
    box((0, 0, 0.155), (0.17, 0.11, 0.02), flat((0.02, 0.02, 0.02)), 0.006)
    for s in (-1, 1):
        cyl((s * 0.05, 0, 0.175), 0.014, 0.03, steel((0.5, 0.5, 0.5), 0.3, 0.1))
    box((0, 0, 0.167), (0.03, 0.05, 0.008), light((0.1, 1.0, 0.25)), 0.002)
    words("6 V", (0, -0.0615, 0.08), 0.06, flat((0.6, 0.55, 0.4)))


@model(512)
def note():
    box((0, 0, 0), (0.24, 0.33, 0.012), wood((0.20, 0.11, 0.05)), 0.004)
    box((0.004, -0.012, 0.008), (0.21, 0.29, 0.002), flat((0.55, 0.51, 0.40), 0.9), 0)
    box((0, 0.15, 0.015), (0.09, 0.03, 0.014), steel(), 0.004)
    random.seed(1)
    for i in range(13):
        w = random.uniform(0.08, 0.17)
        box((-0.085 + w / 2, 0.10 - i * 0.017, 0.0095), (w, 0.0035, 0.0006), flat((0.05, 0.05, 0.10)), 0)


@model(512)
def cables():
    """Hangs from the ceiling, top at z = 0."""
    random.seed(8)
    for i in range(7):
        x, y = random.uniform(-0.25, 0.25), random.uniform(-0.12, 0.12)
        l = random.uniform(0.5, 1.5)
        pipe([(x, y, 0), (x + random.uniform(-0.1, 0.1), y, -l * 0.5), (x + random.uniform(-0.18, 0.18), y + random.uniform(-0.1, 0.1), -l)], random.uniform(0.008, 0.016), (rubber(), rubber((0.12, 0.02, 0.015)), rubber((0.02, 0.03, 0.08)))[i % 3], 0.5, 2, 4)
    hang((-1.3, 0, 0), (0.1, 0.05, -0.02), 0.45, 0.018, rubber())
    hang((0.0, 0.02, -0.02), (1.35, -0.1, 0), 0.6, 0.014, rubber())
    box((0, 0, -0.02), (0.6, 0.32, 0.05), steel(rusty=0.6), 0.006)


@model(256)
def arrow():
    """Painted on the floor, points along +Y."""
    m = Nodes("arrow")
    f = m.noise(22)
    mat = m.finish(m.mix(m.ramp(f, (0.44, 0), (0.56, 1)), (0.10, 0.10, 0.095), YELLOW), 0.75)
    box((0, -0.15, 0), (0.12, 0.60, 0.006), mat, 0)
    for s in (-1, 1):
        box((s * 0.115, 0.17, 0), (0.12, 0.42, 0.006), mat, 0, (0, 0, s * 0.75))


@model(512)
def sign_danger():
    box((0, -0.006, 0), (0.60, 0.012, 0.42), paint(YELLOW, 0.35, seed=40.0), 0.004)
    words("DANGER", (0, -0.013, 0.10), 0.13, flat((0.01, 0.01, 0.01)))
    words("LIVE WIRES", (0, -0.013, -0.02), 0.07, flat((0.01, 0.01, 0.01)))
    words("HE HEARS YOU RUN", (0.01, -0.013, -0.13), 0.045, flat((0.20, 0.01, 0.01)), (math.pi / 2, 0.05, 0))
    bolts([(x, -0.014, z) for x in (-0.27, 0.27) for z in (-0.18, 0.18)], 0.010, steel())


@model(512)
def body_bag():
    """Someone was here before. A shape under a tarpaulin."""
    m = Nodes("tarp")
    f = m.noise(7, detail=8)
    mat = m.finish(m.mix(m.ramp(m.noise(1.6, detail=9), (0.60, 0), (0.66, 1)), (0.075, 0.085, 0.075), (0.06, 0.006, 0.004)), 0.42, 0.0, f, 0.9, 0.03)

    def lift(x, y):
        def bump(cx, cy, rx, ry, h):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            return h * math.exp(-d * 1.6)
        fold = 0.012 * math.sin(x * 31 + y * 9) + 0.012 * math.sin(y * 27 - x * 14)
        body = bump(0, 0.78, 0.17, 0.17, 0.24) + bump(0, 0.35, 0.30, 0.36, 0.25) + bump(-0.10, -0.40, 0.12, 0.55, 0.17) + bump(0.12, -0.40, 0.12, 0.55, 0.17) + bump(0, -0.90, 0.20, 0.10, 0.22)
        return max(0.004, body + fold)
    grid((0, 0, 0), 1.05, 2.15, 48, 90, mat, lift)
    boot = rubber((0.03, 0.025, 0.02), 0.6)
    box((0.14, -1.12, 0.10), (0.10, 0.09, 0.22), boot, 0.03, (0.25, 0, 0.3), 3)
    box((-0.12, -1.13, 0.09), (0.10, 0.09, 0.22), boot, 0.03, (0.5, 0, -0.5), 3)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    for name in args[1:] or MODELS:
        f, size = MODELS[name]
        fresh()
        f()
        done(args[0], name, size)
