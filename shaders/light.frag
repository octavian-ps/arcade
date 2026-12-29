#version 130
#extension GL_ARB_explicit_attrib_location : require
// Everything around the light that needs a sheet over a picture, see light.arc
in vec2 uv;
uniform float uMode;                          // 0 what probes saw, 1 how far they saw, 2 dark corners, 3 smooths them, 4 puts light into the air
uniform sampler2D uTiles;                     // the six views of every probe, side by side; or a depth picture; or what mode 2 and scene.frag made
uniform sampler2D uSecond;
uniform vec3 uGiMin, uGiStep, uGiCount;
uniform vec3 uFrom;                           // first row and layer of probes in this load, pixels per view
uniform float uExposure, uCurve;
uniform float uBaked;                         // lamps that exist only in the probes
uniform vec3 uLampPos[32], uLampCol[32], uLampDir[32], uLampCone[32];
uniform vec3 uOpen, uCornerSet, uSize;        // wide, high, -; reach in metres, places, strength; pixels
layout(location = 0) out vec4 out0;
layout(location = 1) out vec4 out1;
layout(location = 2) out vec4 out2;
const vec3 RIGHT[6] = vec3[6](vec3(0,0,-1), vec3(0,0,1), vec3(1,0,0), vec3(1,0,0), vec3(1,0,0), vec3(-1,0,0));
const vec3 UP[6] = vec3[6](vec3(0,-1,0), vec3(0,-1,0), vec3(0,0,1), vec3(0,0,-1), vec3(0,-1,0), vec3(0,-1,0));
const vec3 AHEAD[6] = vec3[6](vec3(1,0,0), vec3(-1,0,0), vec3(0,1,0), vec3(0,-1,0), vec3(0,0,1), vec3(0,0,-1));
ivec2 corner(ivec2 probe, int side) { int f = int(uFrom.z + 0.5); return ivec2(probe.x * 3 + side - side / 3 * 3, probe.y * 2 + side / 3) * f; }
float dice(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
float metres(vec2 q) { return 60.0 / (600.05 - (texture2D(uTiles, q).r * 2.0 - 1.0) * 599.95); }
vec3 place(vec2 q) { float z = metres(q); return vec3((q * 2.0 - 1.0) * uOpen.xy * z, z); }
vec3 unfold(vec2 q) { q = q * 2.0 - 1.0; vec3 d = vec3(q, 1.0 - abs(q.x) - abs(q.y)); if (d.z < 0.0) d.xy = (1.0 - abs(d.yx)) * vec2(d.x < 0.0 ? -1.0 : 1.0, d.y < 0.0 ? -1.0 : 1.0); return normalize(d); }
vec3 tone(vec3 c) { c *= uExposure;
  if (uCurve > 1.5) return pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2));
  if (uCurve > 0.5) return pow(c / (1.0 + c), vec3(1.0 / 2.2));
  c = c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14); return pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2)); }
