#version 130
// Takes a picture of a plant from one of eight sides, see far_land.arc.
uniform vec3 uSize; uniform float uSide; out vec4 vCard; out vec3 vColor, vNormal;
void main() {
  vec3 p = gl_Vertex.xyz * 0.001; float w = gl_Vertex.w, a = uSide * 6.283185307, c = cos(a), s = sin(a);
  vCard = vec4(0.0); if (w > 9999.0) { float k = floor(w / 10000.0); w -= k * 10000.0; vCard = vec4(floor(w / 100.0) / 99.0, fract(w / 100.0) * 100.0 / 99.0, k, fract(float(gl_VertexID / 6) * 0.618)); }
  vColor = gl_Color.rgb; vNormal = gl_Normal;
  gl_Position = vec4((p.x * c - p.z * s) / uSize.x, p.y / uSize.y * 2.0 - 1.0, -(p.x * s + p.z * c) / (uSize.x * 2.0), 1.0);
}
