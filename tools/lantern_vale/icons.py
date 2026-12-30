"""Small pictures of the items, and the faces for the talks.
blender -b --factory-startup -P icons.py -- MODELS OUT"""
import os, sys, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from clay import *
import stones


def show(out, name, clay, cell, kind="none", view=(0, 0.0, 0), far=1.0, high=0.25, turned_=25):
    f = clay.fine(cell); m = fine_material(kind); f.data.materials.clear(); f.data.materials.append(m)
    t = m.node_tree; b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED"); k = t.nodes.new("ShaderNodeSeparateColor")
    t.links.new(t.nodes[m["colour"]].outputs[0], b.inputs["Base Color"]); t.links.new(t.nodes[m["kind"]].outputs[0], k.inputs[0]); t.links.new(k.outputs[0], b.inputs["Roughness"]); t.links.new(k.outputs[1], b.inputs["Metallic"])
    bpy.context.scene.render.film_transparent = True; bpy.context.scene.render.image_settings.color_mode = "RGBA"
    picture(out + "/%s.png" % name, [f], [(turned_, high * far, view, far)], (192, 192), 60)
    subprocess.run(["magick", out + "/%s.png" % name, "-trim", "+repage", "-resize", "112x112", "-gravity", "center", "-background", "none", "-extent", "128x128", "-quality", "88", out + "/%s.webp" % name], check=True)
    os.remove(out + "/%s.png" % name)


def coin(c):
    c.add(turned(tube([(0, -0.02, 0), (0, 0.02, 0)], 0.155), (0, 0, 0)), "#c47a3e", 0, 0.3, 0.95); c.cut(half_space((0, -0.025, 0), (0, -1, 0)), 0.006); c.cut(half_space((0, 0.03, 0), (0, 1, 0)), 0.006)
    c.add(tube([(0.15 * math.cos(a), -0.026, 0.15 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 33)], 0.013), "#e0a060", 0.004, 0.3, 0.95)
    c.add(turned(box((0, -0.03, 0), (0.055, 0.012, 0.055), 0.01), (0, 45, 0), (0, -0.03, 0)), "#f0b870", 0.006, 0.3, 0.95)


def tonic(c):
    c.add(loft([(-0.16, 0, 0, 0.09, 0.09), (-0.10, 0, 0, 0.135, 0.135), (0.0, 0, 0, 0.12, 0.12), (0.06, 0, 0, 0.05, 0.05), (0.13, 0, 0, 0.045, 0.045)]), "#c8343c", 0, 0.08); c.add(ring((0, 0, 0.13), 0.05, 0.05, 0.012, 0.012), "#d8604c", 0.004, 0.1)
    c.add(tube([(0, 0, 0.13), (0, 0, 0.19)], 0.036), "#b08a5a", 0.003, 0.9); c.add(ring((0, 0, 0.055), 0.055, 0.055, 0.014, 0.014), "#d9b36a", 0.004, 0.7); c.add(ball((-0.05, -0.105, -0.03), (0.022, 0.02, 0.045)), "#ff9a8a", 0.02, 0.05)


def amber(c):
    r = np.random.default_rng(5); c.add(ball((0, 0, 0), (0.15, 0.12, 0.17)), "#f09a2a", 0, 0.12)
    for i in range(16): d = r.normal(0, 1, 3); d /= np.linalg.norm(d); c.cut(half_space(d * 0.118, d), 0.012)
    c.paint(ball((0.03, -0.1, -0.02), 0.06), "#ffd060", 0.05)


def vest(c):
    c.add(loft([(-0.20, 0, 0, 0.145, 0.085), (-0.05, 0, 0, 0.13, 0.08), (0.10, 0, 0, 0.165, 0.09), (0.18, 0, 0, 0.12, 0.07)], 0.012, 0.012, 9, 2, 0.1), "#7a4c30", 0, 0.7)
    c.cut(both(tube([(0.19, -0.2, 0.06), (0.19, 0.2, 0.06)], 0.07)), 0.01); c.cut(tube([(0, -0.2, 0.2), (0, 0.2, 0.2)], 0.075), 0.01)
    c.paint((lambda x, y, z: np.maximum(np.abs(x) - 0.008, y), V(-.02, -.2, -.3), V(.02, 0, .3)), "#3a2418", 0.003)
    for z in (-0.14, -0.07, 0.0, 0.07):
        for x in (-0.09, -0.045, 0.045, 0.09): c.add(ball((x, -0.075 - 0.012 * (abs(x) < 0.06), z), 0.0115), "#d8b060", 0.002, 0.3, 0.9)


