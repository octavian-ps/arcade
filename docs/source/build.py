#!/usr/bin/env python3
"""Builds the manual: python3 docs/source/build.py          writes docs/*.html
                     python3 docs/source/build.py --check  also runs every example in it"""
import base64, concurrent.futures, glob, html, json, os, re, shutil, subprocess, sys, tempfile, wave
HERE = os.path.dirname(os.path.abspath(__file__)); DOCS = os.path.dirname(HERE); ROOT = os.path.dirname(DOCS)
sys.path.insert(0, HERE); sys.dont_write_bytecode = True; import blocks
PAGES = [('getting-started', 'Getting started'), ('visual-scripting', 'Visual Scripting'), ('visual-how-to', 'How do I ... with blocks?'), ('blocks', 'All blocks'), ('first-player', 'Your first player in code'), ('arc-language', 'The Arc language'),
         ('how-to', 'How do I ... in code?'), ('scripting', 'Scripting reference'), ('components', 'All components'), ('errors', 'When something goes wrong'), ('editor', 'The editor'), ('settings', 'Settings'), ('physics', 'Physics and colliders'), ('animation', 'Animation'), ('graphics', 'Modern graphics'), ('lighting', 'Lighting'), ('navigation', 'Navigation'), ('terrain', 'Terrain and nature'), ('big-worlds', 'Big worlds'), ('level-building', 'Building levels'), ('tilemaps', 'Tilemaps'), ('2d', '2D games'), ('shader-graph', 'Shader Graph'), ('particles', 'Particle effects'), ('audio-mixer', 'Audio Mixer'), ('figures', 'Figures with bones'), ('ragdoll', 'Ragdoll'), ('post-processing', 'Post processing and decals'), ('ui', 'Menus and health bars'), ('game-systems', 'Saves, items and tables'), ('game-people', 'People, quests and fights'), ('cameras', 'Smart cameras'), ('input', 'Keys and gamepads'), ('blender', 'Models from Blender'), ('performance', 'Speed'), ('lod', 'Far and hidden things'), ('profiler', 'The Profiler'), ('templates', 'Templates'), ('add-ons', 'Making add-ons'), ('publishing', 'Putting it on GitHub')]
GROUPS = {'getting-started': 'Learn', 'visual-scripting': 'Visual Scripting', 'first-player': 'Writing code', 'how-to': 'Look up', 'physics': 'Build', 'performance': 'More'}       # the page that begins a group in the menu
WORDS = 'var fn then end if elif else while for in return class and or not null true false try catch break continue import do'.split()
samples = []       # (page, kind, code, expected output)
visuals = []       # [page, title, file] made of blocks
search = []        # [title, page title, link, kind, more words, text, code]

def esc(s): return html.escape(s, quote=False)
def colour(code):
    out = []
    for m in re.finditer(r'(#[^\n]*)|("(?:\\.|[^"\\])*")|(\b\d+(?:\.\d+)?\b)|([A-Za-z_]\w*)(?=(\()?)|(\s+|.)', code):
        c, s, n, w, call, _ = m.groups(); t = esc(m.group(0))
        k = 'c' if c else 's' if s else 'n' if n else 'k' if w in WORDS else 'f' if w and call else ''
        out.append('<span class="%s">%s</span>' % (k, t) if k else t)
    return ''.join(out)
def inline(s):
    keep = []
    def hold(m): keep.append('<code>' + esc(m.group(1)) + '</code>'); return '\0%d\0' % (len(keep) - 1)
    s = esc(re.sub(r'`([^`]+)`', hold, s))
    s = re.sub(r'!\[([^]]*)\]\(([^)]+)\)', r'<img src="files/\2" alt="\1" loading="lazy">', s)
    s = re.sub(r'\[([^]]+)\]\(([^)]+)\)', r'<a href="\2">\1</a>', s)
    s = re.sub(r'\*\*([^*]+)\*\*', r'<strong>\1</strong>', s)
    return re.sub('\0(\\d+)\0', lambda m: keep[int(m.group(1))], s)
