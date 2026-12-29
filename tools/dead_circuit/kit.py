"""Small helpers to build things out of code in Blender. Metres, z is up, the front looks along -Y unless said otherwise."""
import bpy, math, os, random, sys
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import arcade_export as arcade

made = []


def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    made.clear()
    MATS.clear()
    random.seed(7)


# ---- materials: paint, rust, dirt and scratches come from noise and from the edges of the model ----
MATS = {}


class Nodes:
    def __init__(self, name):
        self.mat = bpy.data.materials.new(name)
        self.mat.use_nodes = True
        self.t = self.mat.node_tree
        self.main = next(n for n in self.t.nodes if n.type == "BSDF_PRINCIPLED")
        self.co = self.t.nodes.new("ShaderNodeTexCoord").outputs["Object"]

    def add(self, kind, **values):
        n = self.t.nodes.new("ShaderNode" + kind)
        for k, v in values.items():
            setattr(n, k, v)
        return n

    def link(self, a, b):
        self.t.links.new(a, b)

    def noise(self, scale, detail=6, rough=0.55, stretch=None, seed=0.0):
        n = self.add("TexNoise")
        n.inputs["Scale"].default_value, n.inputs["Detail"].default_value = scale, detail
        n.inputs["Roughness"].default_value = rough
        m = self.add("Mapping")
        m.inputs["Location"].default_value = (seed, seed * 1.7, seed * 0.3)
        if stretch:
            m.inputs["Scale"].default_value = stretch
        self.link(self.co, m.inputs["Vector"])
        self.link(m.outputs[0], n.inputs["Vector"])
        return n.outputs[0]

    def ramp(self, value, *stops):
        r = self.add("ValToRGB")
        e = r.color_ramp.elements
        while len(e) < len(stops):
            e.new(0.5)
        for el, (at, c) in zip(e, stops):
            el.position = at
            el.color = (c, c, c, 1) if not hasattr(c, "__len__") else (*c[:3], 1)
        self.link(value, r.inputs[0])
        return r.outputs[0]

    def mix(self, part, a, b):
        m = self.add("Mix", data_type="RGBA")
        for sock, v in ((m.inputs[0], part), (m.inputs[6], a), (m.inputs[7], b)):
            if hasattr(v, "is_output"):
                self.link(v, sock)
            elif hasattr(v, "__len__"):
                sock.default_value = (*v[:3], 1)
            else:
                sock.default_value = v if sock is m.inputs[0] else (v, v, v, 1)
        return m.outputs[2]

    def math(self, op, a, b=0.0, c=None):
        m = self.add("Math", operation=op, use_clamp=op in ("ADD", "MULTIPLY", "SUBTRACT", "MAXIMUM"))
        for sock, v in zip(m.inputs, (a, b, c)):
            if v is None:
                continue
            if hasattr(v, "is_output"):
                self.link(v, sock)
            else:
                sock.default_value = v
        return m.outputs[0]

    def edges(self, radius=0.02):
        """White where the surface bends: paint is worn off there."""
        b, g, d = self.add("Bevel"), self.add("NewGeometry"), self.add("VectorMath", operation="DOT_PRODUCT")
        b.inputs["Radius"].default_value = radius
        self.link(b.outputs[0], d.inputs[0])
        self.link(g.outputs["Normal"], d.inputs[1])
        return self.ramp(d.outputs["Value"], (0.80, 1.0), (0.985, 0.0))

    def finish(self, colour, rough, metal=0.0, bump=None, strength=0.3, depth=0.01):
        for name, v in (("Base Color", colour), ("Roughness", rough), ("Metallic", metal)):
            i = self.main.inputs[name]
            if hasattr(v, "is_output"):
                self.link(v, i)
            else:
                i.default_value = (*v[:3], 1) if hasattr(v, "__len__") else v
        if bump is not None:
            b = self.add("Bump")
            b.inputs["Strength"].default_value, b.inputs["Distance"].default_value = strength, depth
            self.link(bump, b.inputs["Height"])
            self.link(b.outputs[0], self.main.inputs["Normal"])
        return self.mat


def cached(f):
    def g(*a, **k):
        key = f.__name__ + repr(a) + repr(k)
        if key not in MATS:
            MATS[key] = f(*a, **k)
        return MATS[key]
    return g


RUST = ((0.055, 0.018, 0.007), (0.22, 0.075, 0.022), (0.36, 0.15, 0.05))


