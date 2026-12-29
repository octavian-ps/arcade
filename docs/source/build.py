#!/usr/bin/env python3
"""Builds the manual: python3 docs/source/build.py          writes docs/*.html
                     python3 docs/source/build.py --check  also runs every example in it"""
import glob, html, os, re, subprocess, sys, tempfile, shutil
HERE = os.path.dirname(os.path.abspath(__file__)); DOCS = os.path.dirname(HERE); ROOT = os.path.dirname(DOCS)
PAGES = [('getting-started', 'Getting started'), ('editor', 'The editor'), ('settings', 'Settings'), ('arc-language', 'The Arc language'), ('scripting', 'Scripting reference'),
         ('components', 'All components'), ('physics', 'Physics and colliders'), ('animation', 'Animation'), ('lighting', 'Lighting'), ('terrain', 'Terrain and nature'), ('particles', 'Particle effects'), ('ui', 'Menus and health bars'), ('blender', 'Models from Blender'), ('performance', 'Speed'), ('templates', 'Templates'), ('add-ons', 'Making add-ons'), ('publishing', 'Putting it on GitHub')]
WORDS = 'var fn then end if elif else while for in return class and or not null true false try catch break continue import do'.split()
samples = []       # (page, kind, code, expected output)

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
def convert(text, page):
    """The small part of Markdown the manual needs. Returns html and the headings."""
    out, heads, lines, i = [], [], text.split('\n'), 0
    while i < len(lines):
        l = lines[i]
        if l.startswith('```'):
            kind = l[3:].strip(); j = i + 1
            while lines[j] != '```': j += 1
            code = '\n'.join(lines[i + 1:j]); i = j + 1
            if kind == 'out':
                samples[-1][3] = code
                out.append('<pre class="out" aria-label="Output"><code>%s</code></pre>' % esc(code))
            else:
                if kind in ('arc', 'script', 'hook'): samples.append([page, kind, code, None])
                out.append('<pre class="code"><code>%s</code></pre>' % (colour(code) if kind in ('arc', 'script', 'hook', 'part') else esc(code)))
            continue
        m = re.match(r'(#{2,3}) (.*)', l)
        if m:
            n = len(m.group(1)); h = m.group(2); heads.append((n, h, slug(h)))
            out.append('<h%d id="%s">%s</h%d>' % (n, slug(h), inline(h), n)); i += 1
        elif l.startswith('| '):
            rows = []
            while i < len(lines) and lines[i].startswith('|'): rows.append([c.strip() for c in re.split(r'(?<!\\)\|', lines[i])[1:-1]]); i += 1
            head = '<thead><tr>' + ''.join('<th scope="col">%s</th>' % inline(c) for c in rows[0]) + '</tr></thead>'
            out.append('<div class="wide"><table>' + head + '<tbody>' + ''.join('<tr>' + ''.join('<td>%s</td>' % inline(c.replace('\\|', '|')) for c in r) + '</tr>' for r in rows[1:]) + '</tbody></table></div>')
        elif re.match(r'(- |\d+\. )', l):
            tag = 'ul' if l[0] == '-' else 'ol'; items = []
            while i < len(lines) and (re.match(r'(- |\d+\. )', lines[i]) or lines[i].startswith('  ')):
                if lines[i].startswith('  '): items[-1] += ' ' + lines[i].strip()
                else: items.append(re.sub(r'^(- |\d+\. )', '', lines[i]))
                i += 1
            out.append('<%s>%s</%s>' % (tag, ''.join('<li>%s</li>' % inline(x) for x in items), tag))
        elif l.startswith('> '):
            q = []
            while i < len(lines) and lines[i].startswith('> '): q.append(lines[i][2:]); i += 1
            out.append('<p class="note">%s</p>' % inline(' '.join(q)))
        elif l.startswith('<'): out.append(l); i += 1
        elif l.strip():
            q = []
            while i < len(lines) and lines[i].strip() and not re.match(r'(```|#|\| |- |\d+\. |> |<)', lines[i]): q.append(lines[i]); i += 1
            t = inline(' '.join(q)); out.append('<figure>%s</figure>' % t if t.startswith('<img') else '<p>%s</p>' % t)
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
    order = ['Physics', 'Colliders', 'Joints', 'Movement', 'Animation', 'Player', 'Enemies', 'Game', 'Camera', 'Look', 'Sound', 'Screen']
    out, heads = [], []
    for g in order + sorted(set(groups) - set(order)):
        heads.append((2, g, slug(g))); out.append('<section class="group"><h2 id="%s">%s</h2>' % (slug(g), g))
        for kind, name, about, needs, vals in sorted(groups[g], key=lambda x: x[1]):
            out.append('<article class="part" id="%s"><h3>%s <code>%s</code></h3><p>%s</p>' % (kind, name, kind, inline(about)))
            if needs: out.append('<p class="needs">Brings along: %s</p>' % ', '.join(n.replace('_', ' ').title() for n in re.split(r'[ ,]+', needs)))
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

