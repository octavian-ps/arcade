# Everything that is seen: shapes, models with pictures, light, shadows and the last touch to the picture.
import "./scene.arc"
import "./light.arc"
import "./lod.arc"
import "./occlusion.arc"
import "./material.arc"
import "./land.arc"
import "./far_land.arc"
import "./shapes.arc"
import "./tiles.arc"
import "./effects.arc"
import "./tables.arc"
import "./screens.arc"
import "./decals.arc"
import "./crowd.arc"
import "./many.arc"
import "./hdr.arc"
import "./bones.arc"
import "./flat.arc"
import "./flat_light.arc"
import "./flat_shape.arc"

# ---- pictures for models and surfaces: .webp and .png ----
var pictures = []                # [path, texture]
var webp = null
var png = null
fn picture_named(path) then      # 0 when it cannot be read
  for p in pictures then
    if p[0] == path then
      return p[1]
    end
  end
  var tex = 0
  if exists(path) then
    tex = load_texture(path)
  end
  append_list(pictures, [path, tex])
  return tex
end
var clear_pictures = []          # [file, texture]
fn clear_picture(name) then      # a picture that keeps its see-through parts, 0 when there is none
  if name == "" or name == "(none)" then
    return 0
  end
  for p in clear_pictures then
    if p[0] == name then
      return p[1]
    end
  end
  var path = asset_file("textures", name)
  var tex = 0
  if exists(path) then
    var was = PIC_LAYERS
    PIC_LAYERS = 4
    tex = load_texture(path)
    PIC_LAYERS = was
    if tex != 0 then               # its left edge must not shine through at the right one
      gl_ii("glBindTexture", 3553, tex)
      call(gl, "glTexParameteri", [V, I, I, I], [3553, 10242, 33071])
      call(gl, "glTexParameteri", [V, I, I, I], [3553, 10243, 33071])
    end
  end
  append_list(clear_pictures, [name, tex])
  return tex
end
# The same as WebPDecodeRGB, in pieces of the file with pauses in between. null when that does not work.
fn webp_slowly(file) then
  if call(webp, "WebPGetInfo", [I, P, I, P, P], [file[0], file[1], size_buf, size_buf2]) == 0 then
    return null
  end
  var w = int_at(size_buf)
  var h = int_at(size_buf2)
  var layers = PIC_LAYERS
  var pixels = alloc(w * h * layers)
  var work = call(webp, "WebPINewRGB", [P, I, P, I, I], [layers == 4, pixels, w * h * layers, w * layers])
  var at = 0
  var state = 5                  # wants more
  while state == 5 and at < file[1] and work != null then
    at = clamp(at + 16384, 0, file[1])
    state = call(webp, "WebPIUpdate", [I, P, P, I], [work, file[0], at])
    breathe()
  end
  if work != null then
    call(webp, "WebPIDelete", [V, P], [work])
  end
  if state != 0 then
    call(libc, "free", [V, P], [pixels])
    return null
  end
  return [pixels, w, h]
end
var PIC_LAYERS = 3               # 4 keeps the see-through parts, for decals
fn load_texture(path) then
  var pixels = null
  var w = 0
  var h = 0
  if ends_with(path, ".png") then
    if png == null then
      png = dl_open("libpng16.so.16")
    end
    # the short way of libpng: a struct of 104 bytes, version at 8, width 12, height 16, format 20 (2 = red green blue)
    var info = alloc(104)
    put_int(offset(info, 8), 1)
    if call(png, "png_image_begin_read_from_file", [I, P, S], [info, path]) then
      w = int_at(offset(info, 12))
      h = int_at(offset(info, 16))
      put_int(offset(info, 20), PIC_LAYERS - 1)
      pixels = alloc(w * h * PIC_LAYERS)
      if call(png, "png_image_finish_read", [I, P, P, P, I, P], [info, null, pixels, 0, null]) == 0 then
        call(libc, "free", [V, P], [pixels])
        pixels = null
      end
    end
    call(libc, "free", [V, P], [info])
  else
    if webp == null then
      webp = dl_open("libwebp.so.7")
    end
    var file = load_bytes(path)
    if pause_at > 0 then
      var slow = webp_slowly(file)
      if slow != null then
        pixels = slow[0]
        w = slow[1]
        h = slow[2]
      end
    end
    if pixels == null then
      pixels = call(webp, ["WebPDecodeRGB", "WebPDecodeRGBA"][PIC_LAYERS == 4], [P, P, I, P, P], [file[0], file[1], size_buf, size_buf2])
      w = int_at(size_buf)
      h = int_at(size_buf2)
    end
    call(libc, "free", [V, P], [file[0]])
  end
  if pixels == null then
    print("Not a readable picture: " + path)
    return 0
  end
  var tex = gen("glGenTextures")
  gl_ii("glBindTexture", 3553, tex)
  gl_ii("glPixelStorei", 3317, 1)
  if pause_at > 0 then           # row by row, see breathe()
    tex_image(tex, [32849, 32856][PIC_LAYERS == 4], w, h, 6404 + PIC_LAYERS, 5121, null)
    for i in range(0, to_int((h + 127) / 128)) then
      breathe()
      gl_ii("glBindTexture", 3553, tex)
      gl_ii("glPixelStorei", 3317, 1)
      call(gl, "glTexSubImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 0, i * 128, w, clamp(h - i * 128, 0, 128), 6404 + PIC_LAYERS, 5121, offset(pixels, i * 128 * w * PIC_LAYERS)])
    end
    breathe()
    gl_ii("glBindTexture", 3553, tex)
  else
    call(gl, "glTexImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, [32849, 32856][PIC_LAYERS == 4], w, h, 0, 6404 + PIC_LAYERS, 5121, pixels])
  end
  call(gl, "glGenerateMipmap", [V, I], [3553])
  call(libc, "free", [V, P], [pixels])
  append_list(pic_facts, [tex, w, h, path, 0.5, 0.1, 0.0, 0.0])
  picture_params(pic_facts[len_of(pic_facts) - 1])
  return tex
end
var pic_facts = []               # [texture, width, height, path, pictures per metre, shine, metal]
var ANISO = 8
var SMOOTH_PICS = 1
fn facts_of(tex) then
  for f in pic_facts then
    if f[0] == tex then
      return f
    end
  end
  return null
end
# Filter, repeat and shine of a texture, from the project settings and from its own ones.
fn picture_params(f) then
  var file = mark_name(f[3])
  f[4] = 1 / clamp(mark_number(file, "metres", 2.0), 0.01, 1000)
  f[5] = mark_number(file, "shine", 0.1)
  f[6] = mark_number(file, "metal", 0.0)
  f[7] = mark_number(file, "relief", 0.0) / 100
  var smooth = SMOOTH_PICS
  var filter = mark_of(file, "filter", "project")
  if filter != "project" then
    smooth = filter == "smooth"
  end
  gl_ii("glBindTexture", 3553, f[0])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10241, [9984, 9987][smooth]])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10240, [9728, 9729][smooth]])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 34046, [1, ANISO][smooth]])         # stays sharp when seen from the side
  var wrap = [10497, 33648][mark_of(file, "repeat", "tiled") == "mirrored"]
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10242, wrap])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10243, wrap])
end
# A whole file in C memory: [pointer, bytes]
fn load_bytes(path) then
  var f = call(libc, "fopen", [P, S, S], [path, "rb"])
  if f == null then
    RuntimeError("Cannot read " + path)
  end
  call(libc, "fseek", [I, P, I, I], [f, 0, 2])
  var n = call(libc, "ftell", [I, P], [f])
  call(libc, "rewind", [V, P], [f])
  var data = alloc(n + 1)
  call(libc, "fread", [I, P, I, I, P], [data, 1, n, f])
  call(libc, "fclose", [I, P], [f])
  return [data, n]
end

# ---- models ----
class Model
  var name = ""
  var list = 0                   # display list with the first pose
  var tris = 0
  var size = null                # real size in metres, for .mesh files
  var pic = 0
  var bump = 0
  var kind = 0
  var traits = [1.0, 1.0, 1.0]   # strength of the bumps, roughness and metal of its pictures
  # only for models that move
  var poses = 1
  var verts = 0
  var buffer = 0
  var index = 0
  var moves = []                 # [name, first pose, how many, poses per second]
  var land = null                # only for terrains, see land.arc
  var lods = null                # its coarser models, see lod.arc
  var own = null                 # only for shapes and tilemaps, see shapes.arc and tiles.arc
  var skins = null               # materials of single faces
  var kit = null                 # its materials and bones, see bones.arc
  var mode = 1                   # how its picture is laid on, see uPics in scene.frag
  var buffered = null            # [vertex array, corners], and what is drawn with it, see crowd.arc
  var crowds = null
end
var models_ready = []            # every shape and model that was needed so far
fn new_shape(name) then
  var m = Model()
  m.name = name
  m.list = new_list()
  append_list(models_ready, m)
  return m
end
fn model_of(shape) then
  for m in models_ready then
    if m.name == shape then
      return m
    end
  end
  if ends_with(shape, ".mesh") then
    return load_mesh(shape)
  elif ends_with(shape, ".land") then
    return load_land(shape)
  elif ends_with(shape, ".shape") then
    return load_shape(shape)
  elif ends_with(shape, ".tiles") then
    return load_tiles(shape)
  elif shape == "sheet" then
    make_sheet()
    return model_of(shape)
  end
  load_model(shape)
  return models_ready[len_of(models_ready) - 1]
