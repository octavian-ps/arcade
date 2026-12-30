# Models with several materials and bones: files that begin with "arcade-mesh 2", written by tools/arcade_export.py.
# A movement is a table of keys on the graphics card. For every figure in the picture the card mixes its movements and works
# out all bones at once (shaders/bones.frag) into one row of a second table, which the corners then read (bonePlace in
# shaders/land.glsl). Arc only says which keys, how much of each, and which single bones go somewhere else. When Arc itself
# needs to know where a bone is, for a sword in a hand, bone_now works out that one and its parents from the same keys.

# ---- the file ----
# A text of so many bytes as its first line says, the corners of the triangles (4 bytes each), then per corner
# x y z 0 and its direction (short numbers), its place on the picture (2 floats) and with bones: four bones, four weights.
# After that the rig (4 rows of 4 floats per bone) and the keys (4 short numbers for the turn and the place of each bone).
class Kit
  var size = [1, 1, 1]
  var mid = [0, 0, 0]
  var coats = []                 # materials: [name, first corner, how many, colour, bumps, kind, glow, limit, list with its pictures, list with its triangles]
  var bones = []                 # [name, parent, what it is, how far its places reach]
  var full = 0                   # draws everything with its materials
  var shade = 0                  # the same for shadows, only when something is cut out
  var data = null                # the file, for Arc itself
  var step = 24                  # bytes per corner
  var from = 0                   # where the corners begin
  var keys = 0                   # and the keys
  var rows = 1
  var wide = 1                   # pixels of a row of keys, all columns together
  var texels = 2                 # pixels per bone and key
  var grown = 0.0                # above 0: bones also change their size
  var key_tex = 0
  var rig_tex = 0
  var form = null                # the same as uKeyForm
  var found = []                 # bones somebody asked for: [name, number]
  var spots = []                 # where the keys begin that Arc has looked at
end
var kits = []
fn kit_numbers(s) then
  var out = []
  for w in split_string(s, ",") then
    append_list(out, to_float(w))
  end
  return out
end
var BONE_ROWS = 512              # shortcut: so many figures can be in one picture, more would share their rows and get slow
var BONES_MOST = 250
fn kit_fault(k, m, words, bytes) then
  if m.verts < 1 or m.tris < 1 or len_of(k.coats) == 0 then
    return "Its first lines are damaged."
  end
  var need = k.from + m.verts * k.step
  if len_of(k.bones) > 0 then
    need = k.keys + k.rows * k.wide * 8
  end
  if need > bytes then
    return "The file is cut off."
  end
  for c in k.coats then
    if c[1] < 0 or c[2] < 1 or c[1] + c[2] > m.tris * 3 then
      return "Its materials are damaged."
    end
  end
  if len_of(k.bones) > BONES_MOST then
    return "It has too many bones."
  end
  for i in range(0, len_of(k.bones)) then
    if k.bones[i][1] >= i or k.bones[i][1] < -1 then
      return "Its bones are damaged."
    end
  end
  for one in m.moves then
    if one[2] < 1 or one[1] < 0 or one[3] <= 0 or one[1] + one[2] + (one[4] == 0) > k.rows * k.wide / (k.texels * clamp(len_of(k.bones), 1, 1000)) then
      return "Its list of movements is damaged."
    end
  end
  var i = 0
  while i < m.tris * 3 then
    var part = offset(k.data, k.from - m.tris * 12 + i * 4)          # in small steps, see key_spot
    for j in range(0, clamp(m.tris * 3 - i, 0, 512)) then
      var v = int_at(offset(part, j * 4))
      if v < 0 or v >= m.verts then
        return "Its triangles are damaged."
      end
    end
    i = i + 512
  end
  return ""
