"""Puts Lantern Vale together: terrain, scenes, prefabs, tables, talks, screens. python3 level.py TEMPLATE_FOLDER"""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scenes, ground
from scenes import Scene, part
from ground import high, WATER
T = sys.argv[1]; scenes.MODELS = T + "/models"; rng = ground.rng
BOX = part("box_collider")
# What one bumps into, in metres: middle x y z above the foot of the model, then width, height, depth. The figures and walls have
# thousands of triangles, a Mesh Collider would take seconds to load.
BOXES = dict(inn=[(0, 1.5, 0, 6.9, 3, 5.1), (0, 4.2, 0, 7.5, 2.6, 5.7), (0, 6.3, 0, 7.5, 2, 2.8)], cottage=[(0, 1.4, 0, 5.3, 2.8, 4.1), (0, 3.6, 0, 5.3, 1.6, 2.2), (0, 3.0, 0, 5.9, .6, 4.7)],
    smithy=[(-1.9, 1.5, 0, 4.2, 3, 4.5), (1, 1.2, -1.25, 1.6, 2.4, 1.6), (2.9, .6, .6, .7, 1.1, .4), (0, 4, 0, 8, 1.6, 2.4), (0, 3.25, 0, 8.4, .6, 5.4)] + [(x, 1.5, z, .26, 3, .26) for x in (2.1, 4) for z in (-2.2, 2.2)],
    boathouse=[(0, -.15, .35, 4.8, .3, 5.1), (0, 1.1, -.1, 3.9, 2.2, 3), (0, 2.9, -.1, 3.9, 1.2, 1.5)], pier=[(0, -.15, 6, 1.95, .3, 12.2)], well=[(0, .45, 0, 1.7, .9, 1.7)], stall=[(0, .5, .45, 2.6, 1, .9)],
    gate=[(-2.7, 2.6, 0, 2.3, 5.2, 1.3), (2.7, 2.6, 0, 2.3, 5.2, 1.3)], bay=[(0, 3.1, 0, 4, 6.2, .8)], broken=[(0, 1, 0, 4, 2, .75)], column=[(0, 2.6, 0, .95, 5.2, .95), (0, .28, 0, 1.3, .56, 1.3)], stump=[(0, 1.1, 0, .95, 2.2, .95)],
    altar=[(0, .12, 0, 3.2, .24, 3.2), (0, .36, 0, 2.5, .24, 2.5), (0, .9, 0, 1.6, 1.7, 1.6)], rock1=[(0, .35, 0, 1.3, .75, 1.1)], rock2=[(0, .7, 0, 1.9, 1.6, 1.7)], rock3=[(0, 1.6, 0, 4.6, 3.6, 4)])


def solid(model):
    """The boxes of a model as components: places and sizes there are parts of its whole size."""
    (sx, sy, sz), (mx, my, mz) = scenes.size_of(model)
    return [part("box_collider", center=((x - mx) / sx, (y - my) / sy, (z - mz) / sz), size=(w / sx, h / sy, d / sz)) for x, y, z, w, h, d in BOXES[model]]


WARM, COLD = (1, 0.72, 0.43), (0.45, 0.72, 1)


def write(name, text):
    os.makedirs(os.path.dirname(T + "/" + name), exist_ok=True); open(T + "/" + name, "w").write(text)


def table(name, columns, rows):
    write("tables/%s.table" % name, "\n".join(["arcade-table\t1"] + ["column\t" + "\t".join(c) for c in columns] + ["row\t" + "\t".join(str(v) for v in r) for r in rows]) + "\n")


# ---- facts ----
W = lambda n, usual="": (n, "words", usual, "")
Nr = lambda n, usual="0": (n, "number", usual, "")
table("items", [W("name"), W("title"), ("picture", "picture", "", ""), W("about"), W("kind"), Nr("stack", "99"), Nr("weight"), Nr("price"), W("slot"), W("gives"), W("use"), ("prefab", "prefab", "", "")], [
    ("coin", "Copper", "coin.webp", "The smith counts it twice.", "money", 9999, 0, 0, "", "", "", "pouch"),
    ("tonic", "Rosehip Tonic", "tonic.webp", "Warms from the inside. Heals 50.", "drink", 20, 0, 12, "", "", "heal 50", "tonic"),
    ("amber", "Amber", "amber.webp", "What is left of a wickling. The smith can use it.", "thing", 99, 0, 6, "", "", "", "amber"),
    ("sword", "Lamplighter's Blade", "sword.webp", "Short and honest.", "weapon", 1, 0, 20, "hand", "strength +4", "", ""),
    ("dawn", "Dawnblade", "dawn.webp", "It hums when it is dark.", "weapon", 1, 0, 200, "hand", "strength +14", "", ""),
    ("vest", "Studded Vest", "vest.webp", "Odo swears it stops claws.", "clothes", 1, 0, 45, "body", "armor +40", "", ""),
    ("charm", "Swift Charm", "charm.webp", "A feather in a ring. One walks lighter.", "clothes", 1, 0, 30, "neck", "speed +12", "", ""),
    ("watch key", "Key of the Watch", "key.webp", "It belongs to the chest in the old watch.", "key", 1, 0, 0, "", "", "", "")])
table("shops", [W("name"), W("title"), ("sells", "items", "", ""), ("buys", "yes", "true", ""), Nr("pays", "0.5")], [("odo", "Odo's Forge", "tonic, vest 1, charm 1", "true", "1")])
table("drops", [W("name"), ("gives", "items", "", "")], [("wickling", "amber, coin 3-7, tonic 1 15%"), ("moth", "coin 4-8, amber 1 50%")])
table("abilities", [W("name"), W("title"), ("picture", "picture", "", ""), ("way", "choice", "near", "near,shot,around,self"), Nr("damage", "10"), W("kind"), Nr("reach", "2"), Nr("wait", "1"), ("effect", "row", "", "effects"), ("prefab", "prefab", "", ""), ("particles", "effect", "", ""), ("sound", "sound", "", ""), W("move"), Nr("warning")], [
    ("slash", "Slash", "sword.webp", "near", 12, "", 2.3, .5, "", "", "", "swing.wav", "slash", 0),
    ("smash", "Heavy Blow", "dawn.webp", "near", 30, "", 2.6, 3.0, "stunned", "", "", "heavy.wav", "smash", 0),
    ("flare", "Lantern Flare", "flare.webp", "around", 20, "light", 5.5, 9.0, "burning", "", "flare", "lamp.wav", "light", 0),
    ("claws", "Claws", "", "near", 8, "", 1.5, 1.5, "", "", "", "hiss.wav", "attack", .38),
    ("ash", "Ash", "", "shot", 9, "cold", 16, 2.4, "", "ash", "", "spit.wav", "attack", .35),
    ("sweep", "Sweep", "", "near", 15, "", 3.9, 2.4, "", "", "", "heavy.wav", "attack", .70),
    ("slam", "Slam", "", "around", 24, "", 4.4, 6.0, "slowed", "", "slam", "slam.wav", "slam", .92)])
