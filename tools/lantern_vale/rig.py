"""Bones, how they pull at the surface, and movements made by numbers. For people and for creatures."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from clay import *
from mathutils.bvhtree import BVHTree


class Rig:
    """bones: name: (head, tail, parent)."""
    def __init__(self, bones):
        self.bones = {n: (V(*a), V(*b), p) for n, (a, b, p) in bones.items()}
        arm = bpy.data.armatures.new("Rig")
        self.ob = bpy.data.objects.new("Rig", arm)
        bpy.context.scene.collection.objects.link(self.ob)
        bpy.context.view_layer.objects.active = self.ob
        bpy.ops.object.mode_set(mode="EDIT")
        for n, (a, b, p) in self.bones.items():
            e = arm.edit_bones.new(n)
            e.head, e.tail = a, b
            e.parent = arm.edit_bones[p] if p else None
            if n.startswith(("jaw", "lid", "cape", "no_")):
                e.use_deform = False
        bpy.ops.object.mode_set(mode="OBJECT")
        self.rest = {b.name: b.matrix_local.to_quaternion() for b in arm.bones}
        self.kids = [n for n in self.bones]
        for b in self.ob.pose.bones:
            b.rotation_mode = "QUATERNION"

    # ---- pulling ----
    def proxy(self, clay, cell=0.011):
        """A plain closed body: Blender spreads the bones over it, all clothes take it over from there."""
        body = clay.fine(cell)
        for o in bpy.context.view_layer.objects:
            o.select_set(False)
        body.select_set(True); self.ob.select_set(True)
        bpy.context.view_layer.objects.active = self.ob
        bpy.ops.object.parent_set(type="ARMATURE_AUTO")
        names = [g.name for g in body.vertex_groups]
        w = np.zeros((len(body.data.vertices), len(names)), np.float32)
        for v in body.data.vertices:
            for g in v.groups:
                w[v.index, g.group] = g.weight
        left = int((w.sum(1) < 0.01).sum())
        if left:
            print("NOTE", left, "corners of the proxy without a bone")
        me = body.data
        self.tree = BVHTree.FromPolygons([tuple(v.co) for v in me.vertices], [tuple(p.vertices) for p in me.polygons])
        self.faces = [tuple(p.vertices) for p in me.polygons]
        self.co = np.array([v.co for v in me.vertices])
        self.w, self.names = w, names
        bpy.data.objects.remove(body)
        for b in self.ob.data.bones:
            b.use_deform = True

    def pull(self, ob, own=None, smooth=3):
        """own(points, {bone: column}, weights): changes the weights before they are written."""
        me = ob.data
        p = np.array([v.co for v in me.vertices])
        cols = self.names + [n for n in self.bones if n not in self.names]
        w = np.zeros((len(p), len(cols)))
        for i, q in enumerate(p):
            _, _, f, _ = self.tree.find_nearest(Vector(q))
            ids = list(self.faces[f])
            d = 1 / (np.linalg.norm(self.co[ids] - q, axis=1) + 0.003)
            w[i, :len(self.names)] = (self.w[ids] * (d / d.sum())[:, None]).sum(0)
        e = np.array([x.vertices[:] for x in me.edges])
        many = np.maximum(np.bincount(e.ravel(), minlength=len(p)), 1)[:, None]
        for _ in range(smooth):
            s = np.zeros_like(w)
            np.add.at(s, e[:, 0], w[e[:, 1]]); np.add.at(s, e[:, 1], w[e[:, 0]])
            w = w * 0.5 + s / many * 0.5
        if own:
            w = own(p, {n: i for i, n in enumerate(cols)}, w)
        w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
        for i, n in enumerate(cols):
            on = np.flatnonzero(w[:, i] > 0.01)
            if len(on):
                g = ob.vertex_groups.new(name=n)
                for k in on:
                    g.add([int(k)], float(w[k, i]), "REPLACE")
        ob.parent = self.ob
        ob.modifiers.new("Rig", "ARMATURE").object = self.ob

    def all_to(self, bone):
        def own(p, col, w):
            w[:] = 0; w[:, col[bone]] = 1
            return w
        return own

    # ---- moving ----
    def movement(self, name, seconds, how, loops=True):
        """how(pose, t) with t from 0 to 1 says where everything is."""
        a = bpy.data.actions.new(name); a.use_fake_user = True
        if not self.ob.animation_data:
            self.ob.animation_data_create()
        self.ob.animation_data.action = a
        frames = max(2, round(seconds * 30))
        old = {}
        for f in range(frames + 1):
            pose = Pose(self)
            how(pose, f / frames)
            pose.solve()
            for b in self.ob.pose.bones:
                q = pose.basis[b.name]
                if b.name in old and old[b.name].dot(q) < 0:
                    q = -q
                old[b.name] = q
                b.rotation_quaternion = q
                b.keyframe_insert("rotation_quaternion", frame=f)
                b.location = pose.shift.get(b.name, Vector())
                if b.name in pose.moves_ever(self):
                    b.keyframe_insert("location", frame=f)


def turn(x=0, y=0, z=0):
    """Degrees around the axes of the figure: x tips forward (below 0 lifts a leg to the front), z turns to its left."""
    return Euler((math.radians(x), math.radians(y), math.radians(z))).to_quaternion()


def facing(d0, n0, d1, n1):
    """The turn that brings direction d0 to d1 and, as far as possible, n0 to n1."""
    def frame(d, n):
        d = Vector(d).normalized(); n = Vector(n); n = (n - d * n.dot(d)).normalized()
        return Matrix((d, n, d.cross(n))).transposed()
    return (frame(d1, n1) @ frame(d0, n0).transposed()).to_quaternion()


class Pose:
    def __init__(self, rig):
        self.rig, self.rel, self.abs, self.put, self.later = rig, {}, {}, {}, []
        self.basis, self.shift = {}, {}

    def moves_ever(self, rig):
        return ("hips", "root")

    def add(self, bone, x=0, y=0, z=0):
        q = turn(x, y, z)
        self.rel[bone] = self.rel[bone] @ q if bone in self.rel else q

    def move(self, bone, x=0, y=0, z=0):
        self.put[bone] = Vector((x, y, z))

    def leg(self, side, ankle, pitch=0, out=0, toe=0, turn_out=0):
        """ankle: where it is; pitch: toes down is above 0; out: how far the knee points outwards."""
        self.later.append((side, Vector(ankle), pitch, out, toe, turn_out))

    def aim(self, bone, direction, hint, rest_hint, inside="chest"):
        """The bone points there, seen from the given bone (or None: from the world)."""
        self.abs[bone] = (direction, hint, rest_hint, inside)

    def solve(self):
        rig, world, at = self.rig, {}, {}
        legs = {s: rest for s, *rest in self.later}
        for n, (h, t, p) in rig.bones.items():
            up = world[p] if p else Quaternion()
            at[n] = (at[p] + up @ Vector(h - rig.bones[p][0]) if p else Vector(h)) + (up @ self.put[n] if n in self.put else Vector())
            q = up @ self.rel[n] if n in self.rel else up
            if n in self.abs:
                d, hint, rest_hint, inside = self.abs[n]
                base = world[inside] if inside else Quaternion()
                q = base @ facing(t - h, rest_hint, d, hint) @ (self.rel[n] if n in self.rel else Quaternion())
            side = n[-2:]
            if side in legs and n[:-2] in ("thigh", "shin", "foot", "toe"):
                ankle, pitch, out, toe, turn_out = legs[side]
                hip, knee, low = (Vector(rig.bones[k + side][0]) for k in ("thigh", "shin", "foot"))
                l1, l2 = (knee - hip).length, (low - knee).length
                if n[:-2] == "thigh":
                    way = ankle - at[n]
                    far = min(max(way.length, abs(l1 - l2) * 1.05), (l1 + l2) * 0.9985)
                    way.normalize()
                    a = math.acos(max(-1, min(1, (l1 * l1 + far * far - l2 * l2) / (2 * l1 * far))))
                    s = 1 if side == ".L" else -1
                    pole = Vector((s * out, -1, 0)); pole = (pole - way * pole.dot(way)).normalized()
                    self.knee = at[n] + (way * math.cos(a) + pole * math.sin(a)) * l1
                    self.pole, self.low = pole, at[n] + way * far
                    q = facing(knee - hip, (0, -1, 0), self.knee - at[n], pole)
                elif n[:-2] == "shin":
                    q = facing(low - knee, (0, -1, 0), self.low - self.knee, self.pole)
                elif n[:-2] == "foot":
                    s = 1 if side == ".L" else -1
                    q = turn(0, 0, s * turn_out) @ turn(pitch, 0, 0)
                else:
                    q = world["foot" + side] @ turn(-toe, 0, 0)
            world[n] = q
            r = rig.rest[n]
            self.basis[n] = r.inverted() @ up.inverted() @ q @ r
            if n in self.put:
                self.shift[n] = r.inverted() @ self.put[n]
        self.world, self.at = world, at


def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def keys(t, *points):
    """A smooth line through (time, value) or (time, (values))."""
    if t <= points[0][0]:
        return points[0][1]
    for (a, x), (b, y) in zip(points, points[1:]):
        if t <= b:
            k = ease((t - a) / (b - a))
            if hasattr(x, "__len__"):
                return tuple(p + (q - p) * k for p, q in zip(x, y))
            return x + (y - x) * k
    return points[-1][1]
