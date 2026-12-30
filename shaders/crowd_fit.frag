#version 330 compatibility
// Turns the variables of things, as Arc keeps them, into five texels per thing for land.glsl: three directions with their
// length and the place, the colour with its glow, and the look. One row of the picture is one row of a Watch, see peek.arc.
uniform usampler2D uRaw;                     // per thing 16 variables of 24 bytes: name, kind, value. In the order of PEEK_HOW
out vec4 texel;
uint word(int thing, int i) { i += thing * 96; return texelFetch(uRaw, ivec2(i >> 2, int(gl_FragCoord.y)), 0)[i & 3]; }
float value(int thing, int nr) {             // a whole number or one with 64 bits, rounded like C does
  int i = nr * 6; uint kind = word(thing, i + 2), lo = word(thing, i + 4), hi = word(thing, i + 5);
  if (kind == 2u) return float(int(lo));
  int e = int((hi >> 20) & 2047u) - 896;
  if (kind != 3u || e <= 0) return 0.0;
  if (e > 254) e = 254;
  uint bits = (uint(e) << 23) | ((hi & 1048575u) << 3) | (lo >> 29), rest = lo & 536870911u;
  if (rest > 268435456u || (rest == 268435456u && (bits & 1u) == 1u)) bits++;
  return uintBitsToFloat((hi & 2147483648u) | bits);
}
vec2 turn(float degrees) {                   // cosine and sine, finer than those of most graphics cards
  float q = floor(degrees / 90.0 + 0.5), a = (degrees - q * 90.0) * 0.017453292519943295, b = a * a;
  float c = 1.0 + b * (-0.5 + b * (0.0416666642 + b * (-0.00138888776 + b * 2.45398784e-05)));
  float s = a + a * b * (-0.166666671 + b * (0.00833333284 + b * (-0.000198411691 + b * 2.72174454e-06)));
  int k = int(q) & 3;
  return k == 0 ? vec2(c, s) : (k == 1 ? vec2(-s, c) : (k == 2 ? vec2(-c, -s) : vec2(s, -c)));
}
void main() {
  int x = int(gl_FragCoord.x), t = x / 5, part = x - t * 5;
  if (part == 3) { texel = vec4(value(t, 11), value(t, 12), value(t, 13), value(t, 14)); return; }
  vec3 size = vec3(value(t, 8), value(t, 9), value(t, 10));
  if (part == 4) { texel = vec4(value(t, 15), (word(t, 4) != 0u && word(t, 10) != 0u) ? 1.0 : 0.0, length(size) * 0.5, 0.0); return; }
  vec2 a = turn(value(t, 5)), b = turn(value(t, 6)), c = turn(value(t, 7));   // around x, y and z, the same as axes() in scene.arc
  if (part == 0) texel = vec4(b.x * c.x + b.y * a.y * c.y, a.x * c.y, b.x * a.y * c.y - b.y * c.x, 1.0) * size.x;
  else if (part == 1) texel = vec4(b.y * a.y * c.x - b.x * c.y, a.x * c.x, b.y * c.y + b.x * a.y * c.x, 1.0) * size.y;
  else texel = vec4(b.y * a.x, -a.y, b.x * a.x, 1.0) * size.z;
  texel.w = value(t, 2 + part);
}
