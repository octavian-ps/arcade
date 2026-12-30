#define MODERN
// What scene.frag can do more with the project setting Graphics: Modern, see core/hdr.arc. It comes in where scene.frag says //MODERN.
uniform float uHdr;                          // 1 the picture goes into a target that holds bright light, 0 straight onto the screen
uniform samplerCube uSkyMap;                 // the sky without its sun, clouds and stars; the smaller sizes are blurred
uniform sampler2D uOldPic, uOldDeep;         // the picture before this one and its depth
uniform vec3 uOldOpen;                       // how wide and high it saw, and whether there is one
uniform vec3 uSunTint;                       // a low sun is orange
uniform sampler2D uBehind;                   // what lies behind glass and water
uniform float uRelief;                       // how deep the dark parts of a picture lie, in metres
uniform sampler3D uCloud;                    // soft noise that fits together on all sides
float dice(vec2 p);
vec3 skyAt(vec3 d, float blur) { return textureLod(uSkyMap, d, blur).rgb; }

// ---- the sky ----
// Light that air and haze scatter towards the eye, in kilometres. d where one looks, s towards the sun.
float airEnd(vec3 p, vec3 d, float r) { float b = dot(p, d), c = dot(p, p) - r * r, h = b * b - c; return h < 0.0 ? -1.0 : -b + sqrt(h); }
vec3 airThin(vec3 p, vec3 s) {              // what is left of the sunlight at p
  float far = airEnd(p, s, 6460.0) / 6.0; vec3 sum = vec3(0.0);
  for (int i = 0; i < 6; i++) { float h = max(length(p + s * far * (float(i) + 0.5)) - 6360.0, 0.0); sum += vec3(exp(-h / 8.0), exp(-h / 1.2), max(0.0, 1.0 - abs(h - 25.0) / 15.0)) * far; }
  return exp(-(vec3(0.0058, 0.0135, 0.0331) * sum.x + 0.0050 * sum.y + vec3(0.00065, 0.00188, 0.00008) * sum.z));
}
vec3 airColor(vec3 d, vec3 s, float haze) {
  vec3 p = vec3(0.0, 6360.2, 0.0); d.y = max(d.y, 0.0); d = normalize(d); s = normalize(vec3(s.x, max(s.y, 0.01), s.z));
  float far = airEnd(p, d, 6460.0), before = 0.0, c = dot(d, s); vec3 sum = vec3(0.0), deep = vec3(0.0);
  float ray = 0.0597 * (1.0 + c * c), mie = 0.0336 / pow(1.5776 - 1.52 * c, 1.5);
  for (int i = 0; i < 16; i++) {
    float t = far * pow((float(i) + 0.7) / 16.0, 2.0), one = t - before; before = t; vec3 q = p + d * t; float h = max(length(q) - 6360.0, 0.0);
    vec3 a = vec3(0.0058, 0.0135, 0.0331) * exp(-h / 8.0), o = vec3(0.00065, 0.00188, 0.00008) * max(0.0, 1.0 - abs(h - 25.0) / 15.0); float m = 0.0045 * haze * exp(-h / 1.2);
    deep += (a + o + m * 1.1) * one; vec3 thin = airThin(q, s);
    sum += exp(-deep) * one * (thin * (a * ray + m * mie) + (a + m) * 0.016 * sqrt(thin));                   // the last part: light that was scattered more than once
  }
  return sum;
}
// The colour of the scene is what the sky is on average; the air decides how it is spread and what a low sun does to it.
vec3 skyMade(vec3 d) {
  float day = smoothstep(0.0, 0.25, uSun), down = smoothstep(0.02, -0.12, d.y); vec3 e = vec3(d.x, abs(d.y), d.z);
  vec3 night = mix(uSky, uSky * vec3(0.30, 0.42, 0.68), pow(clamp(e.y, 0.0, 1.0), 0.55) * sky_deep), c = night;
  if (day > 0.0) {
    vec2 f = normalize(uSunDir.xz + vec2(0.0001, 0.0)); float s = max(uSunDir.y, 0.03); vec3 sun = normalize(vec3(uSunDir.x, s, uSunDir.z)), all = vec3(0.0), noon = vec3(0.0), high = vec3(0.643, 0.766, 0.0);
    for (int i = 0; i < 4; i++) { float a = 0.785 + 1.5708 * float(i); vec3 k = vec3(0.80 * cos(a), 0.60, 0.80 * sin(a)); all += airColor(k, vec3(length(sun.xz), sun.y, 0.0), 1.0); noon += airColor(k, high, 1.0); }
    noon = pow(noon / dot(noon, vec3(0.2126, 0.7152, 0.0722)), vec3(0.45)); vec3 air = airColor(e, sun, 1.0) / (dot(all, vec3(0.2126, 0.7152, 0.0722)) * 0.25) / noon;
    float top = dot(air, vec3(0.2126, 0.7152, 0.0722)); air = mix(air, vec3(top), 0.85 * smoothstep(0.0, 0.45, (uSky.r - uSky.b) / max(uSky.r, 0.001))) * min(1.0, 1.05 / top + 0.22);    // a sky that was painted as dusk is not coloured twice
                                                                // the glare around the sun is added by its halo
    c = uSky * mix(vec3(1.0), air, min(sky_deep, 1.5) * 0.85); c = mix(night, max(c, 0.0), day);
  }
  return c * mix(vec3(1.0), vec3(0.42, 0.39, 0.36), down);                                                                                            // below the horizon: the ground
}
float cloudAt(vec3 p, float lod) {
  float n = textureLod(uCloud, p * vec3(0.11, 0.22, 0.11), lod).r, k = textureLod(uCloud, p * 0.41 + 0.37, lod).r; return n * 0.72 + k * 0.28;
}
// Clouds: a few steps through a layer, each looks towards the sun to see how much cloud is in the way.
vec3 cloudy(vec3 c, vec3 d) {
  if (clouds <= 0.0 || d.y < 0.015) return c;
#ifdef FAST
  const int STEPS = 6;
#else
  const int STEPS = 12;
#endif
  float reach = 1.0 / (d.y + 0.10), need = 0.70 - 0.42 * clouds, clear = 1.0, one = 1.0 / float(STEPS), turn = dice(gl_FragCoord.xy), day = clamp(uSun, 0.0, 1.0); vec3 sum = vec3(0.0), wind = vec3(1.0, 0.0, 0.35) * uTime * 0.02 * cloud_speed;
  vec3 sun = sun_color * uSunTint * uSun * 1.15, high = mix(uSky, vec3(dot(uSky, vec3(0.3333))), 0.5) * 1.15 + 0.05 * sun; float c0 = dot(d, uSunDir), glow = 0.55 + 1.3 * pow(max(c0, 0.0), 8.0);
  for (int i = 0; i < STEPS; i++) {
    float h = (float(i) + turn) * one; vec3 p = d * reach * (2.6 + 0.75 * h) / cloud_size + wind; float body = smoothstep(0.0, 0.25, h) * smoothstep(1.0, 0.45, h);
    float k = smoothstep(need, need + 0.24, cloudAt(p, 0.0) - 0.10 * (1.0 - body)) * body; if (k < 0.01) continue;
    float over = 0.0; for (int j = 1; j < 4; j++) { vec3 q = p + uSunDir * 0.17 * float(j); over += smoothstep(need, need + 0.24, cloudAt(q, 1.0)); }
    float lit = exp(-over * 0.55) * 0.85 + 0.20, part = 1.0 - exp(-k * 5.0 * one * 2.4);
    sum += clear * part * (sun * lit * glow + high * (0.45 + 0.55 * h)); clear *= 1.0 - part; if (clear < 0.02) break;
  }
  float far = smoothstep(0.015, 0.16, d.y); return mix(c, c * clear + sum, far);
}

