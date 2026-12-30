#version 130
in vec4 vCard; in vec3 vColor, vNormal;
void main() {
  if (vCard.z > 0.5) {                           // the same holes between the leaves as in scene.frag
    vec2 q = vCard.xy * 2.0 - 1.0; float hole;
    if (vCard.z < 1.5) { float a = atan(q.y, q.x) + vCard.w * 6.2832; hole = length(q) - (0.30 + 0.70 * pow(abs(cos(a * 3.5)), 0.8)); }
    else hole = abs(q.y) < 0.10 ? -1.0 : fract(vCard.x * 7.0 + abs(q.y) * 1.3) - 0.66 + 0.25 * abs(q.y);
    if (hole > 0.0) discard;
  }
  gl_FragColor = vec4(vColor * (0.88 + 0.12 * vNormal.y), 1.0);
}
