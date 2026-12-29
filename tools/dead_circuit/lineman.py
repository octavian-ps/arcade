"""The Lineman: body, skeleton, movements.   blender -b -P lineman.py -- output_folder
He looks along +Y (forwards in Arcade). Movements: stand, walk, run, reach, burn."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from mathutils import noise, Euler, Quaternion
V = Vector


def limb(points, radii, mat=None, sides=6):
    """A tube through the points that is as thick at each of them as said."""
    c = bpy.data.curves.new("limb", "CURVE")
    c.dimensions, c.bevel_depth, c.bevel_resolution, c.resolution_u, c.use_fill_caps = "3D", 1.0, sides // 2, 6, True
    s = c.splines.new("NURBS")
    s.points.add(len(points) - 1)
    for p, q, r in zip(s.points, points, radii):
        p.co, p.radius = (*q, 1), r
    s.use_endpoint_u, s.order_u = True, 3
    o = bpy.data.objects.new("limb", c)
    bpy.context.scene.collection.objects.link(o)
    if mat:
        c.materials.append(mat)
    return o


def solid(objs):
    dep = bpy.context.evaluated_depsgraph_get()
    out = []
    for o in objs:
        m = bpy.data.meshes.new_from_object(o.evaluated_get(dep), depsgraph=dep)
        m.transform(o.matrix_world)
        n = bpy.data.objects.new("part", m)
        bpy.context.scene.collection.objects.link(n)
        out.append(n)
        bpy.data.objects.remove(o)
    bpy.context.view_layer.update()
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for o in out:
        o.select_set(True)
    bpy.context.view_layer.objects.active = out[0]
    if len(out) > 1:
        bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


def blob(at, r, squash=(1, 1, 1), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, radius=r, location=at, rotation=rot)
    o = bpy.context.object
    o.scale = squash
    bpy.context.view_layer.update()
    return o


BONES = {   # name: parent, start, end, how thick
    "hips": (None, (0, 0, 1.10), (0, -0.03, 1.24), 0.12),
    "belly": ("hips", (0, -0.03, 1.24), (0, -0.05, 1.46), 0.09),
    "chest": ("belly", (0, -0.05, 1.46), (0, 0.04, 1.80), 0.16),
    "neck": ("chest", (0, 0.04, 1.80), (0, 0.17, 1.93), 0.05),
    "head": ("neck", (0, 0.17, 1.93), (0, 0.23, 2.18), 0.12)}
for s, n in ((-1, "l"), (1, "r")):
    BONES["shoulder_" + n] = ("chest", (s * 0.04, 0.02, 1.76), (s * 0.22, 0.02, 1.77), 0.06)
    BONES["arm_" + n] = ("shoulder_" + n, (s * 0.22, 0.02, 1.77), (s * 0.29, -0.06, 1.30), 0.05)
    BONES["fore_" + n] = ("arm_" + n, (s * 0.29, -0.06, 1.30), (s * 0.31, 0.08, 0.84), 0.04)
    BONES["hand_" + n] = ("fore_" + n, (s * 0.31, 0.08, 0.84), (s * 0.31, 0.13, 0.66), 0.045)
    BONES["claw_" + n] = ("hand_" + n, (s * 0.31, 0.13, 0.66), (s * 0.30, 0.20, 0.42), 0.05)
    BONES["thigh_" + n] = ("hips", (s * 0.10, 0.0, 1.10), (s * 0.12, 0.05, 0.60), 0.075)
    BONES["shin_" + n] = ("thigh_" + n, (s * 0.12, 0.05, 0.60), (s * 0.12, -0.05, 0.10), 0.055)
    BONES["foot_" + n] = ("shin_" + n, (s * 0.12, -0.05, 0.10), (s * 0.13, 0.17, 0.03), 0.05)


@cached
def skin():
    n = Nodes("skin")
    big, mid, fine = n.noise(4, seed=2), n.noise(16, detail=9, rough=0.65), n.noise(70, detail=4)
    v = n.add("TexVoronoi", feature="DISTANCE_TO_EDGE")
    v.inputs["Scale"].default_value = 21
    n.link(n.co, v.inputs["Vector"])
    cracks = n.math("MULTIPLY", n.ramp(v.outputs[0], (0.0, 1.0), (0.10, 0.0)), n.ramp(big, (0.44, 0), (0.60, 1)))
    base = n.mix(n.ramp(mid, (0.35, 0), (0.65, 1)), (0.028, 0.020, 0.017), (0.165, 0.125, 0.10))
    base = n.mix(n.ramp(big, (0.52, 0.0), (0.68, 0.85)), base, (0.022, 0.018, 0.017))
    base = n.mix(cracks, base, (0.24, 0.018, 0.008))
    h = n.math("SUBTRACT", n.math("ADD", n.math("MULTIPLY", mid, 0.7), n.math("MULTIPLY", fine, 0.15)), n.math("MULTIPLY", cracks, 0.5))
    return n.finish(base, n.mix(cracks, n.ramp(mid, (0.3, 0.42), (0.7, 0.75)), 0.22), 0.0, h, 0.9, 0.02)


@cached
def cloth(c, seed=0.0, bands=()):
    n = Nodes("cloth")
    big, fine = n.noise(5, seed=seed), n.noise(90, detail=2)
    folds = n.noise(9, stretch=(1.5, 1.5, 0.3), seed=seed + 2)
    base = n.mix(n.ramp(big, (0.40, 0), (0.62, 1)), c, tuple(x * 0.12 + 0.006 for x in c))
    rough, metal = 0.9, 0.0
    if bands:
        sep = n.add("SeparateXYZ")
        n.link(n.co, sep.inputs[0])
        on = None
        for z in bands:
            d = n.add("Math", operation="COMPARE")
            n.link(sep.outputs[2], d.inputs[0])
            d.inputs[1].default_value, d.inputs[2].default_value = z, 0.022
            on = d.outputs[0] if on is None else n.math("MAXIMUM", on, d.outputs[0])
        on = n.math("MULTIPLY", on, n.ramp(n.noise(12, seed=5), (0.58, 1), (0.66, 0)))
        base, rough = n.mix(on, base, (0.72, 0.74, 0.70)), n.mix(on, 0.9, 0.30)
    return n.finish(base, rough, metal, n.math("ADD", n.math("MULTIPLY", folds, 0.8), n.math("MULTIPLY", fine, 0.1)), 0.9, 0.03)


def body():
    p = []
    # trunk: a narrow waist under a rib cage that shows
    p.append(limb([(0, -0.01, 1.09), (0, -0.02, 1.17), (0, -0.05, 1.32), (0, -0.05, 1.46), (0, -0.02, 1.62), (0, 0.02, 1.76), (0, 0.06, 1.83)], [0.085, 0.115, 0.075, 0.09, 0.135, 0.13, 0.05]))
    p[-1].scale = (1.12, 1, 1)
    for s in (-1, 1):
        p.append(blob((s * 0.085, 0.0, 1.12), 0.075, (1, 0.9, 1.2)))
        for i in range(8):
            z, w = 1.42 + i * 0.043, 0.128 + 0.032 * math.sin(i / 7 * math.pi) - (0.02 if i > 6 else 0)
            p.append(limb([(s * 0.015, -0.155 + i * 0.006, z + 0.035), (s * w * 0.85, -0.13, z + 0.03), (s * w * 1.12, -0.01, z), (s * w * 0.85, 0.105 + 0.004 * i, z - 0.035), (s * 0.02, 0.120 + 0.004 * i, z - 0.03)], [0.010, 0.0125, 0.0125, 0.012, 0.008]))
        p.append(limb([(s * 0.02, 0.13, 1.76), (s * 0.10, 0.13, 1.785), (s * 0.22, 0.03, 1.80)], [0.012, 0.014, 0.018]))         # collar bone
        p.append(blob((s * 0.105, -0.115, 1.68), 0.075, (0.9, 0.35, 1.25), (0.15, 0, s * 0.35)))                                  # shoulder blade
        # arms, all sinew
        p.append(blob((s * 0.222, 0.02, 1.765), 0.058))
        p.append(limb([(s * 0.10, 0.02, 1.76), (s * 0.20, 0.02, 1.78), (s * 0.245, 0.0, 1.66), (s * 0.27, -0.03, 1.48), (s * 0.29, -0.06, 1.30)], [0.05, 0.048, 0.042, 0.036, 0.030]))
        p.append(blob((s * 0.29, -0.062, 1.30), 0.038))
        p.append(limb([(s * 0.29, -0.06, 1.30), (s * 0.30, -0.015, 1.17), (s * 0.31, 0.04, 0.98), (s * 0.31, 0.085, 0.84), (s * 0.31, 0.105, 0.75)], [0.030, 0.040, 0.027, 0.022, 0.024]))
        p.append(blob((s * 0.31, 0.105, 0.755), 0.052, (0.45, 0.8, 1.25), (0.2, 0, 0)))
        for f, (dy, l, out) in enumerate(((0.045, 0.27, 0.006), (0.016, 0.32, 0.012), (-0.012, 0.31, 0.010), (-0.040, 0.26, 0.0))):
            a = V((s * 0.31, 0.105 + dy, 0.71))
            b = a + V((s * out, 0.03 + dy * 0.6, -l * 0.42))
            c = b + V((s * -0.01, 0.055 + dy * 0.3, -l * 0.32))
            d = c + V((s * -0.02, 0.045, -l * 0.28))
            p.append(limb([a, a.lerp(b, 0.5), b, b.lerp(c, 0.5), c, d], [0.013, 0.011, 0.0145, 0.010, 0.0125, 0.003]))
        p.append(limb([(s * 0.30, 0.13, 0.79), (s * 0.275, 0.18, 0.72), (s * 0.265, 0.20, 0.62)], [0.016, 0.013, 0.004]))
        # legs
        p.append(limb([(s * 0.095, 0, 1.12), (s * 0.115, 0.015, 0.95), (s * 0.12, 0.04, 0.75), (s * 0.12, 0.05, 0.60)], [0.078, 0.074, 0.054, 0.044]))
        p.append(blob((s * 0.12, 0.062, 0.60), 0.052))
        p.append(limb([(s * 0.12, 0.05, 0.60), (s * 0.12, 0.0, 0.45), (s * 0.12, -0.035, 0.25), (s * 0.12, -0.05, 0.08)], [0.044, 0.052, 0.034, 0.030]))
        p.append(limb([(s * 0.12, -0.09, 0.04), (s * 0.12, -0.02, 0.055), (s * 0.128, 0.08, 0.04), (s * 0.135, 0.18, 0.025)], [0.034, 0.042, 0.042, 0.026]))
    for i in range(13):                                                     # the spine
        z = 1.14 + i * 0.055
        y = -0.115 - 0.045 * math.sin((z - 1.1) / 0.75 * math.pi) if z < 1.75 else -0.09 + (z - 1.75) * 0.8
        p.append(blob((0, y, z), 0.021, (0.9, 1.2, 0.8)))
    p.append(limb([(0, -0.02, 1.76), (0, 0.06, 1.85), (0, 0.13, 1.91), (0, 0.17, 1.99)], [0.07, 0.046, 0.042, 0.05]))
    for s in (-1, 1):
        p.append(limb([(s * 0.05, 0.12, 1.80), (s * 0.04, 0.15, 1.88), (s * 0.055, 0.16, 1.99)], [0.010, 0.012, 0.012]))
    return p


def skull():
    p = [blob((0, 0.19, 2.10), 0.105, (0.86, 1.08, 1.06)), blob((0, 0.255, 2.00), 0.066, (0.88, 0.95, 1.15))]
    for s in (-1, 1):
        p.append(limb([(s * 0.082, 0.20, 2.045), (s * 0.072, 0.262, 2.035), (s * 0.03, 0.305, 2.03)], [0.012, 0.016, 0.012]))         # cheek bone
        p.append(limb([(s * 0.075, 0.262, 2.115), (s * 0.04, 0.295, 2.112), (s * 0.008, 0.302, 2.10)], [0.014, 0.019, 0.014]))        # brow
        p.append(limb([(s * 0.068, 0.18, 2.00), (s * 0.062, 0.21, 1.90), (s * 0.035, 0.285, 1.862), (0, 0.300, 1.858)], [0.014, 0.017, 0.019, 0.019]))   # jaw, hangs far too low
        for k in range(2):
            p.append(limb([(s * (0.062 - k * 0.012), 0.262 + k * 0.012, 2.01), (s * (0.060 - k * 0.012), 0.268 + k * 0.01, 1.93), (s * (0.050 - k * 0.012), 0.272 + k * 0.012, 1.875)], [0.006, 0.004, 0.006]))
    o = solid(p)
    r = o.modifiers.new("r", "REMESH")
    r.mode, r.voxel_size = "VOXEL", 0.006
    holes = []
    for s in (-1, 1):
        holes.append(blob((s * 0.038, 0.302, 2.072), 0.030, (1.0, 1.5, 0.95), (0, s * 0.25, 0)))
    holes += [blob((0, 0.318, 2.024), 0.013, (0.9, 1.4, 1.5)), blob((0, 0.285, 1.93), 0.045, (0.85, 1.5, 1.05))]
    for h in holes:
        b = o.modifiers.new("b", "BOOLEAN")
        b.object, b.operation, b.solver = h, "DIFFERENCE", "EXACT"
    out = solid([o])
    for h in holes:
        bpy.data.objects.remove(h)
    return out


def weights(o, only=None):
    names = list(BONES)
    for n in names:
        o.vertex_groups.new(name=n)
    seg = [(V(BONES[n][1]), V(BONES[n][2]), BONES[n][3]) for n in names]
    for v in o.data.vertices:
        if only:
            o.vertex_groups[only].add([v.index], 1, "REPLACE")
            continue
        ws = []
        for i, (a, b, r) in enumerate(seg):
            side = names[i][-2:]
            if (side == "_l" and v.co.x > 0.02) or (side == "_r" and v.co.x < -0.02):
                continue
            t = max(0, min(1, (v.co - a).dot(b - a) / (b - a).length_squared))
            ws.append((((r / max((v.co - a.lerp(b, t)).length, 0.004)) ** 7), i))
        ws = sorted(ws, reverse=True)[:3]
        total = sum(w for w, _ in ws)
        for w, i in ws:
            if w / total > 0.02:
                o.vertex_groups[names[i]].add([v.index], w / total, "REPLACE")


def cover(source, test, thick, mat):
    """Cloth: a copy of the skin where test(centre) is true, a bit bigger."""
    m = source.data.copy()
    o = bpy.data.objects.new("cloth", m)
    bpy.context.scene.collection.objects.link(o)
    import bmesh
    b = bmesh.new()
    b.from_mesh(m)
    bmesh.ops.delete(b, geom=[f for f in b.faces if not test(f.calc_center_median())], context="FACES")
    b.normal_update()
    push = [(v, v.normal * (thick + 0.010 * noise.noise(v.co * 14)) if v.link_faces else V()) for v in b.verts]
    for v, d in push:
        v.co += d
    b.to_mesh(m)
    b.free()
    m.materials.clear()
    m.materials.append(mat)
    s = o.modifiers.new("s", "SOLIDIFY")
    s.thickness, s.offset = 0.006, 1
    return solid([o])


def build():
    flesh = solid(body())
    r = flesh.modifiers.new("r", "REMESH")
    r.mode, r.voxel_size = "VOXEL", 0.009
    flesh.modifiers.new("s", "SMOOTH").iterations = 2
    flesh = solid([flesh])
    head = skull()
    flesh.modifiers.new("d", "DECIMATE").ratio = 4600 / len(flesh.data.polygons) / 2
    head.modifiers.new("d", "DECIMATE").ratio = 2600 / len(head.data.polygons) / 2
    flesh, head = solid([flesh]), solid([head])
    for o in (flesh, head):
        o.data.materials.clear()
        o.data.materials.append(skin())
    jag = lambda c, k: noise.noise(c * k) * 0.10 + noise.noise(c * k * 3.1) * 0.05
    trousers = cover(flesh, lambda c: abs(c.x) < 0.225 and (0.34 if c.x > 0 else 0.62) + jag(c, 11) < c.z < 1.17 + jag(c, 7) * 0.3, 0.016, cloth((0.055, 0.065, 0.085), 3.0))
    vest = cover(flesh, lambda c: abs(c.x) < 0.205 - (0.02 if c.z > 1.7 else 0) and 1.30 + jag(c, 9) * 1.4 < c.z < 1.80 and not (c.y > 0.02 and abs(c.x) < 0.075 + jag(c, 13)) and noise.noise(c * 9 + V((4, 0, 0))) < 0.36, 0.017, cloth((0.55, 0.13, 0.015), 7.0, (1.42, 1.60)))
    rigid = []
    # teeth: too many, too long
    bone = flat((0.42, 0.36, 0.22), 0.35)
    random.seed(3)
    for up in (0, 1):
        for i in range(11):
            a = (i - 5) / 5 * 1.15
            l = random.uniform(0.020, 0.036) if up else random.uniform(0.016, 0.030)
            x, y = 0.044 * math.sin(a), 0.262 + 0.046 * math.cos(a)
            z = 1.978 - l * 0.5 if up else 1.876 + l * 0.5
            bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.0056, radius2=0.0012, depth=l, location=(x, y, z), rotation=(random.uniform(-0.2, 0.2) + (math.pi if up else 0), random.uniform(-0.25, 0.25), 0))
            o = bpy.context.object
            o.data.materials.append(bone)
            rigid.append((o, "head"))
    for s in (-1, 1):                       # a last bit of current in the sockets
        e = blob((s * 0.038, 0.262, 2.070), 0.0048)
        e.data.materials.append(light((1.0, 0.55, 0.22)))
        rigid.append((e, "head"))
    # the hard hat, tilted and burnt
    hat = paint((0.46, 0.27, 0.02), 0.62, dirt=0.95, seed=50.0)
    parts = len(made)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=16, radius=0.135)
    dome = bpy.context.object
    import bmesh
    b = bmesh.new()
    b.from_mesh(dome.data)
    bmesh.ops.delete(b, geom=[v for v in b.verts if v.co.z < -0.002], context="VERTS")
    for v in b.verts:
        v.co = V((v.co.x * 0.92, v.co.y * 1.12, v.co.z * 0.92 - 0.02 * max(0, noise.noise(v.co * 9))))
    b.to_mesh(dome.data)
    b.free()
    dome.data.materials.append(hat)
    dome.modifiers.new("s", "SOLIDIFY").thickness = 0.006
    dome.data.polygons.foreach_set("use_smooth", [True] * len(dome.data.polygons))
    brim = cyl((0, 0.025, 0.0), 0.148, 0.008, hat, bevel=0.003, sides=32)
    brim.scale = (0.93, 1.20, 1)
    ridge = [box((x, 0, 0.118), (0.014, 0.17, 0.014), hat, 0.005) for x in (-0.03, 0.03)]
    lampe = [box((0, 0.158, 0.05), (0.055, 0.035, 0.045), rubber(), 0.008), cyl((0, 0.178, 0.05), 0.020, 0.012, flat((0.25, 0.25, 0.22), 0.1), "y")]
    bpy.context.view_layer.update()
    put = Matrix.Translation((0.012, 0.185, 2.135)) @ Euler((0.16, 0.20, 0.10)).to_matrix().to_4x4()
    for o in [dome, brim] + ridge + lampe:
        o.matrix_world = put @ o.matrix_world
        rigid.append((o, "head"))
    # the wires that hold him
    for i in range(9):
        z, x = random.uniform(1.40, 1.76), random.uniform(-0.10, 0.10)
        l = random.uniform(0.5, 1.25)
        o = limb([(x, -0.09, z), (x * 1.3, -0.20, z + 0.06), (x * 1.9 + random.uniform(-0.06, 0.06), -0.27, z - l * 0.4), (x * 2.2 + random.uniform(-0.08, 0.08), -0.22 - random.random() * 0.12, z - l)],
                 [random.uniform(0.006, 0.011)] * 4, (rubber(), rubber((0.16, 0.02, 0.012)), rubber((0.02, 0.04, 0.12)))[i % 3], 2)
        o.data.resolution_u = 3
        rigid.append((o, "chest"))
    # a cuff with a torn strap: he was tied to the pole
    ring_ = ring((0.31, 0.075, 0.865), 0.030, 0.009, steel(rusty=0.5), major=18, minor=6)
    rigid.append((ring_, "fore_r"))
    done_parts = []
    for o in (flesh, trousers, vest):
        weights(o)
        done_parts.append(o)
    weights(head, "head")
    done_parts.append(head)
    for bone_name in {b for _, b in rigid}:
        o = solid([o for o, b in rigid if b == bone_name])
        weights(o, bone_name)
        done_parts.append(o)
    for o in done_parts:
        o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
        o.data.set_sharp_from_angle(angle=1.0)
    print("PARTS", [len(o.data.polygons) for o in done_parts])
    return done_parts


def skeleton(parts):
    arm = bpy.data.armatures.new("rig")
    rig = bpy.data.objects.new("rig", arm)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for n, (parent, a, b, _) in BONES.items():
        e = arm.edit_bones.new(n)
        e.head, e.tail = a, b
        if parent:
            e.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for o in parts:
        m = o.modifiers.new("rig", "ARMATURE")
        m.object = rig
    return rig


def movement(rig, name, frames, f, poses=12):
    """f(t) with t from 0 to 1 gives {bone: (x, y, z)} in degrees around the world's axes."""
    bpy.context.view_layer.objects.active = rig
    rig.animation_data_create()
    a = bpy.data.actions.new(name)
    rig.animation_data.action = a
    for fr in range(0, frames + 1, 2):
        pose = f(fr / frames)
        for pb in rig.pose.bones:
            x, y, z = pose.get(pb.name, (0, 0, 0))
            rest = pb.bone.matrix_local.to_3x3()
            q = Euler((math.radians(x), math.radians(y), math.radians(z))).to_matrix()
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = (rest.inverted() @ q @ rest).to_quaternion()
        hips = rig.pose.bones["hips"]
        hips.location = (0, 0, 0)
        bpy.context.view_layer.update()
        low = min(min(rig.pose.bones["foot_" + s].tail.z - 0.03, rig.pose.bones["foot_" + s].head.z - 0.10) for s in "lr")
        down = V((0, 0, -low + pose.get("lift", 0)))
        hips.location = hips.bone.matrix_local.to_3x3().inverted() @ down
        for pb in rig.pose.bones:
            pb.keyframe_insert("rotation_quaternion", frame=fr)
        hips.keyframe_insert("location", frame=fr)
    a.use_fake_user, a["poses_per_second"] = True, poses
    a.use_frame_range = True
    a.frame_start, a.frame_end = 0, frames


