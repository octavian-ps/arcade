#version 130
uniform vec3 uSunDir, uSunRight, uSunUp, uCenter;
uniform float uReach, uTan, uBlend;       // uTan > 0: seen from a spot light at uCenter, else from the sun
void main() {
  vec4 place = gl_Vertex;
  if (uBlend >= 0.0) place.xyz = mix(place.xyz, gl_MultiTexCoord2.xyz, uBlend);
  vec3 rel = (gl_ModelViewMatrix * place).xyz - uCenter;
  vec3 v = vec3(dot(rel, uSunRight), dot(rel, uSunUp), -dot(rel, uSunDir));
  if (uTan > 0.0) gl_Position = vec4(v.xy / uTan, (45.12 * v.z - 10.8) / 44.88, v.z);
  else gl_Position = vec4(v / uReach, 1.0);
}