def slug(s): return re.sub(r'[^a-z0-9]+', '-', s.lower()).strip('-')
def bare(s): return re.sub(r'\[([^]]+)\]\([^)]+\)', r'\1', re.sub(r'!\[[^]]*\]\([^)]+\)|[`*]', '', s)).replace('\\|', '|')
def note(s, more=5): search[-1][more] = (search[-1][more] + ' ' + bare(s)).strip()
def convert(text, page):
    """The small part of Markdown the manual needs. Returns html and the headings."""
    out, heads, lines, i = [], [], text.split('\n'), 0; title = dict(PAGES)[page]
    search.append([title, 'Page', page + '.html', 'page', '', '', ''])
    while i < len(lines):
        l = lines[i]
        if l.startswith('```'):
            kind = l[3:].strip(); j = i + 1
            while lines[j] != '```': j += 1
            code = '\n'.join(lines[i + 1:j]); i = j + 1
            if kind == 'visual':
                try: made = blocks.Script(code)
                except (ValueError, IndexError) as e: sys.exit('%s, %s: %s' % (page, heads[-1][1], e))
                visuals.append([page, heads[-1][1], made.file()]); out.append(made.page())
                if len(search[-1]) == 7: search[-1][6] = code; search[-1].append(made.file())
                continue
            if kind != 'out' and not search[-1][6]: search[-1][6] = code
            if kind == 'out':
                samples[-1][3] = code
                out.append('<pre class="out" aria-label="Output"><code>%s</code></pre>' % esc(code))
            else:
                if kind in ('arc', 'script', 'hook'): samples.append([page, kind, code, None])
                out.append('<pre class="code"><code>%s</code></pre>' % (colour(code) if kind in ('arc', 'script', 'hook', 'part') else esc(code)))
            continue
        m = re.match(r'(#{2,3}) (.*)', l)
        if m:
            n = len(m.group(1)); h, _, at = m.group(2).partition(' {#'); at = at.rstrip('}') or slug(h); heads.append((n, h, at))
            out.append('<h%d id="%s">%s</h%d>' % (n, at, inline(h), n)); i += 1
            search.append([bare(h), title, '%s.html#%s' % (page, at), 'how' if page == 'how-to' and n == 3 else 'made' if page == 'visual-how-to' and n == 3 else 'error' if page == 'errors' else 'text', '', '', ''])
        elif l.startswith('find: '): note(l[6:], 4); i += 1
        elif l.startswith('| '):
            rows = []
            while i < len(lines) and lines[i].startswith('|'): rows.append([c.strip() for c in re.split(r'(?<!\\)\|', lines[i])[1:-1]]); i += 1
            for r in rows[1:]:         # commands and settings are found by themselves
                m = re.match(r'`([^`]+)`$', r[0]); s = page == 'settings' and len(r) == 4
                if s or (m and page not in ('errors', 'arc-language', 'physics')): search.append([bare(r[0]), title, '%s.html#%s' % (page, heads[-1][2] if heads else 'main'), 'setting' if s else 'command', bare(r[1]) if s else '', bare(r[-1]), ''])
                else: note(' '.join(r))
            head = '<thead><tr>' + ''.join('<th scope="col">%s</th>' % inline(c) for c in rows[0]) + '</tr></thead>'
            out.append('<div class="wide"><table>' + head + '<tbody>' + ''.join('<tr>' + ''.join('<td>%s</td>' % inline(c.replace('\\|', '|')) for c in r) + '</tr>' for r in rows[1:]) + '</tbody></table></div>')
        elif re.match(r'(- |\d+\. )', l):
            tag = 'ul' if l[0] == '-' else 'ol'; items = []
            while i < len(lines) and (re.match(r'(- |\d+\. )', lines[i]) or lines[i].startswith('  ')):
                if lines[i].startswith('  '): items[-1] += ' ' + lines[i].strip()
                else: items.append(re.sub(r'^(- |\d+\. )', '', lines[i]))
                i += 1
            note(' '.join(items)); out.append('<%s>%s</%s>' % (tag, ''.join('<li>%s</li>' % inline(x) for x in items), tag))
        elif l.startswith('> '):
            q = []
            while i < len(lines) and lines[i].startswith('> '): q.append(lines[i][2:]); i += 1
            note(' '.join(q)); out.append('<p class="note">%s</p>' % inline(' '.join(q)))
        elif l.startswith('<'): out.append(l); i += 1
        elif l.strip():
            q = []
            while i < len(lines) and lines[i].strip() and not re.match(r'(```|#|\| |- |\d+\. |> |<)', lines[i]): q.append(lines[i]); i += 1
            note(' '.join(q)); t = inline(' '.join(q)); out.append('<figure>%s</figure>' % t if t.startswith('<img') else '<p>%s</p>' % t)
        else: i += 1
    return '\n'.join(out), heads

