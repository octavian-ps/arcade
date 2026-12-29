#version 130
in vec3 vPos, vNormal, vLocal, vColor, vFlat;
in vec2 vUv;
flat in vec2 vMat;
uniform vec3 uEye, uSunDir, uSunRight, uSunUp, uCenter, uSky;
uniform float uSun, uAmbient, uFog, uReach, uTime;
uniform vec3 uLightPos[8], uLightCol[8], uLightDir[8], uLightCone[8];   // cone: fade with distance, edge, softness
uniform sampler2DShadow uShadow, uSpotShadow;
uniform sampler2D uPic, uBump, uKind;       // colour, normals, and roughness + metal + where it shines
uniform vec3 uSoft, uTraits;                 // softness of shadows; bumps, roughness, metal of a model, or metres, shine, metal of a picture
uniform float uPics;                         // 0 none, 1 a model with pictures, 2 one picture laid over any shape
uniform vec3 uSpotRight, uSpotUp;            // the spot light with a shadow
uniform float uSpot, uSpotTan, uBeam;        // its number or -1, how wide it is, how dusty the air is

// project settings with the same names, see LIGHT_NAMES in render.arc
uniform float tone_curve, exposure, shadow_dark, glow_times, shine_times, mirror_times, cartoon, edge_light, fog_from, fog_most, fog_ground, fog_height, fog_own;
uniform float sky_deep, sun_size, sun_halo, stars, clouds, cloud_size, cloud_speed, snow, wet, moss, pattern_size, pattern_strong, one_color, water_speed, water_waves, water_clear, glass_clear;
uniform vec3 sun_color, edge_color, fog_color;

float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
  vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
             mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return 0.5 * noise(p) + 0.25 * noise(p * 2.1) + 0.125 * noise(p * 4.3) + 0.0625 * noise(p * 8.7); }

vec3 sky(vec3 d) {
  float up = clamp(d.y, 0.0, 1.0);
  vec3 c = mix(uSky, uSky * vec3(0.30, 0.42, 0.68), pow(up, 0.55) * sky_deep);
  float s = max(dot(d, uSunDir), 0.0), big = sun_size * sun_size;
  return max(c, 0.0) + uSun * vec3(1.0, 0.85, 0.6) * (0.10 * sun_halo * pow(s, 12.0) + 3.0 * step(0.001, big) * smoothstep(1.0 - 0.0006 * big, 1.0 - 0.0002 * big, s));
}
// what is only in the sky itself and in no reflection
vec3 heaven(vec3 d) {
  vec3 c = sky(d);
  if (stars > 0.0 && d.y > 0.0) {
    vec3 g = d * 90.0, i = floor(g); float h = hash(i + 0.37), far = length(fract(g) - 0.5);
    c += stars * step(0.93, h) * smoothstep(0.28, 0.0, far) * (0.4 + 0.6 * sin(uTime * (1.0 + 3.0 * h) + h * 90.0)) * 1.5 * smoothstep(0.0, 0.2, d.y);
  }
  if (clouds > 0.0 && d.y > 0.02) {
    vec2 q = d.xz / (d.y + 0.12) / cloud_size * 1.6 + uTime * 0.012 * cloud_speed;
    float n = fbm(vec3(q, uTime * 0.01 * cloud_speed) * 1.7) * 1.07, k = smoothstep(0.78 - 0.55 * clouds, 1.0 - 0.45 * clouds, n + 0.2);
    c = mix(c, (uSky * 0.6 + 0.25 * uSun * sun_color) * (1.5 - 0.7 * n), k * smoothstep(0.02, 0.25, d.y));
  }
  return c;
}
vec3 tone(vec3 c) { c *= exposure;
  if (tone_curve > 1.5) return pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2));
  if (tone_curve > 0.5) return pow(c / (1.0 + c), vec3(1.0 / 2.2));
  c = c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14); return pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2)); }

