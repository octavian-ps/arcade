#version 130
#extension GL_ARB_draw_instanced : enable
// Sprites come from a table of whole numbers, 4 cells for each: see flat_write in core/flat.arc. Tilemaps, trails and water bring corners.
uniform isampler2D uTable, uOrder;
uniform float uMode, uFirst, uPlain;         // 0 sprites, 1 tiles, 2 a trail, 3 water
uniform vec3 uPicSize;
out vec2 vUv; centroid out vec2 vTile;
out vec4 vInk;
flat out vec4 vCell, vTurn; flat out vec3 vMore; flat out vec2 vMany;      // vMore: light, glow, flash. vTurn: cos and sin, mirrored. vMany: the last copy
void main() {
  vUv = vTile = gl_MultiTexCoord1.xy; vInk = gl_Color; vCell = vec4(0.0, 0.0, 1.0, 1.0); vMore = vec3(uPlain, 0.0, 0.0); vMany = vec2(0.0); vTurn = vec4(1.0, 0.0, 1.0, 1.0);
  if (uMode > 0.5) {
    if (uMode > 1.5 && uMode < 2.5) { vMore.y = vUv.x; vMore.x = 2.0; }
    vec4 v = gl_ModelViewMatrix * gl_Vertex; v.z += 0.02; gl_Position = gl_ProjectionMatrix * v; return;
  }
  int n = int(uFirst + 0.5) + gl_InstanceIDARB, s = texelFetch(uOrder, ivec2(n & 255, n >> 8), 0).r; ivec2 at = ivec2((s & 255) * 4, s >> 8);
  ivec4 a = texelFetch(uTable, at, 0), b = texelFetch(uTable, at + ivec2(1, 0), 0), c = texelFetch(uTable, at + ivec2(2, 0), 0), d = texelFetch(uTable, at + ivec2(3, 0), 0);
  vInk = vec4(float(d.x & 255), float((d.x >> 8) & 255), float((d.x >> 16) & 255), 0.0) / 255.0; vInk.a = float((d.x >> 24) & 127) / 127.0;
  if (vInk.a <= 0.0) { gl_Position = vec4(2.0, 2.0, 2.0, 1.0); return; }
  uint p = uint(b.z) ^ 0x80000000u, e = uint(d.z) ^ 0x80000000u; vec2 pivot = (vec2(float(p & 65535u), float(p >> 16u)) - 32000.0) / 4000.0, many = vec2(float(e & 65535u), float(e >> 16u)) * 0.001, corner = gl_Vertex.xy * 0.5 + 0.5;
  vec2 q = (corner - pivot) * vec2(b.xy) * 0.0001 * many; float turn = radians(float(a.z) * 0.01); vec2 r = vec2(cos(turn), sin(turn));
  vUv = corner * many; vCell = vec4(c) / 16.0 / uPicSize.xyxy;
  vMore = vec3(float(b.w & 3), float(d.y & 65535) * 0.001, float(d.y >> 16) / 255.0); vMany = max(ceil(many) - 1.0, 0.0);
  vTurn = vec4(r, sign(vec2(b.xy)));
  gl_Position = gl_ProjectionMatrix * vec4(vec3(vec2(a.xy) * 0.0001, float(b.w >> 2) * 0.001) + vec3(q.x * r.x - q.y * r.y, q.x * r.y + q.y * r.x, 0.02), 1.0);
}
