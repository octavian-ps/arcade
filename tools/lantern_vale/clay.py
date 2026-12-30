"""Shapes made of soft bodies that melt into each other, turned into a fine surface, a light model with the same outline,
and pictures baked from one onto the other: colour, bumps, how rough and how metallic. Used by every script in this folder.
Metres, z points up, figures look along -y."""
import bpy, math, os, sys
import numpy as np
import openvdb
from concurrent.futures import ThreadPoolExecutor
from mathutils import Vector, Matrix, Quaternion, Euler
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import arcade_export

pool = ThreadPoolExecutor(12)
V = lambda *a: np.array(a, np.float64)


def rgb(h):
    """'#aabbcc' as the light it stands for."""
    c = np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
    return tuple(np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4))


# ---- noise ----
_perm = np.random.default_rng(7).permutation(256).astype(np.int32)
_perm = np.concatenate([_perm, _perm, _perm])
_rand = np.random.default_rng(8).random(256).astype(np.float32) * 2 - 1


def noise(x, y, z, size=1.0, octaves=1, seed=0):
    """Smooth random numbers from -1 to 1, one bump about every `size` metres."""
    out, much, total = 0.0, 1.0, 0.0
    for o in range(octaves):
        s = 2.0 ** o / size
        a = [np.asarray(v * s + seed * 17.3 + o * 5.1, np.float32) for v in (x, y, z)]
        i = [np.floor(v).astype(np.int32) for v in a]
        f = [v - k for v, k in zip(a, i)]
        f = [v * v * (3 - 2 * v) for v in f]
        i = [k & 255 for k in i]
        def at(dx, dy, dz):
            return _rand[_perm[_perm[_perm[(i[0] + dx) & 255] + ((i[1] + dy) & 255)] + ((i[2] + dz) & 255)]]
        mix = lambda p, q, t: p + (q - p) * t
        n = mix(mix(mix(at(0, 0, 0), at(1, 0, 0), f[0]), mix(at(0, 1, 0), at(1, 1, 0), f[0]), f[1]),
                mix(mix(at(0, 0, 1), at(1, 0, 1), f[0]), mix(at(0, 1, 1), at(1, 1, 1), f[0]), f[1]), f[2])
        out, total, much = out + n * much, total + much, much * 0.5
    return out / total


# ---- bodies: each one is (function of x y z that gives the distance, lowest corner, highest corner) ----
def ball(c, r):
    """r: one radius or three."""
    c, r = V(*c), np.broadcast_to(np.array(r, float), 3)
    if r.min() == r.max():
        f = lambda x, y, z: np.sqrt((x - c[0]) ** 2 + (y - c[1]) ** 2 + (z - c[2]) ** 2) - r[0]
    else:
        def f(x, y, z):
            a, b, d = x - c[0], y - c[1], z - c[2]
            k0 = np.sqrt((a / r[0]) ** 2 + (b / r[1]) ** 2 + (d / r[2]) ** 2)
            k1 = np.sqrt((a / r[0] ** 2) ** 2 + (b / r[1] ** 2) ** 2 + (d / r[2] ** 2) ** 2)
            return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
    return f, c - r, c + r


def turned(body, turn, about=(0, 0, 0)):
    """turn: degrees around x, y, z."""
    f, lo, hi = body
    m = np.array(Euler([math.radians(a) for a in turn]).to_matrix())
    c = V(*about)
    box = np.array([[(lo, hi)[i][0], (lo, hi)[j][1], (lo, hi)[k][2]] for i in (0, 1) for j in (0, 1) for k in (0, 1)])
    box = (box - c) @ m.T + c

    def g(x, y, z):
        a, b, d = x - c[0], y - c[1], z - c[2]
        return f(a * m[0, 0] + b * m[1, 0] + d * m[2, 0] + c[0], a * m[0, 1] + b * m[1, 1] + d * m[2, 1] + c[1], a * m[0, 2] + b * m[1, 2] + d * m[2, 2] + c[2])
    return g, box.min(0), box.max(0)


