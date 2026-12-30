"""Builds the level, the title and the screens of Moss Hollow. python3 level.py <folder of the template>"""
import sys, numpy as np
T = sys.argv[1]; r = np.random.default_rng(7)
W, H = 212, 38; g = np.zeros((H, W), int)              # 1 earth, 2 rock. Row 0 is the lowest, one tile is one metre
def fill(x0, x1, y0, y1, k): g[max(y0, 0):y1, x0:x1] = k
def n(v): return ('%.4f' % v).rstrip('0').rstrip('.') if isinstance(v, float) else str(v)
def val(v): return ('true' if v else 'false') if isinstance(v, bool) else ','.join(n(float(x)) for x in v) if isinstance(v, (list, tuple)) else n(v)
class Scene:
    def __init__(s): s.lines = []
    def add(s, name, shape='empty', x=0, y=0, z=0, rz=0, sx=1, sy=1, sz=1, look='plain', parent=0, prefab='-', **parts):
        p = '|'.join(';'.join([k, '1'] + ['%s=%s' % (a, val(b)) for a, b in v.items()]) for k, v in parts.items()) or '-'
        s.lines.append('\t'.join(['thing', name, shape] + [n(q) for q in (x, y, z, 0, 0, rz, sx, sy, sz)] + ['1', '1', '1', look, '0', 'none', '-', str(parent), prefab, '1', '-', p])); return len(s.lines)
    def save(s, name): open(T + '/' + name, 'w').write('world\t40\t50\t0.4\t0.05\t0.06\t0.1\t0.5\t0.0\t25\t0.3\n' + '\n'.join(s.lines) + '\n')

# ---- the ground ----
fill(0, 4, 0, H, 1); fill(4, 14, 0, 8, 1); fill(14, 21, 0, 10, 1); fill(21, 26, 0, 4, 1); fill(26, 39, 0, 8, 1); fill(39, 45, 0, 11, 1); fill(45, 49, 0, 5, 1); fill(49, 58, 0, 9, 1)     # the edge of the wood
fill(58, 68, 0, 8, 2); fill(68, 82, 0, 5, 2); fill(82, 89, 0, 1, 2); fill(89, 104, 0, 6, 2); fill(96, 98, 0, 8, 2)                                                                   # the dark cave
fill(56, 104, 18, H, 2); fill(60, 66, 16, 18, 2); fill(66, 81, 12, 18, 2); fill(81, 92, 14, 18, 2); fill(92, 100, 15, 18, 2)
fill(104, 115, 0, 6, 2); fill(115, 122, 0, 15, 2); fill(122, 131, 0, 3, 2); fill(131, 137, 0, 15, 2); fill(137, 146, 0, 25, 2); fill(130, 133, 19, 29, 2); fill(104, 107, 18, H, 2)      # mushroom heights
fill(146, 151, 0, 9, 1); fill(151, 160, 0, 6, 1); fill(160, 167, 0, 9, 1); fill(167, 177, 0, 3, 1); fill(177, 185, 0, 9, 1)                                                            # the grotto
fill(185, W, 0, 9, 1); fill(208, W, 0, H, 1); fill(184, 187, 14, H, 1)                                                                                                                 # Old Bramble
rows = []
for y in range(H):
    out, x = [], 0
    while x < W:
        e = x
        while e < W and g[y, e] == g[y, x]: e += 1
        out.append('%d*%d' % (e - x, g[y, x])); x = e
    rows.append('row %d %s' % (y, ' '.join(out)))
open(T + '/tilemaps/hollow.tiles', 'w').write('\n'.join(['arcade-tiles 1', 'stand 1', 'size %d %d' % (W, H), 'cell 1', 'speed 6', 'sheet 96 0 ground.png', 'tile auto 0 1 1 Earth', 'tile auto 16 1 1 Rock'] + rows) + '\n')
def floor_at(x, below=99):                             # the highest ground under this height
    for y in range(min(H - 2, below), -1, -1):
        if g[y, int(x)] and not g[y + 1, int(x)]: return y + 1
    return 0

s = Scene()
def pic(name, layer='Main', order=0, **k): return dict(picture=name, layer=layer, order=order, **k)
def prop(what, x, y, layer='Main', order=-5, name=None, **k):
    parts = {a: k.pop(a) for a in list(k) if isinstance(k[a], dict)}; sprite = {a: k.pop(a) for a in ('color', 'flip_x', 'alpha', 'glow', 'light') if a in k}
    return s.add(name or what.title(), x=x, y=y, sprite=pic('props.frames', layer, order, part=what, **sprite), **k, **parts)