def components():
    groups = {}
    for f in sorted(glob.glob(ROOT + '/core/components/*.arc')):
        s = open(f).read(); top, body = s.split('class ', 1)
        note = [l[2:] for l in top.split('\n') if l.startswith('# ')]
        tag = lambda n: next((l[len(n) + 2:].strip() for l in note[1:] if l.startswith('@' + n)), '')
        vals = []
        for l in body.split('\n  fn ')[0].split('\n'):
            m = re.match(r'  var (\w+) = ("[^"]*"|\[[^]]*\]|[^#]*?)\s*(?:#\s*(.*))?$', l)
            if m and m.group(3) : vals.append(m.groups())
        groups.setdefault(tag('group'), []).append((os.path.basename(f)[:-4], note[0], ' '.join(l for l in note[1:] if l[0] != '@'), tag('needs'), vals))
    order = ['Physics', 'Colliders', 'Joints', 'Movement', 'Animation', 'Player', 'Enemies', '2D', 'Navigation', 'Game', 'Camera', 'Look', 'Sound', 'Screen']
    out, heads = [], []
    for g in order + sorted(set(groups) - set(order)):
        heads.append((2, g, slug(g))); out.append('<section class="group"><h2 id="%s">%s</h2>' % (slug(g), g))
        for kind, name, about, needs, vals in sorted(groups[g], key=lambda x: x[1]):
            out.append('<article class="part" id="%s"><h3>%s <code>%s</code></h3><p>%s</p>' % (kind, name, kind, inline(about)))
            if needs: out.append('<p class="needs">Brings along: %s</p>' % ', '.join(n.replace('_', ' ').title() for n in re.split(r'[ ,]+', needs)))
            search.append([name, 'All components', 'components.html#' + kind, 'component', kind + ' ' + g, bare(about) + ' Values: ' + ', '.join(v for v, _, _ in vals), ''])
            if vals:
                rows = ''
                for v, d, tip in vals:
                    tip = re.sub(r'\((object|prefab|sound|scene|key|clip|animator|effect|screen|texture)\)$', lambda m: {'object': 'The name of an object.', 'prefab': 'The name of a prefab.', 'sound': 'A sound.', 'scene': 'A scene.', 'key': 'A key.', 'clip': 'A clip.', 'animator': 'An Animator file.', 'effect': 'A particle effect.', 'screen': 'A screen.', 'texture': 'A picture.'}[m.group(1)], tip)
                    tip = re.sub(r'\((-?[\d.]+) to (-?[\d.]+)\)$', r'From \1 to \2.', tip); tip = re.sub(r'\(one of: (.*)\)$', r'One of: \1.', tip)
                    rows += '<tr><td><code>%s</code></td><td><code>%s</code></td><td>%s</td></tr>' % (v, esc(d), inline(tip))
                out.append('<div class="wide"><table><thead><tr><th scope="col">Value</th><th scope="col">Default</th><th scope="col">What it does</th></tr></thead><tbody>%s</tbody></table></div>' % rows)
            out.append('</article>')
        out.append('</section>')
    return '\n'.join(out), heads, sum(len(v) for v in groups.values())