table("effects", [W("name"), W("title"), ("picture", "picture", "", ""), Nr("seconds", "4"), Nr("hurts"), W("kind"), W("changes"), ("color", "color", "1,1,1", ""), ("particles", "effect", "", "")], [
    ("burning", "Burning", "", 3, 4, "light", "", "1,0.6,0.2", ""), ("stunned", "Stunned", "", 1.2, 0, "", "speed *0", "1,0.9,0.5", ""), ("slowed", "Chilled", "", 2.5, 0, "", "speed *0.6", "0.5,0.75,1", "")])
table("quests", [W("name"), W("title"), W("about"), ("after", "row", "", "quests"), ("reward", "items", "", ""), Nr("points"), ("next", "row", "", "quests"), ("tell", "object", "", "")], [
    ("lamps", "Four Dark Lanterns", "Every evening the lanterns of the village are lit. Tonight the matches will not catch, but your flint still sparks.", "", "coin 25, tonic 2", 40, "flame", ""),
    ("wicks", "Melted Trouble", "Wicklings creep out of the wood and lick up every light. Odo wants to see fewer of them.", "", "coin 30, tonic 1", 50, "", ""),
    ("watch", "The Old Watch", "Tam's grandmother kept watch in the east wood, and she kept something there in a chest.", "", "coin 20, tonic 1", 50, "", ""),
    ("flame", "The First Flame", "In the abbey under the cliff burns the First Flame, from which all lanterns of the vale were lit. The Snuffer has put it out.", "lamps", "", 100, "", "")])
table("goals", [W("name"), ("quest", "row", "", "quests"), Nr("stage", "1"), ("kind", "choice", "collect", "collect,defeat,talk,reach,signal"), W("what"), Nr("count", "1"), W("words"), ("where", "object", "", "")], [
    ("lamps 1", "lamps", 1, "signal", "lamp", 4, "Light the lanterns of the village", "Village Lantern"), ("lamps 2", "lamps", 2, "talk", "Maren", 1, "Tell Maren", "Maren"),
    ("wicks 1", "wicks", 1, "defeat", "Wickling", 4, "Put an end to the wicklings", "Wickling"), ("wicks 2", "wicks", 2, "talk", "Odo", 1, "Tell Odo", "Odo"),
    ("watch 1", "watch", 1, "collect", "dawn", 1, "Open the chest in the old watch", "Watch Chest"), ("watch 2", "watch", 2, "talk", "Tam", 1, "Show Tam what you found", "Tam"),
    ("flame 1", "flame", 1, "reach", "abbey", 1, "Go to the abbey under the cliff", "Abbey Gate"), ("flame 2", "flame", 2, "defeat", "The Snuffer", 1, "Defeat the Snuffer", "The Snuffer"),
    ("flame 3", "flame", 3, "signal", "first flame", 1, "Light the First Flame", "Altar"), ("flame 4", "flame", 4, "talk", "Maren", 1, "Bring the light home to Maren", "Maren")])
table("levels", [W("name"), W("title")], [("vale", "The Vale"), ("abbey", "The Abbey")])


