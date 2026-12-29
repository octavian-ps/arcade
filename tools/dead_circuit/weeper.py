"""Turns the bought character "MN D" into the Weeper of Dead Circuit.
blender -b --factory-startup -P weeper.py -- "/path/to/Assets/MN D" models_folder"""
import bpy, os, sys
from math import pi
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from arcade_export import export
pack, folder = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
rig = body = None
# file, movement, poses per second, last frame wanted
for file, name, fps, last in (("IDOL", "stand", 6, 71), ("WALKING", "walk", 4, 321), ("RUN", "run", 4, 521), ("KRIT ATTACK", "shriek", 12, 851), ("ATTACK", "reach", 12, 656)):
    objs, acts = set(bpy.data.objects), set(bpy.data.actions)
    bpy.ops.import_scene.fbx(filepath=os.path.join(pack, "FBX", file + ".FBX"))
    new = set(bpy.data.objects) - objs
    act = (set(bpy.data.actions) - acts).pop()
    act.name, act.use_fake_user, act["poses_per_second"] = name, True, fps
    first = act.frame_range[0]
    act.use_frame_range, act.frame_start, act.frame_end = True, first, last
    if rig is None:
        rig, body = next(o for o in new if o.type == "ARMATURE"), next(o for o in new if o.type == "MESH")
    else:                                   # the same skeleton every time, only the action is needed
        for o in new:
            bpy.data.objects.remove(o)
turn = bpy.data.objects.new("turn", None)      # Arcade wants the face along +Y. The movements would undo a turn of the rig itself.
bpy.context.scene.collection.objects.link(turn)
turn.rotation_euler.z = pi
rig.parent = turn
mat = body.data.materials[0]
mat.use_nodes = True
tree = mat.node_tree
tree.nodes.clear()
out, skin = tree.nodes.new("ShaderNodeOutputMaterial"), tree.nodes.new("ShaderNodeBsdfPrincipled")
tree.links.new(skin.outputs[0], out.inputs[0])
skin.inputs["Roughness"].default_value = 0.5


def picture(name, data):
    n = tree.nodes.new("ShaderNodeTexImage")
    n.image = bpy.data.images.load(os.path.join(pack, "TEXTURES", "standardSurface4_" + name + ".tif"))
    if data:
        n.image.colorspace_settings.name = "Non-Color"
    return n.outputs[0]


tree.links.new(picture("Diffuse", False), skin.inputs["Base Color"])
bumps = tree.nodes.new("ShaderNodeNormalMap")
tree.links.new(picture("Normal_OpenGL", True), bumps.inputs["Color"])
tree.links.new(bumps.outputs[0], skin.inputs["Normal"])
for p in body.data.polygons:
    p.use_smooth = True
bpy.context.scene.render.fps = 30
bpy.context.view_layer.update()
export([body], folder, "weeper", 2048)