def setting_tables():
    """One table for each page of the settings, straight from the engine, so that the manual is never behind."""
    out = []
    for file, whose in (('settings', 'Project'), ('prefs', 'Editor')):
        for l in open('%s/core/%s.arc' % (ROOT, file)):
            m = re.match(r'opt_page = "(.+)"', l)
            if m and m.group(1) != 'Shortcuts': out.append('\n## %s: %s\n\n| Setting | Name | Usual | What it does |' % (whose, m.group(1)))
            m = re.match(r'opt\("([^"]*)", "([^"]*)", "[^"]*", "([^"]*)", "((?:\\.|[^"\\])*)"', l)
            if m: out.append('| %s | `%s` | %s | %s |' % (m.group(2), m.group(1), {'true': 'on', 'false': 'off'}.get(m.group(3), m.group(3)), m.group(4).replace('\\"', '"')))
    return '\n'.join(out)

# Runs before the first picture, so that a dark page never flashes white
THEME = '''<script>(()=>{let t=new URLSearchParams(location.search).get("theme");try{t=t||localStorage.theme}catch(e){}document.documentElement.dataset.theme=t||(matchMedia("(prefers-color-scheme: dark)").matches?"dark":"light")})()</script>'''
TOOLS = '<div class="tools"><button class="seek" type="button">Search <kbd>/</kbd></button><button class="theme" type="button">Dark</button></div>'
def shell(name, title, lead, body, heads):
    nav = ''
    for n, t in PAGES:
        if n in GROUPS: nav += '%s<p>%s</p><ul>' % ('</ul>' if nav else '', GROUPS[n])
        nav += '<li><a href="%s.html"%s>%s</a></li>' % (n, ' aria-current="page"' if n == name else '', t)
    nav += '</ul>'
    toc = ''.join('<li><a href="#%s">%s</a></li>' % (s, inline(h)) for n, h, s in heads if n == 2)
    i = [n for n, _ in PAGES].index(name)
    step = '<nav class="next" aria-label="Previous and next page">' + ''.join('<a href="%s.html"><span>%s</span>%s</a>' % (PAGES[k][0], w, PAGES[k][1]) for k, w in ((i - 1, 'Previous'), (i + 1, 'Next')) if 0 <= k < len(PAGES)) + '</nav>'
    return '''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>%s - Arcade</title><meta name="description" content="%s"><link rel="icon" href="files/logo.svg">%s<link rel="stylesheet" href="files/style.css"></head>
<body class="manual"><a class="skip" href="#main">Skip to the text</a>
<header class="side"><a class="home" href="index.html"><img src="files/logo.svg" alt="" width="34" height="34">Arcade</a>
%s<button class="menu" aria-expanded="false" aria-controls="pages">Menu</button><nav id="pages" aria-label="Manual">%s</nav></header>
<main id="main"><h1>%s</h1><p class="lead">%s</p>%s
%s</main>
<aside class="toc"><nav aria-label="On this page"><p>On this page</p><ul>%s</ul></nav></aside>
<script src="files/manual.js"></script></body></html>
''' % (title, esc(re.sub(r'`', '', lead)), THEME, TOOLS, nav, title, inline(lead), body, step, toc)