def charm(c):
    c.add(tube([(0.10 * math.cos(a), 0, 0.09 + 0.10 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 33)], 0.013), "#d9a94e", 0, 0.3, 0.95)
    c.add((lambda x, y, z: np.maximum(np.hypot(x / 0.055, (z + 0.10) / 0.16) - 1 + 0.10 * np.abs(np.sin(z * 120 + np.abs(x) * 80)) * (np.abs(x) > .02), np.abs(y) * 40 - 0.4) * 0.03, V(-.08, -.03, -.3), V(.08, .03, .08)), "#6fc6c0", 0.0, 0.8); c.add(tube([(0, -0.01, 0.0), (0, -0.01, -0.27)], 0.006), "#eef4e8", 0.002, 0.7)


def pouch(c):
    c.add(loft([(-0.17, 0, 0, 0.12, 0.11), (-0.10, 0, 0, 0.165, 0.15), (0.0, 0, 0, 0.15, 0.135), (0.08, 0, 0, 0.055, 0.052), (0.13, 0, 0, 0.095, 0.085)]), "#a0673a", 0, 0.8)
    c.rough_up(lambda x, y, z: np.where(z > -0.06, 0.006 * np.sin(np.arctan2(y, x) * 11), 0)); c.cut(ball((0, 0, 0.16), (0.075, 0.065, 0.04)), 0.01)
    c.add(ring((0, 0, 0.08), 0.058, 0.055, 0.016, 0.016), "#e8c070", 0.004, 0.6)
    for x, y, z, a in ((0.15, -0.12, -0.155, 80), (-0.13, -0.15, -0.16, 95), (0.03, -0.20, -0.16, 88)): c.add(turned(tube([(0, -0.009, 0), (0, 0.009, 0)], 0.045), (a, 0, 0), (x, y, z)), "#f0b050", 0, 0.3, 0.95)


def key(c):
    c.add(tube([(0, 0, -0.2), (0, 0, 0.08)], 0.018), "#8f7a4e", 0, 0.4, 0.9); c.add(tube([(0.065 * math.cos(a), 0, 0.14 + 0.065 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 33)], 0.018), "#a88f5a", 0.01, 0.4, 0.9)
    for z, w in ((-0.17, 0.08), (-0.11, 0.06)): c.add(box((w / 2, 0, z), (w / 2, 0.012, 0.016), 0.005), "#8f7a4e", 0.004, 0.4, 0.9)


def flare(c):
    for k in range(8): a = k * math.pi / 4; c.add(tube([(0.07 * math.sin(a), 0, 0.07 * math.cos(a)), (0.19 * math.sin(a), 0, 0.19 * math.cos(a))], [0.026, 0.004]), "#ffb040", 0.01, 0.6)
    c.add(ball((0, 0, 0), 0.085), "#ffe08a", 0.02, 0.5)


def blade(gold, steel):
    def make(c):
        c.add((lambda x, y, z: np.maximum(np.maximum((np.abs(x) + np.abs(y) * 3 - np.interp(z, [-.02, .22, .30], [.030, .028, .001])) * .3, -.03 - z), z - .30), V(-.05, -.02, -.03), V(.05, .02, .3)), steel, 0, .22, .9)
        c.add(tube([(-.10, 0, -.02), (0, 0, -.045), (.10, 0, -.02)], .016), gold, .004, .3, .95); c.add(tube([(0, 0, -.04), (0, 0, -.18)], .015), "#5a3524", 0.002, .7); c.add(ball((0, 0, -.20), .026), gold, .004, .3, .95); c.turned = True
    return make


if __name__ == "__main__":
    models, out = sys.argv[sys.argv.index("--") + 1:][:2]; os.makedirs(out, exist_ok=True)
    for n, make in (("tonic", tonic), ("amber", amber), ("pouch", pouch)):      # what lies on the ground
        begin(); c = Clay("loot " + n); make(c); f = c.fine(0.004); l = light(f, 700); bake("Loot" + n, [(f, l)], 256, "none", 0.008, ao_far=0.05); stones.ship(models, "loot_" + n, [l])
    for n, make, turned_ in (("coin", coin, 25), ("tonic", tonic, 20), ("amber", amber, 20), ("vest", vest, 25), ("charm", charm, 15), ("key", key, 15), ("flare", flare, 0), ("sword", blade("#b98a45", "#c9ced6"), 0), ("dawn", blade("#e0a640", "#ffdc98"), 0)):
        begin(); c = Clay("icon " + n); make(c); show(out, n, c, 0.0022, far=1.0, high=0.12, turned_=turned_)
        if n in ("sword", "dawn"): subprocess.run(["magick", out + "/%s.webp" % n, "-background", "none", "-rotate", "40", "-trim", "+repage", "-resize", "116x116", "-gravity", "center", "-extent", "128x128", "-quality", "88", out + "/%s.webp" % n], check=True)
