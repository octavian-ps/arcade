#version 130
// The light of one 2D lamp, or the shade of one dark area. See core/flat_light.arc.
in vec3 vPos; in vec2 vAt;
uniform float uKind;                         // 0 dark area, 1 into the pictures of light, 2 haze
uniform vec3 uPos, uInk, uShape, uCone, uSide, uRow, uAreaSize;     // uShape: reach, softness, how far in front it hangs
uniform sampler2D uPolar;                    // uRow: its row or -1, softness of the shadow, how deep light soaks into things
void main() {
  if (uKind < 0.5) {
    vec2 d = abs(vAt) - uAreaSize.xy; float in_ = min(-max(d.x, d.y), 1000.0);
    vec2 e = clamp(-d / uAreaSize.z, 0.0, 1.0); e = e * e * (3.0 - 2.0 * e); gl_FragData[0] = vec4(vec3(1.0 - uInk.x * e.x * e.y), 1.0); return;
  }
  vec2 to = vPos.xy - uPos.xy; float far = length(to), x = far / uShape.x; if (x >= 1.0) discard;
  float k = 1.0 - x, f = mix(smoothstep(0.0, max(uShape.y, 0.02), k), (1.0 - x * x) * (1.0 - x * x) / (1.0 + 2.5 * x * x), uShape.y);
  if (uCone.x < 179.9) { float a = degrees(acos(clamp(dot(to / max(far, 0.0001), uSide.xy), -1.0, 1.0))); f *= 1.0 - smoothstep(max(uCone.x - uCone.y, 0.0), uCone.x, a); }
  if (uRow.x >= 0.0) {
    float at = atan(to.y, to.x) / 6.2831853 + 0.5, near = 0.0, n = 0.0;
    // how wide the edge of the shadow is here: wider the further what stands in the light is away
    float wide = 0.02 + 0.05 * uRow.y; for (int i = -3; i <= 3; i++) { float o = texture2D(uPolar, vec2(at + float(i) * wide * 0.33 * uRow.y, uRow.x)).r; if (o < far) { near += o; n += 1.0; } }
    float open_ = 1.0;
    if (n > 0.0) {
      near /= n; float w = max(uRow.y * 0.11 * clamp((far - near) / max(far, 0.1), 0.0, 1.0), 0.0006), sum = 0.0;
      for (int i = -8; i <= 8; i++) { float o = texture2D(uPolar, vec2(at + float(i) * w * 0.125, uRow.x)).r; sum += 1.0 - smoothstep(0.0, uRow.z, far - o); }
      open_ = sum / 17.0;
    }
    f *= open_;
  }
  vec3 c = uInk * f;
  if (uKind > 1.5) { gl_FragData[0] = vec4(c, 0.0); return; }
  float much = dot(c, vec3(0.3, 0.6, 0.1));
  gl_FragData[0] = vec4(c, 1.0); gl_FragData[1] = vec4(-to / uShape.z * much, much, 1.0);
}
