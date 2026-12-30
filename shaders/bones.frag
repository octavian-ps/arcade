#version 130
// One row of a table: where every bone of a figure is now. Three pixels per bone, together the matrix that takes a corner
// from the file to its place, both in parts of the model's size. See core/bones.arc.
uniform sampler2D uKeys, uRig;     // the movements: turn, place (and size) of each bone per key; the rig: from a corner to its bone, and what hangs on what
uniform vec4 uKeyForm;             // rows, pixels per column, pixels per bone, how many are mixed
uniform vec3 uFigSize, uFigMid;
uniform vec4 uMix[16];             // two keys, how far between them, how strong it covers what came before
uniform vec4 uOnly[16];            // from which bone to which; the figure walks away in this movement: x, z
uniform float uSpin[16];           // and turns
uniform float uSets;               // bones a component has put somewhere: turn, then place and number
uniform vec4 uSetTurn[40], uSetAt[40];

vec4 key(float k, int bone, int part) {
  int n = int(k + 0.5), rows = int(uKeyForm.x);
  return texelFetch(uKeys, ivec2(n / rows * int(uKeyForm.y) + bone * int(uKeyForm.z) + part, n % rows), 0);
}
vec4 times(vec4 a, vec4 b) { return vec4(a.w * b.xyz + b.w * a.xyz + cross(a.xyz, b.xyz), a.w * b.w - dot(a.xyz, b.xyz)); }
vec3 turned(vec4 q, vec3 v) { vec3 t = 2.0 * cross(q.xyz, v); return v + q.w * t + cross(q.xyz, t); }

void main() {
  int texel = int(gl_FragCoord.x), bone = texel / 3; vec4 last = texelFetch(uRig, ivec2(bone, 3), 0);
  mat3 m = mat3(1.0); vec3 at = vec3(0.0); int b = bone;
  for (int up = 0; up < 250; up++) {
    vec4 info = texelFetch(uRig, ivec2(b, 3), 0), q = vec4(0.0, 0.0, 0.0, 1.0); vec3 p = vec3(0.0), s = vec3(1.0); bool put = false;
    for (int i = 0; i < int(uSets); i++) if (int(uSetAt[i].w + 0.5) == b) { q = uSetTurn[i]; p = uSetAt[i].xyz; put = true; }
    if (!put || info.z > 0.0) for (int i = 0; i < int(uKeyForm.w); i++) {
      if (float(b) < uOnly[i].x || float(b) > uOnly[i].y) continue;
      vec4 k = uMix[i], qa = key(k.x, b, 0), qb = key(k.y, b, 0); if (dot(qa, qb) < 0.0) qb = -qb;
      vec4 q1 = normalize(mix(qa, qb, k.z)); vec3 p1 = mix(key(k.x, b, 1).xyz, key(k.y, b, 1).xyz, k.z) * info.y;
      if (info.x < 0.0) { vec4 y = vec4(0.0, sin(uSpin[i] * 0.5), 0.0, cos(uSpin[i] * 0.5)); q1 = times(y, q1); p1 = turned(y, p1) + vec3(uOnly[i].z, 0.0, uOnly[i].w); }
      if (!put) { if (dot(q, q1) < 0.0) q1 = -q1; q = i == 0 ? q1 : normalize(mix(q, q1, k.w)); p = i == 0 ? p1 : mix(p, p1, k.w); }
      if (info.z > 0.0) { vec3 s1 = mix(key(k.x, b, 2).xyz, key(k.y, b, 2).xyz, k.z) * info.z; s = i == 0 ? s1 : mix(s, s1, k.w); }
    }
    mat3 l = mat3(turned(q, vec3(s.x, 0.0, 0.0)), turned(q, vec3(0.0, s.y, 0.0)), turned(q, vec3(0.0, 0.0, s.z)));
    m = l * m; at = l * at + p;
    if (info.x < 0.0) break;
    b = int(info.x + 0.5);
  }
  int row = texel - bone * 3; vec4 c = vec4(m[0][row], m[1][row], m[2][row], at[row] - uFigMid[row]) * 65534.0 / uFigSize[row];
  gl_FragColor = c.x * texelFetch(uRig, ivec2(bone, 0), 0) + c.y * texelFetch(uRig, ivec2(bone, 1), 0) + c.z * texelFetch(uRig, ivec2(bone, 2), 0) + vec4(0.0, 0.0, 0.0, c.w);
}