// the side of a box the pixel is on: two coordinates to lay a flat pattern over it, in metres
vec2 side(vec3 p) { vec3 a = abs(vFlat); return a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? p.zy : p.xy); }
// bricks and tiles: x = 1 in a joint, yz = the number of the stone
vec3 stones(vec2 q, vec2 size, float shift, float joint) {
  q /= size; q.x += shift * mod(floor(q.y), 2.0); vec2 n = floor(q), f = abs(fract(q) - 0.5) * size;
  vec2 w = fwidth(q) * size + 0.002; vec2 e = smoothstep(size * 0.5 - joint - w, size * 0.5 - joint + w, f);
  return vec3(max(e.x, e.y), n);
}
// light of one lamp at a place, without the surface
vec3 lamp(int i, vec3 at, out vec3 L) {
  vec3 d = uLightPos[i] - at; float r2 = dot(d, d); L = d / sqrt(r2 + 0.0001);
  float k = uLightCone[i].x, end = clamp(1.0 - r2 * r2 * k * k * 0.02, 0.0, 1.0);        // ends for good at about 4.5 times its reach
  vec3 c = uLightCol[i] / (1.0 + r2 * k) * end * end;
  if (uLightCone[i].y > -1.5) { float q = max((dot(L, uLightDir[i]) - uLightCone[i].y) * uLightCone[i].z, 0.0), a = min(q, 1.0); c *= a * a * (0.35 + 0.65 * q * q * 0.16); }   // brightest in the middle
  return c;
}
const float NEAR = 0.12, FAR = 45.0;
vec3 spotPlace(vec3 at, int i) {
  vec3 rel = at - uLightPos[i]; float z = -dot(rel, uLightDir[i]);
  if (z < NEAR) return vec3(0.0, 0.0, -1.0);
  vec2 q = vec2(dot(rel, uSpotRight), dot(rel, uSpotUp)) / (z * uSpotTan);
  return vec3(q, (FAR + NEAR) / (FAR - NEAR) - 2.0 * FAR * NEAR / (FAR - NEAR) / z) * 0.5 + 0.5;
}

