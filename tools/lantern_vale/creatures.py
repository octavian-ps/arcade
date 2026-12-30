"""Those who put out the lights: the wickling (a burnt-down candle), the ash moth, and the Snuffer.
blender -b --factory-startup -P creatures.py -- FOLDER NAME [PICTURE.png]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from people import *
from moves import cycle, arm, fist, sin, cos, TAU, SIDES, ease, keys


class Creature(Person):
    def __init__(self, name, bones, proxy, **k):
        self.name, self.k, self.B, self.plain, self.sets, self.glowing = name, k, bones, proxy, {}, []

    def glow(self, bone, body, colour, tris, strength=3.0, cell=0.004):
        self.glowing.append((bone, body, colour, tris, strength, cell))

    def finish(self, folder, show, movements):
        rig, k = Rig(self.B), self.k
        rig.proxy(self.plain, k.get("cell", 0.012))
        fine = {m: [(c.fine(cell, painter), tris, pull) for c, tris, cell, painter, pull in l] for m, l in self.sets.items()}
        every = [f for l in fine.values() for f, _, _ in l]
        lows = []
        for mat, l in fine.items():
            pairs = [(f, light(f, tris)) for f, tris, _ in l]
            bake(mat, pairs, k.get("size", {}).get(mat, 1024), k.get("kinds", {}).get(mat, "wax"), k.get("reach", 0.012), others=every, ao_far=k.get("ao", 0.12))
            for (f, o), (_, _, pull) in zip(pairs, l):
                rig.pull(o, pull); lows.append(o)
        for i, (bone, body, colour, tris, strength, cell) in enumerate(self.glowing):
            f = Clay("Glow%d" % i).add(body, colour, 0).fine(cell)
            o = light(f, tris); o.data.materials.clear(); o.data.materials.append(shiny("Glow%d" % i, colour, strength))
            rig.pull(o, rig.all_to(bone)); lows.append(o); every.append(f)
        for f in every:
            bpy.data.objects.remove(f)
        movements(rig)
        rig.ob.animation_data.action = bpy.data.actions["stand"]
        os.makedirs(folder, exist_ok=True)
        arcade_export.export_model(lows, folder, self.name)
        if show:
            z = k.get("middle", 0.6); far = k.get("far", 2.4)
            picture(show, lows, [(20, 0.2, (0, 0, z), far), (110, 0.2, (0, 0, z), far), (200, 0.3, (0, 0, z), far)], (560, 700), 55)


def wickling(folder, show):
    B = {"hips": ((0, 0.01, 0.26), (0, 0.01, 0.34), None), "spine": ((0, 0.01, 0.34), (0, 0.005, 0.45), "hips"), "chest": ((0, 0.005, 0.45), (0, 0, 0.56), "spine"),
         "head": ((0, 0, 0.58), (0, 0, 0.84), "chest"), "jaw": ((0, 0.0, 0.66), (0, -0.14, 0.62), "head"),
         "no_wick1": ((0, 0.0, 0.90), (0, 0.015, 0.99), "head"), "no_wick2": ((0, 0.015, 0.99), (0, 0.06, 1.07), "no_wick1")}
    for e, s in ((".L", 1), (".R", -1)):
        B["shoulder" + e] = ((s * 0.03, 0, 0.53), (s * 0.115, 0, 0.53), "chest")
        B["arm" + e] = ((s * 0.125, 0, 0.525), (s * 0.235, 0.012, 0.415), "shoulder" + e)
        B["fore" + e] = ((s * 0.235, 0.012, 0.415), (s * 0.355, 0, 0.295), "arm" + e)
        B["hand" + e] = ((s * 0.355, 0, 0.295), (s * 0.405, -0.005, 0.245), "fore" + e)
        B["finger" + e] = ((s * 0.405, -0.005, 0.245), (s * 0.455, -0.005, 0.190), "hand" + e)
        B["thigh" + e] = ((s * 0.080, 0.01, 0.255), (s * 0.095, -0.012, 0.150), "hips")
        B["shin" + e] = ((s * 0.095, -0.012, 0.150), (s * 0.098, 0.022, 0.050), "thigh" + e)
        B["foot" + e] = ((s * 0.098, 0.022, 0.050), (s * 0.108, -0.085, 0.020), "shin" + e)
    wax, soot, pale = "#a7909c", "#3d3447", "#e9d9c4"
    q = Clay("p")
    q.add(ball((0, 0.01, 0.33), (0.135, 0.12, 0.13)), soft=0).add(ball((0, 0, 0.48), (0.105, 0.095, 0.10)), soft=0.05).add(ball((0, 0, 0.73), (0.165, 0.15, 0.15)), soft=0.03).add(tube([(0, 0, 0.88), (0, 0.06, 1.07)], 0.02), soft=0.02)
    limbs = both(tube(line(B, ("shoulder.L", 0.6), "arm.L", "fore.L", "hand.L"), [0.045, 0.042, 0.036, 0.034]))
    legs = both(tube(line(B, "thigh.L", "shin.L", "foot.L"), [0.062, 0.050, 0.044]))
    feet_ = both(tube(line(B, ("foot.L", 0.0, (0, 0.01, -0.010)), ("foot.L", 1.0, (0, 0, 0.012))), [0.042, 0.040]))
    for b in (limbs, legs, feet_, both(tube(line(B, "hand.L", ("finger.L", 1)), [0.034, 0.02]))):
        q.add(b, soft=0.02)
    c = Creature("wickling", B, q, size={"Wax": 1024}, middle=0.52, far=2.2, reach=0.010)
    w = Clay("Wax")
    w.add(ball((0, 0.01, 0.325), (0.150, 0.132, 0.135)), wax, 0, 0.42)
    w.add(ball((0, 0.0, 0.48), (0.112, 0.100, 0.105)), wax, 0.06, 0.42)
    w.add(limbs, soot, 0.03, 0.5, edge=0.05); w.add(legs, soot, 0.03, 0.5, edge=0.05); w.add(feet_, soot, 0.03, 0.5)
    for k, (dx, dy) in enumerate(((0.026, -0.030), (0.0, -0.045), (-0.024, -0.030))):
        a = P(B, "foot.L", 1)
        w.add(both(tube([a + V(dx, 0.0, 0.004), a + V(dx * 1.4, dy, -0.006)], [0.020, 0.012])), soot, 0.008, 0.5)
    o = P(B, "hand.L"); d = (P(B, "hand.L", 1) - o) / np.linalg.norm(P(B, "hand.L", 1) - o); n = V(-0.70, 0.0, -0.71)
    w.add(both(tube([o, o + d * 0.045], [0.032, 0.040], 0.6, n)), soot, 0.015, 0.5)
    for b, long in ((0.030, 0.085), (0.0, 0.100), (-0.030, 0.082)):
        p0 = o + d * 0.045 + V(0, -b, 0)
        w.add(both(tube([p0, p0 + d * long * 0.5 + V(0, -b * 0.35, 0), p0 + d * long + n * 0.030 + V(0, -b * 0.3, 0)], [0.0155, 0.0135, 0.002])), "#6d5f7c", 0.006, 0.3)
    w.add(both(tube([o + d * 0.02 + V(0, -0.025, 0), o + d * 0.05 + V(0, -0.065, 0), o + d * 0.09 + V(0, -0.070, 0) + n * 0.02], [0.014, 0.012, 0.002])), "#6d5f7c", 0.006, 0.3)
    # the head: a candle end, molten on top
    w.add(ball((0, 0.0, 0.725), (0.180, 0.160, 0.140)), wax, 0.03, 0.4)
    w.add(ball((0, 0.0, 0.80), (0.150, 0.140, 0.095)), pale, 0.05, 0.36, edge=0.03)
    w.add(tube([(0.085 * math.sin(a), 0.082 * math.cos(a), 0.878 + 0.006 * math.sin(a * 3)) for a in np.linspace(0, TAU, 21)], 0.026), pale, 0.02, 0.34)
    w.cut(ball((0, 0, 0.905), (0.066, 0.064, 0.030)), 0.012, "#8d7467")
    rng = np.random.default_rng(12)
    for i in range(15):                          # drops that ran down and became stiff
        a = TAU * i / 15 + rng.uniform(-0.1, 0.1)
        if abs(math.sin(a)) < 0.62 and math.cos(a) > 0: long = rng.uniform(0.03, 0.05)
        else: long = rng.uniform(0.08, 0.21)
        at = lambda z, out: V(math.sin(a) * out, -math.cos(a) * out * 0.90, z)
        r = lambda z: 0.180 * math.sqrt(max(0.05, 1 - ((z - 0.725) / 0.150) ** 2)) if z > 0.62 else 0.140
        zs = np.linspace(0.875, 0.875 - long, 5)
        w.add(tube([at(z, max(r(z), 0.095) + 0.004) for z in zs], [0.016, 0.014, 0.012, 0.0135, 0.0165]), pale, 0.010, 0.33)
    w.add(both(tube([(0.022, -0.158, 0.755), (0.070, -0.150, 0.790), (0.125, -0.112, 0.812)], [0.018, 0.021, 0.014])), pale, 0.018, 0.4)
    w.cut(both(turned(ball((0.068, -0.158, 0.738), (0.042, 0.040, 0.030)), (0, -20, 0), (0.068, -0.158, 0.738))), 0.012, "#1c1626")
    grin = lambda x, y, z: np.maximum(np.maximum(np.abs(z - (0.640 + 2.0 * x * x)) - 0.016 * np.clip(1.1 - np.abs(x) / 0.115, 0, 1) - 0.003, np.abs(x) - 0.112), y + 0.06)
    w.cut((grin, V(-0.12, -0.22, 0.60), V(0.12, -0.05, 0.70)), 0.006, "#1a1222")
    for i in range(8):
        x = -0.084 + i * 0.024; zt = 0.640 + 2.0 * x * x
        s = 1 if i % 2 else -1
        y = -0.128 * math.sqrt(max(0, 1 - (x / 0.17) ** 2)) + 0.004
        w.add(tube([(x, y, zt + s * 0.020), (x, y - 0.004, zt - s * 0.010)], [0.011, 0.002]), pale, 0.003, 0.3)
    w.rough_up(folds(0.05, 0.007, (1, 1, 0.8), 6))
    w.painter = lambda p, nor, hollow, colour, paint: colour.__imul__((0.55 + 0.55 * np.clip((p[:, 2] - 0.02) / 0.5, 0, 1))[:, None] * np.array([1.0, 0.97, 1.04]))

    def jaw(p, col, m):
        k = np.clip((0.640 + 2.0 * p[:, 0] ** 2 - p[:, 2]) / 0.006, 0, 1) * np.clip((-0.03 - p[:, 1]) / 0.06, 0, 1) * np.clip((p[:, 2] - 0.565) / 0.03, 0, 1) * np.clip((0.15 - np.abs(p[:, 0])) / 0.04, 0, 1)
        m *= (1 - k)[:, None]; m[:, col["jaw"]] += k
        return m
    c.into("Wax", w, 9000, 0.0034, w.painter, jaw)
    t = Clay("Wick")
    t.add(tube([(0, 0, 0.86), (0, 0.004, 0.95), (0, 0.020, 1.01), (0, 0.055, 1.05), (0, 0.085, 1.045)], [0.017, 0.015, 0.014, 0.013, 0.010]), "#2a2430", 0, 0.9)
    t.rough_up(lambda x, y, z: 0.0022 * np.sin(z * 260 + np.arctan2(y, x) * 2))
    t.painter = lambda p, nor, hollow, colour, paint: colour.__iadd__(np.clip((p[:, 1] - 0.050) / 0.03, 0, 1)[:, None] * np.array([0.10, 0.16, 0.5]))

    def wick(p, col, m):
        m[:] = 0; k = np.clip((p[:, 2] - 0.955) / 0.05, 0, 1)
        m[:, col["no_wick2"]] = k; m[:, col["no_wick1"]] = 1 - k
        return m
    c.into("Wax", t, 500, 0.0025, t.painter, wick)
    c.glow("head", both(turned(ball((0.066, -0.136, 0.736), (0.031, 0.020, 0.019)), (0, -22, 0), (0.066, -0.136, 0.736))), "#8fd8ff", 300, 6.0)
    c.glow("no_wick2", ball((0, 0.090, 1.045), 0.012), "#8fd8ff", 80, 6.0)

    def moves(rig):
        def arms(p, t, out=0.75, high=-0.5, claw=0.35, w=0.05):
            for e, s, off in SIDES:
                k = w * sin(TAU * t + off * 5)
                arm(p, e, s, (out, -0.1 + k, high + k), (0.35, -0.85, -0.10 + k * 2)); p.add("finger" + e, 0, 40 * claw * s, 0)

        def wick_(p, t, much=6, lean=0):
            p.add("no_wick1", lean * 0.5 + much * 0.5 * sin(TAU * t)); p.add("no_wick2", lean + much * sin(TAU * t - 1), 0, much * cos(TAU * t))

        def plant(p, wide=0.02):
            for e, s, _ in SIDES:
                a = B["foot" + e][0]; p.leg(e, (a[0] + s * wide, a[1], a[2]), 0, 0.5, 0, 16)

        def stand(p, t):
            k = sin(TAU * t); p.move("hips", 0.01 * sin(TAU * t), 0, -0.022 + 0.010 * k)
            p.add("hips", 4, 2 * sin(TAU * t)); p.add("spine", 4 + 2 * k); p.add("head", -6 - 3 * k, 5 * sin(TAU * t + 1), 9 * sin(TAU * t)); p.add("jaw", 7 + 4 * k)
            plant(p); arms(p, t); wick_(p, t)
        rig.movement("stand", 1.8, stand)

        def go(name, speed, seconds, stance, high, lean, bob, up):
            def how(p, t):
                cycle(p, t, speed, seconds, stance, high, lean, bob, 0, 0, 0.030, False, 12)
                p.add("head", -lean * 0.4, 8 * sin(TAU * t)); p.add("jaw", 10 + 6 * sin(TAU * 2 * t))
                arms(p, t, 0.8, up, 0.5, 0.18); wick_(p, t, 14, 10 + lean)
            rig.movement(name, seconds, how)
        go("walk", 1.2, 0.56, 0.55, 0.05, 8, 0.012, -0.5)
        go("run", 3.8, 0.34, 0.36, 0.09, 24, 0.026, 0.15)

        def attack(p, t):
            a = keys(t, (0, 0), (0.45, 1), (0.60, -1), (0.75, -0.8), (1, 0))
            p.move("hips", 0, 0.05 * max(a, 0) - 0.16 * max(-a, 0), -0.05 * max(a, 0) + 0.05 * max(-a, 0) - 0.02)
            p.add("hips", -10 * a); p.add("spine", -14 * a); p.add("chest", -14 * a); p.add("head", 20 * a); p.add("jaw", 12 + 22 * max(0, -a) + 10 * max(0, a))
            for e, s, _ in SIDES:
                f = B["foot" + e][0]; p.leg(e, (f[0] + s * 0.03, f[1] + s * 0.05, f[2] + 0.03 * max(0, -a)), 14 * max(0, -a), 0.5, 0, 14)
                arm(p, e, s, (0.75 - 0.25 * a * 0, -0.2 + 0.5 * a if a > 0 else -0.2 + 0.9 * a, 0.2 + 0.75 * a), (0.30, -0.7 + 0.5 * max(a, 0), 0.5 * a + 0.15)); p.add("finger" + e, 0, (10 if a > 0 else 45) * s)
            wick_(p, t, 10, -25 * a)
        rig.movement("attack", 0.75, attack, False)

        def hit(p, t):
            a = keys(t, (0, 0), (0.25, 1), (1, 0))
            p.move("hips", 0, 0.08 * a, -0.03 * a); p.add("spine", -20 * a, 0, 14 * a); p.add("head", -16 * a, 0, -18 * a); p.add("jaw", 26 * a); plant(p, 0.03)
            arms(p, t, 0.9, -0.4 + 0.9 * a, 0, 0); wick_(p, t, 5, -30 * a)
        rig.movement("hit", 0.36, hit, False)

        def die(p, t):                               # melts away into a puddle
            a, b = ease(t * 2.5), ease((t - 0.25) / 0.6)
            p.move("hips", 0, 0.06 * a, -0.02 * a - 0.17 * b); p.add("spine", -18 * a + 30 * b); p.add("head", -20 * a + 55 * b, 12 * b); p.add("jaw", 30 * a)
            for e, s, _ in SIDES:
                f = B["foot" + e][0]; p.leg(e, (f[0] + s * (0.03 + 0.09 * b), f[1] - 0.05 * b, f[2]), 0, 0.9, 0, 20 + 20 * b)
                arm(p, e, s, (0.9, -0.2 * b, 0.5 * a - 1.0 * b), (0.7, -0.6, -0.2 - 0.5 * b))
            wick_(p, t, 3, 50 * b)
        rig.movement("die", 1.0, die, False)
    c.finish(folder, show, moves)


def moth(folder, show):
    B = {"hips": ((0, 0.02, 0.0), (0, -0.12, 0.05), None), "head": ((0, -0.13, 0.05), (0, -0.28, 0.06), "hips"), "tail1": ((0, 0.03, 0.0), (0, 0.17, -0.06), "hips"), "tail2": ((0, 0.17, -0.06), (0, 0.33, -0.16), "tail1")}
    for e, s in ((".L", 1), (".R", -1)):
        B["wingA" + e] = ((s * 0.05, -0.06, 0.09), (s * 0.36, -0.17, 0.13), "hips"); B["wingB" + e] = ((s * 0.36, -0.17, 0.13), (s * 0.72, -0.24, 0.15), "wingA" + e)
        B["low" + e] = ((s * 0.05, 0.05, 0.07), (s * 0.40, 0.28, 0.06), "hips"); B["feeler" + e] = ((s * 0.04, -0.24, 0.12), (s * 0.20, -0.42, 0.26), "head")
        B["claw" + e] = ((s * 0.05, -0.08, -0.05), (s * 0.08, -0.18, -0.20), "hips")
    fur, grey, pale, cold = "#4a4258", "#7b7089", "#d9cfdf", "#7fc8ff"
    plain = Clay("p").add(tube([(0, -0.22, 0.06), (0, 0, 0.03), (0, 0.33, -0.16)], [0.09, 0.12, 0.05]), soft=0)
    c = Creature("moth", B, plain, size={"Wings": 1024, "Fur": 1024}, kinds={"Fur": "none", "Wings": "none"}, middle=0.0, far=3.2, reach=0.012)
    f = Clay("Fur")
    f.add(ball((0, -0.02, 0.045), (0.105, 0.135, 0.100)), fur, 0, 0.95)
    f.add(tube([(0, 0.06, 0.01), (0, 0.17, -0.055), (0, 0.27, -0.12), (0, 0.345, -0.175)], [0.082, 0.078, 0.055, 0.012]), grey, 0.03, 0.9)
    for i in range(5):
        t = 0.12 + i * 0.17; a = V(0, 0.06, 0.01) + (V(0, 0.33, -0.165) - V(0, 0.06, 0.01)) * t
        f.paint(turned(ring(a, 0.2, 0.2, 0.2, 0.009), (-58, 0, 0), a), fur, 0.004)
    f.add(ball((0, -0.215, 0.060), (0.078, 0.070, 0.066)), grey, 0.012, 0.9)
    rng = np.random.default_rng(2)
    for i in range(46):                               # a thick collar
        a = TAU * i / 23 + rng.uniform(-0.1, 0.1); lay = i // 23
        o = V(math.sin(a), 0, math.cos(a))
        p0 = V(0, -0.150 + 0.035 * lay, 0.050) + o * 0.060
        long = rng.uniform(0.085, 0.125) * (1.15 if lay else 1)
        f.add(tube([p0, p0 + o * long * 0.55 + V(0, 0.018, 0), p0 + o * long * 0.85 + V(0, 0.055, -0.01)], [0.026, 0.021, 0.002], 0.6, V(0, -1, 0)), pale if lay == 0 else grey, 0.006, 0.95)
    for s in (-1, 1):
        f.cut(ball((s * 0.052, -0.258, 0.072), (0.034, 0.030, 0.034)), 0.008, "#17131f")
        q = [V(s * a, b, z) for a, b, z in ((0.030, -0.245, 0.115), (0.070, -0.320, 0.190), (0.130, -0.385, 0.240), (0.205, -0.425, 0.262))]
        f.add(tube(q, [0.0085, 0.007, 0.0055, 0.003]), "#2f2a3a", 0.004, 0.8)
        for i in range(11):                           # feathered feelers
            t = 0.22 + i * 0.07; k = min(int(t * 3), 2); b0 = q[k] + (q[k + 1] - q[k]) * (t * 3 - k)
            long = 0.055 * math.sin(math.pi * min(1, t * 1.02)) + 0.008
            for u in (-1, 1):
                f.add(tube([b0, b0 + V(s * 0.25, -0.35, 0.9 * u) * long], [0.0042, 0.0018]), "#5d5470", 0.001, 0.8)
        for j in range(2):
            r = [V(s * 0.055, -0.09 + j * 0.07, -0.03), V(s * 0.115, -0.13 + j * 0.08, -0.095), V(s * 0.085, -0.17 + j * 0.10, -0.175), V(s * 0.070, -0.19 + j * 0.1, -0.215)]
            f.add(tube(r, [0.014, 0.011, 0.008, 0.002]), "#2f2a3a", 0.006, 0.6)
    f.rough_up(lambda x, y, z: noise(x, y * 0.5, z, 0.012, 2) * 0.0045)
    c.into("Fur", f, 7000, 0.0032, None, None)
    base = {}

    def fur_pull(p, col, w):
        w[:] = 0
        t = np.clip((p[:, 1] - 0.05) / 0.08, 0, 1); u = np.clip((p[:, 1] - 0.16) / 0.10, 0, 1); h = np.clip((-0.165 - p[:, 1]) / 0.03, 0, 1) * (np.hypot(p[:, 0], p[:, 2] - 0.06) < 0.5)
        front = p[:, 1] < -0.235; h = np.where(front, 1, h * (np.hypot(p[:, 0], p[:, 2] - 0.06) < 0.09))
        w[:, col["hips"]] = (1 - t) * (1 - h); w[:, col["tail1"]] = t * (1 - u); w[:, col["tail2"]] = t * u; w[:, col["head"]] = h
        for e, s in ((".L", 1), (".R", -1)):
            on = (p[:, 0] * s > 0.028) & (p[:, 1] < -0.24) & (p[:, 2] > 0.108); w[on] = 0; w[on, col["feeler" + e]] = 1
            on = (p[:, 0] * s > 0.040) & (p[:, 2] < -0.045) & (p[:, 1] < 0.03); w[on] = 0; w[on, col["claw" + e]] = 1
        return w
    c.sets["Fur"][0] = (*c.sets["Fur"][0][:4], fur_pull)
    # wings: a thin sheet with an outline, veins and eyes that shine
    def wing(outline, lift, spots):
        def sheet(x, y, z):
            a = np.abs(x)
            h = lift(a, y)
            return np.maximum(np.abs(z - h) - 0.0045 - 0.004 * np.clip(1 - a / 0.3, 0, 1), outline(a, y)) * 0.8
        return sheet
    def fore(a, y):
        # from the shoulder to the tip and back along a wavy edge
        t = np.clip((a - 0.03) / 0.72, 0, 1.2)
        top = -0.075 - 0.21 * np.sin(np.clip(t, 0, 1) * 1.45); low = -0.02 + 0.115 * np.sin(np.clip(t * 1.05, 0, 1) * math.pi) - 0.20 * t ** 2.6 + 0.012 * np.sin(a * 62)
        return np.maximum(np.maximum(top - y, y - low), np.maximum(a - 0.745, 0.028 - a))
    def hind(a, y):
        r = np.hypot((a - 0.235) / 1.05, (y - 0.185) / 0.95)
        w = np.arctan2(y - 0.185, a - 0.235)
        return np.maximum(r - 0.215 - 0.016 * np.sin(w * 9) - 0.035 * np.clip(np.cos(w - 0.9), 0, 1), 0.030 - a)
    lift1, lift2 = (lambda a, y: 0.090 + 0.075 * np.clip(a, 0, 1)), (lambda a, y: 0.066 - 0.01 * a)
    for name, outline, lift, eye, pull in (("Wings", fore, lift1, ((0.50, -0.165, 0.052),), None), ("Hind", hind, lift2, ((0.270, 0.215, 0.066),), None)):
        g = Clay(name)
        lo, hi = (V(-0.76, -0.32, 0.06), V(0.76, 0.13, 0.17)) if outline is fore else (V(-0.52, -0.06, 0.04), V(0.52, 0.45, 0.09))
        g.add((wing(outline, lift, None), lo, hi), grey, 0, 0.85)
        vein = lambda x, y, z: np.abs(np.mod(np.arctan2(y + 0.03, np.abs(x)) * 5.2, 1) - 0.5) * np.hypot(x, y) * 0.35 - 0.0024
        g.paint((vein, lo, hi), fur, 0.004, much=0.85)
        g.paint(((lambda x, y, z, o=outline: -(o(np.abs(x), y) + 0.020)), lo, hi), "#2f2939", 0.012, much=0.9)
        g.paint(((lambda x, y, z, o=outline: np.maximum(-(o(np.abs(x), y) + 0.040), o(np.abs(x), y) + 0.030)), lo, hi), pale, 0.004, much=0.8)
        for ex, ey, er in eye:
            ring_ = lambda r0, r1: (lambda x, y, z: np.maximum(np.hypot(np.abs(x) - ex, y - ey) - r1, r0 - np.hypot(np.abs(x) - ex, y - ey)))
            g.paint((ring_(0, er), lo, hi), "#2a2338", 0.003); g.paint((ring_(er * 0.72, er * 0.88), lo, hi), pale, 0.003); g.paint((ring_(0, er * 0.52), lo, hi), cold, 0.006)

        def wing_pull(p, col, w, fore_=outline is fore):
            w[:] = 0
            for e, s in ((".L", 1), (".R", -1)):
                on = p[:, 0] * s >= 0
                if fore_:
                    k = np.clip((np.abs(p[:, 0]) - 0.26) / 0.22, 0, 1); w[on, col["wingB" + e]] = k[on]; w[on, col["wingA" + e]] = 1 - k[on]
                else: w[on, col["low" + e]] = 1
            return w
        c.into("Wings", g, 2600, 0.0036, None, wing_pull)
        for ex, ey, er in eye:
            c.glow(("wingB" if outline is fore else "low") + ".L", ball((ex, ey, lift(ex, ey)), (er * 0.36, er * 0.36, 0.010)), cold, 90, 3.0); c.glow(("wingB" if outline is fore else "low") + ".R", ball((-ex, ey, lift(ex, ey)), (er * 0.36, er * 0.36, 0.010)), cold, 90, 3.0)
    c.glow("head", both(ball((0.053, -0.252, 0.073), (0.025, 0.022, 0.026))), cold, 300, 6.0)

    def moves(rig):
        def flap(p, a, twist=0):                      # a: degrees up
            for e, s in ((".L", 1), (".R", -1)):
                p.add("wingA" + e, twist, -a * s, 0); p.add("low" + e, twist, -a * 0.8 * s, 0)

        def fly(name, seconds, beats, lean, much, loops=True, extra=None):
            def how(p, t):
                w = TAU * t * beats
                p.move("hips", 0, 0, 0.035 * sin(w + 1.9) + 0.03 * sin(TAU * t)); p.add("hips", lean + 4 * sin(TAU * t), 3 * sin(TAU * t + 1))
                flap(p, 14 + much * cos(w), 7 * sin(w))
                for e, s in ((".L", 1), (".R", -1)):
                    p.add("wingB" + e, 0, -0.6 * much * cos(w - 1.0) * s, 0); p.add("feeler" + e, 6 * sin(w * 0.5 + s), 0, 5 * sin(TAU * t) * s); p.add("claw" + e, 12 * sin(TAU * t + s))
                p.add("tail1", -5 * cos(w - 0.6)); p.add("tail2", -8 * cos(w - 1.2)); p.add("head", -lean * 0.7)
                if extra: extra(p, t)
            rig.movement(name, seconds, how, loops)
        fly("stand", 1.6, 3, -6, 38); fly("walk", 1.2, 3, 8, 42); fly("run", 0.8, 3, 20, 46)

        def spit(p, t):
            a = keys(t, (0, 0), (0.4, 1), (0.55, -1), (1, 0)); p.add("hips", -26 * a); p.add("head", 14 * a); p.add("tail1", 30 * a); p.add("tail2", 30 * a); p.move("hips", 0, 0.10 * a, 0.05 * a)
        fly("attack", 0.7, 2, 0, 40, False, spit)
        fly("hit", 0.4, 1, 0, 30, False, lambda p, t: (p.add("hips", -30 * sin(math.pi * t), 30 * sin(math.pi * t)), p.move("hips", 0, 0.12 * sin(math.pi * t), 0)))

        def die(p, t):
            a = ease(t * 1.3); p.move("hips", 0, 0.1 * a, -1.05 * ease(t * 1.25) ** 1.5); p.add("hips", -60 * a, 160 * a * 0.4)
            flap(p, 66 * a + 12 * sin(TAU * t * 4) * (1 - a)); p.add("tail1", 30 * a); p.add("tail2", 40 * a)
            for e, s in ((".L", 1), (".R", -1)): p.add("claw" + e, 60 * a); p.add("feeler" + e, 30 * a)
        rig.movement("die", 1.0, die, False)
    c.finish(folder, show, moves)


def snuffer(folder, show):
    """Made half as large as it stands in the game. A hunched giant under a bronze cone, with the staff that put out the lights."""
    w = 0.27
    B = {"hips": ((0, 0.05, 0.80), (0, 0.04, 0.93), None), "spine": ((0, 0.04, 0.93), (0, 0.01, 1.10), "hips"), "chest": ((0, 0.01, 1.10), (0, -0.06, 1.36), "spine"),
         "neck": ((0, -0.08, 1.38), (0, -0.16, 1.44), "chest"), "head": ((0, -0.16, 1.44), (0, -0.18, 1.80), "neck"), "no_chain": ((0.0, -0.18, 1.0), (0, -0.2, 0.8), "spine")}
    for e, s in ((".L", 1), (".R", -1)):
        B["shoulder" + e] = ((s * 0.05, -0.03, 1.36), (s * (w - 0.02), -0.02, 1.38), "chest")
        B["arm" + e] = ((s * w, -0.02, 1.38), (s * (w + 0.235), 0.0, 1.145), "shoulder" + e)
        B["fore" + e] = ((s * (w + 0.235), 0.0, 1.145), (s * (w + 0.475), -0.02, 0.905), "arm" + e)
        B["hand" + e] = ((s * (w + 0.475), -0.02, 0.905), (s * (w + 0.555), -0.02, 0.825), "fore" + e)
        B["finger" + e] = ((s * (w + 0.555), -0.02, 0.825), (s * (w + 0.61), -0.02, 0.765), "hand" + e); B["tip" + e] = ((s * (w + 0.61), -0.02, 0.765), (s * (w + 0.66), -0.02, 0.70), "finger" + e)
        B["thumb" + e] = ((s * (w + 0.49), -0.06, 0.88), (s * (w + 0.55), -0.12, 0.81), "hand" + e)
        B["thigh" + e] = ((s * 0.13, 0.05, 0.78), (s * 0.15, 0.01, 0.42), "hips"); B["shin" + e] = ((s * 0.15, 0.01, 0.42), (s * 0.155, 0.05, 0.11), "thigh" + e)
        B["foot" + e] = ((s * 0.155, 0.05, 0.11), (s * 0.165, -0.12, 0.04), "shin" + e); B["toe" + e] = ((s * 0.165, -0.12, 0.04), (s * 0.17, -0.21, 0.03), "foot" + e)
    plain = Clay("p")
    plain.add(tube([(0, 0.05, 0.74), (0, 0.04, 0.93), (0, 0.0, 1.12), (0, -0.05, 1.32)], [0.17, 0.16, 0.19, 0.17]), soft=0).add(tube([(0, -0.08, 1.36), (0, -0.18, 1.60)], [0.09, 0.12]), soft=0.03)
    plain.add(both(tube(line(B, ("shoulder.L", 0.6), "arm.L", "fore.L", "hand.L", "finger.L", ("tip.L", 1)), [0.09, 0.085, 0.065, 0.045, 0.045, 0.02])), soft=0.03)
    plain.add(both(tube(line(B, "thigh.L", "shin.L", "foot.L"), [0.12, 0.09, 0.07])), soft=0.03).add(both(tube(line(B, ("foot.L", 0.1), ("toe.L", 1)), [0.07, 0.04])), soft=0.03)
    c = Creature("snuffer", B, plain, size={"Cloth": 2048, "Bark": 1024, "Bronze": 1024}, kinds={"Cloth": "cloth", "Bark": "bark", "Bronze": "none"}, middle=0.95, far=4.3, reach=0.014, ao=0.2)
    night, tatter, bark, moss, bronze = "#3e3a58", "#59506f", "#5b4d49", "#6c7a4a", "#b07f45"
    r = Clay("Robe")
    r.add(loft([(0.10, 0, 0.06, 0.400, 0.360), (0.35, 0, 0.05, 0.350, 0.310), (0.62, 0, 0.05, 0.290, 0.255), (0.86, 0, 0.04, 0.240, 0.210), (1.02, 0, 0.02, 0.245, 0.215), (1.20, 0, -0.01, 0.275, 0.225), (1.34, 0, -0.03, 0.262, 0.190), (1.44, 0, -0.07, 0.150, 0.130)], 0.018, 0.038, 13, 5, 1.05), night, 0, 0.92)
    r.cut((lambda x, y, z: z - 0.16 - 0.085 * np.sin(np.arctan2(y, x) * 11) - 0.05 * np.sin(np.arctan2(y, x) * 23 + 1) - 0.03 * np.sin(np.arctan2(y, x) * 5), V(-1, -1, 0), V(1, 1, 0.36)), 0.006)
    r.cut((lambda x, y, z: np.maximum(np.abs(x) - 0.006 - (0.72 - z) * 0.30, y), V(-0.3, -0.6, 0.05), V(0.3, 0, 0.72)), 0.010)
    r.rough_up(folds(0.08, 0.012, (1, 1, 0.5), 3))
    r.paint((lambda x, y, z: z - 0.42 - 0.10 * noise(x, y, z, 0.12, 2), V(-1, -1, 0), V(1, 1, 0.6)), "#2c2840", 0.12)
    r.paint((lambda x, y, z: np.maximum(np.abs(np.abs(x) - 0.030 - (0.72 - z) * 0.30) - 0.012, np.maximum(y, z - 0.72)), V(-0.4, -0.6, 0.05), V(0.4, 0, 0.72)), "#8a7a55", 0.003)
    r.add(both(tube(line(B, ("shoulder.L", 0.6), ("arm.L", 0.1), ("arm.L", 0.8), ("fore.L", 0.25), ("fore.L", 0.62)), [0.105, 0.112, 0.092, 0.098, 0.122])), night, 0.04, 0.92)
    r.cut(both(tube([P(B, "fore.L", 0.20), P(B, "fore.L", 0.70)], [0.050, 0.112])), 0.006, "#1c1928")
    d = (P(B, "fore.L", 1) - P(B, "fore.L")) / np.linalg.norm(P(B, "fore.L", 1) - P(B, "fore.L"))
    m0 = P(B, "fore.L", 0.55)
    r.cut(both((lambda x, y, z: np.where(x > 0.45, 0.035 * np.sin(np.arctan2(y - m0[1], (z - m0[2]) * d[0] - (x - m0[0]) * d[2]) * 6) - ((x - m0[0]) * d[0] + (y - m0[1]) * d[1] + (z - m0[2]) * d[2]), 9.0), V(0.45, -0.4, 0.7), V(1.0, 0.4, 1.3))), 0.006)
    c.into("Cloth", r, 9500, 0.0052)
    m = Clay("Mantle")                               # a mossy collar of rags over stone shoulders
    for lay, (z0, z1, rr, col) in enumerate(((1.13, 1.40, 0.335, tatter), (1.24, 1.45, 0.300, "#6d6283"))):
        m.add(loft([(z0, 0, 0.0, rr + 0.045, rr * 0.80 + 0.03), ((z0 + z1) / 2, 0, -0.01, rr + 0.02, rr * 0.80), (z1 - 0.03, 0, -0.04, rr * 0.72, rr * 0.58), (z1 + 0.02, 0, -0.06, rr * 0.42, rr * 0.38)], 0.016, 0.026, 11 + lay * 2, 3 + lay, z1), col, 0.0, 0.92)
        m.cut((lambda x, y, z, z0=z0, lay=lay: np.where(np.hypot(x, y) > 0.20 - 0 * lay, z - z0 - 0.045 - 0.040 * np.sin(np.arctan2(y, x) * (13 + lay * 4)), 9), V(-1, -1, z0 - 0.1), V(1, 1, z0 + 0.09)), 0.005) if lay == 0 else None
    m.rough_up(folds(0.07, 0.010, (1, 1, 0.6), 31))
    c.into("Cloth", m, 5000, 0.0050, None, lambda p, col, w_: mantle(p, col, w_))
    h = Clay("Hands")
    o = P(B, "hand.L"); d = P(B, "hand.L", 1) - o; d /= np.linalg.norm(d); n = V(-0.707, 0, -0.707); t = V(0, -1, 0)
    at = lambda a, b, k=0.0: o + d * a + t * b + n * k
    h.add(both(tube(line(B, ("fore.L", 0.25), ("fore.L", 0.7), "hand.L"), [0.055, 0.046, 0.038])), bark, 0, 0.85)
    h.add(both(tube([at(0, 0), at(0.07, 0.0), at(0.12, 0)], [0.042, 0.062, 0.060], 0.55, n)), bark, 0.02, 0.85)
    for b, long, r_ in ((0.047, 0.17, 0.0185), (0.016, 0.20, 0.0195), (-0.016, 0.19, 0.0185), (-0.047, 0.155, 0.0165)):
        q = [at(0.105, b), at(0.105 + long * 0.45, b * 1.12, 0.005), at(0.105 + long * 0.78, b * 1.18, 0.022), at(0.105 + long, b * 1.15, 0.05)]
        h.add(both(tube(q, [r_, r_ * 0.9, r_ * 0.75, 0.003])), bark, 0.008, 0.85)
        for k in (1, 2): h.add(both(ball(q[k], r_ * 1.12)), bark, 0.006, 0.85)
    h.add(both(tube([at(0.01, 0.035), at(0.06, 0.085, 0.01), at(0.115, 0.105, 0.02), at(0.16, 0.10, 0.04)], [0.024, 0.021, 0.017, 0.003])), bark, 0.01, 0.85)
    h.add(both(tube(line(B, ("foot.L", 0, (0, 0.03, -0.045)), ("foot.L", 1, (0, 0, 0.02)), ("toe.L", 1, (0, 0, 0.012))), [0.075, 0.075, 0.045])), bark, 0, 0.9)
    h.add(both(tube(line(B, ("shin.L", 0.4), "foot.L"), [0.075, 0.066])), bark, 0.03, 0.9)
    h.cut(half_space((0, 0, 0.0), (0, 0, -1)), 0.004)
    h.rough_up(lambda x, y, z: noise(x, y, z * 0.35, 0.020, 2, 4) * 0.007)
    h.paint((lambda x, y, z: 0.12 - noise(x, y, z, 0.05, 2, 9), V(-1, -1, 0), V(1, 1, 2)), moss, 0.10, much=0.7)
    c.into("Bark", h, 7500, 0.0040)
    # the cone, seen from the front there is a slit with two lights
    k = Clay("Cone")
    tilt = lambda b: turned(b, (12, 0, 0), (0, -0.16, 1.44))
    prof = [(1.405, 0, -0.165, 0.182, 0.182), (1.43, 0, -0.165, 0.176, 0.176), (1.47, 0, -0.165, 0.150, 0.150), (1.62, 0, -0.160, 0.118, 0.118), (1.78, 0, -0.155, 0.072, 0.072), (1.90, 0, -0.150, 0.026, 0.026)]
    k.add(tilt(loft(prof, 0.012)), bronze, 0, 0.38, 0.9)
    k.add(tilt(ring((0, -0.165, 1.415), 0.186, 0.186, 0.012, 0.017)), "#d09a52", 0.004, 0.32, 1.0); k.add(tilt(ring((0, -0.164, 1.475), 0.150, 0.150, 0.010, 0.010)), "#d09a52", 0.004, 0.32, 1.0)
    k.add(tilt(ring((0, -0.158, 1.70), 0.098, 0.098, 0.007, 0.012)), "#d09a52", 0.004, 0.32, 1.0)
    k.add(tilt(ball((0, -0.150, 1.915), 0.034)), "#d09a52", 0.008, 0.3, 1.0); k.add(tilt(tube([(0.045 * math.cos(a), -0.150, 1.975 + 0.045 * math.sin(a)) for a in np.linspace(0, TAU, 17)], 0.010)), "#d09a52", 0.004, 0.3, 1.0)
    slit = lambda x, y, z: np.maximum(np.maximum(np.abs(z - 1.515 - 0.16 * np.abs(x)) - 0.022, np.abs(x) - 0.092), y + 0.17)
    k.cut(tilt((slit, V(-0.12, -0.4, 1.47), V(0.12, -0.16, 1.58))), 0.004, "#1a1620")
    for i in range(18):
        a = TAU * i / 18; k.add(tilt(ball((0.166 * math.sin(a), -0.165 + 0.166 * math.cos(a), 1.447), 0.008)), "#e0b060", 0.002, 0.3, 1.0)
    k.rough_up(lambda x, y, z: noise(x, y, z, 0.05, 2, 2) * 0.006)
    k.paint((lambda x, y, z: 0.10 - noise(x, y, z * 0.4, 0.06, 3, 5) - np.clip((1.62 - z) * 0.5, -0.1, 0.12), V(-1, -1, 1.3), V(1, 1, 2.1)), "#5f9484", 0.12, 0.85, 0.1, much=0.85)
    c.into("Bronze", k, 5200, 0.0036, None, Rig.all_to(None, "head"))
    f = Clay("Dark"); f.add(tilt(ball((0, -0.165, 1.52), (0.112, 0.112, 0.08))), "#0c0a12", 0, 0.95); c.into("Bark", f, 500, 0.006, lambda p, a, b, colour, paint: colour.__imul__(0.0), Rig.all_to(None, "head"))
    c.glow("head", tilt(both(turned(ball((0.045, -0.272, 1.523), (0.021, 0.012, 0.0125)), (0, -14, 0), (0.045, -0.272, 1.523)))), "#8fd8ff", 300, 9.0)
    # the staff lies across the right palm
    g = lambda along, side=0.0, up=0.0: V(-1, 1, 1) * (at(0.125, 0, 0.030) + t * along + d * side + n * up)
    s = Clay("Staff")
    s.add(tube([g(-0.95), g(-0.4, 0.012), g(0.1), g(0.6, -0.012), g(1.02, 0.0)], [0.016, 0.019, 0.019, 0.020, 0.022]), "#6a4c38", 0, 0.8)
    hook = [g(1.00), g(1.12, -0.02), g(1.22, 0.02), g(1.25, 0.10), g(1.20, 0.17), g(1.12, 0.185)]
    s.add(tube(hook, [0.024, 0.022, 0.019, 0.016, 0.013, 0.010]), "#b07f45", 0.004, 0.35, 0.95)
    s.rough_up(lambda x, y, z: noise(x, y * 0.3, z, 0.02, 2, 3) * 0.004)
    for a in (-0.90, -0.14, 0.14, 0.92): s.add(tube([g(a - 0.018), g(a + 0.018)], 0.026), "#d09a52", 0.003, 0.35, 0.95)
    a0 = g(1.12, 0.185); down = V(-1, 1, 1) * d                   # hangs off the hook: a bell to put out lights
    bell = [(0.00, 0.016), (0.035, 0.026), (0.06, 0.050), (0.12, 0.068), (0.20, 0.094), (0.215, 0.106)]
    ax = down / np.linalg.norm(down)

    def cone(x, y, z):
        q0 = (x - a0[0]) * ax[0] + (y - a0[1]) * ax[1] + (z - a0[2]) * ax[2]
        rad = np.sqrt(np.maximum((x - a0[0]) ** 2 + (y - a0[1]) ** 2 + (z - a0[2]) ** 2 - q0 * q0, 0))
        prof_ = np.interp(q0, [b[0] for b in bell], [b[1] for b in bell])
        return np.maximum(np.abs(rad - prof_ + 0.005) - 0.006, np.maximum(-q0, q0 - 0.215))
    s.add((cone, np.minimum(a0, a0 + ax * 0.22) - 0.12, np.maximum(a0, a0 + ax * 0.22) + 0.12), "#b07f45", 0.003, 0.35, 0.95)
    c.into("Bronze", s, 3400, 0.0036, None, Rig.all_to(None, "hand.R"))
    # lights it has taken: three dead lanterns on a chain
    l = Clay("Lanterns")
    chain = [V(0.255 * math.sin(a), -0.225 * math.cos(a) + 0.02, 0.985 - 0.03 * math.cos(a * 2)) for a in np.linspace(-2.4, 2.4, 60)]
    for i in range(0, 58, 2):
        p0, p1 = chain[i], chain[i + 2]; out = V(p0[0], p0[1], 0) / np.linalg.norm(p0[:2])
        l.add(tube([p0, p1], 0.0125, 0.6, out if i % 4 else V(0, 0, 1)), "#4c4650", 0.002, 0.4, 0.8)
    for a in (-1.05, 0.25, 1.35):
        p0 = V(0.275 * math.sin(a), -0.245 * math.cos(a) + 0.02, 0.965)
        l.add(tube([p0, p0 - V(0, 0, 0.05)], 0.006), "#4c4650", 0.001, 0.4, 0.8)
        z = p0[2] - 0.05
        l.add(loft([(z - 0.022, p0[0], p0[1], 0.044, 0.044), (z, p0[0], p0[1], 0.012, 0.012)]), "#5b5260", 0.002, 0.45, 0.8)
        l.add(loft([(z - 0.125, p0[0], p0[1], 0.040, 0.040), (z - 0.108, p0[0], p0[1], 0.040, 0.040)]), "#5b5260", 0.002, 0.45, 0.8)
        for i in range(4):
            q0 = math.pi / 2 * i + 0.4; e_ = V(math.cos(q0), math.sin(q0), 0) * 0.034
            l.add(tube([V(p0[0], p0[1], z - 0.115) + e_, V(p0[0], p0[1], z - 0.015) + e_], 0.0055), "#5b5260", 0.001, 0.45, 0.8)
        c.glow("no_chain", ball((p0[0], p0[1], z - 0.066), (0.014, 0.014, 0.024)), "#5fb0ff", 90, 5.0)
    c.into("Bronze", l, 3600, 0.0036, None, Rig.all_to(None, "no_chain"))

    def moves(rig):
        def staff(p, up=(0.55, -0.35, -0.75), fore=(0.25, -0.95, 0.05), hand_=((0.2, -0.75, -0.55), (-0.9, -0.3, 0.1))):
            arm(p, ".R", -1, up, fore, hand_)
            p.add("finger.R", 0, -72); p.add("tip.R", 0, -70); p.add("thumb.R", 25, -30, -20)

        def free(p, up=(0.65, -0.1, -0.8), fore=(0.35, -0.65, -0.65), claw=22):
            arm(p, ".L", 1, up, fore); p.add("finger.L", 0, claw); p.add("tip.L", 0, claw)

        def plant(p, wide=0.0, a=0.05):
            for e, s, _ in SIDES:
                f = B["foot" + e][0]; p.leg(e, (f[0] + s * wide, f[1] - s * a, f[2]), 0, 0.3, 0, 12)
        # its staff stands upright in rest: the hand is turned so that the thumb looks up
        upright = ((0.55, -0.83, -0.05), (-0.83, -0.55, 0.0))

        def stand(p, t):
            k = sin(TAU * t); p.move("hips", 0.01 * k, 0, -0.03 + 0.010 * sin(TAU * t)); p.add("spine", 3 + 2 * k); p.add("chest", 2 * k); p.add("head", 4 - 3 * k, 3 * sin(TAU * t + 1), 8 * sin(TAU * t))
            plant(p); staff(p, (0.75, -0.35, -0.65), (0.35, -0.95, 0.10), upright); free(p, (0.65, -0.1 + 0.05 * k, -0.8)); p.add("no_chain", 0, 0, 3 * sin(TAU * t))
        rig.movement("stand", 3.6, stand)

        def walk(p, t):
            cycle(p, t, 0.95, 1.5, 0.62, 0.09, 6, 0.024, 0, 0, 0.045, False, 8)
            staff(p, (0.75, -0.35 + 0.15 * sin(TAU * t), -0.65), (0.35, -0.95, 0.10 + 0.1 * sin(TAU * t)), upright); free(p, (0.65, 0.25 * sin(TAU * t), -0.8), (0.3, -0.6 + 0.3 * sin(TAU * t), -0.7)); p.add("head", 0, 5 * sin(TAU * t)); p.add("no_chain", 6 * sin(TAU * 2 * t), 0, 6 * sin(TAU * t))
        rig.movement("walk", 1.5, walk)

        def run(p, t):
            cycle(p, t, 2.0, 0.95, 0.48, 0.13, 16, 0.034, 0, 0, 0.055, False, 11)
            staff(p, (0.85, 0.0 + 0.2 * sin(TAU * t), -0.5), (0.45, -0.85, 0.25), upright); free(p, (0.7, -0.45 + 0.3 * sin(TAU * t), -0.5), (0.2, -0.95, 0.1), 40); p.add("head", -6, 6 * sin(TAU * t)); p.add("no_chain", 14 * sin(TAU * 2 * t), 0, 9 * sin(TAU * t))
        rig.movement("run", 0.95, run)

        def swing(name, seconds, twist, tip, pts, off):
            def how(p, t):
                a, f = keys(t, *twist), keys(t, *tip)
                p.move("hips", 0, -0.05 * sin(math.pi * t), -0.05); p.add("hips", f * 0.2, 0, a * 0.3); p.add("spine", f * 0.4, 0, a * 0.35); p.add("chest", f * 0.4, 0, a * 0.35); p.add("neck", -f * 0.3, 0, -a * 0.3); p.add("head", -f * 0.3, 0, -a * 0.3)
                plant(p, 0.04, 0.12)
                staff(p, *(keys(t, *[(q[0], q[i]) for q in pts]) for i in (1, 2)), tuple(keys(t, *[(q[0], q[i]) for q in pts]) for i in (3, 4)))
                free(p, *(keys(t, *[(q[0], q[i]) for q in off]) for i in (1, 2)), 34); p.add("no_chain", 0, 0, a * 0.4)
            rig.movement(name, seconds, how, False)
        swing("attack", 1.3, ((0, 0), (0.42, -52), (0.62, 48), (0.75, 54), (1, 0)), ((0, 4), (0.42, 0), (0.62, 16), (1, 4)),
              [(0, (0.75, -0.35, -0.65), (0.35, -0.95, 0.10), *upright), (0.42, (1.0, 0.25, 0.0), (0.95, 0.1, 0.3), (0.95, -0.2, 0.0), (0.0, 0.1, -1.0)),
               (0.62, (0.3, -1.0, -0.15), (0.0, -1.0, -0.1), (-0.3, -0.95, 0.0), (0.0, 0.1, -1.0)), (0.78, (-0.2, -1.0, -0.2), (-0.5, -0.85, -0.1), (-0.8, -0.6, 0.0), (0.0, 0.1, -1.0)), (1, (0.75, -0.35, -0.65), (0.35, -0.95, 0.10), *upright)],
              [(0, (0.65, -0.1, -0.8), (0.35, -0.65, -0.65)), (0.42, (0.5, -0.8, -0.3), (0.0, -1.0, 0.3)), (0.62, (0.9, 0.5, -0.3), (0.8, 0.0, -0.5)), (1, (0.65, -0.1, -0.8), (0.35, -0.65, -0.65))])
        swing("slam", 1.6, ((0, 0), (0.45, -14), (0.62, 8), (1, 0)), ((0, 4), (0.45, -30), (0.60, 62), (0.76, 60), (1, 4)),
              [(0, (0.75, -0.35, -0.65), (0.35, -0.95, 0.10), *upright), (0.45, (0.7, -0.2, 1.0), (0.1, 0.0, 1.0), (0.2, -0.3, 0.95), (-0.9, 0.2, 0.2)), (0.60, (0.4, -1.0, 0.0), (-0.1, -1.0, -0.2), (0.0, -0.95, -0.35), (-1.0, 0.0, 0.0)), (0.76, (0.4, -1.0, -0.1), (-0.1, -1.0, -0.3), (0.0, -0.95, -0.4), (-1.0, 0.0, 0.0)), (1, (0.75, -0.35, -0.65), (0.35, -0.95, 0.10), *upright)],
              [(0, (0.65, -0.1, -0.8), (0.35, -0.65, -0.65)), (0.45, (0.7, -0.2, 0.95), (0.0, -0.1, 1.0)), (0.60, (0.4, -1.0, 0.0), (-0.1, -1.0, -0.2)), (0.76, (0.4, -1.0, -0.1), (-0.1, -1.0, -0.3)), (1, (0.65, -0.1, -0.8), (0.35, -0.65, -0.65))])

        def call(p, t):
            a = keys(t, (0, 0), (0.25, 1), (0.8, 1), (1, 0)); q = sin(TAU * t * 6) * a
            p.move("hips", 0, 0, -0.03 + 0.05 * a); p.add("spine", -10 * a); p.add("chest", -12 * a); p.add("head", -16 * a, 3 * q, 0); plant(p, 0.03)
            staff(p, (0.75 - 0.1 * a, -0.35 - 0.2 * a, -0.65 + 1.4 * a), (0.35, -0.95 + 0.6 * a, 0.10 + 0.9 * a), upright); free(p, (0.65 + 0.3 * a, -0.1, -0.8 + 1.1 * a), (0.35 + 0.3 * a, -0.65, -0.65 + 1.5 * a), -4 * a + 22 * (1 - a)); p.add("no_chain", 0, 0, 5 * q)
        rig.movement("call", 2.0, call, False)

        def hit(p, t):
            a = keys(t, (0, 0), (0.25, 1), (1, 0)); p.move("hips", 0, 0.05 * a, -0.05); p.add("spine", -10 * a, 0, 8 * a); p.add("head", -14 * a, 10 * a, 0); plant(p); staff(p, (0.85, -0.2, -0.5), (0.5, -0.8, 0.2), upright); free(p, (0.7, -0.4 * a, -0.6 + 0.5 * a), (0.1, -0.8, 0.6 * a - 0.5))
        rig.movement("hit", 0.5, hit, False)

        def die(p, t):
            a, b = ease(t * 2.2), ease((t - 0.42) / 0.42)
            p.move("hips", 0, 0.05 * a - 0.22 * b, -0.32 * a - 0.30 * b); p.add("hips", 4 * a + 50 * b); p.add("spine", 14 * a + 10 * b); p.add("chest", 14 * a); p.add("head", 24 * a - 10 * b, 16 * b)
            for e, s, _ in SIDES:
                f = B["foot" + e][0]; p.leg(e, (f[0] + s * 0.05, f[1] + 0.25 * a + 0.20 * b, f[2] + 0.02), 60 * a + 15 * b, 0.5, 30 * a)
            staff(p, (0.9, -0.5 * a, -0.6 + 0.4 * b), (0.8, -0.8, -0.3), ((0.8, -0.6, -0.2), (-0.3, -0.2, -1.0))); free(p, (0.7, -0.7 * a, -0.7 + 0.5 * b), (0.4, -0.9, -0.5 + 0.2 * b)); p.add("no_chain", 20 * a)
        rig.movement("die", 2.4, die, False)
    c.finish(folder, show, moves)


def mantle(p, col, w):
    """Rags on the shoulders: they follow the chest and a little the arms."""
    for e in (".L", ".R"):
        k = w[:, col["arm" + e]] * 0.6 + w[:, col["fore" + e]]
        w[:, col["arm" + e]] *= 0.4; w[:, col["fore" + e]] = 0
        w[:, col["shoulder" + e]] += k * 0.6; w[:, col["chest"]] += k * 0.4
    return w


if __name__ == "__main__":
    begin()
    a = sys.argv[sys.argv.index("--") + 1:]
    globals()[a[1]](a[0], a[2] if len(a) > 2 else None)
