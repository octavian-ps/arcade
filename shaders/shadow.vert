#version 130
#extension GL_ARB_draw_instanced : enable
uniform vec3 uSunDir, uSunRight, uSunUp, uCenter;
uniform float uReach, uTan, uBlend;       // uTan > 0: seen from a spot light at uCenter, else from the sun
//LAND
//GRAPH_CODE
void main() {
  vec4 place = gl_Vertex;
  vec3 n = vec3(0.0), tint = vec3(0.0);
  if (uLand > 0.5) landPlace(place, n, tint, gl_Color.a);
  else if (uBlend >= 0.0) place.xyz = mix(place.xyz, gl_MultiTexCoord2.xyz, uBlend);
  vec3 rel = (gl_ModelViewMatrix * place).xyz - uCenter;
  //GRAPH_PLACE
  vec3 v = vec3(dot(rel, uSunRight), dot(rel, uSunUp), -dot(rel, uSunDir));
  if (uTan > 0.0) gl_Position = vec4(v.xy / uTan, (45.12 * v.z - 10.8) / 44.88, v.z);
  else gl_Position = vec4(v / uReach, 1.0);
}
