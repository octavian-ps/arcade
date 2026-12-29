document.documentElement.classList.add('js');
const root = document.documentElement, make = (tag, words, cls) => { const e = document.createElement(tag); if (words) e.textContent = words; if (cls) e.className = cls; return e; };
const theme = document.querySelector('.theme');
if (theme) {
  const say = () => { const dark = root.dataset.theme === 'dark'; theme.textContent = dark ? 'Light' : 'Dark'; theme.setAttribute('aria-label', dark ? 'Switch to the light page' : 'Switch to the dark page'); };
  theme.onclick = () => { root.dataset.theme = root.dataset.theme === 'dark' ? 'light' : 'dark'; try { localStorage.theme = root.dataset.theme; } catch {} theme.dataset.chosen = 1; say(); };
  if (new URLSearchParams(location.search).get('theme')) theme.dataset.chosen = 1;
  say();
  // Pages opened from the disk may not share their memory, so a chosen theme travels along in the link
  if (location.protocol === 'file:') addEventListener('click', e => {
    const a = e.target.closest?.('a[href]');
    if (a && theme.dataset.chosen && a.protocol === 'file:' && a.pathname !== location.pathname) { const u = new URL(a.href); u.searchParams.set('theme', root.dataset.theme); a.href = u; }
  }, true);
}
async function copy(words, button) {
  try { await navigator.clipboard.writeText(words); } catch { const t = make('textarea', words); button.after(t); t.select(); document.execCommand('copy'); t.remove(); }
  button.textContent = 'Copied'; button.classList.add('done'); setTimeout(() => { button.textContent = 'Copy'; button.classList.remove('done'); }, 1500);
}
for (const pre of document.querySelectorAll('main pre.code')) {
  const box = make('div', '', 'codebox'), b = make('button', 'Copy', 'copy'); b.type = 'button'; b.onclick = () => copy(pre.textContent, b);
  if (pre.nextElementSibling?.matches('pre.out')) continue;
  pre.replaceWith(box); box.append(pre, b);
}

for (const v of document.querySelectorAll('.visual')) {      // the text the Visual panel understands
  const b = make('button', 'Copy', 'copy'); b.type = 'button'; b.onclick = () => copy(v.dataset.copy, b); v.append(b);
}

