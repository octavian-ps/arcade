"""Houses and things made of beams, boards, stones and shingles, with painted pictures that repeat.
The pictures are shared by all models of the village, see share()."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from clay import *
import re
N = 1024


# ---- pictures that repeat ----
def tile_noise(cells, seed=0, octaves=1, wide=1.0):
    """-1 to 1, `cells` bumps along the picture (wide times as many across)."""
    out, much, total = 0, 1.0, 0
    for o in range(octaves):
        cy, cx = max(1, int(cells * 2 ** o)), max(1, int(cells * wide * 2 ** o))
        g = np.random.default_rng(seed * 31 + o).random((cy, cx)) * 2 - 1
        y, x = np.arange(N) / N * cy, np.arange(N) / N * cx
        iy, ix = y.astype(int), x.astype(int)
        fy, fx = y - iy, x - ix
        fy, fx = (fy * fy * (3 - 2 * fy))[:, None], (fx * fx * (3 - 2 * fx))[None]
        a = lambda dy, dx: g[(iy + dy) % cy][:, (ix + dx) % cx]
        out = out + much * ((a(0, 0) * (1 - fx) + a(0, 1) * fx) * (1 - fy) + (a(1, 0) * (1 - fx) + a(1, 1) * fx) * fy)
        total += much; much *= 0.5
    return out / total


def bumps(h, deep):
    """Heights in metres over a picture `deep` metres wide as a picture of bumps (rows from below)."""
    s = N / deep
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * s / 2
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * s / 2
    n = np.dstack([-gx, -gy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def soften(a, r):
    k = np.exp(-(np.fft.fftfreq(N) * N) ** 2 * (r / N) ** 2 * 2 * math.pi ** 2)
    f = lambda c: np.fft.ifft2(np.fft.fft2(c) * k[:, None] * k[None]).real
    return f(a) if a.ndim == 2 else np.dstack([f(a[:, :, i]) for i in range(a.shape[2])])


def painted(name, colour, h, metres, rough, edge=1.0, metal=0.0, shine=None):
    """Colour plus what the heights say: dark in the gaps, light on the edges, light from above."""
    c = np.array(colour, float)
    scale = max(h.max() - h.min(), 1e-6)
    hollow = (soften(h, 10) - h) / scale
    c *= np.clip(1 - np.clip(hollow, 0, 1) * 2.2 * edge, 0.25, 1)[:, :, None]
    c += (c * 0.8 + 0.01) * np.clip(-hollow * 2.4 - 0.12, 0, 0.6)[:, :, None] * np.array([1.1, 1.0, 0.8]) * edge
    top = (np.roll(h, -3, 0) - h) / scale
    c *= (1 - 0.6 * np.clip(top, -0.5, 0.5))[:, :, None]
    c = (c * 0.82 + c.dot([0.2126, 0.7152, 0.0722])[:, :, None] * 0.18) * 0.9
    r = np.clip(rough + hollow * 0.25, 0.08, 1) if shine is None else shine
    m = bpy.data.materials.new("vale_" + name); m.use_nodes = True
    m["metres"] = metres
    return finish(m, m.name, to_srgb(c), bumps(h, metres), np.dstack([r, np.full((N, N), metal), np.zeros((N, N))]))


def mixed(a, b, k):
    return np.array(rgb(a)) * (1 - k[:, :, None]) + np.array(rgb(b)) * k[:, :, None]


def wood(name, light_, dark_, boards=4, metres=1.6, seed=0):
    """Boards that run upwards."""
    y, x = np.mgrid[0:N, 0:N] / N
    i = np.floor(x * boards).astype(int); u = x * boards - i
    rng = np.random.default_rng(seed); tone, shift = rng.random(boards), rng.integers(0, N, boards)
    grain = tile_noise(3, seed + 1, 4, 22)
    lines = np.empty_like(grain)
    for b in range(boards):
        lines[:, i[0] == b] = np.roll(grain, shift[b], 0)[:, i[0] == b]
    rings = np.sin((u + 0.10 * tile_noise(2, seed + 5, 2) + 0.35 * lines) * 26)
    gap = np.clip(1 - np.minimum(u, 1 - u) / (0.018 * boards / 4 + 0.012), 0, 1)
    h = 0.004 * lines + 0.0016 * rings - 0.014 * gap ** 0.7
    c = mixed(dark_, light_, np.clip(0.50 + 0.42 * lines + 0.16 * rings + (tone[i] - 0.5) * 0.55, 0, 1))
    return painted(name, c, h, metres, 0.82, 0.9)


def stones(name, colours, count=34, metres=2.4, mortar="#5b5048", seed=0, deep=0.05, moss=None):
    rng = np.random.default_rng(seed)
    p = rng.random((count, 2))
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N
    def near(p, x, y):
        d = np.stack([np.hypot((x - a + 0.5) % 1 - 0.5, ((y - b + 0.5) % 1 - 0.5) * 1.25) for a, b in p])
        return d
    sx, sy = x[::16, ::16], y[::16, ::16]
    for _ in range(14):
        o = near(p, sx, sy).argmin(0)
        for k in range(count):
            on = o == k
            if on.any():
                p[k] = (p[k] + np.array([((sx[on] - p[k, 0] + 0.5) % 1 - 0.5).mean(), ((sy[on] - p[k, 1] + 0.5) % 1 - 0.5).mean()])) % 1
    wx, wy = x + 0.012 * tile_noise(9, seed + 3, 2), y + 0.012 * tile_noise(9, seed + 4, 2)
    d = near(p, wx, wy); o = d.argsort(0)[:2]
    d1, d2 = np.take_along_axis(d, o[:1], 0)[0], np.take_along_axis(d, o[1:2], 0)[0]
    edge = np.clip((d2 - d1) / 0.045, 0, 1)
    dome = 1 - (1 - edge) ** 2.4
    rough_ = tile_noise(22, seed + 6, 3)
    tilt = rng.normal(0, 1, (count, 2))[o[0]]
    h = deep * dome * (0.75 + 0.35 * rng.random(count)[o[0]]) + 0.006 * rough_ * dome + 0.02 * dome * (tilt[:, :, 0] * ((x - p[o[0], 0] + 0.5) % 1 - 0.5) + tilt[:, :, 1] * ((y - p[o[0], 1] + 0.5) % 1 - 0.5))
    cols = np.array([rgb(c) for c in colours])[rng.integers(0, len(colours), count)] * rng.uniform(0.85, 1.15, (count, 1))
    c = cols[o[0]] * (1 + 0.22 * rough_ + 0.12 * tile_noise(5, seed + 8, 2))[:, :, None]
    k = np.clip(dome * 1.6 - 0.15, 0, 1)[:, :, None]
    c = np.array(rgb(mortar)) * (1 - k) + c * k
    if moss:
        g = np.clip(tile_noise(5, seed + 9, 4) * 2.2 - 0.15 + (1 - dome) * 0.5, 0, 1)[:, :, None] * 0.85
        c = c * (1 - g) + np.array(rgb(moss)) * (1 + 0.4 * tile_noise(60, seed + 10, 1))[:, :, None] * g
    return painted(name, c, h, metres, 0.85, 0.8)


def plaster(name, a, b, seed=0):
    k = np.clip(0.5 + 0.7 * tile_noise(3, seed, 4), 0, 1)
    strokes = tile_noise(14, seed + 2, 3, 0.35)
    crack = np.clip(1 - np.abs(tile_noise(4, seed + 5, 4)) / 0.012, 0, 1) * np.clip(tile_noise(3, seed + 6, 1) * 3, 0, 1)
    h = 0.004 * strokes + 0.003 * tile_noise(40, seed + 3, 2) - 0.006 * crack
    c = mixed(b, a, k) * (1 + 0.10 * strokes - 0.3 * crack)[:, :, None]
    return painted(name, c, h, 3.0, 0.92, 0.35)


def shingle_paint(name, colours, seed=0):
    """Eight columns of different colours: every shingle takes one of them."""
    y, x = np.mgrid[0:N, 0:N] / N
    i = np.floor(x * 8).astype(int); u = x * 8 - i
    grain = tile_noise(3, seed + 1, 4, 34)
    cols = np.array([rgb(c) for c in colours])[np.arange(8) % len(colours)] * np.random.default_rng(seed).uniform(0.82, 1.18, (8, 1))
    c = cols[i] * (1 + 0.34 * grain + 0.10 * tile_noise(6, seed + 4, 3))[:, :, None]
    g = np.clip(tile_noise(7, seed + 7, 3) * 2 - 0.55, 0, 1)[:, :, None] * 0.6
    c = c * (1 - g) + np.array(rgb("#7f8a4c")) * g
    c *= (0.62 + 0.5 * np.clip(y * 2.0 % 1.0, 0, 1))[:, :, None]
    return painted(name, c, 0.005 * grain, 2.0, 0.8, 0.8)


def window_paint():
    """Small round-cornered panes with warm light behind them."""
    y, x = np.mgrid[0:N, 0:N] / N
    px, py = (x * 3) % 1, (y * 4) % 1
    lead = np.clip(1 - np.minimum(np.minimum(px, 1 - px) * 1.33, np.minimum(py, 1 - py)) / 0.05, 0, 1)
    glow = np.clip(1.05 - np.hypot((x - 0.5) * 1.3, y - 0.38) * 1.25, 0.12, 1)
    tone = np.random.default_rng(4).uniform(0.7, 1.15, (4, 3))[(y * 4).astype(int) % 4, (x * 3).astype(int) % 3]
    c = mixed("#c8541c", "#ffd27a", np.clip(glow * tone, 0, 1)) * (0.35 + 0.9 * glow * tone)[:, :, None] * (1 - lead)[:, :, None]
    m = bpy.data.materials.new("vale_window"); m.use_nodes = True
    finish(m, m.name, to_srgb(c), bumps(0.01 * lead, 1.0), np.dstack([np.full((N, N), 0.25), np.zeros((N, N)), np.zeros((N, N))]))
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); tex = b.inputs["Base Color"].links[0].from_socket
    m.node_tree.links.new(tex, b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 3.2
    m["metres"] = 1.0
    return m


def pictures():
    """All of them, made once for every run."""
    M = {}
    M["plaster"] = plaster("plaster", "#f0dcb4", "#d8b98a", 3)
    M["beam"] = wood("beam", "#75503a", "#3f2a20", 2, 0.8, 5)
    M["board"] = wood("board", "#94704c", "#553c2a", 5, 1.6, 9)
    M["stone"] = stones("stone", ["#a09a94", "#8e8a8c", "#b0a390", "#7f8088"], 34, 2.4, seed=2)
    M["roof"] = shingle_paint("roof", ["#3f6f78", "#4d7f84", "#37616f", "#568a86", "#466f80"], 3)
    M["roof2"] = shingle_paint("roof2", ["#a4543c", "#b5654a", "#8f4636", "#bf7650", "#9c4f43"], 6)
    M["window"] = window_paint()
    h = 0.002 * tile_noise(20, 4, 3)
    M["iron"] = painted("iron", mixed("#3a3640", "#5c5560", np.clip(0.5 + tile_noise(9, 3, 3), 0, 1)), h, 1.0, 0.45, 0.5, 0.85)
    M["cloth_red"] = painted("cloth", mixed("#b4452f", "#d46a42", np.clip(0.5 + tile_noise(4, 8, 3), 0, 1)) * (0.92 + 0.16 * (np.floor(np.mgrid[0:N, 0:N][1] / N * 6) % 2))[:, :, None], 0.002 * tile_noise(120, 3, 1), 1.5, 0.95, 0.3)
    M["flame"] = shiny("vale_flame", "#ffb347", 12.0)
    M["dead"] = shiny("vale_dead", "#4a5b72", 0.0)
    for m in M.values():
        m["metres"] = m.get("metres", 1.0)
    return M


# ---- building ----
class Build:
    def __init__(self, seed=0):
        self.v, self.f, self.uv, self.m, self.mats, self.rng = [], [], [], [], [], np.random.default_rng(seed)

    def face(self, pts, uvs, mat):
        """The points against the clock, seen from outside."""
        if mat not in self.mats: self.mats.append(mat)
        i = len(self.v); self.v += [tuple(p) for p in pts]
        self.f.append(tuple(range(i, i + len(pts)))); self.uv += [tuple(u) for u in uvs]; self.m.append(self.mats.index(mat))

    def solid(self, corner, mat, cuts, size, soft=0.012, along=2, wobble=0.0, uv_at=None):
        """A box with soft edges. corner(x, y, z) with values from -1 to 1 gives a place; cuts: how many pieces along the last axis."""
        s = V(*size) / 2; e = np.minimum(soft / s, 0.45)
        mm = mat["metres"]
        o = self.rng.random(2) if uv_at is None else uv_at
        ring_ = [(-1 + e[0], -1), (1 - e[0], -1), (1, -1 + e[1]), (1, 1 - e[1]), (1 - e[0], 1), (-1 + e[0], 1), (-1, 1 - e[1]), (-1, -1 + e[1])]
        zs = [-1] + list(np.linspace(-1 + e[2], 1 - e[2], cuts + 1)) + [1]
        k1, k2 = (1 - e[0]) , (1 - e[1])
        rows = []
        for j, z in enumerate(zs):
            end = j in (0, len(zs) - 1)
            row = []
            for x, y in ring_:
                if end: x, y = x * (1 - e[0]) if abs(x) == 1 else x, y * (1 - e[1]) if abs(y) == 1 else y
                row.append(V(*corner(x, y, z)))
            rows.append(row)
        if wobble:
            for row in rows[1:-1]:
                d = self.rng.normal(0, wobble, 3)
                for p in row: p += d
        per = np.cumsum([0] + [np.linalg.norm(V(*ring_[(i + 1) % 8]) * s[:2] - V(*ring_[i]) * s[:2]) for i in range(8)])
        for j in range(len(zs) - 1):
            for i in range(8):
                n = (i + 1) % 8
                a, b, c, d = rows[j][i], rows[j][n], rows[j + 1][n], rows[j + 1][i]
                t0, t1 = zs[j] * s[2] / mm + o[1], zs[j + 1] * s[2] / mm + o[1]
                u0, u1 = per[i] / mm + o[0], per[i + 1] / mm + o[0]
                self.face([a, b, c, d], [(u0, t0), (u1, t0), (u1, t1), (u0, t1)], mat)
        for row, flip in ((rows[0], True), (rows[-1], False)):
            uv = [((x * s[0]) / mm + o[0], (y * s[1]) / mm + o[1]) for x, y in ring_]
            self.face(row[::-1] if flip else row, uv[::-1] if flip else uv, mat)

    def beam(self, a, b, wide, high, mat, up=(0, 0, 1), soft=0.015, wobble=0.006, cuts=None):
        """From a to b, wide across and high towards `up`."""
        a, b = V(*a), V(*b); d = b - a; long = np.linalg.norm(d); d /= long
        u = V(*up) - d * (d @ V(*up)); 
        if np.linalg.norm(u) < 1e-3: u = V(0, 1, 0) - d * d[1]
        u /= np.linalg.norm(u); w = np.cross(u, d)
        c = (a + b) / 2
        self.solid(lambda x, y, z: c + w * x * wide / 2 + u * y * high / 2 + d * z * long / 2, mat, cuts or max(1, min(4, int(long / 0.8))), (wide, high, long), soft, 2, wobble)

    def box(self, c, size, mat, turn_=0, soft=0.015, wobble=0.0, lean=0.0):
        """Upright, size in x y z. The picture stands upright on it."""
        c = V(*c); s = V(*size) / 2; a = math.radians(turn_); ca, sa = math.cos(a), math.sin(a)
        self.solid(lambda x, y, z: c + V(ca * x * s[0] * (1 - lean * z) - sa * y * s[1] * (1 - lean * z), sa * x * s[0] * (1 - lean * z) + ca * y * s[1] * (1 - lean * z), z * s[2]), mat, 1, size, soft, 2, wobble)

    def round(self, points, radii, mat, sides=10, cap=True, uv_scale=1.0):
        """A round post or pot along a line."""
        p = [V(*q) for q in points]; r = np.broadcast_to(np.array(radii, float), len(p)); mm = mat["metres"] if "metres" in mat else 1.0
        o = self.rng.random(2); rings, t = [], 0.0; ts = []
        for i, q in enumerate(p):
            d = p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]; d /= max(np.linalg.norm(d), 1e-9)
            u = np.cross(d, V(0, 1, 0) if abs(d[1]) < 0.9 else V(1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(d, u)
            rings.append([q + (u * math.cos(k) + w * math.sin(k)) * r[i] for k in np.linspace(0, 2 * math.pi, sides, endpoint=False)])
            if i: t += np.linalg.norm(p[i] - p[i - 1])
            ts.append(t)
        g = 2 * math.pi * max(r.max(), 0.01) / mm / sides * uv_scale
        for i in range(len(p) - 1):
            for k in range(sides):
                n = (k + 1) % sides
                self.face([rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k]], [(o[0] + k * g, o[1] + ts[i] / mm), (o[0] + (k + 1) * g, o[1] + ts[i] / mm), (o[0] + (k + 1) * g, o[1] + ts[i + 1] / mm), (o[0] + k * g, o[1] + ts[i + 1] / mm)], mat)
        if cap:
            for ring__, flip in ((rings[0], True), (rings[-1], False)):
                uv = [(o[0] + math.cos(k) * r.max() / mm, o[1] + math.sin(k) * r.max() / mm) for k in np.linspace(0, 2 * math.pi, sides, endpoint=False)]
                self.face(ring__[::-1] if flip else ring__, uv[::-1] if flip else uv, mat)

    def shingles(self, edge0, edge1, up_, mat, size=(0.34, 0.42), thick=0.035, over=0.30, sag=0.0, trim=None):
        """A roof: from the line edge0 to edge1 upwards by the vector up_, every shingle for itself."""
        e0, e1, up_ = V(*edge0), V(*edge1), V(*up_)
        long, high = np.linalg.norm(e1 - e0), np.linalg.norm(up_)
        a, b = (e1 - e0) / long, up_ / high
        n = np.cross(a, b); n /= np.linalg.norm(n)
        rows = max(1, int(round(high / (size[1] * (1 - over)))))
        step = high / rows
        for r in range(rows):
            count = int(round(long / size[0])); w = long / count
            for i in range(-1 if r % 2 else 0, count):
                x0, x1 = (i + 0.5 * (r % 2)) * w + 0.008, (i + 1 + 0.5 * (r % 2)) * w - 0.008
                x0, x1 = max(x0, -0.03), min(x1, long + 0.03)
                if x1 - x0 < 0.06: continue
                j = self.rng.normal(0, 1, 4)
                y0, y1 = r * step - 0.05 + j[0] * 0.018, r * step + size[1] * 0.98
                y1 = min(y1, high + 0.02)
                sag_ = lambda x: -sag * math.sin(math.pi * np.clip(x / long, 0, 1)) * 1.0
                lift = thick * 1.25 + j[1] * 0.006
                P0 = lambda x, y, h: e0 + a * x + b * y + n * h + V(0, 0, sag_(x) * (0.3 + 0.7 * y / high))
                c = 0.035
                top = [P0(x0 + c, y0, lift), P0(x1 - c, y0 + j[2] * 0.01, lift), P0(x1, y0 + c, lift), P0(x1, y1, thick * 0.35), P0(x0, y1, thick * 0.35), P0(x0, y0 + c, lift)]
                col = int(self.rng.integers(8)); v0 = float(self.rng.integers(2)) * 0.5 + 0.02
                uv = lambda x, y: ((col + 0.10 + 0.8 * np.clip((x - x0) / (x1 - x0), 0, 1)) / 8, v0 + 0.44 * np.clip((y - y0) / (y1 - y0), 0, 1))
                xy = [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1), (x0, y1), (x0, y0 + c)]
                self.face(top, [uv(*q) for q in xy], mat)
                low = [P0(q[0], q[1], lift - thick) for q in xy[:3]] + [P0(xy[5][0], xy[5][1], lift - thick)]
                self.face([low[0], low[1], top[1], top[0]], [uv(x0, y0), uv(x1, y0), uv(x1, y0 + 0.04), uv(x0, y0 + 0.04)], mat)
                self.face([low[1], low[2], top[2], top[1]], [uv(x1 - c, y0), uv(x1, y0), uv(x1, y0 + 0.04), uv(x1 - c, y0 + 0.04)], mat)
                self.face([low[3], low[0], top[0], top[5]], [uv(x0, y0), uv(x0 + c, y0), uv(x0 + c, y0 + 0.04), uv(x0, y0 + 0.04)], mat)
                self.face([low[2], P0(x1, y1, -0.0), top[3], top[2]], [uv(x1, y0), uv(x1, y1), uv(x1, y1), uv(x1, y0)], mat)
                self.face([P0(x0, y1, -0.0), low[3], top[5], top[4]], [uv(x0, y1), uv(x0, y0), uv(x0, y0), uv(x0, y1)], mat)

    def quad(self, a, b, c, d, mat, uvs=None):
        a, b, c, d = (V(*q) for q in (a, b, c, d)); mm = mat["metres"] if "metres" in mat else 1.0
        if uvs is None:
            x = b - a; w = np.linalg.norm(x); x /= max(w, 1e-9); y = (d - a) - x * ((d - a) @ x); h = np.linalg.norm(y); y /= max(h, 1e-9)
            o = self.rng.random(2)
            uvs = [(((q - a) @ x) / mm + o[0], ((q - a) @ y) / mm + o[1]) for q in (a, b, c, d)]
        self.face([a, b, c, d], uvs, mat)

    def panel(self, pts, mat):
        """Any flat shape with the picture upright on it."""
        p = [V(*q) for q in pts]; n = np.cross(p[1] - p[0], p[2] - p[0]); n /= np.linalg.norm(n); mm = mat["metres"]
        x = np.cross(V(0, 0, 1), n); x = V(1, 0, 0) if np.linalg.norm(x) < 1e-3 else x / np.linalg.norm(x); y = np.cross(n, x)
        self.face(p, [((q @ x) / mm, (q @ y) / mm) for q in p], mat)

    def object(self, name, sharp=40):
        me = bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in self.v], [], self.f)
        for m in self.mats: me.materials.append(m)
        me.polygons.foreach_set("material_index", np.array(self.m, np.int32))
        l = me.uv_layers.new(name="UVMap"); l.uv.foreach_set("vector", np.array(self.uv, np.float32).ravel())
        import bmesh
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004); bm.to_mesh(me); bm.free()
        me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool)); me.set_sharp_from_angle(angle=math.radians(sharp))
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
        w = o.modifiers.new("w", "WEIGHTED_NORMAL"); w.keep_sharp = True
        me.update()
        return o


def share(folder, name):
    """Models that use the same painted pictures share the files: the first one keeps them, the others only say their names."""
    path = os.path.join(folder, name + ".mesh")
    data = open(path, "rb").read()
    room = int(data.split(b"|", 2)[1]); head = data[:room].rstrip(b"\0").decode()
    for f in sorted(set(re.findall(r"[\w]+\.webp", head))):
        m = re.search(r"vale_(\w+?)(_n|_k)?\.webp$", f)
        if m and f != m[0]:
            new = m[0]
            head = head.replace(f, new)
            if os.path.exists(os.path.join(folder, new)): os.remove(os.path.join(folder, f))
            else: os.rename(os.path.join(folder, f), os.path.join(folder, new))
    body_ = head.split("\n", 1)[1].encode()
    first = b"arcade-mesh 2|%d|\n" % room
    assert len(first) + len(body_) <= room
    open(path, "wb").write((first + body_).ljust(room, b"\0") + data[room:])


def ship(folder, name, objs):
    arcade_export.export_model(objs, folder, name); share(folder, name)