end
fn mesh_for(shape) then
  return model_of(shape).list
end
# A .mesh file comes from Blender (tools/arcade_export.py) and is made so that Arc never touches a single corner:
# 1024 bytes of text, then the corners of the triangles (4 bytes each), the places on the picture (2 floats per
# corner), then for every pose 8 short numbers per corner: x y z 0 and the direction it faces.
fn side_picture(folder, name) then     # lies next to its model, or in some other folder
  if exists(folder + name) then
    return picture_named(folder + name)
  end
  return picture_named(asset_file("models", name))
end
fn whole_number(s) then              # "0" to "999999999"
  return is_number(s) and find_in(s, ".") < 0 and find_in(s, "-") < 0 and len_of(s) < 10
end
# What is wrong with a .mesh file, or "". The card reads the file as it is, so every number has to fit before.
fn mesh_fault(head, data, bytes) then
  if head[0] != "arcade-mesh 1" or len_of(head) < 7 then
    return "It is not a model of this version."
  end
  if not (whole_number(head[1]) and whole_number(head[2]) and whole_number(head[3])) or len_of(split_string(head[4], ",")) != 3 then
    return "Its first line is damaged."
  end
  var verts = to_int(head[1])
  var tris = to_int(head[2])
  var poses = to_int(head[3])
  if verts < 1 or tris < 1 or poses < 1 then
    return "Its first line is damaged."
  end
  if 1024 + tris * 12 + verts * (8 + 16 * poses) > bytes then
    return "The file is cut off."
  end
  if head[6] != "" then
    for one in split_string(head[6], ";") then
      var w = split_string(one, ":")
      if len_of(w) != 4 then
        return "Its list of movements is damaged."
      end
      if not (whole_number(w[1]) and whole_number(w[2])) then
        return "Its list of movements is damaged."
      end
      if to_int(w[2]) < 1 or to_int(w[1]) + to_int(w[2]) > poses then
        return "Its list of movements is damaged."
      end
    end
  end
  for i in range(0, tris * 3) then
    var v = int_at(offset(data, 1024 + i * 4))
    if v < 0 or v >= verts then
      return "Its triangles are damaged."
    end
  end
  return ""
end
fn load_mesh(name) then
  var path = asset_file("models", name)
  if not exists(path) then
    print("Model not found: " + name)
    var none = new_shape(name)
    end_list()
    return none
  end
  var file = load_bytes(path)
  var data = file[0]
  var head = split_string(string_at(call(libc, "strdup", [P, P], [data])), "|")
  var fault = ""
  if head[0] == "arcade-mesh 2" then
    fault = kit_load(name, path, data, file[1])
    if typeof(fault) != "string" then
      return fault
    end
  else
    fault = mesh_fault(head, data, file[1])
  end
  if fault != "" then                # shows as nothing, with a note: a broken file must not stop the editor or the game
    print(name + " cannot be shown: " + fault + " Export it again.")
    call(libc, "free", [V, P], [data])
    var none = new_shape(name)
    end_list()
    return none
  end
  var m = Model()
  m.name = name
  m.verts = to_int(head[1])
  m.tris = to_int(head[2])
  m.poses = to_int(head[3])
  m.size = []
  for v in split_string(head[4], ",") then
    append_list(m.size, to_float(v))
  end
  if head[5] != "" then
    var folder = cut(path, 0, len_of(path) - len_of(name))
    m.pic = side_picture(folder, head[5] + ".webp")
    m.bump = side_picture(folder, head[5] + "_n.webp")
    m.kind = side_picture(folder, head[5] + "_k.webp")
  end
  m.traits = model_traits(name)
  if head[6] != "" then
    for one in split_string(head[6], ";") then
      var w = split_string(one, ":")
      append_list(m.moves, [w[0], to_int(w[1]), to_int(w[2]), to_float(w[3]) * mark_number("models/" + name, "speed " + w[0], 1.0)])
    end
  end
  m.index = gen("glGenBuffers")
  gl_ii("glBindBuffer", 34963, m.index)
  call(gl, "glBufferData", [V, I, I, P, I], [34963, m.tris * 12, offset(data, 1024), 35044])
  m.buffer = gen("glGenBuffers")
  gl_ii("glBindBuffer", 34962, m.buffer)
  call(gl, "glBufferData", [V, I, I, P, I], [34962, m.verts * (8 + 16 * m.poses), offset(data, 1024 + m.tris * 12), 35044])
  m.list = next_list
  next_list = next_list + 1
  point_at_pose(m, 0, 0)
  gl_ii("glNewList", m.list, 4864)
  push()
  scale(1 / 65534.0, 1 / 65534.0, 1 / 65534.0)
  call(gl, "glDrawElements", [V, I, I, I, I], [4, m.tris * 3, 5125, 0])
  pop()
  end_list()
  end_pose()
  if m.poses == 1 then
    call(gl, "glDeleteBuffers", [V, I, P], [1, one_id(m.buffer)])
    call(gl, "glDeleteBuffers", [V, I, P], [1, one_id(m.index)])
  end
  call(libc, "free", [V, P], [data])
  append_list(models_ready, m)
  return m
end
fn model_traits(name) then
  return [mark_number("models/" + name, "bumps", 1.0), mark_number("models/" + name, "rough", 1.0), mark_number("models/" + name, "metal", 1.0)]
end
fn one_id(n) then
  put_int(size_buf, n)
  return size_buf
end
var pointer_f = glf("glVertexPointer")
var normals_f = glf("glNormalPointer")
var coords_f = glf("glTexCoordPointer")
var unit_f = glf("glClientActiveTexture")
var enable_f = glf("glEnableClientState")
var disable_f = glf("glDisableClientState")
var elements_f = glf("glDrawElements")
var bind_buffer_f = glf("glBindBuffer")
var SIG_II = [V, I, I]
var SIG_III = [V, I, I, I]
var SIG_IIII = [V, I, I, I, I]
# Tells the card where pose a is, and pose b to blend into.
fn point_at_pose(m, a, b) then
  c_run(bind_buffer_f, SIG_II, [34962, m.buffer])
  c_run(bind_buffer_f, SIG_II, [34963, m.index])
  var from = m.verts * 8
  var at = from + a * m.verts * 16
  c_run(enable_f, SIG_I, [32884])
  c_run(enable_f, SIG_I, [32885])
  c_run(pointer_f, SIG_IIII, [3, 5122, 16, at])
  c_run(normals_f, SIG_III, [5122, 16, at + 8])
  c_run(unit_f, SIG_I, [33985])
  c_run(enable_f, SIG_I, [32888])
  c_run(coords_f, SIG_IIII, [2, 5126, 8, 0])
  at = from + b * m.verts * 16
  c_run(unit_f, SIG_I, [33986])
  c_run(enable_f, SIG_I, [32888])
  c_run(coords_f, SIG_IIII, [3, 5122, 16, at])
  c_run(unit_f, SIG_I, [33987])
  c_run(enable_f, SIG_I, [32888])
  c_run(coords_f, SIG_IIII, [3, 5122, 16, at + 8])
end
fn end_pose() then
  for u in [33987, 33986, 33985] then
    c_run(unit_f, SIG_I, [u])
    c_run(disable_f, SIG_I, [32888])
  end
  c_run(unit_f, SIG_I, [33984])
  c_run(disable_f, SIG_I, [32884])
  c_run(disable_f, SIG_I, [32885])
  c_run(bind_buffer_f, SIG_II, [34962, 0])
  c_run(bind_buffer_f, SIG_II, [34963, 0])
end
# The triangles of a .mesh, only needed when it has a Mesh Collider.
fn mesh_triangles(name) then
  if model_of(name).size == null then      # missing or damaged, load_mesh has said so
    return []
  end
  if model_of(name).kit != null then
    return kit_triangles(model_of(name))
  end
  var path = asset_file("models", name)
  var data = load_bytes(path)[0]
  var head = split_string(string_at(call(libc, "strdup", [P, P], [data])), "|")
  var verts = to_int(head[1])
  var tris = to_int(head[2])
  var from = 1024 + tris * 12 + verts * 8
  var corners = []
  for i in range(0, verts) then
    var xy = int_at(offset(data, from + i * 16))
    var y = floor(xy / 65536.0)
    var x = xy - y * 65536
    var z = int_at(offset(data, from + i * 16 + 4))
    z = z - floor(z / 65536.0) * 65536
    if x > 32767 then
      x = x - 65536
    end
    if z > 32767 then
      z = z - 65536
    end
    append_list(corners, [x / 65534.0, y / 65534.0, z / 65534.0])
  end
  var out = []
  for i in range(0, tris) then
    var one = []
    for k in [0, 4, 8] then
      append_list(one, corners[int_at(offset(data, 1024 + i * 12 + k))])
    end
    append_list(out, one)
  end
  call(libc, "free", [V, P], [data])
  return out
end

# ---- meshes: every shape fits into a cube with sides of 1 ----


