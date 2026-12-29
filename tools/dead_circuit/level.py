"""Builds the level from the map below.   python3 level.py template_folder
One letter is 3 by 3 metres. After that the scene is an ordinary scene: change it in the editor as you like
(running this again would overwrite your changes)."""
import os, sys, math, random
MAP = """
SSSSS.....TTTTT.
SSSSS.###.TTTTT.
SSSSS.###.TTTTT.
#.####.##.##.##.
................
.####.###.#####.
.KKK#.###.#CCC#.
.KKK#.LLL.#CCC#.
.KKK#.LLL.#CCC#.
.####.LLL.#####.
................
.###.######.###.
.###PPPPPPPP###.
....PPPPPPPP....
###.PPPPPPPP.###
""".strip().split("\n")
# doors: column, row, side
DOORS = [(4, 1, "e"), (1, 2, "s"), (10, 1, "w"), (12, 2, "s"), (14, 2, "e"), (1, 7, "w"), (3, 6, "e"), (11, 8, "w"), (13, 6, "e"),
         (7, 9, "s"), (4, 13, "w"), (11, 13, "e"), (4, 12, "n"), (11, 12, "n")]
# the wall next to these squares gives way as well, so that the two rooms get their second door
CARVE = {(4, 6): ".", (10, 8): ".", (14, 6): "."}
FUSES = [(0, 0, "w"), (4, 2, "s"), (10, 0, "n"), (14, 2, "s"), (3, 8, "s"), (13, 7, "e"), (7, 14, "s"), (0, 13, "w"), (15, 0, "n"), (15, 13, "s")]
LIFT, BREAKER = (7, 7, "n"), (6, 8, "w")
SIDES = {"n": (0, -1, 0), "s": (0, 1, 180), "w": (-1, 0, 90), "e": (1, 0, -90)}         # step, direction a wall there looks in
random.seed(5)
grid = {(x, z): c for z, row in enumerate(MAP) for x, c in enumerate(row)}
grid.update(CARVE)
at = lambda x, z: grid.get((x, z), "#")
floor = [k for k, c in grid.items() if c != "#"]
root = sys.argv[1]
out, count = [], 0


def head(model, cache={}):
    if model not in cache:
        with open(os.path.join(root, "models", model + ".mesh"), "rb") as f:
            h = f.read(1024).split(b"\0")[0].decode().split("|")
        cache[model] = [float(v) for v in h[4].split(",")], [float(v) for v in h[7].split(",")]
    return cache[model]


def pack(v):
    v = str(v)
    for i, c in enumerate("%|;=\t\n"):
        v = v.replace(c, "%" + str(i + 1))
    return v


def part(kind, **vals):
    return ";".join([kind, "1"] + ["%s=%s" % (k, pack(v)) for k, v in vals.items()])


def thing(name, shape, p, r=(0, 0, 0), s=(1, 1, 1), c=(1, 1, 1), look="plain", glow=0, parent=0, active=1, parts=()):
    global count
    num = lambda v: ("%.4f" % v).rstrip("0").rstrip(".") if v else "0"
    out.append("\t".join(["thing", name, shape] + [num(v) for v in (*p, *r, *s, *c)] + [look, num(glow), "none", "-", str(parent), "-", str(active), "-", "|".join(parts) or "-"]))
    count += 1
    return count


def model(name, m, x, y, z, turn=0, glow=0, parent=0, parts=(), tilt=0, c=(1, 1, 1)):
    """Puts the model's own zero point at x, y, z. turn 0: its front looks along +z."""
    size, mid = head(m)
    a = math.radians(turn)
    return thing(name, m + ".mesh", (x + mid[0] * math.cos(a) + mid[2] * math.sin(a), y + mid[1], z - mid[0] * math.sin(a) + mid[2] * math.cos(a)), (tilt, turn, 0), size, c, glow=glow, parent=parent, parts=parts)


def edge(x, z, side, inset=0.12):
    dx, dz, turn = SIDES[side]
    return x * 3 + dx * (1.5 - inset), z * 3 + dz * (1.5 - inset), turn


def front(turn, d):
    return math.sin(math.radians(turn)) * d, math.cos(math.radians(turn)) * d


