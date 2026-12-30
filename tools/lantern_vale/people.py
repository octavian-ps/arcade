"""The hero and the villagers: one body, other faces, hair and clothes.
blender -b --factory-startup -P people.py -- FOLDER NAME [PICTURE.png]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rig import *
from heads import *


def mirror(p):
    return V(-p[0], p[1], p[2])


def skeleton(broad=1.0, hip=1.0, head=1.0):
    j = {"H": V(0, -0.006, 1.533)}
    B = {"hips": ((0, 0.01, 0.89), (0, 0.01, 0.99), None), "spine": ((0, 0.01, 0.99), (0, 0.012, 1.10), "hips"), "chest": ((0, 0.012, 1.10), (0, 0.016, 1.32), "spine"),
         "neck": ((0, 0.016, 1.335), (0, 0.008, 1.425), "chest"), "head": ((0, 0.008, 1.425), (0, 0.0, 1.66), "neck")}
    H = j["H"]
    B["jaw"] = (H + V(0, -0.005, -0.045) * head, H + V(0, -0.085, -0.095) * head, "head")
    for e, s in ((".L", 1), (".R", -1)):
        c = H + EYE * V(s, 1, 1) * head
        B["lid" + e] = (c, c + V(0, -0.05, 0), "head")
    for i, (a, b) in enumerate((((0, 0.10, 1.29), (0, 0.15, 1.10)), ((0, 0.15, 1.10), (0, 0.175, 0.90)), ((0, 0.175, 0.90), (0, 0.19, 0.70)))):
        B["cape%d" % (i + 1)] = (a, b, "cape%d" % i if i else "chest")
    for e, s in ((".L", 1), (".R", -1)):
        m = lambda x, y, z: (s * x, y, z)
        w = 0.152 * broad
        B["shoulder" + e] = (m(0.025, 0.012, 1.300), m(w - 0.008, 0.012, 1.300), "chest")
        B["arm" + e] = (m(w, 0.012, 1.296), m(w + 0.160, 0.018, 1.136), "shoulder" + e)
        B["fore" + e] = (m(w + 0.160, 0.018, 1.136), m(w + 0.312, 0.004, 0.984), "arm" + e)
        B["hand" + e] = (m(w + 0.312, 0.004, 0.984), m(w + 0.372, 0.002, 0.924), "fore" + e)
        B["finger" + e] = (m(w + 0.372, 0.002, 0.924), m(w + 0.400, 0.002, 0.896), "hand" + e)
        B["tip" + e] = (m(w + 0.400, 0.002, 0.896), m(w + 0.425, 0.002, 0.866), "finger" + e)
        B["thumb" + e] = (m(w + 0.330, -0.026, 0.960), m(w + 0.362, -0.060, 0.922), "hand" + e)
        h = 0.090 * hip
        B["thigh" + e] = (m(h, 0.01, 0.870), m(h + 0.004, 0.000, 0.480), "hips")
        B["shin" + e] = (m(h + 0.004, 0.000, 0.480), m(h + 0.006, 0.022, 0.095), "thigh" + e)
        B["foot" + e] = (m(h + 0.006, 0.022, 0.095), m(h + 0.012, -0.095, 0.028), "shin" + e)
        B["toe" + e] = (m(h + 0.012, -0.095, 0.028), m(h + 0.014, -0.165, 0.026), "foot" + e)
    order = ["hips", "spine", "chest", "neck", "head"]
    return {k: B[k] for k in order + [k for k in B if k not in order]}


def P(B, bone, t=0.0, off=(0, 0, 0)):
    a, b = V(*B[bone][0]), V(*B[bone][1])
    return a + (b - a) * t + V(*off)


def line(B, *spots):
    return [P(B, *s) if isinstance(s, tuple) else P(B, s) for s in spots]


def hand(c, B, colour, big=1.0, rough=0.8, thick=0.0, nails=None):
    """The left hand; everything is mirrored afterwards."""
    o = P(B, "hand.L"); d = P(B, "hand.L", 1) - o; d /= np.linalg.norm(d)
    n = V(-d[2], 0, d[0]) * -1; n = n if n[0] < 0 else -n
    t = V(0, -1, 0)
    at = lambda a, b, k=0.0: o + (d * a + t * b + n * k) * big
    add = lambda *a, **k: c.add(both(tube(*a, **k)), colour, 0.007, rough)
    add([at(-0.006, 0), at(0.040, 0.002), at(0.074, 0.0)], [0.0235 * big + thick, 0.0345 * big + thick, 0.0330 * big + thick], flat=0.52, side=n)
    for b, long, r in ((0.0265, 0.054, 0.0098), (0.0092, 0.061, 0.0102), (-0.0090, 0.056, 0.0098), (-0.0262, 0.043, 0.0088)):
        p = [at(0.066, b * 0.95), at(0.066 + long * 0.50, b * 1.05, 0.004), at(0.066 + long * 0.80, b * 1.07, 0.011), at(0.066 + long, b * 1.05, 0.021)]
        c.add(both(tube(p, [r * big + thick, r * 0.98 * big + thick, r * 0.92 * big + thick, r * 0.80 * big + thick])), colour, 0.0035, rough)
    c.add(both(tube([at(0.012, 0.020), at(0.036, 0.044, 0.006), at(0.060, 0.054, 0.012), at(0.078, 0.056, 0.018)], [0.0150 * big, 0.0125 * big + thick, 0.0112 * big + thick, 0.0088 * big + thick])), colour, 0.008, rough)
    return at


def folds(size, much, stretch=(1, 1, 0.45), seed=0):
    return lambda x, y, z: noise(x * stretch[0], y * stretch[1], z * stretch[2], size, 2, seed) * much


def body(B, broad=1.0, belly=0.0, grow=0.0, hip=1.0, legs=True, arms=True):
    """The plain body, a little larger by grow. For the proxy and as the inside of clothes."""
    c = Clay("Body")
    g = grow
    rows = [(0.80, 0, 0.012, 0.090 * hip, 0.080), (0.88, 0, 0.012, 0.140 * hip, 0.108 + belly * 0.3), (1.00, 0, 0.004 - belly * 0.35, 0.120 * (broad + hip) / 2 + belly * 0.5, 0.092 + belly * 0.8), (1.12, 0, 0.004 - belly * 0.2, 0.138 * broad + belly * 0.3, 0.100 + belly * 0.5),
            (1.22, 0, 0.006, 0.150 * broad, 0.104 + belly * 0.1), (1.30, 0, 0.012, 0.130 * broad, 0.084), (1.35, 0, 0.014, 0.064, 0.060)]
    c.add(loft([(z, x, y, a + g, b + g) for z, x, y, a, b in rows]), "#888888", 0)
    c.add(tube(line(B, "neck", ("neck", 1.1)), [0.050 + g, 0.046 + g]), "#888888", 0.03)
    if arms:
        c.add(both(tube(line(B, ("shoulder.L", 0.7), "arm.L", ("arm.L", 0.5), "fore.L", ("fore.L", 0.35), "hand.L"), [0.052 + g, 0.055 * (0.5 + broad / 2) + g, 0.046 * (0.5 + broad / 2) + g, 0.038 + g, 0.041 * (0.5 + broad / 2) + g, 0.024 + g])), "#888888", 0.03)
    if legs:
        c.add(both(tube(line(B, "thigh.L", ("thigh.L", 0.4), "shin.L", ("shin.L", 0.3), "foot.L"), [0.086 * hip + g, 0.078 + g, 0.054 + g, 0.056 + g, 0.036 + g])), "#888888", 0.02)
        c.add(both(tube(line(B, ("foot.L", 0.1, (0, 0.02, -0.04)), ("foot.L", 1), ("toe.L", 0.8)), [0.040 + g, 0.036 + g, 0.028 + g])), "#888888", 0.03)
    return c


def boots(B, colour, sole, cuff, top=0.36, wide=1.0):
    c = Clay("Boots")
    a = P(B, "foot.L")
    x = a[0]
    c.add(both(tube([(x - 0.002, 0.012, top), (x, 0.016, 0.22), a, (x + 0.001, 0.018, 0.065)], [0.069 * wide, 0.062 * wide, 0.050 * wide, 0.050 * wide])), colour, 0, 0.55)
    c.add(both(tube([(x + 0.001, 0.030, 0.045), (x + 0.004, -0.040, 0.050), (x + 0.008, -0.105, 0.040), (x + 0.008, -0.145, 0.034)], [0.044 * wide, 0.043 * wide, 0.046 * wide, 0.034 * wide])), colour, 0.02, 0.5)
    c.cut((lambda x_, y, z: z - 0.004, V(-9, -9, -1), V(9, 9, 0.004)), 0.004)
    s = both(tube([(x + 0.001, 0.034, 0.010), (x + 0.005, -0.045, 0.010), (x + 0.009, -0.112, 0.010), (x + 0.009, -0.150, 0.010)], [0.049 * wide, 0.047 * wide, 0.052 * wide, 0.037 * wide]))
    f, lo, hi = s
    c.add(((lambda a_, b_, z: np.maximum(np.maximum(f(a_, b_, 0.010), z - 0.021), -z)), V(lo[0], lo[1], 0), V(hi[0], hi[1], 0.021)), sole, 0.003, 0.85)
    c.add(both(ring((x - 0.002, 0.012, top - 0.008), 0.071 * wide, 0.071 * wide, 0.012, 0.026, (3, 0, 0))), cuff, 0.006, 0.7)
    c.add(both(ring((x, 0.016, 0.135), 0.053 * wide, 0.055 * wide, 0.007, 0.010, (-12, 0, 0))), cuff, 0.002, 0.6)
    c.add(both(box((x + 0.050 * wide, -0.012, 0.137), (0.006, 0.013, 0.012), 0.003)), "#c79a4a", 0.001, 0.32, 0.9)
    c.rough_up(folds(0.045, 0.0032, (1, 1, 2.2), 5))
    return c


def trousers(B, colour, wide=1.0, low=0.30, hip=1.0):
    c = Clay("Trousers")
    c.add(loft([(0.80, 0, 0.012, 0.100 * hip, 0.085), (0.88, 0, 0.012, 0.150 * hip, 0.114), (1.02, 0, 0.008, 0.130 * hip, 0.104)]), colour, 0, 0.9)
    c.add(both(tube(line(B, "thigh.L", ("thigh.L", 0.45), "shin.L", ("shin.L", (0.48 - low) / 0.385)), [0.092 * hip, 0.084 * wide, 0.066 * wide, 0.064 * wide])), colour, 0.02, 0.9)
    c.rough_up(folds(0.05, 0.006, (1, 1, 1.8), 9))
    return c


def sleeve_end(c, B, colour, at, r, bone="arm.L"):
    """A clean hem around the arm, open below."""
    c.add(both(tube([P(B, bone, at - 0.12), P(B, bone, at)], [r + 0.001, r + 0.003])), colour, 0.003, 0.7)
    d = P(B, bone, 1) - P(B, bone, 0)
    end = half_space(P(B, bone, at), d)
    c.cut((both((lambda x, y, z: np.where(x > 0.1, np.maximum(end[0](x, y, z), 0.0 + tube([P(B, bone, at - 0.2), P(B, bone, at + 0.6)], r * 1.4)[0](x, y, z)), 9), V(0.1, -0.3, 0.8), V(0.7, 0.3, 1.4)))), 0.003)
    c.cut(both(tube([P(B, bone, at - 0.08), P(B, bone, at + 0.3)], r - 0.011)), 0.003)


def gowned(rows, thick=0.013, fold=0.017, count=9, seed=2, from_z=0.98):
    return loft(rows, thick, fold, count, seed, from_z)


# ---- the people ----
class Person:
    def __init__(self, name, **k):
        self.name, self.k = name, k
        self.B = skeleton(k.get("broad", 1.0), k.get("hip", 1.0), k.get("head", 1.0))
        self.sets = {}               # material: [sculptures]
        self.head_at, self.head_size = V(0, -0.006, 1.533), k.get("head", 1.0)

    def into(self, material, clay, tris, cell=0.0030, painter=None, pull=None):
        self.sets.setdefault(material, []).append((clay, tris, cell, painter or getattr(clay, "painter", None), pull))

    def neck_and_head(self, face, skin, extra=None):
        c = placed(face, self.head_at, self.head_size)
        c.add(tube(line(self.B, ("neck", -0.5), ("neck", 0.4), ("head", 0.12)), [0.064, 0.052, 0.050]), skin, 0.022, 0.5)
        if extra:
            extra(c)
        self.into("Skin", c, self.k.get("face_tris", 7500), 0.0019, face.painter, self.pull_head)
        self.face = c

    def on_head(self, material, clay, tris, cell=0.0019):
        self.into(material, placed(clay, self.head_at, self.head_size), tris, cell, None, Rig.all_to(None, "head"))

    def pull_head(self, p, col, w):
        """The jaw and the lids; the rest of the head is stiff."""
        s, at = self.head_size, self.head_at
        q = (p - at) / s
        up = np.clip((p[:, 2] - (at[2] - 0.130 * s)) / 0.05, 0, 1)
        front = q[:, 1] < 0.03
        up = np.where(front, np.clip((p[:, 2] - (at[2] - 0.150 * s)) / 0.03, 0, 1), up)
        w *= (1 - up)[:, None]
        jaw = np.clip((-0.0720 - q[:, 2]) / 0.0025, 0, 1) * np.clip((0.045 - np.abs(q[:, 0])) / 0.022, 0, 1) * np.clip((-0.030 - q[:, 1]) / 0.030, 0, 1) * np.clip((q[:, 2] + 0.135) / 0.02, 0, 1)
        # behind the lips the mouth stays with its own half
        a = np.abs(q[:, 0]) - EYE[0]; b = q[:, 1] - EYE[1]; c = q[:, 2] - EYE[2]
        ro, el, az = np.sqrt(a * a + b * b + c * c), np.arctan2(c, np.sqrt(a * a + b * b)), np.arctan2(a, -b)
        lid = np.clip((EYE_R * 1.42 - ro) / (EYE_R * 0.18), 0, 1) * np.clip((el - 0.0) / 0.1, 0, 1) * np.clip((1.25 - el) / 0.45, 0, 1) * np.clip((1.15 - np.abs(az)) / 0.2, 0, 1)
        w[:, col["jaw"]] += jaw * up
        w[:, col["lid.L"]] += lid * (q[:, 0] > 0) * up; w[:, col["lid.R"]] += lid * (q[:, 0] < 0) * up
        w[:, col["head"]] += np.maximum(up * (1 - jaw - lid), 0)
        return w

    def finish(self, folder, show=None):
        rig = Rig(self.B)
        k = self.k
        plain = body(self.B, k.get("broad", 1), k.get("belly", 0), 0.0, k.get("hip", 1))
        plain.add(ball(self.head_at + V(0, 0, 0.02), (0.09, 0.10, 0.12)), "#888888", 0.03)
        hand(plain, self.B, "#888888", k.get("hands", 1.12))
        rig.proxy(plain)
        fine, lows = {}, []
        for mat, list_ in self.sets.items():
            fine[mat] = [(c.fine(cell, painter), tris, pull) for c, tris, cell, painter, pull in list_]
        every = [f for l in fine.values() for f, _, _ in l]
        lights = {mat: [(f, light(f, tris), pull) for f, tris, pull in l] for mat, l in fine.items()}
        for mat, l in lights.items():
            kind = {"Skin": "skin", "Cloth": "cloth", "Leather": "leather", "Hair": "none"}.get(mat, "none")
            bake(mat, [(f, o) for f, o, _ in l], k.get("size", {}).get(mat, 1024), kind, {"Skin": 0.006}.get(mat, 0.014), others=every, ao_far=0.10)
        for l in lights.values():
            for f, o, pull in l:
                rig.pull(o, pull)
                lows.append(o)
        e = eyeballs("Eyeballs", self.head_at, self.head_size, eye_material("Eyes", k.get("iris", "#3f8f8a")))
        rig.pull(e, rig.all_to("head"))
        lows.append(e)
        for f in every:
            bpy.data.objects.remove(f)
        import moves
        getattr(moves, k.get("moves", "villager"))(rig, k)
        rig.ob.animation_data.action = bpy.data.actions["stand"]
        os.makedirs(folder, exist_ok=True)
        arcade_export.export_model(lows, folder, self.name)
        print("TRIS", self.name, sum(len(o.data.polygons) for o in lows))
        if show:
            for name, t in k.get("show", (("stand", 0.0),)):
                rig.ob.animation_data.action = bpy.data.actions[name]
                a = bpy.data.actions[name].frame_range
                bpy.context.scene.frame_set(int(a[0] + (a[1] - a[0]) * t))
                picture(show.replace(".png", "_%s%d.png" % (name, t * 100)), lows, [(20, 0.25, (0, 0, 0.84), 3.6), (110, 0.25, (0, 0, 0.84), 3.6), (200, 0.35, (0, 0, 0.84), 3.6)], (560, 900), 62)


def hero(folder, show):
    p = Person("hero", moves="hero", head=1.10, size={"Cloth": 2048, "Leather": 1024, "Skin": 1024, "Hair": 1024}, show=(("stand", 0.0), ("run", 0.12)))
    B = p.B
    skin = "#dc9c78"
    p.neck_and_head(head("Head", skin, "#b45a4a", "#6e3018"), skin)
    p.on_head("Hair", tousled("Hair", "#a8482a"), 8000)
    teal, trim, wine, gold = "#2f8088", "#e2ad4c", "#b5402f", "#f0bd58"
    # shirt below
    s = Clay("Shirt")
    s.add(both(tube(line(B, ("arm.L", 0.25), "fore.L", ("fore.L", 0.5), ("fore.L", 0.68)), [0.058, 0.050, 0.050, 0.040])), "#d9cdb4", 0, 0.9)
    s.add(tube(line(B, ("neck", -0.6), ("neck", 0.12)), [0.075, 0.058]), "#d9cdb4", 0.0, 0.9)
    s.rough_up(folds(0.035, 0.007, (1, 1, 1), 3))
    p.into("Cloth", s, 2600)
    # tunic
    t = Clay("Tunic")
    t.add(loft([(0.640, 0, 0.012, 0.222, 0.190), (0.76, 0, 0.012, 0.196, 0.165), (0.88, 0, 0.012, 0.168, 0.136), (1.00, 0, 0.006, 0.137, 0.110), (1.12, 0, 0.004, 0.152, 0.117), (1.22, 0, 0.006, 0.166, 0.120), (1.30, 0, 0.012, 0.146, 0.100), (1.345, 0, 0.014, 0.082, 0.072)],
               0.013, 0.017, 9, 2, 0.98), teal, 0, 0.88)
    sleeve = both(tube(line(B, ("shoulder.L", 0.55), ("arm.L", 0.02), ("arm.L", 0.45), ("arm.L", 0.72)), [0.060, 0.070, 0.064, 0.070]))
    t.add(sleeve, teal, 0.025, 0.88)
    t.rough_up(folds(0.055, 0.0075, (1, 1, 0.55), 21))
    sleeve_end(t, B, trim, 0.72, 0.070)
    t.cut(both((lambda x, y, z: np.maximum(np.abs(x) - 0.004 - (0.86 - z) * 0.20, y), V(-0.1, -0.3, 0.6), V(0.1, 0.0, 0.86))), 0.006)
    t.paint(half_space((0, 0, 0.668), (0, 0, -1)), trim, 0.002, 0.7)
    t.paint(half_space((0, 0, 0.676), (0, 0, -1)), "#123c44", 0.002, 0.9, much=0.0)
    t.paint((lambda x, y, z: np.maximum(np.abs(z - 0.690) - 0.0028, -9), V(-1, -1, 0.68), V(1, 1, 0.70)), trim, 0.0015, 0.6)
    t.paint(both((lambda x, y, z: np.maximum(np.maximum(np.abs(np.abs(x) - 0.016 - (0.86 - z) * 0.20) - 0.012, y), z - 0.86), V(-0.1, -0.3, 0.6), V(0.1, 0.0, 0.86))), trim, 0.002, 0.7)
    p.into("Cloth", t, 6500, 0.0032)
    p.into("Cloth", trousers(B, "#5a4c52", 0.96, 0.345), 2200)
    # cloak with its hood on the shoulders
    k = Clay("Cloak")
    shell = loft([(0.66, 0, 0.075, 0.262, 0.185), (0.90, 0, 0.062, 0.232, 0.168), (1.12, 0, 0.042, 0.208, 0.146), (1.24, 0, 0.026, 0.205, 0.132), (1.315, 0, 0.018, 0.165, 0.108), (1.365, 0, 0.016, 0.085, 0.080)], 0.012, 0.020, 8, 5, 1.25)
    k.add(shell, wine, 0, 0.9)
    k.cut((lambda x, y, z: np.where(z < 1.235, y - 0.028 - np.clip(1.235 - z, 0, 0.2) * 0.12, 9.0), V(-1, -1, 0), V(1, 0.1, 1.24)), 0.010)
    k.cut((lambda x, y, z: np.maximum(np.abs(x) - 0.012 - (1.335 - z) * 0.55, y), V(-0.3, -0.4, 1.0), V(0.3, 0, 1.34)), 0.010)
    k.add(turned(ring((0, 0.022, 1.372), 0.083, 0.080, 0.022, 0.026), (14, 0, 0), (0, 0.022, 1.372)), wine, 0.012, 0.9)
    k.add(tube([(-0.085, 0.060, 1.375), (-0.06, 0.118, 1.350), (0, 0.142, 1.325), (0.06, 0.118, 1.350), (0.085, 0.060, 1.375)], [0.024, 0.034, 0.040, 0.034, 0.024]), wine, 0.02, 0.9)
    k.add(tube([(0, 0.140, 1.315), (0, 0.172, 1.255), (0, 0.176, 1.215)], [0.048, 0.036, 0.012], 0.75, (0, 1, 0)), wine, 0.025, 0.9)
    k.cut(ball((0, 0.085, 1.405), (0.066, 0.052, 0.045)), 0.012, "#4d1916")
    k.rough_up(folds(0.06, 0.006, (1, 1, 0.5), 33))
    k.paint(half_space((0, 0, 0.682), (0, 0, -1)), gold, 0.002, 0.65)
    k.paint((lambda x, y, z: np.abs(z - 0.702) - 0.0028, V(-1, -1, 0.69), V(1, 1, 0.71)), gold, 0.0015, 0.6)
    lamp = lambda x, y, z: np.minimum(np.minimum(np.abs(np.hypot(x, z - 1.02) - 0.058) - 0.0045, np.maximum(np.abs(np.abs(x) * 1.35 + np.abs(z - 1.018) - 0.034) - 0.0045, -9)), np.hypot(x, z - 1.012) - 0.010)
    rays = lambda x, y, z: np.maximum(np.maximum(np.abs(np.mod(np.arctan2(x, z - 1.02) + math.pi / 8, math.pi / 4) - math.pi / 8) * np.hypot(x, z - 1.02) - 0.0038, 0.068 - np.hypot(x, z - 1.02)), np.hypot(x, z - 1.02) - 0.086)
    k.paint((lambda x, y, z: np.maximum(np.minimum(lamp(x, y, z), rays(x, y, z)), 0.05 - y), V(-0.1, 0.05, 0.9), V(0.1, 0.4, 1.15)), gold, 0.0015, 0.55)

    def cloak(q, col, w):
        z = q[:, 2]
        w[:] = 0
        side = np.clip((np.abs(q[:, 0]) - 0.13) / 0.08, 0, 1) * np.clip((z - 1.16) / 0.12, 0, 1)
        spots = [(1.27, "chest"), (1.12, "cape1"), (0.94, "cape2"), (0.74, "cape3")]
        for (a, n), (b, m) in zip(spots, spots[1:]):
            t_ = np.clip((a - z) / (a - b), 0, 1); on = (z <= a) & (z > b)
            w[on, col[n]] += (1 - t_)[on]; w[on, col[m]] += t_[on]
        w[z > 1.27, col["chest"]] = 1; w[z <= 0.74, col["cape3"]] = 1
        for e, s in (("shoulder.L", 1), ("shoulder.R", -1)):
            m = side * 0.6 * (q[:, 0] * s > 0)
            w *= (1 - m)[:, None]; w[:, col[e]] += m
        return w
    p.into("Cloth", k, 4200, 0.0032, None, cloak)
    # leather
    l = boots(B, "#7d4c2e", "#3c2b22", "#a06c42")
    p.into("Leather", l, 3400)
    g = Clay("Gloves")
    at = hand(g, B, "#85532f", 1.12, 0.6, 0.0012)
    a, b = P(B, "fore.L", 0.60), P(B, "fore.L", 1.02)
    g.add(both(tube([a, P(B, "fore.L", 0.8), b], [0.050, 0.043, 0.033])), "#85532f", 0.010, 0.55)
    g.add(both(tube([a, P(B, "fore.L", 0.64)], [0.0535, 0.0535])), "#a9713f", 0.004, 0.6)
    g.add(both(tube([P(B, "fore.L", 0.90), P(B, "fore.L", 0.935)], [0.0405, 0.0395])), "#a9713f", 0.003, 0.6)
    g.rough_up(folds(0.03, 0.0018, (1, 1, 1), 4))
    p.into("Leather", g, 4600, 0.0024)
    h = Clay("Belt")
    h.add(ring((0, 0.008, 0.985), 0.1475, 0.1215, 0.010, 0.0215, (2, 0, 0)), "#4d2f1e", 0, 0.5)
    for z in (0.968, 1.002):
        h.paint((lambda x, y, zz, z=z: np.abs(zz - z) - 0.0016, V(-1, -1, z - 0.004), V(1, 1, z + 0.004)), "#b98a52", 0.001)
    buckle = lambda x, y, z: np.maximum(np.maximum(np.abs(x) - 0.030, np.abs(z - 0.985) - 0.030), -np.maximum(np.abs(x) - 0.019, np.abs(z - 0.985) - 0.018))
    h.add((lambda x, y, z: np.maximum(buckle(x, y, z), np.abs(y + 0.121) - 0.007), V(-0.034, -0.130, 0.95), V(0.034, -0.110, 1.02)), "#d9a441", 0.002, 0.28, 1.0)
    h.add(box((0.0, -0.121, 0.985), (0.022, 0.003, 0.003), 0.002), "#d9a441", 0.001, 0.28, 1.0)
    # strap over the chest, a pouch and a knife roll
    strap = [(math.sin(a_) * (0.178 + 0.0 * a_), -math.cos(a_) * 0.137 + 0.008, 1.135 - 0.155 * math.sin(a_ - 0.0)) for a_ in np.linspace(0, 2 * math.pi, 25)]
    strap = [(x * (1 - 0.18 * max(0, -(z - 1.12) * 6)), y * (1 - 0.06 * max(0, -(z - 1.12) * 6)), z) for x, y, z in strap]
    out = [V(x, y * 1.3, 0) / np.linalg.norm((x, y * 1.3)) for x, y, z in strap]
    h.add(tube(strap, 0.019, 0.32, out), "#5b3823", 0.002, 0.5)
    h.add(turned(box((-0.150, 0.012, 0.915), (0.026, 0.050, 0.052), 0.016), (0, -6, 0), (-0.150, 0.012, 0.915)), "#6e4429", 0.003, 0.6)
    h.add(turned(box((-0.164, 0.012, 0.938), (0.022, 0.053, 0.032), 0.012), (0, -6, 0), (-0.150, 0.012, 0.915)), "#8a5832", 0.002, 0.6)
    h.add(ball((-0.188, 0.012, 0.916), 0.008), "#d9a441", 0.001, 0.3, 1.0)
    p.into("Leather", h, 3600, 0.0026, None, lambda q, col, w: belt(q, col, w))
    p.finish(folder, show)


def belt(q, col, w):
    """Stiff leather: follows the back, not the legs."""
    for n in ("thigh.L", "thigh.R"):
        w[:, col["hips"]] += w[:, col[n]]; w[:, col[n]] = 0
    for n in ("arm.L", "arm.R", "shoulder.L", "shoulder.R"):
        w[:, col["chest"]] += w[:, col[n]]; w[:, col[n]] = 0
    return w


def elder(folder, show):
    p = Person("elder", head=1.12, hip=1.12, broad=0.92, belly=0.012, iris="#6a7f93", size={"Cloth": 2048})
    B = p.B
    skin = "#dba487"
    p.neck_and_head(head("Head", skin, "#b8685c", "#b9b4b2", age=1.0, wide=0.98, jaw=0.95, nose=1.18, eyes=(0.36, 0.36, 0.74, 0.02), brows=(-0.5, 0.9), smile=0.006, ear=1.1), skin,
                    lambda c: hand(c, B, skin, 1.02, 0.55))
    p.on_head("Hair", bun("Hair", "#cfc9c6"), 6500)
    plum, cream, gold, rose = "#7d4a72", "#e6d7bb", "#dca544", "#b45a58"
    d = Clay("Dress")
    d.add(gowned([(0.035, 0, 0.02, 0.300, 0.270), (0.30, 0, 0.02, 0.262, 0.232), (0.60, 0, 0.016, 0.218, 0.186), (0.86, 0, 0.012, 0.180, 0.148), (1.00, 0, 0.006, 0.142, 0.118), (1.12, 0, 0.000, 0.150, 0.124), (1.22, 0, 0.004, 0.154, 0.122), (1.30, 0, 0.012, 0.136, 0.098), (1.345, 0, 0.014, 0.078, 0.070)], 0.013, 0.026, 11, 7, 0.96), plum, 0, 0.9)
    d.add(both(tube(line(B, ("shoulder.L", 0.55), ("arm.L", 0.05), ("arm.L", 0.7), ("fore.L", 0.3), ("fore.L", 0.8)), [0.060, 0.066, 0.056, 0.058, 0.066])), plum, 0.025, 0.9)
    d.rough_up(folds(0.055, 0.008, (1, 1, 0.5), 11))
    sleeve_end(d, B, cream, 0.86, 0.066, "fore.L")
    d.paint(half_space((0, 0, 0.075), (0, 0, -1)), gold, 0.002)
    d.paint((lambda x, y, z: np.abs(z - 0.115) - 0.004, V(-1, -1, 0.1), V(1, 1, 0.13)), gold, 0.002)
    apron = lambda x, y, z: np.maximum(np.maximum(np.abs(x) - 0.075 - (0.99 - z) * 0.09, y + 0.02), np.maximum(z - 0.985, 0.20 - z))
    d.paint((apron, V(-0.3, -0.5, 0.2), V(0.3, 0, 1)), cream, 0.002, 0.85)
    d.paint((lambda x, y, z: np.maximum(np.maximum(np.abs(z - 0.255) - 0.004, np.abs(x) - 0.075 - (0.99 - z) * 0.09), y + 0.02), V(-0.3, -0.5, 0.24), V(0.3, 0, 0.27)), rose, 0.0015)
    p.into("Cloth", d, 7500, 0.0034)
    s = Clay("Shawl")
    s.add(loft([(1.015, 0, 0.022, 0.232, 0.178), (1.12, 0, 0.018, 0.222, 0.158), (1.22, 0, 0.018, 0.212, 0.142), (1.30, 0, 0.018, 0.172, 0.112), (1.355, 0, 0.016, 0.092, 0.084)], 0.013, 0.014, 10, 12, 1.25), gold, 0, 0.92)
    s.cut((lambda x, y, z: np.maximum(np.abs(x) - 0.004 - (1.24 - z) * 0.75, y), V(-0.3, -0.4, 1.0), V(0.3, 0, 1.24)), 0.010)
    s.cut((lambda x, y, z: z - 1.035 - 0.012 * np.abs(np.sin(np.arctan2(y, x) * 34)), V(-1, -1, 0.9), V(1, 1, 1.06)), 0.003)
    s.rough_up(folds(0.05, 0.006, (1, 1, 0.6), 13))
    s.paint((lambda x, y, z: np.abs(z - 1.085) - 0.007, V(-1, -1, 1.07), V(1, 1, 1.1)), rose, 0.002)
    s.paint((lambda x, y, z: np.maximum(np.abs(np.mod(np.arctan2(y, x) * 14, 2) - 1) * 0.02 + np.abs(z - 1.130) - 0.018, -9), V(-1, -1, 1.1), V(1, 1, 1.16)), cream, 0.002)
    s.add(ball((0, -0.128, 1.235), (0.017, 0.010, 0.017)), "#5fc0b0", 0.002, 0.2, 0.0)
    p.into("Cloth", s, 4200, 0.0030)
    b = boots(B, "#5b4033", "#33261f", "#7a5a48", 0.22, 0.9)
    p.into("Leather", b, 1600)
    g = Clay("Glasses")
    for s_ in (-1, 1):
        c_ = EYE * V(s_, 1, 1) + V(s_ * 0.003, -0.037, -0.004)
        g.add(tube([c_ + V(math.sin(a) * 0.030, 0.006 * abs(math.sin(a)) * (1 if math.sin(a) * s_ > 0 else 0), math.cos(a) * 0.028) for a in np.linspace(0, TAU_, 25)], 0.0021), "#d9a441", 0, 0.3, 1.0)
        g.add(tube([(s_ * 0.073, -0.096, 0.000), (s_ * 0.098, -0.060, 0.004), (s_ * 0.108, 0.010, 0.004)], 0.0019), "#d9a441", 0.001, 0.3, 1.0)
    g.add(tube([(-0.014, -0.103, 0.001), (0, -0.106, 0.004), (0.014, -0.103, 0.001)], 0.0020), "#d9a441", 0.001, 0.3, 1.0)
    p.on_head("Leather", g, 1500, 0.0016)
    p.finish(folder, show)


TAU_ = 2 * math.pi


def smith(folder, show):
    p = Person("smith", head=1.10, broad=1.30, hip=1.16, belly=0.050, hands=1.32, iris="#7a5230")
    B = p.B
    skin = "#b0714c"

    def arms(c):
        hand(c, B, skin, 1.32, 0.55)
        c.add(both(tube(line(B, ("arm.L", 0.6), "fore.L", ("fore.L", 0.35), ("fore.L", 1.03)), [0.060, 0.056, 0.064, 0.036])), skin, 0.012, 0.55)
        c.add(tube(line(B, ("neck", -0.6), ("neck", 0.6)), [0.078, 0.062]), skin, 0.02)
    p.neck_and_head(head("Head", skin, "#93503c", "#2b1c17", wide=1.07, jaw=1.30, nose=1.42, eyes=(0.36, 0.34, 0.70, 0.06), brows=(0.35, 1.9), ear=1.2, age=0.45), skin, arms)
    p.on_head("Hair", beard("Hair", "#33211b"), 7000)
    rust, hide = "#a8553a", "#6f4a30"
    s = Clay("Shirt")
    s.add(gowned([(0.74, 0, 0.010, 0.205, 0.175), (0.88, 0, 0.004, 0.200, 0.172), (1.00, 0, -0.012, 0.200, 0.174), (1.12, 0, -0.004, 0.204, 0.160), (1.22, 0, 0.004, 0.210, 0.138), (1.30, 0, 0.012, 0.186, 0.110), (1.350, 0, 0.014, 0.090, 0.080)], 0.014, 0.008, 9, 4, 0.9), rust, 0, 0.9)
    s.add(both(tube(line(B, ("shoulder.L", 0.6), ("arm.L", 0.05), ("arm.L", 0.5), ("arm.L", 0.92)), [0.070, 0.086, 0.078, 0.076])), rust, 0.03, 0.9)
    s.rough_up(folds(0.06, 0.010, (1, 1, 0.7), 17))
    sleeve_end(s, B, "#c2714f", 0.95, 0.077)
    s.cut((lambda x, y, z: np.maximum(np.abs(x) - (z - 1.20) * 0.32, y), V(-0.1, -0.3, 1.2), V(0.1, 0, 1.36)), 0.004)
    p.into("Cloth", s, 5500, 0.0034)
    p.into("Cloth", trousers(B, "#4d4a55", 1.12, 0.33, 1.18), 2400)
    p.into("Leather", boots(B, "#4a3226", "#2a1f1a", "#6a4a34", 0.35, 1.14), 3000)
    a = Clay("Apron")
    a.add(gowned([(0.44, 0, 0.000, 0.262, 0.242), (0.70, 0, 0.000, 0.232, 0.212), (0.88, 0, -0.002, 0.218, 0.194), (1.00, 0, -0.014, 0.216, 0.192), (1.12, 0, -0.006, 0.216, 0.176), (1.25, 0, 0.002, 0.216, 0.146)], 0.013, 0.007, 7, 9, 0.9), hide, 0, 0.6)
    a.cut((lambda x, y, z: np.where(z > 1.0, 0.150 + (1.0 - z) * 0.18 - np.abs(x), y - 0.01 * 0), V(-1, -1, 1.0), V(1, 1, 1.5)), 0.008)
    a.cut((lambda x, y, z: np.where(z <= 1.004, -(y - 0.02), 9.0) * -1 * -1 if False else np.where(z <= 1.004, 0.02 - y, 9.0), V(-1, -1, 0), V(1, 1, 1.004)), 0.008)
    a.cut((lambda x, y, z: np.where(z > 1.0, -y - 0.0, 9.0), V(-1, 0, 1.0), V(1, 1, 1.5)), 0.008)
    a.rough_up(folds(0.09, 0.005, (1, 1, 1), 8))
    a.add(ring((0, 0.0, 0.985), 0.222, 0.196, 0.008, 0.017), "#3f291c", 0.002, 0.5)
    for s_ in (-1, 1):
        a.add(tube([(s_ * 0.100, -0.138, 1.235), (s_ * 0.112, -0.118, 1.300), (s_ * 0.098, -0.040, 1.352), (s_ * 0.080, 0.070, 1.330), (s_ * 0.04, 0.140, 1.20), (-s_ * 0.10, 0.176, 1.02)], 0.015, 0.35, [(0, -1, 0.2), (0, -0.9, 0.5), (0, -0.2, 1), (0, 0.6, 0.8), (0, 1, 0.2), (0, 1, 0.1)]), "#54382a", 0.002, 0.55)
        a.add(ball((s_ * 0.100, -0.146, 1.225), 0.011), "#c79a4a", 0.001, 0.3, 1.0)
    a.add(turned(box((0.10, -0.226, 0.80), (0.052, 0.010, 0.055), 0.008), (-3, 0, 20), (0.10, -0.206, 0.80)), "#7f5638", 0.004, 0.6)
    p.into("Leather", a, 5200, 0.0032, None, lambda q, col, w: belt(q, col, w) if False else w)
    p.finish(folder, show)


def fisher(folder, show):
    p = Person("fisher", head=1.30, broad=0.90, hip=1.0, hands=1.12, iris="#7a4f2a")
    B = p.B
    skin = "#e6ad86"

    def arms(c):
        hand(c, B, skin, 1.10, 0.55)
        c.add(both(tube(line(B, ("fore.L", 0.2), ("fore.L", 1.03)), [0.036, 0.024])), skin, 0.012, 0.55)
    f = head("Head", skin, "#c46a58", "#a87638", wide=1.04, jaw=0.95, nose=0.92, eyes=(0.52, 0.44, 0.78, 0.08), blush=1.3, brows=(-0.4, 1.0), smile=0.008, ear=1.25)
    old = f.painter

    def freckles(q, nor, hollow, colour, paint):
        old(q, nor, hollow, colour, paint)
        rng = np.random.default_rng(3)
        for _ in range(26):
            x, z = rng.uniform(-0.060, 0.060), rng.uniform(-0.044, -0.022)
            d = np.hypot(q[:, 0] - x, q[:, 2] - z)
            k = np.clip((rng.uniform(0.0014, 0.0026) - d) / 0.001, 0, 1) * (q[:, 1] < -0.05) * 0.55
            colour[:] = colour * (1 - k[:, None]) + np.array(rgb("#a85a38")) * k[:, None]
    f.painter = freckles
    p.neck_and_head(f, skin, arms)
    p.on_head("Hair", tousled("Hair", "#d29a4a", 11), 6000)
    p.on_head("Straw", straw_hat(), 5000, 0.0026)
    white, stripe, green = "#efe6d2", "#4f7fa0", "#6d8a4a"
    s = Clay("Shirt")
    s.add(gowned([(0.90, 0, 0.010, 0.140, 0.112), (1.00, 0, 0.006, 0.134, 0.108), (1.12, 0, 0.004, 0.140, 0.112), (1.22, 0, 0.006, 0.148, 0.114), (1.30, 0, 0.012, 0.130, 0.094), (1.350, 0, 0.014, 0.076, 0.070)], 0.013, 0.004, 9, 4, 0.9), white, 0, 0.9)
    s.add(both(tube(line(B, ("shoulder.L", 0.55), ("arm.L", 0.05), ("arm.L", 0.6), ("fore.L", 0.2)), [0.054, 0.062, 0.056, 0.056])), white, 0.025, 0.9)
    s.rough_up(folds(0.05, 0.007, (1, 1, 0.7), 19))
    s.paint((lambda x, y, z: (np.abs(np.mod(z * 1.0 + 0 * x, 0.046) - 0.023) - 0.008), V(-1, -1, 0.8), V(1, 1, 1.34)), stripe, 0.002)
    sleeve_end(s, B, white, 0.30, 0.056, "fore.L")
    p.into("Cloth", s, 4200, 0.0030)
    o = Clay("Overalls")
    o.add(loft([(0.79, 0, 0.012, 0.110, 0.092), (0.88, 0, 0.010, 0.162, 0.128), (1.00, 0, 0.006, 0.152, 0.124), (1.10, 0, 0.004, 0.150, 0.123)]), green, 0, 0.9)
    o.add(loft([(1.06, 0, 0.004, 0.152, 0.124), (1.24, 0, 0.006, 0.160, 0.128)], 0.012), green, 0.004, 0.9)
    o.cut((lambda x, y, z: np.maximum(1.105 - z, np.maximum(0.088 - np.abs(x), -9)), V(-1, -1, 1.1), V(1, 1, 1.4)), 0.006)
    o.cut((lambda x, y, z: np.maximum(1.105 - z, 0.0 - y), V(-1, 0, 1.1), V(1, 1, 1.4)), 0.006)
    o.add(both(tube(line(B, "thigh.L", ("thigh.L", 0.45), "shin.L", ("shin.L", 0.30)), [0.098, 0.088, 0.078, 0.082])), green, 0.02, 0.9)
    o.rough_up(folds(0.055, 0.008, (1, 1, 1.3), 23))
    for s_ in (-1, 1):
        o.add(tube([(s_ * 0.070, -0.134, 1.215), (s_ * 0.078, -0.112, 1.290), (s_ * 0.072, -0.030, 1.352), (s_ * 0.060, 0.070, 1.325), (s_ * 0.030, 0.132, 1.20), (-s_ * 0.05, 0.142, 1.10)], 0.0165, 0.35, [(0, -1, 0.2), (0, -0.9, 0.5), (0, -0.2, 1), (0, 0.6, 0.8), (0, 1, 0.2), (0, 1, 0.1)]), "#5c763d", 0.002, 0.85)
        o.add(ball((s_ * 0.070, -0.143, 1.205), 0.011), "#c79a4a", 0.001, 0.3, 1.0)
    o.add(box((0, -0.130, 1.150), (0.045, 0.010, 0.038), 0.008), "#7f9d58", 0.004, 0.9)
    o.add(turned(box((0.075, -0.082, 0.545), (0.030, 0.012, 0.030), 0.006), (4, 0, 8), (0.07, -0.08, 0.54)), "#c46a4a", 0.003, 0.9)
    p.into("Cloth", o, 5000, 0.0030)
    p.into("Leather", boots(B, "#c08a3a", "#5a4226", "#d6a552", 0.33, 1.08), 3000)
    p.finish(folder, show)


if __name__ == "__main__":
    begin()
    a = sys.argv[sys.argv.index("--") + 1:]
    globals()[a[1]](a[0], a[2] if len(a) > 2 else None)