def build():
    for name, title in PAGES:
        text = open('%s/%s.md' % (HERE, name)).read().strip('\n'); lead, text = text.split('\n\n', 1)
        body, heads = convert(text.replace('{{tables}}', setting_tables()), name)
        if name == 'components':
            more, groups, count = components(); lead = lead.replace('COUNT', str(count))
            body = body + '<label class="find">Find a component <input type="search" id="find" placeholder="door, jump, light ..."></label><p id="none" hidden>No component matches. Try a shorter word.</p>' + more; heads += groups
        if name == 'blocks':
            more, groups, count = blocks.reference(search); lead = lead.replace('COUNT', str(count))
            body = body + '<label class="find">Find a block <input type="search" id="find" placeholder="wait, jump, list ..."></label><p id="none" hidden>No block matches. Try a shorter word.</p>' + more; heads += groups
        open('%s/%s.html' % (DOCS, name), 'w').write(shell(name, title, lead, body, heads))
    open(DOCS + '/index.html', 'w').write(open(HERE + '/index.html').read().replace('{{theme}}', THEME).replace('{{tools}}', TOOLS))
    open(DOCS + '/files/search.js', 'w').write('window.SEARCH = ' + json.dumps(search, ensure_ascii=False, separators=(',', ':')) + ';\n')
    # links must lead somewhere
    ids = {os.path.basename(f): set(re.findall(r'id="([^"]+)"', open(f).read())) for f in glob.glob(DOCS + '/*.html')}; bad = 0
    for f in glob.glob(DOCS + '/*.html'):
        for u in re.findall(r'(?:href|src)="([^"]+)"', open(f).read()):
            if re.match(r'https?:|mailto:', u): continue
            p, _, a = u.partition('#'); p = p or os.path.basename(f)
            if not os.path.exists(DOCS + '/' + p) or (a and a not in ids.get(p, ())): print('broken link in', os.path.basename(f), u); bad = 1
    for s in search:
        p, _, a = s[2].partition('#')
        if a and a not in ids[p]: print('the search leads nowhere:', s[2]); bad = 1
    return bad

def single(name, to):
    """One page as one file, to send to somebody: python3 docs/source/build.py --single first-player ~/first-player.html"""
    s = open('%s/%s.html' % (DOCS, name)).read(); files = DOCS + '/files/'
    data = lambda f, kind: 'data:%s;base64,%s' % (kind, base64.b64encode(open(files + f, 'rb').read()).decode())
    css = re.sub(r'url\(([^)]+)\)', lambda m: 'url(%s)' % data(m.group(1), 'font/otf'), open(files + 'style.css').read())
    s = re.sub(r'<header class="side">.*?</header>', '<header class="alone"><span class="home"><img src="files/logo.svg" alt="" width="34" height="34">Arcade</span><div class="tools"><button class="theme" type="button">Dark</button></div></header>', s, flags=re.S)
    s = re.sub(r'<nav class="next".*?</nav>', '', s, flags=re.S).replace('<body class="manual">', '<body class="manual single">')
    s = s.replace('<link rel="stylesheet" href="files/style.css">', '<style>' + css + '</style>').replace('files/logo.svg', data('logo.svg', 'image/svg+xml'))
    s = s.replace('<script src="files/manual.js"></script>', '<script>' + open(files + 'manual.js').read() + '</script>')
    left = [u for u in re.findall(r'(?:href|src)="([^"]+)"', s) if not re.match('https:|data:|#', u)]
    if left: sys.exit('This page needs other files: ' + ', '.join(left))
    open(os.path.expanduser(to), 'w').write(s)

def try_recipe(job):
    """A how-to runs in a game of its own, with every key held, so that the code behind the keys runs too."""
    n, code, tmp = job; game = '%s/how%d' % (tmp, n); shutil.copytree(ROOT + '/templates/empty', game); os.makedirs(game + '/scripts', exist_ok=True); os.makedirs(game + '/sounds', exist_ok=True)
    shutil.copytree(ROOT + '/templates/neon-arena/prefabs', game + '/prefabs', dirs_exist_ok=True); shutil.copy(game + '/prefabs/Runner.prefab', game + '/prefabs/Enemy.prefab')
    for f in ('bark', 'music'):
        with wave.open('%s/sounds/%s.wav' % (game, f), 'wb') as w: w.setparams((1, 2, 22050, 0, 'NONE', '')); w.writeframes(bytes(4410))
    os.makedirs(game + '/screens', exist_ok=True); shutil.copy(ROOT + '/templates/crystal-hills/screens/you_did_it.ui', game + '/screens/menu.ui')
    code = re.sub(r'key\("(\w+)"\)', lambda m: '0' if m.group(1) in ('s', 'a', 'down', 'right', 'q') else '1', code)
    code = re.sub(r'key_hit\("\w+"\)|mouse_hit\(\)|button\[1\]|can_use\(me, [\d.]+\)', '(1 == 1)', code)
    open(game + '/scripts/recipe.arc', 'w').write('class Recipe\n%s\nend\n' % code)
    open(game + '/scripts/poke.arc', 'w').write('class Poke\n  fn start(self, me) then\n    after(0.3, "Sample", "hurt", 60)\n    after(0.6, "Sample", "hurt", 60)\n    give("Key", 1)\n  end\nend\n')
    row = 'thing\t%s\t%s\t0\t%s\t0\t0\t0\t0\t1\t%d\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\t%s\n'
    open(game + '/main.scene', 'a').write(row % ('Sample', 'box', 0.5, 1, 'box_collider;1|physics_body;1|recipe;1') + row % ('Player', 'capsule', 2.5, 2, 'capsule_collider;1|physics_body;1|health;1|poke;1') + row % ('Door', 'box', 9, 1, 'door;1'))
    env = dict(os.environ, SDL_VIDEODRIVER='offscreen', ALSOFT_DRIVERS='null', TEST_FRAMES='90', TEST_SHOT=game + '/x.ppm')
    r = subprocess.run([ROOT + '/play.sh', game], capture_output=True, text=True, timeout=60, env=env); got = r.stdout + r.stderr
    return '--- how-to\n%s\n=> %s' % (code, got) if re.search(r'Error|not found|left out', got) or not os.path.exists(game + '/scripts/recipe.arc') else ''