void main() {
  vec3 toEye = uEye - vPos; float dist = length(toEye); vec3 V = toEye / dist;
  int look = int(vMat.y + 0.5);
  if (look == 98) { gl_FragColor = vec4(vColor, vMat.x * smoothstep(1.0, 0.45, length(vNormal))); return; }   // particles: a soft dot
  if (look == 99) { gl_FragColor = vec4(tone(heaven(-V)), 1.0); return; }
  vec3 N = normalize(vNormal);
  if (dot(N, V) < 0.0) N = -N;
  vec3 col = pow(vColor, vec3(2.2)); float gloss = 24.0, spec = 0.10, metal = 0.0, glow = vMat.x, clear = 1.0; vec3 p = vLocal / pattern_size, paint = col;
  if (uPics > 0.5) {
    vec2 uv = uPics > 1.5 ? side(vLocal) * uTraits.x : vUv;
    col *= pow(texture2D(uPic, uv).rgb, vec3(2.2));
    if (uPics < 1.5) {
      vec3 k = texture2D(uKind, uv).rgb; k.r = min(k.r * uTraits.y, 1.0); k.g = min(k.g * uTraits.z, 1.0);
      gloss = exp2(1.0 + 8.5 * (1.0 - k.r)); spec = mix(0.05, 0.9, k.g) * (gloss + 6.0) / 30.0; metal = k.g; glow *= k.b;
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
  if (uPics < 0.5 && look != 10 && look != 12) col = mix(paint, col, pattern_strong);
  if (moss > 0.0) { float k = smoothstep(1.0 - moss, 1.15 - moss, fbm(vPos * 1.3) * 1.07 + 0.12 * N.y); col = mix(col, vec3(0.05, 0.11, 0.025) * (0.6 + 0.8 * fbm(vPos * 9.0)), k); spec *= 1.0 - k; metal *= 1.0 - k; }
  if (wet > 0.0) { col *= 1.0 - 0.45 * wet; spec = mix(spec, 0.9, wet * (0.35 + 0.65 * max(N.y, 0.0))); gloss = mix(gloss, 180.0, wet); }
  if (snow > 0.0) { float k = smoothstep(0.75 - 0.6 * snow, 1.0 - 0.6 * snow, N.y + 0.25 * (fbm(vPos * 2.3) - 0.45)) * min(snow * 3.0, 1.0); col = mix(col, vec3(0.55, 0.59, 0.66), k); spec = mix(spec, 0.08, k); metal *= 1.0 - k; }
  if (one_color > 0.0) { col = mix(col, vec3(0.42), one_color); metal *= 1.0 - one_color; spec = mix(spec, 0.05, one_color); }
  vec3 rel = vPos - uCenter;
  vec3 s = vec3(dot(rel, uSunRight), dot(rel, uSunUp), -dot(rel, uSunDir)) / uReach;
  float lit = 1.0, facing = dot(N, uSunDir);
  if (uSun > 0.0 && max(abs(s.x), max(abs(s.y), abs(s.z))) < 0.98) {
    lit = 0.0; vec3 t = s * 0.5 + 0.5; t.z -= 0.0011 + 0.0016 * (1.0 - clamp(facing, 0.0, 1.0));
    for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) lit += shadow2D(uShadow, vec3(t.xy + vec2(x, y) * uSoft.x, t.z)).r / 9.0;
  }
  lit = mix(1.0, lit, shadow_dark);
  vec3 sunCol = sun_color * uSun * 1.7;
  vec3 light = uAmbient * mix(uSky * vec3(0.35, 0.32, 0.30), uSky, 0.5 + 0.5 * N.y);
  vec3 shine = vec3(0.0), beam = vec3(0.0), L;
  light += sunCol * max(facing, 0.0) * lit;
  shine += sunCol * lit * step(0.0, facing) * pow(max(dot(N, normalize(uSunDir + V)), 0.0), gloss);
  for (int i = 0; i < 8; i++) {
    vec3 c = lamp(i, vPos, L);
    if (max(c.r, max(c.g, c.b)) < 0.0004) continue;
    if (i == int(uSpot)) {
      vec3 q = spotPlace(vPos + normalize(vNormal) * sign(dot(vNormal, V)) * (0.012 + 0.0022 * dist), i); float open = 0.0;
      for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) open += shadow2D(uSpotShadow, vec3(q.xy + vec2(x, y) * uSoft.y, q.z)).r / 9.0;
      c *= q.z < 0.0 ? 1.0 : mix(1.0, open, shadow_dark);
    }
    light += c * max(dot(N, L), 0.0); shine += c * pow(max(dot(N, normalize(L + V)), 0.0), gloss) * step(0.0, dot(N, L));
  }
  if (cartoon > 0.5) { float top = max(light.r, max(light.g, light.b)) + 0.0001; light *= (floor(sqrt(top) * cartoon) + 0.5) / cartoon * (floor(sqrt(top) * cartoon) + 0.5) / cartoon / top; shine = step(0.5, shine) * 1.5; }
  shine *= shine_times;
  vec3 bounce = mirror_times * sky(reflect(-V, N)) * uAmbient * (0.04 + 0.5 * pow(1.0 - max(dot(N, V), 0.0), 5.0));
  vec3 c = col * light * (1.0 - 0.6 * metal) + shine * spec * mix(vec3(1.0), col, metal) + bounce * mix(0.35, 1.0, metal) + metal * col * sky(reflect(-V, N)) * uAmbient * 0.7 * mirror_times;
  c += col * glow * 3.0 * glow_times + edge_color * edge_light * pow(1.0 - max(dot(N, V), 0.0), 3.0);
  float air = max(dist - fog_from, 0.0), veil = 1.0 - exp(-air * air * uFog * uFog);
  if (fog_ground > 0.0) veil = 1.0 - (1.0 - veil) * exp(-fog_ground * min(dist, 60.0) * 0.12 * exp(-max(vPos.y, 0.0) / fog_height));
  c = mix(c, mix(uSky, pow(fog_color, vec3(2.2)), fog_own), veil * fog_most);
  if (uBeam > 0.0 && uSpot > -0.5) {                 // dust in the light of the torch: a few steps through the air
    int i = int(uSpot); float far = min(dist, 13.0), one = far / 14.0, start = hash(vec3(gl_FragCoord.xy, uTime));
    for (int n = 0; n < 14; n++) {
      vec3 at = uEye - V * one * (float(n) + start); vec3 q = spotPlace(at, i);
      if (q.z > 0.0) beam += lamp(i, at, L) * shadow2D(uSpotShadow, q).r * one * (0.35 + 1.3 * noise(at * 1.9 + vec3(0.0, -uTime * 0.09, uTime * 0.05)));
    }
    c += beam * uBeam;
  }
  gl_FragColor = vec4(tone(c), clear);
}