def far(high, pixels, size, follow):                   # its place, so that its lower edge lies on that of the view when the camera is lowest (y 7)
    return dict(y=(1 + size / pixels * high / 2 - 7 * follow) / (1 - follow), sx=high, sy=high)
def background(add):
    add('Sky', sprite=pic('sky.png', 'Sky', pixels=40.0, light='none'), parallax=dict(move_x=0.97, move_y=0.95), **far(1.2, 40.0, 768, .95))
    add('Far Trees', sprite=pic('trees_far.png', 'Far', 0, pixels=46.0, light='mood only', glow=0.62), parallax=dict(move_x=0.82, move_y=0.95), **far(1, 46.0, 768, .95))
    add('Mist', sprite=pic('mist.png', 'Far', 1, pixels=34.0, alpha=0.55, light='mood only', glow=0.7), parallax=dict(move_x=0.74, move_y=0.9, drift_x=0.35), **far(1, 34.0, 256, .9))
    add('Trees', sprite=pic('trees_mid.png', 'Far', 2, pixels=46.0, light='mood only', glow=0.6), parallax=dict(move_x=0.62, move_y=0.93), **far(1, 46.0, 768, .93))
    add('Low Mist', sprite=pic('mist.png', 'Near', 0, pixels=30.0, alpha=0.4, light='mood only', glow=0.7), parallax=dict(move_x=0.5, move_y=0.85, drift_x=-0.5), **far(.9, 30.0, 256, .85))
    add('Near Trees', sprite=pic('trees_near.png', 'Near', 1, pixels=46.0, light='mood only', glow=0.45), parallax=dict(move_x=0.36, move_y=0.9), **far(1, 46.0, 768, .9))
s.add('Main Camera', 'camera', 8, 10, 10, look='flat', sx=1, sy=12, sz=1, camera_2d=dict(limits='Room Wood', offset=(0, 1.4, 0), look_ahead=1.8, softness_x=0.12, softness_y=0.22))
s.add('Mood', mood_2d=dict(color=(0.55, 0.72, 0.8), strength=0.62))
background(s.add)
s.add('Player', x=7, y=8, sprite=pic('pip.frames', order=20), sprite_animation={}, physics_body={}, collider_2d=dict(shape='capsule', width=0.62, height=1.25), platformer_2d=dict(jump_sound='hop.wav', dash_sound='whoosh.wav'), sprite_states={}, hero={}, trail_2d=dict(color=(0.6, 1, 0.9), width=0.9, seconds=0.25, offset_y=0.65, alpha=0.4, order=10, at_start=False), lamp_2d=dict(color=(0.75, 0.95, 0.85), strength=0.55, reach=4.5, shadows=False))
s.add('Ground', 'hollow.tiles', W / 2, H / 2, 0, sx=W, sy=H, tile_collider={}, light_blocker={}, flat_layer=dict(order=0, normal_map='ground_n.png'))
s.add('Cave Wall', x=80.5, y=9.5, sprite=pic('cave_wall.png', 'Near', 5, pixels=64.0, repeat_x=15.0, repeat_y=7.0, normal_map='cave_wall_n.png'))
for x, f in ((57, False), (104, True)): s.add('Cave Mouth', x=x, y=9.5, sprite=pic('cave_mouth.png', 'Near', 5, pixels=64.0, repeat_y=7.0, flip_x=f, normal_map='cave_mouth_n.png'))
for name, x0, x1, y0, y1 in (('Room Wood', 1, 57, 2, 20), ('Room Cave', 57, 104, 1, 18), ('Room Heights', 104, 146, 1, 36), ('Room Grotto', 146, 185, 2, 26), ('Room Bramble', 185, 211, 4, 20)):
    s.add(name, x=(x0 + x1) / 2, y=(y0 + y1) / 2, sx=x1 - x0, sy=y1 - y0, room={})