# ---- which edges are doors ----
back = {"n": "s", "s": "n", "e": "w", "w": "e"}
doors = set()
for x, z, s in DOORS:
    dx, dz, _ = SIDES[s]
    assert at(x, z) != "#" and at(x + dx, z + dz) != "#", ("door into a wall", x, z, s)
    doors |= {(x, z, s), (x + dx, z + dz, back[s])}
opened = lambda x, z, s: (x, z, s) in doors or at(x + SIDES[s][0], z + SIDES[s][1]) == at(x, z)
# everything can be reached
seen, todo = {(7, 7)}, [(7, 7)]
home = {(7, 7): None}
while todo:
    x, z = todo.pop(0)
    for s, (dx, dz, _) in SIDES.items():
        if opened(x, z, s) and (x + dx, z + dz) not in seen:
            seen.add((x + dx, z + dz))
            home[(x + dx, z + dz)] = (x, z)
            todo.append((x + dx, z + dz))
assert seen == set(floor), sorted(set(floor) - seen)

out.append("world\t40\t50\t0\t0.010\t0.013\t0.017\t0.9\t0.028\t18\t0.55")
# the first ones run first
thing("Director", "empty", (21, 0, 21), parts=[part("director"), part("pause_menu"), part("room_echo", strength=0.22, seconds=2.6)])
thing("Player", "capsule", (21, 0.9, 25.5), (0, 0, 0), (0.6, 1.76, 0.6), parts=[
    part("first_person", speed=2.7, run_speed=5, jump_power=0, eye_height=0.72, crouch_speed=1.35, stamina=5.5, loud_steps="true", bobbing=0.035, mouse_speed=0.11),
    part("physics_body", stay_upright="true", mass=1.5), part("capsule_collider", grip=0), part("steps")])
cam = thing("Camera", "camera", (21, 1.62, 25.5), parts=[part("camera_effects", corners=0.75, grain=0.06, fringe=0.25, colour=0.85, contrast=1.08)])
torch = thing("Torch", "spot", (21.2, 1.35, 25.4), s=(0.15, 11, 0.78), c=(1, 0.93, 0.80), parts=[part("flashlight", minutes=2.9, dust=0.016, right=0.24, down=0.22)])
model("Torch in the hand", "torch", 21.2, 1.35, 25.56, 0, 0.8, torch)
man = thing("Lineman", "empty", (45, 0, 3), parts=[part("lineman")])
model("Lineman body", "lineman", 45, 0, 3, 0, 1.4, man)
thing("Lineman light", "light", (45, 1.75, 2.15), s=(0.0, 0.7, 1), c=(1, 0.72, 0.5), parent=man)

her = thing("Weeper", "empty", (3, 0, 39), parts=[part("weeper")])
size, mid = head("lineman")                  # weeper.arc gives her a figure of her own when there is one
thing("Weeper body", "lineman.mesh", (3 + mid[0] * 0.86, mid[1] * 0.86, 39 + mid[2] * 0.86), s=[v * 0.86 for v in size], c=(0.72, 0.86, 1), parent=her)
thing("Weeper light", "light", (3, 1.6, 38.1), s=(0.0, 0.7, 1), c=(0.75, 0.9, 1), parent=her)

# ---- floors, ceilings, walls ----
grate = {(5, 4), (9, 4), (5, 10), (9, 10), (0, 10), (15, 4), (7, 4), (12, 10)}
for x, z in floor:
    c = at(x, z)
    model("Floor", "floor_wet" if c == "P" else "floor_grate" if (x, z) in grate else "floor_plain", x * 3, 0, z * 3, 0 if c == "P" else random.choice((0, 90, 180, 270)))
    along = 90 if c in ".SKC" and at(x - 1, z) == c and at(x + 1, z) == c else 0
    model("Ceiling", "ceiling_pipes" if (c == "." and (x + z) % 3) or c == "P" and x % 2 else "ceiling_plain", x * 3, 3.2, z * 3, along)
kinds = {"S": ["wall_cables", "wall_plain", "wall_cables", "wall_vent"], "P": ["wall_pipes", "wall_pipes", "wall_plain"], "L": ["wall_plain"], "K": ["wall_plain", "wall_vent"], "C": ["wall_cables", "wall_plain"],
         "T": ["wall_plain", "wall_broken", "wall_vent"], ".": ["wall_plain", "wall_plain", "wall_pipes", "wall_cables", "wall_vent", "wall_broken"]}
