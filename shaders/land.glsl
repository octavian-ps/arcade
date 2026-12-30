// Ground, plants and grass of a terrain. Both scene.vert and shadow.vert take this in where it says //LAND.
uniform float uLand;                         // 0 a usual thing, 1 ground, 2 trees and stones, 3 grass
uniform sampler2D uHeights, uPaint, uPlants; // x height, y grass; layers of paint; where a plant stands
uniform vec3 uLandSize, uCells;              // metres; squares along x and z, squares per tile
uniform vec3 uTile;                          // first square of this tile (or first plant), kind of grass
uniform vec3 uWind, uGrassEye;               // direction times strength, time; the camera seen from the ground
uniform float uGrassFar; uniform vec3 uLeaves;
uniform vec3 uLandStep;                      // a large terrain: squares per step, where the next coarser level begins, steps per tile. x 0 = not used
uniform float uBoardFar; uniform vec3 uBoards[16];     // plants further away are flat pictures; half their width and their height
float landHash(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 97.0); }
float landAt(ivec2 i) { return (texelFetch(uHeights, clamp(i, ivec2(0), ivec2(uCells.xy)), 0).r - 0.5) * uLandSize.y; }
float landHeight(vec2 g) { g = clamp(g, vec2(0.0), uCells.xy - 0.001); ivec2 i = ivec2(g); vec2 f = fract(g);
  return mix(mix(landAt(i), landAt(i + ivec2(1, 0)), f.x), mix(landAt(i + ivec2(0, 1)), landAt(i + ivec2(1, 1)), f.x), f.y); }
vec3 landNormal(ivec2 i) { vec2 s = 2.0 * uLandSize.xz / uCells.xy;
  return normalize(vec3((landAt(i - ivec2(1, 0)) - landAt(i + ivec2(1, 0))) / s.x, 1.0, (landAt(i - ivec2(0, 1)) - landAt(i + ivec2(0, 1))) / s.y)); }
