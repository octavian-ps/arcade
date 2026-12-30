// What the blocks of the Shader panel need. material.arc puts it into the scene and the shadow shader, but only
// when something in the game wears a material made of blocks.
vec3 gWorld, gLocal, gN, gV, gBase, gUv; float gEmit;      // the place that is being worked out, see gBegin
float gHash(vec3 p) { p = fract(p * vec3(0.1031, 0.1130, 0.0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z * 7.13); }
vec3 gHash3(vec3 p) { return vec3(gHash(p), gHash(p + 17.3), gHash(p + 41.7)); }
float gNoise(vec3 x) {
  vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(mix(gHash(i), gHash(i + vec3(1,0,0)), f.x), mix(gHash(i + vec3(0,1,0)), gHash(i + vec3(1,1,0)), f.x), f.y),
             mix(mix(gHash(i + vec3(0,0,1)), gHash(i + vec3(1,0,1)), f.x), mix(gHash(i + vec3(0,1,1)), gHash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float gClouds(vec3 p, float fine) {
  float sum = 0.0, all = 0.0, k = 1.0;
  for (int i = 0; i < 6; i++) { if (float(i) >= fine) break; sum += k * gNoise(p); all += k; k *= 0.5; p = p * 2.07 + 11.3; }
  return sum / max(all, 0.001);
}
// x how far to the nearest point, y how far to the edge between two cells, z a number for the cell
vec3 gCells(vec3 p, float wild) {
  vec3 n = floor(p), f = fract(p); float a = 8.0, b = 8.0, id = 0.0;
  for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) for (int k = -1; k <= 1; k++) {
    vec3 g = vec3(i, j, k), r = g + mix(vec3(0.5), gHash3(n + g), wild) - f; float d = dot(r, r);
    if (d < a) { b = a; a = d; id = gHash(n + g + 5.7); } else b = min(b, d);
  }
  return vec3(sqrt(a), sqrt(b) - sqrt(a), id);
}
// two coordinates on the side a place faces, for flat patterns
vec2 gFlat(vec3 p, vec3 n) { vec3 a = abs(n); return a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? p.zy : p.xy); }
vec3 gOnSide(vec3 p) { return vec3(gFlat(p, gN), 0.0); }
float gChecker(vec3 p) { vec3 w = gAA(p), q = floor(p + 0.001); return mix(mod(q.x + q.y + q.z, 2.0), 0.5, smoothstep(0.3, 1.0, max(w.x, max(w.y, w.z)))); }
float gStripes(float v, float wide, float soft) { float w = max(gAA(v), soft * 0.5) + 0.0001, d = abs(fract(v) - 0.5); return mix(smoothstep(wide * 0.5 + w, wide * 0.5 - w, d), wide, smoothstep(0.4, 1.2, w)); }
float gLines(vec3 p, float wide) { vec3 q = abs(fract(p - 0.5) - 0.5), w = gAA(p) + 0.0001; vec2 a = gFlat(q, gN), b = gFlat(w, gN), e = smoothstep(vec2(wide * 0.5) + b, vec2(wide * 0.5) - b, a); return max(e.x, e.y); }
float gDots(vec3 p, float big) { vec2 q = gFlat(fract(p) - 0.5, gN); float d = length(q), w = gAA(d) + 0.001; return smoothstep(big * 0.5 + w, big * 0.5 - w, d); }
// x = 1 in the joint, y a number for the stone
vec3 gBricks(vec3 p, float wide, float high, float joint, float shift) {
  vec2 size = max(vec2(wide, high), 0.001), q = gFlat(p, gN) / size; q.x += shift * mod(floor(q.y), 2.0);
  vec2 n = floor(q), f = abs(fract(q) - 0.5) * size, w = gAA(q) * size + 0.002, e = smoothstep(size * 0.5 - joint - w, size * 0.5 - joint + w, f);
  return vec3(max(e.x, e.y), gHash(vec3(n, 3.0)), 0.0);
}
vec3 gGradient(float t, vec3 a, vec3 b, vec3 c) { t = clamp(t, 0.0, 1.0); return t < 0.5 ? mix(a, b, t * 2.0) : mix(b, c, t * 2.0 - 1.0); }
float gRing(vec3 p) { return length(gFlat(p, gN)); }
float gWaves(vec3 p, float t) { return 0.5 * sin(p.x * 1.0 + t) + 0.3 * sin(p.x * 0.6 - p.z * 1.7 + t * 1.3) + 0.2 * sin(p.z * 2.6 + p.x * 1.1 + t * 1.9); }
vec3 gWind(vec3 at, float high, float strong, float t) {
  float gust = 0.6 + 0.4 * sin(t * 0.7 + dot(at.xz, vec2(0.23, 0.17))), k = strong * high * high;
  return k * gust * vec3(0.6 + 0.4 * sin(t * 2.3 + at.x + at.y), -0.15 * high, 0.4 * sin(t * 1.9 + at.z));
}
vec3 gTurn(vec3 uv, vec3 mid, float a) { float c = cos(a), s = sin(a); vec2 q = uv.xy - mid.xy; return vec3(c * q.x - s * q.y, s * q.x + c * q.y, 0.0) + vec3(mid.xy, uv.z); }
vec3 gTwirl(vec3 uv, vec3 mid, float strong) { return gTurn(uv, mid, strong * length(uv.xy - mid.xy) * 6.2832); }
vec3 gSaturate(vec3 c, float k) { return max(mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, k), 0.0); }
vec3 gHue(vec3 c, float turn) { float a = turn * 6.2832; vec3 k = vec3(0.57735); return max(c * cos(a) + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cos(a)), 0.0); }
vec3 gAllSides(sampler2D s, vec3 p, vec3 n) { vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z; return gTex(s, p.zy).rgb * w.x + gTex(s, p.xz).rgb * w.y + gTex(s, p.xy).rgb * w.z; }
vec3 gNormalize(vec3 v) { return v / max(length(v), 0.00001); }
