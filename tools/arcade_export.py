"""Turns Blender models into Arcade models (.mesh plus pictures).

As a script:   blender -b [file.blend] -P arcade_export.py -- [model.glb|.fbx|.obj] output_folder [size of baked pictures]
In Blender:    Edit > Preferences > Add-ons > Install from Disk, then File > Export > Arcade Model
Every material keeps its pictures, up to 4096 pixels: colour, bumps (_n), and how rough, how metallic, where it shines (_k).
Only what is calculated by nodes is baked. An armature comes along with its bones, its actions become movements.
In Blender the front of a character points along +Y, that is the direction a thing walks in Arcade.
export() is the older way: everything in one picture, and every pose as a whole model.
"""
bl_info = {"name": "Arcade Model (.mesh)", "author": "Arcade", "version": (2, 0), "blender": (4, 2, 0),
           "location": "File > Export", "category": "Import-Export"}
import bpy, os, re, sys
import numpy as np


def clean(name):
    return re.sub(r"\W+", "_", name.lower()).strip("_") or "model"


def alone(obj):
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def joined(objs, name):
    """One new object with everything, modifiers and placement included."""
    dep = bpy.context.evaluated_depsgraph_get()
    parts = []
    for o in objs:
        mesh = bpy.data.meshes.new_from_object(o.evaluated_get(dep), preserve_all_data_layers=True, depsgraph=dep)
        if not mesh or not mesh.polygons:
            continue
        mesh.transform(o.matrix_world)
        if o.matrix_world.determinant() < 0:
            mesh.flip_normals()
        if not mesh.materials:
            mesh.materials.append(None)
        p = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(p)
        parts.append(p)
    if not parts:
        raise RuntimeError(name + " has no surface to export")
    alone(parts[0])
    for p in parts:
        p.select_set(True)
    if len(parts) > 1:
        bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


def use_graphics_card():
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    try:
        prefs = bpy.context.preferences.addons["cycles"].preferences
        for kind in ("OPTIX", "CUDA", "HIP", "ONEAPI", "METAL"):
            try:
                prefs.compute_device_type = kind
            except TypeError:
                continue
            prefs.get_devices()
            found = [d for d in prefs.devices if d.type == kind]
            for d in prefs.devices:
                d.use = d.type == kind
            if found:
                s.cycles.device = "GPU"
                return
    except KeyError:
        pass


def source(node, name):
    """What feeds an input: ("link", socket) or ("value", number or colour)."""
    if name not in node.inputs:
        return "value", 0.0
    i = node.inputs[name]
    if i.is_linked:
        return "link", i.links[0].from_socket
    v = i.default_value
    return "value", tuple(v) if hasattr(v, "__len__") else v