end
fn kit_load(name, path, data, bytes) then        # a Model, or the words that say what is wrong
  var m = Model()
  var k = Kit()
  m.name = name
  m.moves = []
  m.size = null
  k.data = data
  k.spots = []
  k.found = []
  k.coats = []
  k.bones = []
  var lines = split_string(string_at(call(libc, "strdup", [P, P], [data])), "\n")
  var room = file_number(split_string(lines[0], "|")[1])
  for line in lines then
    var w = split_string(line, "\t")
    var n = len_of(w)
    if w[0] == "verts" and n > 1 then
      m.verts = to_int(file_number(w[1]))
    elif w[0] == "tris" and n > 1 then
      m.tris = to_int(file_number(w[1]))
    elif (w[0] == "size" or w[0] == "mid") and n > 1 then
      var three = kit_numbers(w[1])
      if len_of(three) != 3 then
        return "Its first lines are damaged."
      end
      if w[0] == "size" then
        k.size = three
        m.size = three
      else
        k.mid = three
      end
    elif w[0] == "part" and n > 8 then
      append_list(k.coats, [w[1], to_int(file_number(w[2])), to_int(file_number(w[3])), w[4], w[5], w[6], to_float(w[7]), to_float(w[8]), 0, 0])
    elif w[0] == "bone" and n > 4 then
      append_list(k.bones, [w[1], to_int(to_float(w[2])), w[3], to_float(w[4])])
    elif w[0] == "keys" and n > 4 then
      k.wide = to_int(file_number(w[1]))
      k.rows = to_int(file_number(w[2]))
      k.texels = to_int(file_number(w[3]))
      k.grown = to_float(w[4])
    elif w[0] == "move" and n > 6 then
      var gone = kit_numbers(w[6])
      if gone[0] == 0 and gone[1] == 0 and gone[2] == 0 then
        gone = null
      end
      append_list(m.moves, [w[1], to_int(file_number(w[2])), to_int(file_number(w[3])), to_float(w[4]), to_int(file_number(w[5])), gone, [], true])
    end
  end
  if m.size == null or room < 64 or k.rows < 1 or k.wide < 1 or m.tris < 1 or room + m.tris * 12 > bytes then
    return "Its first lines are damaged."
  end
  k.from = room + m.tris * 12
  if len_of(k.bones) > 0 then
    k.step = 40
    k.keys = k.from + m.verts * 40 + len_of(k.bones) * 64
  end
  var fault = kit_fault(k, m, lines, bytes)
  if fault != "" then
    return fault
  end
  m.kit = k
  kit_marks(m)
  m.traits = model_traits(name)
  if len_of(k.bones) > 0 then
    var tex = [gen("glGenTextures"), gen("glGenTextures")]
    k.rig_tex = tex[0]
    k.key_tex = tex[1]
    gl_i("glActiveTexture", 33984)
    gl_ii("glPixelStorei", 3317, 1)
    gl_ii("glBindTexture", 3553, tex[0])
    call(gl, "glTexImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 34836, len_of(k.bones), 4, 0, 6408, 5126, offset(data, k.from + m.verts * 40)])
    tex_filter(9728, 9728)
    gl_ii("glBindTexture", 3553, tex[1])
    call(gl, "glTexImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 36763, k.wide, k.rows, 0, 6408, 5122, offset(data, k.keys)])
    tex_filter(9728, 9728)
    k.form = [k.rows, len_of(k.bones) * k.texels, k.texels]
  end
  var folder = cut(path, 0, len_of(path) - len_of(name))
  for c in k.coats then
    c[3] = kit_picture(folder, c[3], [255, 255, 255], c[7] > 0)
    c[4] = kit_picture(folder, c[4], [128, 128, 255], false)
    c[5] = kit_picture(folder, c[5], [128, 0, 0], false)
  end
  m.index = gen("glGenBuffers")
  gl_ii("glBindBuffer", 34963, m.index)
  call(gl, "glBufferData", [V, I, I, P, I], [34963, m.tris * 12, offset(data, room), 35044])
  m.buffer = gen("glGenBuffers")
  gl_ii("glBindBuffer", 34962, m.buffer)
  call(gl, "glBufferData", [V, I, I, P, I], [34962, m.verts * k.step, offset(data, k.from), 35044])
  kit_lists(m)
  var others = []
  for o in kits then
    if o.name != name then
      append_list(others, o)
    end
  end
  append_list(others, m)
  kits = others
  append_list(models_ready, m)
  return m
end
# What the Inspector adds to the movements: how fast, what they tell, and whether they start again. Those that end as they
# began do that by themselves.
fn kit_marks(m) then
  for one in m.moves then
    var key = "models/" + m.name
    one[3] = one[3] * mark_number(key, "speed " + one[0], 1.0)
    one[6] = move_signals(mark_of(key, "signals " + one[0], ""))
    one[7] = mark_of(key, "again " + one[0], ["no", "yes"][one[4] != 0]) == "yes"
  end
end
fn move_signals(words) then      # "step 0.25, step 0.75" as [[0.25, "step"], [0.75, "step"]]
  var out = []
  for one in split_string(words, ",") then
    var w = split_string(trim(one), " ")
    if len_of(w) == 2 then
      if is_number(w[1]) then
        append_list(out, [clamp(to_float(w[1]), 0, 0.9999), w[0]])
      end
    end
  end
  return out
end
var kit_dots = []                # [numbers, texture]: pictures of a single colour
var kit_head = null              # room for the first lines of a file
fn kit_files(path) then          # the pictures such a model names, without reading all of it
  var out = []
  var f = call(libc, "fopen", [P, S, S], [path, "rb"])
  if f == null then
    return out
  end
  if kit_head == null then
    kit_head = alloc(65540)
  end
  var n = call(libc, "fread", [I, P, I, I, P], [kit_head, 1, 65536, f])
  call(libc, "fclose", [I, P], [f])
  put_int(offset(kit_head, n), 0)
  var words = string_at(call(libc, "strdup", [P, P], [kit_head]))      # string_at frees what it is given
  if find_in(words, "arcade-mesh 2|") == 0 then
    for line in split_string(words, "\n") then
      var w = split_string(line, "\t")
      if w[0] == "part" and len_of(w) > 8 then
        for i in range(4, 7) then
          if w[i] != "" and cut(w[i], 0, 1) != "#" and find_in(w[i], "/") < 0 and not contains(out, w[i]) then
            append_list(out, w[i])
          end
        end
      end
    end
  end
  return out
end
fn kit_picture(folder, name, usual, open) then
  if name != "" and cut(name, 0, 1) != "#" then
    if open then
      PIC_LAYERS = 4
    end
    var tex = side_picture(folder, name)
    PIC_LAYERS = 3
    if tex > 0 then
      return tex
    end
  elif name != "" then
    var c = kit_numbers(cut(name, 1, len_of(name)))
    if len_of(c) == 3 then
      usual = [to_int(clamp(c[0], 0, 1) * 255 + 0.5), to_int(clamp(c[1], 0, 1) * 255 + 0.5), to_int(clamp(c[2], 0, 1) * 255 + 0.5)]
    end
  end
  var key = to_string(usual)
  for d in kit_dots then
    if d[0] == key then
      return d[1]
    end
  end
  var dot4 = alloc(4)
  put_int(dot4, usual[0] + usual[1] * 256 + usual[2] * 65536)
  var tex = gen("glGenTextures")
  gl_i("glActiveTexture", 33984)
  gl_ii("glBindTexture", 3553, tex)
  call(gl, "glTexImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 32849, 1, 1, 0, 6408, 5121, dot4])
  tex_filter(9728, 9728)
  call(libc, "free", [V, P], [dot4])
  append_list(kit_dots, [key, tex])
  return tex
end

# ---- drawing ----
fn kit_point(m) then
  var s = m.kit.step
  c_run(bind_buffer_f, SIG_II, [34962, m.buffer])
  c_run(bind_buffer_f, SIG_II, [34963, m.index])
  c_run(enable_f, SIG_I, [32884])
  c_run(enable_f, SIG_I, [32885])
  c_run(pointer_f, SIG_IIII, [3, 5122, s, 0])
  c_run(normals_f, SIG_III, [5122, s, 8])
  c_run(unit_f, SIG_I, [33985])
  c_run(enable_f, SIG_I, [32888])
  c_run(coords_f, SIG_IIII, [2, 5126, s, 16])
  if s == 40 then
    c_run(unit_f, SIG_I, [33986])
    c_run(enable_f, SIG_I, [32888])
    c_run(coords_f, SIG_IIII, [4, 5122, s, 24])
    c_run(unit_f, SIG_I, [33987])
    c_run(enable_f, SIG_I, [32888])
    c_run(coords_f, SIG_IIII, [4, 5122, s, 32])
  end
end
# The commands for a model: every material's pictures, every material's triangles, and all of it together.
fn kit_lists(m) then
  var k = m.kit
  var cuts = false
  kit_point(m)
  for c in k.coats then
    cuts = cuts or c[7] > 0
    c[9] = new_list()
    call(gl, "glDrawElements", [V, I, I, I, I], [4, c[2], 5125, c[1] * 4])
    end_list()
    if c[8] == 0 then
      c[8] = next_list
      next_list = next_list + 2                  # the second one is for shadows
      kit_coat(c)
    end
  end
  m.list = new_list()
  push()
  scale(1 / 65534.0, 1 / 65534.0, 1 / 65534.0)
  call(gl, "glDrawElements", [V, I, I, I, I], [4, m.tris * 3, 5125, 0])
  pop()
  end_list()
  end_pose()
  var one = k.coats[0]
  m.pic = one[3]
  m.bump = one[4]
  m.kind = one[5]
  if len_of(k.coats) == 1 and one[6] == 0 and not cuts then       # looks like any other model with pictures
    return 0
  end
  m.skins = []                                   # so draw_skins is called for it
  for shadow in [false, true] then
    if cuts or not shadow then
      var l = new_list()
      push()
      scale(1 / 65534.0, 1 / 65534.0, 1 / 65534.0)
      for c in k.coats then
        draw_list(c[8] + shadow)
        draw_list(c[9])
      end
      draw_list([coat_off, coat_off + 1][shadow])
      pop()
      end_list()
      if shadow then
        k.shade = l
      else
        k.full = l
      end
    end
  end
end
var coat_off = 0                 # list that puts everything back, and behind it the one for shadows
var u_coat = [0, 0]
var u_fig = [0, 0]               # places of uFig in the scene program and the shadow program
fn kit_coat(c) then
  gl_ii("glNewList", c[8], 4864)
  bind_texture(3, c[3])
  bind_texture(4, c[4])
  bind_texture(5, c[5])
  gl_i("glActiveTexture", 33984)
  set3(u_coat[0], c[7], c[6], 0)
  end_list()
  gl_ii("glNewList", c[8] + 1, 4864)
  if c[7] > 0 then
    bind_texture(3, c[3])
    gl_i("glActiveTexture", 33984)
  end
  set1(u_coat[1], c[7])
  end_list()
end
fn bone_places() then            # called by scene_places: the programs are new, and so are the places of their values
  u_coat = [uniform(scene_prog, "uCoat"), uniform(shadow_prog, "uCut")]
  u_fig = [uniform(scene_prog, "uFig"), uniform(shadow_prog, "uFig")]
  use_program(shadow_prog)
  gl_ii("glUniform1i", uniform(shadow_prog, "uBones"), 30)
  gl_ii("glUniform1i", uniform(shadow_prog, "uCutPic"), 3)
  use_program(scene_prog)
  gl_ii("glUniform1i", uniform(scene_prog, "uBones"), 30)
  if coat_off == 0 then
    coat_off = next_list
    next_list = next_list + 2
  end
  gl_ii("glNewList", coat_off, 4864)
  set3(u_coat[0], 0, 0, 0)
  end_list()
  gl_ii("glNewList", coat_off + 1, 4864)
  set1(u_coat[1], 0)
  end_list()
  for m in kits then
    for c in m.kit.coats then
      kit_coat(c)
    end
  end
  if bone_sheet > 0 then
    bind_texture(30, bone_sheet)
    gl_i("glActiveTexture", 33984)
  end
end
# Called by draw_fresh, everything is in place already: only the corners are missing.
fn kit_corners(t, m, list) then
  var side = prog_now == shadow_prog
  if side and m.kit.shade > 0 then
    list = m.kit.shade
  end
  if t.fig == null then
    c_run(calllist_f, SIG_I, [list])
    return 0
  end
  if not fig_shown(t.fig) then
    return 0
  end
  set1(u_fig[side], t.fig.row + 1)
  c_run(calllist_f, SIG_I, [list])
  set1(u_fig[side], 0)
end
fn kit_dressed(t, m) then        # called by draw_skins: every part with its own pictures
  if t.pic != 0 or t.mat != null then            # the thing wears something else over all of them
    draw_fresh(t, m, u_blend)
    return 0
  end
  push()
  color(t.r, t.g, t.b)
  material(t.glow, t.look_n)
  place_thing(t)
  scale(t.sx, t.sy, t.sz)
  kit_corners(t, m, m.kit.full)
  pop()
  pic_now = 0
end
# The coarser models, see lod.arc. Every material keeps its own triangles.
fn kit_lods(m) then
  var b = MeshBlock()
  var k = m.kit
  b.verts = m.verts
  b.pos = []
  for i in range(0, m.verts) then
    var at = offset(k.data, k.from + i * k.step)
    var p = read_corner(at)
    var n = read_corner(offset(at, 8))
    var side = 0
    if abs(n[1]) > abs(n[0]) then
      side = 1
    end
    if abs(n[2]) > abs(n[side]) then
      side = 2
    end
    append_list(b.pos, [p[0], p[1], p[2], small_float(offset(at, 16)), small_float(offset(at, 20)), side * 2 + (n[side] > 0), p[0], p[1], p[2]])
  end
  var n = 96
  var step = 0
  while step < 3 then
    var lists = []
    var sum = 0
    for c in k.coats then
      b.tri = []
      b.tris = to_int(c[2] / 3)
      for i in range(c[1], c[1] + c[2]) then
        append_list(b.tri, int_at(offset(k.data, k.from - m.tris * 12 + i * 4)))
      end
      append_list(lists, cluster(b, n))
      sum = sum + len_of(lists[len_of(lists) - 1])
    end
    while step < 3 then
      var most = m.tris * 3 * LOD_KEEP[step]
      if sum > most and n > 4 then
        n = to_int(clamp(n * clamp((most / sum) ^ 0.5 * 1.05, 0.2, 0.9), 4, 96))
        break
      end
      m.lods[step] = kit_coarse(m, lists, sum, step)
      step = step + 1
    end
  end
  return m.lods
end
fn kit_coarse(base, lists, sum, step) then
  var m = Model()
  var k = Kit()
  var o = base.kit
  m.name = base.name + " step " + to_string(step + 1)
  m.tris = to_int(sum / 3)
  m.verts = base.verts
  m.size = base.size
  m.traits = base.traits
  m.moves = base.moves
  m.buffer = base.buffer
  m.kit = k
  k.size = o.size
  k.mid = o.mid
  k.bones = o.bones
  k.data = o.data
  k.step = o.step
  k.keys = o.keys
  k.rows = o.rows
  k.wide = o.wide
  k.texels = o.texels
  k.grown = o.grown
  k.key_tex = o.key_tex
  k.spots = o.spots
  k.found = o.found
  k.rig_tex = o.rig_tex
  k.form = o.form
  k.coats = []
  var place = alloc(sum * 4 + 4)
  var at = 0
  for i in range(0, len_of(lists)) then
    var c = copy_list(o.coats[i])
    c[1] = at
    c[2] = len_of(lists[i])
    for v in lists[i] then
      put_int(offset(place, at * 4), v)
      at = at + 1
    end
    if c[2] > 0 then
      append_list(k.coats, c)
    end
  end
  if len_of(k.coats) == 0 then                   # nothing is left of it
    append_list(k.coats, copy_list(o.coats[0]))
    k.coats[0][1] = 0
    k.coats[0][2] = 0
  end
  m.index = gen("glGenBuffers")
  gl_ii("glBindBuffer", 34963, m.index)
  call(gl, "glBufferData", [V, I, I, P, I], [34963, sum * 4 + 4, place, 35044])
  call(libc, "free", [V, P], [place])
  kit_lists(m)
  return m
end
fn kit_triangles(m) then         # for the Mesh Collider, in parts of its size
  var k = m.kit
  var corners = []
  for i in range(0, m.verts) then
    var p = read_corner(offset(k.data, k.from + i * k.step))
    append_list(corners, [p[0] / 65534.0, p[1] / 65534.0, p[2] / 65534.0])
  end
  var out = []
  for i in range(0, m.tris) then
    var one = []
    for v in [0, 4, 8] then
      append_list(one, corners[int_at(offset(k.data, k.from - m.tris * 12 + i * 12 + v))])
    end
    append_list(out, one)
  end
  return out
end

# ---- a figure at work ----
class FigPlay                    # a movement that plays on it, or several mixed by their speed
  var name = ""
  var items = []                 # [movement of the model, how much of it]
  var at = 0.0                   # 0 to 1 inside of it
  var speed = 1.0
  var age = 0.0
  var fade = 0.18                # seconds until it is there completely
  var goes = -1.0                # seconds since it is leaving, below 0 it stays
  var from = 0                   # only these bones
  var to = 10000
  var turns = 0                  # how often it has played
  var once = false
end
class Figure                     # t.fig: a thing with bones that moves
  var t = null
  var kit = null
  var row = -1                   # in the table of bones on the card
  var used = -10                 # the last picture it was in
  var stale = true               # the card does not know yet how it stands now
  var plays = []                 # what it does, the newest last
  var over = []                  # and what single parts of it do instead
  var fade = 0.18
  var mixed = null               # [[movement, how much], ...] when its movement is a mix
  var mixed_name = ""            # what t.moves says then
  var strange = ""               # a movement it was asked for and does not have
  var mix = []                   # what the card gets: [key, key, between, strength, first bone, last bone, x, z, turn]
  var sets = []                  # bones that go somewhere else: [bone, turn, place]
  var own = []                   # how the bones stand on their parents in this step, as far as Arc asked
  var known = []                 # places Arc worked out since the last step, one per bone
  var walks = false              # its movements carry the object along
  var gone = [0.0, 0.0, 0.0]     # how far in the last step: x, z and turn, in metres of the model
  var boss = null                # who hears its signals too, when an Animator above it steers it
  var awake = false              # move_actors knows it
  var limp = null                # a body that lies there, see ragdoll.arc
end
fn fig_for(t) then               # its Figure, or null when its model has no bones
  var m = t.model
  if m == null or t.shape != t.shape_was then
    m = null
    if has_mesh(t) then
      m = model_of(t.shape)
    end
  end
  if m == null then
    return null
  end
  if m.kit == null then
    return null
  end
  if len_of(m.kit.bones) == 0 then
    return null
  end
  if t.fig != null then
    if t.fig.kit.key_tex == m.kit.key_tex then
      return t.fig
    end
    fig_free(t.fig)
  end
  var f = Figure()
  f.t = t
  f.kit = m.kit
  f.plays = []
  f.over = []
  f.sets = []
  f.gone = [0.0, 0.0, 0.0]
  fig_mix(f)
  t.fig = f
  t.pose = [0, 0, 0.0]                           # so everybody knows that it is not a part of the scenery
  unbake(t)
  return f
end
fn fig_free(f) then
  if f.row >= 0 then
    bone_rows[f.row] = null
    f.row = -1
  end
end
fn kit_move(m, name) then        # a movement by its name. The older import wrote armature_walk for walk
  for one in m.moves then
    if one[0] == name then
      return one
    end
  end
  if m.kit != null then
    for one in m.moves then
      if ends_with(name, "_" + one[0]) then
        return one
      end
    end
  end
  return null
end
fn fig_begin(f, list, name, items, fade) then
  var p = FigPlay()
  p.name = name
  p.items = items
  p.fade = fade
  append_list(list, p)
  return p
end
fn fig_items(f, names) then      # [[name, how much], ...] with the movements themselves
  var out = []
  for n in names then
    var one = kit_move(model_of(f.t.shape), n[0])
    if one != null and n[1] > 0.001 then
      append_list(out, [one, n[1] + 0.0])
    end
  end
  return out
end
# One step of everything it does. Called by move_actors.
fn fig_step(t, dt) then
  if not t.on or not t.visible then
    return 0
  end
  var f = fig_for(t)
  if f == null then
    t.fig = null
    t.moves = null
    return 0
  end
  if f.limp != null then
    return 0
  end
  var n = len_of(f.plays)
  var fresh = true
  if t.moves != null then
    if n > 0 then
      fresh = f.plays[n - 1].name != t.moves[0]
    end
    if fresh then
      var items = [[t.moves[0], 1.0]]
      if t.moves[0] == f.mixed_name then
        items = f.mixed
      end
      items = fig_items(f, items)
      if len_of(items) > 0 then
        fig_begin(f, f.plays, t.moves[0], items, [f.fade, 0.0][n == 0])
        n = n + 1
      elif f.strange != t.moves[0] then          # goes on with what it does
        f.strange = t.moves[0]
        print(t.name + " has no movement " + f.strange + ".")
      end
    elif t.moves[0] == f.mixed_name then
      var items = fig_items(f, f.mixed)
      if len_of(items) > 0 then
        f.plays[n - 1].items = items
      end
    end
    if n > 0 then
      f.plays[n - 1].speed = t.moves[2]
    end
  end
  f.gone = [0.0, 0.0, 0.0]
  var solid = 0                                  # nothing older than this one shows any more
  for i in range(0, n) then
    var p = f.plays[i]
    fig_advance(f, p, dt)
    if p.age >= p.fade then
      solid = i
    end
  end
  if solid > 0 or n > 5 then
    var left = []
    for i in range(clamp(solid, clamp(n - 5, 0, n), n), n) then
      append_list(left, f.plays[i])
    end
    f.plays = left
  end
  if len_of(f.over) > 0 then
    var left = []
    for p in f.over then
      fig_advance(f, p, dt)
      if p.once and p.goes < 0 and fig_left(p) <= p.fade then
        p.goes = 0.0
      end
      if p.goes < p.fade then
        append_list(left, p)
      end
    end
    f.over = left
  end
  if n > 0 then
    t.moves[1] = f.plays[len_of(f.plays) - 1].at
  end
  f.sets = []
  fig_mix(f)
end
fn fig_long(p) then              # seconds one round takes at its usual speed
  var all = 0.0
  var sum = 0.0
  for i in p.items then
    all = all + i[1]
    sum = sum + i[1] * i[0][3] / i[0][2]
  end
  if sum <= 0 then
    return 1.0
  end
  return all / sum
end
fn fig_left(p) then
  if p.turns > 0 then
    return 0.0
  end
  return (1 - p.at) * fig_long(p) / clamp(abs(p.speed), 0.001, 1000)
end
fn fig_share(p) then             # how much of it shows, 0 to 1
  var k = 1.0
  if p.age < p.fade then
    k = p.age / p.fade
  end
  if p.goes >= 0 then
    k = k * clamp(1 - p.goes / (p.fade + 0.0001), 0, 1)
  end
  return k * k * (3 - 2 * k)
end
var fig_news = []                # signals of the movements in this picture: [thing, signal, movement]
fn fig_tell() then
  if len_of(fig_news) > 0 then
    var list = fig_news
    fig_news = []
    for n in list then
      send(n[0], n[1], n[2])
    end
  end
end
fn fig_walk(t) then              # its movement carries it along
  var f = t.fig
  if f != null then
    if f.gone[0] != 0 or f.gone[1] != 0 or f.gone[2] != 0 then
      var who = t
      if f.boss != null then
        who = f.boss
      end
      var k = t.sy / f.kit.size[1]
      var m = axes(0, t.ry, 0)
      var x = f.gone[0] * k
      var z = f.gone[1] * k
      f.gone[0] = 0.0
      f.gone[1] = 0.0
      move(who, m[0][0] * x + m[2][0] * z, 0, m[0][2] * x + m[2][2] * z)
      who.ry = who.ry + f.gone[2] * 180 / PI
      f.gone[2] = 0.0
      follow(who)
    end
  end
end
fn fig_advance(f, p, dt) then
  p.age = p.age + dt
  if p.goes >= 0 then
    p.goes = p.goes + dt
  end
  var from = p.at
  var main = p.items[0]
  var all = 0.0
  for i in p.items then
    all = all + i[1]
    if i[1] > main[1] then
      main = i
    end
  end
  var to = from + dt * p.speed / fig_long(p)
  var again = main[0][7] and not p.once
  var end_at = false
  if not again then
    if to >= 1 or (to <= 0 and p.speed < 0) then
      end_at = p.turns > 0
      p.turns = 1
      to = clamp(to, 0, 1)
    end
  end
  if f.walks and p.from == 0 and not end_at then
    var way = to - from
    var k = fig_share(p) * way / all
    for i in p.items then
      if i[0][5] != null then
        for a in [0, 1, 2] then
          f.gone[a] = f.gone[a] + i[0][5][a] * i[1] * k
        end
      end
    end
  end
  if len_of(main[0][6]) > 0 and p.goes < 0 and to != from then
    for s in main[0][6] then
      for round in [0, 1] then
        var at = s[0] + round * [1, -1][to < from]
        if (from < at and to >= at) or (from > at and to <= at) or (p.age <= dt and at == from) then
          append_list(fig_news, [f.t, s[1], main[0][0]])
          if f.boss != null then
            append_list(fig_news, [f.boss, s[1], main[0][0]])
          end
        end
      end
    end
  end
  if again then
    var n = floor(to)
    p.turns = p.turns + abs(n)
    to = to - n
  end
  p.at = to
end
# Everything that plays as one list for the card: each entry covers what came before it by its strength.
fn fig_mix(f) then
  var out = []
  var before = 0.0
  for p in f.plays then
    var k = fig_share(p)
    if len_of(out) == 0 then
      k = 1.0
    end
    before = 1 - k
    fig_keys(f, p, k, before, out)
  end
  for p in f.over then
    var k = fig_share(p)
    fig_keys(f, p, k, 1 - k, out)
  end
  if len_of(out) == 0 or len_of(f.plays) == 0 then                 # as it was built: key 0
    var rest = [[0, 0, 0.0, 1.0, 0, 10000, 0.0, 0.0, 0.0]]
    for o in out then
      append_list(rest, o)
    end
    out = rest
  end
  f.mix = out
  f.stale = true
  f.known = []
  f.own = []
end
fn fig_keys(f, p, k, before, out) then
  var all = 0.0
  for i in p.items then
    all = all + i[1]
  end
  for i in p.items then
    if len_of(out) < 16 then
      var one = i[0]
      var share = k * i[1] / all
      before = before + share
      var at = p.at * one[2]
      var a = to_int(at)
      if a >= one[2] then
        a = one[2] - 1
      end
      var b = a + 1
      if b == one[2] and one[4] then
        b = 0
      end
      var row = [one[1] + a, one[1] + b, at - a, share / clamp(before, 0.0001, 2), p.from, p.to, 0.0, 0.0, 0.0]
      if one[5] != null and not one[4] and not f.walks then        # it goes away and does not come back: shown as it was made
        var gone = fig_way(one[5], p.at)
        row[6] = gone[0]
        row[7] = gone[1]
        row[8] = gone[2]
      end
      append_list(out, row)
    end
  end
end
fn fig_way(g, u) then            # how far a movement has carried the figure at u (0 to 1) of it: x, z, turn
  var a = g[2]
  var s = u
  var c = 0.0
  if a != 0 then
    s = sin(a * u) / a
    c = (1 - cos(a * u)) / a
  end
  return [s * g[0] + c * g[1], s * g[1] - c * g[0], a * u]
end

# ---- the table of bones on the card ----
var bone_rows = []               # the Figure of every row, or null
var bone_sheet = 0
var bone_fb = 0
var bone_prog = 0
var bone_quad = 0
var u_bone = []
var u_mix = []
var u_set = []
var bone_kit = null              # whose keys the card reads
fn bones_setup() then
  bone_prog = make_program(ROOT + "/shaders/bones.vert", ROOT + "/shaders/bones.frag")
  bone_sheet = gen("glGenTextures")
  gl_i("glActiveTexture", 33984 + 30)
  tex_image(bone_sheet, 34836, BONES_MOST * 3, BONE_ROWS, 6408, 5126, null)
  tex_filter(9728, 9728)
  gl_i("glActiveTexture", 33984)
  bone_fb = gen("glGenFramebuffers")
  gl_ii("glBindFramebuffer", 36160, bone_fb)
  attach_texture(36064, bone_sheet)
  bone_quad = new_list()
  begin_shape(QUADS)
  vertex(-1, -1, 0)
  vertex(1, -1, 0)
  vertex(1, 1, 0)
  vertex(-1, 1, 0)
  end_shape()
  end_list()
  for n in ["uKeyForm", "uFigSize", "uFigMid", "uSets"] then
    append_list(u_bone, uniform(bone_prog, n))
  end
  for i in range(0, 16) then
    var n = "[" + to_string(i) + "]"
    append_list(u_mix, [uniform(bone_prog, "uMix" + n), uniform(bone_prog, "uOnly" + n), uniform(bone_prog, "uSpin" + n)])
  end
  for i in range(0, 40) then
    var n = "[" + to_string(i) + "]"
    append_list(u_set, [uniform(bone_prog, "uSetTurn" + n), uniform(bone_prog, "uSetAt" + n)])
  end
  gl_i("glUseProgram", bone_prog)
  gl_ii("glUniform1i", uniform(bone_prog, "uKeys"), 28)
  gl_ii("glUniform1i", uniform(bone_prog, "uRig"), 29)
  for i in range(0, BONE_ROWS) then
    append_list(bone_rows, null)
  end
end
# Before a picture: everybody who was in the last ones and has moved since. Who comes into view later is done at that moment.
fn bones_ready() then
  var list = []
  for f in bone_rows then
    if f != null then
      if f.t.gone then
        fig_free(f)
      elif f.stale and f.used > draw_turn - 9 then
        append_list(list, f)
      end
    end
  end
  if len_of(list) > 0 then
    bones_send(list)
  end
end
var ATTRIB_SIG = [V, I]
fn bones_send(list) then
  call(gl, "glPushAttrib", ATTRIB_SIG, [1048575])
  call(gl, "glGetIntegerv", [V, I, P], [36006, size_buf])
  var fb = int_at(size_buf)
  if bone_prog == 0 then
    bones_setup()
  end
  gl_ii("glBindFramebuffer", 36160, bone_fb)
  gl_i("glUseProgram", bone_prog)
  for what in [2929, 3042, 3089, 2884, 32925] then
    gl_i("glDisable", what)
  end
  gl_ii("glPolygonMode", 1032, 6914)
  bone_kit = null
  for f in list then
    bones_row(f)
  end
  gl_ii("glBindFramebuffer", 36160, fb)
  call(gl, "glPopAttrib", SIG_V, NONE)
  gl_i("glEnable", 32925)        # Pop does not bring this one back on NVIDIA: Smooth Edges did nothing in games with figures
  bind_texture(30, bone_sheet)
  gl_i("glActiveTexture", 33984)
  gl_i("glUseProgram", prog_now)
end
var viewport_f = glf("glViewport")
fn send4(loc, a, b, c, d) then
  c_run(uniform4f_f, SIG_IFFFF, [loc, a, b, c, d])
end
fn bones_row(f) then
  var k = f.kit
  if bone_kit == null or k.key_tex != bone_kit then
    bone_kit = k.key_tex
    bind_texture(28, k.key_tex)
    bind_texture(29, k.rig_tex)
    set3(u_bone[1], k.size[0], k.size[1], k.size[2])
    set3(u_bone[2], k.mid[0], k.mid[1], k.mid[2])
  end
  send4(u_bone[0], k.form[0], k.form[1], k.form[2], len_of(f.mix))
  var i = 0
  for m in f.mix then
    var u = u_mix[i]
    send4(u[0], m[0], m[1], m[2], m[3])
    send4(u[1], m[4], m[5], m[6], m[7])
    set1(u[2], m[8])
    i = i + 1
  end
  i = 0
  for s in f.sets then
    if i < 40 then
      send4(u_set[i][0], s[1][0], s[1][1], s[1][2], s[1][3])
      send4(u_set[i][1], s[2][0], s[2][1], s[2][2], s[0])
      i = i + 1
    end
  end
  set1(u_bone[3], i)
  c_run(viewport_f, SIG_IIII, [0, f.row, len_of(k.bones) * 3, 1])
  c_run(calllist_f, SIG_I, [bone_quad])
  f.stale = false
end
fn fig_shown(f) then             # it is about to be drawn: its row has to be right
  f.used = draw_turn
  if f.row < 0 then
    var best = 0
    for i in range(0, BONE_ROWS) then
      if i < len_of(bone_rows) then
        var o = bone_rows[i]
        if o == null then
          best = i
          break
        end
        if o.used < bone_rows[best].used then
          best = i
        end
      end
    end
    f.row = best
    f.stale = true
    if len_of(bone_rows) > 0 then
      if bone_rows[best] != null then
        bone_rows[best].row = -1
      end
    else
      bones_send([])                             # the first figure ever: makes the table
    end
    bone_rows[best] = f
  end
  if f.stale then
    bones_send([f])
  end
  return true
end

# ---- where a bone is, for Arc ----
# Turns are four numbers x y z w, places three. What comes out is [turn, place, size] in metres of the model.
fn turn_join(a, b) then          # first b, then a
  return [a[3] * b[0] + b[3] * a[0] + a[1] * b[2] - a[2] * b[1], a[3] * b[1] + b[3] * a[1] + a[2] * b[0] - a[0] * b[2], a[3] * b[2] + b[3] * a[2] + a[0] * b[1] - a[1] * b[0], a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2]]
end
fn turn_way(q, v) then
  var x = 2 * (q[1] * v[2] - q[2] * v[1])
  var y = 2 * (q[2] * v[0] - q[0] * v[2])
  var z = 2 * (q[0] * v[1] - q[1] * v[0])
  return [v[0] + q[3] * x + q[1] * z - q[2] * y, v[1] + q[3] * y + q[2] * x - q[0] * z, v[2] + q[3] * z + q[0] * y - q[1] * x]
end
fn turn_back(q) then
  return [0 - q[0], 0 - q[1], 0 - q[2], q[3]]
end
fn turn_even(q) then
  var k = 1.0 / ((q[0] * q[0] + q[1] * q[1] + q[2] * q[2] + q[3] * q[3]) ^ 0.5 + 0.0000001)
  return [q[0] * k, q[1] * k, q[2] * k, q[3] * k]
end
fn turn_mix(a, b, k) then
  if a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3] < 0 then
    b = [0 - b[0], 0 - b[1], 0 - b[2], 0 - b[3]]
  end
  return turn_even([a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k])
end
fn turn_from(a, b) then          # the shortest turn that takes direction a to direction b
  var la = (a[0] * a[0] + a[1] * a[1] + a[2] * a[2]) ^ 0.5
  var lb = (b[0] * b[0] + b[1] * b[1] + b[2] * b[2]) ^ 0.5
  var k = la * lb
  if k < 0.0000001 then
    return [0.0, 0.0, 0.0, 1.0]
  end
  var c = (a[0] * b[0] + a[1] * b[1] + a[2] * b[2]) / k
  if c < -0.9999 then                            # exactly the other way: around any axis across
    if abs(a[1]) > 0.7 * la then
      return [1.0, 0.0, 0.0, 0.0]
    end
    return turn_even([a[2], 0.0, 0 - a[0], 0.0])
  end
  return turn_even([(a[1] * b[2] - a[2] * b[1]) / k, (a[2] * b[0] - a[0] * b[2]) / k, (a[0] * b[1] - a[1] * b[0]) / k, 1 + c])
end
fn turn_axes(q) then             # three directions, like axes()
  return [turn_way(q, [1, 0, 0]), turn_way(q, [0, 1, 0]), turn_way(q, [0, 0, 1])]
end
fn axes_turn(m) then             # and back
  var t = m[0][0] + m[1][1] + m[2][2]
  if t > 0 then
    return turn_even([m[1][2] - m[2][1], m[2][0] - m[0][2], m[0][1] - m[1][0], 1 + t])
  elif m[0][0] > m[1][1] and m[0][0] > m[2][2] then
    return turn_even([1 + m[0][0] - m[1][1] - m[2][2], m[0][1] + m[1][0], m[0][2] + m[2][0], m[1][2] - m[2][1]])
  elif m[1][1] > m[2][2] then
    return turn_even([m[0][1] + m[1][0], 1 - m[0][0] + m[1][1] - m[2][2], m[1][2] + m[2][1], m[2][0] - m[0][2]])
  end
  return turn_even([m[0][2] + m[2][0], m[1][2] + m[2][1], 1 - m[0][0] - m[1][1] + m[2][2], m[0][1] - m[1][0]])
end
fn key_four(at) then             # four short numbers, -1 to 1
  var a = int_at(at)
  var b = int_at(offset(at, 4))
  var y = floor(a / 65536.0)
  var w = floor(b / 65536.0)
  a = a - y * 65536
  b = b - w * 65536
  if a > 32767 then
    a = a - 65536
  end
  if b > 32767 then
    b = b - 65536
  end
  return [a / 32767.0, y / 32767.0, b / 32767.0, w / 32767.0]
end
fn key_spot(k, n, bone) then      # offset takes the longer the further it goes, so every key remembers where it begins
  if len_of(k.spots) == 0 then
    for i in range(0, k.rows * to_int(k.wide / k.form[1])) then
      append_list(k.spots, null)
    end
  end
  if k.spots[n] == null then
    var column = to_int(n / k.rows)
    k.spots[n] = offset(k.data, k.keys + ((n - column * k.rows) * k.wide + column * k.form[1]) * 8)
  end
  return offset(k.spots[n], bone * k.texels * 8)
end
fn mix_three(a, b, k) then
  return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k]