// ---- what the picture before this one knows ----
vec3 inOld(vec3 at) { vec3 r = at - uOldEye; float z = -dot(r, uOldBack); return vec3(vec2(dot(r, uOldRight), dot(r, uOldUp)) / (max(z, 0.01) * uOldOpen.xy) * 0.5 + 0.5, z); }
float oldDeep(vec2 q) { return 60.0 / (600.05 - (textureLod(uOldDeep, q, 0.0).r * 2.0 - 1.0) * 599.95); }
// Follows a mirrored ray through it. rgb what it meets, a how sure that is.
vec4 traced(vec3 at, vec3 N, vec3 R, float rough, float dist) {
  if (uOldOpen.z < 0.5 || rough > 0.52) return vec4(0.0);
#ifdef FAST
  const int STEPS = 16;
#else
  const int STEPS = 72;
#endif
  vec3 from = at + N * (0.01 + 0.004 * dist); float len = 3.0 + 1.6 * dist, back = -dot(R, uOldBack), z0 = -dot(from - uOldEye, uOldBack);
  if (z0 < 0.06) return vec4(0.0);
  if (back < 0.0) len = min(len, (z0 - 0.06) / -back);
  vec3 a = inOld(from), b = inOld(from + R * len); vec2 way = b.xy - a.xy;
  vec2 room = (step(vec2(0.0), way) - a.xy) / (way + vec2(equal(way, vec2(0.0))) * 0.00001); float most = clamp(min(room.x, room.y), 0.0, 1.0);      // to the edge of the picture
  float turn = dice(gl_FragCoord.xy), last = 0.0, za = 1.0 / a.z, zb = 1.0 / b.z, before = a.z;
  float steps = clamp(length(way * most * vec2(textureSize(uOldPic, 0))) / 5.0, 12.0, float(STEPS));                                              // one every five pixels, while that is enough
  for (int i = 0; i < STEPS; i++) {
    if (float(i) >= steps) break;
    float s = most * pow((float(i) + 0.6 + 0.4 * turn) / steps, 1.35); vec2 q = a.xy + way * s; float z = 1.0 / mix(za, zb, s), there = oldDeep(q), thick = 0.06 + 0.03 * z + abs(z - before) * 1.6;
    if (z > there && z - there < thick) {
      float lo = last, hi = s; for (int j = 0; j < 5; j++) { float m = (lo + hi) * 0.5; if (1.0 / mix(za, zb, m) > oldDeep(a.xy + way * m)) hi = m; else lo = m; }
      q = a.xy + way * hi; z = 1.0 / mix(za, zb, hi); there = oldDeep(q); if (abs(z - there) > 0.08 + 0.05 * z) { last = s; before = z; continue; }
      vec2 e = min(q, 1.0 - q); float sure = smoothstep(0.0, 0.09, min(e.x, e.y * 1.3)) * smoothstep(0.52, 0.34, rough) * smoothstep(1.0, 0.75, hi) * smoothstep(-0.85, -0.45, back);
      float wide = length((q - a.xy) * vec2(textureSize(uOldPic, 0))) * rough * rough * 0.7;
      return vec4(min(textureLod(uOldPic, q, clamp(log2(max(wide, 1.0)), 0.0, 6.0)).rgb, 40.0), sure);
    }
    last = s; before = z;
  }
  return vec4(0.0);
}
// Small shadows right where things touch, finer than any shadow picture.
float touching(vec3 at, vec3 N, vec3 L, float dist) {
#ifndef FAST
  if (uOldOpen.z < 0.5 || dist > 40.0) return 1.0;
  float len = 0.10 + 0.018 * dist, turn = dice(gl_FragCoord.xy); vec3 from = at + N * (0.004 + 0.0025 * dist);
  for (int i = 0; i < 10; i++) {
    vec3 q = inOld(from + L * len * (float(i) + turn) / 10.0); if (min(min(q.x, q.y), min(1.0 - q.x, 1.0 - q.y)) < 0.0) return 1.0;
    float in_it = q.z - oldDeep(q.xy); if (in_it > 0.003 + 0.0015 * dist && in_it < 0.06 + len * 0.6) return 0.25 + 0.75 * smoothstep(20.0, 40.0, dist) ;
  }
#endif
  return 1.0;
}

