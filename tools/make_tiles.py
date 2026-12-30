#!/usr/bin/env python3
"""Draws core/ready_tiles.png, the palette every new tilemap starts with: 16 x 16 tiles of 32 pixels.
Rows 0 to 7 hold eight blocks of 4 x 4 tiles for auto-tiling. The place in a block is the sum of the sides
where the same tile goes on: 1 above, 2 right, 4 below, 8 left. Needs Pillow; only run it to change the picture."""
import random
import sys
from PIL import Image

N = 16                       # drawn small, then doubled
sheet = Image.new("RGBA", (N * 16, N * 16))


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (255,)


def tile(col, row, f):
    for y in range(N):
        for x in range(N):
            c = f(x, y)
            if c is not None:
                sheet.putpixel((col * N + x, row * N + y), c)


def speck(seed, x, y, many):
    return random.Random(f"{seed} {x} {y}").random() < many


def edges(mask, x, y):
    """How far the nearest open side is: [above, right, below, left], 99 = goes on."""
    return [99 if mask & 1 else y, 99 if mask & 2 else N - 1 - x, 99 if mask & 4 else N - 1 - y, 99 if mask & 8 else x]


def rounded(e, r=3):
    """Outside of a round corner?"""
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)):
        if e[a] < r and e[b] < r and (r - .5 - e[a]) ** 2 + (r - .5 - e[b]) ** 2 > r * r:
            return True
    return False


