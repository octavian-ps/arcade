#version 130
#extension GL_ARB_texture_cube_map_array : enable
//EXTRA
in vec3 vPos, vNormal, vLocal, vColor, vFlat;
in vec2 vUv; centroid in vec2 vTile;
in vec4 vPaint;                              // how much of the four layers over the first one lies here
uniform vec3 uLayers[5];                     // colours of a terrain: grass, rock, sand, earth, snow
uniform vec3 uLayerMore;                     // from which slope on rock shows
flat in vec2 vMat;
uniform vec3 uEye, uSunDir, uSunRight, uSunUp, uSky;
uniform float uSun, uAmbient, uFog, uTime;
uniform vec3 uCenters[3], uReaches;          // the shadow pictures of the sun, side by side: near, middle, far
uniform float uCascades;
uniform float uLights;                       // how many lamps there are
uniform vec3 uLightPos[32], uLightCol[32], uLightDir[32], uLightCone[32];   // cone: fade with distance, edge, softness
uniform vec3 uLightRight[32], uLightUp[32];
uniform vec3 uLightMore[32];                 // its first shadow picture or -1, how wide that sees, size of the lamp
uniform vec3 uLightKind[32];                 // pattern, and half the sides of a panel
uniform float uLightAir[32];                 // how much of it shows in the air
uniform float uGrid;                         // shadow pictures of lamps per row
uniform float uPass;                         // 0 the picture, 1 what a light probe sees, 2 the light in the air
uniform sampler2DShadow uShadow, uSpotShadow;
uniform sampler2D uShadowDeep, uSpotDeep;    // the same two, to read how deep they are
uniform sampler2D uDepth, uCorner;           // depth of this picture, dark corners of the last one
uniform vec3 uCorners, uOldEye, uOldRight, uOldUp, uOldBack;   // strength, and how wide that picture opened
uniform vec3 uViewRight, uViewUp, uViewBack, uOpen;            // the camera of this picture; uOpen: wide, high, size of this pass
uniform sampler3D uGiR, uGiG, uGiB, uGiDeep; // light probes
uniform vec3 uGiMin, uGiStep, uGiCount;
uniform float uGi;                           // strength, 0 = no probes
#ifdef GL_ARB_texture_cube_map_array
uniform samplerCubeArray uMirror;
#endif
uniform vec3 uMirrorAt[8], uMirrorHalf[8];
uniform float uMirrors;
uniform sampler2D uPic, uBump, uKind;       // colour, normals, and roughness + metal + where it shines
uniform vec3 uCoat;                          // materials of a model from Blender: where its picture is cut out, how strong it shines by itself
uniform vec3 uSoft, uTraits;                 // softness of shadows; bumps, roughness, metal of a model, or metres, shine, metal of a picture
uniform float uPics;                         // 0 none, 1 a model with pictures, 2 one picture laid over any shape
uniform float uSpot, uBeam;                  // the lamp whose beam a script shows, or -1, and how dusty its air is

// project settings with the same names, see LIGHT_NAMES in render.arc
uniform float tone_curve, exposure, shadow_dark, glow_times, shine_times, mirror_times, cartoon, edge_light, fog_from, fog_most, fog_ground, fog_height, fog_own;
uniform float sky_deep, sun_size, sun_halo, stars, clouds, cloud_size, cloud_speed, snow, wet, moss, pattern_size, pattern_strong, one_color, water_speed, water_waves, water_clear, glass_clear;
uniform float shading, shadow_kind, bounce_glow, gi_guard, ao_direct;
uniform float air_light, air_sun, air_lamps, air_far, air_steps, air_forward, air_height, air_uneven, air_flow, air_scale;
uniform vec3 sun_color, edge_color, fog_color, air_color;

float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
  vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
             mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return 0.5 * noise(p) + 0.25 * noise(p * 2.1) + 0.125 * noise(p * 4.3) + 0.0625 * noise(p * 8.7); }

//MODERN
//TONE
vec3 sky(vec3 d) {
#ifdef MODERN
  if (uHdr > -0.5) return skyAt(d, 0.0) + uSun * uSunTint * vec3(1.0, 0.85, 0.6) * 0.10 * sun_halo * pow(max(dot(d, uSunDir), 0.0), 12.0);
#endif
  float up = clamp(d.y, 0.0, 1.0);
  vec3 c = mix(uSky, uSky * vec3(0.30, 0.42, 0.68), pow(up, 0.55) * sky_deep);
  float s = max(dot(d, uSunDir), 0.0), big = sun_size * sun_size;
  return max(c, 0.0) + uSun * vec3(1.0, 0.85, 0.6) * (0.10 * sun_halo * pow(s, 12.0) + 3.0 * step(0.001, big) * smoothstep(1.0 - 0.0006 * big, 1.0 - 0.0002 * big, s));
}
// what is only in the sky itself and in no reflection
vec3 heaven(vec3 d) {
  vec3 c = sky(d);
#ifdef MODERN
  if (uHdr < -0.5) return c;
  float big = sun_size * sun_size, s = max(dot(d, uSunDir), 0.0);
  c *= mix(vec3(1.0), vec3(1.9, 2.05, 2.2), smoothstep(0.02, -0.12, d.y));          // where no ground is, haze is better than a dark hole
  c += uSun * uSunTint * sun_color * (45.0 * step(0.001, big) * smoothstep(1.0 - 0.0003 * big, 1.0 - 0.00015 * big, s) + sun_halo * (0.14 * pow(s, 60.0) + 1.2 * pow(s, 900.0)));
#endif
  if (stars > 0.0 && d.y > 0.0) {
    vec3 g = d * 90.0, i = floor(g); float h = hash(i + 0.37), far = length(fract(g) - 0.5);
#ifdef MODERN
    c += stars * 1.5 * step(0.93, h) * smoothstep(0.28, 0.0, far) * max(0.4 + 0.6 * sin(uTime * (1.0 + 3.0 * h) + h * 90.0), 0.0) * smoothstep(0.0, 0.2, d.y) * smoothstep(0.35, 0.08, dot(uSky, vec3(0.3333)));      // not by day
    return cloudy(c, d);
#endif
    c += stars * step(0.93, h) * smoothstep(0.28, 0.0, far) * (0.4 + 0.6 * sin(uTime * (1.0 + 3.0 * h) + h * 90.0)) * 1.5 * smoothstep(0.0, 0.2, d.y);
  }
#ifdef MODERN
  return cloudy(c, d);
#endif
  if (clouds > 0.0 && d.y > 0.02) {
    vec2 q = d.xz / (d.y + 0.12) / cloud_size * 1.6 + uTime * 0.012 * cloud_speed;
    float n = fbm(vec3(q, uTime * 0.01 * cloud_speed) * 1.7) * 1.07, k = smoothstep(0.78 - 0.55 * clouds, 1.0 - 0.45 * clouds, n + 0.2);
    c = mix(c, (uSky * 0.6 + 0.25 * uSun * sun_color) * (1.5 - 0.7 * n), k * smoothstep(0.02, 0.25, d.y));
  }
  return c;
}
vec3 tone(vec3 c) { return curve(c * exposure, tone_curve); }