var round_sides = 32
fn round_mesh(profile, smooth) then     # turns an outline [[radius, height, normal out, normal up], ...] around the y axis
  var sides = round_sides
  begin_shape(QUADS)
  for i in range(0, len_of(profile) - 1) then
    for j in range(0, sides) then
      for corner in [[0, 0], [1, 0], [1, 1], [0, 1]] then
        var p = profile[i + corner[0]]
        var n = p
        if not smooth then
          n = profile[i]
        end
        var a = (j + corner[1]) * 2 * PI / sides
        normal(cos(a) * n[2], n[3], sin(a) * n[2])
        vertex(cos(a) * p[0], p[1], sin(a) * p[0])
      end
    end
  end
  end_shape()
end
fn make_meshes() then
  models_ready = []
  new_shape("box")
  begin_shape(QUADS)
  box(-0.5, -0.5, -0.5, 0.5, 0.5, 0.5)
  end_shape()
  end_list()
  new_shape("ball")
  var line = []
  for i in range(0, 21) then
    var a = i * PI / 20
    append_list(line, [sin(a) * 0.5, cos(a) * 0.5, sin(a), cos(a)])
  end
  round_mesh(line, true)
  end_list()
  new_shape("cylinder")
  round_mesh([[0, 0.5, 0, 1], [0.5, 0.5, 1, 0], [0.5, -0.5, 0, -1], [0, -0.5, 0, -1]], false)
  end_list()
  new_shape("cone")
  round_mesh([[0, 0.5, 0.894, 0.447], [0.5, -0.5, 0, -1], [0, -0.5, 0, -1]], false)
  end_list()
  new_shape("capsule")          # twice as tall as wide when its height is 2
  line = []
  for i in range(0, 21) then
    var a = i * PI / 20
    var up = 0.25
    if i > 10 then
      up = -0.25
    end
    append_list(line, [sin(a) * 0.5, up + cos(a) * 0.25, sin(a), cos(a)])
    if i == 10 then
      append_list(line, [0.5, -0.25, 1, 0])
    end
  end
  round_mesh(line, true)
  end_list()
  flat_mesh("ramp", [
    [[-0.5, -0.5, 0.5], [0.5, -0.5, 0.5], [0.5, 0.5, -0.5], [-0.5, 0.5, -0.5]],
    [[0.5, -0.5, -0.5], [-0.5, -0.5, -0.5], [-0.5, 0.5, -0.5], [0.5, 0.5, -0.5]],
    [[-0.5, -0.5, -0.5], [0.5, -0.5, -0.5], [0.5, -0.5, 0.5], [-0.5, -0.5, 0.5]],
    [[0.5, -0.5, 0.5], [0.5, -0.5, -0.5], [0.5, 0.5, -0.5]],
    [[-0.5, -0.5, -0.5], [-0.5, -0.5, 0.5], [-0.5, 0.5, -0.5]]])
  flat_mesh("pyramid", [
    [[-0.5, -0.5, 0.5], [0.5, -0.5, 0.5], [0, 0.5, 0]],
    [[0.5, -0.5, 0.5], [0.5, -0.5, -0.5], [0, 0.5, 0]],
    [[0.5, -0.5, -0.5], [-0.5, -0.5, -0.5], [0, 0.5, 0]],
    [[-0.5, -0.5, -0.5], [-0.5, -0.5, 0.5], [0, 0.5, 0]],
    [[-0.5, -0.5, -0.5], [0.5, -0.5, -0.5], [0.5, -0.5, 0.5], [-0.5, -0.5, 0.5]]])
  # a ring lying flat: 0.5 outside, the tube is 0.12 thick
  new_shape("ring")
  var faces = []
  begin_shape(QUADS)
  for i in range(0, 32) then
    for j in range(0, 12) then
      var face = []
      for c in [[0, 0], [0, 1], [1, 1], [1, 0]] then
        var a = (i + c[0]) * PI / 16
        var b = (j + c[1]) * PI / 6
        normal(cos(a) * cos(b), sin(b), sin(a) * cos(b))
        var q = [cos(a) * (0.38 + 0.12 * cos(b)), sin(b) * 0.12, sin(a) * (0.38 + 0.12 * cos(b))]
        vertex(q[0], q[1], q[2])
        append_list(face, q)
      end
      append_list(faces, face)
    end
  end
  end_shape()
  end_list()
  remember_triangles("ring", faces)
end
fn make_sheet() then             # a flat square of many triangles, for materials that move it. Only made when something uses it
  var n = 48
  var faces = []
  for i in range(0, n) then
    for j in range(0, n) then
      var a = i / (n + 0.0) - 0.5
      var b = j / (n + 0.0) - 0.5
      var e = 1.0 / n
      append_list(faces, [[a, 0.0, b + e], [a + e, 0.0, b + e], [a + e, 0.0, b], [a, 0.0, b]])
    end
  end
  flat_mesh("sheet", faces)
end
fn flat_mesh(name, faces) then
  new_shape(name)
  begin_shape(4)
  for f in faces then
    var a = f[0]
    var b = f[1]
    var c = f[2]
    var u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]
    var w = [c[0] - a[0], c[1] - a[1], c[2] - a[2]]
    var n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]]
    var long = (n[0] ^ 2 + n[1] ^ 2 + n[2] ^ 2) ^ 0.5
    normal(n[0] / long, n[1] / long, n[2] / long)
    for i in range(1, len_of(f) - 1) then
      for q in [f[0], f[i], f[i + 1]] then
        vertex(q[0], q[1], q[2])
      end
    end
  end
  end_shape()
  end_list()
  remember_triangles(name, faces)
end
var triangle_sets = []           # [name, [[corner, corner, corner], ...]] for the Mesh Collider
fn remember_triangles(name, faces) then
  var out = []
  for f in faces then
    for i in range(1, len_of(f) - 1) then
      append_list(out, [f[0], f[i], f[i + 1]])
    end
  end
  append_list(triangle_sets, [name, out])
end
fn triangles_of(shape) then
  model_of(shape)
  for s in triangle_sets then
    if s[0] == shape then
      return s[1]
    end
  end
  if ends_with(shape, ".mesh") and exists(asset_file("models", shape)) then
    append_list(triangle_sets, [shape, mesh_triangles(shape)])
    return triangle_sets[len_of(triangle_sets) - 1][1]
  end
  return []
end
# Reads a 3D model (.obj) and shrinks or grows it to fit the unit cube.
fn load_model(name) then
  var points = []
  var normals = []
  var lo = [1000000.0, 1000000.0, 1000000.0]
  var hi = [-1000000.0, -1000000.0, -1000000.0]
  var faces = []
  for line in split_string(read_text(asset_file("models", name)), "\n") then
    var p = []
    for w in split_string(trim(line), " ") then
      if w != "" then
        append_list(p, w)
      end
    end
    if len_of(p) > 3 then
      if p[0] == "v" then
        var v = [to_float(p[1]), to_float(p[2]), to_float(p[3])]
        append_list(points, v)
        for k in [0, 1, 2] then
          lo[k] = clamp(v[k], -1000000.0, lo[k])
          hi[k] = clamp(v[k], hi[k], 1000000.0)
        end
      elif p[0] == "vn" then
        append_list(normals, [to_float(p[1]), to_float(p[2]), to_float(p[3])])
      elif p[0] == "f" then
        append_list(faces, p)
      end
    end
    breathe()
  end
  var big = 0.000001
  for k in [0, 1, 2] then
    big = clamp(hi[k] - lo[k], big, 1000000.0)
  end
  var solid = []
  var parts = []                 # lists with a part of the triangles each, when the game goes on meanwhile
  var m = null
  if pause_at > 0 then
    append_list(parts, new_list())
  else
    m = new_shape(name)
  end
  begin_shape(4)
  for f in faces then
    if m == null and len_of(solid) >= len_of(parts) * 150 then
      end_shape()
      end_list()
      breathe()
      append_list(parts, new_list())
      begin_shape(4)
    end
    var corners = []
    for w in range(1, len_of(f)) then
      var part = split_string(f[w], "/")
      var at = to_int(part[0]) - 1
      if at < 0 then
        at = at + 1 + len_of(points)
      end
      var n = null
      if len_of(part) > 2 then
        var ni = to_int(part[2]) - 1
        if ni < 0 then
          ni = ni + 1 + len_of(normals)
        end
        n = normals[ni]
      end
      append_list(corners, [points[at], n])
    end
    for i in range(1, len_of(corners) - 1) then
      var tri = [corners[0], corners[i], corners[i + 1]]
      var a = tri[0][0]
      var b = tri[1][0]
      var c = tri[2][0]
      var u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]
      var w2 = [c[0] - a[0], c[1] - a[1], c[2] - a[2]]
      normal(u[1] * w2[2] - u[2] * w2[1], u[2] * w2[0] - u[0] * w2[2], u[0] * w2[1] - u[1] * w2[0])
      var kept = []
      for q in tri then
        if q[1] != null then
          normal(q[1][0], q[1][1], q[1][2])
        end
        var at3 = [(q[0][0] - (lo[0] + hi[0]) / 2) / big, (q[0][1] - (lo[1] + hi[1]) / 2) / big, (q[0][2] - (lo[2] + hi[2]) / 2) / big]
        vertex(at3[0], at3[1], at3[2])
        append_list(kept, at3)
      end
      append_list(solid, kept)
    end
  end
  end_shape()
  if m == null then
    end_list()
    m = new_shape(name)
    for p in parts then
      draw_list(p)
    end
  end
  end_list()
  m.tris = len_of(solid)
  append_list(triangle_sets, [name, solid])
