"""Pip, a small forest spirit with an acorn cap, and all of Pip's movements. Cells of 144 x 144 pixels, 96 for one metre, the feet at y 138."""
import numpy as np
from math import sin, cos, pi
from paint import *
INK, CAP, CAP2, FACE, CLOTH, SCARF, FOOT = hexa('24180f'), hexa('8a5630'), hexa('5c3519'), hexa('f7dfb6'), hexa('5f9a4c'), hexa('f0703a'), hexa('4a2f1f')
S = 144
def pip(bob=0, lean=0, squash=0, legs=((0, 0), (0, 0)), arms=(20, -20), scarf=0, wave=0, eye=1.0, look=(2, 0), mouth='smile', spin=0, reach=None):
    """legs: how far each foot is from its place, forwards and upwards. arms: degrees from hanging down, forwards is positive."""
    p = Paper(S, S); cx = 66; ground = 138
    hip = np.array([cx - lean * 0.25, ground - 24 + bob]); chest = np.array([cx + lean * 0.1, ground - 40 + bob + squash * 5]); head = np.array([cx + 2 + lean * 0.55, ground - 76 + bob + squash * 10])
    wide = 1 + squash * 0.12; high = 1 - squash * 0.12
    def leg(i, side):
        f = np.array([cx + side + legs[i][0], ground - 5 - legs[i][1]]); h = hip + [side * 0.8, 4]
        p.put(p.stick(*h, *f, 6.5, 5), FOOT, 8, line=INK, wide=2.2); p.put(p.oval(f[0] + 4, f[1], 9.5, 6), FOOT * 1.25, 8, line=INK, wide=2.2)
    def arm(a, side, c):
        s = chest + [side, -3]; a = np.radians(a); e = s + np.array([sin(a), cos(a)]) * 19
        p.put(p.stick(*s, *e, 5.5, 5), c, 8, line=INK, wide=2.2); p.put(p.oval(*e, 6.4, 6.4), FACE, 7, line=INK, wide=2.2)
    # the scarf flies behind
    b = chest + [-6, -12]; f = scarf
    tip = lambda k, r: [b[0] - 16 * k - 24 * f * k, b[1] + (22 * (1 - f) + 4) * k + sin(wave + k * 3.2) * r * k]
    for r, off in ((8, 0), (6, 1.4)):
        d = None; last = b
        for i in range(1, 9):
            k = i / 8; q = np.array([b[0] - (13 + 27 * f) * k - off * 3 * k, b[1] + (25 * (1 - f) + off * 7) * k + sin(wave + k * 4 + off) * r * k])
            e = p.stick(*last, *q, 5.2 + k * 1.5, 5.2 + k * 1.5); d = e if d is None else np.minimum(d, e); last = q
        p.put(d, SCARF * (0.82 + 0.1 * off), 7, line=INK, wide=2.2)
    arm(arms[1], -3, CLOTH * 0.78); leg(1, -6)
    body = p.join(p.oval(*hip, 17 * wide, 14), p.oval(*chest, 14 * wide, 17 * high), 8)
    p.put(body, CLOTH, 18, line=INK, wide=2.6, rim=hexa('b8e08a') * 0.35)
    for x in (-10, 0, 10): p.on(p.oval(hip[0] + x, hip[1] + 12, 6, 8), CLOTH * 0.72, 0.8)            # a hem like leaves
    leg(0, 6)
    # the head
    face = p.oval(*head, 28 * wide, 25 * high, lean * 0.5); p.put(face, FACE * 1.04, 24, 0.3, line=INK, wide=2.8)
    hx, hy = head
    for i, x in enumerate((-3, 16)):
        ex, ey = hx + x + look[0], hy + 6 + look[1]
        if eye > 0.25:
            p.on(p.oval(ex, ey, 4.3, 7.4 * eye), hexa('1c1410')); p.on(p.oval(ex + 1.4, ey - 3 * eye, 1.6, 2.2 * eye), hexa('ffffff'))
        else: p.on(p.curve([(ex - 5, ey), (ex, ey + 3.5 if eye >= 0 else ey - 4), (ex + 5, ey)], 1.5, 1.5), hexa('1c1410'))
    p.on(p.oval(hx - 12 + look[0], hy + 14, 5.5, 3.6), hexa('ee8f6a'), 0.6, 2); p.on(p.oval(hx + 23, hy + 14, 4, 3.6), hexa('ee8f6a'), 0.6, 2)
    mx, my = hx + 7 + look[0], hy + 15
    if mouth == 'smile': p.on(p.curve([(mx - 4, my - 1), (mx, my + 4), (mx + 4, my - 1)], 1.2, 1.2), hexa('6b2f20'))
    elif mouth == 'open': p.on(p.oval(mx, my + 1, 3.6, 4.6), hexa('6b2f20'))
    elif mouth == 'flat': p.on(p.stick(mx - 4, my + 1, mx + 4, my, 1.2), hexa('6b2f20'))
    # the cap with its scales
    X, Y = p.at(hx, hy, lean * 0.5 - 4)
    cap = np.maximum(p.oval(hx - 1, hy - 5, 34 * wide, 28 * high, lean * 0.5 - 4), Y + 9 - 4 * np.cos(X / 11)); scales = np.sin((X + Y * 0.9) / 4.2) * np.sin((X - Y * 0.9) / 4.2)
    p.put(p.stick(hx - 4, hy - 30, hx - 9, hy - 43, 4, 5.4), CAP2, 6, line=INK, wide=2.2)
    p.put(cap - 2, mix(CAP, CAP2, smooth(-0.1, 0.5, scales)[..., None] * 0.6), 22, 0.7, line=INK, wide=2.8, rim=hexa('ffd9a0') * 0.4, bump=scales * 0.9)
    p.put(p.stick(hx + 1, hy - 34, hx + 12, hy - 43, 1.4, 1.6), hexa('6d9a45'), 4, line=INK, wide=1.4); p.put(p.oval(hx + 17, hy - 45, 8.5, 4.6, -28), hexa('8fc65a'), 6, line=INK, wide=1.8)
    # the scarf around the neck
    p.put(p.stick(chest[0] - 13, chest[1] - 13, chest[0] + 15, chest[1] - 12, 6.6), SCARF, 7, line=INK, wide=2.2)
    arm(arms[0], 5, CLOTH)
    return p