s.add('Song', music=dict(sound_name='hollow.wav', loud=0.5)); s.add('Bramble Song', music=dict(sound_name='bramble.wav', loud=0.55, playing=False, fade_seconds=1.0)); s.add('Pause', pause_menu={})
s.add('Cave Dark', x=81, y=9, sx=50, sy=24, dark_area=dict(darkness=0.74, soft=5.0)); s.add('Grotto Dark', x=165, y=6, sx=36, sy=14, dark_area=dict(darkness=0.45, soft=6.0))
def lantern(x, y): i = s.add('Lantern', x=x, y=y, sprite=pic('props.frames', order=-4, part='lantern'), lantern={}); s.add('Flame', x=x + 0.38, y=y + 1.15, parent=i, lamp_2d=dict(color=(1, 0.75, 0.4), reach=7.0, strength=1.5, haze=0.22, flicker=0.25, at_start=False))
def glow(x, y=None, reach=5.0, k=1.0): y = floor_at(x) if y is None else y; prop('glow mushrooms', x, y, glow=0.9, order=-6, lamp_2d=dict(color=(0.3, 0.95, 0.9), reach=reach, strength=k, haze=0.14)); 
def crystal(x, y): prop('crystals', x, y, glow=0.75, order=-7, lamp_2d=dict(color=(0.35, 0.65, 1), reach=4.5, strength=0.9, haze=0.1))
def log(x, y, w=3.0, name='Log', **parts): s.add(name, x=x, y=y, sprite=pic('log.png', order=-2, pixels=96.0, normal_map='log_n.png'), collider_2d=dict(width=w - 0.3, height=0.4, center=(0, 0.2, 0), one_way=True), **parts)
def thorns(x0, x1, y):
    w = x1 - x0; s.add('Thorns', x=(x0 + x1) / 2, y=y + 0.35, sx=w, sy=0.7, thorns={})
    for i in range(int(w / 1.5) + 1): prop('thorns', min(x0 + 0.8 + i * 1.5, x1 - 0.8), y - 0.05, order=-1, name='Thorn Bush')
def seeds(*list):
    for x, y in list: s.add('Seed', x=x, y=y, sprite=pic('small.frames', order=5, part='seed', glow=1.1), sprite_animation=dict(play='turn', any_start=True), seed={})
def snail(x, reach=3.0, below=99): s.add('Snail', x=x, y=floor_at(x, below), sprite=pic('snail.frames', order=8), sprite_animation=dict(any_start=True), snail=dict(reach=reach))
def moth(x, y): s.add('Moth', x=x, y=y, sprite=pic('moth.frames', order=9, glow=0.35), sprite_animation=dict(any_start=True), moth={})
def spitter(x, below=99): s.add('Spitter', x=x, y=floor_at(x, below), sprite=pic('spitter.frames', order=7), sprite_animation={}, spitter={})
def bouncer(x, y): s.add('Bouncer', x=x, y=y, sprite=pic('bouncer.frames', order=6), sprite_animation={}, bouncer={})
def hint(x, y, words): prop('sign', x, y, order=-6, hint=dict(words=words))