void main() {
  int f = int(uFrom.z + 0.5); out1 = out2 = vec4(0.0);
  if (uMode < 0.5) {
    ivec2 probe = ivec2(gl_FragCoord.xy) - ivec2(0, int(uFrom.x + 0.5)); vec4 r = vec4(0.0), g = r, b = r; float all = 0.0;
    for (int s = 0; s < 6; s++) { ivec2 c0 = corner(probe, s);
      for (int y = 0; y < f; y++) for (int x = 0; x < f; x++) {
        vec2 q = (vec2(x, y) + 0.5) / float(f) * 2.0 - 1.0; float w = 1.0 / pow(1.0 + dot(q, q), 1.5); vec3 d = normalize(AHEAD[s] + RIGHT[s] * q.x + UP[s] * q.y);
        vec3 c = min(texelFetch(uTiles, c0 + ivec2(x, y), 0).rgb, 60.0) * w; vec4 k = vec4(1.0, d); r += c.r * k; g += c.g * k; b += c.b * k; all += w;
      } }
    r /= all; g /= all; b /= all; vec3 at = uGiMin + vec3(vec2(probe.x, float(probe.y) + uFrom.x), uFrom.y) * uGiStep;
    for (int i = 0; i < 32; i++) {                                                 // lamps that are only baked shine straight onto the probe
      if (float(i) >= uBaked) break;
      vec3 d = uLampPos[i] - at; float r2 = dot(d, d), far = sqrt(r2), k = uLampCone[i].x, end = clamp(1.0 - r2 * r2 * k * k * 0.02, 0.0, 1.0); d /= far + 0.0001;
      vec3 c = uLampCol[i] / (1.0 + r2 * k) * end * end * 0.25;
      if (uLampCone[i].y > -1.5) { float q = clamp((dot(d, uLampDir[i]) - uLampCone[i].y) * uLampCone[i].z, 0.0, 1.0); c *= q * q; }
      if (max(c.r, max(c.g, c.b)) < 0.0002) continue;
      for (int s = 0; s < 6; s++) { float z = dot(d, AHEAD[s]); vec2 q = vec2(dot(d, RIGHT[s]), dot(d, UP[s])) / z;
        if (z > 0.0 && max(abs(q.x), abs(q.y)) <= 1.0) { ivec2 t = min(ivec2((q * 0.5 + 0.5) * float(f)), ivec2(f - 1)); if (abs(texelFetch(uTiles, corner(probe, s) + t, 0).a) < far - 0.25) c = vec3(0.0); break; } }
      vec4 k4 = vec4(1.0, d); r += c.r * k4; g += c.g * k4; b += c.b * k4;
    }
    out0 = r; out1 = g; out2 = b;
  } else if (uMode < 1.5) {
    ivec2 px = ivec2(gl_FragCoord.xy) - ivec2(0, int(uFrom.x + 0.5) * 8), probe = px / 8; vec3 d = unfold((vec2(px - probe * 8) + 0.5) / 8.0); float most = length(uGiStep) * 1.5, all = 0.0, back = 0.0, n = 0.0; vec2 sum = vec2(0.0);
    for (int s = 0; s < 6; s++) { ivec2 c0 = corner(probe, s);
      for (int y = 0; y < f; y++) for (int x = 0; x < f; x++) {
        vec2 q = (vec2(x, y) + 0.5) / float(f) * 2.0 - 1.0; vec3 e = normalize(AHEAD[s] + RIGHT[s] * q.x + UP[s] * q.y); float z = texelFetch(uTiles, c0 + ivec2(x, y), 0).a;
        back += step(z, 0.0); n += 1.0; float w = pow(max(dot(d, e), 0.0), 40.0); if (w > 0.0001) { z = min(abs(z), most); sum += w * vec2(z, z * z); all += w; }
      } }
    out0 = vec4(sum / max(all, 0.0001), back / n > 0.22 ? 0.0 : 1.0, 1.0);                 // inside a wall a probe sees the backs of things and does not count
  } else if (uMode < 2.5) {
    vec3 p = place(uv), dx = dFdx(p), dy = dFdy(p); float z = p.z; if (z > 300.0) { out0 = vec4(1.0, z, 0.0, 1.0); return; }
    vec2 px = 1.0 / uSize.xy; vec3 l = place(uv - vec2(px.x, 0.0)), r = place(uv + vec2(px.x, 0.0)), d = place(uv - vec2(0.0, px.y)), u = place(uv + vec2(0.0, px.y));
    dx = abs(l.z - z) < abs(r.z - z) ? p - l : r - p; dy = abs(d.z - z) < abs(u.z - z) ? p - d : u - p; vec3 N = normalize(cross(dy, dx));       // x right, y up, z ahead: N looks back at the eye
    if (N.z > 0.0) N = -N;
    float dark = 0.0, count = uCornerSet.y, turn = dice(gl_FragCoord.xy) * 6.2832, wide = min(uCornerSet.x / (z * uOpen.y) * 0.5, 0.25);
    for (int i = 0; i < 32; i++) { if (float(i) >= count) break;
      float a = turn + 2.39996 * float(i); vec2 q = uv + vec2(cos(a) * uOpen.y / uOpen.x, sin(a)) * wide * (float(i) + 0.5) / count; if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) continue;
      vec3 v = place(q) - p; float vv = dot(v, v), reach = uCornerSet.x * uCornerSet.x; dark += max(dot(v, N) - 0.004 * z - 0.01, 0.0) / (vv + 0.02) * sqrt(vv + 0.02) * max(1.0 - vv / reach, 0.0); }
    out0 = vec4(pow(clamp(1.0 - dark * 2.6 / count, 0.0, 1.0), uCornerSet.z), z, 0.0, 1.0);
  } else if (uMode < 3.5) {                            // a square of 4 x 4 takes the noise out, but not over an edge
    vec2 px = 1.0 / uSize.xy, here = texture2D(uTiles, uv).rg; float sum = 0.0, all = 0.0;
    for (int x = -2; x < 2; x++) for (int y = -2; y < 2; y++) { vec2 t = texture2D(uTiles, uv + (vec2(x, y) + 0.5) * px).rg; float w = max(1.0 - abs(t.g - here.g) / (0.03 * here.g + 0.02), 0.001); sum += t.r * w; all += w; }
    out0 = vec4(sum / all, here.g, 0.0, 1.0);
  } else {
    float z = 60.0 / (600.05 - (texture2D(uSecond, uv).r * 2.0 - 1.0) * 599.95); vec2 px = 1.0 / uSize.xy; vec3 sum = vec3(0.0); float all = 0.0;
    for (int x = -2; x < 2; x++) for (int y = -2; y < 2; y++) { vec4 t = texture2D(uTiles, uv + (vec2(x, y) + 0.5) * px); float w = max(1.0 - abs(t.a - z) / (0.10 * z + 0.1), 0.002); sum += t.rgb * w; all += w; }
    out0 = vec4(tone(sum / all) + (dice(gl_FragCoord.xy) - 0.5) / 255.0, 1.0);
  }
}