special = {k for k in FUSES + [BREAKER]}
free = []
for x, z in floor:
    for s in SIDES:
        dx, dz, _ = SIDES[s]
        if opened(x, z, s):
            if (x, z, s) in doors and s in "ne":
                model("Door frame", "door_frame", x * 3 + dx * 1.5, 0, z * 3 + dz * 1.5, SIDES[s][2])
            continue
        px, pz, turn = edge(x, z, s)
        if (x, z, s) == LIFT:
            model("Lift frame", "lift_frame", px, 0, pz, turn)
            continue
        kind = "wall_plain" if (x, z, s) in special else random.choice(kinds[at(x, z)])
        model("Wall", kind, px, 0, pz, turn)
        if (x, z, s) not in special:
            free.append((x, z, s, kind))
# posts at the corners that stick out
posts = set()
for x in range(17):
    for z in range(16):
        around = [at(x + a, z + b) for a in (-1, 0) for b in (-1, 0)]
        solid = around.count("#")
        rooms = {c for c in around if c != "#"}
        if solid == 1 and len(rooms) == 1:
            near = any(abs(x * 3 - 1.5 - (dx * 3 + SIDES[s][0] * 1.5)) + abs(z * 3 - 1.5 - (dz * 3 + SIDES[s][1] * 1.5)) < 1.6 for dx, dz, s in doors)
            if not near:
                posts.add((x, z))
for x, z in posts:
    model("Pillar", "pillar", x * 3 - 1.5, 0, z * 3 - 1.5, parts=[part("box_collider")])

# ---- what one bumps into: whole blocks instead of single walls ----
def block(name, x0, z0, x1, z1, h=3.2):
    thing(name, "empty", ((x0 + x1) / 2, h / 2, (z0 + z1) / 2), s=(x1 - x0, h, z1 - z0), parts=[part("box_collider", grip=0.1)])


thing("Ground", "empty", (22.5, -0.5, 21), s=(60, 1, 60), parts=[part("box_collider")])
left = {(x, z) for x in range(-1, 17) for z in range(-1, 16) if at(x, z) == "#" and any(at(x + a, z + b) != "#" for a in (-1, 0, 1) for b in (-1, 0, 1))} - {(7, 6)}
while left:
    x, z = min(left, key=lambda k: (k[1], k[0]))
    w = 1
    while (x + w, z) in left:
        w += 1
    h = 1
    while all((x + i, z + h) in left for i in range(w)):
        h += 1
    left -= {(x + i, z + j) for i in range(w) for j in range(h)}
    block("Solid", x * 3 - 1.62, z * 3 - 1.62, (x + w) * 3 - 1.38, (z + h) * 3 - 1.38)
for x, z in floor:                                          # thin walls between two rooms, and the sides of the doors
    for s in "ne":
        dx, dz, _ = SIDES[s]
        if at(x + dx, z + dz) == "#":
            continue
        cx, cz = x * 3 + dx * 1.5, z * 3 + dz * 1.5
        if (x, z, s) in doors:
            for k in (-1, 1):
                a, b = cx + k * (1.18 if s == "n" else 0), cz + k * (1.18 if s == "e" else 0)
                block("Door side", a - (0.33 if s == "n" else 0.2), b - (0.33 if s == "e" else 0.2), a + (0.33 if s == "n" else 0.2), b + (0.33 if s == "e" else 0.2))
        elif not opened(x, z, s):
            block("Thin wall", cx - (1.5 if s == "n" else 0.12), cz - (1.5 if s == "e" else 0.12), cx + (1.5 if s == "n" else 0.12), cz + (1.5 if s == "e" else 0.12))
# the lift stands in the block above the lobby
block("Lift side", 18, 16.4, 20.0, 19.65)
block("Lift side", 22.0, 16.4, 24, 19.65)
block("Lift back", 18, 16.2, 24, 16.8)