// the side of a box the pixel is on: two coordinates to lay a flat pattern over it, in metres
vec2 side(vec3 p) { vec3 a = abs(vFlat); return a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? p.zy : p.xy); }
// bricks and tiles: x = 1 in a joint, yz = the number of the stone
vec3 stones(vec2 q, vec2 size, float shift, float joint) {
  q /= size; q.x += shift * mod(floor(q.y), 2.0); vec2 n = floor(q), f = abs(fract(q) - 0.5) * size;
  vec2 w = fwidth(q) * size + 0.002; vec2 e = smoothstep(size * 0.5 - joint - w, size * 0.5 - joint + w, f);
  return vec3(max(e.x, e.y), n);
}
// something in front of the lamp: 1 blinds, 2 a window, 3 leaves, 4 water, 5 a fan. q: the place in its cone, -1 to 1
float pattern(int kind, vec2 q) {
  if (kind == 1) return smoothstep(0.28, 0.40, abs(fract(q.y * 5.0) - 0.5) * 1.35);
  if (kind == 2) { vec2 a = abs(q); vec2 e = smoothstep(0.03, 0.06, a) * smoothstep(0.62, 0.58, a); return e.x * e.y * smoothstep(0.02, 0.05, abs(a.y - 0.33)); }
  if (kind == 3) return smoothstep(0.40, 0.56, fbm(vec3(q * 3.2 + 0.15 * sin(uTime * vec2(0.7, 0.9)), uTime * 0.12)) * 1.07);
  if (kind == 4) { vec2 p = q * 5.0; float n = 0.0; for (int i = 0; i < 3; i++) { p += 0.7 * vec2(sin(p.y * 1.3 + uTime * 0.9), cos(p.x * 1.1 - uTime * 0.8)); n += abs(sin(p.x + p.y)); } return 0.25 + 2.2 * pow(1.0 - n / 3.0, 3.0); }
  if (kind == 5) { float a = atan(q.y, q.x) + uTime * 2.0; return max(smoothstep(-0.12, 0.12, sin(a * 4.0)), 0.0) * smoothstep(0.10, 0.14, length(q)); }
  return 1.0;
}
// light of one lamp at a place, without the surface
vec3 lamp(int i, vec3 at, out vec3 L) {
  vec3 d = uLightPos[i] - at; float r2 = dot(d, d); L = d / sqrt(r2 + 0.0001);
  float k = uLightCone[i].x, end = clamp(1.0 - r2 * r2 * k * k * 0.02, 0.0, 1.0);        // ends for good at about 4.5 times its reach
  if (end <= 0.0) return vec3(0.0);
  vec3 c = uLightCol[i] / (1.0 + r2 * k) * end * end;
  if (uLightCone[i].y > -1.5) {
    if (uLightKind[i].y > 0.0) c *= smoothstep(0.0, 0.12, dot(L, uLightDir[i]));
    else { float q = max((dot(L, uLightDir[i]) - uLightCone[i].y) * uLightCone[i].z, 0.0), a = min(q, 1.0); c *= a * a * (0.35 + 0.65 * q * q * 0.16); }   // brightest in the middle
    if (uLightKind[i].x > 0.5) { float z = max(dot(d, uLightDir[i]), 0.001); c *= pattern(int(uLightKind[i].x + 0.5), -vec2(dot(d, uLightRight[i]), dot(d, uLightUp[i])) / (z * uLightMore[i].y)); }
  }
  return c;
}
const float NEAR = 0.12, FAR = 45.0;
// where a place is in the shadow pictures of a lamp: xy in one of them, z its depth, w the number of the picture. z < 0: no shadow there
vec4 lampPlace(int i, vec3 at) {
  vec3 rel = at - uLightPos[i], r = uLightRight[i], u = uLightUp[i], b = uLightDir[i]; float tile = uLightMore[i].x, tan = uLightMore[i].y;
  if (uLightCone[i].y < -1.5) {                      // a point light looks into six directions, see POINT_WAYS in light.arc
    vec3 a = abs(rel); tan = 1.03;
    if (a.x >= a.y && a.x >= a.z) { float s = sign(rel.x); b = vec3(-s, 0, 0); r = vec3(0, 0, s); u = vec3(0, 1, 0); tile += s > 0.0 ? 0.0 : 1.0; }
    else if (a.y >= a.z) { float s = sign(rel.y); b = vec3(0, -s, 0); r = vec3(1, 0, 0); u = vec3(0, 0, s); tile += s > 0.0 ? 2.0 : 3.0; }
    else { float s = sign(rel.z); b = vec3(0, 0, -s); r = vec3(-s, 0, 0); u = vec3(0, 1, 0); tile += s > 0.0 ? 4.0 : 5.0; }
  }
  float z = -dot(rel, b);
  if (z < NEAR) return vec4(0.0, 0.0, -1.0, tile);
  vec2 q = vec2(dot(rel, r), dot(rel, u)) / (z * tan);
  if (max(abs(q.x), abs(q.y)) > 1.0) return vec4(0.0, 0.0, -1.0, tile);
  return vec4(vec3(q, (FAR + NEAR) / (FAR - NEAR) - 2.0 * FAR * NEAR / (FAR - NEAR) / z) * 0.5 + 0.5, tile);
}
vec2 inTile(vec2 q, float tile) { float m = uGrid * 1.5 * uSoft.z; return (clamp(q, m, 1.0 - m) + vec2(mod(tile, uGrid), floor(tile / uGrid + 0.001))) / uGrid; }
float realDepth(float z) { return 2.0 * FAR * NEAR / (FAR + NEAR - (z * 2.0 - 1.0) * (FAR - NEAR)); }
// 16 places on a spiral, turned differently from pixel to pixel
float dice(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
vec2 spiral(int i, float n, float turn) { float a = 2.39996 * float(i) + turn * 6.2832; return vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / n); }
float lampOpen(int i, vec3 at, float dist) {
  if (uLightMore[i].x < -0.5) return 1.0;
  vec4 q = lampPlace(i, at); if (q.z < 0.0) return 1.0;
  float open = 0.0;
  if (shadow_kind > 1.5) {                           // hard where they touch, soft further away
    float turn = dice(gl_FragCoord.xy), here = realDepth(q.z), wide = uLightMore[i].z / (here * uLightMore[i].y), sum = 0.0, n = 0.0;
    float first = clamp(wide * 0.5, 0.004, 0.10);
    for (int k = 0; k < 12; k++) { float z = realDepth(texture2D(uSpotDeep, inTile(q.xy + spiral(k, 12.0, turn) * first, q.w)).r); if (z < here - 0.03) { sum += z; n += 1.0; } }
    if (n < 0.5) return 1.0;
    float soft = clamp(wide * (here - sum / n) / (sum / n) * 0.5, uSoft.y * 0.7, 0.12);
    for (int k = 0; k < 20; k++) open += shadow2D(uSpotShadow, vec3(inTile(q.xy + spiral(k, 20.0, turn) * soft, q.w), q.z)).r / 20.0;
  } else if (shadow_kind > 0.5) for (int x = -2; x <= 2; x++) for (int y = -2; y <= 2; y++) open += shadow2D(uSpotShadow, vec3(inTile(q.xy + vec2(x, y) * uSoft.y, q.w), q.z)).r / 25.0;
  else for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) open += shadow2D(uSpotShadow, vec3(inTile(q.xy + vec2(x, y) * uSoft.y, q.w), q.z)).r / 9.0;
  return open;
}
// the finest shadow picture of the sun that holds a place: xyz there, w its number, -1 = none
vec4 sunPlace(vec3 at) {
  for (int k = 0; k < 3; k++) {
    if (float(k) >= uCascades) break;
    vec3 rel = at - uCenters[k]; vec3 s = vec3(dot(rel, uSunRight), dot(rel, uSunUp), -dot(rel, uSunDir)) / uReaches[k];
    if (max(abs(s.x), max(abs(s.y), abs(s.z))) < 0.98) return vec4(s * 0.5 + 0.5, float(k));
  }
  return vec4(0.0, 0.0, 0.0, -1.0);
}
vec2 inSun(vec2 q, float k) { return vec2((clamp(q.x, 0.001, 0.999) + k) / uCascades, q.y); }
float sunOpen(vec3 at, float facing) {
  vec4 t = sunPlace(at); if (t.w < -0.5) return 1.0;
  float open = 0.0; int k = int(t.w + 0.5); float finer = uReaches[2] / uReaches[k];       // the same softness in metres in all of them
  t.z -= 0.0011 + 0.0016 * (1.0 - clamp(facing, 0.0, 1.0));
  if (shadow_kind > 1.5) {
    float turn = dice(gl_FragCoord.xy), sum = 0.0, n = 0.0, first = min(0.6 / uReaches[k], 0.05);
    for (int i = 0; i < 12; i++) { float z = texture2D(uShadowDeep, inSun(t.xy + spiral(i, 12.0, turn) * first, t.w)).r; if (z < t.z - 0.0005) { sum += z; n += 1.0; } }
    if (n < 0.5) return 1.0;
    float soft = clamp((t.z - sum / n) * 0.035 * uSoft.x * 2048.0, uSoft.x * 0.8, 0.04);
    for (int i = 0; i < 20; i++) open += shadow2D(uShadow, vec3(inSun(t.xy + spiral(i, 20.0, turn) * soft, t.w), t.z)).r / 20.0;
  } else {
    float wide = uSoft.x * min(finer, 2.5);
    if (shadow_kind > 0.5) for (int x = -2; x <= 2; x++) for (int y = -2; y <= 2; y++) open += shadow2D(uShadow, vec3(inSun(t.xy + vec2(x, y) * wide, t.w), t.z)).r / 25.0;
    else for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) open += shadow2D(uShadow, vec3(inSun(t.xy + vec2(x, y) * uSoft.x, t.w), t.z)).r / 9.0;
  }
  return open;
}
// a shining panel: how much of what a surface sees is filled by it
float panel(int i, vec3 at, vec3 N) {
  vec3 r = uLightRight[i] * uLightKind[i].y, u = uLightUp[i] * uLightKind[i].z, p = uLightPos[i] - at, sum = vec3(0.0);
  vec3 a = normalize(p - r - u), b = normalize(p + r - u), c = normalize(p + r + u), d = normalize(p - r + u);
  sum += cross(a, b) * acos(clamp(dot(a, b), -0.9999, 0.9999)) / max(length(cross(a, b)), 0.0001); sum += cross(b, c) * acos(clamp(dot(b, c), -0.9999, 0.9999)) / max(length(cross(b, c)), 0.0001);
  sum += cross(c, d) * acos(clamp(dot(c, d), -0.9999, 0.9999)) / max(length(cross(c, d)), 0.0001); sum += cross(d, a) * acos(clamp(dot(d, a), -0.9999, 0.9999)) / max(length(cross(d, a)), 0.0001);
  sum /= 6.2832; float len = length(sum); vec3 way = dot(sum, p) < 0.0 ? -sum : sum;
  return max((len * len + dot(way, N)) / (len + 1.0), 0.0);          // the part below the horizon counts as a ball would
}