end
fn bone_own(f, bone) then        # how it stands on its parent: the same as in bones.frag
  var k = f.kit
  var q = null
  var p = null
  var s = [1.0, 1.0, 1.0]
  var wide = k.bones[bone][3]
  for m in f.mix then
    if bone >= m[4] and bone <= m[5] then
      var a = key_spot(k, m[0], bone)
      var b = key_spot(k, m[1], bone)
      var q1 = turn_mix(key_four(a), key_four(b), m[2])
      var p1 = mix_three(key_four(offset(a, 8)), key_four(offset(b, 8)), m[2])
      p1 = [p1[0] * wide, p1[1] * wide, p1[2] * wide]
      if k.bones[bone][1] < 0 and (m[6] != 0 or m[7] != 0 or m[8] != 0) then
        var y = [0.0, sin(m[8] / 2), 0.0, cos(m[8] / 2)]
        q1 = turn_join(y, q1)
        p1 = turn_way(y, p1)
        p1 = [p1[0] + m[6], p1[1], p1[2] + m[7]]
      end
      var s1 = s
      if k.grown > 0 then
        s1 = mix_three(key_four(offset(a, 16)), key_four(offset(b, 16)), m[2])
        s1 = [s1[0] * k.grown, s1[1] * k.grown, s1[2] * k.grown]
      end
      if q == null then
        q = q1
        p = p1
        s = s1
      else
        q = turn_mix(q, q1, m[3])
        p = mix_three(p, p1, m[3])
        s = mix_three(s, s1, m[3])
      end
    end
  end
  return [q, p, s]
