#version 130
// The small picture of one material in the editor: a ball in a studio. Made in a moment, while the real shader takes longer.
in vec3 vPos, vNormal, vLocal, vColor, vFlat;
in vec2 vUv;
flat in vec2 vMat;
uniform vec3 uEye;
uniform float uTime, uPics;
const vec3 uSunDir = vec3(0.45, 0.72, 0.53);
const float uSun = 1.0;
#define GRAPH_PIXELS
//GRAPH_CODE
vec3 room(vec3 d, float rough) {
  float up = d.y * 0.5 + 0.5; vec3 c = mix(vec3(0.05, 0.05, 0.055), vec3(0.42, 0.48, 0.56), smoothstep(0.30 - 0.3 * rough, 0.75 + 0.25 * rough, up));
  vec2 q = vec2(dot(d, normalize(vec3(-0.75, 0.0, 0.65))), d.y - 0.45); float e = 0.05 + 0.5 * rough;
  return c + (1.0 - 0.75 * rough) * 1.6 * smoothstep(0.30 + e, 0.30 - e, abs(q.x - 0.72)) * smoothstep(0.35 + e, 0.35 - e, abs(q.y));
}
void main() {
  vec3 toEye = uEye - vPos; float dist = length(toEye), clear = 1.0; vec3 V = toEye / dist, N = normalize(vNormal);
  int look = int(vMat.y + 0.5); if (dot(N, V) < -0.25) N = -N;
  vec3 col = pow(vColor, vec3(2.2)); float gloss = 24.0, spec = 0.1, metal = 0.0;
  //GRAPH_SURFACE
  float rough = sqrt(sqrt(2.0 / (gloss + 2.0))), a2 = max(rough * rough, 0.03); a2 *= a2;
  vec3 L = normalize(uSunDir), H = normalize(L + V), F0 = mix(vec3(0.04), col, metal); float nl = max(dot(N, L), 0.0), nh = max(dot(N, H), 0.0), nv = max(dot(N, V), 0.001), k = (nh * a2 - nh) * nh + 1.0;
  vec3 light = room(N, 1.0) + vec3(1.35, 1.28, 1.15) * nl, edge = F0 + (1.0 - F0) * pow(1.0 - nv, 5.0) * (1.0 - rough);
  vec3 c = col * light * (1.0 - metal) + room(reflect(-V, N), rough) * edge + F0 * nl * min(a2 / (k * k) * 0.25 / (nl * nv + 0.1), 30.0) + gShine;
  if (gUnlit > 0.5) c = col + gShine;
  c = c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14); gl_FragColor = vec4(pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2)), clear);
}
