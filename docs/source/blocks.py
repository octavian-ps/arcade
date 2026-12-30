"""Visual Scripting in the manual: reads the short way of writing blocks down, draws them, and makes the text one can paste into the engine.
    var speed = 5  slider  How fast. (0 to 10)
    When a Key Is Pressed: space          title: field ; field
      If: speed > 3                       further in: what comes after it
        Yes:                              a way out
          Say: Fast ; 2
      Say: Done                           goes on at After, Done or Then
A field can be <Other Block: field ; field>, with .Label behind it for another output, or <.Label> for an output of a block above.
[to:health.points] me ; 5  is a block by its inner name."""
import glob, html, os, re
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
esc = lambda s: html.escape(s, quote=False)
nice = lambda s: ' '.join(w[:1].upper() + w[1:] for w in s.replace('_', ' ').split())

class Block:
    def __init__(s, id, title, kind, ins, outs, ways, help='', group='', color='6B6B75'):
        s.id, s.title, s.kind, s.ins, s.outs, s.ways, s.help, s.group, s.color = id, title, kind, ins, outs, ways, help, group, color
BLOCKS, GROUPS = [], []
for l in open(ROOT + '/core/blocks.txt').read().split('\n'):
    if l.startswith('== '): GROUPS.append([w.strip() for w in l[3:].split('|')])
    elif l and l[0] != '#':
        p = [w.strip() for w in l.split('|')]; ins, outs = [], []
        for w in filter(None, p[3].split('; ')):
            kind, _, rest = w.strip().partition(':'); label, _, usual = rest.partition('='); kind, _, options = kind.partition(' ')
            ins.append((kind, label, usual.strip(), options.split(',') if options else []))
        for w in filter(None, p[4].split('; ')): kind, _, rest = w.strip().partition(':'); outs.append((kind, rest.split('=')[0]))
        ways = [] if p[5] == '-' or p[2] in ('value', 'note') else p[5].split(',') if p[5] else ['']
        BLOCKS.append(Block(p[0], p[1], p[2], ins, outs, ways, p[7], *GROUPS[-1][:2]))
TITLES = {b.title: b for b in BLOCKS}

def special(id, functions):
    head, _, name = id.partition(':')
    if head in ('of', 'to'):
        kind, value = name.split('.'); words = '%s: %s' % (nice(kind), nice(value))
        if not re.search(r'^  var %s = ' % value, open('%s/core/components/%s.arc' % (ROOT, kind)).read(), re.M): raise ValueError('no value ' + id)
        me = ('object', 'Object', 'me', [])
        return Block(id, words, 'value', [me], [('any', nice(value))], [], color='A0522D') if head == 'of' else Block(id, 'Set ' + words, 'do', [me, ('any', nice(value), '0', [])], [], [''], color='A0522D')
    if head == 'own' or head == 'ownvalue':
        return Block('own:' + name, nice(name), 'do' if head == 'own' else 'value', [('any', '', '0', [])] * 9, [('any', 'Result')], [''] if head == 'own' else [], color='8A4FA3')
    raise ValueError('no block ' + id)

def fields(words):          # cuts at ; but not inside < >
    out, deep, now = [], 0, ''
    for i, c in enumerate(words):
        if c == '<' and (words[i + 1:i + 2] in ('.', '[') or words[i + 1:i + 2].isupper()): deep += 1
        elif c == '>' and deep and words[i - 1] != ' ': deep -= 1
        if c == ';' and not deep: out.append(now.strip()); now = ''
        else: now += c
    return out + [now.strip()] if words.strip() else []