end
# ---- drawing ----
var scene_prog = 0
var shadow_prog = 0
var u_scene = []
var u_shadow = []
var u_pics = 0
var u_blend = 0
var u_blend2 = 0
var u_tan = 0
var u_spot = []
var shadow_fb = 0
var shadow_tex = 0
var CASCADES = 1                 # shadow pictures of the sun: near, middle, far
var spot_fb = 0
var spot_tex = 0
var SHADOW_SIZE = 2048
var REACH = 34.0                 # how far around the camera shadows are drawn
var HALF_TAN = 0.6
var scene_time = 0.0             # moves water and dust
var VIEW_TAN = 0.6               # how wide the editor looks; cameras have their own
var MAX_LIGHTS = 8               # these come from the project settings, see apply_graphics()
var VIEW_FAR = 0
var SUN_SHADOWS = 1
var LAMP_SHADOWS = 1
var SHADOW_SOFT = 1.0
var BLOOM_ON = 1
var BLOOM_TIMES = 1.0
var DUST_ON = 1
var EFFECTS_ON = 1
var LOOK = null                  # [brightness, contrast, colour, tint, corners, grain, fringe], null when nothing is changed
# Settings the shaders read under their own names: a new one only needs its line in settings.arc and its use there.
var POST_NAMES = ["picture_gamma", "warmth", "hue_turn", "vibrance", "lift", "dark_tint", "light_tint", "sepia", "negative", "two_inks", "ink_dark", "ink_light", "color_steps", "corner_color", "corner_size", "grain_size", "sharpen", "soft_focus", "miniature", "miniature_at", "speed_blur", "mosaic", "drawn_lines", "line_ink", "halftone", "halftone_size", "dither", "scanlines", "scan_count", "scan_roll", "tube_dots", "tube_curve", "lens_bulge", "underwater", "underwater_speed", "interference", "film_flicker", "film_dirt", "night_vision", "cinema_bars", "mirror_x"]
var LIGHT_NAMES = ["tone_curve", "exposure", "sun_color", "shadow_dark", "glow_times", "shine_times", "mirror_times", "cartoon", "edge_light", "edge_color", "fog_from", "fog_most", "fog_ground", "fog_height", "fog_own", "fog_color", "sky_deep", "sun_size", "sun_halo", "stars", "clouds", "cloud_size", "cloud_speed", "snow", "wet", "moss", "pattern_size", "pattern_strong", "one_color", "water_speed", "water_waves", "water_clear", "glass_clear", "shading", "shadow_kind", "bounce_glow", "gi_guard", "ao_direct", "air_light", "air_sun", "air_lamps", "air_color", "air_forward", "air_far", "air_steps", "air_height", "air_uneven", "air_flow", "air_scale"]
var post_sent = 0                # the shaders keep their values: they are only sent after a change
var light_sent = 0
fn send_settings(prog, names) then
  for name in names then
    var s = setting_named(name)
    if s.kind == "color" then
      var c = as_value(s)
      set3(uniform(prog, name), c[0], c[1], c[2])
    elif s.kind == "choice" then
      set1(uniform(prog, name), index_in(s.options, s.now))
    else
      set1(uniform(prog, name), as_value(s))
    end
  end
  return 1
end
var SUN_TIMES = 1.0
var AMBIENT_TIMES = 1.0
var LAMP_TIMES = 1.0
var LAMP_REACH = 1.0
var FOG_TIMES = 1.0
var FOG_FROM = 0.0
var FOG_FULL = 1
var TINY_OUT = 0.0
var SHADOW_EVERY = 1
var SHADOW_TURNS = false
var DEPTH_FIRST = false
var sun_kept = null              # where the shadow picture was made from, for Renew Shadows Every
var sun_age = 0
var sun_turn = 1                 # which of the far shadow pictures waited last, for Far Shadows in Turn
var LOOK_ALL = 0                 # the Scene view may show the filters too
var u_soft = 0
var u_traits = 0
fn apply_graphics() then
  MAX_LIGHTS = setting("max_lights")
  VIEW_FAR = setting("view_far")
  SUN_SHADOWS = setting("sun_shadows")
  LAMP_SHADOWS = setting("lamp_shadows")
  SHADOW_SOFT = setting("shadow_soft")
  LAND_GRASS_ON = setting("land_grass")
  LAND_GRASS_FAR = setting("land_grass_far")
  LAND_WIND = setting("land_wind")
  LAND_BOARDS = setting("tree_far")
  REACH = clamp(setting("shadow_reach"), 2.0, 500.0)
  BLOOM_ON = setting("bloom_on")
  BLOOM_TIMES = setting("bloom_times")
  DUST_ON = setting("dust_on")
  EFFECTS_ON = setting("effects_on")
  LOOK = [setting("brightness"), setting("contrast"), setting("saturation"), setting("tint"), setting("corners"), setting("grain"), setting("fringe")]
  SUN_TIMES = setting("sun_times")
  AMBIENT_TIMES = setting("ambient_times")
  LAMP_TIMES = setting("lamp_times")
  LAMP_REACH = setting("lamp_reach")
  FOG_TIMES = setting("fog_times")
  FOG_FROM = setting("fog_from")
  FOG_FULL = setting("fog_most") > 0.99
  TINY_OUT = setting("tiny_out") / 1000
  DEPTH_FIRST = setting("depth_first")
  SHADOW_TURNS = setting("shadow_turns")
  LOD_AUTO = setting("lod_auto")
  OCCLUSION = setting("occlusion")
  DECAL_MOST = clamp(setting("decals_max"), 0, 5000)
  HALF_TAN = 0.6 * setting("eye_times")
  BLOOM_FROM = setting("bloom_from")
  BLOOM_WIDE = setting("bloom_wide")
  BLOOM_TINT = setting("bloom_tint")
  DUST_ON = DUST_ON * setting("beam_times")
  AIR_LIGHT = setting("air_light")
  AO_STRONG = setting("ao_strong")
  AO_REACH = setting("ao_reach")
  LAMP_RENEW = to_int(setting("lamp_renew"))
  GI_STRONG = setting("gi_strong")
  GI_SPEED = setting("gi_speed")
  sky_key = ""
  modern_apply()
  if setting("gi_mode") != GI_MODE then
    GI_MODE = setting("gi_mode")
    if light_scene != "" then
      load_light(light_scene)
    end
  end
  post_sent = 0
  light_sent = 0
  sun_kept = null
  var plain = true
  for name in with_all(["brightness", "contrast", "saturation", "tint", "corners", "grain", "fringe"], POST_NAMES) then
    if setting_named(name).now != setting_named(name).usual then
      plain = false
    end
  end
  if plain then
    LOOK = null
  end
  var size = to_int(setting("shadow_size"))
  var parts = to_int(setting("sun_parts"))
  var grid = to_int(to_int(setting("lamp_pictures")) ^ 0.5 + 0.5)
  if size != SHADOW_SIZE or parts != CASCADES or grid != LAMP_GRID then
    SHADOW_SIZE = size
    CASCADES = parts
    LAMP_GRID = grid
    lamp_size = clamp(size * grid, size, clamp(size, 4096, 8192))
    lamp_homes = []
    if shadow_tex > 0 then
      gl_i("glActiveTexture", 33984)
      tex_image(shadow_tex, 33190, size * parts, size, 6402, 5126, null)
      tex_image(spot_tex, 33190, lamp_size, lamp_size, 6402, 5126, null)
    end
  end
  ANISO = to_int(setting("anisotropic"))
  SMOOTH_PICS = setting("smooth_pics")
  if len_of(pic_facts) > 0 then
    gl_i("glActiveTexture", 33984)
    for f in pic_facts then
      picture_params(f)
    end
  end
end
var beam = 0.0                   # how well the light of the shadow-casting lamp shows in the air

fn make_shadow_map(w, h) then    # [framebuffer, texture]
  var tex = gen("glGenTextures")
  gl_ii("glBindTexture", 3553, tex)
  tex_image(tex, 33190, w, h, 6402, 5126, null)
  tex_filter(9729, 9729)
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 34892, 34894])       # let the card compare depths
  var fb = gen("glGenFramebuffers")
  gl_ii("glBindFramebuffer", 36160, fb)
  attach_texture(36096, tex)
  gl_i("glDrawBuffer", 0)
  gl_ii("glBindFramebuffer", 36160, 0)
  return [fb, tex]
end
fn setup_scene_drawing() then
  gl_i("glEnable", 32925)
  MODERN = modern_wanted()
  scene_prog = make_program(ROOT + "/shaders/scene.vert", ROOT + "/shaders/scene.frag")
  shadow_prog = make_program(ROOT + "/shaders/shadow.vert", ROOT + "/shaders/shadow.frag")
  scene_places()
  var map = make_shadow_map(SHADOW_SIZE * CASCADES, SHADOW_SIZE)
  shadow_fb = map[0]
  shadow_tex = map[1]
  map = make_shadow_map(lamp_size, lamp_size)
  spot_fb = map[0]
  spot_tex = map[1]
  setup_light()
  shadow_units(shadow_tex, spot_tex)
  gl_i("glActiveTexture", 33984)
  make_meshes()