# ---- the lift, the breaker, the fuses ----
px, pz, turn = edge(*LIFT)
lift = thing("Lift", "empty", (21, 1.2, pz - 1.55), s=(1.9, 2.4, 0.9), parts=[part("lift"), part("box_collider", trigger="true")])
model("Lift cabin", "lift_cabin", 21, 0, pz - 1.22, 0, 0.0)
thing("Lift lamp", "light", (21, 2.2, pz - 1.1), s=(0.0, 1.1, 1), c=(1, 0.93, 0.78))
for k, n in ((-1, "left"), (1, "right")):
    model("Lift door " + n, "lift_door", 21 + k * 0.38, 0, pz - 0.13, 0)
thing("Lift barrier", "empty", (21, 1.2, pz - 0.13), s=(1.6, 2.4, 0.12), parts=[part("box_collider")])
bx, bz, bt = edge(*BREAKER)
model("Breaker", "breaker", bx, 0, bz, bt)
ox, oz = 0.45 * math.cos(math.radians(bt)) + 0.26 * math.sin(math.radians(bt)), -0.45 * math.sin(math.radians(bt)) + 0.26 * math.cos(math.radians(bt))
size, _ = head("lever")
thing("Lever", "lever.mesh", (bx + ox, 1.25, bz + oz), (0, bt, -50), size, parts=[part("breaker")])
for i in range(5):
    lx, lz = -0.61 + i * 0.18, 0.28
    model("Fuse in the breaker", "fuse", bx + lx * math.cos(math.radians(bt)) + lz * math.sin(math.radians(bt)), 1.30, bz - lx * math.sin(math.radians(bt)) + lz * math.cos(math.radians(bt)), bt, 0.5)
for x, z, s in FUSES:
    assert not opened(x, z, s), ("no wall for the fuse", x, z, s)
    px, pz, turn = edge(x, z, s)
    fx, fz = front(turn, 0.02)
    b = model("Fuse box", "fuse_box", px + fx, 1.45, pz + fz, turn)
    fx, fz = front(turn, 0.12)
    model("Fuse", "fuse", px + fx, 1.45, pz + fz, turn, 0.55, parts=[part("fuse")])

# ---- lamps ----
def lamp(x, z, state, turn=0, cold=False):
    c = (0.80, 0.92, 1.0) if cold else (1.0, 0.86, 0.62)
    l = thing("Lamp", "light", (x, 2.72, z), s=(0.30, 1.9, 1), c=c, parts=[part("lamp", state=state)])
    model("Lamp tubes", "lamp", x, 3.02, z, turn, 0.9, l)


lamps = [(7, 8, "on", 0), (5, 10, "flicker", 0), (9, 10, "on", 0), (2, 10, "dead", 0), (12, 10, "flicker", 0), (15, 10, "on", 90), (0, 10, "on", 90), (0, 7, "dead", 90), (0, 4, "flicker", 90), (2, 4, "on", 0), (5, 4, "dead", 0),
         (7, 4, "on", 0), (9, 4, "flicker", 0), (12, 4, "dead", 0), (15, 4, "on", 90), (15, 7, "flicker", 90), (5, 7, "on", 90), (9, 7, "dead", 90), (5, 1, "flicker", 90), (9, 1, "on", 90), (7, 0, "dead", 0), (15, 1, "on", 90),
         (1, 1, "on", 0), (3, 1, "dead", 0), (11, 1, "flicker", 0), (13, 1, "on", 0), (2, 7, "flicker", 0), (12, 7, "on", 0), (5, 13, "on", 90), (8, 13, "dead", 90), (10, 13, "flicker", 90), (1, 13, "on", 0), (14, 13, "flicker", 0), (0, 12, "dead", 90)]
for x, z, state, turn in lamps:
    assert at(x, z) != "#", (x, z)
    lamp(x * 3, z * 3, state, turn, at(x, z) in "PSC")
used = set()
for x, z, s in [(8, 8, "e"), (5, 9, "w"), (9, 5, "e"), (0, 5, "w"), (15, 8, "e"), (2, 0, "n"), (13, 0, "n"), (6, 14, "s"), (2, 10, "s"), (12, 4, "n"), (7, 10, "s")]:
    if opened(x, z, s):
        continue
    px, pz, turn = edge(x, z, s)
    fx, fz = front(turn, 0.10)
    size, _ = head("alarm_lamp")
    thing("Alarm lamp", "alarm_lamp.mesh", (px + fx, 2.05 if s != "n" else 2.1, pz + fz), (90, turn, 0), size, parts=[part("alarm")])