NOTES = """import "ENGINE/core/build.arc"
load_catalog(getenv("ENGINE_ROOT"), getenv("ENGINE_PROJECT"))
for e in catalog then
  if e.source != "" then
    for n in visual_notes(e.source) then
      print("NOTE " + e.kind + ": " + n[1])
    end
  end
end
"""
OWN = """# Throws an object into the air.
fn toss(object, power) then
  push(object, 0, power, 0)
end
"""
def try_blocks(job):
    """The same for a visual script. Events that need a hand come by themselves every 0.3 seconds."""
    n, (page, title, file), tmp = job; game = '%s/blocks%d' % (tmp, n); shutil.copytree(ROOT + '/templates/empty', game)
    shutil.copy(ROOT + '/templates/neon-arena/prefabs/Runner.prefab', game + '/Enemy.prefab'); shutil.copy(ROOT + '/templates/crystal-hills/screens/you_did_it.ui', game + '/menu.ui')
    with wave.open(game + '/music.wav', 'wb') as w: w.setparams((1, 2, 22050, 0, 'NONE', '')); w.writeframes(bytes(4410))
    open(game + '/own.arc', 'w').write(OWN); open(game + '/recipe.visual', 'w').write(file)
    env = dict(os.environ, SDL_VIDEODRIVER='offscreen', ALSOFT_DRIVERS='null', TEST_FRAMES='150', TEST_SHOT=game + '/x.ppm', ENGINE_ROOT=ROOT, ENGINE_PROJECT=game)
    open(game + '_notes.arc', 'w').write(NOTES.replace('ENGINE/', ROOT + '/'))
    got = subprocess.run([ROOT + '/arc/arc', '-n', game + '_notes.arc'], capture_output=True, text=True, timeout=30, env=env).stdout
    file = re.sub(r'\t(key_down|key_up|used|mouse_down|button_pressed)\t0\t0.*', '\tevery\t0\t0\t0.3', file)
    file = re.sub(r'\t(scene|scene_fade|restart)\t0\t0.*', '\tprint\t0\t0\t1', file)          # the game shall not begin again and again
    open(game + '/recipe.visual', 'w').write(re.sub(r'key\("(\w+)"\)', '1', file))
    open(game + '/poke.arc', 'w').write('class Poke\n  fn start(self, me) then\n    share("score", 9)\n    give("Key", 2)\n    after(0.3, "Sample", "hurt", 30)\n    after(0.5, "Sample", "add", 1)\n    after(0.6, "Sample", "on", 1)\n    after(0.7, "Sample", "checkpoint", 1)\n    after(0.9, "Sample", "hurt", 80)\n  end\nend\n')
    row = 'thing\t%s\t%s\t%s\t%s\t0\t0\t0\t0\t1\t%d\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\t%s\n'
    open(game + '/main.scene', 'a').write(row % ('Sample', 'box', 0, 0.5, 1, 'box_collider;1|physics_body;1|health;1|recipe;1') + row % ('Player', 'capsule', 0.9, 1, 2, 'capsule_collider;1|physics_body;1|health;1|poke;1') + row % ('Door', 'box', 9, 1, 1, 'box_collider;1') + ''.join(row % ('Point', 'empty', x, 0, 1, '-') for x in (3, -3)) + row % ('Coin', 'ball', 5, 1, 1, 'ball_collider;1') + row % ('Crate', 'box', -4, 1, 1, 'box_collider;1|physics_body;1'))
    r = subprocess.run([ROOT + '/play.sh', game], capture_output=True, text=True, timeout=60, env=env); got += r.stdout + r.stderr
    return '--- blocks: %s, %s\n%s' % (page, title, got[:1500]) if re.search(r'Error|not found|left out|NOTE|Arc:', got) or not os.path.exists(game + '/x.ppm') else ''