@cached
def paint(c, rusty=0.35, dirt=0.5, seed=0.0, gloss=0.45):
    """Old paint on steel: chipped at the edges, rust eating in, dirt running down."""
    n = Nodes("paint")
    big, small = n.noise(2.6, seed=seed), n.noise(26, seed=seed + 3)
    runs = n.noise(5, stretch=(6, 6, 0.5), seed=seed + 5)
    spots = n.math("ADD", n.math("MULTIPLY", big, 0.75), n.math("MULTIPLY", small, 0.35))
    rust = n.ramp(n.math("ADD", spots, n.math("MULTIPLY", n.edges(0.018), 0.16 + 0.2 * rusty)), (0.80 - 0.34 * rusty, 0.0), (0.86 - 0.34 * rusty, 1.0))
    base = n.mix(n.math("MULTIPLY", n.ramp(runs, (0.42, 0), (0.72, 1)), dirt), c, tuple(x * 0.32 + 0.008 for x in c))
    base = n.mix(n.ramp(small, (0.3, 0.0), (0.75, 0.28)), base, tuple(min(1, x * 1.35 + 0.02) for x in c))
    brown = n.ramp(n.noise(38, seed=seed + 9), (0.3, RUST[0]), (0.52, RUST[1]), (0.75, RUST[2]))
    h = n.math("SUBTRACT", n.math("MULTIPLY", small, 0.4), n.math("MULTIPLY", rust, 0.35))
    return n.finish(n.mix(rust, base, brown), n.mix(rust, n.ramp(small, (0.3, gloss - 0.1), (0.7, gloss + 0.15)), 0.88), n.math("MULTIPLY", rust, 0.15), h, 0.5, 0.006)


@cached
def steel(c=(0.32, 0.33, 0.34), rough=0.38, rusty=0.25, seed=0.0):
    n = Nodes("steel")
    big, small = n.noise(3, seed=seed), n.noise(40, seed=seed, stretch=(1, 1, 0.15))
    rust = n.ramp(n.math("ADD", big, n.math("MULTIPLY", small, 0.2)), (0.86 - 0.4 * rusty, 0.0), (0.98 - 0.4 * rusty, 1.0))
    brown = n.ramp(n.noise(30, seed=seed + 2), (0.3, RUST[0]), (0.55, RUST[1]), (0.8, RUST[2]))
    base = n.mix(n.ramp(small, (0.35, 0), (0.7, 1)), tuple(x * 0.6 for x in c), c)
    base = n.mix(n.edges(0.012), base, tuple(min(1, x * 1.6) for x in c))
    return n.finish(n.mix(rust, base, brown), n.mix(rust, n.ramp(small, (0.3, rough - 0.1), (0.7, rough + 0.15)), 0.9), n.mix(rust, 1.0, 0.1), small, 0.15, 0.003)


@cached
def concrete(c=(0.30, 0.30, 0.285), wet=0.0, band=None, seed=0.0, stain=0.6):
    """band: (height, colour) paints everything below that height."""
    n = Nodes("concrete")
    big, mid, fine = n.noise(0.9, seed=seed), n.noise(3.2, detail=10, rough=0.62, seed=seed + 2), n.noise(60, detail=3, seed=seed)
    runs = n.noise(3.5, stretch=(4, 4, 0.25), seed=seed + 7)
    v = n.add("TexVoronoi", feature="DISTANCE_TO_EDGE")
    v.inputs["Scale"].default_value = 0.9
    wob = n.add("VectorMath", operation="ADD")
    n.link(n.co, wob.inputs[0])
    nn = n.add("TexNoise")
    nn.inputs["Scale"].default_value = 2.5
    n.link(n.co, nn.inputs["Vector"])
    sc = n.add("VectorMath", operation="SCALE")
    sc.inputs["Scale"].default_value = 0.45
    n.link(nn.outputs[1], sc.inputs[0])
    n.link(sc.outputs[0], wob.inputs[1])
    n.link(wob.outputs[0], v.inputs["Vector"])
    crack = n.math("MULTIPLY", n.ramp(v.outputs[0], (0.0, 1.0), (0.012, 0.0)), n.ramp(big, (0.50, 0), (0.62, 1)))
    holes = n.ramp(n.noise(75, detail=1, seed=seed + 4), (0.70, 0.0), (0.76, 1.0))
    base = n.mix(n.ramp(mid, (0.3, 0), (0.7, 1)), tuple(x * 0.84 for x in c), tuple(min(1, x * 1.12) for x in c))
    base = n.mix(n.ramp(fine, (0.3, 0.35), (0.7, 0.0)), base, tuple(x * 0.55 for x in c))
    rough = n.ramp(mid, (0.3, 0.72 - wet * 0.45), (0.7, 0.95 - wet * 0.3))
    if band:
        sep = n.add("SeparateXYZ")
        n.link(n.co, sep.inputs[0])
        under = n.ramp(n.math("SUBTRACT", 0.5 + band[0], sep.outputs[2]), (0.497, 0.0), (0.503, 1.0))
        chips = n.ramp(n.math("ADD", n.math("MULTIPLY", mid, 0.7), n.math("MULTIPLY", n.noise(14, seed=seed + 1), 0.4)), (0.60, 1.0), (0.63, 0.0))
        on = n.math("MULTIPLY", under, chips)
        base = n.mix(on, base, n.mix(n.ramp(fine, (0.3, 0), (0.7, 1)), tuple(x * 0.8 for x in band[1]), band[1]))
        rough = n.mix(on, rough, 0.45)
    base = n.mix(n.math("MULTIPLY", n.ramp(runs, (0.45, 0), (0.75, 1)), stain), base, (0.035, 0.028, 0.02))
    base = n.mix(n.math("MAXIMUM", crack, n.math("MULTIPLY", holes, 0.6)), base, (0.02, 0.019, 0.018))
    h = n.math("SUBTRACT", n.math("ADD", n.math("MULTIPLY", mid, 0.5), n.math("MULTIPLY", fine, 0.12)), n.math("MAXIMUM", crack, n.math("MULTIPLY", holes, 0.5)))
    return n.finish(base, rough, 0.0, h, 0.55, 0.02)


