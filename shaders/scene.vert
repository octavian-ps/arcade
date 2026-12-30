#version 130
#extension GL_ARB_draw_instanced : enable
// The projection matrix holds the camera, the model matrix holds only the object: v is a world position.
// Texture coordinates: 0 = glow and look, 1 = place on the picture, 2 and 3 = the next pose of an animated model.
out vec3 vPos, vNormal, vLocal, vColor, vFlat;
out vec2 vUv; centroid out vec2 vTile;      // the same for tilemaps, but never from outside a tile: there its neighbour in the picture begins
out vec4 vPaint;
flat out vec2 vMat;
uniform float uBlend;
//LAND
//GRAPH_CODE
void main() {
  if (!objectIs()) { gl_Position = vec4(2.0, 2.0, 2.0, 1.0); return; }
  vec4 place = gl_Vertex;
  vec3 n = gl_Normal, tint = oTint;
  vUv = vTile = gl_MultiTexCoord1.xy; vPaint = vec4(0.0);
  if (uLand > 0.5) { float high = place.y * 0.001; vPaint = landPlace(place, n, tint, gl_Color.a); if (uLand > 1.5) vUv = vec2(max(gl_Color.a, uLand > 2.5 ? 0.05 : 0.0), high); if (uLand > 3.5) { vTile = vPaint.xy; vPaint = vec4(0.0); vUv = vec2(1.0); } }
  else if (uBlend >= 0.0) { place.xyz = mix(place.xyz, gl_MultiTexCoord2.xyz, uBlend); n = mix(n, gl_MultiTexCoord3.xyz / 32767.0, uBlend); }
  else if (uFig > 0.5) bonePlace(place, n);
  vec4 v = oPlace * place;
  vPos = v.xyz;
  vNormal = oTurn * n;
  vec3 size = vec3(length(oPlace[0].xyz), length(oPlace[1].xyz), length(oPlace[2].xyz));
  vLocal = place.xyz * size;
  vFlat = n;
  vColor = tint;
  vMat = oLook;
  //GRAPH_PLACE
  gl_Position = gl_ProjectionMatrix * v;
}