def frames():
    out, moves = [], []
    def move(name, speed, loop, list, events=()):
        moves.append((name, speed, loop, range(len(out), len(out) + len(list)), events)); out.extend(list)
    move('stand', 6, 'loop', [pip(bob=[0, 0.5, 1.3, 1.6, 1.3, .5][i], squash=[0, .05, .14, .18, .14, .05][i], arms=(12 + i % 3, -12), scarf=0.12, wave=i * pi / 3, eye=[1, 1, 1, 1, 0.1, 1][i]) for i in range(6)])
    run = []
    for i in range(8):
        a = i * pi / 4; foot = lambda a: (cos(a) * 17, max(0, sin(a)) * 13)
        run.append(pip(bob=-2 - 3 * abs(sin(a)), lean=9, legs=(foot(a), foot(a + pi)), arms=(-48 * cos(a), 48 * cos(a)), scarf=0.85, wave=a * 2, look=(4, 0), mouth='open' if i in (2, 6) else 'smile'))
    move('run', 14, 'loop', run, ((0, 'step'), (4, 'step')))
    move('jump', 10, 'once', [pip(bob=-3, squash=-0.7, lean=4, legs=((5, 2), (-7, -3)), arms=(140, 100), scarf=0.2, wave=2, look=(3, -3), mouth='open'), pip(bob=-3, squash=-0.4, lean=4, legs=((9, 9), (-6, 0)), arms=(120, 80), scarf=0.1, wave=3, look=(3, -3))])
    move('fall', 8, 'loop', [pip(bob=-4, squash=-0.3, lean=1, legs=((8, 7), (-9, 5)), arms=(115 + 14 * i, -110 - 14 * i), scarf=-0.5, wave=i * 1.6, look=(3, 3), mouth='open') for i in range(2)])
    move('wall', 6, 'loop', [pip(bob=-2, lean=-5, legs=((14, 12), (10, 2)), arms=(118, 80), scarf=-0.3, wave=i, look=(-6, 1), mouth='flat') for i in range(2)])
    move('dash', 16, 'loop', [pip(bob=3, lean=22, squash=0.3, legs=((-16, 6), (-24, 11)), arms=(80, -70), scarf=1.0, wave=i * 1.8, look=(5, 0), eye=0.8, mouth='flat') for i in range(2)])
    move('hurt', 8, 'once', [pip(bob=-2, lean=-14, squash=0.1, legs=((12, 6), (2, 2)), arms=(100, -90), scarf=0.4, wave=1, eye=-1, mouth='open')])
    move('cheer', 8, 'loop', [pip(bob=[0, -5, -8, -5][i], squash=[.5, -.3, -.4, -.2][i], legs=((4, [0, 4, 8, 4][i]), (-4, [0, 4, 8, 4][i])), arms=(165, -165), scarf=0.2, wave=i * 1.5, eye=0.1, mouth='open') for i in range(4)])
    return out, moves
def frames_file(picture, bump, count, cols, w, h, pixels, pivot, moves, first=0):
    t = 'arcade-frames 1\npicture %s\npixels %g\n' % (picture, pixels) + ('normal %s\n' % bump if bump else '')
    for i in range(count): t += 'part %d %d %d %d %g %g\n' % (i % cols * w, i // cols * h, w, h, *pivot)
    for name, speed, loop, list, events in moves:
        t += 'move %g %s %s %s\n' % (speed, loop, ','.join(map(str, list)), name) + ''.join('event %d %s\n' % e for e in events)
    return t
if __name__ == '__main__':
    import sys; folder = sys.argv[1]; name = sys.argv[2]
    cells, moves = frames(); sheet(cells, 7, folder + '/' + name)
    open(folder + '/' + name + '.frames', 'w').write(frames_file(name + '.png', name + '_n.png', len(cells), 7, S, S, 96, (66 / 144, 5 / 144), moves))
