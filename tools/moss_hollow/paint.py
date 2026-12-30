"""Paints with distances: every shape is a function that says how far a pixel is from its edge. That gives soft edges,
round shading, dark outlines and normal maps without any picture from elsewhere. Needs numpy and Pillow."""
import numpy as np
from PIL import Image
LIGHT = np.array([-0.45, -0.62, 0.64])      # from the upper left, towards the one who looks (y goes down)

def hexa(s): return np.array([int(s[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def mix(a, b, t): return a + (b - a) * t
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

class Paper:
    def __init__(s, w, h):
        s.w, s.h = w, h
        s.Y, s.X = np.mgrid[0:h, 0:w].astype(float) + 0.5
        s.rgb = np.zeros((h, w, 3)); s.a = np.zeros((h, w)); s.n = np.zeros((h, w, 3))
    # ---- distances: under 0 is inside ----
    def at(s, x, y, turn=0):                 # coordinates seen from a place, turned by degrees
        c, k = np.cos(np.radians(turn)), np.sin(np.radians(turn)); X, Y = s.X - x, s.Y - y
        return X * c + Y * k, Y * c - X * k
    def oval(s, x, y, rx, ry, turn=0):
        X, Y = s.at(x, y, turn); k = np.hypot(X / rx, Y / ry); g = np.hypot(X / rx ** 2, Y / ry ** 2) + 1e-9
        return np.where(k < 1e-4, -min(rx, ry), k * (k - 1) / g)
    def stick(s, x0, y0, x1, y1, r0, r1=None):      # a line with round ends, thicker on one side
        r1 = r0 if r1 is None else r1; dx, dy = x1 - x0, y1 - y0
        t = np.clip(((s.X - x0) * dx + (s.Y - y0) * dy) / (dx * dx + dy * dy + 1e-9), 0, 1)
        return np.hypot(s.X - x0 - dx * t, s.Y - y0 - dy * t) - (r0 + (r1 - r0) * t)
    def poly(s, pts, round=0):
        d = np.full((s.h, s.w), 1e9); sign = np.ones((s.h, s.w)); n = len(pts)
        for i in range(n):
            (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % n]; ex, ey = x1 - x0, y1 - y0; wx, wy = s.X - x0, s.Y - y0
            t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey + 1e-9), 0, 1); d = np.minimum(d, (wx - ex * t) ** 2 + (wy - ey * t) ** 2)
            a, b, c = s.Y >= y0, s.Y < y1, ex * wy > ey * wx; sign = np.where((a & b & c) | (~a & ~b & ~c), -sign, sign)
        return sign * np.sqrt(d) - round
    def curve(s, pts, r0, r1, steps=14):     # a bent stick through 3 or 4 points
        P = [np.array(p, float) for p in pts]; last = None; d = None
        for i in range(steps + 1):
            t = i / steps; Q = P
            while len(Q) > 1: Q = [Q[k] * (1 - t) + Q[k + 1] * t for k in range(len(Q) - 1)]
            if last is not None:
                q = s.stick(*last, *Q[0], r0 + (r1 - r0) * (i - 1) / steps, r0 + (r1 - r0) * t); d = q if d is None else np.minimum(d, q)
            last = Q[0]
        return d
    @staticmethod
    def join(a, b, k=6): h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
    # ---- painting ----
    def put(s, d, color, round=14, shade=0.55, line=None, wide=2.6, rim=None, alpha=1.0, soft=0.5, bump=None):
        color = np.asarray(color, float); color = np.broadcast_to(color, (s.h, s.w, 3)) if color.ndim == 1 else color
        a = np.clip(0.5 - d / (2 * soft), 0, 1) * alpha
        t = np.clip(1 + d / round, 0, 1); high = np.sqrt(np.clip(1 - t * t, 0, 1)) * round       # as if it was blown up
        if bump is not None: high = high + bump
        gy, gx = np.gradient(high); n = np.dstack([-gx, -gy, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
        lit = (n * LIGHT).sum(2) / LIGHT[2]
        c = color * np.clip(1 + (lit - 1) * shade, 0.25, 1.5)[..., None]
        if rim is not None: c = c + np.asarray(rim) * (np.clip(-n[..., 1] * 0.9 - n[..., 0] * 0.3 - 0.35, 0, 1) * smooth(-7, -1, d))[..., None]
        if line is not None: c = mix(c, np.asarray(line), smooth(-wide - 0.6, -wide + 0.6, d)[..., None])
        s.lay(np.clip(c, 0, 1), a, n)
    def lay(s, c, a, n=None):
        if n is None: n = np.dstack([np.zeros((s.h, s.w)), np.zeros((s.h, s.w)), np.ones((s.h, s.w))])
        c = np.broadcast_to(np.asarray(c, float), (s.h, s.w, 3)); k = a[..., None]
        s.rgb = s.rgb * (1 - k) + c * k; s.n = s.n * (1 - k) + n * k; s.a = s.a * (1 - a) + a
    def on(s, d, color, alpha=1.0, soft=0.7): s.lay(color, np.clip(0.5 - d / (2 * soft), 0, 1) * alpha * s.a, s.n / np.maximum(s.a, 1e-6)[..., None])   # only where something is already
    # ---- results ----
    def picture(s):
        rgb = s.rgb / np.maximum(s.a, 1e-6)[..., None]
        for _ in range(3):                   # the colour runs on under the clear pixels, so no dark rim appears
            hole = s.a < 1e-3
            if not hole.any() or hole.all(): break
            big = sum(np.roll(np.roll(rgb * (~hole)[..., None], i, 0), j, 1) for i in (-1, 0, 1) for j in (-1, 0, 1)); cnt = sum(np.roll(np.roll((~hole) * 1.0, i, 0), j, 1) for i in (-1, 0, 1) for j in (-1, 0, 1))
            rgb = np.where(hole[..., None], big / np.maximum(cnt, 1)[..., None], rgb)
        return Image.fromarray((np.clip(np.dstack([rgb, s.a]), 0, 1) * 255 + 0.5).astype('uint8'), 'RGBA')
    def normals(s):                          # y upwards, as the 2D lamps read them
        n = s.n + (1 - s.a)[..., None] * [0, 0, 1]; n = n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
        return Image.fromarray(((np.dstack([n[..., 0], -n[..., 1], n[..., 2]]) * 0.5 + 0.5) * 255 + 0.5).astype('uint8'), 'RGB')

def noise(w, h, size, seed=0, octaves=3, wrap=True):      # soft clouds from -1 to 1 that repeat
    r = np.random.default_rng(seed); out = np.zeros((h, w)); amp = 1.0; tot = 0
    for o in range(octaves):
        nx, ny = max(1, round(w / size)), max(1, round(h / size)); g = r.uniform(-1, 1, (ny, nx))
        x = np.arange(w) / w * nx; y = np.arange(h) / h * ny; x0, y0 = x.astype(int), y.astype(int); fx, fy = x - x0, y - y0
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy); x1, y1 = (x0 + 1) % nx, (y0 + 1) % ny
        top = g[y0][:, x0] * (1 - fx) + g[y0][:, x1] * fx; low = g[y1][:, x0] * (1 - fx) + g[y1][:, x1] * fx
        out += (top * (1 - fy)[:, None] + low * fy[:, None]) * amp; tot += amp; amp *= 0.5; size = max(size / 2, 1)
    return out / tot

def sheet(papers, cols, path, bump=True, quality=92):
    w, h = papers[0].w, papers[0].h; rows = (len(papers) + cols - 1) // cols
    im = Image.new('RGBA', (w * cols, h * rows)); nm = Image.new('RGB', (w * cols, h * rows), (128, 128, 255))
    for i, p in enumerate(papers):
        at = (i % cols * w, i // cols * h); im.paste(p.picture(), at)
        if bump: nm.paste(p.normals(), at)
    im.save(path + '.png', optimize=True)
    if bump: nm.save(path + '_n.png', optimize=True)
    return im
