#version 130
flat in vec4 vEdge; in float vTurn;
void main() {
  vec2 d = vec2(cos(vTurn), sin(vTurn)), e = vEdge.zw - vEdge.xy; float k = d.x * e.y - d.y * e.x, far = (vEdge.x * e.y - vEdge.y * e.x) / k;
  if (abs(k) < 0.000001 || far < 0.0) far = min(length(vEdge.xy), length(vEdge.zw));
  gl_FragColor = vec4(clamp(far, 0.0, max(length(vEdge.xy), length(vEdge.zw))));
}