# ---- things that stand around ----
stand = []


def put(m, x, z, turn, name=None, hull=None, y=0.0, glow=0, parts=()):
    size, _ = head(m)
    ps = list(parts)
    if hull:
        ps.append(part("box_collider", size=",".join(str(v) for v in hull)))
    stand.append((x, z))
    return model(name or m.replace("_", " ").capitalize(), m, x, y, z, turn, glow, parts=ps)


def by_wall(m, x, z, s, off=0.35, side=0.0, turn=0, **more):
    px, pz, t = edge(x, z, s)
    fx, fz = front(t, off)
    a = math.radians(t)
    used.add((x, z, s))
    assert not opened(x, z, s), ("no wall", m, x, z, s)
    return put(m, px + fx + side * math.cos(a), pz + fz - side * math.sin(a), t + turn, **more)


full = (1, 1, 1)
# switch hall
put("transformer", 3, 3.2, 0, hull=(1, 1, 0.95))
put("transformer", 9.2, 3.2, 180, hull=(1, 1, 0.95))
for x in (1, 2, 3):
    by_wall("cabinet" if x != 2 else "cabinet_open", x, 0, "n", hull=(1, 1, 1) if x != 2 else (0.55, 1, 0.35), parts=[part("sparks")] if x == 2 else ())
by_wall("cabinet", 0, 1, "w", hull=full)
by_wall("sign_danger", 3, 2, "s", 0.01, y=1.7)
# storage
for x, z, turn in ((33.4, 3.4, 90), (36.2, 3.2, 90), (39.6, 3.4, 90)):
    put("shelf", x, z, turn, hull=full)
put("crate", 30.0, 6.2, 12, hull=full)
put("crate", 30.9, 6.5, -30, hull=full)
put("crate", 30.4, 6.3, 40, y=0.86)
put("barrel", 42.2, 0.0, 0, hull=(0.9, 1, 0.9))
put("barrel", 41.5, -0.5, 60, hull=(0.9, 1, 0.9))
# lockers
for x in (1, 2, 3):
    by_wall("locker", x, 6, "n", 0.26, hull=full)
by_wall("locker", 1, 8, "s", 0.26, hull=full)
by_wall("locker", 2, 8, "s", 0.26, hull=full)
put("chairs", 5.6, 21.6, 30, hull=(0.8, 1, 0.7))
put("body_bag", 7.6, 22.6, 20)
# control room
by_wall("desk", 12, 6, "n", 0.45, glow=0.55, hull=(1, 0.75, 0.6), name="Desk")
thing("Screen light", "light", (36, 1.2, 18.2), s=(0.035, 0.7, 1), c=(0.3, 1, 0.55), parts=[part("flicker", strength=0.25)])
by_wall("cabinet", 11, 7, "w", hull=full)
by_wall("cabinet", 13, 8, "e", hull=full)
by_wall("shelf", 12, 8, "s", 0.32, hull=full)
# pump room
for x, z, turn in ((15.5, 37.6, 90), (21.4, 38.2, 90), (27.6, 37.4, 90), (24.4, 41.6, 0)):
    put("pump", x, z, turn, hull=full, name="Pump")
thing("Water", "box", (22.5, 0.045, 39), s=(23.8, 0.05, 8.8), c=(0.05, 0.075, 0.07), look="water")
thing("Dripping", "empty", (18, 2.5, 40), parts=[part("sound_source", sound_name="drip.wav", loud=0.7, reach=14)])
thing("Dripping", "empty", (28, 2.5, 38), parts=[part("sound_source", sound_name="drip.wav", loud=0.6, reach=14, pitch=0.87)])
# lobby
put("chairs", 24.6, 26.4, -40, hull=(0.8, 1, 0.7))
by_wall("cabinet", 8, 7, "e", hull=full)
# corridors
for m, x, z, turn, hull in (("barrel", 0.9, 11.2, 0, (0.9, 1, 0.9)), ("crate", 45.8, 28.6, 20, full), ("cabinet_open", 45.9, 13.6, -90, (0.35, 1, 0.55)), ("barrel", -0.9, 39.6, 0, (0.9, 1, 0.9)),
                            ("crate", 16.0, 1.1, 14, full), ("locker", 27.9, 17.0, -90, full), ("chairs", 35.6, 30.8, 120, (0.7, 1, 0.6)), ("body_bag", 45.2, 21.0, 8, None), ("crate", 5.4, 11.0, 33, full), ("barrel", 44.0, 0.9, 0, (0.9, 1, 0.9)),
                            ("barrel", 14.1, 22.9, 30, (0.9, 1, 0.9))):
    put(m, x, z, turn, hull=hull, parts=[part("sparks")] if m == "cabinet_open" else ())
