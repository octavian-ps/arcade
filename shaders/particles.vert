#version 130
#extension GL_ARB_draw_instanced : enable
// Every particle is worked out from its birth, each time anew: nothing is kept between two pictures.
uniform ivec4 uP[44];                        // one layer of an effect in thousandths, see fx_ready in core/effects.arc
uniform ivec4 uPath[17];                     // where the effect was: now, and at the last steps, in millimetres
uniform ivec4 uBox[48];                      // solid boxes: middle and roundness, half size, two of the axes
uniform vec3 uClock, uTrack, uSide, uTop, uFront, uEye, uTint, uLight, uAir, uSizes, uLandPos;
out vec2 vAt; out vec4 vInk, vMore; out vec2 vDeep;
//LAND
vec4 p(int i) { return vec4(uP[i]) * 0.001; }
vec3 where_(int i) { return vec3(uPath[i].xyz) * 0.001; }
vec4 dice(vec2 q) { vec4 r = fract(q.xyxy * vec4(0.1031, 0.1030, 0.0973, 0.1099)); r += dot(r, r.wzxy + 33.33); return fract((r.xxyz + r.yzzw) * r.zywx); }
vec4 along(int from, float t) { float x = clamp(t, 0.0, 1.0) * 15.0; int i = int(min(floor(x), 14.0)); return mix(p(from + i), p(from + i + 1), x - float(i)); }
vec3 flow(vec3 q, float t) { return vec3(sin(q.y * 1.7 + t) + cos(q.z * 2.3 - t * 0.7), 0.6 * (sin(q.z * 1.9 - t) + cos(q.x * 2.1 + t * 0.8)), sin(q.x * 1.5 + t * 0.9) + cos(q.y * 2.6 - t)); }
void hide() { gl_Position = vec4(0.0, 0.0, 9.0, 1.0); vAt = vec2(0.0); vInk = vMore = vec4(0.0); vDeep = vec2(1.0); }
// Does the step from a to b run into something? Gives the way it faces, and moves b to where it was hit.
bool meets(vec3 a, inout vec3 b, out vec3 n) {
  bool hit = false; n = vec3(0.0, 1.0, 0.0);
  if (uLandPos.x > -90000.0) {
    vec3 q = b - uLandPos; vec2 g = (q.xz / uLandSize.xz + 0.5) * uCells.xy;
    if (g.x > 0.0 && g.y > 0.0 && g.x < uCells.x && g.y < uCells.y) { float h = landHeight(g); if (q.y < h && q.y > h - 3.0) { b.y = uLandPos.y + h + 0.01; n = landNormal(ivec2(g + 0.5)); hit = true; } }
  }
  for (int i = 0; i < int(uSizes.y + 0.5); i++) {
    vec3 m = vec3(uBox[i * 4].xyz) * 0.001, e = vec3(uBox[i * 4 + 1].xyz) * 0.001, x = vec3(uBox[i * 4 + 2].xyz) * 0.001, y = vec3(uBox[i * 4 + 3].xyz) * 0.001, z = cross(x, y);
    vec3 s = a - m, d = b - a; s = vec3(dot(s, x), dot(s, y), dot(s, z)); d = vec3(dot(d, x), dot(d, y), dot(d, z));
    vec3 o; 
    if (uBox[i * 4].w > 0) { vec3 u = (s + d) / e; float l = length(u); if (l >= 1.0) continue; o = normalize(u / e); b = m + (x * u.x * e.x + y * u.y * e.y + z * u.z * e.z) / max(l, 0.001) * 1.002; }
    else {
      d += vec3(equal(d, vec3(0.0))) * 1e-6; vec3 t0 = (-e * sign(d) - s) / d, t1 = (e * sign(d) - s) / d; float near = max(t0.x, max(t0.y, t0.z)), far = min(t1.x, min(t1.y, t1.z));
      if (near > 1.0 || far < 0.0 || near > far) continue;
      if (near >= -0.001) { o = near == t0.x ? vec3(-sign(d.x), 0.0, 0.0) : near == t0.y ? vec3(0.0, -sign(d.y), 0.0) : vec3(0.0, 0.0, -sign(d.z)); vec3 u = s + d * near + o * 0.002; b = m + x * u.x + y * u.y + z * u.z; }
      else { vec3 u = s + d, k = e - abs(u); if (min(k.x, min(k.y, k.z)) < 0.0) continue; o = k.y < k.x && k.y < k.z ? vec3(0.0, sign(u.y), 0.0) : k.x < k.z ? vec3(sign(u.x), 0.0, 0.0) : vec3(0.0, 0.0, sign(u.z)); u += o * (min(k.x, min(k.y, k.z)) + 0.002); b = m + x * u.x + y * u.y + z * u.z; }
    }
    n = x * o.x + y * o.y + z * o.z; hit = true;
  }
  return hit;
}
void main() {
  vec4 area = p(0), send = p(1), time = p(2), fast = p(3), push = p(4), bend = p(5), touch = p(6), big = p(7), ink = p(8), sheet = p(9), many = p(10), step_ = p(11);
  float id = float(gl_InstanceIDARB), T = uClock.x - send.w, born, turn = 0.0;
  if (id < many.x) { turn = floor((T * send.y - id) / many.x); born = (id + turn * many.x) / send.y; if (time.y < 0.5 && born >= time.x) { hide(); return; } }
  else { float g = floor((id - many.x) / many.y); if (time.y > 0.5) turn = floor((T / time.x - g) / many.z) * many.z + g; else if (g > 0.0) { hide(); return; } born = turn * time.x; }
  vec2 seed = vec2(id + step_.z * 17.0, mod(turn, 4093.0) + uClock.z);
  vec4 r = dice(seed), r2 = dice(seed + 191.7), r3 = dice(seed + 57.3);
  float age = T - born, life = max(time.z * (1.0 - time.w * r.x), 0.01), scale = uSizes.x;
  if (turn < 0.0 || age < 0.0 || age >= life || born + send.w > uClock.y) { hide(); return; }
  // where it is born, and the way it flies
  mat3 frame = mat3(uSide, uTop, uFront); vec3 home = where_(0);
  if (bend.w < 0.5 && uTrack.z > 0.5) {
    float at = born + send.w, back = (uTrack.x - at) / uTrack.y;
    if (back <= 0.0) home = mix(where_(1), home, clamp((at - uTrack.x) / max(uClock.x - uTrack.x, 0.0001), 0.0, 1.0));
    else { int i = int(min(floor(back), 14.0)); home = mix(where_(1 + i), where_(2 + i), clamp(back - float(i), 0.0, 1.0)); }
  }
  float a = r.y * 6.2832, up = r.z * 2.0 - 1.0, o = sqrt(1.0 - up * up); vec3 ball = vec3(cos(a) * o, up, sin(a) * o), at = vec3(0.0), way = ball; int form = int(area.x + 0.5);
  if (form == 1) at = ball * pow(r.w, 0.3333) * area.y;
  else if (form == 2) { vec2 d = vec2(cos(a), sin(a)) * sqrt(r.w); float t = radians(clamp(send.x, 0.0, 89.0)) * sqrt(r.w); at = vec3(d.x, 0.0, d.y) * area.y; way = vec3(cos(a) * sin(t), cos(t), sin(a) * sin(t)); }
  else if (form == 3) { at = (r.yzw - 0.5) * area.yzw; way = vec3(0.0, 1.0, 0.0); }
  else if (form == 4) { way = vec3(cos(a), 0.0, sin(a)); at = way * area.y + ball * area.z * r.w; }
  vec3 pos = home + frame * at * scale, vel = frame * way * fast.x * scale * (1.0 - fast.y * r2.x), wind = push.xyz * scale, move = vel; bool still = false;
  float t = 0.0, h = step_.x;
  for (int i = 0; i < 42; i++) {
    if (t >= age - 0.00001 || still) break;
    float dt = min(h, age - t); vec3 from = pos, off = pos - home;
    vel.y -= fast.z * uSizes.z * dt * scale; vel *= exp(-fast.w * dt);
    if (push.w > 0.0) vel += flow(pos / max(bend.x * scale, 0.01) + r3.xyz * 0.8, (born + t) * 0.9) * push.w * scale * dt;
    if (bend.z != 0.0) vel -= normalize(off + vec3(0.0001)) * bend.z * scale * dt;
    move = (vel + wind + cross(uTop, off) * radians(bend.y)) * along(28, t / life).y;
    pos += move * dt; t += dt;
    vec3 n;
    if (touch.x > 0.5 && meets(from, pos, n)) {
      if (touch.x > 2.5) { hide(); return; }
      if (touch.x > 1.5) { still = true; move = n * 0.001; }
      else { float into = dot(vel, n); if (into < 0.0) { vel -= n * into * (1.0 + touch.y); vel = mix(n * dot(vel, n), vel, 0.8); } }
    }
  }
  // how it looks at this moment of its life
  float part = age / life; vec4 paint = along(12, part), form2 = along(28, part);
  float size = big.x * scale * (1.0 - big.y * r2.y) * form2.x, spin = radians(big.w * (r2.z * 2.0 - 1.0) * 360.0 * 0.5 + big.z * age * (r2.w > 0.5 ? 1.0 : -1.0));
  mat4 P = gl_ProjectionMatrix; vec3 right = normalize(vec3(P[0][0], P[1][0], P[2][0])), top = normalize(vec3(P[0][1], P[1][1], P[2][1]));
  vec2 c = gl_Vertex.xy; vAt = c; vec2 q = mat2(cos(spin), sin(spin), -sin(spin), cos(spin)) * c * size * 0.5; vec3 v;
  if (ink.w > 0.5) v = pos + normalize(uSide) * q.x + normalize(uFront) * q.y;
  else if (touch.w > 0.0 && length(move) > 0.01) { vec3 d = normalize(move), s = normalize(cross(d, uEye - pos) + vec3(0.00001)); v = pos + s * c.x * size * 0.5 + d * c.y * (size * 0.5 + length(move) * touch.w * 0.05); }
  else v = pos + right * q.x + top * q.y;
  float far = length(uEye - pos), haze = max(far - uAir.y, 0.0), veil = (1.0 - exp(-haze * haze * uAir.x * uAir.x)) * uAir.z;
  vec3 col = paint.rgb * uTint * mix(vec3(1.0), uLight, ink.z) * ink.y * (1.0 - sheet.z * r3.w);
  vInk = vec4(col, clamp(paint.a * many.w, 0.0, 1.0) * (1.0 - veil) * smoothstep(0.15, 0.6, far));
  float cells = max(sheet.x * sheet.y, 1.0); vMore = vec4(touch.z, r3.x, floor(sheet.w > 0.5 ? r3.y * cells : part * cells), part);
  gl_Position = P * vec4(v, 1.0); bool flat_ = abs(P[0][3]) + abs(P[1][3]) + abs(P[2][3]) < 0.5;      // a camera without perspective
  vDeep = vec2(flat_ ? (gl_Position.z * 0.5 + 0.5) * 600.0 : gl_Position.w, touch.x > 0.5 ? 0.02 : clamp(size * 0.35, 0.01, 1.5));   // what lands on things must not fade there
}