def moved(body, by):
    f, lo, hi = body
    b = V(*by)
    return (lambda x, y, z: f(x - b[0], y - b[1], z - b[2])), lo + b, hi + b


def box(c, half, soft=0.01):
    c, h = V(*c), V(*half)

    def f(x, y, z):
        q = [np.abs(v - c[i]) - (h[i] - soft) for i, v in enumerate((x, y, z))]
        return np.sqrt(sum(np.maximum(v, 0) ** 2 for v in q)) + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0) - soft
    return f, c - h, c + h


def tube(points, radii, flat=1.0, side=None, groove=0.0, grooves=5):
    """Along a line of points. flat below 1 presses it together across `side` (one direction for all or one for every point).
    groove: how deep the furrows along it are, for strands of hair and folds."""
    p = np.array(points, float)
    r = np.broadcast_to(np.array(radii, float), len(p)).copy()
    n = None if side is None else np.broadcast_to(np.array(side, float), p.shape)

    def f(x, y, z):
        best = None
        for i in range(len(p) - 1):
            a, ab = p[i], p[i + 1] - p[i]
            t = np.clip(((x - a[0]) * ab[0] + (y - a[1]) * ab[1] + (z - a[2]) * ab[2]) / max(ab @ ab, 1e-12), 0, 1)
            vx, vy, vz = x - a[0] - t * ab[0], y - a[1] - t * ab[1], z - a[2] - t * ab[2]
            w = r[i] + (r[i + 1] - r[i]) * t
            if n is not None:
                m = [n[i][k] + (n[i + 1][k] - n[i][k]) * t for k in range(3)]
                s = (vx * m[0] + vy * m[1] + vz * m[2]) * (1 / flat - 1)
                long = np.sqrt((vx + m[0] * s) ** 2 + (vy + m[1] * s) ** 2 + (vz + m[2] * s) ** 2)
                if groove:
                    c = np.cross(ab / max(np.linalg.norm(ab), 1e-9), n[i])
                    u = (vx * c[0] + vy * c[1] + vz * c[2]) / np.maximum(w, 1e-4)
                    w = w * (1 - groove * (0.5 + 0.5 * np.cos(u * math.pi * grooves)))
                d = (long - w) * max(flat, 0.35)
            else:
                d = np.sqrt(vx * vx + vy * vy + vz * vz) - w
            best = d if best is None else np.minimum(best, d)
        return best
    big = r.max()
    return f, p.min(0) - big, p.max(0) + big


def ring(c, rx, ry, thick, tall, tilt=(0, 0, 0)):
    """A band around an upright ellipse: belts, hems, collars."""
    c = V(*c)

    def f(x, y, z):
        a, b = x - c[0], y - c[1]
        k0 = np.sqrt((a / rx) ** 2 + (b / ry) ** 2)
        k1 = np.sqrt((a / rx ** 2) ** 2 + (b / ry ** 2) ** 2)
        d = k0 * (k0 - 1) / np.maximum(k1, 1e-6)
        q0, q1 = np.abs(d) - thick * 0.6, np.abs(z - c[2]) - tall + thick * 0.4
        return np.sqrt(np.maximum(q0, 0) ** 2 + np.maximum(q1, 0) ** 2) + np.minimum(np.maximum(q0, q1), 0) - thick * 0.4
    r = V(rx + thick, ry + thick, tall)
    return turned((f, c - r, c + r), tilt, c) if any(tilt) else (f, c - r, c + r)