// ---- light probes ----
vec2 fold(vec3 d) { d /= abs(d.x) + abs(d.y) + abs(d.z); vec2 q = d.xy; if (d.z < 0.0) q = (1.0 - abs(d.yx)) * vec2(d.x < 0.0 ? -1.0 : 1.0, d.y < 0.0 ? -1.0 : 1.0); return q * 0.5 + 0.5; }
float fromBall(vec4 m, vec3 N) {                     // the light on a surface from the average and the main direction
  if (m.x <= 0.0) return 0.0;
  float len = length(m.yzw); if (len < 0.00001) return m.x;
  float r = min(len / m.x, 1.0), q = 0.5 + 0.5 * dot(m.yzw / len, N), p = 1.0 + 2.0 * r, a = (1.0 - r) / (1.0 + r);
  return m.x * (a + (1.0 - a) * (p + 1.0) * pow(q, p));
}
bool probes(vec3 at, vec3 N, vec3 V, out vec4 R, out vec4 G, out vec4 B, out float inside) {
  R = G = B = vec4(0.0); inside = 0.0;
  if (uGi <= 0.0) return false;
  float least = min(uGiStep.x, min(uGiStep.y, uGiStep.z)); vec3 from = at + (N * 0.42 + V * 0.12) * least, g = (from - uGiMin) / uGiStep, e = min(g + 1.0, uGiCount - g);
  inside = clamp(min(e.x, min(e.y, e.z)), 0.0, 1.0); if (inside <= 0.0) return false;
  g = clamp(g, vec3(0.0), uGiCount - 1.001); vec3 base = floor(g), f = g - base; float all = 0.0;
  for (int n = 0; n < 8; n++) {
    vec3 o = vec3(float(n / 4), mod(float(n / 2), 2.0), mod(float(n), 2.0)), c = base + o, t = mix(1.0 - f, f, o), d = uGiMin + c * uGiStep - at;
    float w = 1.0; vec3 way = normalize(d + 0.0001); float face = dot(way, N) * 0.5 + 0.5; w *= face * face + 0.2;
    vec3 back = from - (uGiMin + c * uGiStep); float far = length(back);
    vec2 q = clamp(fold(back / max(far, 0.0001)) * 8.0, 0.5, 7.5); vec4 m = texture3D(uGiDeep, vec3((c.xy * 8.0 + q) / (uGiCount.xy * 8.0), (c.z + 0.5) / uGiCount.z));
    if (gi_guard > 0.5 && far > m.x) { float v = max(abs(m.y - m.x * m.x), 0.0004), k = v / (v + (far - m.x) * (far - m.x)); w *= max(k * k * k, 0.0); }
    w = max(w * m.z, 0.00001); if (w < 0.2) w *= w * w / 0.04;
    w *= t.x * t.y * t.z; ivec3 i = ivec3(c + 0.5); all += w; R += w * texelFetch(uGiR, i, 0); G += w * texelFetch(uGiG, i, 0); B += w * texelFetch(uGiB, i, 0);
  }
  if (all <= 0.0) { inside = 0.0; return false; }
  R /= all; G /= all; B /= all; return true;
}
// what a surface mirrors: a captured surrounding, else the light probes, else the sky
vec3 mirrored(vec3 at, vec3 R, float rough, vec3 plain) {
#ifdef GL_ARB_texture_cube_map_array
  for (int i = 0; i < 8; i++) {
    if (float(i) >= uMirrors) break;
    vec3 rel = at - uMirrorAt[i], e = uMirrorHalf[i] - abs(rel); float in_it = min(e.x, min(e.y, e.z));
    if (in_it > 0.0) {
      vec3 far = (sign(R) * uMirrorHalf[i] - rel) / (R + vec3(equal(R, vec3(0.0))) * 0.00001); vec3 way = rel + R * min(far.x, min(far.y, far.z));
      return mix(plain, textureLod(uMirror, vec4(way, float(i)), rough * 5.0).rgb, clamp(in_it / 0.5, 0.0, 1.0));
    }
  }
#endif
  return plain;
}
// how much a place is tucked away in a corner, taken from the picture before this one
float tucked(vec3 at) {
  if (uCorners.x <= 0.0) return 1.0;
  vec3 rel = at - uOldEye; float z = -dot(rel, uOldBack); if (z < 0.05) return 1.0;
  vec2 q = vec2(dot(rel, uOldRight) / (z * uCorners.y), dot(rel, uOldUp) / (z * uCorners.z)) * 0.5 + 0.5;
  if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) return 1.0;
  vec2 t = texture2D(uCorner, q).rg; return mix(1.0, t.r, uCorners.x * smoothstep(0.12, 0.04, abs(t.g - z) / z));
}
// ---- light in the air ----
float phase(float c, float g) { return (1.0 - g * g) / pow(max(1.0 + g * g - 2.0 * g * c, 0.001), 1.5); }
// 16 different steps in every square of 4 x 4 pixels: averaging such a square later leaves no pattern
float square(vec2 p) { ivec2 i = ivec2(p) & 3; ivec2 a = i & 1, b = i >> 1; return (float(((a.x ^ a.y) << 3) | (a.y << 2) | ((b.x ^ b.y) << 1) | b.y) + 0.5) / 16.0; }
vec3 airLight(vec3 eye, vec3 way, float far, float start) {
  float steps = clamp(air_steps, 4.0, 96.0), last = min(far, air_far); vec3 sum = vec3(0.0), L; float clear = 1.0, before = 0.0;
  vec3 sun = sun_color * uSun * 0.6 * air_sun * phase(dot(way, uSunDir), air_forward);
  for (int n = 0; n < 96; n++) {
    if (float(n) >= steps) break;
    float t = (float(n) + start) / steps; t = last * t * mix(t, 1.0, 0.35); float one = t - before; before = t;             // short steps near the eye
    vec3 at = eye + way * t; float thick = air_light * 0.03;
    if (air_height > 0.0) thick *= exp(-max(at.y, 0.0) / air_height);
    if (air_uneven > 0.0) thick *= mix(1.0, 2.6 * smoothstep(0.25, 0.85, fbm(at * 0.55 / air_scale + uTime * air_flow * vec3(0.11, -0.03, 0.07)) * 1.07), air_uneven);
    vec3 c = vec3(0.0);
    if (uSun > 0.0 && air_sun > 0.0) { vec4 q = sunPlace(at); c += sun * (q.w < -0.5 ? 1.0 : shadow2D(uShadow, vec3(inSun(q.xy, q.w), q.z - 0.001)).r); }
    for (int i = 0; i < 32; i++) {
      if (float(i) >= uLights) break;
      if (uLightAir[i] <= 0.0) continue;
      vec3 k = lamp(i, at, L); if (max(k.r, max(k.g, k.b)) < 0.002) continue;
      if (uLightMore[i].x > -0.5) { vec4 q = lampPlace(i, at); if (q.z > 0.0) k *= shadow2D(uSpotShadow, vec3(inTile(q.xy, q.w), q.z)).r; }
      c += k * uLightAir[i] * air_lamps * 0.8 * phase(dot(way, L), air_forward * 0.6);
    }
    float seen = clear * exp(-thick * one); sum += c * air_color * (clear - seen); clear = seen;
  }
  return sum;
}