@cached
def rubber(c=(0.018, 0.018, 0.02), rough=0.6):
    n = Nodes("rubber")
    f = n.noise(50)
    return n.finish(n.mix(n.ramp(n.noise(6), (0.4, 0), (0.7, 0.35)), c, (0.10, 0.09, 0.08)), rough, 0.0, f, 0.15, 0.002)


@cached
def wood(c=(0.24, 0.13, 0.06), seed=0.0):
    n = Nodes("wood")
    g = n.noise(3, detail=8, rough=0.7, stretch=(14, 14, 0.9), seed=seed)
    d = n.noise(2, seed=seed + 1)
    base = n.mix(n.ramp(g, (0.35, 0), (0.65, 1)), tuple(x * 0.35 for x in c), c)
    return n.finish(n.mix(n.ramp(d, (0.45, 0), (0.75, 0.7)), base, (0.03, 0.022, 0.016)), 0.8, 0.0, g, 0.5, 0.006)


@cached
def light(c, strength=1.0):
    n = Nodes("light")
    n.main.inputs["Emission Color"].default_value = (*c, 1)
    n.main.inputs["Emission Strength"].default_value = strength
    n.main.inputs["Roughness"].default_value = 0.2
    return n.mat


@cached
def flat(c, rough=0.6, metal=0.0):
    n = Nodes("flat")
    f = n.noise(18)
    return n.finish(n.mix(n.ramp(f, (0.35, 0.0), (0.7, 0.5)), c, tuple(x * 0.45 for x in c)), rough, metal)


@cached
def stripes(a=(0.62, 0.42, 0.02), b=(0.02, 0.02, 0.02), width=0.14):
    """Black and yellow, for edges one should not walk into."""
    n = Nodes("stripes")
    sep = n.add("SeparateXYZ")
    n.link(n.co, sep.inputs[0])
    m = n.add("Math", operation="FRACT")
    s = n.add("Math", operation="ADD")
    n.link(sep.outputs[0], s.inputs[0])
    n.link(sep.outputs[2], s.inputs[1])
    d = n.add("Math", operation="DIVIDE")
    n.link(s.outputs[0], d.inputs[0])
    d.inputs[1].default_value = width * 2
    n.link(d.outputs[0], m.inputs[0])
    g = n.add("Math", operation="GREATER_THAN")
    n.link(m.outputs[0], g.inputs[0])
    small = n.noise(20)
    worn = n.ramp(n.math("ADD", n.math("MULTIPLY", small, 0.8), n.math("MULTIPLY", n.edges(0.015), 0.25)), (0.52, 0.0), (0.60, 1.0))
    base = n.mix(worn, n.mix(g.outputs[0], a, b), n.ramp(n.noise(30), (0.3, RUST[0]), (0.7, RUST[1])))
    return n.finish(base, n.mix(worn, 0.5, 0.9), 0.0, small, 0.3, 0.004)


# ---- shapes ----
def keep(o, mat, bevel=0.0, smooth=True, seg=2):
    if mat:
        o.data.materials.clear()
        o.data.materials.append(mat)
    if bevel > 0:
        b = o.modifiers.new("bevel", "BEVEL")
        b.width, b.segments, b.limit_method, b.harden_normals = bevel, seg, "ANGLE", False
        b.angle_limit = 0.7
    if smooth and o.type == "MESH":
        for p in o.data.polygons:
            p.use_smooth = True
        w = o.modifiers.new("n", "WEIGHTED_NORMAL")
        w.keep_sharp = True
        o.data.set_sharp_from_angle(angle=0.75)
    made.append(o)
    return o


