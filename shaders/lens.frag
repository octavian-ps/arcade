#version 130
// What Post Processing Volumes do to the finished picture: focus, motion blur and color. See lens() in core/post.arc.
in vec2 uv;
uniform sampler2D uPicture, uDepth, uSoft;
uniform vec3 uMode;       // 0 how blurred every place is, 1 blur, 2 the finished picture; strength of the motion blur
uniform vec3 uOpen;       // how wide and high the view opens per metre
uniform vec3 uFocus;      // distance, range, strength
uniform vec3 uSize;       // pixels, and the largest blur
uniform vec3 uRight, uUp, uBack, uOldRight, uOldUp, uOldBack, uMoved, uOldOpen;     // this camera and the one of the picture before
uniform vec3 uLight;      // times brighter, contrast, saturation
uniform vec3 uGreen;      // temperature, magenta
uniform vec3 uDark, uBright, uLift;
float grey(vec3 c) { return dot(c, vec3(0.30, 0.59, 0.11)); }
float metres(vec2 q) { return 60.0 / (600.05 - (texture2D(uDepth, q).r * 2.0 - 1.0) * 599.95); }
// how far out of focus: -1 in front of the sharp part, 0 sharp, 1 behind it
float softness(vec2 q) { float z = metres(q), d = z - uFocus.x; return clamp(sign(d) * max(abs(d) - uFocus.y * 0.5, 0.0) / max(z, 0.05) * uFocus.z, -1.0, 1.0); }
vec3 view(vec2 q) {
  vec3 c = texture2D(uPicture, q).rgb;
  if (uFocus.z <= 0.0) return c;
  vec4 b = texture2D(uSoft, q); float own = abs(softness(q)) * uSize.z;
  return mix(c, b.rgb, max(smoothstep(0.6, 2.4, own), b.a));
}
void main() {
  if (uMode.x < 0.5) { gl_FragColor = vec4(texture2D(uPicture, uv).rgb, softness(uv) * 0.5 + 0.5); return; }
  if (uMode.x < 1.5) {                                // 72 places on a spiral. A place only counts as far as its own blur reaches
    vec4 mid = texture2D(uSoft, uv); float here = mid.a * 2.0 - 1.0, all = 1.0, front = 0.0; vec3 sum = mid.rgb * mid.rgb;
    if (here > -0.01 && here < 0.01) here = 0.0;
    for (int i = 0; i < 72; i++) {
      float r = sqrt((float(i) + 0.5) / 72.0), a = float(i) * 2.39996;
      vec4 s = texture2D(uSoft, uv + vec2(cos(a), sin(a)) * r * uSize.z / uSize.xy); float there = s.a * 2.0 - 1.0, size = abs(there);
      if (there > here) size = min(size, abs(here) * 2.0);       // what lies behind does not run over what is in front of it
      float k = smoothstep(r - 0.08, r + 0.08, size) * step(0.02, size);
      sum += mix(sum / all, s.rgb * s.rgb, k); all += 1.0;
      if (there < -0.02) front += k / (72.0 * there * there);
    }
    gl_FragColor = vec4(sqrt(sum / all), clamp(front * 1.3 - 0.1, 0.0, 1.0)); return;
  }
  vec3 c = view(uv);
  if (uMode.y > 0.0) {                                // where this place was in the picture before: smear along the way
    vec2 k = (uv * 2.0 - 1.0) * uOpen.xy; vec3 at = (uRight * k.x + uUp * k.y - uBack) * metres(uv) + uMoved; float z = -dot(at, uOldBack);
    if (z > 0.05) {
      vec2 way = uv - (vec2(dot(at, uOldRight), dot(at, uOldUp)) / (z * uOldOpen.xy) * 0.5 + 0.5); way *= uMode.y; way *= min(1.0, 0.05 / max(length(way), 0.00001));
      if (length(way * uSize.xy) > 0.7) { for (int i = 1; i < 12; i++) c += view(clamp(uv - way * (float(i) / 11.0 - 0.5), 0.001, 0.999)); c /= 12.0; }
    }
  }
  vec3 l = pow(c, vec3(2.2)) * uLight.x; if (uLight.x > 1.0) l /= 1.0 + l * (1.0 - 1.0 / uLight.x);      // white stays white
  c = pow(l, vec3(1.0 / 2.2));
  c *= 1.0 + uGreen.x * vec3(0.28, 0.02, -0.34); c *= 1.0 + uGreen.y * vec3(0.14, -0.18, 0.14);
  float g = grey(c); c = max(mix(vec3(g), c, uLight.z), 0.0);
  c = clamp((c - 0.5) * uLight.y + 0.5, 0.0, 1.0);
  g = grey(c); vec3 dark = uDark / max(grey(uDark), 0.05), bright = uBright / max(grey(uBright), 0.05);  // only the tint counts, not how bright it is
  c *= mix(vec3(1.0), dark, 1.0 - smoothstep(0.0, 0.55, g)) * mix(vec3(1.0), bright, smoothstep(0.35, 1.0, g));
  c = pow(max(c * uLift.z + uLift.x * (1.0 - c), 0.0), vec3(uLift.y));
  gl_FragColor = vec4(c, 1.0);
}