end
fn scene_places() then           # where the two programs keep their values; again after material.arc has made new ones
  u_scene = []
  u_shadow = []
  u_spot = []
  for name in ["uSunDir", "uSunRight", "uSunUp", "uCenter", "uReach"] then
    append_list(u_scene, uniform(scene_prog, name))
    append_list(u_shadow, uniform(shadow_prog, name))
  end
  for name in ["uEye", "uSky", "uSun", "uAmbient", "uFog", "uTime"] then
    append_list(u_scene, uniform(scene_prog, name))
  end
  for name in ["uSpot", "uBeam"] then
    append_list(u_spot, uniform(scene_prog, name))
  end
  u_pics = uniform(scene_prog, "uPics")
  u_soft = uniform(scene_prog, "uSoft")
  u_traits = uniform(scene_prog, "uTraits")
  u_blend = uniform(scene_prog, "uBlend")
  u_blend2 = uniform(shadow_prog, "uBlend")
  u_tan = uniform(shadow_prog, "uTan")
  use_program(shadow_prog)
  set1(u_blend2, -1)
  use_program(scene_prog)
  set1(u_blend, -1)
  var unit = 1
  for name in ["uShadow", "uSpotShadow", "uPic", "uBump", "uKind"] then
    gl_ii("glUniform1i", uniform(scene_prog, name), unit)
    unit = unit + 1
  end
  bone_places()
  light_places()
  crowd_uniforms = []
  use_program(shadow_prog)
  crowd_u()
  use_program(scene_prog)
  crowd_u()
  hdr_places()
end

fn place_thing(t) then
  translate(t.x, t.y, t.z)
  if t.ry != 0 then
    rotate(t.ry, 0, 1, 0)
  end
  if t.rx != 0 then
    rotate(t.rx, 1, 0, 0)
  end
  if t.rz != 0 then
    rotate(t.rz, 0, 0, 1)
  end
end
fn look_number(name) then
  for i in range(0, len_of(LOOKS)) then
    if LOOKS[i] == name then
      return i
    end
  end
  return 0
end
fn has_mesh(t) then
  return t.shape != "empty" and not is_marker(t)
end
# Works out once what a thing looks like, and again only when its mesh or material changes.
fn dress(t) then
  t.shape_was = t.shape
  t.look_was = t.look
  if t.slot >= 0 then
    append_list(crowd_redo, t)
  end
  t.lod = 0
  t.model = null
  unbake(t)
  if has_mesh(t) then
    t.model = model_of(t.shape)
  end
  t.look_n = look_number(t.look)
  t.pic = 0
  t.mat = null
  t.sheer = false
  if t.model != null then
    if t.model.land != null then
      t.look_n = 97
      return 0
    end
  end
  if find_in(t.look, ".mat") > 0 then
    dress_graph(t)
  elif t.look_n == 0 and t.look != "plain" then
    t.pic = picture_named(asset_file("textures", t.look))
  end
end
var pics_now = -1                # what the card is set to, so nothing is sent twice
var pic_now = 0
fn use_pictures(mode, m, pic) then
  if mode != pics_now then
    set1(u_pics, mode)
    pics_now = mode
  end
  if pic != pic_now and mode > 0 then
    pic_now = pic
    bind_texture(3, pic)
    if mode == 1 then
      bind_texture(4, m.bump)
      bind_texture(5, m.kind)
      set3(u_traits, m.traits[0], m.traits[1], m.traits[2])
    elif mode == 2 then
      var f = facts_of(pic)
      set3(u_traits, f[4], f[5], f[6])
      set1(hdr_u[3], f[7])
    end
  end
end
fn draw_one(t) then
  if t.shape != t.shape_was or t.look != t.look_was then
    dress(t)
  end
  draw_seen([t])
end
var drawn = 0                    # how many things and triangles the last picture took
var drawn_tris = 0
# The second half of drawing: puts a list of things on the picture, with colours.
fn draw_seen(list) then
  for t in list then
    var m = t.model
    var mode = 0
    var pic = t.pic
    if pic != 0 then
      mode = 2
    elif m.pic != 0 then
      mode = m.mode
      pic = m.pic
    end
    if mode != pics_now or pic != pic_now then
      use_pictures(mode, m, pic)
    end
    if t.mat != null then
      use_graph(t)
    end
    if m.skins == null then
      draw_shape(t, m, u_blend)
    else
      draw_skins(t, m)
    end
    drawn_tris = drawn_tris + m.tris
  end
  drawn = drawn + len_of(list)
end
# What has not changed for a while is kept as one ready command on the graphics card.
var draw_turn = 0                # counts pictures: a thing in several passes is only compared once
fn draw_shape(t, m, blend) then
  if m.land != null then
    draw_land(t, m, true)
    return 0
  end
  if t.key_turn == draw_turn and t.baked > 0 then
    c_run(calllist_f, SIG_I, [t.baked])
    return 0
  end
  t.key_turn = draw_turn
  var key = t.x * 1.13 + t.y * 2.37 + t.z * 3.71 + t.rx * 0.417 + t.ry * 0.733 + t.rz * 0.911 + t.sx * 5.19 + t.sy * 6.83 + t.sz * 7.57 + t.r * 8.09 + t.g * 9.31 + t.b * 10.7 + t.glow * 11.9
  if key == t.key then
    if t.baked > 0 then
      c_run(calllist_f, SIG_I, [t.baked])
      return 0
    end
    t.still = t.still + 1
    if t.still == 12 and t.pose == null then
      if len_of(spare_lists) > 0 then
        t.baked = spare_lists[len_of(spare_lists) - 1]
        pop_list(spare_lists)
      else
        t.baked = next_list
        next_list = next_list + 1
      end
      gl_ii("glNewList", t.baked, 4865)
      draw_fresh(t, m, blend)
      end_list()
      return 0
    end
  else
    t.key = key
    unbake(t)
  end
  draw_fresh(t, m, blend)
end
var spare_lists = []
fn unbake(t) then
  t.still = 0
  if t.baked > 0 then
    append_list(spare_lists, t.baked)
    t.baked = 0
  end
end
fn draw_fresh(t, m, blend) then
  if m.land != null then
    draw_land(t, m, false)
    return 0
  end
  c_run(push_f, SIG_V, NONE)
  c_run(color_f, SIG_FFF, [t.r, t.g, t.b])
  c_run(texcoord_f, SIG_FF, [t.glow, t.look_n])
  c_run(translate_f, SIG_FFF, [t.x, t.y, t.z])
  if t.ry != 0 then
    c_run(rotate_f, SIG_FFFF, [t.ry, 0, 1, 0])
  end
  if t.rx != 0 then
    c_run(rotate_f, SIG_FFFF, [t.rx, 1, 0, 0])
  end
  if t.rz != 0 then
    c_run(rotate_f, SIG_FFFF, [t.rz, 0, 0, 1])
  end
  c_run(scale_f, SIG_FFF, [t.sx, t.sy, t.sz])
  if m.kit != null then
    kit_corners(t, m, m.list)
  elif t.pose == null or m.poses == 1 then
    c_run(calllist_f, SIG_I, [m.list])
  else
    var p = t.pose
    if len_of(p) > 3 then               # a piece of a figure, see ragdoll.arc
      var q = p[3]
      translate(q[0], q[1], q[2])
      rotate(q[4], 0, 1, 0)
      rotate(q[3], 1, 0, 0)
      rotate(q[5], 0, 0, 1)
      scale(q[6], q[7], q[8])
    end
    point_at_pose(m, clamp(p[0], 0, m.poses - 1), clamp(p[1], 0, m.poses - 1))
    set1(blend, p[2])
    scale(1 / 65534.0, 1 / 65534.0, 1 / 65534.0)
    c_run(elements_f, SIG_IIII, [4, m.tris * 3, 5125, 0])
    set1(blend, -1)
    end_pose()
  end
  c_run(pop_f, SIG_V, NONE)
end
# Everything a lamp or camera at this place can see. m: its directions, wide and high: how far the view opens
# per metre, or 0 for the sun, whose light does not spread. far: where it ends.
var seen_least = 0.0             # smaller than this part of its distance: too small to see
fn seen_from_here(x, y, z, m, wide, high, far) then
  var out = []
  land_see = ["view", m, x, y, z, wide, high, far]
  var rx = m[0][0]
  var ry = m[0][1]
  var rz = m[0][2]
  var ux = m[1][0]
  var uy = m[1][1]
  var uz = m[1][2]
  var bx = m[2][0]
  var by = m[2][1]
  var bz = m[2][2]
  var kw = (1 + wide * wide) ^ 0.5
  var kh = (1 + high * high) ^ 0.5
  for t in [things, crowd_rest][crowd_now] then
    if t.visible and t.on then
      if t.shape != t.shape_was or t.look != t.look_was then
        dress(t)
      end
      if t.model != null then
        var a = t.sx
        var b = t.sy
        var c = t.sz
        var r = (a * a + b * b + c * c) ^ 0.5 * 0.5
        a = t.x - x
        b = t.y - y
        c = t.z - z
        var deep = 0 - a * bx - b * by - c * bz
        if deep > 0 - r and deep < far + r and r > deep * seen_least then
          var side = a * rx + b * ry + c * rz
          if side < 0 then
            side = 0 - side
          end
          if side < deep * wide + r * kw then
            side = a * ux + b * uy + c * uz
            if side < 0 then
              side = 0 - side
            end
            if side < deep * high + r * kh then
              append_list(out, t)
            end
          end
        end
      end
    end
  end
  return out
