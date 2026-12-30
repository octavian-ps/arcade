# The little figure the tests use: 105 bones (80 of them are its tail), four materials, one of them cut out, six movements.
# blender -b --factory-startup -P tools/figures/make_bot.py -- FOLDER    writes bot.blend, bot.glb and bot.fbx
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Quaternion, Euler
out = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 30
N = 64
y, x = np.mgrid[0:N, 0:N] / N

def picture(name, a, data=False):
    im = bpy.data.images.new(name, N, N, alpha=a.shape[2] == 4, is_data=data)
    px = np.ones((N, N, 4), np.float32); px[:, :, :a.shape[2]] = a
    im.pixels.foreach_set(px.ravel()); im.filepath_raw = os.path.join(out, name + ".png"); im.file_format = "PNG"; im.save(); im.pack()
    return im

def material(name, colour, rough=0.6, metal=0.0, normal=None, glow=None, cut=False):
    m = bpy.data.materials.new(name)
    if not m.node_tree: m.use_nodes = True
    t = m.node_tree; b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
    def tex(im):
        n = t.nodes.new("ShaderNodeTexImage"); n.image = im; return n
    if isinstance(colour, tuple): b.inputs["Base Color"].default_value = colour + (1,)
    else:
        c = tex(colour); t.links.new(c.outputs["Color"], b.inputs["Base Color"])
        if cut: t.links.new(c.outputs["Alpha"], b.inputs["Alpha"])
    b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = rough, metal
    if normal:
        n = t.nodes.new("ShaderNodeNormalMap"); t.links.new(tex(normal).outputs["Color"], n.inputs["Color"]); t.links.new(n.outputs[0], b.inputs["Normal"])
    if glow: b.inputs["Emission Color"].default_value = glow + (1,); b.inputs["Emission Strength"].default_value = 3
    return m

check = ((np.floor(x * 8) + np.floor(y * 8)) % 2)[..., None]
bump = np.sin(x * 2 * np.pi * 8) * 0.4
cloth = material("Cloth", picture("cloth", np.array([.15, .4, .7]) * (.6 + .4 * check)), .8, 0, picture("cloth_n", np.dstack([.5 + bump * .5, np.full_like(x, .5), np.sqrt(1 - bump ** 2) * .5 + .5]), True))
steel = material("Steel", (.7, .7, .75), .25, 1.0)
lamp = material("Lamp", (.05, .1, .1), .2, 0, glow=(.2, 1, .6))
hole = (np.hypot(x * 4 % 1 - .5, y * 4 % 1 - .5) > .28).astype(float)
net = material("Net", picture("net", np.dstack([np.full_like(x, .9), np.full_like(x, .5), np.full_like(x, .1), hole])), cut=True)

B = {}          # name: (head, tail, parent)
B["hips"] = ((0, 0, .95), (0, 0, 1.1), None); B["spine"] = ((0, 0, 1.1), (0, 0, 1.25), "hips"); B["chest"] = ((0, 0, 1.25), (0, 0, 1.48), "spine")
B["neck"] = ((0, 0, 1.48), (0, 0, 1.56), "chest"); B["head"] = ((0, 0, 1.56), (0, 0, 1.82), "neck")
for s, e in ((1, ".L"), (-1, ".R")):
    B["shoulder" + e] = ((s * .04, 0, 1.44), (s * .17, 0, 1.44), "chest"); B["upper_arm" + e] = ((s * .18, 0, 1.44), (s * .45, .01, 1.44), "shoulder" + e)
    B["forearm" + e] = ((s * .45, .01, 1.44), (s * .70, 0, 1.44), "upper_arm" + e); B["hand" + e] = ((s * .70, 0, 1.44), (s * .80, 0, 1.44), "forearm" + e)
    B["thumb" + e] = ((s * .72, -.03, 1.44), (s * .78, -.07, 1.44), "hand" + e); B["finger" + e] = ((s * .80, 0, 1.44), (s * .88, 0, 1.44), "hand" + e)
    B["thigh" + e] = ((s * .1, 0, .93), (s * .1, -.01, .5), "hips"); B["shin" + e] = ((s * .1, -.01, .5), (s * .1, 0, .09), "thigh" + e)
    B["foot" + e] = ((s * .1, 0, .09), (s * .1, -.13, .03), "shin" + e); B["toe" + e] = ((s * .1, -.13, .03), (s * .1, -.2, .03), "foot" + e)
for i in range(80):
    B["tail%02d" % i] = ((0, .12 + i * .008, .98), (0, .128 + i * .008, .98), "tail%02d" % (i - 1) if i else "hips")
arm = bpy.data.armatures.new("Rig"); rig = bpy.data.objects.new("Rig", arm); scene.collection.objects.link(rig); bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for n, (a, b, up) in B.items():
    e = arm.edit_bones.new(n); e.head, e.tail = a, b; e.parent = arm.edit_bones[up] if up else None
bpy.ops.object.mode_set(mode="OBJECT")

