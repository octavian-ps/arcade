#version 130
#extension GL_ARB_draw_instanced : enable
// Every edge of what blocks light, laid out over the directions seen from one lamp. Each comes twice: some go over the seam behind it.
uniform isampler2D uWalls; uniform vec3 uFrom;
flat out vec4 vEdge; out float vTurn;
void main() {
  int i = gl_InstanceIDARB / 2; ivec4 e = texelFetch(uWalls, ivec2(i & 1023, i >> 10), 0); vec2 a = vec2(e.xy) * 0.0001 - uFrom.xy, b = vec2(e.zw) * 0.0001 - uFrom.xy, d = b - a;
  vEdge = vec4(a, b); vTurn = 0.0; gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  if (a.x * b.y - a.y * b.x >= 0.0) return;                                  // seen from inside
  vec2 n = a + d * clamp(-dot(a, d) / max(dot(d, d), 0.000001), 0.0, 1.0); if (dot(n, n) > uFrom.z * uFrom.z) return;
  float s = atan(a.y, a.x), t = atan(b.y, b.x), way = t - s; if (way > 3.14159265) way -= 6.2831853; if (way < -3.14159265) way += 6.2831853;
  float lo = min(s, s + way), hi = max(s, s + way), more = 0.0;
  if (gl_InstanceIDARB % 2 == 1) { if (lo < -3.14159265) more = 6.2831853; else if (hi > 3.14159265) more = -6.2831853; else return; }
  vTurn = mix(lo - 0.0035, hi + 0.0035, gl_Vertex.x * 0.5 + 0.5) + more; gl_Position = vec4(vTurn / 3.14159265, gl_Vertex.y, 0.0, 1.0);
}