end
fn bone_now(f, bone) then
  if len_of(f.known) == 0 then
    for b in f.kit.bones then
      append_list(f.known, null)
    end
  end
  if len_of(f.own) == 0 then
    for b in f.kit.bones then
      append_list(f.own, null)
    end
  end
  if f.known[bone] == null then
    var own = f.own[bone]
    if own == null then
      own = bone_own(f, bone)
      f.own[bone] = own
    end
    for o in f.sets then
      if o[0] == bone then
        own = [o[1], o[2], own[2]]
      end
    end
    var up = f.kit.bones[bone][1]
    if up >= 0 then
      var o = bone_now(f, up)
      var at = turn_way(o[0], [own[1][0] * o[2][0], own[1][1] * o[2][1], own[1][2] * o[2][2]])
      own = [turn_join(o[0], own[0]), [o[1][0] + at[0], o[1][1] + at[1], o[1][2] + at[2]], [own[2][0] * o[2][0], own[2][1] * o[2][1], own[2][2] * o[2][2]]]
    end
    f.known[bone] = own
  end
  return f.known[bone]
end
# Puts a bone somewhere: turn and place in the model. What hangs on it comes along.
fn bone_put(f, bone, turn, place) then
  var up = f.kit.bones[bone][1]
  if up >= 0 then
    var o = bone_now(f, up)
    var back = turn_back(o[0])
    turn = turn_join(back, turn)
    place = turn_way(back, [place[0] - o[1][0], place[1] - o[1][1], place[2] - o[1][2]])
    place = [place[0] / o[2][0], place[1] / o[2][1], place[2] / o[2][2]]
  end
  var left = []
  for s in f.sets then
    if s[0] != bone then
      append_list(left, s)
    end
  end
  append_list(left, [bone, turn, place])
  f.sets = left
  for i in range(bone, len_of(f.known)) then     # what hangs on it lies behind it in the list
    f.known[i] = null
  end
  f.stale = true