#ifdef DECAL
// ---- decals ----
// A second program made of the same file draws boxes, see core/decals.arc. The depth tells which surface lies in a box, and from
// there on that place is lit like any other. vFlat: pattern, strength, steepest side. vUv: variant, shine. vColor: its color.
vec3 dPos, dNormal, dColor; float dClear = 1.0, dShine = 0.0;
float deepAt(ivec2 p) { return 60.0 / (600.05 - (texelFetch(uDepth, clamp(p, ivec2(0), textureSize(uDepth, 0) - 1), 0).r * 2.0 - 1.0) * 599.95); }
vec3 placeAt(ivec2 p, float z) { vec2 k = ((vec2(p) + 0.5) / vec2(textureSize(uDepth, 0)) * 2.0 - 1.0) * uOpen.xy; return uEye + (uViewRight * k.x + uViewUp * k.y - uViewBack) * z; }
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a, q = p - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
// p: the place in the box, -1 to 1. Gives its color, and how much of it is there. bump: which way the surface tilts.
vec4 decalPaint(int kind, vec2 p, float s, vec2 metres, float px, out vec2 bump) {
  float r = length(p), a = atan(p.y, p.x), n = fbm(vec3(p * 3.0, s)) * 1.07, k = fbm(vec3(p * 11.0, s + 5.0)) * 1.07; bump = vec2(0.0);
  if (kind == 1) {                                     // crack: branches that run outwards and break off at corners
    float d = 9.0;
    for (int i = 0; i < 6; i++) {
      float w = (float(i) + 0.8 * hash(vec3(s, float(i), 1.0))) * 1.0472; vec2 from = vec2(0.0);
      for (int j = 0; j < 5; j++) {
        w += (hash(vec3(s + float(j), float(i), 2.0)) - 0.5) * 1.5; vec2 to = from + vec2(cos(w), sin(w)) * (0.12 + 0.14 * hash(vec3(float(j), s, float(i))));
        d = min(d, seg(p, from, to) / (1.0 - 0.17 * float(j)));
        if (j > 0 && hash(vec3(float(i), float(j), s + 3.0)) > 0.45) { float v = w + (hash(vec3(s, float(j), 7.0 + float(i))) > 0.5 ? 0.9 : -0.9); d = min(d, seg(p, from, from + vec2(cos(v), sin(v)) * 0.22) * 1.8); }
        from = to;
      }
    }
    d += (k - 0.5) * 0.02; float line = smoothstep(0.020 + px, 0.008, d);
    return vec4(vec3(0.02), max(line * 0.92, 0.22 * smoothstep(0.10, 0.0, d) * n));
  }
  if (kind == 2) {                                     // blood, and paint in other colors: a blot, fingers and drops
    float edge = 0.38 + 0.55 * pow(noise(vec3(cos(a) * 3.0, sin(a) * 3.0, s * 7.0)), 2.5) - r + 0.30 * (n - 0.5), blot = smoothstep(-px, px + 0.015, edge);
    for (int i = 0; i < 14; i++) { float w = 6.2832 * hash(vec3(s, float(i), 4.0)), f = 0.45 + 0.42 * hash(vec3(float(i), s, 9.0)), big = 0.055 * hash(vec3(s, 3.0, float(i))) + 0.008; float e = big * (1.4 - f) - length(p - vec2(cos(w), sin(w)) * f); blot = max(blot, smoothstep(-px, px + 0.006, e)); edge = max(edge, e * 2.0); }
    vec3 c = dot(vColor, vec3(1.0)) > 2.99 ? vec3(0.17, 0.004, 0.005) : vec3(0.9);
    return vec4(c * mix(0.45, 1.0, smoothstep(0.0, 0.05, edge)) * (0.75 + 0.5 * n), blot * 0.97);
  }
  if (kind == 3) {                                     // bullet hole: black, a chipped rim, dust around it
    float q = r * (1.0 + 0.35 * (noise(vec3(cos(a) * 2.5, sin(a) * 2.5, s)) - 0.5)), hole = smoothstep(0.24 + px, 0.18, q), rim = smoothstep(0.52 + px, 0.36, q + 0.35 * (k - 0.45));
    float ray = smoothstep(0.05 + px, 0.0, abs(sin(a * 2.5 + s + 0.6 * n)) * r) * smoothstep(0.95, 0.5, r); bump = p / max(r, 0.01) * (rim - hole) * -0.35;
    return vec4(mix(mix(vec3(0.10), vec3(0.24, 0.23, 0.215) * (0.5 + 1.0 * k), rim), vec3(0.004), max(hole, ray * 0.8)), max(max(hole, rim * 0.85), max(ray * 0.7, 0.35 * smoothstep(1.0, 0.4, r) * n)));
  }
  if (kind == 4) return vec4(vec3(0.16, 0.115, 0.07) * (0.5 + k), smoothstep(0.35, 0.75, n + 0.35 * k - 0.15) * smoothstep(1.0, 0.35, r + 0.3 * (n - 0.5)) * 0.85);                                        // dirt
  if (kind == 5) { float e = r + 0.30 * (n - 0.5) + 0.12 * (noise(vec3(cos(a) * 6.0, sin(a) * 6.0, s)) - 0.5); return vec4(vec3(0.012) + 0.05 * k * smoothstep(0.2, 0.7, r), smoothstep(0.92, 0.25, e) * (0.75 + 0.25 * k)); }   // scorch
  float worn = smoothstep(0.80, 0.62, k + 0.22 * (n - 0.5));                                                                         // paint on a floor has lost a few flecks
  if (kind == 6) { vec2 q = vec2(abs(p.x), p.y); float shaft = max(q.x - 0.20, max(q.y - 0.12, -0.85 - q.y)), head = max((q.x * 0.80 + (q.y - 0.88) * 0.60), 0.02 - q.y); return vec4(vec3(0.85), smoothstep(px, -px, min(shaft, head)) * worn); }   // arrow
  if (kind == 7) {                                     // stripes, 45 degrees whatever the shape of the box, 0.25 m wide
    vec2 m = p * metres * 0.5; float w = (m.x + m.y) / 0.70711 * 2.0, f = abs(fract(w * 0.5) - 0.5) * 2.0 - 0.5, soft = px * min(metres.x, metres.y) * 1.9 + 0.01;
    return vec4(mix(vec3(0.012), vec3(0.85, 0.50, 0.015), smoothstep(-soft, soft, f)), worn);
  }
  if (kind == 8) return vec4(vec3(0.85), max(smoothstep(px, -px, abs(r - 0.84) - 0.10), smoothstep(px, -px, abs(r - 0.42) - 0.05)) * worn);                                                               // ring
  if (kind == 9) return vec4(vec3(0.015, 0.018, 0.02), smoothstep(-0.02, 0.06, 0.72 + 0.7 * (n - 0.5) - r) * 0.72);                                                                                    // puddle
  return vec4(0.0);
}
bool decal() {
  vec3 rel = vPos - uEye; float z = -dot(rel, uViewBack); if (z <= 0.0) return false;
  ivec2 size = textureSize(uDepth, 0), i = ivec2((vec2(dot(rel, uViewRight), dot(rel, uViewUp)) / (z * uOpen.xy) * 0.5 + 0.5) * vec2(size));
  z = deepAt(i); dPos = placeAt(i, z); vec3 l = (gl_ModelViewMatrixInverse * vec4(dPos, 1.0)).xyz;
  if (max(abs(l.x), max(abs(l.y), abs(l.z))) > 0.5) return false;
  // which way the surface faces, from its neighbours: of two the one that lies nearer in depth, so edges stay clean
  float zl = deepAt(i - ivec2(1, 0)), zr = deepAt(i + ivec2(1, 0)), zd = deepAt(i - ivec2(0, 1)), zu = deepAt(i + ivec2(0, 1));
  vec3 h = abs(zl - z) < abs(zr - z) ? dPos - placeAt(i - ivec2(1, 0), zl) : placeAt(i + ivec2(1, 0), zr) - dPos, v = abs(zd - z) < abs(zu - z) ? dPos - placeAt(i - ivec2(0, 1), zd) : placeAt(i + ivec2(0, 1), zu) - dPos;
  dNormal = normalize(cross(h, v)); mat3 box = mat3(gl_ModelViewMatrix); vec3 sides = vec3(length(box[0]), length(box[1]), length(box[2]));
  float facing = dot(dNormal, box[2] / sides.z), rest = vFlat.y * smoothstep(vFlat.z, min(vFlat.z + 0.15, 1.0), facing) * smoothstep(0.5, 0.42, abs(l.z));
  if (rest <= 0.0) return false;
  float one = z * 2.0 * uOpen.y / float(size.y) / max(dot(dNormal, normalize(uEye - dPos)), 0.15); vec4 c; vec2 bump = vec2(0.0);       // metres per pixel
  if (vFlat.x > 49.5) {
    vec2 pic = vec2(textureSize(uPic, 0)), q = vec2(l.x + 0.5, 0.5 - l.y), rim = 0.5 / pic;
    c = textureLod(uPic, clamp(q, rim, 1.0 - rim), log2(max(max(pic.x / sides.x, pic.y / sides.y) * one * 0.6, 1.0))); c.rgb = pow(c.rgb, vec3(2.2));
  } else c = decalPaint(int(vFlat.x + 0.5), l.xy * 2.0, floor(vUv.x * 64.0 + 0.5) / 64.0 * 1.37 + 0.31, sides.xy, clamp(one / min(sides.x, sides.y) * 1.5, 0.002, 0.3), bump);
  dNormal = normalize(dNormal + box[0] / sides.x * bump.x + box[1] / sides.y * bump.y);
  dColor = pow(max(c.rgb, 0.0), vec3(1.0 / 2.2)) * vColor; dClear = c.a * rest; dShine = vUv.y; return dClear > 0.003;
}
// what follows works with these, so that a decal can put the place it found into them
#define vPos dPos
#define vNormal dNormal
#define vColor dColor
#endif