def wave(t, shift=0.0):
    return math.sin((t + shift) * math.tau)


def stand(t):
    tick = 9 if 0.42 < t < 0.52 else (-6 if 0.70 < t < 0.76 else 0)
    b = wave(t)
    p = {"belly": (-6 + b, 0, 1.5 * wave(t, 0.2)), "chest": (-9 + 2 * b, 2, 0), "neck": (4 - b, 0, 4 * wave(t, 0.1)), "head": (10, 16 + tick, 5 * wave(t, 0.3) + tick),
         "hips": (0, 2, 0), "thigh_l": (6, 0, 0), "shin_l": (-10, 0, 0), "foot_l": (4, 0, 0), "thigh_r": (-3, 0, 0), "shin_r": (-4, 0, 0), "foot_r": (7, 0, 0)}
    for s, n in ((-1, "l"), (1, "r")):
        p["arm_" + n] = (4 + 2 * wave(t, 0.1 * s), s * -5, 0)
        p["fore_" + n] = (14 + 4 * wave(t, 0.3 * s), 0, 0)
        p["claw_" + n] = (14 + 14 * wave(t * 2, 0.2 * s) + tick, 0, 0)
    return p


def stride(t, swing, knee, lean, arm, hang):
    p = {"hips": (lean * 0.35, 3 * wave(t), 7 * wave(t)), "belly": (lean * 0.35, 0, -5 * wave(t)), "chest": (lean * 0.45, -3 * wave(t), -8 * wave(t)),
         "neck": (-lean * 0.45, 0, 3 * wave(t)), "head": (-lean * 0.45 + 4 * wave(t * 2), 9, 4 * wave(t))}
    for s, n, k in ((-1, "l", 0.0), (1, "r", 0.5)):
        a = wave(t, k)                                  # 1 = in front
        bend = max(0.0, wave(t, k + 0.20))              # bent while it comes forward
        p["thigh_" + n] = (swing * a + knee * 0.30 * bend - lean * 0.35, 0, 0)
        p["shin_" + n] = (-8 - knee * bend, 0, 0)
        p["foot_" + n] = (6 + 14 * a * (1 - bend) + knee * 0.2 * bend - swing * a * 0.35, 0, 0)
        p["arm_" + n] = (-arm * a * 0.8 + hang, s * -7, 0)
        p["fore_" + n] = (18 + arm * 0.35 * (1 - a) + hang * 0.5, 0, 0)
        p["claw_" + n] = (20 + 10 * wave(t * 2, k), 0, 0)
    return p


