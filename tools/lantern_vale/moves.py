"""The movements of people, made by numbers. t runs from 0 to 1."""
from rig import *
TAU = 2 * math.pi
sin, cos = math.sin, math.cos
SIDES = ((".L", 1, 0.0), (".R", -1, 0.5))


def arm(p, e, s, up, fore, palm=None, inside="chest"):
    """Directions for the left arm (x to the outside, y back, z up), mirrored for the right one."""
    m = lambda v: (v[0] * s, v[1], v[2])
    rest = p.rig.bones
    d0 = Vector(rest["fore" + e][0] - rest["arm" + e][0]).normalized()
    back = Vector((0, 1, 0))                                # the outside of the elbow
    up, fore = Vector(m(up)).normalized(), Vector(m(fore)).normalized()
    hinge = up.cross(fore)
    elbow = (up - fore)
    if elbow.length < 0.05:
        elbow = Vector((0, 1, 0))
    p.aim("arm" + e, up, elbow, back, inside)
    p.aim("fore" + e, fore, elbow, back, inside)
    if palm:
        p.aim("hand" + e, m(palm[0]), m(palm[1]), (-s * 0.707, 0, -0.707), inside)


def fist(p, e, s, much=1.0):
    a = 78 * much
    for b, k in (("finger", 1.0), ("tip", 1.05)):
        p.add(b + e, 0, a * k * s, 0)
    p.add("thumb" + e, 20 * much, 30 * much * s, 30 * much * s)


def relaxed(p, e, s, k=0.25):
    p.add("finger" + e, 0, 70 * k * s, 0); p.add("tip" + e, 0, 60 * k * s, 0)


def blink(p, t, at):
    k = max(0, 1 - abs(t - at) / 0.03)
    for e in (".L", ".R"):
        p.add("lid" + e, 50 * k, 0, 0)


def feet(p, wide=0.0, back=0.0, turn_out=6):
    for e, s, _ in SIDES:
        a = p.rig.bones["foot" + e][0]
        p.leg(e, (a[0] + s * wide, a[1] + back * s, a[2]), 0, 0.18, 0, turn_out)


def breathe(p, t, much=1.0, n=1):
    k = sin(TAU * t * n) * much
    p.add("spine", 0.8 * k); p.add("chest", 1.2 * k); p.add("neck", -1.2 * k); p.add("head", -0.6 * k)
    for e, s, _ in SIDES:
        p.add("shoulder" + e, 0, -1.6 * k * s, 0)


def cape(p, lift, t=0.0, wave=0.0, n=1):
    for i, k in ((1, 1.0), (2, 0.8), (3, 0.6)):
        p.add("cape%d" % i, lift * k + wave * sin(TAU * t * n - i * 1.1), 0, wave * 0.5 * cos(TAU * t - i * 0.8))