end
# The same for the sun: a box with sides of 2 * reach around the middle. tall: also what is far above it.
fn lit_by_sun(c, m, reach, tall) then
  var out = []
  land_see = ["sun", m, c[0], c[1], c[2], reach, tall]
  var ax = m[0][0]
  var ay = m[0][1]
  var az = m[0][2]
  var bx = m[1][0]
  var by = m[1][1]
  var bz = m[1][2]
  var cx = m[2][0]
  var cy = m[2][1]
  var cz = m[2][2]
  var a = ax * c[0] + ay * c[1] + az * c[2]
  var b = bx * c[0] + by * c[1] + bz * c[2]
  var d = cx * c[0] + cy * c[1] + cz * c[2]
  for t in [things, crowd_rest][crowd_now] then
    if t.visible and t.on then
      if t.shape != t.shape_was or t.look != t.look_was then
        dress(t)
      end
      if t.model != null and t.look_n != 12 and not t.sheer and t.casts then
        var x = t.sx
        var y = t.sy
        var z = t.sz
        var r = (x * x + y * y + z * z) ^ 0.5 * 0.5 + reach
        x = t.x
        y = t.y
        z = t.z
        var far = ax * x + ay * y + az * z - a
        if far < r and far > -r then
          far = bx * x + by * y + bz * z - b
          if far < r and far > -r then
            far = cx * x + cy * y + cz * z - d
            if far < r + tall and far > -r then
              append_list(out, t)
            end
          end
        end
      end
    end
  end
  return out
end
var wireframe = false
# The nearest lamps whose light can be seen. Those that are only baked are already in the probes.
fn choose_lights(x, y, z, m, wide, high, cam) then
  var all = []
  for t in [things, crowd_lamps][crowd_now] then
    if (t.shape == "light" or t.shape == "spot") and t.visible and t.on and t.sx > 0 then
      var far = clamp(t.sy * LAMP_REACH, 0.05, 100) * 4.6
      if t.shape == "spot" then
        far = far * 1.9
      end
      var a = t.x - cam.x
      var b = t.y - cam.y
      var c = t.z - cam.z
      var deep = 0 - a * m[2][0] - b * m[2][1] - c * m[2][2]
      if deep > 0 - far and (world.fog * FOG_TIMES == 0 or not FOG_FULL or deep - far - FOG_FROM - flat_back < 2.8 / (world.fog * FOG_TIMES + 0.000001)) then
        if abs(a * m[0][0] + b * m[0][1] + c * m[0][2]) < deep * wide + far * (1 + wide * wide) ^ 0.5 then
          var l = lamp_of(t)
          l.far = far
          l.near = (t.x - x) ^ 2 + (t.y - y) ^ 2 + (t.z - z) ^ 2
          if l.mode != "baked" or not probes_on() then
            append_list(all, l)
          end
        end
      end
    end
  end
  return nearest_lamps(all, MAX_LIGHTS)
end
fn probes_on() then
  if gi == null or not gi_show or GI_MODE != "baked" then
    return false
  end
  return gi.ready
end
# One shadow picture of the sun. tall: things far above the box still throw their shadow into it.
fn draw_sun_shadow(fb, x, size, sun, c, reach, tall) then
  set_sun(u_shadow, sun, c)
  set1(u_shadow[4], reach)
  set1(u_tan, 0)
  gl_ii("glBindFramebuffer", 36160, fb)
  call(gl, "glViewport", [V, I, I, I, I], [x, 0, size, size])
  call(gl, "glScissor", [V, I, I, I, I], [x, 0, size, size])
  gl_i("glEnable", 3089)
  if tall then
    gl_i("glEnable", 34383)
  end
  gl_i("glClear", 256)
  for t in lit_by_sun(c, sun, reach, tall * 300) then
    if t.mat != null then
      use_graph(t)
    end
    draw_shape(t, t.model, u_blend2)
    drawn = drawn + 1
  end
  if crowd_now then
    crowd_draw(2, 1000000000.0, 0, null)
  end
  gl_i("glDisable", 34383)
  gl_i("glDisable", 3089)
end
fn send_sky() then
  set3(u_scene[6], world.r ^ 2.2, world.g ^ 2.2, world.b ^ 2.2)
  set1(u_scene[7], world.sun * SUN_TIMES)
  set1(u_scene[8], world.ambient * AMBIENT_TIMES)
  set1(u_scene[10], scene_time)
end
fn cone_of(l) then               # half the angle of a spot light, in degrees
  return clamp(l.sz, 0.05, 1.9) * 45
end
# Draws the scene seen from cam (anything with x y z rx ry rz) into a rectangle of the window, in pixels.
fn draw_most(list, cam) then
  if OCCLUSION and not wireframe then
    draw_unhidden(list, cam)
  else
    draw_seen(list)
  end