end
fn bone_named(k, name) then      # its number, or -1. Also by what it is: "hand.L", "head"
  for w in k.found then
    if w[0] == name then
      return w[1]
    end
  end
  append_list(k.found, [name, bone_search(k, name)])
  return k.found[len_of(k.found) - 1][1]
end
fn bone_search(k, name) then
  for i in range(0, len_of(k.bones)) then
    if k.bones[i][0] == name then
      return i
    end
  end
  for i in range(0, len_of(k.bones)) then
    if k.bones[i][2] == name and name != "-" then
      return i
    end
  end
  return -1
end
fn bone_last(k, bone) then       # the last one that hangs on it
  var i = bone + 1
  while i < len_of(k.bones) then
    if k.bones[i][1] < bone then
      break
    end
    i = i + 1
  end
  return i - 1
end
# From metres of the model to the world and back. e = placement, m = axes of the thing.
fn fig_out(t, k, p) then
  var m = axes(t.rx, t.ry, t.rz)
  var x = (p[0] - k.mid[0]) * t.sx / k.size[0]
  var y = (p[1] - k.mid[1]) * t.sy / k.size[1]
  var z = (p[2] - k.mid[2]) * t.sz / k.size[2]
  return [t.x + m[0][0] * x + m[1][0] * y + m[2][0] * z, t.y + m[0][1] * x + m[1][1] * y + m[2][1] * z, t.z + m[0][2] * x + m[1][2] * y + m[2][2] * z]
