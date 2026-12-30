#version 130
// Sprites, tiles, trails and water of 2D games. Colours leave this shader multiplied with their alpha.
uniform sampler2D uPic, uBump, uLamp, uMood, uWay, uBehind;
uniform float uMode, uHasBump, uLit, uInkAll;
uniform vec3 uPicSize, uView, uClock;        // uView: corner of the view and its height; uClock: its width, seconds, pixels per metre
uniform vec3 uWater, uWaterMore, uShallow, uDeepInk;
in vec2 vUv; centroid in vec2 vTile;
in vec4 vInk;
flat in vec4 vCell, vTurn; flat in vec3 vMore; flat in vec2 vMany;
vec2 here() { return (gl_FragCoord.xy - uView.xy) / vec2(uClock.x, uView.z); }
vec3 bright(vec2 q, vec3 n, float kind) {
  if (uLit < 0.5 || kind < 0.5) return vec3(1.0);
  vec3 l = texture2D(uMood, q).rgb;
  if (kind > 1.5) { vec3 w = texture2D(uWay, q).rgb; l += texture2D(uLamp, q).rgb * (uHasBump > 0.5 && w.z > 0.0001 ? max(n.z + dot(n.xy, w.xy / w.z), 0.0) : 1.0); }
  return l;
}
// light counts as light, not as numbers of the picture; what gets too bright runs softly into white
vec3 lit(vec3 c, float a, vec3 l) {
  float most = max(l.r, max(l.g, l.b)); vec3 v = c * pow(max(l, 0.0), vec3(0.4545));
  if (most <= 1.0 || a <= 0.0) return v;
  v /= a; vec3 s = mix(v, 1.0 - 0.2 * exp(-(v - 0.8) / 0.2), step(0.8, v)); return mix(v, s, min((most - 1.0) * 4.0, 1.0)) * a;
}
float ripple(float x, float t) { return (sin(x * 1.7 + t * 1.6) + 0.6 * sin(x * 3.3 - t * 2.1) + 0.3 * sin(x * 7.1 + t * 3.0)) * 0.5; }
void main() {
  vec3 n = vec3(0.0, 0.0, 1.0); vec4 c;
  if (uMode > 2.5) {
    vec2 size = uWater.xy; float t = uClock.y * uWaterMore.x, x = vUv.x * size.x, top = uWater.z * (1.0 + ripple(x, t)) * 0.7, deep = (1.0 - vUv.y) * size.y - top;
    float soft = 1.0 / uClock.z; if (deep < -soft) discard;
    vec2 q = here(), px = uClock.z / vec2(uClock.x, uView.z);
    float sway = sin(x * 2.3 + deep * 5.0 + t * 2.0) * 0.5 + sin(x * 5.1 - deep * 9.0 - t * 2.7) * 0.3;
    vec3 behind = texture2D(uBehind, clamp(q + vec2(sway * 0.05 * min(deep * 2.0, 1.0), 0.0) * px, 0.001, 0.999)).rgb;
    float up = deep * 2.0 * (1.0 + 0.15 * sway); vec2 m = q + vec2(sway * 0.16 * min(deep, 1.0), up) * px;
    float shows = uWaterMore.y * exp(-deep * 0.9) * smoothstep(1.0, 0.85, m.y);
    vec3 l = bright(q, n, 2.0), own = mix(uShallow, uDeepInk, 1.0 - exp(-deep * 0.7));
    float light = pow(max(0.0, sin(x * 3.1 + sin(deep * 4.0 + t) * 1.3 + t * 0.7) * sin(deep * 6.3 - t * 0.9 + sin(x * 2.0) * 1.7)), 3.0) * exp(-deep * 0.8) * 0.25;
    float a = clamp(uInkAll * (0.55 + 0.45 * (1.0 - exp(-deep * 1.2))), 0.0, 1.0);
    vec3 body = lit(own + light, 1.0, l);
    vec3 col = mix(behind * mix(vec3(1.0), uShallow * 1.6, 0.5), body, a); col = mix(col, texture2D(uBehind, clamp(m, 0.001, 0.999)).rgb, clamp(shows, 0.0, 1.0));
    float line = smoothstep(0.09, 0.02, deep) * uWaterMore.z; col = mix(col, lit(vec3(0.92, 0.98, 1.0), 1.0, max(l, vec3(0.12))), line);
    float edge = clamp(deep / soft + 1.0, 0.0, 1.0); gl_FragColor = vec4(col * edge, edge); return;
  }
  if (uMode > 1.5) c = vec4(vInk.rgb * vInk.a, vInk.a);
  else if (uMode > 0.5) {
    if (vTile.x < -0.5) c = vec4(vInk.rgb, 1.0);
    else { c = texture2D(uPic, vTile); c.rgb *= vInk.rgb * c.a; if (uHasBump > 0.5) n = normalize(texture2D(uBump, vTile).rgb * 2.0 - 1.0); }
  } else {
    vec2 q = vUv - clamp(floor(vUv), vec2(0.0), vMany), size = vCell.zw - vCell.xy, half_ = 0.5 / uPicSize.xy;
    vec2 uv = clamp(vCell.xy + vec2(q.x, 1.0 - q.y) * size, vCell.xy + half_, vCell.zw - half_), gx = dFdx(vUv) * size, gy = dFdy(vUv) * size;
    gx.y = -gx.y; gy.y = -gy.y;
    c = textureGrad(uPic, uv, gx, gy); c.rgb = mix(c.rgb * vInk.rgb, vec3(c.a), vMore.z); c *= vInk.a;
    if (uHasBump > 0.5) { n = normalize(textureGrad(uBump, uv, gx, gy).rgb * 2.0 - 1.0); n.xy *= vTurn.zw; n.xy = vec2(n.x * vTurn.x - n.y * vTurn.y, n.x * vTurn.y + n.y * vTurn.x); }
  }
  if (c.a < 0.004) discard;
  vec3 l = max(bright(here(), n, vMore.x), vec3(vMore.y)); if (vMore.x < 0.5) l = vec3(max(1.0, vMore.y));
  gl_FragColor = vec4(lit(c.rgb, c.a, l), c.a);
}
