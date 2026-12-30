#version 130
// Enlarges a picture that was calculated with fewer pixels, see draw_small() in core/game.arc: a cubic curve through 16 pixels,
// then edges are made clear again. Never beyond what the neighbours hold, so nothing gets a bright rim.
in vec2 uv;
uniform sampler2D uPicture;
uniform vec3 uSize;       // pixels of the small picture, and how clear edges get, 0 to 1
void main() {
  vec2 one = 1.0 / uSize.xy, at = uv * uSize.xy, mid = floor(at - 0.5) + 0.5, f = at - mid;
  vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f)), w1 = 1.0 + f * f * (1.5 * f - 2.5), w2 = f * (0.5 + f * (2.0 - 1.5 * f)), w3 = f * f * (0.5 * f - 0.5);
  vec2 w12 = w1 + w2, p0 = (mid - 1.0) * one, p3 = (mid + 2.0) * one, p12 = (mid + w2 / w12) * one;       // the two in the middle in one go
  vec3 a = texture2D(uPicture, vec2(p12.x, p0.y)).rgb, b = texture2D(uPicture, vec2(p0.x, p12.y)).rgb, c = texture2D(uPicture, p12).rgb;
  vec3 d = texture2D(uPicture, vec2(p3.x, p12.y)).rgb, e = texture2D(uPicture, vec2(p12.x, p3.y)).rgb;
  float ka = w12.x * w0.y, kb = w0.x * w12.y, kc = w12.x * w12.y, kd = w3.x * w12.y, ke = w12.x * w3.y;
  vec3 col = (a * ka + b * kb + c * kc + d * kd + e * ke) / (ka + kb + kc + kd + ke);
  vec3 n = texture2D(uPicture, uv + vec2(0.0, one.y)).rgb, s = texture2D(uPicture, uv - vec2(0.0, one.y)).rgb;
  vec3 o = texture2D(uPicture, uv + vec2(one.x, 0.0)).rgb, w = texture2D(uPicture, uv - vec2(one.x, 0.0)).rgb;
  vec3 low = min(min(min(n, s), min(o, w)), c), high = max(max(max(n, s), max(o, w)), c);
  vec3 room = clamp(min(low, 1.0 - high) / max(high, 0.001), 0.0, 1.0);        // already strong edges get less
  float k = -uSize.z * 0.19 * sqrt(min(room.r, min(room.g, room.b)));
  col = (col + (n + s + o + w) * k) / (1.0 + 4.0 * k);
  gl_FragColor = vec4(clamp(col, low, high), 1.0);
}