// The height of the ground as it is drawn so far away: on a coarse level a hill may be lower, and trees must not hover above it.
float landFarHeight(vec2 g, float far) {
  float high = landHeight(g); if (uLandStep.y <= 0.0 || far < uLandStep.y * 0.75) return high;
  float s = exp2(ceil(log2(far / uLandStep.y / 0.9))); vec2 i = floor(g / s) * s, f = (g - i) / s; ivec2 a = ivec2(i), b = ivec2(i + s);
  return min(high, mix(mix(landAt(a), landAt(ivec2(b.x, a.y)), f.x), mix(landAt(ivec2(a.x, b.y)), landAt(b), f.x), f.y));
}
// Moves a corner to its place. sway: how far the wind bends it. Gives the paint of the ground.
vec4 landPlace(inout vec4 place, inout vec3 n, inout vec3 tint, float sway) {
  vec2 cell = uLandSize.xz / uCells.xy;
  if (uLand < 1.5) {
    int along = int(uTile.z + 0.5); vec2 more = along > 0 ? vec2(gl_InstanceIDARB % along, gl_InstanceIDARB / along) * uCells.z : vec2(0.0);
    if (uLandStep.x > 0.5) {
      ivec2 g = ivec2(place.xz + 0.5), last = ivec2(uCells.xy + 0.5), a = min(ivec2(uTile.xy + 0.5) + g * int(uLandStep.x + 0.5), last), b = min(ivec2(uTile.xy + 0.5) + (g - g % 2) * int(uLandStep.x + 0.5), last);
      vec2 pa = (vec2(a) - uCells.xy * 0.5) * cell, pb = (vec2(b) - uCells.xy * 0.5) * cell;
      float k = clamp(length(vec3(pa.x - uGrassEye.x, uGrassEye.y, pa.y - uGrassEye.z)) / uLandStep.y * 4.0 - 3.0, 0.0, 1.0);
      place = vec4(mix(pa, pb, k), mix(landAt(a), landAt(b), k), 1.0).xzyw; n = normalize(mix(landNormal(a), landNormal(b), k));
      return mix(texelFetch(uPaint, a, 0), texelFetch(uPaint, b, 0), k);
    }
    ivec2 i = ivec2(place.xz + uTile.xy + more + 0.5);
    place = vec4((vec2(i) - uCells.xy * 0.5) * cell, landAt(i), 1.0).xzyw; n = landNormal(i);
    return texelFetch(uPaint, i, 0);
  }
  vec3 p = place.xyz * 0.001; vec2 at; float turn, size = 1.0, high; vec4 card = vec4(0.0);
  if (uLand < 2.5) {
    int id = gl_InstanceIDARB + int(uTile.x + 0.5); vec4 s = texelFetch(uPlants, ivec2(id - id / 1024 * 1024, id / 1024), 0) * 2.147483647;
    at = (s.xy - 0.5) * uLandSize.xz; size = s.z * 20.0; turn = fract(s.w * 16.0) * 6.2832; high = landHeight(s.xy * uCells.xy);
    if (uBoardFar > 0.0 && length(at - uGrassEye.xz) > uBoardFar) { place = vec4(0.0, -99999.0, 0.0, 1.0); return vec4(0.0); }
    p *= size; if (place.w > 9999.0) { float w = place.w, k = floor(w / 10000.0); w -= k * 10000.0; card = vec4(floor(w / 100.0) / 99.0, fract(w / 100.0) * 100.0 / 99.0, k, landHash(vec2(gl_VertexID / 6, id))); }
  } else if (uLand > 3.5) {                   // a flat picture of a plant, upright and turned to the camera
    int id = gl_InstanceIDARB + int(uTile.x + 0.5); vec4 s = texelFetch(uPlants, ivec2(id - id / 1024 * 1024, id / 1024), 0) * 2.147483647;
    at = (s.xy - 0.5) * uLandSize.xz; vec2 way = uGrassEye.xz - at; float far = length(way);
    if (far <= uBoardFar) { place = vec4(0.0, -99999.0, 0.0, 1.0); return vec4(0.0); }
    float kind = floor(s.w * 16.0), side = floor(fract((atan(way.x, way.y) / 6.2832) - fract(s.w * 16.0) + 0.0625) * 8.0); size = s.z * 20.0; way /= far;
    vec3 form = uBoards[int(kind)] * size; vec2 k = gl_Vertex.xy; float x = k.x * 2.0 - 1.0;
    place = vec4(at.x + way.y * x * form.x, landFarHeight(s.xy * uCells.xy, length(vec2(far, uGrassEye.y))) - 0.06 * size + k.y * form.y, at.y - way.x * x * form.x, 1.0);
    n = normalize(vec3(way.x * 0.35 + way.y * x * 0.7, 0.45 + 0.8 * k.y, way.y * 0.35 - way.x * x * 0.7));
    float v = landHash(floor(at * 1.7) + 7.0); tint = uLeaves * mix(vec3(0.80, 0.86, 0.78), vec3(1.14, 1.08, 1.0), v);
    return vec4((side + 0.5 + x * 0.485) / 8.0, (kind + 0.015 + k.y * 0.97) / 16.0, 0.0, 0.0);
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
// The thing this corner belongs to. Usually GL's matrices say where it is. uCrowd > 0.5: one of many that are drawn with one
// command (crowd.arc): number gl_InstanceIDARB in a list of places, and at that place in uThings lies what crowd_fit.frag made.
uniform float uCrowd, uCrowdGlow; uniform int uCrowdFrom; uniform sampler2D uThings; uniform isampler2D uOrder;
uniform vec3 uCrowdEye, uCrowdBack;          // for what is too small to see: the camera, and backwards times that part of the distance
mat4 oPlace; mat3 oTurn; vec3 oTint; vec2 oLook;
bool objectIs() {
  if (uCrowd < 0.5) { oPlace = gl_ModelViewMatrix; oTurn = gl_NormalMatrix; oTint = gl_Color.rgb; oLook = gl_MultiTexCoord0.xy; return true; }
  int i = uCrowdFrom + gl_InstanceIDARB; i = texelFetch(uOrder, ivec2(i & 1023, i >> 10), 0).r;
  ivec2 at = ivec2((i & 255) * 5, i >> 8);
  vec4 a = texelFetch(uThings, at, 0), b = texelFetch(uThings, at + ivec2(1, 0), 0), c = texelFetch(uThings, at + ivec2(2, 0), 0), d = texelFetch(uThings, at + ivec2(3, 0), 0), e = texelFetch(uThings, at + ivec2(4, 0), 0);
  oPlace = mat4(vec4(a.xyz, 0.0), vec4(b.xyz, 0.0), vec4(c.xyz, 0.0), vec4(a.w, b.w, c.w, 1.0));
  oTurn = mat3(a.xyz / max(dot(a.xyz, a.xyz), 1e-30), b.xyz / max(dot(b.xyz, b.xyz), 1e-30), c.xyz / max(dot(c.xyz, c.xyz), 1e-30));
  oTint = d.rgb; oLook = vec2(d.a, e.x);
  return e.y > 0.5 && d.a < uCrowdGlow && e.z > dot(uCrowdEye - oPlace[3].xyz, uCrowdBack);
}
// A corner of a figure with bones: up to four of them pull at it. uFig: its row in the table from bones.frag + 1, 0 = no bones.
uniform sampler2D uBones;
uniform float uFig;
void bonePlace(inout vec4 place, inout vec3 n) {
  ivec4 b = ivec4(gl_MultiTexCoord2) * 3; int y = int(uFig + 0.5) - 1; vec4 w = gl_MultiTexCoord3 / dot(gl_MultiTexCoord3, vec4(1.0)), r[3];
  for (int i = 0; i < 3; i++) r[i] = w.x * texelFetch(uBones, ivec2(b.x + i, y), 0) + w.y * texelFetch(uBones, ivec2(b.y + i, y), 0) + w.z * texelFetch(uBones, ivec2(b.z + i, y), 0) + w.w * texelFetch(uBones, ivec2(b.w + i, y), 0);
  place.xyz = vec3(dot(r[0], place), dot(r[1], place), dot(r[2], place));
  n = normalize(vec3(dot(cross(r[1].xyz, r[2].xyz), n), dot(cross(r[2].xyz, r[0].xyz), n), dot(cross(r[0].xyz, r[1].xyz), n)));
}