//GRAPH_CODE
void main() {
#ifdef DECAL
  if (!decal()) discard;
#endif
  vec3 toEye = uEye - vPos; float dist = length(toEye); vec3 V = toEye / dist;
  int look = int(vMat.y + 0.5);
#ifdef MODERN
  if (look == 98) { gl_FragColor = vec4(uHdr > 0.5 ? pow(vColor, vec3(2.2)) * 1.4 : vColor, vMat.x * smoothstep(1.0, 0.45, length(vNormal))); return; }
  if (uPass > 2.5 && uPass < 3.5) { vec2 k = gl_FragCoord.xy / float(textureSize(uSkyMap, 0).x) * 2.0 - 1.0; gl_FragColor = vec4(skyMade(normalize(uViewRight * k.x + uViewUp * k.y - uViewBack)), 1.0); return; }
#endif
  if (look == 98) { gl_FragColor = vec4(vColor, vMat.x * smoothstep(1.0, 0.45, length(vNormal))); return; }   // particles: a soft dot
  if (uPass > 1.5 && uPass < 2.5) {                    // the light in the air, on a sheet over the whole picture
    vec2 q = gl_FragCoord.xy / (vec2(textureSize(uDepth, 0)) * uOpen.z); float z = texture2D(uDepth, q).r; vec2 k = (q * 2.0 - 1.0) * uOpen.xy;
    vec3 way = uViewRight * k.x + uViewUp * k.y - uViewBack; float len = length(way), far = 60.0 / (600.05 - (z * 2.0 - 1.0) * 599.95);
    gl_FragColor = vec4(airLight(uEye, way / len, far * len, square(gl_FragCoord.xy)), far); return;
  }
  if (look == 99 && uPass > 0.5) { gl_FragColor = vec4(sky(-V) * uAmbient, 1000.0); return; }
#ifdef MODERN
  if (look == 99 && uHdr > 0.5) { gl_FragColor = vec4(heaven(-V), 1.0); return; }
#endif
  if (look == 99) { gl_FragColor = vec4(tone(heaven(-V)), 1.0); return; }
  vec3 N = normalize(vNormal);
  float leafy = 1.0;                               // how much of the pixel a leaf covers
  bool leaf = look == 97 || (look == 96 && vUv.x > 0.015);       // these keep their direction, also seen from behind
  if (look == 96 && vPaint.z > 0.5) {               // a flat piece that carries leaves (1) or needles (2): what is between them is cut out
    vec2 q = vPaint.xy * 2.0 - 1.0; float hole;
    if (vPaint.z < 1.5) { float a = atan(q.y, q.x) + vPaint.w * 6.2832; hole = length(q) - (0.30 + 0.70 * pow(abs(cos(a * 3.5)), 0.8)); }
    else hole = abs(q.y) < 0.10 ? -1.0 : fract(vPaint.x * 7.0 + abs(q.y) * 1.3) - 0.66 + 0.25 * abs(q.y);
#ifdef MODERN
    leafy = dist < 90.0 ? clamp(0.5 - hole / max(fwidth(hole), 0.0001), 0.0, 1.0) : 1.0; if (leafy <= 0.0) discard;
#else
    if (hole > 0.0 && dist < 90.0) discard;
#endif
  }
  if (uPass > 3.5 && uPics < 2.5 && uCoat.x <= 0.0/*GRAPH_HOLES*/) { gl_FragColor = vec4(0.0, 0.0, 0.0, leafy); return; }                   // only how far away things are, see hdr_solid()
#ifdef MODERN
  { float k = dot(N, V); if (k < 0.0 && k > -0.35 && !leaf) N = normalize(N - 1.01 * k * V); }                      // the rounded edge of a coarse ball: seen from the side, not from behind
#endif
  if (dot(N, V) < 0.0 && !leaf) N = -N;
  vec3 col = pow(vColor, vec3(2.2)); float gloss = 24.0, spec = 0.10, metal = 0.0, glow = vMat.x, clear = 1.0; vec3 p = vLocal / pattern_size, paint = col;
#ifdef MODERN
  if (uPics < 0.5) p = sunken(p, N, V, look, dist);
  float high = 0.0;                                  // how far the surface stands out here, in metres
#endif
  if (uPics > 2.5) {                                  // a tilemap: what is see-through in its picture is cut out, plain tiles have no picture
    if (vUv.x > -0.5) { vec4 k = texture2D(uPic, vTile); if (k.a < 0.5) discard; col *= pow(k.rgb, vec3(2.2)); }
    spec = 0.02;
  }
  else if (uPics > 0.5) {
    vec2 uv = uPics > 1.5 ? side(vLocal) * uTraits.x : vUv;
#ifdef MODERN
    if (uPics > 1.5 && uRelief > 0.0) { uv = dug(uPic, uv, N, V, dist); high = dot(texture2D(uPic, uv).rgb, vec3(0.30, 0.59, 0.11)) * uRelief; }
#endif
    vec4 q = texture2D(uPic, uv); col *= pow(q.rgb, vec3(2.2));
    if (uCoat.x > 0.0 && uPics < 1.5) { clear = clamp((q.a - uCoat.x) / max(fwidth(q.a), 0.0001) + 0.5, 0.0, 1.0); if (clear < 0.05) discard; }     // hair and leaves
    if (uPics < 1.5) {
      vec3 k = texture2D(uKind, uv).rgb; k.r = min(k.r * uTraits.y, 1.0); k.g = min(k.g * uTraits.z, 1.0);
      gloss = exp2(1.0 + 8.5 * (1.0 - k.r)); spec = mix(0.05, 0.9, k.g) * (gloss + 6.0) / 30.0; metal = k.g; glow = max(glow, uCoat.y) * k.b;
      vec3 a = dFdx(vPos), b = dFdy(vPos); vec2 u = dFdx(uv), v = dFdy(uv);              // the picture's directions on the surface
      vec3 b2 = cross(b, N), a2 = cross(N, a), T = b2 * u.x + a2 * v.x, B = b2 * u.y + a2 * v.y;
      float big = max(dot(T, T), dot(B, B)); vec3 t = texture2D(uBump, uv).rgb * 2.0 - 1.0; t.xy *= uTraits.x;
      if (big > 0.0) { float s = inversesqrt(big); N = normalize(T * s * t.x - B * s * t.y + N * max(t.z, 0.2)); }
    }
    else { spec = uTraits.y; gloss = 4.0 + 200.0 * uTraits.y; metal = uTraits.z; }
  }
  else if (look == 1) { float n = fbm(p * vec3(3.0, 40.0, 3.0)); col *= 0.75 + 0.45 * n; gloss = 70.0; spec = 0.9; metal = 1.0; }     // metal
  else if (look == 2) { float r = fbm(p * vec3(1.2, 1.2, 9.0)); col *= 0.55 + 0.75 * abs(fract(r * 7.0) - 0.5) + 0.35 * r; }               // wood
  else if (look == 3) { float n = fbm(p * 2.6), k = fbm(p * 9.0); col *= 0.5 + 0.6 * n + 0.35 * k; spec = 0.04; }                       // stone
  else if (look == 4) { float n = fbm(p * 0.9), k = noise(p * 14.0); col *= 0.45 + 0.75 * n + 0.35 * k; spec = 0.02; }                  // grass
  else if (look == 5) { vec3 q = floor(p + 0.001); float w = mod(q.x + q.y + q.z, 2.0);                                                // checks
    vec3 f = fwidth(p); col *= mix(mix(0.55, 1.0, w), 0.78, smoothstep(0.3, 1.0, max(f.x, max(f.y, f.z)))); }
  else if (look == 6) { vec3 s = stones(side(p), vec2(0.44, 0.15), 0.5, 0.008);                                                         // brick
    float k = hash(s.yzy + 0.5), n = fbm(p * 11.0); col = mix(col * (0.55 + 0.5 * k + 0.5 * n), vec3(0.30, 0.28, 0.26) * (0.6 + 0.6 * n), s.x); spec = 0.03; }
  else if (look == 7) { float n = fbm(p * 0.8), k = fbm(p * 7.0), h = smoothstep(0.80, 0.86, noise(p * 31.0));                           // concrete
    vec3 s = stones(side(p), vec2(2.4, 1.2), 0.0, 0.004); col *= (0.62 + 0.4 * n + 0.3 * k) * (1.0 - 0.28 * h) * (1.0 - 0.4 * s.x); spec = 0.05; }
  else if (look == 8) { float n = fbm(p * 2.2 + 3.0), k = fbm(p * 13.0), r = smoothstep(0.40, 0.56, n + 0.25 * k);                       // rust on metal
    col = mix(col * (0.8 + 0.3 * k), vec3(0.23, 0.075, 0.022) * (0.45 + 1.5 * k), r); metal = 1.0 - r; spec = mix(0.8, 0.03, r); gloss = mix(60.0, 8.0, r); }
  else if (look == 9) { vec3 s = stones(side(p), vec2(0.30), 0.0, 0.006); float k = hash(s.yzz + 2.5);                                  // tiles
    col = mix(col * (0.82 + 0.22 * k), col * 0.28, s.x); gloss = mix(160.0, 8.0, s.x); spec = mix(0.7, 0.02, s.x); }
  else if (look == 10) { vec3 q = vec3(vPos.xz * 1.7, uTime * 0.6 * water_speed); float e = 0.07;                                                     // water
    float h = fbm(q), hx = fbm(q + vec3(e, 0, 0)), hz = fbm(q + vec3(0, e, 0)); N = normalize(N + vec3(h - hx, 0.0, h - hz) * 1.6 * water_waves);
    col *= 0.35; gloss = 220.0; spec = 1.6; metal = 0.35; clear = 1.0 - water_clear; }
  else if (look == 11) { float n = fbm(p * 1.7), v = abs(sin((p.x + p.y * 0.6 + p.z * 0.8) * 2.2 + n * 11.0));                           // marble
    col *= mix(0.42, 1.0, smoothstep(0.0, 0.35, v)) * (0.9 + 0.2 * n); gloss = 120.0; spec = 0.5; }
  else if (look == 12) { gloss = 260.0; spec = 1.6; clear = 1.0 - glass_clear + (glass_clear - 0.15) * pow(1.0 - max(dot(N, V), 0.0), 4.0); }                       // glass
  else if (look == 13) { spec = 0.05; gloss = 14.0; }                                                                                  // skin
  else if (look == 14) { col *= 0.86 + 0.28 * noise(p * 170.0); spec = 0.01; gloss = 4.0; }                                             // cloth
  else if (look == 15) { spec = 0.6; gloss = 200.0; }                                                                                   // car paint
  else if (look == 97) {                                                                                                               // the ground of a terrain
    float n = fbm(vPos * 0.33), k = fbm(vPos * 2.7), g = fbm(vPos * vec3(11.0, 5.0, 11.0)), wide = fbm(vPos * 0.06); vec4 w = vPaint;
    float steep = smoothstep(uLayerMore.x - 0.12, uLayerMore.x + 0.12, 1.0 - N.y + (k - 0.45) * 0.22) * step(0.001, uLayerMore.x); w = mix(w, vec4(1.0, 0.0, 0.0, 0.0), steep * (1.0 - w.w * 0.4));
    float base = max(1.0 - dot(w, vec4(1.0)), 0.0) + 0.001; float edge = (k + g * 0.5 - 0.7) * 2.0;
    float s0 = base * exp(edge * 3.0), s1 = w.x * exp(-edge * 3.0), s2 = w.y * exp(edge * 1.5), s3 = w.z * exp(-edge * 2.0), s4 = w.w * exp(edge * 2.0), all = s0 + s1 + s2 + s3 + s4;
    vec3 L0 = pow(uLayers[0], vec3(2.2)), L1 = pow(uLayers[1], vec3(2.2)), L2 = pow(uLayers[2], vec3(2.2)), L3 = pow(uLayers[3], vec3(2.2)), L4 = pow(uLayers[4], vec3(2.2));
    float layers = 0.5 + 0.5 * sin(vPos.y * 5.0 + n * 9.0 + k * 3.0);
    col *= (s0 * L0 * mix(vec3(1.0), vec3(1.35, 1.12, 0.7), smoothstep(0.35, 0.7, wide)) * (0.45 + 0.6 * n + 0.5 * g) + s1 * L1 * (0.45 + 0.45 * k + 0.35 * g + 0.22 * layers) + s2 * L2 * (0.86 + 0.16 * sin(vPos.x * 3.0 + vPos.z * 1.2 + n * 14.0) * (1.0 - steep) + 0.2 * g)
      + s3 * L3 * (0.5 + 0.5 * k + 0.45 * g) + s4 * L4 * (0.9 + 0.12 * n)) / all;
    spec = 0.02 + 0.10 * s4 / all; vec3 q = vPos * 2.7; float e = 0.12, rough = (s1 * 1.0 + s3 * 0.6 + s0 * 0.4 + s2 * 0.15) / all;
    N = normalize(N + vec3(k - fbm(q + vec3(e, 0, 0)), 0.0, k - fbm(q + vec3(0, 0, e))) * 3.0 * rough); }
  else if (look == 96) {                                                                                                               // trees, stones and grass
    if (vUv.x > 0.02) { spec = 0.02; }
    else { float n = fbm(vPos * vec3(5.0, 2.0, 5.0)), k = fbm(vPos * 13.0); col *= 0.5 + 0.6 * n + 0.45 * k; spec = 0.03; } }
#ifdef DECAL
  clear = dClear; gloss = 8.0 + 250.0 * dShine; spec = 0.05 + 1.2 * dShine;
#endif
  if (uPics < 0.5 && look < 90 && look != 10 && look != 12) col = mix(paint, col, pattern_strong);
  //GRAPH_SURFACE
  if (uPass > 3.5) { gl_FragColor = vec4(0.0, 0.0, 0.0, uPics > 0.5 && uPics < 1.5 ? clear * leafy : 1.0); return; }
#ifdef MODERN
  bool flatPaint = look == 0 || look == 5 || look > 9;
  if (uPics < 0.5 && look < 10 && !flatPaint && dist < 45.0) {                // what is darker in a pattern lies deeper
    vec2 q = side(p); float deep = look == 3 || look == 4 ? 0.018 : (look == 1 ? 0.0006 : 0.006); high = dot(col, vec3(1.0)) / max(dot(paint, vec3(1.0)), 0.001) * deep;
    if (look == 6) high = stones(q, vec2(0.44, 0.15), 0.5, 0.008).x * -0.010 + 0.003 * fbm(p * 11.0); else if (look == 9) high = stones(q, vec2(0.30), 0.0, 0.006).x * -0.003;
    high *= pattern_strong * smoothstep(45.0, 12.0, dist);
  }
#ifndef FAST
  if (dist < 5.0 && uPics < 2.5 && gloss < 60.0 && look < 10 && (uPics > 0.5 || !flatPaint)) {                                         // up close: finer than the picture is
    float k = noise(vLocal * 95.0) * 0.6 + noise(vLocal * 240.0) * 0.4, near = smoothstep(5.0, 1.2, dist) * (1.0 - metal); col *= 1.0 + (k - 0.5) * 0.22 * near; high += k * 0.0007 * near;
  }
#endif
  if (high != 0.0) N = raised(N, high);
#endif
  if (moss > 0.0) { float k = smoothstep(1.0 - moss, 1.15 - moss, fbm(vPos * 1.3) * 1.07 + 0.12 * N.y); col = mix(col, vec3(0.05, 0.11, 0.025) * (0.6 + 0.8 * fbm(vPos * 9.0)), k); spec *= 1.0 - k; metal *= 1.0 - k; }
  if (wet > 0.0) { col *= 1.0 - 0.45 * wet; spec = mix(spec, 0.9, wet * (0.35 + 0.65 * max(N.y, 0.0))); gloss = mix(gloss, 180.0, wet); }
  if (snow > 0.0) { float k = smoothstep(0.75 - 0.6 * snow, 1.0 - 0.6 * snow, N.y + 0.25 * (fbm(vPos * 2.3) - 0.45)) * min(snow * 3.0, 1.0); col = mix(col, vec3(0.55, 0.59, 0.66), k); spec = mix(spec, 0.08, k); metal *= 1.0 - k; }
  if (one_color > 0.0) { col = mix(col, vec3(0.42), one_color); metal *= 1.0 - one_color; spec = mix(spec, 0.05, one_color); }
  float facing = dot(N, uSunDir), lit = uSun > 0.0 ? mix(1.0, sunOpen(vPos, facing), shadow_dark) : 1.0, corner = uPass > 0.5 ? 1.0 : tucked(vPos);
  vec3 sunCol = sun_color * uSun * 1.7, R = reflect(-V, N), flatN = normalize(vNormal); if (!leaf) flatN *= sign(dot(flatN, V) + 0.00001);
  vec3 around = uAmbient * mix(uSky * vec3(0.35, 0.32, 0.30), uSky, 0.5 + 0.5 * N.y), heavens = sky(R) * uAmbient;
  if (uPass > 0.5) around = vec3(0.0);               // light from nowhere must not get into the probes
  vec4 pr, pg, pb; float inside, rough = sqrt(2.0 / (gloss + 2.0)); rough = sqrt(rough);
#ifdef MODERN
  bool sheet = look == 10 || look == 12;             // water or glass
  if (look >= 20 && look < 90 || uPics > 0.5 && uPics < 1.5) rough = 1.0 - (log2(gloss) - 1.0) / 8.5;             // as the author wrote it
  if (look == 9) rough = mix(rough, 0.16, smoothstep(0.5, 0.7, spec)); else if (look == 11) rough = 0.14; else if (look == 12) { rough = 0.03; metal = 0.0; } else if (look == 10) { rough = 0.05; metal = 0.0; } else if (look == 15) rough = 0.42;
  if (wet > 0.0 && !sheet) {                         // rain: everything glistens, and water stands in the hollows of floors
    float pool = wet * smoothstep(0.90, 0.98, flatN.y) * smoothstep(0.62 - 0.30 * wet, 0.72 - 0.30 * wet, fbm(vec3(vPos.xz * 0.45, 0.3)) * 1.07);
    N = normalize(mix(N, flatN, pool)); R = reflect(-V, N); facing = dot(N, uSunDir); rough = mix(rough, mix(0.26, 0.03, pool), wet * (0.35 + 0.65 * max(flatN.y, 0.0))); col *= 1.0 - 0.35 * pool;
  }
  { vec3 a = dFdx(N), b = dFdy(N); float r2 = rough * rough; rough = sqrt(sqrt(min(r2 * r2 + min(0.5 * (dot(a, a) + dot(b, b)), 0.18), 1.0))); }                                     // bumps smaller than a pixel only make it duller, or they would sparkle
  if (uSun > 0.0 && facing > 0.0 && lit > 0.0 && !leaf) lit *= mix(1.0, touching(vPos, flatN, uSunDir, dist), shadow_dark);
  sunCol *= uSunTint; around = uAmbient * skyAt(N, 5.0); heavens = skyAt(R, rough * 6.0) * uAmbient;
  if (uPass > 0.5) around = vec3(0.0);
#endif
  if (probes(vPos, flatN, V, pr, pg, pb, inside)) {
    around = mix(around, uGi * vec3(fromBall(pr, N), fromBall(pg, N), fromBall(pb, N)), inside);
    heavens = mix(heavens, uGi * vec3(fromBall(pr, R), fromBall(pg, R), fromBall(pb, R)), inside);
  }
  around *= corner; heavens = mirrored(vPos, R, rough, heavens) * mix(1.0, corner, 0.7);
  float shaded = mix(1.0, corner, ao_direct); bool real = shading > 0.5;
  vec3 light = around, shine = vec3(0.0), beam = vec3(0.0), L, F0 = mix(vec3(0.04 * min(spec * 10.0, 1.0)), col, metal);
  float nv = max(dot(N, V), 0.001), a2 = max(rough * rough, 0.03); a2 *= a2;
#ifdef MODERN
  F0 = mix(sheet ? vec3(0.03) : vec3(0.04 * min(spec * 10.0, 1.0)), col, metal); a2 = max(rough, 0.045); a2 *= a2; a2 *= a2; real = true;
  light += sunCol * taken(facing, leaf, look) * lit * shaded; shine += sunCol * lit * glint(N, V, uSunDir, a2, F0); if (look == 15) shine += sunCol * lit * glint(flatN, V, uSunDir, 0.00003, vec3(0.04));
#else
  light += sunCol * max(facing, 0.0) * lit * shaded;
  if (!real) shine += sunCol * lit * step(0.0, facing) * pow(max(dot(N, normalize(uSunDir + V)), 0.0), gloss);
  else if (facing > 0.0) { vec3 H = normalize(uSunDir + V); float nh = max(dot(N, H), 0.0), k = (nh * a2 - nh) * nh + 1.0, g = 0.5 / (facing * sqrt(nv * nv * (1.0 - a2) + a2) + nv * sqrt(facing * facing * (1.0 - a2) + a2));
    shine += sunCol * lit * facing * min(a2 / (k * k) * g, 60.0) * (F0 + (1.0 - F0) * pow(1.0 - max(dot(V, H), 0.0), 5.0)); }
#endif
  for (int i = 0; i < 32; i++) {
    if (float(i) >= uLights) break;
    vec3 c = lamp(i, vPos, L);
    if (max(c.r, max(c.g, c.b)) < 0.0004) continue;
    float nl = max(dot(N, L), 0.0);
    if (uLightKind[i].y > 0.0) {                                                  // a panel
      nl = panel(i, vPos, N) * 3.0;
      vec3 rel = uLightPos[i] - vPos, hit = R * dot(rel, uLightDir[i]) / max(dot(R, uLightDir[i]), 0.001) - rel;      // where the mirrored view meets it
      vec2 on = clamp(vec2(dot(hit, uLightRight[i]), dot(hit, uLightUp[i])), -uLightKind[i].yz, uLightKind[i].yz);
      L = normalize(rel + uLightRight[i] * on.x + uLightUp[i] * on.y);
    }
#ifdef MODERN
    vec3 some = uLightKind[i].y > 0.0 ? vec3(nl) : taken(dot(N, L), leaf, look); if (some.r <= 0.0) continue;
    c *= mix(1.0, lampOpen(i, vPos + flatN * (0.012 + 0.0022 * dist), dist), shadow_dark) * shaded;
    light += c * some; shine += c * glint(N, V, L, a2, F0); if (look == 15) shine += c * glint(flatN, V, L, 0.00003, vec3(0.04)); continue;
#endif
    if (nl <= 0.0) continue;
    c *= mix(1.0, lampOpen(i, vPos + flatN * (0.012 + 0.0022 * dist), dist), shadow_dark) * shaded;
    light += c * nl;
    if (!real) shine += c * pow(max(dot(N, normalize(L + V)), 0.0), gloss) * step(0.0, dot(N, L));
    else { float n2 = max(dot(N, L), 0.0); if (n2 > 0.0) { vec3 H = normalize(L + V); float nh = max(dot(N, H), 0.0), k = (nh * a2 - nh) * nh + 1.0, g = 0.5 / (n2 * sqrt(nv * nv * (1.0 - a2) + a2) + nv * sqrt(n2 * n2 * (1.0 - a2) + a2));
      shine += c * n2 * min(a2 / (k * k) * g, 60.0) * (F0 + (1.0 - F0) * pow(1.0 - max(dot(V, H), 0.0), 5.0)); } }
  }
  if (uPass > 0.5) {                                  // a light probe or a mirror looks at this place
    float back = dot(vNormal, V) < 0.0 ? -1.0 : 1.0;
    gl_FragColor = vec4(back < 0.0 ? vec3(0.0) : min(mix(col, F0, metal), 0.92) * light + col * glow * 3.0 * glow_times * bounce_glow/*GRAPH_BOUNCE*/, dist * back); return;
  }
  if (cartoon > 0.5) { float top = max(light.r, max(light.g, light.b)) + 0.0001; light *= (floor(sqrt(top) * cartoon) + 0.5) / cartoon * (floor(sqrt(top) * cartoon) + 0.5) / cartoon / top; shine = step(0.5, shine) * 1.5; }
  shine *= shine_times;
  vec3 c;
#ifdef MODERN
  {
    vec2 e = mirrorParts(rough, nv); vec3 once = F0 * e.x + e.y, more = 1.0 + F0 * (1.0 / max(e.x + e.y, 0.05) - 1.0);                // light that bounces between the tiny bumps is not lost
    if (uPass < 0.5 && (look < 90 || wet > 0.0)) { vec4 seen = traced(vPos, flatN, R, rough, dist); heavens = mix(heavens, seen.rgb, seen.a); }
    float dull = mix((1.0 - 0.6 * smoothstep(0.6, 0.95, rough)) * max(min(spec * 10.0, 1.0), wet), 1.0, metal);                    // grass and earth shade themselves: no glare at a flat angle
    once *= dull; shine *= more * dull; vec3 mirror = heavens * once * more * mirror_times; c = col * light * (1.0 - metal) * (1.0 - max(once.r, max(once.g, once.b)));
    if (look == 14) c += col * light * 0.9 * pow(1.0 - nv, 4.0);                                                                      // cloth: fibres stand out at the edge
    if (look == 15) { vec3 R2 = reflect(-V, flatN); vec4 s2 = traced(vPos, flatN, R2, 0.05, dist); vec3 h2 = mix(mirrored(vPos, R2, 0.05, skyAt(R2, 0.0) * uAmbient), s2.rgb, s2.a); float f = 0.04 + 0.96 * pow(1.0 - max(dot(flatN, V), 0.0), 5.0); c *= 1.0 - f; mirror = mirror * (1.0 - f) + h2 * f * mirror_times; }
    if (sheet && uHdr > 0.5) {                       // what lies behind it, bent
      vec2 size = vec2(textureSize(uDepth, 0)), q = gl_FragCoord.xy / size; float z = dot(uEye - vPos, uViewBack); vec2 bend = vec2(dot(N, uViewRight), dot(N, uViewUp)) - (look == 10 ? vec2(dot(flatN, uViewRight), dot(flatN, uViewUp)) : vec2(0.0));
      vec2 k = clamp(q - bend * (look == 10 ? 0.10 : 0.07) / (1.0 + 0.25 * z), 0.001, 0.999); float there = 60.0 / (600.05 - (texture2D(uDepth, k).r * 2.0 - 1.0) * 599.95); if (there < z) { k = q; there = 60.0 / (600.05 - (texture2D(uDepth, k).r * 2.0 - 1.0) * 599.95); }
      vec3 back = texture2D(uBehind, k).rgb;
      if (look == 10) {
        float deep = max(there - z, 0.0) * dist / max(z, 0.01); vec3 hue = paint / max(max(paint.r, max(paint.g, paint.b)), 0.001);
        vec3 pass = exp(-deep * (1.2 - water_clear) * 0.9 * (1.25 - hue)); c = back * pass + paint * light * 0.22 * (1.0 - pass);
      } else c = mix(back * mix(vec3(1.0), paint, 0.55), paint * light, (1.0 - glass_clear) * 0.6);
      c *= 1.0 - max(once.r, max(once.g, once.b)); clear = 1.0;
    }
    c += shine + mirror;
  }
#else
  if (real) {                                         // what is mirrored is missing in the colour below, as on real things
    vec4 k = rough * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04); vec2 e = vec2(-1.04, 1.04) * (min(k.x * k.x, exp2(-9.28 * nv)) * k.x + k.y) + k.zw;
    c = col * light * (1.0 - metal) + shine + heavens * (F0 * e.x + e.y) * mirror_times;
  } else {
    vec3 bounce = mirror_times * heavens * (0.04 + 0.5 * pow(1.0 - max(dot(N, V), 0.0), 5.0));
    c = col * light * (1.0 - 0.6 * metal) + shine * spec * mix(vec3(1.0), col, metal) + bounce * mix(0.35, 1.0, metal) + metal * col * heavens * 0.7 * mirror_times;
  }