class Script:
    def __init__(s, text):
        s.vars, s.nodes, s.flows, s.wires, s.functions = [], [], [], [], {}
        s.html = []; rows = []
        for l in text.split('\n'):
            m = re.match(r'  (Function): (\w+) ; (.*)', '  ' + l)
            if m: s.functions[m.group(2)] = [w.strip() for w in m.group(3).split(',') if w.strip()]
            elif re.match(r'Function: (\w+)$', l): s.functions[l.split(': ')[1]] = []
        for l in text.split('\n'):
            if not l.strip(): continue
            m = re.match(r'var (\w+) = (.*?)  (\w+)(?:  (.*))?$', l)
            if m: s.vars.append((m.group(1), m.group(3), m.group(2).strip('_'), m.group(4) or ''))
            elif l.startswith('var '): raise ValueError('variable: ' + l)
            else: rows.append(((len(l) - len(l.lstrip())) // 2, l.strip()))
        s.at = 0
        while s.at < len(rows):
            if rows[s.at][0]: raise ValueError('too far in: ' + rows[s.at][1])
            s.html.append('<div class="stack">' + s.read(rows, 0, None, []) + '</div>')
    def find(s, words):
        m = re.match(r'\[([\w:.]+)\]\s*(.*)$', words)
        if m: return special(m.group(1), s.functions), m.group(2)
        title, _, rest = words.partition(': ')
        title = title.rstrip(':')
        if title not in TITLES: raise ValueError('no block is called ' + title)
        return TITLES[title], rest
    def make(s, words, above):       # one block with its fields; returns its number, its shape and its picture
        b, rest = s.find(words); vals = []; id = len(s.nodes) + 1; node = [id, b.id, vals]; s.nodes.append(node); ins = list(b.ins); outs = list(b.outs); given = fields(rest)
        if b.id == 'call':
            if given[0] not in s.functions: raise ValueError('no function ' + given[0])
            ins += [('any', nice(w), '0', []) for w in s.functions[given[0]]]
        if len(given) > len(ins): raise ValueError('too many fields: ' + words)
        show = []
        for i, w in enumerate(given):
            kind, label, usual, options = ins[i]; chip = esc(w)
            m = re.match(r'<\.([\w ]+)>$', w) or re.match(r'<([\[A-Z].*)>(?:\.([\w ]+))?$', w)
            if m and w.startswith('<.'):
                hit = next(((a, k) for a, o in reversed(above) for k, (_, l) in enumerate(o) if l == m.group(1)), None)
                if not hit: raise ValueError('nothing above gives ' + m.group(1))
                s.wires.append((hit[0], hit[1], id, i)); vals.append(usual); chip = '<em>%s</em>' % esc(m.group(1))
            elif m:
                n, vb, picture = s.make(m.group(1), above); names = [l for _, l in vb.outs]
                s.wires.append((n, names.index(m.group(2)) if m.group(2) else 0, id, i)); vals.append(usual); chip = picture + (' <em>%s</em>' % esc(m.group(2)) if m.group(2) else '')
            else:
                if re.search(r'<(\.\w|[A-Z][\w ]+[:>])', w): raise ValueError('a block inside a formula: ' + w)
                if options and w not in options: raise ValueError('%s is none of %s' % (w, options))
                if kind == 'variable' and w not in [v[0] for v in s.vars]: raise ValueError('no variable ' + w)
                vals.append('' if w == '_' else w)
                if w == '_': continue
            show.append('<span class="fill">%s%s</span>' % ('<i>%s</i> ' % esc(label) if label else '', chip))
        while len(vals) < len(ins): vals.append(ins[len(vals)][2])
        title = nice(given[0]) if b.id == 'call' else b.title
        if b.id == 'call': show = show[1:]
        tag = 'span' if b.kind == 'value' else 'div'
        return id, Block(b.id, title, b.kind, ins, outs, b.ways), '<%s class="block" style="--c:#%s"><b>%s</b>%s</%s>' % (tag, b.color, esc(title), ''.join(' ' + x for x in show), tag)
    def read(s, rows, deep, before, above):     # a row of blocks one under the other; before: (block, way) it hangs on
        out = ''
        while s.at < len(rows) and rows[s.at][0] >= deep:
            if rows[s.at][0] > deep: raise ValueError('too far in: ' + rows[s.at][1])
            words = rows[s.at][1]
            if before and before[2] and words.rstrip(':') in before[2] and words.endswith(':'): break
            id, b, picture = s.make(words, above); s.at += 1; above = above + [(id, b.outs)]
            if b.kind == 'event':
                if deep: raise ValueError('an event begins at the left: ' + words)
            elif b.kind == 'do':
                if not before: raise ValueError('nothing starts ' + words)
                s.flows.append((before[0], before[1], id))
            out += picture; before = None
            if b.ways == ['']: before = (id, 0, None)
            ways = [w for w in b.ways if w]
            while s.at < len(rows) and rows[s.at][0] == deep + 1:
                w = rows[s.at][1].rstrip(':')
                if b.ways == ['']: out += '<div class="way">' + s.read(rows, deep + 1, before, above) + '</div>'; before = None; break
                if w not in ways: raise ValueError('%s has no way %s' % (b.title, w))
                s.at += 1; out += '<div class="way"><u>%s</u>%s</div>' % (esc(w), s.read(rows, deep + 2, (id, b.ways.index(w), None), above))
            for w in ('After', 'Done', 'Then'):
                if w in ways: before = (id, b.ways.index(w), None)
            if b.kind == 'event': break
        return out
    def file(s):
        out = ['visual\t1'] + ['var\t%s\t%s\t%s\t%s' % (a, k, v, h) for a, k, v, h in s.vars]
        out += ['\t'.join(['node', str(i), t, '0', '0'] + v) for i, t, v in s.nodes]
        return '\n'.join(out + ['flow\t%d\t%d\t%d' % f for f in s.flows] + ['wire\t%d\t%d\t%d\t%d' % w for w in s.wires]) + '\n'
    def page(s):
        rows = ''.join('<li><b>%s</b> %s%s</li>' % (esc(n), dict(bool='yes or no', slider='slider').get(k, k), ('' if v == '' else ', ' + esc({'true': 'yes', 'false': 'no'}.get(v, v))) + (': ' + esc(h) if h and h != '(hidden)' else '')) for n, k, v, h in s.vars)
        return '<div class="visual" data-copy="%s">%s%s</div>' % (html.escape(s.file()).replace('\n', '&#10;').replace('\t', '&#9;'), '<ul class="vars">%s</ul>' % rows if rows else '', ''.join(s.html))

KINDS = dict(any='any value', number='a number', bool='yes or no', words='words', list='a list', object='an object', objectname='the name of an object', name='a name', names='names', key='a key', pick='a choice', bare='a choice', variable='a variable', function='a function', prefab='a prefab', sound='a sound', scene='a scene', clip='a clip', effect='an effect', screen='a screen', texture='a picture', component='a component', namebare='the name of a value', signalname='the name of a signal', code='Arc', text='words', item='a row of the table items', quest='a row of the table quests', recipe='a row of the table recipes', shop='a row of the table shops', status='a row of the table effects', ability='a row of the table abilities', talk='a talk', table='a table', page='a page', language='a language')
def reference(search):      # the page with every block
    out, heads = [], []; slug = lambda s: re.sub(r'[^a-z0-9]+', '-', s.lower()).strip('-')
    for title, color, about in GROUPS:
        heads.append((2, title, 'group-' + slug(title))); out.append('<section class="group"><h2 id="group-%s">%s</h2><p>%s</p>' % (slug(title), title, esc(about)))
        for b in (b for b in BLOCKS if b.group == title):
            what = {'event': 'Event', 'do': 'Does something', 'value': 'Gives a value', 'note': 'Note'}[b.kind]
            out.append('<article class="part" id="%s"><h3><span class="block" style="--c:#%s"><b>%s</b></span> <small>%s</small></h3><p>%s</p>' % (b.id, color, esc(b.title), what, esc(b.help)))
            rows = ''.join('<tr><td>%s</td><td>%s</td><td>%s</td></tr>' % (esc(l), KINDS[k] + (': ' + ', '.join('<code>%s</code>' % esc(o) for o in opts) if opts else ''), '<code>%s</code>' % esc(u) if u else '') for k, l, u, opts in b.ins)
            if rows: out.append('<div class="wide"><table><thead><tr><th scope="col">Field</th><th scope="col">What goes in</th><th scope="col">At first</th></tr></thead><tbody>%s</tbody></table></div>' % rows)
            tail = []
            if b.outs: tail.append('<strong>Gives</strong> ' + ', '.join('%s (%s)' % (esc(l), KINDS[k]) for k, l in b.outs))
            if any(b.ways): tail.append('<strong>Ways out</strong> ' + ', '.join(map(esc, b.ways)))
            if b.kind == 'do' and not b.ways: tail.append('Nothing can come after it.')
            if tail: out.append('<p class="needs">%s</p>' % '. '.join(tail))
            out.append('</article>')
            search.append([b.title, 'All blocks', 'blocks.html#' + b.id, 'block', b.id.replace('_', ' ') + ' ' + title, b.help + (' Fields: ' + ', '.join(l for _, l, _, _ in b.ins) if b.ins else ''), ''])
        out.append('</section>')
    return '\n'.join(out), heads, len(BLOCKS)