// ---- surfaces ----
// Moves a place on the surface sideways. way: along it, in metres. Gives how much of the next pixel to the right and above that is.
vec2 along(vec3 N, vec3 way) { vec3 a = dFdx(vPos), b = dFdy(vPos), r1 = cross(b, N), r2 = cross(N, a); float det = dot(a, r1); return abs(det) < 1e-12 ? vec2(0.0) : vec2(dot(way, r1), dot(way, r2)) / det; }
// Tilts the surface where h, the height in metres, changes.
vec3 raised(vec3 N, float h) {
  vec3 a = dFdx(vPos), b = dFdy(vPos), r1 = cross(b, N), r2 = cross(N, a); float det = dot(a, r1), hx = clamp(dFdx(h), -0.7 * length(a), 0.7 * length(a)), hy = clamp(dFdy(h), -0.7 * length(b), 0.7 * length(b));
  return normalize(abs(det) * N - sign(det) * (hx * r1 + hy * r2) + N * 1e-12);
}
// Joints between bricks and tiles lie deeper: looks along the view until it meets the wall. Gives the shift of the pattern.
vec3 sunken(vec3 p, vec3 N, vec3 V, int look, float dist) {
#ifndef FAST
  if ((look != 6 && look != 9) || dist > 14.0) return p;
  float deep = look == 6 ? 0.014 : 0.004; vec2 size = look == 6 ? vec2(0.44, 0.15) : vec2(0.30), k = along(N, -(V - N * dot(N, V)) / max(dot(N, V), 0.2) * deep); vec3 way = dFdx(p) * k.x + dFdy(p) * k.y, a = abs(vFlat);
  for (int i = 0; i < 10; i++) {
    float t = float(i) / 10.0; vec3 s = p + way * t; vec2 q = (a.y > a.x && a.y > a.z ? s.xz : (a.x > a.z ? s.zy : s.xy)) / size; if (look == 6) q.x += 0.5 * mod(floor(q.y), 2.0);
    vec2 e = (0.5 - abs(fract(q) - 0.5)) * size; if (min(e.x, e.y) > (look == 6 ? 0.010 : 0.007) - 0.004 * t) return s;
  }
  return p + way;
#else
  return p;
#endif
}
// The same for a picture whose dark parts lie deeper.
vec2 dug(sampler2D pic, vec2 uv, vec3 N, vec3 V, float dist) {
#ifndef FAST
  if (dist > 14.0) return uv;
  vec2 gx = dFdx(uv), gy = dFdy(uv), k = along(N, -(V - N * dot(N, V)) / max(dot(N, V), 0.2) * uRelief), way = gx * k.x + gy * k.y; float last = 0.0, over = 0.0;
  for (int i = 1; i <= 16; i++) {
    float t = float(i) / 16.0, low = 1.0 - dot(textureGrad(pic, uv + way * t, gx, gy).rgb, vec3(0.30, 0.59, 0.11)), now = low - t;
    if (now <= 0.0) return uv + way * mix(t - 0.0625, t, last / max(last - now, 0.0001));
    last = now;
  }
  return uv + way;
#else
  return uv;
#endif
}
// How much light from a side a surface takes in, n: 1 straight on, below 0 from behind. Leaves let light through, skin carries it around the edge.
vec3 taken(float n, bool leaf, int look) {
  if (leaf) return max(n, 0.0) + vec3(0.62, 0.72, 0.25) * max(-n, 0.0);
  if (look == 13) { vec3 w = vec3(0.36, 0.13, 0.07); return max((n + w) / ((1.0 + w) * (1.0 + w)), 0.0); }
  if (look == 14) return vec3(max((n + 0.25) / 1.56, 0.0));
  return vec3(max(n, 0.0));
}
// Highlight of a lamp in direction L. a2: roughness to the fourth
vec3 glint(vec3 N, vec3 V, vec3 L, float a2, vec3 F0) {
  float nl = dot(N, L); if (nl <= 0.0) return vec3(0.0);
  vec3 H = normalize(L + V); float nv = max(dot(N, V), 0.001), nh = max(dot(N, H), 0.0), k = (nh * a2 - nh) * nh + 1.0, g = 0.5 / (nl * sqrt(nv * nv * (1.0 - a2) + a2) + nv * sqrt(nl * nl * (1.0 - a2) + a2));
  return nl * min(a2 / (k * k) * g, 400.0) * (F0 + (1.0 - F0) * pow(1.0 - max(dot(V, H), 0.0), 5.0));
}
vec2 mirrorParts(float rough, float nv) { vec4 k = rough * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04); return vec2(-1.04, 1.04) * (min(k.x * k.x, exp2(-9.28 * nv)) * k.x + k.y) + k.zw; }