# 1 the edge of the wood
hint(9.5, 8, 'Run with A and D, jump with Space'); seeds((12, 9), (15.5, 11), (17.5, 11), (19.5, 11), (22.4, 12.3), (23.5, 12.7), (24.6, 12.3)); thorns(21, 26, 4); hint(28, 8, 'Jump on whoever is in your way')
snail(33.5, 3.2); log(32, 11); seeds((31, 12), (32, 12), (33, 12), (36.5, 9), (41, 12), (43, 12), (46, 12.8), (48, 12.8)); thorns(45, 49, 5); lantern(52, 9); glow(55.5)
# 2 the dark cave
glow(61.5, 8); crystal(65.8, 8); snail(63.5, 2.6, 12); seeds((60, 9), (66.5, 9), (70, 6), (72, 6)); glow(71, 5, 5.5); s.add('Wind Leaf', x=76, y=6.4, sprite=pic('props.frames', part='leaf', order=5, glow=1.1), wind_leaf={}, lamp_2d=dict(color=(0.5, 1, 0.9), reach=5.5, strength=1.3, haze=0.35))
crystal(80.6, 5); thorns(82, 89, 1); seeds((83.8, 8.2), (85.5, 8.5), (87.2, 8.2)); glow(85.5, 1, 4.5, .7); glow(92.2, 6); spitter(100, 12); seeds((94, 7), (96.5, 10.5), (97.5, 10.5)); lantern(102.6, 6)
# 3 mushroom heights
hint(107.5, 6, 'The mushroom is soft'); bouncer(112, 6); seeds((112, 11), (112, 13), (112, 15), (117, 16), (119, 16)); glow(116.3, 15); thorns(122, 131, 3)
log(123.6, 14.4, name='Drifting Log', log_lift=dict(way_x=5.6, secs=3.0)); moth(127.5, 18); seeds((125, 16.4), (127.5, 16.8), (130, 16.4)); lantern(134.3, 15); hint(135.8, 15, 'Hold on to a wall, and jump off it')
seeds((135, 19.5), (133.9, 21.5), (136, 23.5), (140, 26), (142, 26), (144, 26)); glow(139, 25); crystal(143.2, 25)
# 4 the grotto
seeds((147.6, 20), (147.6, 17), (147.6, 14)); glow(149.8, 9); s.add('Pond', x=155.5, y=7.1, sx=9, sy=2.2, water_2d=dict(order=5), collider_2d=dict(trigger=True)); log(153.2, 10.1); log(157.4, 12); seeds((153.2, 11.2), (157.4, 13.1), (155.5, 14.4)); crystal(154.3, 6); glow(158.5, 6, 4.0); moth(156, 14.5)
lantern(161.2, 9); spitter(164.8); seeds((162, 10), (166, 11.8)); s.add('Deep Pond', x=172, y=4.2, sx=10, sy=2.4, water_2d=dict(order=5)); thorns(167, 177, 3)
log(169.2, 8.2, name='Rising Log', log_lift=dict(way_x=0.0, way_y=2.6, secs=2.6)); log(174, 8.2, name='Rising Log 2', log_lift=dict(way_x=0.0, way_y=2.6, secs=2.6, begin=0.6)); seeds((169.2, 12.4), (171.6, 13), (174, 12.4)); moth(172, 15.5); lantern(180, 9); glow(183, 9)
# 5 Old Bramble
s.add('Gate In', x=186.2, y=11.4, sprite=pic('gate.png', order=12, pixels=96.0, normal_map='gate_n.png'), collider_2d=dict(width=1.4, height=5.0), gate={})
s.add('Old Bramble', x=197.5, y=9, sprite=pic('toad.frames', order=10), sprite_animation=dict(play='sleep'), toad={})
i = s.add('Bloom', x=205.6, y=9, sprite=pic('bloom.frames', order=4, glow=0.5), sprite_animation=dict(play='asleep'), bloom={}); s.add('Bloom Light', x=205.6, y=11.2, parent=i, lamp_2d=dict(color=(1, 0.75, 0.85), reach=16.0, strength=0.7, haze=0.16, at_start=False)); s.add('Bud Light', x=205.6, y=10.8, parent=i, lamp_2d=dict(color=(0.5, 0.75, 1), reach=4.0, strength=0.8, haze=0.15))
s.add('Gate Out', x=203, y=11.4, sprite=pic('gate.png', order=12, pixels=96.0, normal_map='gate_n.png'), collider_2d=dict(width=1.4, height=5.0), gate=dict(shut=True))
for x, y in ((190, 15), (200, 15.5)): s.add('Hanging Lamp', x=x, y=y, lamp_2d=dict(color=(1, 0.8, 0.5), reach=8.5, strength=1.0, haze=0.18, flicker=0.15), sprite=pic('small.frames', order=5, part='spark', glow=1.6, color=(1, 0.85, 0.5)))
# moonlight that falls between the trees
for x, y, a in ((17, 21, 14), (35, 21, -10), (50, 21, 12), (112, 34, 10), (141, 36, -12), (163, 25, 8)): s.add('Moonlight', x=x, y=y, rz=a, lamp_2d=dict(color=(0.6, 0.95, 0.9), reach=17.0, angle=26.0, edge=14.0, strength=0.85, haze=0.28, soft=0.7))
for x, y in ((20, 11), (43, 13), (118, 18), (155, 12), (180, 12), (197, 13)): s.add('Fireflies', x=x, y=y, particle_effect=dict(effect='fireflies'), flat_layer=dict(layer='Front'))
# plants, wherever the ground is open above
busy = [9.5, 28, 52, 102.6, 107.5, 112, 134.3, 135.8, 161.2, 180]
for x in range(4, 208):
    for y in range(1, H - 1):
        if not g[y - 1, x] or g[y, x]: continue
        if (21 <= x < 26) or (45 <= x < 49) or (82 <= x < 89) or (122 <= x < 131) or (167 <= x < 177): continue
        rock = g[y - 1, x] == 2; where = x + r.uniform(.2, .8); k = r.uniform(.7, 1.15); f = bool(r.integers(0, 2)); q = r.uniform()
        edge = not g[y - 1, max(x - 1, 0)] or not g[y - 1, min(x + 1, W - 1)]
        if q < .8: prop('grass blue' if rock else 'grass', x + .5 if edge else where, y - .06, 'Main', [-8, 25][r.uniform() < .3], sx=k * (.55 if edge else .9), sy=k, flip_x=f)
        if edge or min(abs(where - b) for b in busy) < 1.0: continue
        if q > .62 and not rock: prop('fern', where, y - .06, 'Main', -9, sx=k, sy=k, flip_x=f)
        elif q < .12 and not rock: prop('flowers', where, y - .04, 'Main', -7, sx=k * .9, sy=k * .9, flip_x=f)
        elif q < .2 and not rock: prop('mushrooms', where, y - .04, 'Main', -7, sx=k * .7, sy=k * .7, flip_x=f)
        elif q > .95 and not rock: prop('stump', where, y - .05, 'Main', -10, sx=k, sy=k)
