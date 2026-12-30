#version 130
#extension GL_ARB_texture_multisample : require
// From the target that holds bright light to the picture on the screen, see core/hdr.arc
in vec2 uv;
uniform float uMode;       // 0 joins the samples, 1 half the size, 2 the same and larger again, 3 how bright it is, 4 light to colours, 5 clean edges, 6 soft noise for clouds
uniform sampler2DMS uMany, uManyDeep;
uniform sampler2D uPicture, uSecond, uAdapt;
uniform vec3 uSize;        // pixels of what is read, and how many samples it has
uniform vec3 uGive;        // what a mode needs, see there
uniform vec3 uTint;
uniform float exposure, tone_curve;
//TONE
float most(vec3 c) { return max(c.r, max(c.g, c.b)); }
float grey(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
float dice(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
vec3 at(vec2 q) { return textureLod(uPicture, q, 0.0).rgb; }
float hash(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float lattice(vec3 p, float n) {                      // noise that begins again after n
  vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); float v = 0.0;
  for (int k = 0; k < 8; k++) { vec3 o = vec3(k & 1, (k >> 1) & 1, k >> 2), t = mix(1.0 - f, f, o); v += t.x * t.y * t.z * hash(mod(i + o, n)); }
  return v;
}
void main() {
  gl_FragColor = vec4(0.0, 0.0, 0.0, 1.0);
  if (uMode < 0.5) {                                  // very bright samples count less, or edges in front of a lamp would stay jagged
    ivec2 p = ivec2(gl_FragCoord.xy); vec3 sum = vec3(0.0); float all = 0.0; int n = int(uSize.z + 0.5);
    for (int i = 0; i < n; i++) { vec3 c = texelFetch(uMany, p, i).rgb; float w = 1.0 / (1.0 + most(c) * uGive.x); sum += c * w; all += w; }
    sum /= all; gl_FragColor.rgb = sum.r + sum.g + sum.b < 100000.0 ? max(sum, 0.0) : vec3(0.0); gl_FragDepth = texelFetch(uManyDeep, p, 0).r; return;
  }
  gl_FragDepth = 0.5; vec2 px = 1.0 / uSize.xy;
  if (uMode < 1.5) {                                  // 13 places. uGive.x: the first time, single glaring pixels are held back
    vec3 a = at(uv + px * vec2(-2, 2)), b = at(uv + px * vec2(0, 2)), c = at(uv + px * vec2(2, 2)), d = at(uv + px * vec2(-2, 0)), e = at(uv), f = at(uv + px * vec2(2, 0)), g = at(uv + px * vec2(-2, -2)), h = at(uv + px * vec2(0, -2)), i = at(uv + px * vec2(2, -2));
    vec3 j = at(uv + px * vec2(-1, 1)), k = at(uv + px), l = at(uv - px), m = at(uv + px * vec2(1, -1));
    vec3 q0 = (j + k + l + m) * 0.25, q1 = (a + b + d + e) * 0.25, q2 = (b + c + e + f) * 0.25, q3 = (d + e + g + h) * 0.25, q4 = (e + f + h + i) * 0.25;
    if (uGive.x > 0.5) { float k0 = 0.5 / (1.0 + grey(q0)), k1 = 0.125 / (1.0 + grey(q1)), k2 = 0.125 / (1.0 + grey(q2)), k3 = 0.125 / (1.0 + grey(q3)), k4 = 0.125 / (1.0 + grey(q4)); gl_FragColor.rgb = (q0 * k0 + q1 * k1 + q2 * k2 + q3 * k3 + q4 * k4) / (k0 + k1 + k2 + k3 + k4); }
    else gl_FragColor.rgb = q0 * 0.5 + (q1 + q2 + q3 + q4) * 0.125;
    return;
  }
  if (uMode < 2.5) {                                  // added to the next larger size. uGive.x: how wide, y: how much
    vec2 w = px * uGive.x; vec3 s = at(uv) * 4.0 + (at(uv + vec2(w.x, 0.0)) + at(uv - vec2(w.x, 0.0)) + at(uv + vec2(0.0, w.y)) + at(uv - vec2(0.0, w.y))) * 2.0 + at(uv + w) + at(uv - w) + at(uv + vec2(w.x, -w.y)) + at(uv + vec2(-w.x, w.y));
    gl_FragColor.rgb = s / 16.0 * uGive.y; return;
  }
  if (uMode < 3.5) {                                  // the average brightness, the middle counts more. uGive: how strongly eyes adapt, darkest and brightest; uTint.x: how much of it at once
    float sum = 0.0, all = 0.0;
    for (int y = 0; y < 12; y++) for (int x = 0; x < 20; x++) { vec2 q = (vec2(x, y) + 0.5) / vec2(20.0, 12.0), m = q - 0.5; float w = 1.0 - 1.2 * dot(m, m); sum += log2(grey(textureLod(uPicture, q, 5.0).rgb) * exposure + 0.002) * w; all += w; }
    float want = clamp((log2(0.26) - sum / all) * uGive.x, log2(uGive.y), log2(uGive.z)), was = texelFetch(uAdapt, ivec2(0), 0).r, k = uTint.x; if (want > was && k < 1.0) k *= 0.5;            // it takes longer to get used to the dark
    gl_FragColor = vec4(mix(was, want, min(k, 1.0))); return;
  }
  if (uMode < 4.5) {                                  // uGive.x how much bloom, uTint its colour
    vec3 c = at(uv), b = textureLod(uSecond, uv, 0.0).rgb * uTint; c = mix(c, b, uGive.x) * exp2(texelFetch(uAdapt, ivec2(0), 0).r);
    c = curve(c * exposure, tone_curve) + (dice(gl_FragCoord.xy) + dice(gl_FragCoord.yx + 17.3) - 1.0) / 255.0; gl_FragColor = vec4(c, grey(c)); return;
  }
  if (uMode < 5.5) {                                  // finds edges that are still jagged and blurs only along them; the rest gets a little sharper. uGive.x: how much
    vec4 mid = textureLod(uPicture, uv, 0.0); float m = mid.a, n = textureLod(uPicture, uv + vec2(0, px.y), 0.0).a, s = textureLod(uPicture, uv - vec2(0, px.y), 0.0).a, e = textureLod(uPicture, uv + vec2(px.x, 0), 0.0).a, w = textureLod(uPicture, uv - vec2(px.x, 0), 0.0).a;
    float high = max(m, max(max(n, s), max(e, w))), low = min(m, min(min(n, s), min(e, w))), range = high - low; vec3 c = mid.rgb; gl_FragDepth = textureLod(uSecond, uv, 0.0).r;
    vec3 round_ = at(uv + vec2(0, px.y)) + at(uv - vec2(0, px.y)) + at(uv + vec2(px.x, 0)) + at(uv - vec2(px.x, 0));
    if (range > max(0.045, high * 0.13)) {
      float ne = textureLod(uPicture, uv + px, 0.0).a, sw = textureLod(uPicture, uv - px, 0.0).a, se = textureLod(uPicture, uv + vec2(px.x, -px.y), 0.0).a, nw = textureLod(uPicture, uv + vec2(-px.x, px.y), 0.0).a;
      float across = abs(nw + ne - 2.0 * n) + 2.0 * abs(w + e - 2.0 * m) + abs(sw + se - 2.0 * s), up = abs(nw + sw - 2.0 * w) + 2.0 * abs(n + s - 2.0 * m) + abs(ne + se - 2.0 * e);
      bool flat_ = up >= across; float a = flat_ ? n : e, b = flat_ ? s : w, ga = abs(a - m), gb = abs(b - m); vec2 step_ = flat_ ? vec2(0, px.y) : vec2(px.x, 0), go = flat_ ? vec2(px.x, 0) : vec2(0, px.y); if (ga < gb) step_ = -step_;
      float edge = (m + (ga < gb ? b : a)) * 0.5, slope = max(ga, gb) * 0.25; vec2 q = uv + step_ * 0.5, l = q, r = q; float dl = 0.0, dr = 0.0, fl = 0.0, fr = 0.0;
      for (int i = 0; i < 9; i++) { float one = i < 4 ? 1.0 : (i < 7 ? 2.0 : 5.0); if (abs(fl) < slope) { l -= go * one; dl += one; fl = textureLod(uPicture, l, 0.0).a - edge; } if (abs(fr) < slope) { r += go * one; dr += one; fr = textureLod(uPicture, r, 0.0).a - edge; } }
      float near = min(dl, dr), shift = ((dl < dr ? fl : fr) < 0.0) != (m - edge < 0.0) ? 0.5 - near / (dl + dr) : 0.0;
      float sub = abs((2.0 * (n + s + e + w) + ne + nw + se + sw) / 12.0 - m) / range; sub = smoothstep(0.0, 1.0, clamp(sub, 0.0, 1.0)); shift = max(shift, sub * sub * 0.6);
      c = at(uv + step_ * shift);
    } else { float k = uGive.x * sqrt(clamp(min(low, 1.0 - high) / max(high, 0.001), 0.0, 1.0)) * 0.2; c = clamp((c - round_ * k) / (1.0 - 4.0 * k), 0.0, 1.0); }
    gl_FragColor = vec4(c, 1.0); return;
  }
  vec3 p = vec3(uv, uGive.x); float v = 0.0, k = 0.5; for (float n = 6.0; n < 50.0; n *= 2.0) { v += k * lattice(p * n, n); k *= 0.5; } gl_FragColor = vec4(v / 0.875);
}