#endif
#ifdef MODERN
  glow *= 1.6;                                       // the target holds it, and bloom makes something of it
#endif
  c += col * glow * 3.0 * glow_times + edge_color * edge_light * pow(1.0 - max(dot(N, V), 0.0), 3.0);
  //GRAPH_GLOW
  float air = max(dist - fog_from, 0.0), veil = 1.0 - exp(-air * air * uFog * uFog);
  if (fog_ground > 0.0) veil = 1.0 - (1.0 - veil) * exp(-fog_ground * min(dist, 60.0) * 0.12 * exp(-max(vPos.y, 0.0) / fog_height));
#ifdef MODERN
  c = mix(c, mix(skyAt(normalize(vec3(-V.x, max(-V.y, 0.03), -V.z)), 3.0) + uSun * uSunTint * sun_color * 0.10 * sun_halo * pow(max(dot(-V, uSunDir), 0.0), 12.0), pow(fog_color, vec3(2.2)), fog_own), veil * fog_most);   // far things take on the colour of the sky behind them
#else
  c = mix(c, mix(uSky, pow(fog_color, vec3(2.2)), fog_own), veil * fog_most);
#endif
  if (uBeam > 0.0 && uSpot > -0.5) {                 // dust in the light of the torch: a few steps through the air
    int i = int(uSpot); float far = min(dist, 13.0), one = far / 14.0, start = hash(vec3(gl_FragCoord.xy, uTime));
    for (int n = 0; n < 14; n++) {
      vec3 at = uEye - V * one * (float(n) + start); vec4 q = lampPlace(i, at);
      if (q.z > 0.0) beam += lamp(i, at, L) * shadow2D(uSpotShadow, vec3(inTile(q.xy, q.w), q.z)).r * one * (0.35 + 1.3 * noise(at * 1.9 + vec3(0.0, -uTime * 0.09, uTime * 0.05)));
    }
    c += beam * uBeam;
  }
#ifdef MODERN
  clear *= leafy; if (uHdr > 0.5) { gl_FragColor = vec4(clamp(c, 0.0, 400.0), clear); return; }
#endif
  gl_FragColor = vec4(tone(c), clear);
}