end
fn fig_in(t, k, p) then
  var m = axes(t.rx, t.ry, t.rz)
  var e = [p[0] - t.x, p[1] - t.y, p[2] - t.z]
  return [dot(e, m[0]) * k.size[0] / t.sx + k.mid[0], dot(e, m[1]) * k.size[1] / t.sy + k.mid[1], dot(e, m[2]) * k.size[2] / t.sz + k.mid[2]]
end

fn thing_turn(t) then
  return axes_turn(axes(t.rx, t.ry, t.rz))
end
fn fig_rest(t) then              # its bones as they were built
  var f = Figure()
  f.t = t
  f.kit = model_of(t.shape).kit
  f.plays = []
  f.over = []
  f.sets = []
  fig_mix(f)
  return f
end

# ---- commands for scripts ----
fn animate_mix(t, names, speed) then             # animate_mix(me, ["walk", 0.4, "run", 0.6], 1): all of them at once, in step
  var f = fig_for(t)
  var key = "mix"
  var list = []
  for i in range(0, to_int(len_of(names) / 2)) then
    key = key + " " + names[i * 2]
    append_list(list, [names[i * 2], names[i * 2 + 1]])
  end
  if f == null then                              # a model without bones shows the strongest
    var best = list[0]
    for l in list then
      if l[1] > best[1] then
        best = l
      end
    end
    animate(t, best[0], speed)
    return 0
  end
  f.mixed = list
  f.mixed_name = key
  if t.moves == null then
    animate(t, key, speed)
  end
  t.moves[0] = key
  t.moves[2] = speed