def loft(rows, inside=None, folds=0.0, count=9, seed=0, from_z=None):
    """A body of upright ellipses: rows of (z, middle x, middle y, rx, ry). inside: hollow, so thick is the wall.
    folds grow downwards from from_z on, as cloth does."""
    rows = np.array(sorted(rows), float)
    z0, z1 = rows[0, 0], rows[-1, 0]
    rng = np.random.default_rng(seed)
    ph = rng.random(3) * 6.28

    def f(x, y, z):
        zz = np.clip(z, z0, z1)
        i = np.clip(np.searchsorted(rows[:, 0], zz, side="right") - 1, 0, len(rows) - 2)
        t = (zz - rows[i, 0]) / (rows[i + 1, 0] - rows[i, 0])
        t = t * t * (3 - 2 * t) * 0.5 + t * 0.5
        cx, cy, rx, ry = (rows[i, k] + (rows[i + 1, k] - rows[i, k]) * t for k in (1, 2, 3, 4))
        a, b = x - cx, y - cy
        if folds:
            top = z1 if from_z is None else from_z
            much = np.clip((top - z) / max(top - z0, 1e-6), 0, 1) ** 1.3 * folds
            w = np.arctan2(b, a)
            wave = np.sin(w * count + ph[0]) * 0.6 + np.sin(w * (count * 0.5 + 1) // 1 + ph[1]) * 0.25 + np.sin(w * (count + 4) + ph[2]) * 0.3
            rx, ry = rx + much * wave, ry + much * wave
        k0 = np.sqrt((a / rx) ** 2 + (b / ry) ** 2)
        k1 = np.sqrt((a / rx ** 2) ** 2 + (b / ry ** 2) ** 2)
        d = k0 * (k0 - 1) / np.maximum(k1, 1e-6)
        if inside:
            d = np.abs(d + inside / 2) - inside / 2
        e = np.maximum(z0 - z, z - z1)
        soft = 0.004
        return np.sqrt(np.maximum(d + soft, 0) ** 2 + np.maximum(e + soft, 0) ** 2) + np.minimum(np.maximum(d, e) + soft, 0) - soft
    big = np.abs(rows[:, 1:3]).max() + rows[:, 3:].max() + folds * 1.3
    return f, V(rows[:, 1].min() - rows[:, 3].max() - folds * 1.3, rows[:, 2].min() - rows[:, 4].max() - folds * 1.3, z0), V(rows[:, 1].max() + rows[:, 3].max() + folds * 1.3, rows[:, 2].max() + rows[:, 4].max() + folds * 1.3, z1)


def both(body):
    """The same on the other side too (x mirrored)."""
    f, lo, hi = body
    m = max(abs(lo[0]), abs(hi[0]))
    return (lambda x, y, z: f(np.abs(x), y, z)), V(-m, lo[1], lo[2]), V(m, hi[1], hi[2])


def half_space(point, direction):
    """Everything on that side of a plane, to cut with."""
    p, d = V(*point), V(*direction) / np.linalg.norm(direction)
    return (lambda x, y, z: -((x - p[0]) * d[0] + (y - p[1]) * d[1] + (z - p[2]) * d[2])), V(-9, -9, -9), V(9, 9, 9)


def thicker(body, by):
    f, lo, hi = body
    return (lambda x, y, z: f(x, y, z) - by), lo - by, hi + by


def bent(body, much, room=0.0):
    """much(x, y, z) is added to the distance: dents, chips, weave."""
    f, lo, hi = body
    return (lambda x, y, z: f(x, y, z) + much(x, y, z)), lo - room, hi + room


# ---- a sculpture ----
class Clay:
    def __init__(self, name):
        self.name, self.steps, self.last = name, [], None

    def add(self, body, colour="#888888", soft=0.01, rough=0.8, metal=0.0, edge=0.003, tag=0):
        self.steps.append(("add", body, soft, rgb(colour) if isinstance(colour, str) else colour, rough, metal, edge, tag))
        return self

    def cut(self, body, soft=0.005, colour=None):
        self.steps.append(("cut", body, soft, rgb(colour) if colour else None, None, None, 0.003, 0))
        return self

    def paint(self, body, colour, edge=0.003, rough=None, metal=None, much=1.0, tag=0):
        """Only the colour changes where the body is."""
        self.steps.append(("paint", body, much, rgb(colour) if isinstance(colour, str) else colour, rough, metal, edge, tag))
        return self

    def rough_up(self, much):
        """much(x, y, z) is added to the distance of everything so far."""
        self.steps.append(("bend", (much, V(-99, -99, -99), V(99, 99, 99)), 0, None, None, None, 0, 0))
        return self

    def distance(self, x, y, z, colours=False):
        shape = np.broadcast_shapes(np.shape(x), np.shape(y), np.shape(z))
        d = np.full(shape, 9.0, np.float32)
        paint = np.zeros((shape[0], 6), np.float32) if colours else None        # r g b rough metal tag
        for what, (f, lo, hi), soft, colour, rough, metal, edge, tag in self.steps:
            room = max(soft if what != "paint" else 0, 0.01) + (edge if colours else 0) + 0.012
            if colours:                                     # single points
                on = np.flatnonzero((x > lo[0] - room) & (x < hi[0] + room) & (y > lo[1] - room) & (y < hi[1] + room) & (z > lo[2] - room) & (z < hi[2] + room))
                if len(on) == 0:
                    continue
                a = (x[on], y[on], z[on])
            else:                                           # a block: only the part where it is
                s = []
                for v, l, h in zip((x[:, 0, 0], y[0, :, 0], z[0, 0, :]), lo, hi):
                    s.append(slice(int(np.searchsorted(v, l - room)), int(np.searchsorted(v, h + room, side="right"))))
                if any(k.stop <= k.start for k in s):
                    continue
                on = tuple(s)
                a = (x[s[0]], y[:, s[1]], z[:, :, s[2]])
            new = np.asarray(f(*a), np.float32)
            if what == "bend":
                d[on] += new
                continue
            old = d[on]
            if what == "add":
                if soft > 0:
                    h = np.clip(0.5 + 0.5 * (old - new) / soft, 0, 1)
                    d[on] = old + (new - old) * h - soft * h * (1 - h)
                else:
                    d[on] = np.minimum(old, new)
                k = np.clip(0.5 + 0.5 * (old - new) / edge, 0, 1) if colours else None
            elif what == "cut":
                if soft > 0:
                    h = np.clip(0.5 - 0.5 * (old + new) / soft, 0, 1)
                    d[on] = old + (-new - old) * h + soft * h * (1 - h)
                else:
                    d[on] = np.maximum(old, -new)
                k = np.clip(0.5 - 0.5 * (new - 0.002) / edge, 0, 1) if colours and colour else None
            else:
                k = np.clip(0.5 - 0.5 * new / edge, 0, 1) * soft if colours else None
            if k is not None:
                for i, v in enumerate((colour[0], colour[1], colour[2], rough, metal)):
                    if v is not None:
                        paint[on, i] += (v - paint[on, i]) * k
                if tag or what == "add":
                    paint[on, 5] += (tag - paint[on, 5]) * k
        return (d, paint) if colours else d

    def limits(self):
        lo = np.min([s[1][1] for s in self.steps if s[0] == "add"], 0)
        hi = np.max([s[1][2] for s in self.steps if s[0] == "add"], 0)
        return lo - 0.02, hi + 0.02

    def fine(self, cell=0.004, painter=None):
        """The fine surface as an object, coloured at its corners."""
        lo, hi = self.limits()
        n = np.ceil((hi - lo) / cell).astype(int) + 1
        ax = [(lo[i] + np.arange(n[i]) * cell).astype(np.float32) for i in range(3)]
        rows = np.array_split(np.arange(n[0]), max(1, n[0] // 16))
        far = cell * 3
        blocks = list(pool.map(lambda r: np.clip(self.distance(ax[0][r][:, None, None], ax[1][None, :, None], ax[2][None, None, :]), -far, far), rows))
        g = openvdb.FloatGrid(far)
        g.copyFromArray(np.concatenate(blocks).astype(np.float32), tolerance=1e-7)
        points, tris, quads = g.convertToPolygons(isovalue=0.0, adaptivity=0.0)
        points = points * cell + lo
        me = bpy.data.meshes.new(self.name)
        me.from_pydata(points, [], quads)
        parts = np.array_split(points.astype(np.float32), max(1, len(points) // 40000))
        paint = np.concatenate(list(pool.map(lambda p: self.distance(p[:, 0], p[:, 1], p[:, 2], True)[1], parts)))
        me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        me.update()
        nor = np.empty(len(points) * 3, np.float32)
        me.vertices.foreach_get("normal", nor)
        nor = nor.reshape(-1, 3)
        hollow = curvature(me, points, nor, cell)
        colour = paint[:, :3].copy()
        self.paint_over(points, nor, hollow, colour, paint, painter)
        a = me.color_attributes.new("colour", "FLOAT_COLOR", "POINT")
        a.data.foreach_set("color", np.column_stack([np.clip(colour, 0, 4), np.ones(len(colour))]).astype(np.float32).ravel())
        a = me.color_attributes.new("kind", "FLOAT_COLOR", "POINT")
        a.data.foreach_set("color", np.column_stack([paint[:, 3:6], np.ones(len(colour))]).astype(np.float32).ravel())
        return ob

    def paint_over(self, p, nor, hollow, colour, paint, painter):
        """What a painter does with a brush: cool dark hollows, warm light edges, lighter from above, large soft spots."""
        spots = noise(p[:, 0], p[:, 1], p[:, 2], 0.09, 3, 3)[:, None]
        colour *= 1 + 0.16 * spots * np.array([1.0, 0.9, 0.7])
        up = nor[:, 2:3]
        colour *= 1 + 0.10 * up * np.array([1.05, 1.0, 0.9])
        dark, light = np.clip(hollow, 0, 1)[:, None], np.clip(-hollow, 0, 1)[:, None]
        colour *= 1 - dark * np.array([0.50, 0.55, 0.42])
        colour += (colour * 0.55 + 0.02) * light * np.array([1.1, 1.0, 0.8])
        if painter:
            painter(p, nor, hollow, colour, paint)


def curvature(me, p, nor, cell):
    """Above 0 in hollows, below 0 on edges, about 1 where it is strong. Small and larger shapes together."""
    e = np.empty(len(me.edges) * 2, np.int32)
    me.edges.foreach_get("vertices", e)
    a, b = e.reshape(-1, 2).T
    many = np.bincount(a, minlength=len(p)) + np.bincount(b, minlength=len(p))
    def around(v):
        s = np.column_stack([np.bincount(a, v[b, k], len(p)) + np.bincount(b, v[a, k], len(p)) for k in range(v.shape[1])])
        return s / np.maximum(many, 1)[:, None]
    q, out = p, 0
    for steps, scale in ((4, 0.30), (24, 1.1)):
        for _ in range(steps):
            q = around(q)
        out = out + np.clip(np.sum((q - p) * nor, 1) / (cell * scale), -1, 1) * 0.6
    return np.clip(out, -1, 1)


# ---- the light model and its pictures ----
def cycles(samples=16):
    arcade_export.use_graphics_card()
    s = bpy.context.scene
    s.cycles.samples = samples
    s.cycles.use_denoising = False
    s.render.bake.margin = 10
    s.render.bake.use_selected_to_active = True
    s.world = s.world or bpy.data.worlds.new("w")


def light(ob, tris):
    """A copy with about so many triangles."""
    low = ob.copy()
    low.data = ob.data.copy()
    low.name = ob.name + "_low"
    bpy.context.scene.collection.objects.link(low)
    m = low.modifiers.new("d", "DECIMATE")
    m.ratio = min(1, tris / (len(ob.data.polygons) * 2))
    dep = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(low.evaluated_get(dep), depsgraph=dep)
    low.modifiers.clear()
    low.data = me
    for n in [c.name for c in me.color_attributes]:
        me.color_attributes.remove(me.color_attributes[n])
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
    return low


def detail(kind, tree):
    """Fine bumps below the size of the surface, worked out while baking: weave, leather, pores. Gives a height socket and its depth."""
    n, l = tree.nodes, tree.links
    pos = n.new("ShaderNodeTexCoord").outputs["Object"]
    if kind == "cloth":
        t = n.new("ShaderNodeTexNoise"); t.inputs["Scale"].default_value = 260; t.inputs["Detail"].default_value = 3; l.new(pos, t.inputs["Vector"])
        return t.outputs[0], 0.0007
    if kind == "leather":
        v = n.new("ShaderNodeTexVoronoi"); v.inputs["Scale"].default_value = 120; v.feature = "DISTANCE_TO_EDGE"; l.new(pos, v.inputs["Vector"])
        r = n.new("ShaderNodeMath"); r.operation = "MINIMUM"; r.inputs[1].default_value = 0.16; l.new(v.outputs["Distance"], r.inputs[0])
        k = n.new("ShaderNodeMath"); k.operation = "MULTIPLY"; k.inputs[1].default_value = 6; l.new(r.outputs[0], k.inputs[0])
        return k.outputs[0], 0.00035
    if kind in ("skin", "stone", "bark", "wax"):
        t = n.new("ShaderNodeTexNoise"); t.inputs["Scale"].default_value = {"skin": 300, "stone": 26, "bark": 40, "wax": 60}[kind]; t.inputs["Detail"].default_value = 6
        l.new(pos, t.inputs["Vector"])
        return t.outputs[0], {"skin": 0.00012, "stone": 0.012, "bark": 0.008, "wax": 0.002}[kind]
    return None


def fine_material(kind):
    m = bpy.data.materials.new("fine_" + kind)
    m.use_nodes = True
    t = m.node_tree
    b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
    c = t.nodes.new("ShaderNodeVertexColor"); c.layer_name = "colour"
    k = t.nodes.new("ShaderNodeVertexColor"); k.layer_name = "kind"
    g = t.nodes.new("ShaderNodeEmission")
    got = detail(kind, t)
    m["colour"], m["kind"], m["glow"] = c.name, k.name, g.name
    if got:
        bump = t.nodes.new("ShaderNodeBump"); bump.inputs["Distance"].default_value = got[1]; bump.inputs["Strength"].default_value = 1
        t.links.new(got[0], bump.inputs["Height"]); t.links.new(bump.outputs[0], b.inputs["Normal"])
        x = t.nodes.new("ShaderNodeMapRange"); x.inputs["To Min"].default_value = 0.88; x.inputs["To Max"].default_value = 1.08; t.links.new(got[0], x.inputs[0])
        mul = t.nodes.new("ShaderNodeVectorMath"); mul.operation = "SCALE"; t.links.new(c.outputs[0], mul.inputs[0]); t.links.new(x.outputs[0], mul.inputs["Scale"])
        m["colour"] = mul.name
    return m


def unfold(lows, margin=0.004):
    """One layout for all of them together."""
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for o in lows:
        if not o.data.uv_layers:
            o.data.uv_layers.new(name="UVMap")
        o.select_set(True)
    bpy.context.view_layer.objects.active = lows[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.2, island_margin=margin, area_weight=0.0, margin_method="FRACTION")
    bpy.ops.object.mode_set(mode="OBJECT")


def to_srgb(a):
    a = np.clip(a, 0, 1)
    return np.where(a <= 0.0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - 0.055)


def bake(name, pairs, size, kind="cloth", reach=0.012, shade=0.9, dark=(0.42, 0.32, 0.50), others=(), ao_far=0.12, grade=None):
    """pairs: [(fine object, light object)] that share one picture. others: fine objects that only cast shade.
    Returns the material with colour, bumps and kind."""
    cycles()
    s = bpy.context.scene
    unfold([l for _, l in pairs])
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    for _, l in pairs:
        l.data.materials.clear(); l.data.materials.append(m)
    fine = fine_material(kind)
    for h, _ in pairs:
        h.data.materials.clear(); h.data.materials.append(fine)
    seen = {o for h, _ in pairs for o in (h,)} | set(others)
    for o in s.objects:
        o.hide_render = o not in seen
    t = m.node_tree
    out = next(n for n in fine.node_tree.nodes if n.type == "OUTPUT_MATERIAL")
    surface = out.inputs["Surface"].links[0].from_socket
    pics = {}
    for what in ("colour", "kind", "normal", "ao"):
        img = bpy.data.images.new(name + what, size, size, alpha=True, float_buffer=True)
        img.colorspace_settings.name = "Non-Color"
        node = t.nodes.new("ShaderNodeTexImage"); node.image = img; t.nodes.active = node
        if what in ("colour", "kind"):
            fine.node_tree.links.new(fine.node_tree.nodes[fine[what]].outputs[0], fine.node_tree.nodes[fine["glow"]].inputs["Color"])
            fine.node_tree.links.new(fine.node_tree.nodes[fine["glow"]].outputs[0], out.inputs["Surface"])
        else:
            fine.node_tree.links.new(surface, out.inputs["Surface"])
        s.cycles.samples = {"colour": 4, "kind": 1, "normal": 8, "ao": 64}[what]
        s.world.light_settings.distance = ao_far
        for i, (h, l) in enumerate(pairs):
            for o in bpy.context.view_layer.objects:
                o.select_set(False)
            l.hide_render = False
            h.select_set(True); l.select_set(True)
            bpy.context.view_layer.objects.active = l
            bpy.ops.object.bake(type={"colour": "EMIT", "kind": "EMIT", "normal": "NORMAL", "ao": "AO"}[what], use_selected_to_active=True,
                                cage_extrusion=reach, max_ray_distance=reach * 2.5, use_clear=i == 0, margin=10)
            l.hide_render = True
        px = np.empty(size * size * 4, np.float32)
        img.pixels.foreach_get(px)
        pics[what] = px.reshape(size, size, 4)[:, :, :3]
        t.nodes.remove(node)
        bpy.data.images.remove(img)
    ao = np.clip(pics["ao"][:, :, :1], 0, 1) ** 1.2 * shade + (1 - shade)
    c = pics["colour"] * (np.array(dark) * (1 - ao) + ao)
    c = (c * 0.80 + c.dot([0.2126, 0.7152, 0.0722])[:, :, None] * 0.20) * 0.86       # the engine paints strong colours stronger
    if grade:
        c = grade(c)
    return finish(m, name, to_srgb(c), pics["normal"], np.dstack([pics["kind"][:, :, 0] * (1 - 0.12 * (1 - ao[:, :, 0])), pics["kind"][:, :, 1], np.zeros((size, size))]))


def finish(m, name, colour, normal=None, kind=None):
    """Fills a material with pictures the exporter can read without baking again."""
    t = m.node_tree
    b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")

    def tex(px, what, data):
        h, w = px.shape[:2]
        img = bpy.data.images.new(name + "_" + what, w, h, alpha=px.shape[2] == 4, float_buffer=False)
        img.colorspace_settings.name = "Non-Color" if data else "sRGB"
        full = np.ones((h, w, 4), np.float32); full[:, :, :px.shape[2]] = px
        img.pixels.foreach_set(full.ravel()); img.pack()
        n = t.nodes.new("ShaderNodeTexImage"); n.image = img
        return n
    n = tex(colour, "colour", False); t.links.new(n.outputs[0], b.inputs["Base Color"])
    if colour.shape[2] == 4:
        t.links.new(n.outputs[1], b.inputs["Alpha"])
    if kind is not None:
        n = tex(kind, "kind", True); s = t.nodes.new("ShaderNodeSeparateColor"); t.links.new(n.outputs[0], s.inputs[0])
        t.links.new(s.outputs[0], b.inputs["Roughness"]); t.links.new(s.outputs[1], b.inputs["Metallic"])
    if normal is not None:
        n = tex(normal, "normal", True); k = t.nodes.new("ShaderNodeNormalMap"); t.links.new(n.outputs[0], k.inputs["Color"]); t.links.new(k.outputs[0], b.inputs["Normal"])
    return m


def shiny(name, colour, strength=3.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Emission Color"].default_value = rgb(colour) + (1,); b.inputs["Emission Strength"].default_value = strength
    b.inputs["Base Color"].default_value = rgb(colour) + (1,)
    return m


def begin():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30


def out_dir():
    return os.path.abspath(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else os.path.abspath("models")


def picture(path, objs, views, size=(900, 900), lens=60, ground=True):
    """For judging: renders from several sides, next to each other. views: [(turn in degrees, height, middle, distance)]"""
    s = bpy.context.scene
    arcade_export.use_graphics_card()
    s.cycles.samples = 48; s.cycles.use_denoising = True
    for o in s.objects:
        o.hide_render = o not in objs
    s.render.resolution_x, s.render.resolution_y = size
    s.world = s.world or bpy.data.worlds.new("w"); s.world.use_nodes = True
    next(n for n in s.world.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.35, 0.40, 0.55, 1)
    next(n for n in s.world.node_tree.nodes if n.type == "BACKGROUND").inputs[1].default_value = 0.7
    if "key" not in bpy.data.objects:
        for n, turn, e, c in (("key", (50, 0, -35), 3.4, (1, 0.86, 0.68)), ("rim", (60, 0, 150), 1.6, (0.6, 0.75, 1))):
            l = bpy.data.lights.new(n, "SUN"); l.energy = e; l.color = c; l.angle = 0.1
            o = bpy.data.objects.new(n, l); o.rotation_euler = [math.radians(a) for a in turn]; s.collection.objects.link(o)
        c = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); s.collection.objects.link(c); s.camera = c
    for n in ("key", "rim", "cam"):
        bpy.data.objects[n].hide_render = False
    cam = bpy.data.objects["cam"]; cam.data.lens = lens
    s.view_settings.view_transform = "AgX"
    shots = []
    for i, (turn, high, mid, far) in enumerate(views):
        a = math.radians(turn)
        cam.location = Vector(mid) + Vector((math.sin(a) * far, -math.cos(a) * far, high))
        cam.rotation_euler = (Vector(mid) - cam.location).to_track_quat("-Z", "Y").to_euler()
        s.render.filepath = path + ".%d.png" % i
        s.render.image_settings.file_format = "PNG"
        bpy.ops.render.render(write_still=True)
        img = bpy.data.images.load(s.render.filepath)
        px = np.empty(size[0] * size[1] * 4, np.float32); img.pixels.foreach_get(px)
        shots.append(px.reshape(size[1], size[0], 4)); os.remove(s.render.filepath)
    all_ = np.concatenate(shots, 1)
    img = bpy.data.images.new("sheet", all_.shape[1], all_.shape[0], alpha=True); img.pixels.foreach_set(all_.ravel())
    img.filepath_raw = path; img.file_format = "PNG"; img.save()
    print("PICTURE", path)


def outward(me):
    """Is the surface the right way round? Its volume says so."""
    p = np.array([v.co for v in me.vertices]); me.calc_loop_triangles()
    t = np.array([t.vertices[:] for t in me.loop_triangles])
    return float(np.einsum("ij,ij->i", p[t[:, 0]], np.cross(p[t[:, 1]], p[t[:, 2]])).sum() / 6)