def walk(t):
    p = stride(t, 25, 40, -14, 16, 4)
    p["thigh_r"] = tuple(x * 0.75 for x in p["thigh_r"])            # he drags one leg
    return p


def run(t):
    p = stride(t, 46, 78, -34, 14, 62)                              # both arms reach for you
    p["lift"] = 0.05 * abs(wave(t))
    return p


def reach(t):
    p = stand(t)
    k = 0.88 + 0.12 * wave(t)
    p.update({"belly": (-14 * k, 0, 0), "chest": (-16 * k, 0, 6 * wave(t * 3)), "head": (24 * k, 14 * wave(t * 3), 0), "neck": (12 * k, 0, 0), "thigh_l": (34 * k, 0, 0), "shin_l": (-30 * k, 0, 0), "thigh_r": (-18 * k, 0, 0)})
    for s, n in ((-1, "l"), (1, "r")):
        p["arm_" + n] = (104 * k + 5 * wave(t * 3, 0.2 * s), s * 6, s * 10)
        p["fore_" + n] = (10 + 10 * wave(t * 3), 0, 0)
        p["hand_" + n] = (-30 * k, 0, 0)
        p["claw_" + n] = (-24 * k + 26 * wave(t * 3, 0.3 * s), 0, 0)
    return p


def burn(t):
    j = wave(t * 3)
    p = stand(t)
    p.update({"hips": (6, 0, 8 * wave(t)), "belly": (8, 5 * j, 0), "chest": (10, 0, 18 + 6 * wave(t)), "neck": (-8, 0, 16), "head": (-14, 20 + 6 * j, 34 + 8 * j), "thigh_l": (24, 0, 0), "shin_l": (-34, 0, 0), "thigh_r": (-14, 0, 0), "shin_r": (-14, 0, 0),
              "arm_l": (58 + 6 * j, 0, -24), "fore_l": (98 + 6 * j, 0, -14), "claw_l": (-20 + 14 * j, 0, 0), "arm_r": (74, 0, 26), "fore_r": (84 - 8 * j, 0, 18), "claw_r": (-26 - 14 * j, 0, 0)})
    return p


if __name__ == "__main__":
    fresh()
    parts = build()
    rig = skeleton(parts)
    bpy.context.scene.render.fps = 24
    movement(rig, "stand", 48, stand, 5)
    movement(rig, "walk", 28, walk)
    movement(rig, "run", 16, run)
    movement(rig, "reach", 24, reach, 8)
    movement(rig, "burn", 20, burn, 9)
    if os.environ.get("KEEP_BLEND"):
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.environ["KEEP_BLEND"], "lineman.blend"))
    arcade.export(parts, sys.argv[sys.argv.index("--") + 1], "lineman", 2048)