end
fn animate_along(t, on, boss) then                # its movements carry the object, or the one above it, as made in Blender
  var f = fig_for(t)
  if f != null then
    f.walks = on
    f.boss = null
    if boss != null then
      if boss.id != t.id then
        f.boss = boss
      end
    end
  end
end
fn animate_soft(t, secs) then    # how long the change to another movement takes from now on, usually 0.18 seconds
  var f = fig_for(t)
  if f != null then
    f.fade = clamp(secs, 0, 10)
  end
end
# Plays a movement only from one bone on, over what the rest does: animate_part(me, "shoot", "spine", 1)
fn animate_part(t, name, bone, speed) then
  fig_part(t, name, bone, speed, false)
end
fn animate_part_once(t, name, bone, speed) then
  fig_part(t, name, bone, speed, true)
end
fn fig_part(t, name, bone, speed, once) then
  var f = fig_for(t)
  if f == null then
    return 0
  end
  var from = bone_named(f.kit, bone)
  var items = fig_items(f, [[name, 1.0]])
  if from < 0 or len_of(items) == 0 then
    return 0
  end
  for p in f.over then
    if p.from == from and p.goes < 0 then
      if p.name == name and not once and not p.once then
        p.speed = speed
        return 0
      end
      p.goes = 0.0
    end
  end
  var p = fig_begin(f, f.over, name, items, 0.12)
  p.from = from
  p.to = bone_last(f.kit, from)
  p.speed = speed
  p.once = once
  fig_wake(t)
end
fn fig_wake(t) then              # from now on move_actors takes it along, also when it only stands there
  if not t.fig.awake then
    t.fig.awake = true
    append_list(actors, t)
  end
end
fn animate_part_stop(t, bone) then
  var f = fig_for(t)
  if f != null then
    var from = bone_named(f.kit, bone)
    for p in f.over then
      if p.from == from and p.goes < 0 then
        p.goes = 0.0
      end
    end
  end
end
fn bone_place(t, bone) then      # where a bone is in the world: [x, y, z], or null
  var f = fig_for(t)
  if f == null then
    return null
  end
  var n = bone_named(f.kit, bone)
  if n < 0 then
    return null
  end
  return fig_out(t, f.kit, bone_now(f, n)[1])
end