def shaded(mat, what):
    """Makes the material glow with one of its own values, so it can be baked. Returns how to undo it."""
    tree = mat.node_tree
    out = next((n for n in tree.nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output), None)
    main = next((n for n in tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if not out:
        return lambda: None
    old = out.inputs["Surface"].links[0].from_socket if out.inputs["Surface"].is_linked else None
    made = [tree.nodes.new("ShaderNodeEmission")]
    glow = made[0]

    def feed(src, socket):
        if src[0] == "link":
            tree.links.new(src[1], socket)
        else:
            v = src[1]
            if hasattr(socket.default_value, "__len__"):
                v = tuple(v) if hasattr(v, "__len__") else (v, v, v, 1)
            socket.default_value = v

    if main:
        strong = source(main, "Emission Strength")
        shines = strong[0] == "link" or strong[1] > 0
        if what == "colour":
            feed(source(main, "Emission Color" if shines else "Base Color"), glow.inputs["Color"])
        else:
            mix = tree.nodes.new("ShaderNodeCombineColor")
            made.append(mix)
            feed(source(main, "Roughness"), mix.inputs[0])
            feed(source(main, "Metallic"), mix.inputs[1])
            mix.inputs[2].default_value = 1.0 if shines else 0.0
            tree.links.new(mix.outputs[0], glow.inputs["Color"])
    tree.links.new(glow.outputs[0], out.inputs["Surface"])

    def undo():
        for n in made:
            tree.nodes.remove(n)
        if old:
            tree.links.new(old, out.inputs["Surface"])
    return undo


def bake(obj, folder, name, size=1024, shade=0.8):
    """Lays the surface out flat and writes the three pictures."""
    use_graphics_card()
    mesh = obj.data
    for i, m in enumerate(mesh.materials):
        if m is None:
            m = bpy.data.materials.new("plain")
            mesh.materials[i] = m
        m.use_nodes = True
    alone(obj)
    old_uv = mesh.uv_layers.active
    flat = mesh.uv_layers.new(name="arcade")
    if old_uv:
        old_uv.active_render = True             # the materials keep using their own layout
    mesh.uv_layers.active = flat
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.004 if size > 700 else 0.008, area_weight=0.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    s = bpy.context.scene
    s.render.bake.margin = 6
    s.render.bake.use_selected_to_active = False
    pics = {}
    for what in ("colour", "kind", "normal", "ao"):
        img = bpy.data.images.new(name + what, size, size, alpha=False, float_buffer=False)
        img.colorspace_settings.name = "sRGB" if what == "colour" else "Non-Color"
        undo, nodes = [], []
        for m in set(mesh.materials):
            n = m.node_tree.nodes.new("ShaderNodeTexImage")
            n.image = img
            m.node_tree.nodes.active = n
            nodes.append((m, n))
            if what in ("colour", "kind"):
                undo.append(shaded(m, what))
        s.cycles.samples = {"colour": 8, "kind": 4, "normal": 8, "ao": 48}[what]
        s.world = s.world or bpy.data.worlds.new("w")
        s.world.light_settings.distance = max(obj.dimensions) * 0.35
        bpy.ops.object.bake(type={"colour": "EMIT", "kind": "EMIT", "normal": "NORMAL", "ao": "AO"}[what])
        for u in undo:
            u()
        for m, n in nodes:
            m.node_tree.nodes.remove(n)
        px = np.empty(size * size * 4, np.float32)
        img.pixels.foreach_get(px)
        pics[what] = px.reshape(size, size, 4)
        bpy.data.images.remove(img)
    ao = pics["ao"][:, :, :1]
    lit = pics["kind"][:, :, 2:3]
    pics["colour"][:, :, :3] *= np.maximum((1 - shade) + shade * ao, lit) ** 0.8
    for what, tail, quality in (("colour", "", 88), ("normal", "_n", 90), ("kind", "_k", 82)):
        img = bpy.data.images.new("save", size, size, alpha=False)
        img.colorspace_settings.name = "Non-Color"
        pics[what][:, :, 3] = 1
        img.pixels.foreach_set(pics[what].ravel())
        img.file_format = "WEBP"
        img.filepath_raw = os.path.join(folder, name + tail + ".webp")
        img.save(quality=quality)
        bpy.data.images.remove(img)


def corners(mesh):
    n = len(mesh.vertices)
    co = np.empty(n * 3, np.float32)
    mesh.vertices.foreach_get("co", co)
    nor = np.array([c.vector for c in mesh.corner_normals], np.float32)
    # Blender's z points up, in Arcade it is y
    return co.reshape(-1, 3)[:, [0, 2, 1]] * (1, 1, -1), nor[:, [0, 2, 1]] * (1, 1, -1)


def write_mesh(poses, mesh, path, texture, moves=""):
    """poses: a list of meshes with the same corners as mesh, or functions that give one."""
    mesh.calc_loop_triangles()
    t = np.empty(len(mesh.loop_triangles) * 3, np.int32)
    mesh.loop_triangles.foreach_get("loops", t)
    vert = np.empty(len(mesh.loops), np.int32)
    mesh.loops.foreach_get("vertex_index", vert)
    uv = np.zeros(len(mesh.loops) * 2, np.float32)
    layer = mesh.uv_layers.get("arcade") or mesh.uv_layers.active
    if layer:
        layer.uv.foreach_get("vector", uv)
    uv = uv.reshape(-1, 2)
    seen = [corners(p() if callable(p) else p) for p in poses]
    key = np.column_stack([vert, np.round(uv * 8192), np.round(seen[0][1] * 60)]).astype(np.int64)
    _, first, where = np.unique(key, axis=0, return_index=True, return_inverse=True)
    where = where.ravel()
    v = vert[first]
    lo = np.min([c.min(0) for c, _ in seen], 0)
    hi = np.max([c.max(0) for c, _ in seen], 0)
    size, mid = np.maximum(hi - lo, 0.001), (lo + hi) / 2
    show = lambda a: ",".join("%.4f" % x for x in a)
    head = "|".join(["arcade-mesh 1", str(len(first)), str(len(t) // 3), str(len(poses)), show(size), texture, moves, show(mid), ""])
    assert len(head) < 1023, "too many movements"
    with open(path, "wb") as f:
        f.write(head.encode().ljust(1024, b"\0"))
        f.write(where[t].astype("<u4").tobytes())
        f.write(np.column_stack([uv[first, 0], 1 - uv[first, 1]]).astype("<f4").tobytes())
        for co, nor in seen:
            p = np.clip((co[v] - mid) / size * 65534, -32767, 32767)
            n = nor[first] * size
            n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9) * 32767
            zero = np.zeros(len(v))
            f.write(np.column_stack([p, zero, n, zero]).round().astype("<i2").tobytes())
    print("ARCADE", os.path.basename(path), len(t) // 3, "triangles,", len(poses), "poses, size", show(size))
    return size, mid


def export(objs, folder, name, size=1024):
    """Meshes that belong together become one model. With an armature its actions become movements."""
    os.makedirs(folder, exist_ok=True)
    rig = next((m.object for o in objs for m in o.modifiers if m.type == "ARMATURE" and m.object), None)
    actions = [a for a in bpy.data.actions if rig and rig.animation_data and any(True for _ in curves(a, rig))]
    if not actions:
        one = joined(objs, name)
        bake(one, folder, name, size)
        write_mesh([one.data], one.data, os.path.join(folder, name + ".mesh"), name)
        return
    scene = bpy.context.scene
    plan, poses = [], []
    for a in actions:
        fps = float(a.get("poses_per_second", 12))         # a custom property of the action, for slow movements
        step = scene.render.fps / fps
        start, end = a.frame_range
        count = max(1, min(48, int(round((end - start) / step))))
        plan.append("%s:%d:%d:%g" % (clean(a.name), len(poses), count, fps))
        poses += [(a, start + i * step) for i in range(count)]

    def at(pose):
        rig.animation_data.action = pose[0]
        scene.frame_set(int(pose[1]), subframe=pose[1] % 1)
        return joined(objs, name)
    base = at(poses[0])
    bake(base, folder, name, size)
    made = [base] + [at(p) for p in poses[1:]]
    write_mesh([o.data for o in made], base.data, os.path.join(folder, name + ".mesh"), name, ";".join(plan))


def curves(action, rig):
    if hasattr(action, "layers"):
        for l in action.layers:
            for s in l.strips:
                for b in s.channelbags:
                    yield from (c for c in b.fcurves if c.data_path.startswith("pose.bones"))
    else:
        yield from (c for c in action.fcurves if c.data_path.startswith("pose.bones"))


# ---- models with bones and several materials: "arcade-mesh 2", read by core/bones.arc ----
MOST_PIXELS = 4096
MOST_BONES = 250
TURN = np.array([[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0], [0, 0, 0, 1.0]])      # Blender's z points up, in Arcade it is y


class NotPlain(Exception):
    """This material has to be baked."""


def layer_in_use(mesh):
    return next((l for l in mesh.uv_layers if l.active_render), mesh.uv_layers.active)


class Reader:
    """Reads what feeds a material without rendering: numbers, and pictures as they are."""
    def __init__(self, layer):
        self.layer, self.places, self.cache = layer, set(), {}

    def picture(self, image):
        if image is None or image.source not in {"FILE", "GENERATED"} or not all(image.size):
            raise NotPlain("a picture is missing")
        if image.name not in self.cache:
            w, h = image.size
            big = max(w, h) / MOST_PIXELS
            if big > 1:
                image = image.copy()
                w, h = max(1, int(w / big)), max(1, int(h / big))
                image.scale(w, h)
            px = np.empty(w * h * 4, np.float32)
            image.pixels.foreach_get(px)
            self.cache[image.name] = px.reshape(h, w, 4)
        return self.cache[image.name]

    def place(self, socket):
        """Where a picture lies: only the layout of the model, perhaps repeated or moved."""
        found = (0.0, 0.0, 0.0, 1.0, 1.0)
        while socket.is_linked:
            n = socket.links[0].from_node
            if n.type == "REROUTE":
                socket = n.inputs[0]
            elif n.type == "MAPPING" and n.vector_type == "POINT" and found == (0.0, 0.0, 0.0, 1.0, 1.0):
                if any(n.inputs[k].is_linked for k in ("Location", "Rotation", "Scale")):
                    raise NotPlain("a moving layout")
                at, turn, size = (n.inputs[k].default_value for k in ("Location", "Rotation", "Scale"))
                if abs(turn[0]) + abs(turn[1]) > 0.0001:
                    raise NotPlain("a tilted layout")
                found = (at[0], at[1], turn[2], size[0], size[1])
                socket = n.inputs["Vector"]
            elif n.type == "UVMAP" and n.uv_map in ("", self.layer):
                return found
            elif n.type == "TEX_COORD" and socket.links[0].from_socket.name == "UV":
                return found
            else:
                raise NotPlain("another layout")
        return found

    def out(self, socket, data):
        n = socket.node
        if n.type == "REROUTE":
            return self.value(n.inputs[0], data)
        if n.type == "TEX_IMAGE":
            if n.projection != "FLAT" or n.extension not in {"REPEAT", "EXTEND"}:
                raise NotPlain("a projected picture")
            self.places.add(self.place(n.inputs["Vector"]))
            px = self.picture(n.image)
            if socket.name == "Alpha":
                return px[:, :, 3]
            bent = "sRGB" in n.image.colorspace_settings.name
            return px[:, :, :3] if bent != data else px[:, :, :3] ** (2.2 if data else 1 / 2.2)
        if n.type in {"RGB", "VALUE"}:
            return self.plain(n.outputs[0].default_value, data)
        if n.type in {"SEPARATE_COLOR", "SEPRGB"} and getattr(n, "mode", "RGB") == "RGB":
            return self.value(n.inputs[0], data)[..., list(n.outputs).index(socket)]
        if n.type in {"MIX", "MIX_RGB"}:
            if n.type == "MIX":
                if n.data_type != "RGBA":
                    raise NotPlain(n.type)
                k, a, b = (next(i for i in n.inputs if i.identifier == w) for w in ("Factor_Float", "A_Color", "B_Color"))
            else:
                k, a, b = n.inputs[0], n.inputs[1], n.inputs[2]
            k, a, b = self.value(k, True), self.value(a, data), self.value(b, data)
            if n.blend_type not in {"MIX", "MULTIPLY"}:
                raise NotPlain(n.blend_type)
            k, a, b = self.same(k, a, b)
            if np.ndim(k) == 2:
                k = k[:, :, None]
            return a * (1 - k) + (a * b if n.blend_type == "MULTIPLY" else b) * k
        if n.type == "MATH":
            a, b = self.same(self.value(n.inputs[0], data), self.value(n.inputs[1], data))
            do = {"MULTIPLY": lambda: a * b, "ADD": lambda: a + b, "SUBTRACT": lambda: a - b}.get(n.operation)
            if not do:
                raise NotPlain(n.operation)
            return np.clip(do(), 0, 1) if n.use_clamp else do()
        if n.type == "CLAMP":
            return np.clip(self.value(n.inputs[0], data), 0, 1)
        raise NotPlain(n.type)

    def same(self, *all):
        """Pictures of different sizes cannot be mixed here."""
        sizes = {v.shape[:2] for v in all if np.ndim(v) >= 2}
        if len(sizes) > 1:
            raise NotPlain("pictures of different sizes")
        return all

    def value(self, i, data):
        return self.out(i.links[0].from_socket, data) if i.is_linked else self.plain(i.default_value, data)

    def plain(self, v, data):
        """data: numbers stay as they are, colours are written the way a screen wants them."""
        if not hasattr(v, "__len__"):
            return float(v)
        return np.array(v[:3]) if data else np.maximum(np.array(v[:3]), 0) ** (1 / 2.2)

    def number(self, i):
        v = self.value(i, True)
        return v[..., 0] if np.ndim(v) in (1, 3) else v

    def holes(self, i):
        """What is cut out: [alpha picture, limit], or None when everything is solid."""
        limit = 0.5
        for _ in range(8):
            if not i.is_linked:
                return None
            n = i.links[0].from_node
            if n.type == "TEX_IMAGE":
                self.places.add(self.place(n.inputs["Vector"]))
                a = self.picture(n.image)
                a = a[:, :, 3] if i.links[0].from_socket.name == "Alpha" else a[:, :, 0]
                return (a, limit) if a.min() < 0.98 else None
            if n.type not in {"MATH", "REROUTE", "CLAMP", "SEPARATE_COLOR"}:
                raise NotPlain(n.type)
            if n.type == "MATH" and n.operation in {"GREATER_THAN", "LESS_THAN"}:
                limit = next((k.default_value for k in n.inputs[:2] if not k.is_linked), 0.5)
            i = next((k for k in n.inputs if k.is_linked), n.inputs[0])
        raise NotPlain("holes")


def numbers(v):
    return "#" + ",".join("%.4g" % x for x in v)


def fits(img, like):
    """The picture in another size, for those that share a file."""
    if img.shape[:2] == like:
        return img
    y = (np.arange(like[0]) + 0.5) * img.shape[0] / like[0]
    x = (np.arange(like[1]) + 0.5) * img.shape[1] / like[1]
    return img[y.astype(int)][:, x.astype(int)]


def read_material(mat, layer):
    """[colour, bumps, kind, glow, limit, layout]: pictures or numbers, with nothing baked. NotPlain when that is impossible."""
    r = Reader(layer)
    if mat is None or (hasattr(mat, "use_nodes") and not mat.use_nodes) or not mat.node_tree:
        c = np.array(mat.diffuse_color[:3]) ** (1 / 2.2) if mat else np.array([0.8] * 3)
        return [c, None, np.array([mat.roughness if mat else 0.5, mat.metallic if mat else 0.0, 0]), 0.0, 0.0, None]
    out = next((n for n in mat.node_tree.nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output), None)
    if not out or not out.inputs["Surface"].is_linked or out.inputs["Displacement"].is_linked:
        raise NotPlain("no surface")
    main = out.inputs["Surface"].links[0].from_node
    if main.type != "BSDF_PRINCIPLED":
        raise NotPlain(main.type)
    if main.inputs["Coat Weight"].is_linked:
        raise NotPlain("coat")
    colour, shines = (r.value(main.inputs[k], False) for k in ("Base Color", "Emission Color"))
    rough, metal, strong = (r.number(main.inputs[k]) for k in ("Roughness", "Metallic", "Emission Strength"))
    if np.ndim(strong) > 0:
        raise NotPlain("glow")
    holes = r.holes(main.inputs["Alpha"])
    bumps = None
    if main.inputs["Normal"].is_linked:
        n = main.inputs["Normal"].links[0].from_node
        if n.type != "NORMAL_MAP" or n.space != "TANGENT" or n.uv_map not in ("", layer):
            raise NotPlain(n.type)
        deep = r.number(n.inputs["Strength"])
        bumps = r.value(n.inputs["Color"], True)
        if np.ndim(deep):
            raise NotPlain("bumps")
        if np.ndim(bumps) < 3:
            bumps = None
        elif deep != 1:
            bumps = (bumps - [0.5, 0.5, 1]) * [deep, deep, 1] + [0.5, 0.5, 1]
    if len(r.places) > 1:
        raise NotPlain("several layouts")
    # what shines shows its own colour there
    mask = 0.0
    if strong > 0 and np.max(shines) > 0.004:
        bright = np.max(shines, axis=-1)
        if np.ndim(bright) == 0 and bright > 0.004:
            colour, mask = shines, 1.0
        else:
            like = colour.shape[:2] if np.ndim(colour) == 3 else shines.shape[:2]
            shines, bright = fits(shines, like), fits(bright, like)
            mask = np.clip(bright * 1.5, 0, 1)
            k = np.clip(bright * 8, 0, 1)[:, :, None]
            colour = np.broadcast_to(colour, shines.shape) * (1 - k) + shines * k
    if holes:
        a = holes[0]
        if np.ndim(colour) == 3:
            a = fits(a, colour.shape[:2])
        colour = np.dstack([np.broadcast_to(colour, a.shape + (3,)), a])
    big = [v.shape[:2] for v in (rough, metal, mask) if np.ndim(v) == 2]
    if big:
        big = max(big)
        kind = np.dstack([fits(v, big) if np.ndim(v) == 2 else np.full(big, v, np.float32) for v in (rough, metal, mask)])
    else:
        kind = np.array([rough, metal, mask])
    return [colour, bumps, kind, strong / 3 if np.max(mask) > 0 else 0.0, holes[1] if holes else 0.0, next(iter(r.places), None)]


def load_webp():
    import ctypes
    for file in ("libwebp.so.7", "libwebp.so"):
        try:
            return ctypes.CDLL(file)
        except OSError:
            pass


def save_picture(px, path, quality, lib):
    """px: floats, the lowest row first. With libwebp several can be written at once, Blender itself takes one after the other."""
    import ctypes
    flat = (np.clip(px, 0, 1) * 255 + 0.5).astype(np.uint8)
    if lib:
        flat = np.ascontiguousarray(flat[::-1])
        h, w, n = flat.shape
        out = ctypes.POINTER(ctypes.c_uint8)()
        do = lib.WebPEncodeRGBA if n == 4 else lib.WebPEncodeRGB
        do.restype = ctypes.c_size_t
        size = do(flat.ctypes.data_as(ctypes.c_void_p), w, h, w * n, ctypes.c_float(quality), ctypes.byref(out))
        if size:
            with open(path, "wb") as f:
                f.write(ctypes.string_at(out, size))
            lib.WebPFree(out)
            return
    h, w, n = flat.shape
    img = bpy.data.images.new("save", w, h, alpha=n == 4)
    img.colorspace_settings.name = "Non-Color"
    full = np.ones((h, w, 4), np.float32)
    full[:, :, :n] = px
    img.pixels.foreach_set(full.ravel())
    img.file_format = "WEBP"
    img.filepath_raw = path
    img.save(quality=quality)
    bpy.data.images.remove(img)


def short_names(actions, rig, file):
    """'Armature|walk|BaseLayer' and 'walk_Armature' are just walk."""
    out = []
    for a in actions:
        own = {"armature", "mixamo.com", "layer0", "baselayer", "base layer", "scene", rig.name.lower(), rig.data.name.lower()}
        words = [w for w in a.name.split("|") if w.lower() not in own] or [file]
        name = clean(words[-1])
        tail = "_" + clean(rig.name)
        if name.endswith(tail) and len(name) > len(tail):
            name = name[:-len(tail)]
        n = 2
        first = name
        while name in out:
            name, n = "%s_%d" % (first, n), n + 1
        out.append(name)
    return out


# what a bone is, from its name: for feet on the ground, hands that reach and bodies that go limp
ROLES = [("toe", r"toe|ball"), ("foot", r"foot|ankle"), ("shin", r"shin|calf|lowerleg|leglower|knee|(left|right)leg$|^leg$|lowleg"),
         ("thigh", r"thigh|upleg|upperleg|legupper|hipjoint"), ("hand", r"^(left|right)?hand$|wrist"),
         ("fore", r"forearm|lowerarm|armlower|elbow|lowarm"), ("arm", r"upperarm|armupper|uparm|^(left|right)?arm$"),
         ("shoulder", r"shoulder|clavicle|collar"), ("head", r"^head$"), ("neck", r"neck"),
         ("chest", r"chest|spine0?[23]|upperspine"), ("spine", r"spine|torso|abdomen|waist"), ("hips", r"hips?$|pelvis")]


def roles_of(names):
    out, taken = [], set()
    for name in names:
        low = re.sub(r"^(def|org|bip\d*|bip001|mixamorig\d*|cc_base|valvebiped)[\s:_\-.]+", "", re.sub(r".*:", "", name).lower())
        side = ""
        for word, s in ((r"(^|[\s_.\-])(l|left)($|[\s_.\-])", ".L"), (r"(^|[\s_.\-])(r|right)($|[\s_.\-])", ".R"), (r"^left", ".L"), (r"^right", ".R")):
            if not side and re.search(word, low):
                side = s
                if "^left" not in word and "^right" not in word:
                    low = re.sub(word, " ", low)
        low = re.sub(r"[\s_.\-]+", "", low)
        role = ""
        if not re.search(r"twist|roll|ik|pole|target|ctrl|control|end$|index|thumb|middle|ring|pinky|finger", low.replace("ankle", "").replace("spike", "")):
            role = next((r + side for r, word in ROLES if re.search(word, low)), "")
        if role.split(".")[0] in ("toe", "foot", "shin", "thigh", "hand", "fore", "arm", "shoulder") and not side:
            role = ""
        if role in taken:
            role = ""
        taken.add(role)
        out.append(role)
    return out


def quats(m):
    """Rotation matrices [..., 3, 3] as x y z w."""
    t = np.stack([1 + m[..., 0, 0] - m[..., 1, 1] - m[..., 2, 2], 1 - m[..., 0, 0] + m[..., 1, 1] - m[..., 2, 2],
                  1 - m[..., 0, 0] - m[..., 1, 1] + m[..., 2, 2], 1 + m[..., 0, 0] + m[..., 1, 1] + m[..., 2, 2]], -1)
    x, y, z = m[..., 2, 1] - m[..., 1, 2], m[..., 0, 2] - m[..., 2, 0], m[..., 1, 0] - m[..., 0, 1]
    a, b, c = m[..., 0, 1] + m[..., 1, 0], m[..., 0, 2] + m[..., 2, 0], m[..., 1, 2] + m[..., 2, 1]
    each = np.stack([np.stack([t[..., 0], a, b, x], -1), np.stack([a, t[..., 1], c, y], -1),
                     np.stack([b, c, t[..., 2], z], -1), np.stack([x, y, z, t[..., 3]], -1)], -2)
    best = np.argmax(t, -1)
    q = np.take_along_axis(each, best[..., None, None], -2)[..., 0, :]
    return q / np.linalg.norm(q, axis=-1, keepdims=True)


def split(m):
    """Matrices [..., 4, 4] as turn (4), place (3) and size (3)."""
    size = np.linalg.norm(m[..., :3, :3], axis=-2)
    size = np.where(np.linalg.det(m[..., :3, :3])[..., None] < 0, -size, size)
    return quats(m[..., :3, :3] / np.where(np.abs(size) < 1e-9, 1e-9, size)[..., None, :]), m[..., :3, 3], size


def stiff(m):
    """Place and turn of matrices without their size, and the size."""
    out, size = np.array(m), np.linalg.norm(m[..., :3, :3], axis=-2)
    out[..., :3, :3] /= np.maximum(size, 1e-9)[..., None, :]
    return out, size


def fewer_keys(tracks, long, loops, big):
    """tracks: [turn, place, size] for every picture of the movement. As few keys a second as it takes to look the same."""
    n = len(tracks[0]) - 1
    old = np.linspace(0, 1, n + 1)
    for rate in (2, 3, 5, 7.5, 10, 15, 20, None):
        count = max(1, round(long * rate)) if rate else n
        if count >= n:
            count = n
        at = np.linspace(0, 1, count + 1)
        new = [pick(t, old, at) for t in tracks]
        if count == n:
            break
        back = [pick(t, at, old) for t in new]
        off = np.abs(back[0] - tracks[0]).max(), np.abs(back[1] - tracks[1]).max() / big, np.abs(back[2] - tracks[2]).max()
        if off[0] < 0.006 and off[1] < 0.0015 and off[2] < 0.004:
            break
    return [t[:-1] for t in new] if loops else new


def pick(track, old, at):
    k = np.clip(np.searchsorted(old, at, side="right") - 1, 0, max(len(old) - 2, 0))
    b = np.minimum(k + 1, len(old) - 1)
    f = ((at - old[k]) / np.maximum(old[b] - old[k], 1e-9))[:, None, None]
    out = track[k] * (1 - f) + track[b] * f
    if track.shape[-1] == 4:
        out /= np.linalg.norm(out, axis=-1, keepdims=True)
    return out


def drift(m):
    """How far the root travels in one round: x, z and the turn around y. m: its matrices over the time."""
    way = m[-1, :3, 3] - m[0, :3, 3]
    turned = m[-1, :3, :3] @ m[0, :3, :3].T
    angle = np.arctan2(turned[0, 2] - turned[2, 0], turned[0, 0] + turned[2, 2])
    upright = turned[1, 1] > 0.9
    return np.array([way[0], way[2], angle if upright and abs(angle) > 0.35 else 0.0])


def around(a):
    m = np.zeros(a.shape + (4, 4))
    m[..., 0, 0] = m[..., 2, 2] = np.cos(a)
    m[..., 0, 2], m[..., 2, 0] = np.sin(a), -np.sin(a)
    m[..., 1, 1] = m[..., 3, 3] = 1
    return m


def export_model(objs, folder, name, size=1024):
    """Meshes that belong together become one model with several materials, an armature its bones and its actions movements.
    A figure whose feet point at the viewer is turned around, so that it walks forward."""
    os.makedirs(folder, exist_ok=True)
    scene = bpy.context.scene
    rigs = [m.object for o in objs for m in o.modifiers if m.type == "ARMATURE" and m.object] + [o.parent for o in objs if o.parent and o.parent.type == "ARMATURE"]
    rig = max(set(rigs), key=rigs.count) if rigs else None
    if len(set(rigs)) > 1:
        print("NOTE: only the bones of", rig.name, "come along")
    ad = rig.animation_data if rig else None
    old = (ad.action, ad.use_nla) if ad else None
    if rig:
        pose_was = rig.data.pose_position
        rig.data.pose_position = "REST"
        if ad:
            ad.use_nla = False
    bpy.context.view_layer.update()
    try:
        one, layouts = together(objs, rig, name)
        rest_world = np.array(rig.matrix_world) if rig else None
        if rig:
            rig.data.pose_position = "POSE"
        write_model(one, layouts, rig, folder, name, size, rest_world)
    finally:
        if rig:
            rig.data.pose_position = pose_was
        if ad:
            ad.use_nla = old[1]
            ad.action = old[0]


def together(objs, rig, name):
    """One new object with everything, modifiers applied, one layout and the names of the bones. And how each material calls its layout."""
    dep = bpy.context.evaluated_depsgraph_get()
    parts, layouts = [], {}
    for o in objs:
        mesh = bpy.data.meshes.new_from_object(o.evaluated_get(dep), preserve_all_data_layers=True, depsgraph=dep)
        if not mesh or not mesh.polygons:
            continue
        mesh.transform(o.matrix_world)
        if o.matrix_world.determinant() < 0:
            mesh.flip_normals()
        if not mesh.materials:
            mesh.materials.append(None)
        layer = layer_in_use(mesh)
        was = layer.name if layer else ""
        for m in mesh.materials:
            if m:
                layouts[m.name] = was if layouts.get(m.name, was) == was else "?"
        if layer:
            for other in [l.name for l in mesh.uv_layers if l.name != was]:
                mesh.uv_layers.remove(mesh.uv_layers[other])
            mesh.uv_layers[0].name = "arcade_uv"
        p = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(p)
        for g in o.vertex_groups:
            p.vertex_groups.new(name=g.name)
        if rig and o.parent == rig and o.parent_type == "BONE" and not any(m.type == "ARMATURE" for m in o.modifiers):
            p.vertex_groups.clear()
            p.vertex_groups.new(name=o.parent_bone).add(range(len(mesh.vertices)), 1.0, "REPLACE")
        parts.append(p)
    if not parts:
        raise RuntimeError(name + " has no surface to export")
    alone(parts[0])
    for p in parts:
        p.select_set(True)
    if len(parts) > 1:
        bpy.ops.object.join()
    return bpy.context.view_layer.objects.active, layouts


def weights(one, index):
    """The four bones that pull most at every corner of the mesh, and how much."""
    n = len(one.data.vertices)
    who, much = np.zeros((n, 4), np.int32), np.zeros((n, 4), np.float32)
    of = [index.get(g.name, -1) for g in one.vertex_groups]
    for v in one.data.vertices:
        best = sorted(((g.weight, of[g.group]) for g in v.groups if g.group < len(of) and of[g.group] >= 0 and g.weight > 0.001), reverse=True)[:4]
        for k, (w, b) in enumerate(best):
            who[v.index, k], much[v.index, k] = b, w
    much[much.sum(1) == 0, 0] = 1
    return who, much / much.sum(1, keepdims=True)


def chosen_bones(rig, used):
    """Parents first, everything below a bone right behind it."""
    out = []

    def walk(b):
        out.append(b)
        for c in b.children:
            walk(c)
    for b in rig.data.bones:
        if not b.parent:
            walk(b)
    if len(out) > MOST_BONES:                 # controls of a large rig: only what pulls at the surface
        out = [b for b in out if b.name in used]
    if len(out) > MOST_BONES:
        raise RuntimeError("%d bones, Arcade can use %d" % (len(out), MOST_BONES))
    return out


def write_model(one, layouts, rig, folder, name, size, rest_world):
    mesh = one.data
    show = lambda a: ",".join("%.6g" % x for x in a)
    mats = list(mesh.materials) or [None]
    mesh.calc_loop_triangles()
    count = len(mesh.loop_triangles)
    loops = np.empty(count * 3, np.int32)
    mesh.loop_triangles.foreach_get("loops", loops)
    loops = loops.reshape(-1, 3)
    slot = np.empty(count, np.int32)
    mesh.loop_triangles.foreach_get("material_index", slot)
    slot = np.clip(slot, 0, len(mats) - 1)
    vert = np.empty(len(mesh.loops), np.int32)
    mesh.loops.foreach_get("vertex_index", vert)
    uv = np.zeros(len(mesh.loops) * 2, np.float32)
    layer = mesh.uv_layers.get("arcade_uv")
    if layer:
        layer.uv.foreach_get("vector", uv)
    uv = uv.reshape(-1, 2)
    co = np.empty(len(mesh.vertices) * 3, np.float32)
    mesh.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3).astype(np.float64) @ TURN[:3, :3].T
    nor = np.array([c.vector for c in mesh.corner_normals], np.float64) @ TURN[:3, :3].T

    # the bones, and every movement as places of the bones in the model
    flip = np.eye(4)
    names, over, plan, moves = [], [], [], []
    if rig:
        used = {g.name for g in one.vertex_groups}
        bones = chosen_bones(rig, used)
        names = [b.name for b in bones]
        index = {n: i for i, n in enumerate(names)}
        for b in bones:
            up = b.parent
            while up and up.name not in index:
                up = up.parent
            over.append(index[up.name] if up else -1)
        roles = roles_of(names)
        if "foot.L" in roles:            # figures look along -y in most programs, and forward is the other way in Arcade
            b = bones[roles.index("foot.L")]
            tip = bones[roles.index("toe.L")].head_local if "toe.L" in roles else b.tail_local
            ahead = np.array(rest_world)[:3, :3] @ np.array(tip - b.head_local)
            if ahead[1] < -abs(ahead[0]):
                flip = around(np.array(np.pi))
        turn = flip @ TURN
        back = np.linalg.inv(TURN)
        bind, bind_size = stiff(turn @ rest_world @ np.array([b.matrix_local for b in bones]) @ back)
        who, much = weights(one, index)
        poses = lambda: turn @ np.array(rig.matrix_world) @ np.array([rig.pose.bones[n].matrix for n in names]) @ back
        scene = bpy.context.scene
        ad = rig.animation_data
        actions = [a for a in bpy.data.actions if ad and any(True for _ in curves(a, rig))]
        fps = scene.render.fps / scene.render.fps_base
        for a, short in zip(actions, short_names(actions, rig, name)):
            ad.action = a
            if getattr(ad, "action_slot", 1) is None and ad.action_suitable_slots:
                ad.action_slot = ad.action_suitable_slots[0]
            start, end = a.frame_range
            long = max((end - start) / fps, 1 / fps)
            n = max(1, round(long * min(fps, 30)))
            seen = []
            for k in range(n + 1):
                f = start + (end - start) * k / n
                scene.frame_set(int(np.floor(f)), subframe=f % 1)
                seen.append(poses())
            moves.append((short, long, np.array(seen)))
    co = co @ flip[:3, :3].T
    nor = nor @ flip[:3, :3].T

    lo, hi = co.min(0), co.max(0)
    still = lo, hi
    keys = []
    if rig:
        big = float(max(hi - lo))
        some = np.arange(0, len(co), max(1, len(co) // 4000))
        flat = np.column_stack([co[some], np.ones(len(some))])

        def local(m, sizes):
            full = np.array(m)
            full[..., :3, :3] *= sizes[..., None, :]
            own = np.array(full)
            for b, p in enumerate(over):
                if p >= 0:
                    own[..., b, :, :] = np.linalg.inv(full[..., p, :, :]) @ full[..., b, :, :]
            return split(own)
        keys = [tuple(t[None] for t in local(bind, np.ones_like(bind_size)))]
        first = 1
        root = 0                               # what carries the figure: the last one before it branches out
        while over.count(root) == 1:
            root = over.index(root)
        for short, long, seen in moves:
            m, sizes = stiff(seen)
            sizes = sizes / bind_size
            sizes[np.abs(sizes - 1) < 0.004] = 1
            gone = drift(m[:, root])
            if np.hypot(gone[0], gone[1]) < 0.12 * big:
                gone[:2] = 0
            if gone.any():
                share = np.linspace(0, 1, len(m))
                # the object walks while it turns, so its own way is bent: in its own direction it is always the same
                a = gone[2] * np.linspace(0, 1, 201)
                own = np.linalg.inv(np.array([[np.cos(a).mean(), np.sin(a).mean()], [-np.sin(a).mean(), np.cos(a).mean()]])) @ gone[:2]
                a = gone[2] * share
                bent = around(a)
                if gone[2]:
                    s, c = np.sin(a) / gone[2], (1 - np.cos(a)) / gone[2]
                else:
                    s, c = share, share * 0
                bent[:, 0, 3], bent[:, 2, 3] = s * own[0] + c * own[1], -c * own[0] + s * own[1]
                m = np.linalg.inv(bent)[:, None] @ m
                gone[:2] = own
            tracks = [np.array(t) for t in local(m, sizes)]
            for k in range(1, len(tracks[0])):         # the short way round
                tracks[0][k][np.sum(tracks[0][k] * tracks[0][k - 1], -1) < 0] *= -1
            same = np.abs(np.sum(tracks[0][0] * tracks[0][-1], -1)).min() > 0.9985 and np.abs(tracks[1][0] - tracks[1][-1]).max() < 0.02 * big
            rounds = bool(same and len(m) > 3)
            tracks = fewer_keys(tracks, long, rounds, big)
            n = len(tracks[0]) - (not rounds)
            plan.append("move\t%s\t%d\t%d\t%.6g\t%d\t%s" % (short, first, n, n / long, rounds, show(gone)))
            first += len(tracks[0])
            keys.append(tracks)
            full = np.array(m)
            full[..., :3, :3] *= sizes[..., None, :]
            skin = full[:: max(1, len(m) // 8)] @ np.linalg.inv(bind)
            at = np.einsum("vk,mvkij,vj->mvi", much[some], skin[:, who[some]][..., :3, :], flat)
            lo, hi = np.minimum(lo, at.min((0, 1))), np.maximum(hi, at.max((0, 1)))
    if names:               # it stands on its soles and turns around its hips, whatever its arms do in a movement
        axis = np.array([(still[0][0] + still[1][0]) / 2, 0, bind[roles.index("hips")][2, 3] if "hips" in roles else (still[0][2] + still[1][2]) / 2])
        far = np.maximum(hi - axis, axis - lo)
        lo, hi = axis - far, axis + far
        lo[1], hi[1] = still[0][1], still[1][1]
    size3, mid = np.maximum(hi - lo, 0.001), (lo + hi) / 2

    # the pictures: as they are, and baked where nodes calculate something
    lines, files, baked = [], [], {}
    for i in sorted(set(slot)):
        m = mats[i]
        try:
            got = read_material(m, layouts.get(m.name, "") if m else "")
            if layer is None and any(np.ndim(v) > 1 for v in got[:3]):
                raise NotPlain("no layout")
            if got[5]:
                x, y, a, sx, sy = got[5]
                mine = np.unique(loops[slot == i])
                p = uv[mine] * [sx, sy]
                uv[mine] = np.column_stack([p[:, 0] * np.cos(a) - p[:, 1] * np.sin(a) + x, p[:, 0] * np.sin(a) + p[:, 1] * np.cos(a) + y])
            baked[i] = got
        except NotPlain as why:
            print("baking", m.name, "because of", why)
            baked[i] = None
    todo = [i for i in baked if baked[i] is None]
    if todo:
        part = one.copy()
        part.data = mesh.copy()
        bpy.context.scene.collection.objects.link(part)
        part.vertex_groups.clear()
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(part.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if min(f.material_index, len(mats) - 1) not in todo], context="FACES")
        bm.to_mesh(part.data)
        bm.free()
        if part.data.uv_layers.get("arcade_uv"):
            for k in part.material_slots:                 # nodes that ask for a layout by its name
                if not k.material or not k.material.node_tree:
                    continue
                k.material = k.material.copy()
                for n in k.material.node_tree.nodes:
                    if n.type in {"UVMAP", "NORMAL_MAP"} and n.uv_map:
                        n.uv_map = "arcade_uv"
        seen = [o for o in bpy.context.scene.objects if o != part and not o.hide_render]
        for o in seen:                                    # the same surface twice at one place would shade itself
            o.hide_render = True
        bake(part, folder, name + "_baked", size)
        for o in seen:
            o.hide_render = False
        new = np.empty(len(part.data.loops) * 2, np.float32)
        part.data.uv_layers["arcade"].uv.foreach_get("vector", new)
        of = np.empty(len(mesh.polygons), np.int32)
        mesh.polygons.foreach_get("material_index", of)
        many = np.empty(len(mesh.polygons), np.int32)
        mesh.polygons.foreach_get("loop_total", many)
        uv[np.repeat(np.isin(np.clip(of, 0, len(mats) - 1), todo), many)] = new.reshape(-1, 2)
        bpy.data.objects.remove(part)
    shared = {}
    order = []
    for i in list(baked):
        got, first_tri = baked[i], sum(len(o) for o in order)
        order.append(np.flatnonzero(slot == i))
        base = clean(name + "_" + mats[i].name) if mats[i] and len(baked) > 1 else name
        if got is None:
            row, glow, limit = [name + "_baked.webp", name + "_baked_n.webp", name + "_baked_k.webp"], 0.0, 0.0
        else:
            row, glow, limit = [], got[3], got[4]
            for px, tail, quality in ((got[0], "", 92), (got[1], "_n", 94), (got[2], "_k", 88)):
                if px is None:
                    row.append("")
                elif np.ndim(px) < 2:
                    row.append(numbers(px))
                else:
                    key = (px.shape, tail, px[:: max(1, len(px) // 64)].tobytes())       # materials may use the same one
                    if key not in shared:
                        shared[key] = base + tail + ".webp"
                        while shared[key] in [f[1] for f in files]:
                            shared[key] = "x_" + shared[key]
                        files.append((px, shared[key], quality))
                    row.append(shared[key])
        lines.append("part\t%s\t%d\t%d\t%s\t%.4g\t%.4g" % (clean(mats[i].name) if mats[i] else "plain", first_tri * 3, len(order[-1]) * 3, "\t".join(row), glow, limit))
    order = np.concatenate(order)
    lib = load_webp()
    from concurrent.futures import ThreadPoolExecutor
    with ThreadPoolExecutor(8 if lib else 1) as pool:
        list(pool.map(lambda f: save_picture(f[0], os.path.join(folder, f[1]), f[2], lib), files))

    # corners: the same place, picture and direction is stored once
    key = np.column_stack([vert, np.round(uv * 8192), np.round(nor * 120)]).astype(np.int64)
    key = np.ascontiguousarray(key).view(np.dtype((np.void, key.dtype.itemsize * key.shape[1]))).ravel()
    _, one_of, where = np.unique(key, return_index=True, return_inverse=True)
    where = where.ravel()
    v = vert[one_of]
    zero = np.zeros(len(v))
    p = np.clip((co[v] - mid) / size3 * 65534, -32767, 32767)
    n = nor[one_of] * size3
    n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9) * 32767
    fields = [np.column_stack([p, zero, n, zero]).round().astype("<i2"), np.column_stack([uv[one_of, 0], 1 - uv[one_of, 1]]).astype("<f4").view("<i2")]
    if rig:
        fields += [who[v].astype("<i2"), (much[v] * 32767).round().astype("<i2")]
    corners_ = np.column_stack(fields)
    lines = ["verts\t%d" % len(v), "tris\t%d" % count, "size\t" + show(size3), "mid\t" + show(mid)] + lines
    tail = b""
    if rig:
        q, at, grow = (np.concatenate([k[i] for k in keys]) for i in (0, 1, 2))
        wide = np.maximum(np.abs(at).max((0, 2)), 1e-6)
        grown = float(np.abs(grow).max()) if np.abs(grow - 1).max() > 0.004 else 0.0
        texels = 3 if grown else 2
        table = np.zeros((len(q), len(names), texels, 4))
        table[:, :, 0] = q
        table[:, :, 1, :3] = at / wide[None, :, None]
        if grown:
            table[:, :, 2, :3] = grow / grown
        table = (table * 32767).round().astype("<i2").reshape(len(q), -1, 4)
        high = min(len(table), 8192)                       # one row for each key. Very long ones go on in the next column
        columns = -(-len(table) // high)
        sheet = np.zeros((columns, high, table.shape[1], 4), "<i2")
        sheet.reshape(-1, table.shape[1], 4)[:len(table)] = table
        sheet = sheet.transpose(1, 0, 2, 3)
        for i, b in enumerate(names):
            lines.append("bone\t%s\t%d\t%s\t%.8g" % (re.sub(r"[\t\n]", " ", b), over[i], roles[i] or "-", wide[i]))
        lines += ["keys\t%d\t%d\t%d\t%.8g" % (table.shape[1] * columns, high, texels, grown)] + plan
        # from the numbers of a corner to the bone, and what hangs on what
        grid = np.diag(np.append(size3 / 65534, 1))
        grid[:3, 3] = mid
        skel = np.zeros((4, len(names), 4))
        skel[:3] = (np.linalg.inv(bind) @ grid)[:, :3].transpose(1, 0, 2)
        skel[3, :, 0], skel[3, :, 1], skel[3, :, 2] = over, wide, grown
        tail = skel.astype("<f4").tobytes() + sheet.tobytes()
    head = "\n".join(lines).encode()
    room = -(-(len(head) + 64) // 1024) * 1024
    with open(os.path.join(folder, name + ".mesh"), "wb") as f:
        f.write((b"arcade-mesh 2|%d|\n" % room + head).ljust(room, b"\0"))
        f.write(where[loops[order]].astype("<u4").tobytes())
        f.write(corners_.tobytes())
        f.write(tail)
    bpy.data.objects.remove(one)
    print("ARCADE", name + ".mesh", count, "triangles,", len(names), "bones,", len(plan), "movements,", len(files) + len(todo and [1]) * 3, "pictures")


class ExportArcade(bpy.types.Operator):
    """Write the selected objects as one Arcade model"""
    bl_idname = "export_scene.arcade"
    bl_label = "Export Arcade Model"
    filepath: bpy.props.StringProperty(subtype="FILE_PATH")
    size: bpy.props.IntProperty(name="Size of Baked Pictures", default=1024, min=64, max=4096)

    def invoke(self, context, event):
        self.filepath = clean(context.object.name if context.object else "model") + ".mesh"
        context.window_manager.fileselect_add(self)
        return {"RUNNING_MODAL"}

    def execute(self, context):
        objs = [o for o in context.selected_objects if o.type in {"MESH", "CURVE", "FONT", "SURFACE", "META"}]
        if not objs:
            self.report({"ERROR"}, "Select a model first.")
            return {"CANCELLED"}
        folder, file = os.path.split(bpy.path.abspath(self.filepath))
        before = set(bpy.data.objects)
        export_model(objs, folder, clean(os.path.splitext(file)[0]), self.size)
        for o in set(bpy.data.objects) - before:
            bpy.data.objects.remove(o)
        return {"FINISHED"}


def menu(self, context):
    self.layout.operator(ExportArcade.bl_idname, text="Arcade Model (.mesh)")


def register():
    bpy.utils.register_class(ExportArcade)
    bpy.types.TOPBAR_MT_file_export.append(menu)


def unregister():
    bpy.types.TOPBAR_MT_file_export.remove(menu)
    bpy.utils.unregister_class(ExportArcade)


def main(args):
    source_file, name = "", ""
    if args and os.path.splitext(args[0])[1].lower() in (".glb", ".gltf", ".fbx", ".obj", ".stl", ".ply"):
        source_file = args.pop(0)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = 30
        end = os.path.splitext(source_file)[1].lower()
        if end in (".glb", ".gltf"):
            bpy.ops.import_scene.gltf(filepath=source_file)
        elif end == ".fbx":
            bpy.ops.import_scene.fbx(filepath=source_file)
        else:
            {".obj": bpy.ops.wm.obj_import, ".stl": bpy.ops.wm.stl_import, ".ply": bpy.ops.wm.ply_import}[end](filepath=source_file)
        name = clean(os.path.splitext(os.path.basename(source_file))[0])
    else:
        name = clean(os.path.splitext(os.path.basename(bpy.data.filepath))[0])
    marks = {b.custom_shape for o in bpy.context.scene.objects if o.type == "ARMATURE" for b in o.pose.bones}       # only drawn in Blender
    objs = [o for o in bpy.context.scene.objects if o.type in {"MESH", "CURVE", "FONT", "SURFACE", "META"} and not o.hide_render and o not in marks]
    export_model(objs, args[0], name, int(args[1]) if len(args) > 1 else 1024)


if __name__ == "__main__":
    if bpy.app.background and "--" in sys.argv:
        main(sys.argv[sys.argv.index("--") + 1:])
    else:
        register()
