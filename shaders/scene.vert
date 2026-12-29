#version 130
// The projection matrix holds the camera, the model matrix holds only the object: v is a world position.
// Texture coordinates: 0 = glow and look, 1 = place on the picture, 2 and 3 = the next pose of an animated model.
out vec3 vPos, vNormal, vLocal, vColor, vFlat;
out vec2 vUv;
flat out vec2 vMat;
uniform float uBlend;
void main() {
  vec4 place = gl_Vertex;
  vec3 n = gl_Normal;
  if (uBlend >= 0.0) { place.xyz = mix(place.xyz, gl_MultiTexCoord2.xyz, uBlend); n = mix(n, gl_MultiTexCoord3.xyz / 32767.0, uBlend); }
  vec4 v = gl_ModelViewMatrix * place;
  vPos = v.xyz;
  vNormal = gl_NormalMatrix * n;
  vec3 size = vec3(length(gl_ModelViewMatrix[0].xyz), length(gl_ModelViewMatrix[1].xyz), length(gl_ModelViewMatrix[2].xyz));
  vLocal = place.xyz * size;
  vFlat = n;
  vColor = gl_Color.rgb;
  vUv = gl_MultiTexCoord1.xy;
  vMat = gl_MultiTexCoord0.xy;
  gl_Position = gl_ProjectionMatrix * v;
}
