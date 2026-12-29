#version 130
// The last look at the finished picture: what a lens, a film or a nightmare would do to it.
in vec2 uv;
uniform sampler2D uPicture;
uniform float uTime, uWide;
uniform vec3 uSize;       // pixels
uniform vec3 uLens;       // dark corners, colour fringes, how much the picture tears
uniform vec3 uGrade;      // colourfulness, contrast, film grain
uniform vec3 uTint;
uniform vec4 uFade;       // a colour over everything, and how much of it
// project settings with the same names, see POST_NAMES in render.arc
uniform float picture_gamma, warmth, hue_turn, vibrance, lift, sepia, negative, two_inks, color_steps, corner_size, grain_size;
uniform float sharpen, soft_focus, miniature, miniature_at, speed_blur, mosaic, drawn_lines, halftone, halftone_size, dither, scanlines, scan_count, scan_roll;
uniform float tube_dots, tube_curve, lens_bulge, underwater, underwater_speed, interference, film_flicker, film_dirt, night_vision, cinema_bars, mirror_x;
uniform vec3 dark_tint, light_tint, ink_dark, ink_light, corner_color, line_ink;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float grey(vec3 c) { return dot(c, vec3(0.30, 0.59, 0.11)); }
vec3 at(vec2 q) { return texture2D(uPicture, clamp(q, 0.001, 0.999)).rgb; }
void main() {
  vec2 q = uv, m = uv - 0.5; float tear = clamp(uLens.z + interference, 0.0, 1.0), out_of = 0.0;
  if (mirror_x > 0.5) q.x = 1.0 - q.x;
  if (tube_curve > 0.0) { vec2 k = q - 0.5; q = 0.5 + k * (1.0 + tube_curve * 0.35 * dot(k, k) * 2.0); vec2 e = abs(q - 0.5); out_of = step(0.5, max(e.x, e.y)); }
  if (lens_bulge != 0.0) { vec2 k = q - 0.5; q = 0.5 + k * (1.0 - lens_bulge * 0.9 * (0.5 - dot(k, k))); }
  if (underwater > 0.0) { float t = uTime * underwater_speed; q += underwater * 0.012 * vec2(sin(q.y * 21.0 + t * 2.3) + 0.5 * sin(q.y * 47.0 - t * 3.1), cos(q.x * 17.0 + t * 1.9)); }
  if (mosaic > 1.0) q = (floor(q * uSize.xy / mosaic) + 0.5) * mosaic / uSize.xy;
  if (tear > 0.0) {
    float t = floor(uTime * 24.0), row = floor(uv.y * mix(14.0, 60.0, hash(vec2(t, 3.0))));
    float hit = step(1.0 - tear * 0.45, hash(vec2(row, t)));
    q.x += hit * (hash(vec2(row, t + 7.0)) - 0.5) * 0.14 * tear + sin(uv.y * 90.0 + uTime * 50.0) * 0.0025 * tear;
  }
  vec2 off = m * dot(m, m) * uLens.y * 0.09 + vec2(tear * 0.004, 0.0), px = 1.0 / uSize.xy;
  vec3 c = vec3(at(q - off).r, at(q).g, at(q + off).b);
  float wide = soft_focus + miniature * 14.0 * smoothstep(0.08, 0.45, abs(uv.y - miniature_at));
  if (wide > 0.05) {                                   // 24 places on a spiral
    vec3 sum = c; for (int i = 1; i < 25; i++) { float a = float(i) * 2.4; sum += at(q + vec2(cos(a), sin(a)) * sqrt(float(i) / 24.0) * wide * px); }
    c = sum / 25.0;
  }
  if (speed_blur > 0.0) { vec3 sum = c; for (int i = 1; i < 12; i++) sum += at(q - (q - 0.5) * dot(m, m) * speed_blur * float(i) * 0.06); c = sum / 12.0; }
  if (sharpen > 0.0) c += sharpen * (c * 4.0 - at(q + vec2(px.x, 0.0)) - at(q - vec2(px.x, 0.0)) - at(q + vec2(0.0, px.y)) - at(q - vec2(0.0, px.y)));
  if (drawn_lines > 0.0) {
    vec2 s = px * max(1.0, uSize.y / 900.0); float a = grey(at(q - s)), b = grey(at(q + s)), d = grey(at(q + vec2(s.x, -s.y))), e = grey(at(q + vec2(-s.x, s.y)));
    c = mix(c, line_ink, drawn_lines * smoothstep(0.05, 0.22, abs(a - b) + abs(d - e)));
  }
  c = max(c, 0.0);
  if (night_vision > 0.0) { float g = pow(grey(c), 0.45); c = mix(c, vec3(0.10, 1.0, 0.18) * g * (0.85 + 0.3 * hash(gl_FragCoord.xy + fract(uTime) * 91.0)), night_vision); }
  c *= 1.0 + warmth * vec3(0.28, 0.02, -0.34);
  if (hue_turn != 0.0) { float a = radians(hue_turn), k = cos(a), s = sin(a); vec3 w = vec3(0.57735); c = max(c * k + cross(w, c) * s + w * dot(w, c) * (1.0 - k), 0.0); }
  float g0 = grey(c), top = max(c.r, max(c.g, c.b)), low = min(c.r, min(c.g, c.b));
  c = max(mix(vec3(g0), c, uGrade.x * (1.0 + vibrance * (1.0 - (top - low) / (top + 0.001)))), 0.0);
  c = clamp((c - 0.5) * uGrade.y + 0.5, 0.0, 1.0) * uTint;
  c = pow(c, vec3(1.0 / picture_gamma)); c = lift + c * (1.0 - lift);
  c *= mix(dark_tint, light_tint, smoothstep(0.1, 0.8, grey(c)));
  c = mix(c, grey(c) * vec3(1.12, 0.93, 0.70), sepia);
  c = mix(c, 1.0 - clamp(c, 0.0, 1.0), negative);
  vec2 dot2 = floor(gl_FragCoord.xy);
  if (dither > 0.0) c += dither * (fract(dot(floor(mod(dot2, 4.0)), vec2(0.5, 0.3125)) + 0.0625) - 0.5) / (color_steps > 1.0 ? color_steps : 12.0);
  if (color_steps > 1.0) c = floor(clamp(c, 0.0, 1.0) * (color_steps - 1.0) + 0.5) / (color_steps - 1.0);
  c = mix(c, mix(ink_dark, ink_light, clamp(grey(c) * 1.15, 0.0, 1.0)), two_inks);
  if (halftone > 0.0) { vec2 k = mat2(0.866, 0.5, -0.5, 0.866) * gl_FragCoord.xy / halftone_size; float r = sqrt(clamp(1.0 - grey(c), 0.0, 1.0)) * 0.72; c = mix(c, c * mix(0.25, 1.25, smoothstep(r - 0.12, r + 0.12, length(fract(k) - 0.5))), halftone); }
  if (scanlines > 0.0) c *= 1.0 - scanlines * 0.7 * (0.5 + 0.5 * cos((uv.y * scan_count + scan_roll * uTime * 4.0) * 6.2832));
  if (tube_dots > 0.0) { float n = mod(dot2.x + floor(mod(dot2.y, 4.0) / 2.0), 3.0); c *= mix(vec3(1.0), 1.6 * vec3(n < 0.5, n > 0.5 && n < 1.5, n > 1.5) + 0.35, tube_dots); }
  vec2 w = m * vec2(mix(1.0, uWide, 0.35), 1.0);
  c = mix(c, corner_color, clamp(uLens.x * smoothstep(0.12, 0.62, dot(w, w) * corner_size), 0.0, 1.0));
  c += (hash(floor(gl_FragCoord.xy / grain_size) + fract(uTime) * 531.0) - 0.5) * uGrade.z * (0.6 - 0.4 * g0);
  float beat = floor(uTime * 16.0);
  c *= 1.0 - film_flicker * 0.45 * hash(vec2(beat, 9.0));
  if (film_dirt > 0.0) {
    for (int i = 0; i < 3; i++) { float x = hash(vec2(beat, float(i))); c += film_dirt * 0.35 * step(hash(vec2(beat, float(i) + 5.0)), 0.5) * smoothstep(0.0014, 0.0, abs(uv.x - x - 0.003 * sin(uv.y * 9.0))); }
    for (int i = 0; i < 4; i++) { vec2 p = vec2(hash(vec2(beat, float(i) + 11.0)), hash(vec2(beat, float(i) + 23.0))); c *= 1.0 - film_dirt * 0.8 * smoothstep(0.012, 0.004, length((uv - p) * vec2(uWide, 1.0)) + 0.004 * hash(floor(uv * 300.0))); }
  }
  c *= 1.0 - max(out_of, step(0.5 - cinema_bars * 0.5, abs(m.y)) * step(0.001, cinema_bars));
  gl_FragColor = vec4(mix(c, uFade.rgb, uFade.a), 1.0);
}