def ground(top, top_dark, body, deep=4, seed="g"):
    """Side view: a body with a coat on its open upper side."""
    def one(mask):
        def f(x, y):
            e = edges(mask, x, y)
            if rounded(e):
                return None
            c = body
            if speck(seed, x // 2, y // 2, .16):
                c = shade(body, .84)
            elif speck(seed + "b", x, y, .06):
                c = shade(body, 1.18)
            if e[0] < 99:
                long = deep + (1 if (x * 5 + 2) % 7 < 3 else 0) + (1 if x % 5 == 1 else 0)
                if y < long:
                    return shade(top, 1.18) if y == 0 else top if y < long - 1 else top_dark
                if y == long:
                    return shade(body, .7)
            if min(e[1:]) == 0:
                return shade(body, .58)
            if min(e[1:]) == 1:
                return shade(c, .82)
            return c
        return f
    return one


def blocks(stone, seam, wide=8, high=4, seed="s", flat=False):
    """Hewn stones, with a light upper edge in the side view."""
    def one(mask):
        def f(x, y):
            e = edges(mask, x, y)
            if rounded(e, 2):
                return None
            row = y // high
            k = (x + (wide // 2) * (row % 2)) % 16 // wide
            c = shade(stone, .9 + .2 * random.Random(f"{seed} {row} {k}").random())
            if speck(seed, x, y, .08):
                c = shade(c, .9)
            if y % high == high - 1 or (x + (wide // 2) * (row % 2)) % wide == wide - 1:
                c = seam
            elif y % high == 0:
                c = shade(c, 1.12)
            m = min(e)
            if m == 0:
                return shade(stone, .45) if not (e[0] == 0 and not flat) else shade(stone, 1.35)
            if m == 1:
                return shade(stone, 1.25) if (e[0] == 1 or e[3] == 1) else shade(stone, .72)
            return c
        return f
    return one


def pond(water, shore, seed="w"):
    def one(mask):
        def f(x, y):
            e = edges(mask, x, y)
            if rounded(e, 5):
                return None
            m = min(e)
            wobble = 1 if speck(seed, (x + y) // 3, (x - y) // 3, .5) else 0
            if m < 1:
                return shade(shore, .8)
            if m < 2 + wobble:
                return shore
            if m < 3 + wobble:
                return shade(water, 1.35)
            if (y % 8 == 3 and (x + y) % 16 in (3, 4, 5, 6)) or (y % 8 == 7 and (x + y) % 16 in (9, 10, 11)):
                return shade(water, 1.22)
            return water
        return f
    return one


def path(body, rim, seed="p"):
    def one(mask):
        def f(x, y):
            e = edges(mask, x, y)
            if rounded(e, 5):
                return None
            m = min(e)
            wobble = 1 if speck(seed, x // 2, y // 2, .4) else 0
            if m < 1 + wobble:
                return rim
            if speck(seed + "a", x // 2, y // 2, .10):
                return shade(body, .88)
            if speck(seed + "b", x, y, .05):
                return shade(body, 1.14)
            return body
        return f
    return one


def auto(n, one):
    for mask in range(16):
        tile(n % 4 * 4 + mask % 4, n // 4 * 4 + mask // 4, one(mask))


auto(0, ground(rgb("5fae3b"), rgb("3f7f2a"), rgb("8a5a34")))
auto(1, blocks(rgb("8d929c"), rgb("5a5f69")))
auto(2, ground(rgb("f0d489"), rgb("d3ad5c"), rgb("c79349"), 3, "d"))
auto(3, ground(rgb("f4f8ff"), rgb("b9d2ea"), rgb("6f86a3"), 5, "n"))
auto(4, pond(rgb("3b86c8"), rgb("d9c48a")))
auto(5, path(rgb("c9a56b"), rgb("a07c49")))
auto(6, blocks(rgb("767c88"), rgb("565c67"), 8, 8, "f", True))
auto(7, blocks(rgb("a4573f"), rgb("6e3527"), 8, 4, "b", True))

# ---- single tiles ----
wood = rgb("b98246")


def crate(x, y):
    m = min(x, y, 15 - x, 15 - y)
    if m == 0:
        return shade(wood, .5)
    if m < 3:
        return shade(wood, 1.12 if (x < 3 or y < 3) else .92)
    if abs(x - y) < 2 or m == 3:
        return shade(wood, .7 if abs(x - y) != 0 else 1.05)
    return shade(wood, .86 if y % 4 == 3 else 1)


def planks(c):
    def f(x, y):
        if y % 4 == 3:
            return shade(c, .62)
        if x == (y // 4 * 5 + 2) % 16:
            return shade(c, .7)
        return shade(c, 1.1 if y % 4 == 0 else .95 if speck("pl", x // 3, y, .3) else 1)
    return f


def metal(x, y):
    m = min(x, y, 15 - x, 15 - y)
    c = rgb("8fa0b3")
    if m == 0:
        return shade(c, .5)
    if (x in (3, 12)) and (y in (3, 12)):
        return shade(c, .55)
    if m == 1:
        return shade(c, 1.25 if x < 2 or y < 2 else .75)
    return shade(c, 1.08 if (x + y) % 9 == 0 else 1)


def star(x, y):
    m = min(x, y, 15 - x, 15 - y)
    c = rgb("e2a72e")
    if m == 0:
        return shade(c, .5)
    if m == 1:
        return shade(c, 1.2 if x < 2 or y < 2 else .75)
    if abs(x - 7.5) + abs(y - 7.5) < 4.2 or (abs(x - 7.5) < 1 and abs(y - 7.5) < 5) or (abs(y - 7.5) < 1 and abs(x - 7.5) < 5):
        return rgb("fff3c4")
    return c


def ladder(x, y):
    if x in (3, 12):
        return shade(wood, 1.1)
    if x in (4, 13):
        return shade(wood, .65)
    if y % 5 == 1 and 4 < x < 12:
        return wood
    if y % 5 == 2 and 4 < x < 12:
        return shade(wood, .65)


def spikes(x, y):
    h = 3 - abs(x % 8 - 3.5)
    if y > 13:
        return shade(rgb("8b929c"), .6)
    if y >= 14 - (h + .5) * 3.4:
        return shade(rgb("c9d2dc"), 1.1 if x % 8 < 4 else .75)


def glass(x, y):
    m = min(x, y, 15 - x, 15 - y)
    if m == 0:
        return rgb("dff3ff")
    return shade(rgb("9fd0ea"), 1.25 if (x + y) % 16 in (5, 6, 8) else 1)


def door(x, y):
    if x < 2 or x > 13 or y < 2:
        return shade(wood, .5)
    if x in (11, 10) and y in (8, 9):
        return rgb("f0cf62")
    return shade(rgb("9a5b33"), .75 if x % 4 == 1 else 1)


def window(x, y):
    m = min(x, y, 15 - x, 15 - y)
    if m < 2 or x in (7, 8) or y in (7, 8):
        return shade(wood, .7 if m < 1 else 1)
    return shade(rgb("7fc3ec"), 1.2 if (x + y) % 9 < 2 else 1)


def fence(x, y):
    if y > 3 and x % 8 in (2, 3, 4):
        return shade(wood, .7 if x % 8 == 4 else 1.05)
    if y in (6, 7, 11, 12):
        return shade(wood, .75 if y in (7, 12) else .95)


def sign(x, y):
    if 3 <= y <= 9 and 1 <= x <= 14:
        if y in (3, 9) or x in (1, 14):
            return shade(wood, .55)
        return shade(wood, .6) if y in (5, 7) and 3 < x < 12 else wood
    if y > 9 and x in (7, 8):
        return shade(wood, .7)


def tuft(x, y):
    h = [3, 6, 9, 5, 8, 11, 6, 4, 9, 12, 7, 5, 8, 6, 4, 2][x]
    if y >= 16 - h and (x + y // 5) % 2 == 0:
        return shade(rgb("5fae3b"), .8 + .05 * (16 - y))


def flower(c):
    def f(x, y):
        d = (x - 7.5) ** 2 + (y - 5.5) ** 2
        if d < 2.6:
            return rgb("ffe27a")
        if d < 15 and (abs(x - 7.5) < 1.6 or abs(y - 5.5) < 1.6 or d < 7):
            return c
        if x in (7, 8) and y > 8:
            return rgb("3f8a35")
        if (x, y) in ((5, 12), (6, 13), (9, 13), (10, 12), (11, 11), (4, 11)):
            return rgb("5fae3b")
    return f


def bush(x, y):
    for cx, cy, r in ((4.5, 11, 4.4), (11, 11, 4.6), (7.8, 8, 5)):
        if (x - cx) ** 2 + (y - cy) ** 2 < r * r:
            return shade(rgb("4c9a3a"), 1.3 - (y / 22) - (.15 if speck("bu", x, y, .25) else 0))


def rock(x, y):
    if ((x - 7.5) / 7.2) ** 2 + ((y - 11) / 5.2) ** 2 < 1 and y < 16:
        return shade(rgb("8d929c"), 1.4 - y / 18 - (.1 if speck("ro", x // 2, y // 2, .3) else 0))


def mushroom(x, y):
    if ((x - 7.5) / 6.5) ** 2 + ((y - 8) / 5.5) ** 2 < 1 and y < 9:
        return rgb("fff1e0") if speck("mu", x // 2, y // 2, .25) else rgb("c9503c")
    if 5 < x < 10 and 8 < y:
        return shade(rgb("f2dfc2"), .8 if x == 9 else 1)


def cloud(part):
    def f(x, y):
        x += part * 16
        for cx, cy, r in ((8, 10, 5), (15, 7, 6.3), (23, 10, 5.2)):
            if (x - cx) ** 2 + (y - cy) ** 2 < r * r and y < 14:
                return shade(rgb("f5f9ff"), .88 if y > 11 else 1)
    return f


def coin(k):
    wide = [6, 4.2, 1.6, 4.2][k]
    def f(x, y):
        d = ((x - 7.5) / wide) ** 2 + ((y - 7.5) / 6) ** 2
        if d < 1:
            c = rgb("f5c23a")
            return shade(c, .7) if d > .68 else shade(c, 1.25 if x < 7.5 else 1)
    return f


def gem(k):
    def f(x, y):
        d = abs(x - 7.5) * 1.15 + abs(y - 7.5) * .9
        if d < 6.5:
            c = rgb("49c6d8")
            v = 1.3 if (x + y + k * 4) % 16 < 4 else (1.1 if x < 7.5 else .85)
            return shade(c, .6) if d > 5.6 else shade(c, v)
    return f


def torch(k):
    def f(x, y):
        if x in (7, 8) and y > 8:
            return shade(wood, .7 if x == 8 else 1)
        lean = [-.8, .4, .9, -.3][k]
        cx = 7.5 + lean * (8 - y) / 5
        d = ((x - cx) / (.6 + max(0, y - 1.5) * .45)) ** 2 + ((y - 6) / [5.4, 4.6, 5.8, 4.9][k]) ** 2
        if d < 1 and y < 10:
            return rgb("fff0a0") if d < .3 else rgb("ffb52e") if d < .65 else rgb("e8632a")
    return f


def waves(c, light):
    def one(k):
        def f(x, y):
            top = 4 + [0, 0, 1, 1, 2, 2, 1, 1][((x + k * 4) % 16) // 2]
            if y < top:
                return None
            if y == top or y == top + 1:
                return light
            return shade(c, 1.15 if (x + y * 3 + k * 4) % 16 in (2, 3, 4) and y % 5 == 2 else 1 - y * .012)
        return f
    return one


def sprinkle(c, many=.12, extra=None):
    def f(x, y):
        if extra and speck(extra, x // 2, y // 2, .045):
            return rgb(extra)
        if speck("sp" + str(c), x, y, many):
            return shade(c, .88)
        if speck("sq" + str(c), x, y, many * .6):
            return shade(c, 1.12)
        return c
    return f


def carpet(x, y):
    c = rgb("a33b46")
    return shade(c, 1.25 if (x + y) % 8 == 0 or (x - y) % 8 == 0 else .95 if speck("ca", x, y, .2) else 1)


def chess(a, b):
    return lambda x, y: shade(a if (x // 8 + y // 8) % 2 else b, .85 if x % 8 == 7 or y % 8 == 7 else 1)


rows = [
    [crate, planks(wood), metal, star, glass, door, window, ladder, spikes, fence, sign, rock, bush, mushroom, cloud(0), cloud(1)],
    [coin(k) for k in range(4)] + [gem(k) for k in range(4)] + [torch(k) for k in range(4)] + [waves(rgb("3b86c8"), rgb("cfeaff"))(k) for k in range(4)],
    [waves(rgb("e2571e"), rgb("ffd257"))(k) for k in range(4)] + [tuft, flower(rgb("e4573d")), flower(rgb("6f7fe8")), flower(rgb("f3f3f3"))],
    [sprinkle(rgb("6fae4a")), sprinkle(rgb("6fae4a"), .3), sprinkle(rgb("6fae4a"), .12, "f3e27a"), sprinkle(rgb("6fae4a"), .12, "e88fb0"), sprinkle(rgb("8a5a34"), .2), sprinkle(rgb("e3c987"), .1), sprinkle(rgb("eef4fb"), .05), sprinkle(rgb("7d828c"), .25), planks(rgb("c08c50")), planks(rgb("8d6136")), carpet, chess(rgb("d8dce2"), rgb("5c6470")), chess(rgb("d9b98a"), rgb("a9794a"))],
]
for r, row in enumerate(rows):
    for i, f in enumerate(row):
        tile(i, 8 + r, f)

# See-through pixels take the colour of their neighbours, so the smaller versions get no dark edges.
pixels = sheet.load()
for ty in range(0, sheet.height, 16):
    for tx in range(0, sheet.width, 16):
        known = {(x, y): pixels[x, y][:3] for x in range(tx, tx + 16) for y in range(ty, ty + 16) if pixels[x, y][3]}
        while 0 < len(known) < 256:
            new = {}
            for x in range(tx, tx + 16):
                for y in range(ty, ty + 16):
                    near = [known[q] for q in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)) if q in known]
                    if (x, y) not in known and near:
                        new[x, y] = tuple(sum(c[i] for c in near) // len(near) for i in range(3))
                        pixels[x, y] = new[x, y] + (0,)
            known.update(new)

sheet.resize((512, 512), Image.NEAREST).save(sys.argv[1] if len(sys.argv) > 1 else "core/ready_tiles.png", optimize=True)