for x, z, turn in ((3, 4, 0), (11, 10, 0), (9, 2, 90), (15, 6, 90), (0, 8, 90), (13, 1, 0), (7, 12, 0), (5, 6, 90)):
    model("Hanging cables", "cables", x * 3 + 0.3, 3.18, z * 3 + 0.5, turn)
for x, z, s in ((6, 4, "s"), (14, 10, "s"), (0, 9, "w"), (9, 6, "e")):
    if not opened(x, z, s):
        by_wall("sign_danger", x, z, s, 0.012, y=1.75)
# batteries
for x, y, z, turn in ((36.5, 0.765, 17.55, 20), (33.4, 0.80, 3.0, 80), (4.2, 0.0, 25.0, 10), (7.6, 0.0, 6.9, 40), (46.0, 0.0, 39.8, 10), (0.6, 0.0, 28.9, 70), (26.0, 0.0, 0.9, 15), (17.0, 0.06, 41.9, 0), (43.9, 0.0, 13.2, 50)):
    model("Battery", "battery", x, y, z, turn, 0.8, parts=[part("item", item_name="Battery", count=0.55, words="E  Take the battery", sound_name="fuse.wav", tell="Torch", send_signal="charge", reach=1.9)])
# notes
def note(x, z, s, title, words, side=0.0, y=1.5):
    px, pz, t = edge(x, z, s)
    fx, fz = front(t, 0.02)
    a = math.radians(t)
    size, _ = head("note")
    thing("Note", "note.mesh", (px + fx + side * math.cos(a), y, pz + fz - side * math.sin(a)), (90, t, 0), size, parts=[part("note", title=title, words=words, reach=1.9)])


note(6, 8, "w", "Night shift, line 4", "The lift is dead again. Five fuses are gone from the main breaker.|They must be in the yellow boxes on the walls.|Put them back and pull the lever, then the lift comes.||If you hear breathing behind you: do not run.|He hears running.", 1.15)
note(12, 6, "n", "Report 0317", "Lineman R. Halvorsen was tied to pole 4 when the line went live.|He hung there for nineteen minutes.|We could not switch it off. Nobody found the fuses.||They were in his pockets.", 1.15)
note(3, 7, "e", "Page torn from a diary", "He cannot stand light. Keep the torch on his face and he burns.|But the battery empties faster while he does.||Duck with Ctrl. On quiet feet he walks right past you.|I have two minutes of light left.", 0.0)
note(9, 5, "w", "Letter, never sent", "Anna Halvorsen came for her husband. We let her in.|She has been down here since that night.||She stands in the corners and cries. Leave her alone.|Do not shine a light on her and do not run past her.|If she stops crying: light off, and get out of her way.", 0.0)
note(12, 0, "n", "Delivery slip", "1 x hard hat, yellow. Returned. Burnt on one side.|1 x safety vest, orange. Returned. Do not open the bag.||The bag was empty this morning.", 0.6)
# arrows on the floor show the way back
for (x, z), to in home.items():
    if at(x, z) == "." and to and (x * 7 + z * 5) % 4 == 0 and (x, z) not in grate:
        dx, dz = to[0] - x, to[1] - z
        size, _ = head("arrow")
        thing("Arrow", "arrow.mesh", (x * 3 + dz * 0.7, 0.004, z * 3 + dx * 0.7), (0, math.degrees(math.atan2(-dx, -dz)), 0), size)

with open(os.path.join(root, "main.scene"), "w") as f:
    f.write("\n".join(out) + "\n")
print(count, "objects,", len(floor), "squares")