# ---- talks: a small language for them. Every step: (name, kind, values, where to) ----
def talk(name, face, steps):
    ids = {s[0]: i + 2 for i, s in enumerate(steps)}; out = ["talk\t1", "node\t1\ttalk:start\t0\t0"]; flows = ["flow\t1\t0\t2"]
    for i, (n, kind, vals, *to) in enumerate(steps):
        if kind == "say": vals = ("", vals, face, "")
        if kind == "you": kind, vals = "say", ("You", vals, "lio.webp", "")
        if kind == "choices": to = [v[1] for v in vals]; vals = [x for v in vals for x in (v[0], v[2] if len(v) > 2 else "")]
        out.append("\t".join(["node", str(ids[n]), "talk:" + kind, str(200 + 220 * (i % 7)), str(140 * (i // 7))] + [str(v) for v in vals]))
        for k, goal in enumerate(to):
            if goal: flows.append("flow\t%d\t%d\t%d" % (ids[n], k, ids[goal]))
    write("talks/%s.talk" % name, "\n".join(out + flows) + "\n")


talk("maren", "maren.webp", [
    ("a", "if", ("done", "flame", 1), "end", "b"), ("b", "if", ("ready", "flame", 1), "home", "c"), ("c", "if", ("active", "flame", 1), "go", "d"),
    ("d", "if", ("ready", "lamps", 1), "lit", "e"), ("e", "if", ("active", "lamps", 1), "still", "hello"),
    ("hello", "say", "There you are, Lio. Look at that sunset, and not one lantern is burning. I have tried every match I own.", "hello2"),
    ("hello2", "say", "Your flint is older than the village. Would you try it? Four lanterns, before it is dark.", "ask"),
    ("ask", "choices", [("I'll light them.", "yes"), ("What puts them out?", "why"), ("Maybe later.", "later")]),
    ("why", "say", "Wicklings. Little things of wax, they drink light. My mother told me of them, and I never believed a word.", "ask"),
    ("later", "say", "Later it will be dark, dear."),
    ("yes", "quest", ("start", "lamps"), "yes2"), ("yes2", "say", "Bless you. Two stand at the square, one by the pines and one on the way to the lake. And take care, those things have claws."),
    ("still", "say", "Some of them are still dark. Go close and strike your flint."),
    ("lit", "say", "Oh, how they shine! But look, they flicker. They were all lit from the First Flame, up in the abbey. If they flicker, then it is dying.", "lit2"),
    ("lit2", "say", "They say somebody has moved in there. Somebody tall, with a bronze cap where a face should be. The Snuffer.", "lit3"),
    ("lit3", "choices", [("Then I will go there.", "brave"), ("Is there help?", "help")]),
    ("help", "say", "Odo sells what keeps claws away. And Tam's grandmother was with the watch, ask the boy about her chest.", "lit3"),
    ("brave", "say", "Follow the path north, through the wood, to the cliff. Come back, Lio. That is an order."),
    ("go", "say", "The abbey lies north, under the cliff. Is your blade sharp? Do you have tonics?"),
    ("home", "say", "I saw it! All at once every lantern in the vale stood bright and still. You have done it, Lio.", "home2"),
    ("home2", "say", "Listen: Tam is laughing down at the lake. I had forgotten how that sounds. Welcome home, lamplighter.", "home3"), ("home3", "signal", ("Vale", "the end", 1)),
    ("end", "say", "Sit with me for a while. Nobody has to light anything tonight.")])
talk("odo", "odo.webp", [
    ("a", "if", ("done", "wicks", 1), "old", "b"), ("b", "if", ("ready", "wicks", 1), "well", "c"), ("c", "if", ("active", "wicks", 1), "still", "hello"),
    ("hello", "say", "Mind the sparks. If you have come for the lanterns, I have none. If you have come for trouble, the wood is full of it.", "ask"),
    ("ask", "choices", [("What trouble?", "what"), ("Show me your goods.", "shop"), ("Good evening, Odo.", "bye")]),
    ("what", "say", "Wicklings! They licked my forge cold, twice. Melt four of them, and I pay you. Bring me the amber, I pay for that as well.", "deal"),
    ("deal", "choices", [("Consider them melted.", "yes"), ("Not today.", "bye")]),
    ("yes", "quest", ("start", "wicks"), "yes2"), ("yes2", "say", "Ha! Hit them when they have swung. And hold Shift when you have to run."),
    ("still", "say", "Still some about. I can hear them giggle.", "ask2"), ("ask2", "choices", [("Show me your goods.", "shop"), ("I am on my way.", "bye")]),
    ("well", "say", "Four puddles of wax on the path! That is what I call sweeping. Here, take this, you have earned it.", "ask2"),
    ("old", "say", "The forge holds its heat again. What do you need?", "ask2"),
    ("shop", "do", ("shop", "odo", 1)), ("bye", "say", "Keep your wick dry.")])
talk("tam", "tam.webp", [
    ("a", "if", ("done", "watch", 1), "old", "b"), ("b", "if", ("ready", "watch", 1), "well", "c"), ("c", "if", ("active", "watch", 1), "still", "hello"),
    ("hello", "say", "Shh. The fish come up when the sun goes down. They think it is falling in.", "ask"),
    ("ask", "choices", [("Your grandmother had a chest?", "gran"), ("Nice evening.", "bye")]),
    ("gran", "say", "In the old watch, east of the path through the wood. She said: when the lanterns fail, open it. But ash moths live there now.", "gran2"),
    ("gran2", "say", "I am not afraid of them! I only have to look after the boat. Here is the key.", "give"),
    ("give", "do", ("give", "watch key", 1), "start"), ("start", "quest", ("start", "watch"), "tip"), ("tip", "say", "They spit from far away. Get under them, or let your lantern flare, they hate that."),
    ("still", "say", "Turn right in the wood where the path bends. You will see the old stones."),
    ("well", "say", "She had a sword? My grandmother? ... It suits you. Keep it, and make her proud.", ),
    ("old", "say", "When I am big I will be with the watch, too."), ("bye", "say", "Shh.")])

# ---- how figures move ----
write("animations/hero.states", "\n".join(["first\tgo", "any\t40\t240", "param\tspeed\tspeed\t0", "param\trising\trising\t0", "param\tground\tground\t1", "param\tdie\tsignal\t0", "param\tstands_up\tsignal\t0", "param\ttalking\tswitch\t0",
    "state\tgo\t\t1\t40\t40", "mix\tspeed\t\tstand:0:0\twalk:1.55:0\trun:5:0\tdash:7.4:0", "state\tup\tjump\t1\t260\t0", "state\tdown\tfall\t1\t260\t80", "state\tdead\tdie\t1\t480\t40", "state\ttalk\ttalk\t1\t40\t160",
    "way\tgo\tup\t0.08\t0\tground off 0\trising > 1.5", "way\tgo\tdown\t0.2\t0\tground off 0\trising < -2.5", "way\tup\tdown\t0.25\t0\trising < 0.5", "way\tup\tgo\t0.12\t0\tground on 0\trising < 1", "way\tdown\tgo\t0.12\t0\tground on 0",
    "way\tgo\ttalk\t0.3\t0\ttalking on 0", "way\ttalk\tgo\t0.3\t0\ttalking off 0", "way\t*\tdead\t0.15\t0\tdie on 0", "way\tdead\tgo\t0.3\t0\tstands_up on 0"]) + "\n")
write("animations/villager.states", "\n".join(["first\tstand", "any\t40\t240", "param\ttalking\tswitch\t0", "state\tstand\tstand\t1\t40\t40", "state\ttalk\ttalk\t1\t240\t40", "way\tstand\ttalk\t0.3\t0\ttalking on 0", "way\ttalk\tstand\t0.4\t0\ttalking off 0"]) + "\n")


# ---- effects ----
def effect(name, *layers): write("effects/%s.fx" % name, "arcade-effect\t1\n" + "\n".join("layer\t%s\t1\n" % l.pop("name") + "\n".join("%s\t%s" % kv for kv in l.items()) for l in layers) + "\n")
effect("glowflies", dict(name="Fireflies", rate=7, life=7, shape="box", area="9 1.8 9", speed=.25, swirl=1.6, swirl_size=1.8, drag=1.1, size=.085, sizes="0 1 0.2 0.3 0.35 1 0.5 0.3 0.7 1 0.85 0.3 1 1", colors="0 1 0.85 0.35 1 0.8 0.95 0.3", strong=3.5, clear="0 0 0.1 1 0.25 0.15 0.4 1 0.55 0.15 0.7 1 0.85 0.15 0.93 1 1 0"))
effect("lake_mist", dict(name="Mist", rate=2.2, life=14, shape="box", area="44 0.3 32", speed=.15, push="0.35 0.01 0.1", picture="smoke", size=9, size_vary=.4, sizes="0 0.7 1 1.2", turned=1, spin=2, colors="0 0.86 0.70 0.62 1 0.62 0.60 0.72", clear="0 0 0.3 0.13 0.7 0.11 1 0", shine="no", lit=0))
effect("chimney", dict(name="Smoke", rate=3, life=5, shape="cone", area="0.1 0.1 0.1", angle=8, speed=.8, push="0.5 0.2 0.1", swirl=.4, picture="smoke", size=1.1, size_vary=.3, sizes="0 0.35 1 1.8", turned=1, spin=12, colors="0 0.62 0.52 0.50 1 0.50 0.46 0.55", clear="0 0 0.15 0.35 0.6 0.2 1 0", shine="no", lit=1))
effect("ember", dict(name="Glow", rate=5, life=1.6, shape="ball", area="0.1 0.1 0.1", speed=.25, push="0 0.35 0", swirl=.8, size=.03, colors="0 1 0.75 0.3 1 1 0.35 0.1", strong=4, clear="0 0 0.2 1 1 0"))
effect("flare", dict(name="Ring", rate=0, burst=1, life=.55, loop="no", time=.6, shape="point", speed=0, picture="ring", flat="yes", size=11, sizes="0 0.1 1 1", colors="0 1 0.8 0.4 1 1 0.45 0.15", strong=3, clear="0 0.9 1 0"), dict(name="Sparks", rate=0, burst=70, life=.9, loop="no", time=.6, shape="ball", area="0.4 0.4 0.4", speed=9, drag=3, swirl=2, size=.07, colors="0 1 0.9 0.5 1 1 0.4 0.1", strong=5, clear="0 1 1 0"))
effect("slam", dict(name="Ring", rate=0, burst=1, life=.6, loop="no", time=.7, shape="point", speed=0, picture="ring", flat="yes", size=9, sizes="0 0.15 1 1", colors="0 0.5 0.8 1 1 0.2 0.3 0.7", strong=2.5, clear="0 0.9 1 0"), dict(name="Dust", rate=0, burst=26, life=1.4, loop="no", time=.7, shape="ring", area="2 0.2 2", speed=2.6, drag=2, picture="smoke", size=1.6, sizes="0 0.5 1 1.5", turned=1, colors="0 0.45 0.46 0.55 1 0.3 0.3 0.4", clear="0 0.4 1 0", shine="no", lit=1))
effect("great_flame", dict(name="Flames", rate=60, life=1.2, shape="cone", area="0.55 0.3 0.55", angle=10, speed=2.4, swirl=2.2, swirl_size=.9, picture="flame", size=1.25, sizes="0 0.5 0.3 1 1 0.2", turned=1, spin=30, colors="0 1 0.85 0.45 0.5 1 0.5 0.15 1 0.7 0.15 0.05", strong=2.6, clear="0 0 0.12 0.9 1 0"), dict(name="Sparks", rate=22, life=2.4, shape="cone", area="0.5 0.3 0.5", angle=25, speed=3, swirl=2, size=.05, colors="0 1 0.9 0.5 1 1 0.4 0.1", strong=5, clear="0 1 1 0"))
effect("abbey_dust", dict(name="Dust", rate=16, life=9, shape="box", area="12 4 34", speed=.12, swirl=.5, swirl_size=2, size=.035, colors="0 0.65 0.8 1 1 0.5 0.65 1", strong=1.2, clear="0 0 0.3 0.7 0.7 0.7 1 0"))
effect("ash_trail", dict(name="Ash", rate=40, life=.6, shape="ball", area="0.08 0.08 0.08", speed=.3, size=.16, sizes="0 1 1 0", colors="0 0.55 0.85 1 1 0.2 0.35 0.9", strong=3, clear="0 0.9 1 0"))

# ---- what comes again and again ----
BODY = part("physics_body", stay_upright=True)


def foe(s, name, model, at, turn, size, lift, scale, parts, look=""):
    """A box nobody sees that walks, with the figure in it."""
    x, y, z = at; prefab = name.replace(" ", "")
    i = s.add(name, "empty", (x, y + size[1] / 2, z), turn, size, parts=[BODY, part("capsule_collider")] + parts)
    s.model(name + " Body", model, (x, y + lift, z), turn, scale, parent=i); return i


def wickling(s, at, turn=0, **mind):
    foe(s, "Wickling", "wickling", at, turn, (.62, 1.0, .62), 0, 1.0, [part("health", points=34, falls_for=2.2, show="bar above"), part("mind", **{**dict(does="wander", speed=1.2, fast=3.6, sees=13, flinches=True, calls=9, home_range=26), **mind}), part("stats", gives=14), part("abilities", list="claws", show_bar=False), part("loot", drops="wickling"), part("foe_sounds", hurt="hiss.wav", dies="melt.wav")])


def moth(s, at, turn=0, **mind):
    foe(s, "Ash Moth", "moth", at, turn, (.9, 2.1, .9), 1.35, 1.15, [part("health", points=26, falls_for=1.6, show="bar above"), part("mind", **{**dict(does="wander", speed=1.4, fast=3.4, sees=16, flinches=True, keeps_off=6, calls=8, home_range=24), **mind}), part("stats", gives=16), part("abilities", list="ash", show_bar=False), part("loot", drops="moth"), part("foe_sounds", hurt="flutter.wav", dies="melt.wav")])


def hero(s, at, turn):
    x, y, z = at; size = (.62, 1.72, .62)
    i = s.add("Player", "empty", (x, y + .86, z), turn, size, parts=[BODY, part("capsule_collider"), part("third_person", speed=4.6, run_speed=7.0, jump_power=8.0, turns="where it walks"),
        part("health", points=100, at_zero="load last save", falls_for=2.6, safe_seconds=.35), part("stats", growth="health +12, strength +2", next_level=70), part("abilities", list="slash, smash, flare", keys="left mouse, right mouse, q"),
        part("bag", slots=20, begins_with="coin 30, tonic 1", wears="sword"), part("saved", what="the whole scene", goes_along=True), part("animator", states="hero"), part("lamplighter"), part("fall_limit", below=-14.0)])
    b = s.model("Lio", "hero", (x, y, z), turn, parent=i, parts=[part("feet_on_ground"), part("look_with_head", target="Looked At", works=False)] + [part("movement_layer", movement=m, from_bone="spine", when="once", once_signal=g, speed=v) for m, g, v in (("slash", "slash", 1.25), ("smash", "smash", 1.25), ("light", "light", 1.2), ("hit", "hurt", 1.0))])
    for n, m in (("Blade", "sword"), ("Dawnblade", "dawn")): s.model(n, m, (x, y + 1, z), 0, parent=b, parts=[part("attach_to_bone", bone="hand.R", place="on the bone", shift=(0.0, .075, .015), turn=(-90.0, 0.0, 0.0))])
    s.add("Hip Lantern Light", "light", (x, y + 1.0, z), 0, (.20, 1.0, 1), (1, .84, .62), parent=i, parts=[part("light_settings", shadows=False)])
    s.add("Looked At", "empty", (x, y + 1.4, z - 5), 0)
    s.add("Camera", "camera", (x, y + 2.4, z + 5), (-10, turn, 0), (.82, 1, 1), parts=[part("camera_brain")])
    s.add("View", "empty", (x, y + 2.4, z + 4.6), 0, parts=[part("virtual_camera", body="orbit", offset=(.45, .95, 4.1), look_offset=(.2, .62, 0.0), damping=.12, mouse_speed=.11)])


def villager(s, name, model, talk_, at, turn, *more):
    x, y, z = at; i = s.add(name, "empty", (x, y + .86, z), turn, (.7, 1.72, .7), parts=[part("capsule_collider"), part("conversation", talk=talk_, reach=2.6, turns=True), part("animator", states="villager"), *more])
    s.model(name + " Body", model, (x, y, z), turn, parent=i, parts=[part("look_with_head", target="Player", higher=.62, most=75.0), part("feet_on_ground")])


def lamp(s, x, z, turn, name="Village Lantern", y=None):
    y = high(x, z) if y is None else y; a = math.radians(turn); fx, fz = x + .70 * math.cos(a), z - .70 * math.sin(a)
    i = s.model(name, "post", (x, y - .05, z), turn, parts=[part("box_collider", size=(.25, 1.0, .5), center=(-.32, 0.0, 0.0)), part("village_lamp", village=name == "Village Lantern")])
    s.model("Flame", "flame", (fx, y + 2.02, fz), 0, .8, parent=i); s.add("Lantern Light", "light", (fx, y + 2.2, fz), 0, (0, 1.8, 1), WARM, parent=i, parts=[part("light_settings", shadows=False, air=.35)])


def system(s, script, music):
    s.add("Pages", "empty", (0, 0, 0), parts=[part("game_pages"), part("autosave", minutes=4.0)])
    s.add(s.title, "empty", (0, 0, 0), parts=[part(script)])
    s.add("Music", "empty", (0, 0, 0), parts=[part("music", sound_name=music, loud=.5)])
    if s.title == "Abbey": s.add("Boss Music", "empty", (0, 0, 0), parts=[part("music", sound_name="snuffer.wav", loud=.65, fade_seconds=1.2, playing=False)])


# ---- the valley ----
def valley(s, lit):
    s.add("Terrain", "terrain.land", (0, ground.MID, 0), 0, (ground.SIZE, ground.TALL, ground.SIZE), (1, 1, 1), parts=[part("terrain_collider")])
    s.add("Lake", "box", (-36, WATER - 4, 6), 0, (82, 8, 62), (.10, .22, .26), "water")
    house = lambda n, x, z, t, k=1.0: s.model(n.capitalize(), n, (x, high(x, z) - (.05, .27)[n == "cottage"], z), t, k, parts=[*solid(n)])
    house("inn", 21, -7, 0); house("smithy", 35, 9, -90); house("cottage", 7.5, 0, 42); house("cottage", 33, 25, -145, 1.05); house("cottage", 9, 25, 140, .95)
    for x, y, z in ((23.3, 9.2, -8.2), (6.8, 6.6, .7)): s.add("Smoke", "empty", (x, y, z), parts=[part("particle_effect", effect="chimney")])
    s.model("Boathouse", "boathouse", (-6, WATER + .75, 21), 90, parts=[*solid("boathouse")]); s.model("Pier", "pier", (1.2, WATER + .75, 12), -90, parts=[*solid("pier")])
    s.model("Boat", "boat", (-7, WATER - .10, 8.8), 72); s.model("Boat", "boat", (-2.5, WATER - .05, 25), 15)
    s.model("Well", "well", (17.5, high(17.5, 9), 9), 25, parts=[*solid("well")]); s.model("Stall", "stall", (27.5, high(27.5, 1.5), 1.5), -28, parts=[*solid("stall")])
    s.model("Great Tree", "great_tree", (12.5, high(12.5, 11.5) - .1, 11.5), 20, 1.05, parts=[part("capsule_collider", radius=.07)])
    s.model("Shrine", "shrine", (24.5, high(24.5, 18.5) - .03, 18.5), 215, parts=[BOX, part("save_point", slot="vale", use_key="e", words="E  Rest", heals=True, reach=2.2)]); s.add("Shrine Light", "light", (24.2, high(24.5, 18.5) + 1.1, 18.1), 0, (.5, .8, 1), WARM, parts=[part("light_settings", shadows=False)])
    s.model("Signpost", "signpost", (12.6, high(12.6, -12), -12), 95)
    for m, x, z, t, k in (("barrel", 30.6, 14.6, 0, 1), ("barrel", 31.3, 15.2, 40, 1), ("crate", 30.2, 3.6, 12, .9), ("crate", 25.4, 3.4, 30, .7), ("barrel", 16.2, -3.6, 0, 1), ("barrel", 16.9, -3.9, 0, .9), ("crate", 2.6, 15.4, 15, .9), ("crate", 3.4, 15.7, 50, .7), ("barrel", 2.5, 8.8, 0, 1)): s.model(m.capitalize(), m, (x, high(x, z) - .02, z), t, k, parts=[BOX])
    for (ax, az), (bx, bz) in (((2, 29), (16, 36)), ((28, 34), (40, 28)), ((41, 17), (42, 0)), ((27, -13), (39, -6))):
        n = int(math.hypot(bx - ax, bz - az) / 2.15); t = -math.degrees(math.atan2(bz - az, bx - ax))
        for i in range(n): x, z = ax + (bx - ax) * (i + .5) / n, az + (bz - az) * (i + .5) / n; s.model("Fence", "fence", (x, high(x, z) - .05, z), t, parts=[BOX])
    for x, z, k in ((1.5, 6.5, 1), (.6, 4.6, 1.2), (1.4, 16.6, 1.1), (-1.5, 28.5, 1.2), (-4, 29.6, 1), (.2, 1.5, 1.1), (-1.8, -3, 1.2), (-6, -8, 1.1), (.6, 24, .9)): s.model("Reeds", "reeds", (x, min(high(x, z), WATER) + .35, z), x * 40, k)
    for m, x, z, t, k in (("rock1", -.5, 8.6, 0, 1), ("rock2", 43, 12, 40, 1.2), ("rock1", 15.6, -13.5, 80, 1.2), ("rock2", 3.2, -26, 10, 1.1), ("rock1", 12.7, -27.5, 0, 1.3), ("rock2", 14, -40, 200, 1.3), ("rock3", -9, -60, 30, 1.0), ("rock3", 11.5, -61, 200, 1.05), ("rock2", -5, -54, 90, 1.3), ("rock3", 47, -44, 90, .8), ("rock2", 27, -46.5, 0, 1.2), ("rock2", -3.5, -11, 20, 1)): s.model("Rock", m, (x, high(x, z) - .15 * k, z), t, k, parts=[*solid(m)])
    s.model("Gate", "gate", (1, 4.5 - .1, -61.6), 0, 1.05, parts=[*solid("gate")]); s.add("Darkness", "box", (1, 4.5 + 2.6, -62.5), 0, (4.2, 5.6, .3), (.012, .014, .03))
    for x, t in ((-4.4, 20), (6.4, -30)): s.model("Column", "stump", (x, high(x, -56) - .1, -56), t, parts=[BOX])
    # the old watch
    for m, x, z, t in (("broken", 35, -46.0, 0), ("broken", 40.2, -41.5, -90), ("broken", 31.0, -45.0, 25), ("stump", 38.8, -36.8, 0), ("stump", 31.6, -37.6, 50), ("bay", 39.6, -45.8, -45)): s.model("Old Watch", m, (x, high(x, z) - .15, z), t, parts=[*solid(m)])
    s.model("Watch Chest", "chest", (36.2, high(36.2, -43.6), -43.6), 12, 1.1, parts=[BOX, part("chest", title="Chest of the Watch", holds="dawn 1, tonic 2, amber 3", needs="watch key", reach=2.2)])
    s.model("Candles", "candles", (34.9, high(34.9, -43.9), -43.9)); s.add("Candle Light", "light", (34.9, high(34.9, -43.9) + .8, -43.8), 0, (.6, .9, 1), WARM, parts=[part("light_settings", shadows=False), part("flicker", strength=.18)])
    for x, z, t in ((15.0, 4.6, 200), (25.2, 11.8, 160), (18.6, 21.5, 90), (6.4, 15.8, 0)): lamp(s, x, z, t)
    for x, z, t in ((13.2, -10.0, 180), (6.0, -34.0, 0), (5.6, -50.5, 150)): lamp(s, x, z, t, "Old Lantern")
    for x, z in ((3, 18), (28, 30), (8, -20), (6, -44), (34, -40), (-3, -10)): s.add("Fireflies", "empty", (x, high(x, z) + 1.1, z), parts=[part("particle_effect", effect="glowflies")])
    s.add("Mist", "empty", (-28, WATER + .5, 6), parts=[part("particle_effect", effect="lake_mist")])
    s.add("Shore", "empty", (-4, 0, 10), parts=[part("sound_source", sound_name="shore.wav", loud=.7, reach=26)]); s.add("Evening", "empty", (15, 3, -20), parts=[part("sound_source", sound_name="evening.wav", loud=.45, reach=120, walls_dampen=False)])


DUSK = (-97, 8, 1.45, .62, .46, .54, .60, .0046, 22, .35)
s = Scene(DUSK[0], DUSK[1], DUSK[2], DUSK[3:6], *DUSK[6:]); s.title = "Vale"
valley(s, False); hero(s, (22.6, high(22.6, 33), 33), 12); system(s, "vale_story", "vale.wav")
villager(s, "Maren", "elder", "maren", (20.6, high(20.6, 13.6), 13.6), 180); villager(s, "Odo", "smith", "odo", (31.0, high(31.0, 8.0), 8.0), 90); villager(s, "Tam", "fisher", "tam", (-6.4, WATER + .75, 12.2), -90)
for x, z in ((8, -21), (4.5, -28), (12, -31), (8, -41), (3, -45), (-1.5, -36)): wickling(s, (x, high(x, z) + .05, z), rng.uniform(0, 360))
for x, z in ((33, -37), (37.5, -39.5), (35, -42)): moth(s, (x, high(x, z) + .05, z), rng.uniform(0, 360))
for x in (-.9, 2.9): s.model("Candles", "candles", (x, high(x, -60.9) - .03, -60.9), x * 40, 1.3)
s.add("Gate Light", "light", (1, high(1, -60.6) + 1.3, -60.4), 0, (.9, 1.5, 1), WARM, parts=[part("light_settings", shadows=False), part("flicker", strength=.15)])
s.add("Abbey Gate", "empty", (1, high(1, -59) + 1, -59.5), parts=[part("quest_place", place="abbey", radius=4.5), part("way_in", to="abbey", quest="flame", place_x=1.0)])
s.write(T + "/vale.scene")

# ---- the title: the same valley, seen from the lake ----
s = Scene(DUSK[0], DUSK[1], DUSK[2], DUSK[3:6], *DUSK[6:]); s.title = "Title"
valley(s, True); s.add("Camera", "camera", (-27, 1.9, 15), (1, -76, 0), (.80, 1, 1), parts=[part("title_view")])
s.add("Menu", "empty", (0, 0, 0), parts=[part("ui_screen", screen="title")]); s.add("Music", "empty", (0, 0, 0), parts=[part("music", sound_name="vale.wav", loud=.5)])
s.write(T + "/main.scene")

# ---- the abbey, open to the night ----
s = Scene(35, 38, .60, (.06, .085, .17), .62, .016, 22, .4); s.title = "Abbey"
s.add("Earth", "box", (0, -.62, -10), 0, (160, 1, 160), (.05, .06, .07), "stone")
for i in range(-1, 2):
    for k in range(9): s.model("Floor", "slabs", (i * 4, 0, 18 - k * 4), 90 * ((i * 7 + k * 3) % 4))
for i in range(-3, 4):
    for k in range(5): s.model("Floor", "slabs", (i * 4, 0, -18 - k * 4), 90 * ((i * 5 + k * 3) % 4))
s.add("Ground", "empty", (0, -.5, -10), 0, (60, 1, 80), parts=[BOX])
for k in range(9):
    for e in (-1, 1): s.model("Wall", "broken" if (k, e) in ((3, 1), (6, -1)) else "bay", (e * 6.3, 0, 18 - k * 4), 90 * e, parts=[*solid("broken")])
for k in range(5):
    for e in (-1, 1): s.model("Wall", "bay" if (k + e) % 3 else "broken", (e * 14.3, 0, -18 - k * 4), 90 * e, parts=[*solid("bay")])
for i in range(7): s.model("Wall", "bay", (-12 + 4 * i, 0, -36.3), 0, 1.12 if i in (2, 3, 4) else 1.0, parts=[*solid("bay")])
for e in (-1, 1):
    for i in range(2): s.model("Wall", "bay" if i else "broken", (e * (8.4 + 4 * i), 0, -15.8), 180, parts=[*solid("bay")])
    for z in (12, 4, -4, -12): s.model("Column", "stump" if (z, e) in ((4, -1), (-12, 1)) else "column", (e * 4.4, 0, z), 45 * e, parts=[*solid("stump")])
    for z in (-20, -31): s.model("Column", "column" if z == -31 or e == 1 else "stump", (e * 9.5, 0, z), 0, parts=[*solid("column")])
s.model("Entrance", "gate", (0, -.05, 20.6), 0, 1.05, parts=[*solid("gate")]); s.add("Darkness", "box", (0, 2.6, 21.9), 0, (4.2, 5.6, .3), (.012, .014, .03), parts=[BOX]); s.add("Way Out", "empty", (0, 1, 19.4), parts=[part("way_in", to="vale", quest="", place_x=0.0)])
s.model("Altar", "altar", (0, 0, -31), 0, 1.0, parts=[*solid("altar"), part("first_flame")]); s.add("Great Flame", "empty", (0, 1.75, -31), parts=[part("particle_effect", effect="great_flame", by_itself=False)]); s.add("Flame Light", "light", (0, 3.0, -30.6), 0, (0, 4.0, 1), WARM, parts=[part("light_settings", size=.3, air=.4)])
s.model("Shrine", "shrine", (3.4, 0, 15.5), -120, parts=[BOX, part("save_point", slot="abbey", use_key="e", words="E  Rest", heals=True, reach=2.2)]); s.add("Shrine Light", "light", (3.0, 1.1, 15.3), 0, (.55, .9, 1), WARM, parts=[part("light_settings", shadows=False)])
for x, z in ((-4.9, 8), (4.9, 0), (-4.9, -8), (5.0, -16.8), (-12.4, -18), (12.4, -26), (-12.6, -33), (2.6, -29.2), (-2.6, -29.2)):
    s.model("Candles", "candles", (x, 0, z), x * 50, 1.2); s.add("Candle Light", "light", (x * .97, .9, z), 0, (.75, 1.25, 1), WARM, parts=[part("light_settings", shadows=False, air=1.5), part("flicker", strength=.15)])
for m, x, z, t in (("rock1", -2.8, -5, 0), ("rock1", 11, -21, 60), ("rock2", -11.5, -27, 20), ("rock1", 4.0, -9.5, 120)): s.model("Rubble", m, (x, -.15, z), t, .8, parts=[*solid(m)])
s.add("Dust", "empty", (0, 2.6, -8), parts=[part("particle_effect", effect="abbey_dust")]); s.add("Wind", "empty", (0, 4, -10), parts=[part("sound_source", sound_name="hollow_wind.wav", loud=.6, reach=80, walls_dampen=False)])
hero(s, (0, 0, 16.2), 0); system(s, "abbey_story", "abbey.wav")
for x, z in ((-1.5, 3), (1.8, 1), (.5, -7)): wickling(s, (x, .05, z), 180, does="stand", sees=11)
for x, z in ((2, -10.5), (-2, -12)): moth(s, (x, .05, z), 180, does="stand", sees=12)
foe(s, "The Snuffer", "snuffer", (0, .05, -25.5), 180, (1.5, 3.4, 1.5), 0, 1.72, [part("health", points=560, falls_for=6.0), part("mind", does="stand", speed=1.5, fast=2.9, sees=13, view_angle=360.0, calls=0, home_range=0, signs=False, tell="Abbey", send_signal="boss"), part("stats", gives=150, armor=10), part("abilities", list="slam, sweep", show_bar=False), part("snuffer")])
s.write(T + "/abbey.scene")

# ---- prefabs ----
for name, make in (("Wickling", lambda q: wickling(q, (0, 0, 0))), ("Ash Moth", lambda q: moth(q, (0, 0, 0)))): q = Scene(0, 0, 0, (0, 0, 0), 0, 0); make(q); write("prefabs/%s.prefab" % name, "\n".join(q.rows[1:]) + "\n")
q = Scene(0, 0, 0, (0, 0, 0), 0, 0); i = q.add("ash", "ball", (0, 0, 0), 0, (.17, .17, .17), (.45, .75, 1), glow=6, parts=[part("ability_shot", speed=9.0), part("particle_effect", effect="ash_trail")]); q.add("Ash Light", "light", (0, 0, 0), 0, (.6, .6, 1), COLD, parent=i, parts=[part("light_settings", shadows=False)]); write("prefabs/ash.prefab", "\n".join(q.rows[1:]) + "\n")

for name, title in (("pouch", "Copper"), ("tonic", "Rosehip Tonic"), ("amber", "Amber")):
    q = Scene(0, 0, 0, (0, 0, 0), 0, 0); i = q.model(title, "loot_" + name, (0, 0, 0), 0, 1.0, parts=[part("item", item_name="coin" if name == "pouch" else name, take_key=""), part("physics_body", stay_upright=True), part("ball_collider")])
    q.add("Shine", "light", (0, .3, 0), 0, (.22, .35, 1), WARM, parent=i, parts=[part("light_settings", shadows=False)]); write("prefabs/%s.prefab" % name, "\n".join(q.rows[1:]) + "\n")


# ---- screens ----
def screen(name, flags, *items):
    out = ["arcade-screen\t1" + "".join("\t" + f for f in flags)]
    for i, (kind, title, vals) in enumerate(items):
        if kind == "text": vals = dict({k.replace("color", "ink"): v for k, v in vals.items()}, clear=0)
        out += ["item\t%d\t0\t%s\t%s\t1" % (i + 1, kind, title)] + ["%s\t%s" % kv for kv in vals.items()]
    write("screens/%s.ui" % name, "\n".join(out) + "\n")


button = lambda words, y, action, target="", when="", col="0.10 0.11 0.17": ("button", words.split(":")[0], dict(x=70, y=y, w=330, h=54, words=words, letters=23, color=col, clear=.88, shade=.2, round=10, action=action, target=target, when=when, comes="from the left"))
screen("title", ("mouse",), ("image", "Side", dict(stretch="height", x=0, y=0, w=900, round=0, picture="shade.webp", color="0.05 0.04 0.09", comes="fades in")),
       ("text", "Title", dict(x=70, y=80, w=700, h=84, words="Lantern Vale", letters=70, align="left", color="1 0.86 0.62", comes="from the left")), ("text", "Under", dict(x=74, y=160, w=600, h=34, words="Somebody is putting out the lights.", letters=22, align="left", color="0.86 0.78 0.80", comes="from the left")),
       button("Continue", 250, "load game", "", "saved_games", "0.55 0.30 0.13"), button("New Game", 316, "new game", "vale", "", "0.42 0.23 0.12"), button("Saved Games", 382, "open page", "saves"), button("Quit", 448, "quit game"),
       ("text", "Keys", dict(anchor="bottom left", x=74, y=30, w=1000, h=30, words="WASD walk   Shift run   Space jump   Mouse left, right, Q fight   E talk   I bag   J quests", letters=17, align="left", color="0.80 0.74 0.78")))
screen("the_end", ("mouse", "pause"), ("panel", "Night", dict(stretch="both", x=0, y=0, round=0, color="0.05 0.03 0.07", clear=.62, comes="fades in")), ("text", "Title", dict(anchor="middle", y=-130, w=1000, h=90, words="The Vale Is Bright Again", letters=66, color="1 0.86 0.62", comes="from above")),
       ("text", "Words", dict(anchor="middle", y=-50, w=900, h=40, words="Thank you for playing. You reached level {Player.stats.level}.", letters=24, color="0.92 0.86 0.86", comes="fades in")),
       ("button", "Stay", dict(anchor="middle", y=40, w=330, h=56, words="Stay for a While", letters=24, color="0.42 0.23 0.12", shade=.2, round=10, action="close", comes="from below")), ("button", "Title Screen", dict(anchor="middle", y=108, w=330, h=56, words="Title Screen", letters=24, color="0.10 0.11 0.17", shade=.2, round=10, action="open scene", target="main", comes="from below")))
screen("page-conversation", ("mouse",), ("page", "conversation", dict(anchor="bottom", y=34, w=900, h=230, page="conversation", fill="1 0.80 0.48", color="0.07 0.05 0.10", clear=.90, round=14, comes="from below")))
screen("pause", ("mouse", "pause"), ("panel", "Night", dict(stretch="both", x=0, y=0, round=0, color="0.05 0.03 0.07", clear=.55, comes="fades in")), *[("button", w, dict(anchor="middle", y=-70 + 66 * i, w=330, h=54, words=w, letters=23, color="0.42 0.23 0.12" if i == 0 else "0.10 0.11 0.17", shade=.2, round=10, action=a, target=t, comes="from below")) for i, (w, a, t) in enumerate((("Go On", "close", ""), ("Saved Games", "open page", "saves"), ("Title Screen", "open scene", "main"), ("Quit", "quit game", "")))])

SET = dict(title="Lantern Vale", graphics="modern", shading="real", shadow_kind="real", sun_parts=2, shadow_reach=42, msaa=2, air_steps=18, nav_cell=.35, ao_strong=.8, ao_reach=.8, max_lights=16, lamp_pictures=6, lamp_renew=2, air_light=.10, air_sun=1.2, air_forward=.45, air_far=60, air_color="1,0.66,0.44", fog_ground=.05, fog_height=2.4,
           clouds=.42, cloud_size=1.5, stars=.5, sun_size=1.4, sun_halo=1.3, exposure=1.08, eyes_adapt=.35, eyes_bright=1.5, land_grass_far=40, tree_far=60, view_far=320, water_waves=.7, water_clear=.35, win_width=1920, win_height=1080, fade_in=.8, esc_quits="false", moss=0, corners=.18, vibrance=.08)
write("project.txt", "\n".join("%s\t%s" % kv for kv in SET.items()) + "\n")
write("template.txt", "name = Lantern Vale\nkind = Adventure\norder = 4\ndescription = A small adventure at dusk with everything in it: own figures, talks, quests, fights, a shop, saved games, and the modern graphics.\n")
ground.write(T + "/models/terrain.land")