def shell(name, title, lead, body, heads):
    nav = ''.join('<li><a href="%s.html"%s>%s</a></li>' % (n, ' aria-current="page"' if n == name else '', t) for n, t in PAGES)
    toc = ''.join('<li><a href="#%s">%s</a></li>' % (s, inline(h)) for n, h, s in heads if n == 2)
    i = [n for n, _ in PAGES].index(name)
    step = '<nav class="next" aria-label="Previous and next page">' + ''.join('<a href="%s.html"><span>%s</span>%s</a>' % (PAGES[k][0], w, PAGES[k][1]) for k, w in ((i - 1, 'Previous'), (i + 1, 'Next')) if 0 <= k < len(PAGES)) + '</nav>'
    return '''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>%s - Arcade</title><meta name="description" content="%s"><link rel="icon" href="files/logo.svg"><link rel="stylesheet" href="files/style.css"></head>
<body class="manual"><a class="skip" href="#main">Skip to the text</a>
<header class="side"><a class="home" href="index.html"><img src="files/logo.svg" alt="" width="34" height="34">Arcade</a>
<button class="menu" aria-expanded="false" aria-controls="pages">Menu</button><nav id="pages" aria-label="Manual"><ul>%s</ul></nav></header>
<main id="main"><h1>%s</h1><p class="lead">%s</p>%s
%s</main>
<aside class="toc"><nav aria-label="On this page"><p>On this page</p><ul>%s</ul></nav></aside>
<script src="files/manual.js"></script></body></html>
''' % (title, esc(re.sub(r'`', '', lead)), nav, title, inline(lead), body, step, toc)

def build():
    for name, title in PAGES:
        text = open('%s/%s.md' % (HERE, name)).read().strip('\n'); lead, text = text.split('\n\n', 1)
        body, heads = convert(text.replace('{{tables}}', setting_tables()), name)
        if name == 'components':
            more, groups, count = components(); lead = lead.replace('COUNT', str(count))
            body = body + '<label class="find">Find a component <input type="search" id="find" placeholder="door, jump, light ..."></label><p id="none" hidden>No component matches. Try a shorter word.</p>' + more; heads += groups
        open('%s/%s.html' % (DOCS, name), 'w').write(shell(name, title, lead, body, heads))
    shutil.copy(HERE + '/index.html', DOCS + '/index.html')
    # links must lead somewhere
    ids = {os.path.basename(f): set(re.findall(r'id="([^"]+)"', open(f).read())) for f in glob.glob(DOCS + '/*.html')}; bad = 0
    for f in glob.glob(DOCS + '/*.html'):
        for u in re.findall(r'(?:href|src)="([^"]+)"', open(f).read()):
            if re.match(r'https?:|mailto:', u): continue
            p, _, a = u.partition('#'); p = p or os.path.basename(f)
            if not os.path.exists(DOCS + '/' + p) or (a and a not in ids.get(p, ())): print('broken link in', os.path.basename(f), u); bad = 1
    return bad

def check():
    bad = 0; arc = ROOT + '/arc/arc'; tmp = tempfile.mkdtemp(); env = dict(os.environ, SDL_VIDEODRIVER='offscreen', ALSOFT_DRIVERS='null')
    game = tmp + '/game'; shutil.copytree(ROOT + '/templates/empty', game); open(game + '/project.txt', 'w').write('actions\tjump=space\n'); scene = open(game + '/main.scene', 'a'); count = 0
    for page, kind, code, want in samples:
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
    print('%d examples ran' % len(samples)); shutil.rmtree(tmp); return bad

if __name__ == '__main__':
    bad = build()
    if '--check' in sys.argv: bad = check() or bad
    print('Manual: ' + ('THERE ARE PROBLEMS' if bad else 'all good')); sys.exit(bad)