for x in range(56, 186, 1):                            # and vines below the roofs
    for y in range(4, H):
        if g[y, x] and not g[y - 1, x] and r.uniform() < .3: prop('vines', x + .5, y + .08, 'Main', -8, sx=.9, sy=r.uniform(.6, 1.3), flip_x=bool(r.integers(0, 2)))
s.save('hollow.scene')

# ---- the title ----
s = Scene(); s.add('Main Camera', 'camera', 0, 7, 10, look='flat', sx=1, sy=12, sz=1); s.add('Mood', mood_2d=dict(color=(0.6, 0.78, 0.85), strength=0.8)); background(s.add)
s.add('Ferns', y=1.6, sprite=pic('ferns.png', 'Over', 0, pixels=60.0, light='mood only'), parallax=dict(move_x=-0.35, move_y=0.0)); s.add('Song', music=dict(sound_name='hollow.wav', loud=0.5))
c = s.add('Stage', x=0, y=7, title={})
s.add('Pip', x=-6.6, y=2.4, parent=c, sx=1.9, sy=1.9, sprite=pic('pip.frames', order=20), sprite_animation=dict(play='run')); s.add('Fireflies', x=0, y=6, parent=c, particle_effect=dict(effect='fireflies'), flat_layer=dict(layer='Front'))
s.add('Lamp', x=-5.4, y=5.4, parent=c, lamp_2d=dict(color=(1, 0.8, 0.5), reach=7.0, strength=1.2, haze=0.2, flicker=0.2, shadows=False)); s.add('Screen', ui_screen=dict(screen='title')); s.save('main.scene')

# ---- screens ----
def screen(name, items, how='mouse'):
    out = ['arcade-screen\t1\t%s\t' % how]
    for i, (kind, title, parent, sets) in enumerate(items, 1): out += ['item\t%d\t%d\t%s\t%s\t1' % (i, parent, kind, title)] + ['%s\t%s' % (a, b) for a, b in sets.items()]
    open(T + '/screens/' + name + '.ui', 'w').write('\n'.join(out) + '\n')
button = lambda y, words, action, target='', color='0.16 0.42 0.36': dict(anchor='middle', y=y, w=300, h=62, comes='from below', words=words, color=color, shade=0.25, round=31, action=action, **(dict(target=target) if target else {}))
screen('title', [('text', 'Title', 0, dict(anchor='middle', y=-150, w=1200, h=130, comes='from above', words='Moss Hollow', letters=118, ink='0.93 1 0.8', clear=0)), ('text', 'Under', 0, dict(anchor='middle', y=-60, w=900, h=40, comes='fades in', words='Wake the heart of the old wood', letters=30, ink='0.7 0.9 0.85', clear=0)), ('button', 'Play', 0, button(60, 'Play', 'open scene', 'hollow')), ('button', 'Quit', 0, button(140, 'Quit', 'quit game', color='0.2 0.27 0.3'))])
screen('the_end', [('box', 'Veil', 0, dict(anchor='middle', y=-20, w=1240, h=460, comes='fades in', color='0.03 0.08 0.09', clear=0.72, round=40)), ('text', 'Title', 0, dict(anchor='middle', y=-170, w=1200, h=110, comes='from above', words='The Hollow Wakes', letters=88, ink='1 0.95 0.85', clear=0)), ('text', 'Seeds', 0, dict(anchor='middle', y=-85, w=900, h=40, comes='fades in', words='{found} light seeds, {naps} times asleep', letters=30, clear=0)), ('button', 'Again', 0, button(60, 'Play Again', 'start again')), ('button', 'Title Button', 0, button(140, 'Title', 'open scene', 'main', color='0.2 0.27 0.3'))])
import os; os.makedirs(T + '/prefabs', exist_ok=True)
q = Scene(); q.add('Burr', sprite=pic('small.frames', order=15, part='shot', glow=0.4), burr={}); open(T + '/prefabs/Burr.prefab', 'w').write('\n'.join(q.lines) + '\n')
open(T + '/project.txt', 'w').write('title\tMoss Hollow\nsmooth_pics\ttrue\nbloom\t0.35\n')
open(T + '/template.txt', 'w').write('name = Moss Hollow\nkind = 2D\norder = 3\ndescription = A complete 2D platformer: a misty wood, a dark cave, climbing, water and an old toad. With lamps, shadows, parallax and sprites.\n')
print(len(s.lines), 'title things')