def tube(name, bones, radius, mat, sides=8, deep=1.0):      # along a chain of bones, soft where they meet
    pts = []
    for n in bones:
        a, b = Vector(B[n][0]), Vector(B[n][1])
        pts += [(a.lerp(b, k), n) for k in ((0, .5) if len(bones) < 9 else (0,))]
    pts.append((Vector(B[bones[-1]][1]), bones[-1]))
    d = (pts[-1][0] - pts[0][0]).normalized(); u = d.cross(Vector((0, 1, .01)) if abs(d.y) < .9 else Vector((1, 0, 0))).normalized(); w = d.cross(u)
    v = [p + (u * math.cos(a) + w * math.sin(a) * deep) * radius for p, n in pts for a in (2 * math.pi * k / sides for k in range(sides))]
    f = [(i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k) for i in range(len(pts) - 1) for k in range(sides)]
    f += [tuple(range(sides))[::-1], tuple(range((len(pts) - 1) * sides, len(pts) * sides))]
    me = bpy.data.meshes.new(name); me.from_pydata(v, [], f); me.materials.append(mat)
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        p.use_smooth = len(p.vertices) == 4
        for l in p.loop_indices:
            c = me.loops[l].vertex_index; uv.data[l].uv = (c % sides / sides * 2, c // sides * .5)
    o = bpy.data.objects.new(name, me); scene.collection.objects.link(o); o.parent = rig; o.modifiers.new("Rig", "ARMATURE").object = rig
    for i, (p, n) in enumerate(pts):
        for k in range(sides):
            share = [(n, 1.0)]
            if i and pts[i - 1][1] != n: share = [(n, .5), (pts[i - 1][1], .5)]
            for g, q in share: (o.vertex_groups.get(g) or o.vertex_groups.new(name=g)).add([i * sides + k], q, "REPLACE")
    bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT"); o.select_set(False)

tube("body", ["hips", "spine", "chest"], .16, cloth, 12, .7); tube("neck", ["neck"], .05, steel); tube("head", ["head"], .11, steel, 12)
tube("tail", ["tail%02d" % i for i in range(80)], .03, steel, 6)
for e in (".L", ".R"):
    tube("arm" + e, ["upper_arm" + e, "forearm" + e], .055, cloth); tube("hand" + e, ["hand" + e, "finger" + e], .035, steel, 6); tube("leg" + e, ["thigh" + e, "shin" + e], .075, cloth); tube("foot" + e, ["foot" + e, "toe" + e], .045, steel, 6)
def card(name, corners, bone, mat):
    me = bpy.data.meshes.new(name); me.from_pydata(corners, [], [(0, 1, 2, 3)]); me.materials.append(mat); uv = me.uv_layers.new(name="UVMap")
    for i, c in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))): uv.data[i].uv = c
    o = bpy.data.objects.new(name, me); scene.collection.objects.link(o); o.parent = rig; o.modifiers.new("Rig", "ARMATURE").object = rig; o.vertex_groups.new(name=bone).add(range(4), 1, "REPLACE")
card("eyes", [(-.06, -.112, 1.68), (.06, -.112, 1.68), (.06, -.112, 1.72), (-.06, -.112, 1.72)], "head", lamp)
card("cape", [(.2, .13, 1.0), (-.2, .13, 1.0), (-.2, .13, 1.45), (.2, .13, 1.45)], "chest", net)

rig.animation_data_create()
def turn(n, x=0, y=0, z=0):             # degrees around the directions of the figure, not of the bone
    p = rig.pose.bones[n]; m = p.bone.matrix_local.to_quaternion()
    p.rotation_quaternion = m.inverted() @ Euler((math.radians(x), math.radians(y), math.radians(z))).to_quaternion() @ m
def move(n, v):
    p = rig.pose.bones[n]; p.location = p.bone.matrix_local.to_quaternion().inverted() @ Vector(v)
def action(name, frames, how):
    a = bpy.data.actions.new(name); a.use_fake_user = True; rig.animation_data.action = a
    for f in range(frames + 1):
        for p in rig.pose.bones: p.rotation_mode = "QUATERNION"; p.rotation_quaternion = (1, 0, 0, 0); p.location = (0, 0, 0)
        how(f / frames)
        for p in rig.pose.bones:
            p.keyframe_insert("rotation_quaternion", frame=f)
            if p.name == "hips": p.keyframe_insert("location", frame=f)
def arms(x=0):
    for s, e in ((1, ".L"), (-1, ".R")): turn("upper_arm" + e, x=x * s, y=75 * s)
def tail(p, much):
    for i in range(80): turn("tail%02d" % i, z=much * math.sin(2 * math.pi * p - i * .12))
def step(p, much, far=0):
    arms(much * .7 * math.sin(2 * math.pi * p)); tail(p, 2)
    for s, e in ((1, ".L"), (-1, ".R")):
        q = math.sin(2 * math.pi * p) * s; turn("thigh" + e, x=much * q); turn("shin" + e, x=much * max(0, math.cos(2 * math.pi * p) * s) * 1.4)
    move("hips", (0, -far * p, -.03 + .02 * math.cos(4 * math.pi * p)))
action("stand", 60, lambda p: (arms(), tail(p, 1)))
action("walk", 30, lambda p: step(p, 25))
action("run", 20, lambda p: step(p, 45))
action("travel", 30, lambda p: step(p, 25, 1.5))
def aim(p):
    arms(); k = max(0, 1 - p * 3) * 8
    for s, e in ((1, ".L"), (-1, ".R")): turn("upper_arm" + e, z=-80 * s, x=0); turn("forearm" + e, x=-k)
action("shoot", 15, aim)
def duck(p):
    arms(); k = min(1, p * 2); move("hips", (0, 0, -.35 * k))
    for e in (".L", ".R"): turn("thigh" + e, x=60 * k); turn("shin" + e, x=-110 * k + 220 * k); turn("foot" + e, x=-50 * k)
action("duck", 20, duck)
rig.animation_data.action = bpy.data.actions["stand"]
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "bot.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(out, "bot.glb"), export_animation_mode="ACTIONS")
bpy.ops.export_scene.fbx(filepath=os.path.join(out, "bot.fbx"), path_mode="COPY", embed_textures=True, bake_anim_use_nla_strips=False, bake_anim_use_all_actions=True, add_leaf_bones=False)
