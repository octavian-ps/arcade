#version 130
#extension GL_ARB_draw_instanced : enable
uniform vec3 uSunDir, uSunRight, uSunUp, uCenter;
uniform float uReach, uTan, uBlend;       // uTan > 0: seen from a spot light at uCenter, else from the sun
out vec2 vCut;
//LAND
//GRAPH_CODE
void main() {
  if (!objectIs()) { gl_Position = vec4(2.0, 2.0, 2.0, 1.0); return; }
  vec4 place = gl_Vertex;
  vec3 n = vec3(0.0), tint = vec3(0.0);
  if (uLand > 0.5) landPlace(place, n, tint, gl_Color.a);
  else if (uBlend >= 0.0) place.xyz = mix(place.xyz, gl_MultiTexCoord2.xyz, uBlend);
  else if (uFig > 0.5) { n = gl_Normal; bonePlace(place, n); }
  vCut = gl_MultiTexCoord1.xy;
  vec3 rel = (oPlace * place).xyz - uCenter;
  //GRAPH_PLACE
  vec3 v = vec3(dot(rel, uSunRight), dot(rel, uSunUp), -dot(rel, uSunDir));
  if (uTan > 0.0) gl_Position = vec4(v.xy / uTan, (45.12 * v.z - 10.8) / 44.88, v.z);
  else gl_Position = vec4(v / uReach, 1.0);
}
