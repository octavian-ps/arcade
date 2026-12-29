document.documentElement.classList.add('js');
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