// ---- search: / or Ctrl+K on every page ----
const EMPTY = new Set('how to do i can a an the my of in on is it with make get use code when what for and or from something'.split(' '));
const plain = s => s.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');
const split = s => plain(s).split(/[^a-z0-9_]+/).filter(Boolean);
// one letter wrong, missing, too many or two swapped
function close(a, b) {
  if (Math.abs(a.length - b.length) > 1) return false;
  let i = 0; while (i < a.length && a[i] === b[i]) i++;
  const x = a.slice(i), y = b.slice(i);
  return x.slice(1) === y.slice(1) || x === y.slice(1) || x.slice(1) === y || (x[0] === y[1] && x[1] === y[0] && x.slice(2) === y.slice(2));
}
const stem = w => w.length > 4 ? w.replace(/(ing|ies|es|ed|s)$/, '') : w.length > 3 ? w.replace(/s$/, '') : w;
function weigh(words, w, typo) {
  let best = 0;
  for (const o of words) {
    const s = o === w ? 1 : stem(o) === stem(w) ? .9 : o.startsWith(w) ? .7 : w.length > 3 && o.includes(w) ? .4 : typo && w.length > 3 && close(o, w) ? .5 : 0;
    if (s > best) best = s;
  }
  return best;
}
const KIND = { made: 1.6, how: 1.5, block: 1.05, error: 1.15, page: 1.2, component: 1.1, text: 1, command: 1, setting: .8 };
const NAMES = { made: 'With blocks', how: 'In code', block: 'Block', error: 'Error', component: 'Component', command: 'Command', setting: 'Setting' };
function look(query) {
  let words = split(query); const wanted = words.filter(w => !EMPTY.has(w)); if (wanted.length) words = wanted;
  if (!words.length) return [];
  for (const typo of [false, true]) {
    const out = [];
    for (const e of SEARCH) {
      e.w ??= [split(e[0]), split(e[4]), split(e[5]), split(e[6])];
      let sum = 0, met = 0;
      for (const w of words) { const s = Math.max(10 * weigh(e.w[0], w, typo), 6 * weigh(e.w[1], w, typo), 2 * weigh(e.w[2], w, false), 1.5 * weigh(e.w[3], w, false)); sum += s; met += s > 0; }
      if (!met) continue;
      if (plain(e[0]) === plain(query.trim())) sum += 12;
      if (plain(e[5]).includes(plain(query.trim()))) sum += 4;
      out.push([sum * KIND[e[3]] * (met / words.length) ** 3 / (1 + e.w[0].length * .02), met, e]);
    }
    out.sort((a, b) => b[0] - a[0]);
    if (out.length && (typo || out[0][1] === words.length)) return out.slice(0, 30).map(o => o[2]);
  }
  return [];
}
let box, field, list, hits = [], at = 0;
function marked(words, query) {      // the found words get a background
  const p = document.createDocumentFragment(), w = split(query).filter(x => x.length > 1 && !EMPTY.has(x)); if (!w.length) { p.append(words); return p; }
  words.split(new RegExp('\\b(' + w.join('|') + ')', 'i')).forEach((s, i) => p.append(i % 2 ? make('mark', s) : s)); return p;
}
function choose(n, scroll) {
  at = Math.max(0, Math.min(hits.length - 1, n));
  [...list.children].forEach((li, i) => {
    li.classList.toggle('on', i === at); li.querySelector('.codebox')?.remove();
    if (i === at && hits[i] && hits[i][6]) { const c = make('div', '', 'codebox'), pre = make('pre', hits[i][6]), b = make('button', 'Copy', 'copy'); b.type = 'button'; b.onclick = () => copy(hits[i][7] || hits[i][6], b); c.append(pre, b); li.append(c); }
    if (i === at && scroll) li.scrollIntoView({ block: 'nearest' });
  });
}
function answer() {
  const q = field.value; hits = look(q); list.replaceChildren(); list.scrollTop = 0;
  if (!hits.length) { const li = make('li'); li.append(make('p', q.trim() ? 'Nothing found. Try one simple word, such as jump, door or null.' : 'Ask as you would ask a person: "how do I jump twice", "enemy follows player", "Index out of range". Commands, components and settings are in here too.', 'none')); list.append(li); return; }
  hits.forEach((e, i) => {
    const li = make('li'), a = make('a'), t = make('b'), p = make('p'); a.href = e[2]; t.append(marked(e[0], q));
    let first; const words = e[5]; first = Math.max(0, words.toLowerCase().search(new RegExp(split(q).filter(x => !EMPTY.has(x)).join('|') || '$^', 'i')) - 60);
    if (first) first = words.indexOf(' ', first) + 1;
    p.append(marked((first ? '... ' : '') + words.slice(first, first + 170) + (words.length > first + 170 ? ' ...' : ''), q));
    a.append(make('span', NAMES[e[3]] || (e[3] === 'page' ? 'Page' : e[1]), 'where'), t, p); a.onmousemove = () => { if (at !== i) choose(i); }; a.onclick = () => box.close(); li.append(a); list.append(li);
  });
  choose(0);
}
function openSearch() {
  if (!box) {
    box = make('dialog', '', 'search'); box.setAttribute('aria-label', 'Search the manual'); const form = make('form'), shut = make('button', 'Close'); field = make('input'); field.type = 'search'; field.placeholder = 'How do I ...'; field.setAttribute('aria-label', 'What are you looking for?'); shut.type = 'button';
    list = make('ul'); form.append(field, shut); box.append(form, list); document.body.append(box);
    shut.onclick = () => box.close(); box.onclick = e => { if (e.target === box) box.close(); };
    field.oninput = () => window.SEARCH && answer(); form.onsubmit = e => { e.preventDefault(); list.children[at]?.querySelector('a')?.click(); };
    field.onkeydown = e => { const d = { ArrowDown: 1, ArrowUp: -1 }[e.key]; if (d && hits.length) { e.preventDefault(); choose(at + d, true); } };
    const s = make('script'); s.src = 'files/search.js'; s.onload = answer; s.onerror = () => list.replaceChildren(make('li', 'The file search.js is missing. Build the manual again.')); document.head.append(s);
  }
  if (!box.open) box.showModal(); field.select();
}
const seek = document.querySelector('.seek');
if (seek) {
  seek.onclick = openSearch;
  addEventListener('keydown', e => { if ((e.key === '/' && !/INPUT|TEXTAREA/.test(document.activeElement.tagName)) || (e.key === 'k' && (e.ctrlKey || e.metaKey))) { e.preventDefault(); openSearch(); } });
}
const menu = document.querySelector('.menu'), pages = document.getElementById('pages');
if (menu) menu.onclick = () => menu.setAttribute('aria-expanded', pages.classList.toggle('open'));
const find = document.getElementById('find');
if (find) find.oninput = () => {
  const words = find.value.toLowerCase().split(/\s+/).filter(Boolean); let any = false;
  for (const g of document.querySelectorAll('.group')) {
    let left = 0;
    for (const p of g.querySelectorAll('.part')) { const hit = words.every(w => (g.querySelector('h2').textContent + p.textContent).toLowerCase().includes(w)); p.hidden = !hit; left += hit; }
    g.hidden = !left; any = any || left > 0;
  }
  document.getElementById('none').hidden = any;
};
// The arc: jumps from the pole at the right edge to the pointer.
const c = document.querySelector('.hero canvas');
if (c) {
  const x = c.getContext('2d'), still = matchMedia('(prefers-reduced-motion: reduce)').matches;
  let w, h, to = null, seen = true, last = 0;
  const size = () => { const d = Math.min(devicePixelRatio, 2); w = c.clientWidth; h = c.clientHeight; c.width = w * d; c.height = h * d; x.setTransform(d, 0, 0, d, 0, 0); if (still) draw(); };
  function bolt(a, b, rough) {
    let p = [a, b];
    for (let k = 0; k < 7; k++, rough /= 1.9) p = p.flatMap((q, i) => { if (!i) return [q]; const o = p[i - 1]; return [[(o[0] + q[0]) / 2 + (Math.random() - .5) * rough, (o[1] + q[1]) / 2 + (Math.random() - .5) * rough], q]; });
    return p;
  }
  function stroke(p, wide, col) { x.lineWidth = wide; x.strokeStyle = col; x.beginPath(); p.forEach((q, i) => i ? x.lineTo(...q) : x.moveTo(...q)); x.stroke(); }
  function draw() {
    x.clearRect(0, 0, w, h); x.lineJoin = 'round';
    const a = [w * .97, h * .12], b = to || (w < 800 ? [w * .8, h * .66] : [w * .62, h * .5]);
    const g = x.createRadialGradient(...b, 0, ...b, 260); g.addColorStop(0, '#a9d8ff40'); g.addColorStop(1, '#a9d8ff00'); x.fillStyle = g; x.fillRect(0, 0, w, h);
    const p = bolt(a, b, Math.hypot(a[0] - b[0], a[1] - b[1]) * .32), q = p[60 + Math.random() * 40 | 0];
    stroke(p, 14, '#8fc9ff22'); stroke(p, 6, '#8fc9ff55'); stroke(p, 2, '#fff');
    stroke(bolt(q, [q[0] + (Math.random() - .5) * 180, q[1] + 60 + Math.random() * 90], 50), 1, '#cfe8ffaa');
    for (const e of [a, b]) { x.fillStyle = '#fff'; x.beginPath(); x.arc(...e, 6, 0, 7); x.fill(); }
  }
  const run = t => { if (!seen || document.hidden) return; if (t - last > 70) { last = t; draw(); } requestAnimationFrame(run); };
  c.parentElement.onpointermove = e => { const r = c.getBoundingClientRect(); to = [e.clientX - r.left, e.clientY - r.top]; };
  c.parentElement.onpointerleave = () => to = null;
  addEventListener('resize', size); size();
  if (!still) { new IntersectionObserver(([e]) => { seen = e.isIntersecting; if (seen) requestAnimationFrame(run); }).observe(c); document.onvisibilitychange = () => requestAnimationFrame(run); }
}
