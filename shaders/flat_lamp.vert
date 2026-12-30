#version 130
out vec3 vPos; out vec2 vAt;
void main() { vec4 v = gl_ModelViewMatrix * gl_Vertex; vPos = v.xyz; vAt = gl_Vertex.xy; gl_Position = gl_ProjectionMatrix * v; }