def cycle(p, t, speed, seconds, stance, high, lean, bob, swing, elbow, crouch=0.02, sword=True, hips=5, legs_out=0.0):
    """Walking and running: the foot goes back as fast as the ground, so nothing slides."""
    reach = speed * seconds * stance / 2
    lift = -crouch + bob * cos(TAU * 2 * t + 0.6)
    p.move("hips", 0.012 * sin(TAU * t) * (1 if speed < 3 else 0.5), 0, lift)
    p.add("hips", lean * 0.45, 2.0 * sin(TAU * t), hips * cos(TAU * t))
    p.add("spine", lean * 0.35, -1.5 * sin(TAU * t), -hips * 1.1 * cos(TAU * t)); p.add("chest", lean * 0.30, -1.0 * sin(TAU * t), -hips * 1.2 * cos(TAU * t))
    p.add("neck", -lean * 0.4, 0, hips * 0.6 * cos(TAU * t)); p.add("head", -lean * 0.5 + 1.5 * cos(TAU * 2 * t), 0, hips * 0.6 * cos(TAU * t))
    for e, s, off in SIDES:
        q = (t + off) % 1.0
        a = p.rig.bones["foot" + e][0]
        x = a[0] - s * (0.022 if speed < 3 else 0.040) + s * legs_out
        if q < stance:
            k = q / stance
            y, z = -reach + 2 * reach * k, 0.0
            pitch = keys(k, (0, -16 if speed < 3 else -6), (0.14, 0), (0.58, 0), (1.0, 38 if speed < 3 else 46))
            z = max(0, math.radians(max(pitch, 0))) * 0.105
            toe = max(0, pitch) * 0.85
            if pitch < 0: z += 0.0
        else:
            k = (q - stance) / (1 - stance)
            y = reach - 2 * reach * ease(k) * 1.0 - (0.05 * speed / 5) * sin(math.pi * k) * (k - 0.5)
            z = high * sin(math.pi * min(1, k * 1.04)) ** 1.1 + 0.07 * (1 - k) ** 2
            pitch = keys(k, (0, 42 if speed < 3 else 52), (0.35, 40 if speed < 3 else 66), (0.75, 0), (1, -16 if speed < 3 else -6))
            toe = max(0, pitch) * 0.5 * (1 - k)
        p.leg(e, (x, a[1] + y - (0.02 if speed < 3 else 0.05), a[2] + z), pitch, 0.10, toe, 3)
        w = sin(TAU * (t + off) + 0.9) if speed < 3 else sin(TAU * (t + off) + 1.1)          # against the leg of its side
        w = -cos(TAU * (t + off) - 0.35) * -1
        f = swing * w                                    # above 0: to the back
        up = Vector((0.20, sin(math.radians(f)), -cos(math.radians(f))))
        bend = math.radians(elbow + max(0, -f) * 0.30)
        fore = Vector((0.06, sin(math.radians(f) - bend), -cos(math.radians(f) - bend)))
        arm(p, e, s, up, fore)
        if e == ".R" and sword: fist(p, e, s)
        else: relaxed(p, e, s, 0.35 if speed < 3 else 0.8)


def stand_arms(p, t, s_k=1.0, sword=True, wave=1.0):
    for e, s, off in SIDES:
        k = sin(TAU * t + off) * 0.012 * wave
        arm(p, e, s, (0.26 + k, 0.06, -1), (0.12 + k, -0.22, -1))
        if e == ".R" and sword: fist(p, e, s)
        else: relaxed(p, e, s)


def base_set(rig, k, sword, stand_long=4.0):
    def stand(p, t):
        p.move("hips", 0.008 * sin(TAU * t), 0.0, -0.004 - 0.0015 * sin(TAU * t * 2))
        p.add("hips", 0, 1.0 * sin(TAU * t), 4)
        breathe(p, t, 1.0, 2); feet(p, 0.012, 0.030)
        p.add("chest", 2, 0, -2); p.add("head", 0, 0, -3 + 5 * sin(TAU * t))
        stand_arms(p, t, sword=sword); cape(p, 3, t, 1.0); blink(p, t, 0.3); blink(p, t, 0.82)
    rig.movement("stand", stand_long, stand)

    def talk(p, t):
        p.move("hips", 0.008 * sin(TAU * t), 0, -0.004)
        p.add("hips", 0, 0, 3 * sin(TAU * t)); breathe(p, t, 1.0, 2); feet(p, 0.012, 0.030)
        a, b = 0.5 + 0.5 * sin(TAU * t * 2 - 1.2), 0.5 + 0.5 * sin(TAU * t + 2.0)
        arm(p, ".L", 1, (0.34, -0.12 - 0.12 * a, -1), (0.30 - 0.2 * b, -1.0, -0.35 + 0.65 * a), ((0.1, -1, 0.25), (0.25, 0.2, 1)))
        relaxed(p, ".L", 1, 0.12)
        if sword: arm(p, ".R", -1, (0.26, 0.06, -1), (0.12, -0.22, -1)); fist(p, ".R", -1)
        else:
            arm(p, ".R", -1, (0.32, -0.05 - 0.14 * b, -1), (0.05 + 0.2 * a, -1.0, -0.55 + 0.5 * b), ((0.0, -1, 0.1), (0.35, 0.2, 1))); relaxed(p, ".R", -1, 0.15)
        p.add("head", 3 * sin(TAU * t * 3), 3 * sin(TAU * t), 5 * sin(TAU * t * 2 + 1)); p.add("neck", 2 * sin(TAU * t * 2), 0, 0)
        jaw = max(0, sin(TAU * t * 11)) * (0.55 + 0.45 * sin(TAU * t * 3 + 0.5)) * (0 if 0.44 < t < 0.52 or t > 0.93 else 1)
        p.add("jaw", 11 * max(0, jaw)); cape(p, 2, t, 1.0); blink(p, t, 0.46); blink(p, t, 0.95)
    rig.movement("talk", 3.2, talk)

    def walk(p, t):
        cycle(p, t, 1.55 * k.get("stride", 1), 0.96, 0.60, 0.10, 4, 0.016, 24, 14, 0.030, sword)
        cape(p, 7, t, 2.5, 2); blink(p, t, 0.5)
    rig.movement("walk", 0.96, walk)


