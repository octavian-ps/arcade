// Ground, plants and grass of a terrain. Both scene.vert and shadow.vert take this in where it says //LAND.
uniform float uLand;                         // 0 a usual thing, 1 ground, 2 trees and stones, 3 grass
uniform sampler2D uHeights, uPaint, uPlants; // x height, y grass; layers of paint; where a plant stands
uniform vec3 uLandSize, uCells;              // metres; squares along x and z, squares per tile
uniform vec3 uTile;                          // first square of this tile (or first plant), kind of grass
uniform vec3 uWind, uGrassEye;               // direction times strength, time; the camera seen from the ground
uniform float uGrassFar; uniform vec3 uLeaves;
float landHash(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 97.0); }
float landAt(ivec2 i) { return (texelFetch(uHeights, clamp(i, ivec2(0), ivec2(uCells.xy)), 0).r - 0.5) * uLandSize.y; }
float landHeight(vec2 g) { g = clamp(g, vec2(0.0), uCells.xy - 0.001); ivec2 i = ivec2(g); vec2 f = fract(g);
  return mix(mix(landAt(i), landAt(i + ivec2(1, 0)), f.x), mix(landAt(i + ivec2(0, 1)), landAt(i + ivec2(1, 1)), f.x), f.y); }
vec3 landNormal(ivec2 i) { vec2 s = 2.0 * uLandSize.xz / uCells.xy;
  return normalize(vec3((landAt(i - ivec2(1, 0)) - landAt(i + ivec2(1, 0))) / s.x, 1.0, (landAt(i - ivec2(0, 1)) - landAt(i + ivec2(0, 1))) / s.y)); }
// Moves a corner to its place. sway: how far the wind bends it. Gives the paint of the ground.
vec4 landPlace(inout vec4 place, inout vec3 n, inout vec3 tint, float sway) {
  vec2 cell = uLandSize.xz / uCells.xy;
  if (uLand < 1.5) {
    ivec2 i = ivec2(place.xz + uTile.xy + 0.5);
    place = vec4((vec2(i) - uCells.xy * 0.5) * cell, landAt(i), 1.0).xzyw; n = landNormal(i);
    return texelFetch(uPaint, i, 0);
  }
  vec3 p = place.xyz * 0.001; vec2 at; float turn, size = 1.0, high; vec4 card = vec4(0.0);
  if (uLand < 2.5) {
    int id = gl_InstanceIDARB + int(uTile.x + 0.5); vec4 s = texelFetch(uPlants, ivec2(id - id / 1024 * 1024, id / 1024), 0) * 2.147483647;
    at = (s.xy - 0.5) * uLandSize.xz; size = s.z * 20.0; turn = s.w * 6.2832; high = landHeight(s.xy * uCells.xy);
    p *= size; if (place.w > 9999.0) { float w = place.w, k = floor(w / 10000.0); w -= k * 10000.0; card = vec4(floor(w / 100.0) / 99.0, fract(w / 100.0) * 100.0 / 99.0, k, landHash(vec2(gl_VertexID / 6, id))); }
  } else {
    int t = int(uCells.z + 0.5), id = gl_InstanceIDARB; ivec2 i = ivec2(uTile.xy + 0.5) + ivec2(id - id / t * t, id / t);
    float code = floor(texelFetch(uHeights, i, 0).g * 2147.483647 + 0.5), kind = floor(code / 10.0 + 0.01), many = (code - kind * 10.0) / 9.0;
    vec2 mid = (vec2(i) + 0.5 - uCells.xy * 0.5) * cell; float far = length(vec3(mid.x, 0.0, mid.y) - vec3(uGrassEye.x, 0.0, uGrassEye.z)) / uGrassFar;
    float rank = abs(place.w) * 0.001;
    if (abs(kind - uTile.z) > 0.5 || rank > many * clamp(1.6 - 1.6 * far, 0.0, 1.0)) { place = vec4(0.0, -99999.0, 0.0, 1.0); return vec4(0.0); }
    float h = landHash(vec2(i)); vec2 q = p.xz - 0.5; if (h > 0.5) q = q.yx; if (fract(h * 4.0) > 0.5) q.x = -q.x; if (fract(h * 8.0) > 0.5) q.y = -q.y;
    at = mid + q * cell; turn = 0.0; high = landHeight((at / uLandSize.xz + 0.5) * uCells.xy);
    p = vec3(0.0, p.y * (0.7 + 0.6 * landHash(vec2(i) + floor(rank * 97.0))) * (1.0 - 0.6 * smoothstep(0.7, 1.0, far)), 0.0);
  }
  float c = cos(turn), s = sin(turn); mat2 r = mat2(c, s, -s, c); p.xz = r * p.xz; n.xz = r * n.xz;
  float gust = 0.55 + 0.45 * sin(uWind.z * 0.7 + dot(at, vec2(0.13, 0.09))), beat = sin(uWind.z * (2.2 + landHash(floor(at)) * 1.2) + dot(at, vec2(0.7, 0.9)) + p.y * 0.6);
  p.xz += uWind.xy * sway * (gust * 0.7 + 0.45 * beat); p.y -= length(uWind.xy) * sway * gust * 0.12;
  if ((sway > 0.0 || uLand > 2.5) && place.w > -0.5) tint *= uLeaves;
  float v = landHash(floor(at * 1.7) + 7.0); tint *= mix(vec3(0.80, 0.86, 0.78), vec3(1.14, 1.08, 1.0), v);
  place = vec4(at.x + p.x, high + p.y - (uLand < 2.5 ? 0.06 * size : 0.0), at.y + p.z, 1.0);
  return card;
}