def box(at, size, mat, bevel=0.008, rot=(0, 0, 0), seg=2):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=rot)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return keep(o, mat, min(bevel, min(size) * 0.4), seg=seg)


def cyl(at, r, h, mat, axis="z", bevel=0.004, sides=24, r2=None, rot=None):
    turn = {"z": (0, 0, 0), "x": (0, math.pi / 2, 0), "y": (math.pi / 2, 0, 0)}[axis]
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r, radius2=r if r2 is None else r2, depth=h, location=at, rotation=rot or turn)
    return keep(bpy.context.object, mat, min(bevel, r * 0.4, h * 0.3))


def ball(at, r, mat, squash=(1, 1, 1), seg=20):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg // 2, radius=r, location=at)
    o = bpy.context.object
    o.scale = squash
    return keep(o, mat)


def ring(at, r, thick, mat, axis="z", major=28, minor=8):
    turn = {"z": (0, 0, 0), "x": (0, math.pi / 2, 0), "y": (math.pi / 2, 0, 0)}[axis]
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=thick, major_segments=major, minor_segments=minor, location=at, rotation=turn)
    return keep(bpy.context.object, mat)


def pipe(points, r, mat, soft=0.5, sides=3, res=5):
    """A pipe or cable through the points. soft: how round its bends are, 0 = sharp."""
    c = bpy.data.curves.new("pipe", "CURVE")
    c.dimensions, c.bevel_depth, c.bevel_resolution, c.resolution_u, c.use_fill_caps = "3D", r, sides, res, True
    if soft <= 0:
        s = c.splines.new("POLY")
        s.points.add(len(points) - 1)
        for p, q in zip(s.points, points):
            p.co = (*q, 1)
    else:
        s = c.splines.new("BEZIER")
        pts = [Vector(p) for p in points]
        out = []
        for i, p in enumerate(pts):
            if 0 < i < len(pts) - 1:
                a, b = (pts[i - 1] - p), (pts[i + 1] - p)
                d = min(a.length, b.length) * soft * 0.9
                pa, pb = p + a.normalized() * d, p + b.normalized() * d
                out += [(pa, pa, pa.lerp(p, 0.55)), (pb, pb.lerp(p, 0.55), pb)]
            else:
                out.append((p, p, p))
        s.bezier_points.add(len(out) - 1)
        for bp, (co, l, r_) in zip(s.bezier_points, out):
            bp.handle_left_type = bp.handle_right_type = "FREE"
            bp.co, bp.handle_left, bp.handle_right = co, l, r_
    o = bpy.data.objects.new("pipe", c)
    bpy.context.scene.collection.objects.link(o)
    c.materials.append(mat)
    made.append(o)
    return o


def hang(a, b, sag, r, mat, n=8):
    """A cable that hangs between two points."""
    a, b = Vector(a), Vector(b)
    return pipe([a.lerp(b, i / n) - Vector((0, 0, sag * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)], r, mat, 0.45, 2, 2)


def words(text, at, size, mat, rot=(math.pi / 2, 0, 0), deep=0.002, bold=True):
    c = bpy.data.curves.new("text", "FONT")
    c.body, c.size, c.align_x, c.align_y, c.extrude, c.resolution_u = text, size, "CENTER", "CENTER", deep, 2
    o = bpy.data.objects.new("text", c)
    o.location, o.rotation_euler = at, rot
    bpy.context.scene.collection.objects.link(o)
    c.materials.append(mat)
    made.append(o)
    return o


def grid(at, w, h, nx, ny, mat, wave, axis="z"):
    """A finely divided plate that wave(x, y) lifts."""
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=nx, y_subdivisions=ny, size=1, location=(0, 0, 0))
    o = bpy.context.object
    for v in o.data.vertices:
        x, y = v.co.x * w, v.co.y * h
        z = wave(x, y)
        v.co = (x, y, z) if axis == "z" else (x, -z, y)
    o.location = at
    return keep(o, mat)


def bolts(points, r, mat, axis="y", h=0.012):
    for p in points:
        cyl(p, r, h, mat, axis, 0.002, 6)


def done(folder, name, size=1024):
    arcade.export(made, folder, name, size)
    if os.environ.get("KEEP_BLEND"):
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.environ["KEEP_BLEND"], name + ".blend"))