def hero(rig, k):
    base_set(rig, k, True)

    def run(p, t):
        cycle(p, t, 5.0, 0.60, 0.33, 0.27, 15, 0.034, 40, 64, 0.055, True, 9)
        cape(p, 24, t, 5, 2)
    rig.movement("run", 0.60, run)

    def dash(p, t):
        cycle(p, t, 7.4, 0.50, 0.27, 0.32, 24, 0.038, 52, 74, 0.070, True, 11)
        cape(p, 33, t, 6, 2)
    rig.movement("dash", 0.50, dash)

    def jump(p, t):
        a = ease(t * 2.2)
        p.move("hips", 0, 0, keys(t, (0, -0.10), (0.25, 0.0), (1, 0.02)))
        p.add("hips", 8); p.add("spine", keys(t, (0, 14), (0.4, -4), (1, 2))); p.add("chest", -2); p.add("head", -8)
        for e, s, _ in SIDES:
            f = rig.bones["foot" + e][0]
            tuck = a * (0.24 if e == ".L" else 0.10)
            p.leg(e, (f[0], f[1] + a * (-0.16 if e == ".L" else 0.20), f[2] + tuck), keys(t, (0, 0), (0.2, 45), (1, 34)), 0.15, 10)
            arm(p, e, s, (0.55 * a + 0.2, 0.25 - 0.55 * a, -1 + 0.72 * a), (0.45, -0.8, 0.25 * a - 0.3))
            fist(p, e, s, 1 if e == ".R" else 0.6)
        cape(p, keys(t, (0, 0), (0.4, -4), (1, 10)))
    rig.movement("jump", 0.45, jump, False)

    def fall(p, t):
        p.add("hips", 6 + 1.5 * sin(TAU * t)); p.add("spine", 4); p.add("head", 6)
        for e, s, off in SIDES:
            f = rig.bones["foot" + e][0]
            k2 = 0.03 * sin(TAU * (t + off))
            p.leg(e, (f[0] + s * 0.02, f[1] + (-0.10 if e == ".L" else 0.16) + k2, f[2] + (0.16 if e == ".L" else 0.08)), 26, 0.2, 5)
            arm(p, e, s, (1.0, 0.05 + k2 * 2, 0.05 + k2 * 3), (0.75, -0.55, 0.45)); fist(p, e, s, 1 if e == ".R" else 0.4)
        cape(p, 42, t, 9, 2)
    rig.movement("fall", 0.6, fall)

    def ready(p, lean=8, drop=0.07, twist=0.0):              # legs wide, to strike from
        p.move("hips", 0, -0.02, -drop)
        p.add("hips", lean * 0.4, 0, twist * 0.35)
        for e, s, _ in SIDES:
            f = rig.bones["foot" + e][0]
            p.leg(e, (f[0] + s * 0.05, f[1] + (-0.17 if e == ".L" else 0.17), f[2] + (0 if e == ".L" else 0.03)), 0 if e == ".L" else 18, 0.35, 0 if e == ".L" else 16, 12)

    def blow(points, seconds, twist, tip):
        """points: (time, upper arm, lower arm, hand, which way the back of the hand looks) for the right arm, seen as a left one."""
        def how(p, t):
            w = keys(t, *twist); f = keys(t, *tip)
            ready(p, f, 0.07, w)
            p.add("spine", f * 0.5, 0, w * 0.45); p.add("chest", f * 0.5, 0, w * 0.55); p.add("neck", -f * 0.4, 0, -w * 0.45); p.add("head", -f * 0.3, 0, -w * 0.45)
            u, r, h, n = (keys(t, *[(q[0], q[i]) for q in points]) for i in (1, 2, 3, 4))
            arm(p, ".R", -1, u, r, (h, n)); fist(p, ".R", -1)
            arm(p, ".L", 1, (0.5, 0.35 - w * 0.006, -0.8), (0.35, -0.8, 0.05)); relaxed(p, ".L", 1, 0.9)
            cape(p, 8 + 10 * sin(math.pi * t), t, 3)
        rig.movement
        return how
    # the sword lies across the palm: it points where the thumb side of the hand looks
    rig.movement("slash", 0.55, blow([(0.00, (0.55, -0.1, -0.7), (0.5, -0.7, 0.4), (0.4, -0.6, 0.5), (-0.6, -0.5, 0.0)),
                                      (0.26, (1.0, 0.35, 0.05), (0.75, 0.10, 0.75), (0.6, 0.2, 0.75), (-0.3, -0.9, 0.0)),
                                      (0.46, (0.35, -1.0, -0.05), (0.0, -1.0, -0.05), (-0.1, -1.0, -0.05), (-0.2, 0.0, -1.0)),
                                      (0.62, (-0.35, -0.95, -0.35), (-0.75, -0.55, -0.30), (-0.85, -0.45, -0.2), (0.3, 0.1, -1.0)),
                                      (1.00, (0.30, -0.35, -0.9), (-0.10, -0.85, -0.2), (-0.1, -0.95, 0.0), (-0.6, 0.1, -0.7))],
                                     0.55, ((0, 0), (0.26, -38), (0.48, 26), (0.64, 40), (1, 6)), ((0, 4), (0.26, -4), (0.5, 14), (1, 5))), False)
    rig.movement("slash_back", 0.55, blow([(0.00, (0.10, -0.6, -0.7), (-0.5, -0.75, -0.1), (-0.6, -0.7, 0.0), (0.2, 0.2, -1.0)),
                                           (0.24, (-0.30, -0.85, -0.10), (-0.90, -0.10, 0.45), (-0.9, 0.1, 0.4), (0.0, -0.2, -1.0)),
                                           (0.46, (0.40, -1.0, 0.05), (0.15, -1.0, 0.10), (0.1, -1.0, 0.1), (0.2, 0.1, 1.0)),
                                           (0.62, (1.0, -0.35, 0.15), (1.0, -0.25, 0.30), (1.0, 0.0, 0.3), (0.0, 0.2, 1.0)),
                                           (1.00, (0.50, -0.1, -0.8), (0.35, -0.8, 0.1), (0.3, -0.9, 0.1), (-0.6, 0.1, 0.0))],
                                          0.55, ((0, 0), (0.24, 40), (0.48, -18), (0.64, -36), (1, -4)), ((0, 6), (0.24, 10), (0.5, 8), (1, 4))), False)
    rig.movement("smash", 0.8, blow([(0.00, (0.4, -0.4, -0.7), (0.2, -0.8, 0.5), (0.2, -0.7, 0.7), (-0.8, 0.2, 0.0)),
                                     (0.36, (0.45, -0.35, 1.0), (0.10, 0.55, 0.85), (0.0, 0.7, 0.6), (-1.0, 0.0, 0.0)),
                                     (0.54, (0.20, -1.0, 0.05), (-0.05, -1.0, -0.35), (-0.1, -0.9, -0.5), (-1.0, 0.0, 0.0)),
                                     (0.74, (0.15, -0.75, -0.6), (-0.10, -0.75, -0.65), (-0.1, -0.7, -0.7), (-1.0, 0.0, 0.0)),
                                     (1.00, (0.30, -0.25, -0.9), (0.0, -0.85, -0.2), (0.0, -0.95, 0.0), (-0.8, 0.1, -0.4))],
                                    0.8, ((0, 0), (0.36, -18), (0.56, 12), (1, 0)), ((0, 4), (0.36, -16), (0.56, 34), (0.74, 36), (1, 6))), False)

    def hit(p, t):
        a = keys(t, (0, 0), (0.22, 1), (1, 0))
        p.move("hips", 0, 0.05 * a, -0.03 * a); feet(p, 0.03, 0.03)
        p.add("spine", -14 * a, 0, 12 * a); p.add("chest", -10 * a, 0, 10 * a); p.add("head", 18 * a, 0, -14 * a)
        for e, s, _ in SIDES:
            arm(p, e, s, (0.26 + 0.6 * a, 0.06 + 0.2 * a, -1 + 0.4 * a), (0.12 + 0.3 * a, -0.22 - 0.6 * a, -1 + 0.9 * a)); fist(p, e, s, 1 if e == ".R" else 0.5)
            p.add("lid" + e, 45 * a)
        p.add("jaw", 10 * a); cape(p, 10 * a)
    rig.movement("hit", 0.42, hit, False)

    def die(p, t):
        a, b = ease(t * 2.2), ease((t - 0.38) / 0.4)
        p.move("hips", 0, -0.10 * b + 0.05 * a, -0.42 * a - 0.33 * b)
        p.add("hips", 8 * a + 68 * b); p.add("spine", 16 * a - 10 * b); p.add("chest", 14 * a - 12 * b); p.add("head", 26 * a - 10 * b, 0, 28 * b)
        for e, s, _ in SIDES:
            f = rig.bones["foot" + e][0]
            p.leg(e, (f[0] + s * 0.05, f[1] + 0.26 * a + 0.26 * b, f[2] + 0.02 * a), 62 * a + 24 * b, 0.35, 40 * a * (1 - b))
            arm(p, e, s, (0.4 + 0.5 * b, -0.35 * a - 0.45 * b, -1 + 0.7 * b), (0.1 + 0.3 * b, -0.6 - 0.6 * b, -0.8 + 0.7 * b), None, None); fist(p, e, s, 1 - 0.7 * b)
            p.add("lid" + e, 50 * b)
        cape(p, -6 * a - 10 * b)
    rig.movement("die", 1.5, die, False)

    def light_up(p, t):
        a = keys(t, (0, 0), (0.3, 1), (0.75, 1), (1, 0))
        breathe(p, t); feet(p, 0.012, 0.03)
        p.add("spine", -4 * a); p.add("head", -16 * a)
        arm(p, ".L", 1, (0.26, 0.06 - 1.0 * a, -1 + 1.75 * a), (0.12, -0.22 - 0.5 * a, -1 + 1.8 * a)); relaxed(p, ".L", 1, 0.3)
        arm(p, ".R", -1, (0.26, 0.06, -1), (0.12, -0.22, -1)); fist(p, ".R", -1)
        cape(p, 4)
    rig.movement("light", 1.1, light_up, False)


def villager(rig, k):
    base_set(rig, k, False, 5.0)
