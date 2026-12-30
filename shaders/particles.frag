#version 130
in vec2 vAt; in vec4 vInk, vMore; in vec2 vDeep;
uniform sampler2D uOwn, uDeep; uniform vec3 uView;
uniform ivec4 uP[44];
float grain(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); vec4 n = i.xxxx + vec4(0.0, 1.0, 0.0, 1.0) + (i.yyyy + vec4(0.0, 0.0, 1.0, 1.0)) * 57.0; n = fract(sin(mod(n, 911.0) * 12.9898) * 43758.5453); return mix(mix(n.x, n.y, f.x), mix(n.z, n.w, f.x), f.y); }
float cloud(vec2 q) { return grain(q) * 0.55 + grain(q * 2.1 + 7.0) * 0.3 + grain(q * 4.3 + 3.0) * 0.15; }
void main() {
  if (vInk.a < 0.002) discard;
  int kind = int(vMore.x + 0.5); vec2 q = vAt; float r = length(q), a = atan(q.y, q.x), k = 0.0; vec3 col = vInk.rgb; vec2 shift = vec2(vMore.y * 40.0, vMore.y * 17.0);
  if (kind == 0) k = pow(max(1.0 - r, 0.0), 1.6);
  else if (kind == 1) { float n = cloud(q * 1.7 + shift + vMore.w * 0.7); k = smoothstep(1.0, 0.15, r + (n - 0.45) * 0.9) * (0.55 + 0.6 * n) * smoothstep(1.0, 0.8, r); col *= 0.75 + 0.5 * cloud(q * 1.7 + shift + vec2(-0.12, 0.2)); }
  else if (kind == 2) { vec2 f = vec2(q.x * (1.1 + 0.5 * q.y), q.y); f.x += (cloud(vec2(q.x * 1.5, q.y * 1.6 - vMore.w * 3.0) + shift) - 0.5) * 0.9 * (q.y * 0.5 + 0.6); k = smoothstep(0.95, 0.1, length(f * vec2(1.35, 1.0)) + 0.25 * max(q.y, 0.0)); col *= 0.7 + 0.8 * k; }
  else if (kind == 3) { k = pow(max(1.0 - abs(q.x), 0.0), 3.0) * smoothstep(1.0, 0.5, abs(q.y)); col = mix(col, vec3(1.0) * max(col.r, max(col.g, col.b)), pow(max(1.0 - abs(q.x) * 2.5, 0.0), 2.0) * 0.7); }
  else if (kind == 4) { float s = max(pow(max(1.0 - abs(q.x) * 1.1, 0.0), 3.0) * pow(max(1.0 - abs(q.y) * 7.0, 0.0), 1.5), pow(max(1.0 - abs(q.y) * 1.1, 0.0), 3.0) * pow(max(1.0 - abs(q.x) * 7.0, 0.0), 1.5)); k = min(s * 1.4 + pow(max(1.0 - r * 1.5, 0.0), 3.0), 1.0); }
  else if (kind == 5) k = smoothstep(1.0, 0.92, r) * smoothstep(0.55, 0.95, r);
  else if (kind == 6) { float s = abs(mod(a + 0.5236, 1.0472) - 0.5236); vec2 u = vec2(cos(s), sin(s)) * r; k = smoothstep(0.09, 0.03, u.y) * step(u.x, 0.92); for (int i = 0; i < 2; i++) { vec2 b = u - vec2(0.42 + 0.26 * float(i), 0.0); k = max(k, smoothstep(0.08, 0.02, abs(b.y * 0.5 - b.x * 0.866)) * step(0.0, b.y) * step(b.y, 0.26 - 0.08 * float(i))); } }
  else if (kind == 7) k = pow(max(1.0 - abs(q.x), 0.0), 1.5) * smoothstep(-1.0, 0.7, -q.y) * smoothstep(1.0, 0.8, r) ;
  else if (kind == 8) { float w = 0.55 * (1.0 - q.y * q.y) * (0.8 - 0.3 * q.y); k = smoothstep(w, w - 0.06, abs(q.x)); col *= 0.8 + 0.4 * smoothstep(0.0, 0.05, abs(q.x)) - 0.25 * step(0.0, q.x); }
  else if (kind == 9) k = step(max(abs(q.x), abs(q.y)), 0.96);
  else if (kind == 10) { k = smoothstep(1.0, 0.94, r) * (0.12 + 0.75 * pow(r, 5.0)); float s = smoothstep(0.24, 0.12, length(q - vec2(-0.4, 0.45))); k = max(k, s); col = mix(col, vec3(1.0), s); }
  else { vec4 s = vec4(uP[9]) * 0.001; vec2 u = q * vec2(0.5, -0.5) + 0.5; vec4 t = texture2D(uOwn, (u + vec2(mod(vMore.z, s.x), floor(vMore.z / s.x))) / s.xy); k = t.a; col *= t.rgb; }
  float d = texture2D(uDeep, (gl_FragCoord.xy - uView.xy) / vec2(textureSize(uDeep, 0))).r;       // soft where it goes into the floor or a wall
  mat4 P = gl_ProjectionMatrix; d = abs(P[0][3]) + abs(P[1][3]) + abs(P[2][3]) < 0.5 ? d * 600.0 : 30.0 / (600.0 - d * 599.95); k *= clamp((d - vDeep.x) / vDeep.y, 0.0, 1.0);
  if (uView.z > 0.5) col = pow(max(col, 0.0), vec3(2.2)) * 1.4;                                  // Graphics: Modern counts in light, not in colours of the screen
  gl_FragColor = vec4(col, vInk.a * k);
}