def check():
    bad = 0; arc = ROOT + '/arc/arc'; tmp = tempfile.mkdtemp(); env = dict(os.environ, SDL_VIDEODRIVER='offscreen', ALSOFT_DRIVERS='null')
    game = tmp + '/game'; shutil.copytree(ROOT + '/templates/empty', game); open(game + '/project.txt', 'w').write('actions\tjump=space\n'); scene = open(game + '/main.scene', 'a'); count = 0
    how = [(n, s[2], tmp) for n, s in enumerate(samples) if s[0] == 'how-to']
    with concurrent.futures.ThreadPoolExecutor(min(6, os.cpu_count() or 1)) as pool:
        for wrong in pool.map(try_recipe, how):
            if wrong: bad = 1; print(wrong)
        for wrong in pool.map(try_blocks, [(n, v, tmp) for n, v in enumerate(visuals)]):
            if wrong: bad = 1; print(wrong)
    for page, kind, code, want in samples:
        if page == 'how-to': continue
        if kind == 'arc':
            open(tmp + '/a.arc', 'w').write(code + '\n')
            got = subprocess.run([arc, '-n', tmp + '/a.arc'], capture_output=True, text=True, timeout=20).stdout.strip()
            if (want is None and 'Error' in got) or (want is not None and got != want.strip()): bad = 1; print('--- %s\n%s\n=> got\n%s\n=> manual says\n%s' % (page, code, got, want))
        else:
            count += 1
            if kind == 'hook': code = 'class Sample%d\n%s\nend' % (count, code)
            code = re.sub(r'^class \w+', 'class Sample%d' % count, code, flags=re.M)
            os.makedirs(game + '/scripts', exist_ok=True)       # git leaves empty folders out
            open('%s/scripts/sample%d.arc' % (game, count), 'w').write(code + '\n')
            scene.write('thing\tSample\tball\t%d\t3\t0\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\tball_collider;1|physics_body;1|health;1|sample%d;1\n' % (count * 2 - 12, count))
    scene.write('thing\tPlayer\tcapsule\t0\t1\t5\t0\t0\t0\t1\t2\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\tcapsule_collider;1|physics_body;1|health;1\n'); scene.close()
    shutil.copytree(ROOT + '/templates/neon-arena/prefabs', game + '/prefabs', dirs_exist_ok=True)
    env.update(TEST_FRAMES='240', TEST_SHOT=tmp + '/x.ppm')
    got = subprocess.run([ROOT + '/play.sh', game], capture_output=True, text=True, timeout=60, env=env).stdout
    if 'Error' in got or not os.path.exists(tmp + '/x.ppm'): bad = 1; print('scripts:\n' + got)
    print('%d examples ran' % (len(samples) + len(visuals))); shutil.rmtree(tmp); return bad

if __name__ == '__main__':
    bad = build()
    if '--single' in sys.argv: single(*sys.argv[-2:])
    if '--check' in sys.argv: bad = check() or bad
    print('Manual: ' + ('THERE ARE PROBLEMS' if bad else 'all good')); sys.exit(bad)
