"""Turns Blender models into Arcade models (.mesh plus pictures).

As a script:   blender -b [file.blend] -P arcade_export.py -- [model.glb|.fbx|.obj] output_folder [picture size]
In Blender:    Edit > Preferences > Add-ons > Install from Disk, then File > Export > Arcade Model
All materials are baked into three pictures: name.webp (colour), name_n.webp (bumps), name_k.webp (how rough, how
metallic, where it shines). Actions of an armature become movements with the same name.
In Blender the front of a character points along +Y, that is the direction a thing walks in Arcade.
"""
bl_info = {"name": "Arcade Model (.mesh)", "author": "Arcade", "version": (1, 0), "blender": (4, 2, 0),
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


class ExportArcade(bpy.types.Operator):
    """Write the selected objects as one Arcade model"""
    bl_idname = "export_scene.arcade"
    bl_label = "Export Arcade Model"
    filepath: bpy.props.StringProperty(subtype="FILE_PATH")
    size: bpy.props.IntProperty(name="Picture size", default=1024, min=64, max=4096)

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
        export(objs, folder, clean(os.path.splitext(file)[0]), self.size)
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
    objs = [o for o in bpy.context.scene.objects if o.type in {"MESH", "CURVE", "FONT", "SURFACE", "META"} and not o.hide_render]
    export(objs, args[0], name, int(args[1]) if len(args) > 1 else 1024)


if __name__ == "__main__":
    if bpy.app.background and "--" in sys.argv:
        main(sys.argv[sys.argv.index("--") + 1:])
    else:
        register()
