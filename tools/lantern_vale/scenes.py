"""Writes scene files. Models stand on their feet: y is the ground below them."""
import os
MODELS = "models"


def size_of(name):
    """(size, height of its middle above the zero of the file)"""
    with open(os.path.join(MODELS, name + ".mesh"), "rb") as f:
        head = f.read(65536).split(b"\0")[0].decode("utf8", "replace").split("\n")
    row = {l.split("\t")[0]: l.split("\t")[1] for l in head if l.startswith(("size\t", "mid\t"))}
    return [float(v) for v in row["size"].split(",")], [float(v) for v in row["mid"].split(",")]


def num(v):
    return ("%.4f" % v).rstrip("0").rstrip(".") if isinstance(v, float) else str(v)


class Scene:
    def __init__(self, sun_turn, sun_height, sun, sky, ambient, fog, gravity=20, bloom=0.3):
        self.rows = ["world\t" + "\t".join(num(v) for v in (sun_turn, sun_height, sun, *sky, ambient, fog, gravity, bloom))]
        self.count = 0

    def add(self, name, shape="empty", at=(0, 0, 0), turn=0, size=(1, 1, 1), colour=(0.8, 0.8, 0.8), look="plain", glow=0, parts=(), parent=None, picture="none", on=1):
        """Gives the number of the row, for children. turn: around y, or all three."""
        r = turn if hasattr(turn, "__len__") else (0, turn, 0)
        self.rows.append("\t".join(["thing", name, shape] + [num(v) for v in (*at, *r, *size, *colour)] + [look, num(glow), picture, "-", "0" if parent is None else str(parent), "-", str(on), "-", "|".join(parts) or "-"]))
        self.count += 1
        return self.count

    def model(self, name, model, at, turn=0, scale=1.0, parts=(), **k):
        (sx, sy, sz), (mx, my, mz) = size_of(model)
        import math
        a = math.radians(turn if not hasattr(turn, "__len__") else turn[1])
        # the middle of the box is not always above the zero of the file
        x, z = (mx * math.cos(a) + mz * math.sin(a)) * scale, (-mx * math.sin(a) + mz * math.cos(a)) * scale
        s = scale if hasattr(scale, "__len__") else (scale,) * 3
        return self.add(name, model + ".mesh", (at[0] + x, at[1] + my * s[1], at[2] + z), turn, (sx * s[0], sy * s[1], sz * s[2]), k.pop("colour", (1, 1, 1)), parts=parts, **k)

    def write(self, path):
        with open(path, "w") as f:
            f.write("\n".join(self.rows) + "\n")


def part(kind, on=1, **k):
    def show(v):
        if isinstance(v, bool): return "true" if v else "false"
        if isinstance(v, (tuple, list)): return ",".join(num(float(x)) if not isinstance(x, int) else str(x) for x in v)
        return num(v) if isinstance(v, float) else str(v)
    return ";".join([kind, str(on)] + ["%s=%s" % (n, show(v)) for n, v in k.items()])
