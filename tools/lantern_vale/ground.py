"""The valley itself: heights, paint, grass and plants of the terrain. high(x, z) is used by level.py to put things onto it."""
import numpy as np
N, SIZE, TALL, MID = 256, 190.0, 42.0, 16.0          # squares, metres, height of the box, height of its middle
WATER = -0.45
PATH = [(25, 62), (23, 44), (22, 30), (19, 15), (14, 1), (11, -10), (7, -24), (9, -36), (4, -48), (1, -61)]
SIDE = [(19, 15), (8, 14), (-1, 12)]
EAST = [(9, -34), (20, -38), (33, -40)]
HOUSES = [(21, -7, 6.0), (35, 9, 6.5), (7.5, 0, 4.5), (33, 25, 5), (9, 25, 5)]
rng = np.random.default_rng(7)


def noise(x, z, size, octaves=3, seed=0):
    out, much, total = 0, 1.0, 0.0
    for o in range(octaves):
        g = np.random.default_rng(seed * 17 + o).random((97, 97)); a, b = (x / size * 2 ** o) % 96, (z / size * 2 ** o) % 96
        i, k = np.floor(a).astype(int), np.floor(b).astype(int); u, v = a - i, b - k; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        q = lambda di, dk: g[(k + dk) % 96, (i + di) % 96]
        out = out + much * ((q(0, 0) * (1 - u) + q(1, 0) * u) * (1 - v) + (q(0, 1) * (1 - u) + q(1, 1) * u) * v); total += much; much *= .5
    return out / total * 2 - 1


def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def to_line(x, z, line):
    best = np.full(np.shape(x), 1e9)
    for (ax, az), (bx, bz) in zip(line, line[1:]):
        dx, dz = bx - ax, bz - az; t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
        best = np.minimum(best, np.hypot(x - ax - t * dx, z - az - t * dz))
    return best


def lake(x, z):
    """1 at the shore, below that water"""
    a = np.arctan2(z - 6, x + 32); return np.hypot((x + 32) / 31, (z - 6) / 24) * (1 + .07 * np.sin(a * 3 + 1) + .05 * np.sin(a * 5))


def paths(x, z): return np.minimum(np.minimum(to_line(x, z, PATH), to_line(x, z, SIDE)), to_line(x, z, EAST))


def shape(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float)
    h = 1.5 + 1.5 * noise(x, z, 26, 3, 1) + .30 * noise(x, z, 6, 2, 2)
    h = h + 3.5 * step(-14, -50, z) + 1.6 * step(24, 56, x)
    flat = step(26, 15, np.hypot(x - 20, (z - 9) * .95)); h = h * (1 - flat) + 1.1 * flat
    p = paths(x, z); road = 1.1 + 3.4 * step(-14, -50, z) + .5 * step(30, 50, z)
    k = step(6.5, 1.8, p) * .92; h = h * (1 - k) + road * k
    k = step(11, 6, np.hypot(x - 35, z + 41)); h = h * (1 - k) + 4.6 * k          # the old watch
    k = step(10, 7, np.hypot(x - 1, z + 57.5)); h = h * (1 - k) + 4.5 * k
    # the mountains around it: low in the west, where the sun goes down
    a = np.arctan2(z, x); far = np.hypot(x * .98, z * .98)
    open_ = np.clip(np.cos(a - np.pi + .12), 0, 1) ** 1.5
    rim = step(63, 92, far + 4 * noise(x, z, 18, 2, 5)); ridge = 1 - np.abs(noise(x, z, 24, 4, 6))
    h = h + rim * (24 * (1 - .84 * open_)) * (.45 + .75 * ridge)
    cliff = step(-62.6, -68, z + 1.0 * noise(x, z, 5, 2, 9) * step(3, 8, np.abs(x - 1))) * step(34, 20, np.abs(x)); h + cliff * (12 + 3 * noise(x, z, 9, 3, 8))
    l = lake(x, z); shore = step(1.32, .98, l); h = h * (1 - shore) + (WATER + .12) * shore
    h = h - 3.6 * step(1.0, .62, l)
    return h


AX = (np.arange(N + 1) / N - .5) * SIZE
GX, GZ = np.meshgrid(AX, AX)
HIGH = shape(GX, GZ)


def high(x, z):
    """The same as the engine works out, between the squares too."""
    a, b = np.clip((x / SIZE + .5) * N, 0, N - 1e-4), np.clip((z / SIZE + .5) * N, 0, N - 1e-4); i, k = int(a), int(b); a, b = a - i, b - k
    return float((HIGH[k, i] * (1 - a) + HIGH[k, i + 1] * a) * (1 - b) + (HIGH[k + 1, i] * (1 - a) + HIGH[k + 1, i + 1] * a) * b)