end
fn draw_scene(cam, vx, vy, vw, vh) then
  graph_ready()
  draw_turn = draw_turn + 1
  bones_ready()
  if len_of(tiles_stale) > 0 then
    draw_stale_tiles()
  end
  var m = axes(cam.rx, cam.ry, cam.rz)
  var sun = axes(-world.sun_height, world.sun_turn, 0)
  var open = VIEW_TAN
  if cam.shape == "camera" then
    open = HALF_TAN * cam.sx
  end
  var asked = cam
  var eye = cam                  # chooses what is seen. Without perspective it stands far away, see flat.arc
  var flat = null
  flat_now = is_flat(cam)
  flat_back = 0.0
  if flat_now then
    flat = flat_eyes(cam)
    cam = flat[0]
    eye = flat[1]
    open = flat[2]
    flat_back = FLAT_FAR
  end
  var wide = open * vw / (vh + 0.0)
  land_eye = [cam.x, cam.y, cam.z]
  lod_choose(eye, open)
  crowd_update(eye, open)
  # The sun has up to three shadow pictures, the nearest one the sharpest. They move in whole pixels, or the edges would shimmer.
  var reaches = [REACH, REACH, REACH]
  if CASCADES == 2 then
    reaches[0] = REACH * 0.25
  elif CASCADES == 3 then
    reaches = [REACH * 0.13, REACH * 0.38, REACH]
  end
  var c = []
  for reach in reaches then
    var grain = reach * 2 / SHADOW_SIZE
    var p = [cam.x - m[2][0] * reach * 0.55, cam.y - m[2][1] * reach * 0.55, cam.z - m[2][2] * reach * 0.55]
    var a = round_to(dot(p, sun[0]), grain)
    var b = round_to(dot(p, sun[1]), grain)
    var d = dot(p, sun[2])
    append_list(c, [sun[0][0] * a + sun[1][0] * b + sun[2][0] * d, sun[0][1] * a + sun[1][1] * b + sun[2][1] * d, sun[0][2] * a + sun[1][2] * b + sun[2][2] * d])
  end
  gl_i("glEnable", 2929)
  gl_i("glDisable", 3042)
  gl_i("glDisable", 3089)
  drawn = 0
  drawn_tris = 0
  drawn_not = 0
  var near = REACH * 0.55
  if world.sun == 0 then         # without a sun the lamps right here matter most
    near = 4.0
  end
  var fog = world.fog * FOG_TIMES
  var lights = choose_lights(cam.x - m[2][0] * near, cam.y - m[2][1] * near, cam.z - m[2][2] * near, m, wide, open, eye)
  # shadows of the sun
  use_program(shadow_prog)
  graph_shadows(cam)
  matrix_mode(5888)
  sun_age = sun_age + 1
  if SHADOW_EVERY > 1 and sun_kept != null and sun_age < SHADOW_EVERY then
    c = sun_kept[0]
    sun = sun_kept[1]
  elif world.sun > 0 and SUN_SHADOWS then
    sun_age = 0
    var wait = -1                # which of the far ones stays as it is
    if SHADOW_TURNS and CASCADES > 1 and sun_kept != null then
      if dot(sun_kept[1][2], sun[2]) > 0.9999999 and sun_kept[2] == REACH then
        sun_turn = 3 - sun_turn
        wait = sun_turn
        c[wait] = sun_kept[0][wait]
      end
    end
    sun_kept = [c, sun, REACH]
    for i in range(0, CASCADES) then
      if i != wait then
        draw_sun_shadow(shadow_fb, i * SHADOW_SIZE, SHADOW_SIZE, sun, c[i], reaches[i], CASCADES > 1)
      end
    end
  end
  # shadows of lamps
  if LAMP_SHADOWS then
    give_squares(lights)
    gl_ii("glBindFramebuffer", 36160, spot_fb)
    draw_lamp_shadows(lights, false)
  end
  var spot = -1                  # the lamp whose beam a script may show
  for i in range(0, len_of(lights)) then
    if spot < 0 and lights[i].t.shape == "spot" and lights[i].tile >= 0 then
      spot = i
    end
  end
  use_program(scene_prog)
  if light_sent == 0 then
    light_sent = send_settings(scene_prog, LIGHT_NAMES)
  end
  set_sun(u_scene, sun, c[0])
  set1(at_u("uCascades"), CASCADES * SUN_SHADOWS)
  for i in [0, 1, 2] then
    set_v(LIGHT_U[i], c[i])
  end
  set_v(at_u("uReaches"), reaches)
  set1(at_u("uGrid"), LAMP_GRID)
  set3(u_soft, SHADOW_SOFT / SHADOW_SIZE, SHADOW_SOFT * 0.0011 * [1.0, 2.2][LAMP_GRID > 1], 1.0 / lamp_size)
  send_sky()
  set1(u_scene[9], fog)
  set1(u_spot[0], spot)
  set1(u_spot[1], beam * DUST_ON)
  send_lamps(lights, false)
  set3(at_u("uCorners"), 0, 0, 0)
  if GI_MODE == "realtime" and gi_show and not wireframe then
    live_step(lights)
  end
  send_probes(gi, gi_show and GI_MODE != "off")
  var sheet = null
  if (AO_STRONG > 0 or AIR_LIGHT > 0) and not wireframe and not flat_now then
    sheet = sheet_for(vw, vh, cam.shape == "camera")
    if sheet.cam != null and AO_STRONG > 0 then
      var o = sheet.cam
      bind_texture(9, sheet.small[1])
      gl_i("glActiveTexture", 33984)
      set3(at_u("uCorners"), AO_STRONG, o[2], o[3])
      set_v(at_u("uOldEye"), o[0])
      set_v(at_u("uOldRight"), o[1][0])
      set_v(at_u("uOldUp"), o[1][1])
      set_v(at_u("uOldBack"), o[1][2])
    end
  end
  var at = [vx, vy]
  var hdr = null                 # with Graphics: Modern the picture first goes into a target of its own
  if MODERN != "classic" then
    hdr = hdr_begin(cam, m, wide, open, sun, vw, vh)
  end
  if hdr != null then
    vx = 0
    vy = 0
  end
  gl_ii("glBindFramebuffer", 36160, SCREEN_FB)
  call(gl, "glViewport", [V, I, I, I, I], [vx, vy, vw, vh])
  gl_i("glEnable", 3089)
  call(gl, "glScissor", [V, I, I, I, I], [vx, vy, vw, vh])
  gl_i("glClear", 256)
  matrix_mode(5889)
  var t0 = open * DEEP_NEAR
  if flat_now then
    flat_projection(open * FLAT_FAR, wide * FLAT_FAR, flat[3])
  else
    call(gl, "glFrustum", [V, D, D, D, D, D, D], [0 - wide * DEEP_NEAR, wide * DEEP_NEAR, 0 - t0, t0, DEEP_NEAR, DEEP_FAR])
  end
  rotate(-cam.rz, 0, 0, 1)
  rotate(-cam.rx, 1, 0, 0)
  rotate(-cam.ry, 0, 1, 0)
  translate(-cam.x, -cam.y, -cam.z)
  matrix_mode(5888)
  set3(u_scene[5], cam.x, cam.y, cam.z)
  pics_now = -1
  pic_now = 0
  # the sky is a ball around the camera, drawn without depth
  gl_i("glDepthMask", 0)
  set1(u_pics, 0)
  push()
  translate(cam.x, cam.y, cam.z)
  scale(200, 200, 200)
  material(0, 99)
  if flat_now and MODERN != "classic" then       # behind a flat scene lies the plain sky, no haze and no bright sun
    set1(hdr_u[0], -1)
    draw_list(mesh_for("ball"))
    set1(hdr_u[0], 0)
  else
    draw_list(mesh_for("ball"))
  end
  pop()
  gl_i("glDepthMask", 1)
  if wireframe then
    gl_ii("glPolygonMode", 1032, 6913)
  end
  var far = DEEP_FAR
  if fog > 0.004 and FOG_FULL then      # nothing can be told apart from the fog further away
    far = 2.6 / fog + FOG_FROM
  end
  if VIEW_FAR > 0 and VIEW_FAR < far then
    far = VIEW_FAR
  end
  var solid = []
  var glassy = []
  seen_least = TINY_OUT * open
  var seen = seen_from_here(eye.x, eye.y, eye.z, m, wide, open, far + flat_back)
  seen_least = 0.0
  if graph_dirty and GRAPH_WAIT then       # a new material came into view: once more, now with it
    gl_ii("glPolygonMode", 1032, 6914)
    SCREEN_FB = HOME_FB
    SCREEN_MANY = HOME_MANY
    return draw_scene(asked, at[0], at[1], vw, vh)
  end
  for t in seen then
    if t.look_n == 12 or t.look_n == 10 or t.sheer then
      append_list(glassy, t)
    else
      append_list(solid, t)
    end
  end
  look_for_marks()
  var marks = len_of(decal_things) + len_of(stamps) > 0 and not wireframe and not flat_now
  if crowd_now then
    crowd_solid([2, 0][marks], TINY_OUT * open, [null, cam][OCCLUSION != 0 and not wireframe and not flat_now])
  end
  if marks then
    var still = []
    var loose = []
    for t in solid then
      if is_loose(t) then
        append_list(loose, t)
      else
        append_list(still, t)
      end
    end
    if hdr != null or (DEPTH_FIRST and not wireframe) then
      hdr_solid(still, cam)
    else
      draw_most(still, cam)
    end
    draw_decals(m, wide, open, vx, vy, vw, vh, len_of(lights), false)
    if crowd_now then
      crowd_solid(1, TINY_OUT * open, null)
    end
    draw_seen(loose)
    draw_decals(m, wide, open, vx, vy, vw, vh, len_of(lights), true)
  elif hdr != null or (DEPTH_FIRST and not wireframe) then
    hdr_solid(solid, cam)
  else
    draw_most(solid, cam)
  end
  if len_of(glassy) > 0 then
    if hdr != null then
      hdr_behind(hdr)
    end
    draw_glass(glassy, cam)
  end
  gl_ii("glPolygonMode", 1032, 6914)
  if pics_now != 0 then
    set1(u_pics, 0)
  end
  gl_i("glActiveTexture", 33984)
  if hdr == null then
    draw_flat(cam, m, [open, open * FLAT_FAR][flat_now], [wide, wide * FLAT_FAR][flat_now], vx, vy, vw, vh)
  end
  if draw_extra != null then
    draw_extra()
  end
  if not wireframe then
    draw_fx(cam, vx, vy, vw, vh)
  end
  if hdr != null then
    hdr_join(hdr)
  end
  if sheet != null then
    draw_sheets(sheet, cam, m, wide, open, vx, vy)
  end
  var mix = null                 # what Post Processing Volumes want, see post.arc
  var was = null
  if len_of(post_things) > 0 and not wireframe and (cam.shape == "camera" or LOOK_ALL) then
    mix = post_mix(cam)
  end
  if mix != null then
    was = post_on(mix, cam)
  end
  if hdr != null then            # with a bloom of its own
    vx = at[0]
    vy = at[1]
    hdr_finish(hdr, vx, vy)
    draw_flat(cam, m, open, wide, vx, vy, vw, vh)          # after the curve of the light: pictures keep their colours
  elif world.bloom * BLOOM_TIMES > 0 and BLOOM_ON and not wireframe then
    bloom(vx, vy, vw, vh)
  end
  if mix != null then
    lens(mix, cam, m, wide, open, vx, vy, vw, vh)
  end
  if effects != null or (LOOK != null and (cam.shape == "camera" or LOOK_ALL)) then
    post_effects(vx, vy, vw, vh)
  end
  if was != null then
    post_off(was)
  end
end
fn set_sun(u, m, middle) then
  set3(u[0], m[2][0], m[2][1], m[2][2])
  set3(u[1], m[0][0], m[0][1], m[0][2])
  set3(u[2], m[1][0], m[1][1], m[1][2])
  set3(u[3], middle[0], middle[1], middle[2])
  set1(u[4], REACH)
end
# Glass and water let the picture behind them through, so they come last and the farthest first.
fn draw_glass(list, cam) then
  var order = []
  for t in list then
    var far = (t.x - cam.x) ^ 2 + (t.y - cam.y) ^ 2 + (t.z - cam.z) ^ 2
    append_list(order, [far, t])
    var i = len_of(order) - 1
    while i > 0 then
      if order[i - 1][0] >= far then
        break
      end
      order[i] = order[i - 1]
      i = i - 1
    end
    order[i] = [far, t]
  end
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 770, 771)
  gl_i("glDepthMask", 0)
  for o in order then
    draw_seen([o[1]])
  end
  gl_i("glDepthMask", 1)
  gl_i("glDisable", 3042)
end
var draw_extra = null            # the game hangs its particles in here