def write(path):
    gz, gx = np.gradient(HIGH, SIZE / N); steep = np.hypot(gx, gz); p = paths(GX, GZ); l = lake(GX, GZ)
    square = np.hypot(GX - 19, (GZ - 10)); n = noise(GX, GZ, 3, 3, 11)
    rock = step(.75, 1.15, steep + .18 * n); sand = step(1.13, 1.02, l + .03 * n) * (1 - rock)
    earth = np.maximum(step(2.3, 1.1, p + .7 * n), .75 * step(8.5, 5.0, square + 1.6 * n)) * (1 - sand)
    for x, z, r in HOUSES: earth = np.maximum(earth, .8 * step(r + .9, r - .6, np.hypot(GX - x, GZ - z) + .5 * n))
    snow = step(22, 27, HIGH + 2 * n) * step(1.6, 1.0, steep)
    c = lambda a: (a[:-1, :-1] + a[1:, 1:]) / 2
    wood = step(-6, -18, c(GZ)) + step(38, 46, c(GX)) + step(34, 46, c(GZ)); g = noise(c(GX), c(GZ), 9, 3, 13)
    much = np.clip(np.round(6.2 + 4 * g), 0, 9) * (c(earth) < .25) * (c(sand) < .3) * (c(rock) < .3) * (c(snow) < .3) * (c(l) > 1.05)
    kind = np.where((wood > .4) & (g > -.05), 4, np.where(g > .15, 2, 1)); grass = (kind * 10 + much) * (much > 0)
    plants = []

    def put(k, x, z, size): plants.append("plant %s %d %d %.2f %.2f" % (k, round((x / SIZE + .5) * 1e5), round((z / SIZE + .5) * 1e5), size, rng.random()))
    taken = []

    def free(x, z, r):
        if any((x - a) ** 2 + (z - b) ** 2 < (r + s) ** 2 for a, b, s in taken): return False
        taken.append((x, z, r)); return True
    free(35, -41, 6.5); free(1, -58, 7); free(12.5, 11.5, 3)
    for x, z, r in HOUSES: free(x, z, r + 1.2)
    for i in range(9000):
        x, z = rng.uniform(-90, 90, 2); d = float(paths(x, z)); q = float(lake(x, z)); h = high(x, z); a, b = int((x / SIZE + .5) * N), int((z / SIZE + .5) * N)
        if q < 1.12 or d < 3.2 or steep[b, a] > 1.05 or np.hypot(x - 19, z - 10) < 19 or h > 24: continue
        dense = float(np.clip(step(-8, -20, z) + step(40, 50, x) + .75 * step(36, 50, z) + .55 * step(1.35, 1.7, q) * step(-20, -36, x), .05, 1)) * (.55 + .6 * (noise(np.array(x), np.array(z), 15, 2, 21) > -.25))
        r = np.hypot(x, z)
        if rng.random() < dense * .75 and free(x, z, 1.15):
            t = "pine" if rng.random() < (.62 + .4 * (h > 8)) else ("birch" if rng.random() < .45 else "oak")
            if d < (5.6 if t == "pine" else 4.4): continue                      # no branches in front of the camera
            put(t, x, z, rng.uniform(.95, 1.55) * (1.15 if t == "pine" else .95))
        elif r < 74 and rng.random() < .16 and free(x, z, .8): put(rng.choice(["bush", "bush", "flower_bush", "stone", "mushroom", "boulder"]), x, z, rng.uniform(.7, 1.4))
    for x, z in ((3, 28), (14, 32), (39, 18), (40, 2), (28, -12), (13, -8), (4, 5), (27, 31), (3, 19)): put(rng.choice(["flower_bush", "bush"]), x, z, rng.uniform(.8, 1.2))
    row = lambda a, k: " ".join(str(int(v)) for v in np.round(np.clip(a, 0, 1).ravel() * k))
    rows = ["arcade-land 1", "squares %d" % N, "size %g %g %g" % (SIZE, TALL, SIZE), "slope 0.9", "wind 0.7", "leaves 0.94 0.80 0.52", "exact",
            "color 0 0.30 0.36 0.15", "color 1 0.40 0.38 0.38", "color 2 0.62 0.52 0.38", "color 3 0.36 0.27 0.18", "color 4 0.86 0.87 0.95",
            "heights " + row((HIGH - MID) / TALL + .5, 1e6)] + ["paint %d %s" % (i, row(a, 100)) for i, a in enumerate((rock, sand, earth, snow))]
    rows += ["grass " + " ".join(str(int(v)) for v in grass.ravel())] + plants
    open(path, "w").write("\n".join(rows) + "\n"); print("terrain:", HIGH.min().round(1), HIGH.max().round(1), "plants", len(plants))