# ---- effects on the finished picture ----
class Effects
  var corners = 0.0              # darkness in the corners
  var fringe = 0.0               # red and blue edges, like a cheap lens
  var tear = 0.0                 # the picture jumps and breaks
  var colour = 1.0               # 0 = black and white
  var contrast = 1.0
  var grain = 0.0
  var tint = null
  var cover = null               # a colour over everything
  var covered = 0.0              # and how much of it, 0 to 1
end
var effects = null               # null = the picture stays as it is
var post_prog = 0
var post_u = []
fn post_effects(vx, vy, vw, vh) then
  if post_prog == 0 then
    post_prog = make_program(ROOT + "/shaders/bloom.vert", ROOT + "/shaders/post.frag")
    for n in ["uTime", "uWide", "uLens", "uGrade", "uTint", "uFade"] then
      append_list(post_u, uniform(post_prog, n))
    end
    append_list(post_u, gen("glGenTextures"))
    append_list(post_u, uniform(post_prog, "uSize"))
  end
  gl_i("glActiveTexture", 33984)
  gl_i("glDisable", 2929)
  gl_i("glDisable", 3042)
  gl_ii("glBindTexture", 3553, post_u[6])
  copy_screen(post_u[6], 32849, vx, vy, vw, vh)
  tex_filter(9729, 9729)
  use_program(post_prog)
  if post_sent == 0 then
    post_sent = send_settings(post_prog, POST_NAMES)
  end
  set3(post_u[7], vw, vh, 0)
  var e = effects
  if e == null then
    e = Effects()
  end
  if not EFFECTS_ON then           # the colour over everything stays: games fade to black with it
    e = Effects()
    if effects != null then
      e.cover = effects.cover
      e.covered = effects.covered
    end
  end
  var l = LOOK
  if l == null then
    l = [1.0, 1.0, 1.0, [1, 1, 1], 0.0, 0.0, 0.0]
  end
  set1(post_u[0], scene_time - to_int(scene_time / 600) * 600)
  set1(post_u[1], vw / (vh + 0.0))
  set3(post_u[2], e.corners + l[4], e.fringe + l[6], clamp(e.tear, 0, 1))
  set3(post_u[3], e.colour * l[2], e.contrast * l[1], e.grain + l[5])
  var t = [1, 1, 1]
  if e.tint != null then
    t = e.tint
  end
  set3(post_u[4], t[0] * l[3][0] * l[0], t[1] * l[3][1] * l[0], t[2] * l[3][2] * l[0])
  var c = [0, 0, 0]
  if e.cover != null then
    c = e.cover
  end
  call(gl, "glUniform4f", [V, I, F, F, F, F], [post_u[5], c[0], c[1], c[2], clamp(e.covered, 0, 1)])
  screen_quad()
  gl_i("glEnable", 2929)
  gl_i("glUseProgram", 0)
end

# ---- bloom: bright spots shine over their edges ----
var bloom_prog = 0
var bloom_u = []
var bloom_tex = []
var bloom_fb = 0
var BLOOM_FROM = 0.8
var BLOOM_WIDE = 1.0
var BLOOM_TINT = [1, 1, 1]
var BLOOM_W = 480
var BLOOM_H = 270
fn setup_bloom() then
  bloom_prog = make_program(ROOT + "/shaders/bloom.vert", ROOT + "/shaders/bloom.frag")
  bloom_u = [uniform(bloom_prog, "uStep"), uniform(bloom_prog, "uMode"), uniform(bloom_prog, "uTint")]
  bloom_fb = gen("glGenFramebuffers")
  for i in range(0, 3) then
    append_list(bloom_tex, gen("glGenTextures"))
  end
  for i in range(1, 3) then
    tex_image(bloom_tex[i], 32849, BLOOM_W, BLOOM_H, 6407, 5121, null)
    tex_filter(9729, 9729)
  end
end
fn screen_quad() then
  begin_shape(QUADS)
  vertex(-1, -1, 0)
  vertex(1, -1, 0)
  vertex(1, 1, 0)
  vertex(-1, 1, 0)
  end_shape()
end
fn bloom(vx, vy, vw, vh) then
  if bloom_prog == 0 then
    setup_bloom()
  end
  gl_i("glActiveTexture", 33984)
  gl_i("glDisable", 2929)
  gl_i("glDisable", 3042)
  gl_ii("glBindTexture", 3553, bloom_tex[0])
  copy_screen(bloom_tex[0], 32849, vx, vy, vw, vh)
  tex_filter(9729, 9729)
  gl_i("glDisable", 3089)
  use_program(bloom_prog)
  bind_framebuffer(bloom_fb, BLOOM_W, BLOOM_H)
  # keep what is bright, then blur it sideways and upwards
  for pass in [[0, 1, 0.0, 0.0, 0], [1, 2, 1.0, 0.0, 1], [2, 1, 0.0, 1.0, 1], [1, 2, 2.6, 0.0, 1], [2, 1, 0.0, 2.6, 1]] then
    attach_texture(36064, bloom_tex[pass[1]])
    gl_ii("glBindTexture", 3553, bloom_tex[pass[0]])
    set3(bloom_u[0], pass[2] * BLOOM_WIDE / BLOOM_W, pass[3] * BLOOM_WIDE / BLOOM_H, BLOOM_FROM)
    set1(bloom_u[1], pass[4])
    screen_quad()
  end
  gl_ii("glBindFramebuffer", 36160, SCREEN_FB)
  call(gl, "glViewport", [V, I, I, I, I], [vx, vy, vw, vh])
  gl_i("glEnable", 3089)
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 1, 1)
  gl_ii("glBindTexture", 3553, bloom_tex[1])
  set3(bloom_u[0], 0, 0, world.bloom * BLOOM_TIMES)
  set1(bloom_u[1], 2)
  set3(bloom_u[2], BLOOM_TINT[0], BLOOM_TINT[1], BLOOM_TINT[2])
  screen_quad()
  gl_ii("glBlendFunc", 770, 771)
  gl_i("glDisable", 3042)
  gl_i("glEnable", 2929)
  gl_i("glUseProgram", 0)
end
# A small picture of a few things, in pixels of the window. Used by the project browser.
var THUMB_TURN = 32
fn draw_portrait(list, vx, vy, vw, vh) then
  land_see = null
  draw_turn = draw_turn + 1
  var lo = [100000.0, 100000.0, 100000.0]
  var hi = [-100000.0, -100000.0, -100000.0]
  for t in list then
    if has_mesh(t) then
      measure(t)
      var c = [t.x, t.y, t.z]
      var e = [t.hx, t.hy, t.hz]
      for i in [0, 1, 2] then
        lo[i] = clamp(c[i] - e[i], -100000.0, lo[i])
        hi[i] = clamp(c[i] + e[i], hi[i], 100000.0)
      end
    end
    if t.look != t.look_was then
      dress(t)
    end
  end
  graph_ready()
  if hi[0] < lo[0] then
    return 0
  end
  var size = ((hi[0] - lo[0]) ^ 2 + (hi[1] - lo[1]) ^ 2 + (hi[2] - lo[2]) ^ 2) ^ 0.5
  var m = axes(-24, THUMB_TURN, 0)
  var eye = []
  for i in [0, 1, 2] then
    append_list(eye, (lo[i] + hi[i]) / 2 + m[2][i] * size * 1.55)
  end
  call(gl, "glViewport", [V, I, I, I, I], [vx, vy, vw, vh])
  gl_i("glEnable", 2929)
  gl_i("glDisable", 3042)
  gl_i("glClear", 256)
  use_program(scene_prog)
  pics_now = -1
  pic_now = 0
  set1(u_spot[0], -1)
  set1(u_spot[1], 0)
  set3(u_scene[0], 0.45, 0.75, 0.5)
  set1(at_u("uCascades"), 0)
  set3(at_u("uCorners"), 0, 0, 0)
  send_probes(null, false)
  set3(u_scene[5], eye[0], eye[1], eye[2])
  set3(u_scene[6], 0.45, 0.5, 0.58)
  set1(u_scene[7], 0.9)
  set1(u_scene[8], 0.8)
  set1(u_scene[9], 0)
  set1(u_lamps, 0)
  matrix_mode(5889)
  var t0 = size * 0.02 * 0.36
  call(gl, "glFrustum", [V, D, D, D, D, D, D], [-t0 * vw / (vh + 0.0), t0 * vw / (vh + 0.0), -t0, t0, size * 0.02, size * 10])
  rotate(24, 1, 0, 0)
  rotate(0 - THUMB_TURN, 0, 1, 0)
  translate(-eye[0], -eye[1], -eye[2])
  matrix_mode(5888)
  for t in list then
    if has_mesh(t) then
      draw_one(t)
    end
  end
  set1(u_pics, 0)
  gl_i("glActiveTexture", 33984)
end

# A picture on the flat screen.
fn image_2d(tex, x, y, w, h, c) then
  gl_i("glEnable", 3553)
  gl_ii("glBindTexture", 3553, tex)
  ink(c, 1)
  begin_shape(QUADS)
  for q in [[0, 0], [1, 0], [1, 1], [0, 1]] then
    c_run(texcoord_f, SIG_FF, [q[0], q[1]])
    vertex(x + q[0] * w, y + q[1] * h, 0)
  end
  end_shape()
  gl_i("glDisable", 3553)
end
