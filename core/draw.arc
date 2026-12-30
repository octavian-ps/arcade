# Drawing: the window, shaders, simple shapes and the lettering.
import "./clib.arc"

fn glf(name) then
  var f = __dl_sym(gl, name)
  if f == null then
    RuntimeError("Missing OpenGL function: " + name)
  end
  return f
end

var vertex_f = glf("glVertex3f")
var normal_f = glf("glNormal3f")
var color_f = glf("glColor3f")
var texcoord_f = glf("glTexCoord2f")
var begin_f = glf("glBegin")
var end_f = glf("glEnd")
var push_f = glf("glPushMatrix")
var pop_f = glf("glPopMatrix")
var translate_f = glf("glTranslatef")
var rotate_f = glf("glRotatef")
var scale_f = glf("glScalef")
var calllist_f = glf("glCallList")
var uniform1f_f = glf("glUniform1f")
var uniform3f_f = glf("glUniform3f")
var SIG_V = [V]
var SIG_I = [V, I]
var SIG_F = [V, F]
var SIG_FF = [V, F, F]
var SIG_FFF = [V, F, F, F]
var SIG_FFFF = [V, F, F, F, F]
var SIG_IF = [V, I, F]
var SIG_IFFF = [V, I, F, F, F]
var NONE = []

fn vertex(x, y, z) then
  c_run(vertex_f, SIG_FFF, [x, y, z])
end
fn normal(x, y, z) then
  c_run(normal_f, SIG_FFF, [x, y, z])
end
fn color(r, g, b) then
  c_run(color_f, SIG_FFF, [r, g, b])
end
# glow: 0 = lit normally, 1 = shines by itself. look: number of the surface pattern.
fn material(glow, look) then
  c_run(texcoord_f, SIG_FF, [glow, look])
end
fn begin_shape(kind) then
  c_run(begin_f, SIG_I, [kind])
end
fn end_shape() then
  c_run(end_f, SIG_V, NONE)
end
fn push() then
  c_run(push_f, SIG_V, NONE)
end
fn pop() then
  c_run(pop_f, SIG_V, NONE)
end
fn translate(x, y, z) then
  c_run(translate_f, SIG_FFF, [x, y, z])
end
fn rotate(degrees, x, y, z) then
  c_run(rotate_f, SIG_FFFF, [degrees, x, y, z])
end
fn scale(x, y, z) then
  c_run(scale_f, SIG_FFF, [x, y, z])
end
fn draw_list(n) then
  c_run(calllist_f, SIG_I, [n])
end
fn set1(loc, a) then
  c_run(uniform1f_f, SIG_IF, [loc, a])
end
fn set3(loc, a, b, c) then
  c_run(uniform3f_f, SIG_IFFF, [loc, a, b, c])
end
fn gl_i(name, a) then
  call(gl, name, SIG_I, [a])
end
fn gl_ii(name, a, b) then
  call(gl, name, [V, I, I], [a, b])
end

var QUADS = 7
var LINES = 1
var next_list = 1

fn new_list() then
  gl_ii("glNewList", next_list, 4864)
  next_list = next_list + 1
  return next_list - 1
end
fn end_list() then
  call(gl, "glEndList", SIG_V, NONE)
end

# ---- window ----
var window = null
var win_w = 1280         # real pixels
var win_h = 720
var ui_w = 1280          # the units the interface is drawn in; differs on scaled screens
var ui_h = 720
var size_buf = alloc(16)
var size_buf2 = offset(size_buf, 8)

fn sdl_error(what) then
  call(libc, "puts", [I, P], [call(sdl, "SDL_GetError", [P], [])])
  RuntimeError(what)
end
var WIN_MSAA = 4         # these are set before open_window, see settings.arc
var WIN_VSYNC = 1
var WIN_FLAGS = 32       # 32 the size can be changed, 16 no frame, 32768 always on top
var UI_SCALE = 1.0       # the editor can draw everything larger
fn open_window(title, fullscreen) then
  if call(sdl, "SDL_Init", [I, I], [32]) != 0 then
    sdl_error("Could not start SDL.")
  end
  for a in [[17, 3], [18, 3], [21, 2], [5, 1], [6, 24], [7, 8], [13, WIN_MSAA > 0], [14, WIN_MSAA]] then   # OpenGL 3.3, old functions allowed too
    call(sdl, "SDL_GL_SetAttribute", [I, I, I], a)
  end
  var flags = 2 + 8192 + WIN_FLAGS   # OpenGL, sharp on high-density screens
  if fullscreen then
    flags = flags + 4097
  end
  window = call(sdl, "SDL_CreateWindow", [P, S, I, I, I, I, I], [title, 805240832, 805240832, win_w, win_h, flags])
  var ready = window != null
  if ready then
    ready = call(sdl, "SDL_GL_CreateContext", [P, P], [window]) != null
  end
  if not ready then
    if WIN_MSAA > 0 then                 # perhaps the graphics card cannot smooth that much
      WIN_MSAA = 0
      if window != null then
        call(sdl, "SDL_DestroyWindow", [V, P], [window])
      end
      return open_window(title, fullscreen)
    end
    sdl_error("Could not open a window with OpenGL.")
  end
  call(sdl, "SDL_GL_SetSwapInterval", [I, I], [WIN_VSYNC])
  read_window_size()
end
fn read_window_size() then
  call(sdl, "SDL_GL_GetDrawableSize", [V, P, P, P], [window, size_buf, size_buf2])
  win_w = int_at(size_buf)
  win_h = int_at(size_buf2)
  call(sdl, "SDL_GetWindowSize", [V, P, P, P], [window, size_buf, size_buf2])
  ui_w = to_int(int_at(size_buf) / UI_SCALE)
  ui_h = to_int(int_at(size_buf2) / UI_SCALE)
end

# ---- shaders ----
fn shader_parts(text) then       # what several shaders share comes in where they say so
  if find_in(text, "//LAND") > 0 then          # the corners of a terrain
    text = join(split_string(text, "//LAND"), read_text(ROOT + "/shaders/land.glsl"))
  end
  if find_in(text, "//TONE") > 0 then          # from light to colours
    text = join(split_string(text, "//TONE"), read_text(ROOT + "/shaders/tone.glsl"))
  end
  if MODERN != "classic" and find_in(text, "\n//MODERN\n") > 0 then
    text = join(split_string(text, "\n//MODERN\n"), "\n" + ["", "#define FAST\n"][MODERN == "modern fast"] + read_text(ROOT + "/shaders/modern.glsl") + "\n")
  end
  return text
end
var SHADER_EXTRA = ""            # stands in for //EXTRA in a shader: one file can make two programs, see decals.arc
fn compile_shader(kind, path) then
  var f = open_file(path, "r")
  var text = read_file(f)
  close_file(f)
  text = shader_parts(text)
  if SHADER_EXTRA != "" then
    text = join(split_string(text, "//EXTRA"), SHADER_EXTRA)
  end
  return compile_text(kind, text, path)
end
# Shaders work out distances from the depth picture with the numbers for a view from 0.05 to 600 metres. When a project
# wants to see further, they get other numbers. Decided once, before the first shader.
var DEEP_NEAR = 0.05
var DEEP_FAR = 0.0
fn deep_text(text) then
  if DEEP_FAR == 0 then
    DEEP_FAR = clamp(setting("view_far") + 0.0, 600.0, 20000.0)
    DEEP_NEAR = clamp(DEEP_FAR / 12000, 0.05, 0.15)
  end
  if DEEP_FAR > 600 then
    var n = DEEP_NEAR
    var f = DEEP_FAR
    for w in [["60.0 / (600.05", to_string(2 * n * f) + " / (" + to_string(f + n)], ["30.0 / (600.0 ", to_string(n * f) + " / (" + to_string(f) + " "], ["599.95", to_string(f - n)]] then
      text = join(split_string(text, w[0]), w[1])
    end
  end
  return text
end
fn compile_text(kind, text, path) then
  text = deep_text(text)
  var sh = call(gl, "glCreateShader", [I, I], [kind])
  # glShaderSource wants a pointer to a pointer. posix_memalign writes one for us.
  var slot = alloc(8)
  call(libc, "posix_memalign", [I, P, I, I], [slot, 16, len_of(text) + 1])
  call(libc, "strcpy", [P, P, S], [pointer_at(slot), text])
  call(gl, "glShaderSource", [V, I, I, P, P], [sh, 1, slot, null])
  gl_i("glCompileShader", sh)
  call(libc, "free", [V, P], [pointer_at(slot)])
  call(gl, "glGetShaderiv", [V, I, I, P], [sh, 35713, size_buf])
  if int_at(size_buf) == 0 then
    var log = alloc(4096)
    call(gl, "glGetShaderInfoLog", [V, I, I, P, P], [sh, 4095, null, log])
    RuntimeError(path + ": " + string_at(log))
  end
  return sh
end
fn make_program(vert, frag) then
  return link_program(compile_shader(35633, vert), compile_shader(35632, frag), frag)
end
fn link_later(vert, frag) then   # whether it worked is asked for later
  var p = call(gl, "glCreateProgram", [I], [])
  gl_ii("glAttachShader", p, vert)
  gl_ii("glAttachShader", p, frag)
  gl_i("glLinkProgram", p)
  gl_i("glDeleteShader", vert)
  gl_i("glDeleteShader", frag)
  return p
end
fn link_program(vert, frag, name) then
  var p = link_later(vert, frag)
  call(gl, "glGetProgramiv", [V, I, I, P], [p, 35714, size_buf])
  if int_at(size_buf) == 0 then
    RuntimeError("Could not link " + name)
  end
  return p
end
fn uniform(p, name) then
  return call(gl, "glGetUniformLocation", [I, I, S], [p, name])
end
var prog_now = 0
fn use_program(p) then
  prog_now = p
  gl_i("glUseProgram", p)
end

# ---- textures to draw into ----
fn gen(name) then
  call(gl, name, [V, I, P], [1, size_buf])
  return int_at(size_buf)
end
fn bind_texture(unit, tex) then
  gl_i("glActiveTexture", 33984 + unit)
  gl_ii("glBindTexture", 3553, tex)
end
fn tex_image(tex, inner, w, h, format, kind, data) then
  gl_ii("glBindTexture", 3553, tex)
  call(gl, "glTexImage2D", [V, I, I, I, I, I, I, I, I, S], [3553, 0, inner, w, h, 0, format, kind, data])
end
# Copies a piece of the finished picture (or its depth, inner 33190) into the texture that is bound, tex is its number.
# The memory is kept as long as the size stays.
var MODERN = "classic"           # what the shaders of the scene are made for: classic, modern or modern fast, see hdr.arc
var SCREEN_FB = 0                # where the picture is drawn: 0 the window, else a target of hdr.arc
var SCREEN_MANY = false          # it has several samples per pixel
var HOME_FB = 0                  # the same two for a scene without modern graphics: the window, or the smaller picture of draw_small()
var HOME_MANY = false
var copied = []                  # [texture, inner, w, h]
fn copy_screen(tex, inner, x, y, w, h) then
  if SCREEN_MANY then
    hdr_copy(tex, inner, w, h)
    return true
  end
  for c in copied then
    if c[0] == tex then
      if c[1] == inner and c[2] == w and c[3] == h then
        call(gl, "glCopyTexSubImage2D", [V, I, I, I, I, I, I, I, I], [3553, 0, 0, 0, x, y, w, h])
        return true
      end
      c[1] = inner
      c[2] = w
      c[3] = h
      call(gl, "glCopyTexImage2D", [V, I, I, I, I, I, I, I, I], [3553, 0, inner, x, y, w, h, 0])
      return false
    end
  end
  append_list(copied, [tex, inner, w, h])
  call(gl, "glCopyTexImage2D", [V, I, I, I, I, I, I, I, I], [3553, 0, inner, x, y, w, h, 0])
  return false
end
fn tex_filter(low, high) then
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10241, low])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10240, high])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10242, 33071])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10243, 33071])
end
fn attach_texture(point, tex) then
  call(gl, "glFramebufferTexture2D", [V, I, I, I, I, I], [36160, point, 3553, tex, 0])
end
fn bind_framebuffer(fb, w, h) then
  gl_ii("glBindFramebuffer", 36160, fb)
  call(gl, "glViewport", [V, I, I, I, I], [0, 0, w, h])
end

fn matrix_mode(m) then
  gl_i("glMatrixMode", m)
  call(gl, "glLoadIdentity", SIG_V, NONE)
end

# ---- shapes ----
fn quad(nx, ny, nz, a, b, c, d) then
  normal(nx, ny, nz)
  for p in [a, b, c, d] then
    vertex(p[0], p[1], p[2])
  end
end
fn box(x0, y0, z0, x1, y1, z1) then
  quad(0, 0, 1, [x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1])
  quad(0, 0, -1, [x1, y0, z0], [x0, y0, z0], [x0, y1, z0], [x1, y1, z0])
  quad(1, 0, 0, [x1, y0, z1], [x1, y0, z0], [x1, y1, z0], [x1, y1, z1])
  quad(-1, 0, 0, [x0, y0, z0], [x0, y0, z1], [x0, y1, z1], [x0, y1, z0])
  quad(0, 1, 0, [x0, y1, z1], [x1, y1, z1], [x1, y1, z0], [x0, y1, z0])
  quad(0, -1, 0, [x0, y0, z0], [x1, y0, z0], [x1, y0, z1], [x0, y0, z1])
end

# ---- text: letters are drawn once by FreeType into a texture, then each one is a display list ----
var ft = dl_open("libfreetype.so.6")
var ft_lib = null

fn byte_at(ptr, n) then
  var v = int_at(offset(ptr, n))
  var r = v - to_int(v / 256) * 256
  if r < 0 then
    r = r + 256
  end
  return r
end

class Font
  var base = 0
  var tex = 0
  var size = 0
  var adv = []
end

# The file belonging to a font name such as "monospace", as the system sees it.
fn font_path(wanted) then
  wanted = join(split_string(wanted, "'"), "")
  var pipe = call(libc, "popen", [P, S, S], ["fc-match -f '%{file}' '" + wanted + "'", "r"])
  var buf = alloc(1024)
  call(libc, "fgets", [P, P, I, P], [buf, 1024, pipe])
  call(libc, "pclose", [I, P], [pipe])
  return string_at(buf)
end

fn make_font(path, size) then
  if ft_lib == null then
    var slot = alloc(8)
    call(ft, "FT_Init_FreeType", [I, P], [slot])
    ft_lib = pointer_at(slot)
  end
  var dense = win_w / (ui_w + 0.0)          # sharp letters on scaled screens
  var px = to_int(size * dense + 0.5)
  var slot = alloc(8)
  if call(ft, "FT_New_Face", [I, P, S, I, P], [ft_lib, path, 0, slot]) != 0 then
    RuntimeError("Could not load the font " + path)
  end
  var face = pointer_at(slot)
  call(ft, "FT_Set_Pixel_Sizes", [I, P, I, I], [face, 0, px])
  var f = Font()
  f.size = size
  f.base = next_list
  next_list = next_list + 256
  var room = 512
  if px > 30 then
    room = 1024
  end
  f.tex = gen("glGenTextures")
  gl_ii("glBindTexture", 3553, f.tex)
  gl_ii("glPixelStorei", 3317, 1)
  var blank = alloc(room * room)
  call(gl, "glTexImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 6406, room, room, 0, 6406, 5121, blank])
  call(libc, "free", [V, P], [blank])
  tex_filter(9729, 9729)
  var tx = 1
  var ty = 1
  for code in range(0, 256) then
    var letter = code
    if code >= 128 then
      letter = code + 64                     # second byte of the UTF-8 pairs for the likes of a-umlaut
    end
    append_list(f.adv, 0.0)
    if (code >= 32 and code < 127) or (code >= 128 and code < 192) then
      call(ft, "FT_Load_Char", [I, P, I, I], [face, letter, 4])
      var g = pointer_at(offset(face, 152))
      var h = int_at(offset(g, 152))
      var w = int_at(offset(g, 156))
      if tx + w + 1 > room then
        tx = 1
        ty = ty + to_int(px * 1.4)
      end
      if w > 0 then
        call(gl, "glPixelStorei", [V, I, I], [3314, int_at(offset(g, 160))])
        call(gl, "glTexSubImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, tx, ty, w, h, 6406, 5121, pointer_at(offset(g, 168))])
      end
      var left = int_at(offset(g, 192)) / dense
      var top = -int_at(offset(g, 196)) / dense
      var step = int_at(offset(g, 128)) / 64.0 / dense
      f.adv[code] = step
      gl_ii("glNewList", f.base + code, 4864)
      begin_shape(QUADS)
      for c in [[0, 0], [1, 0], [1, 1], [0, 1]] then
        c_run(texcoord_f, SIG_FF, [(tx + c[0] * w) / (room + 0.0), (ty + c[1] * h) / (room + 0.0)])
        vertex(left + c[0] * w / dense, top + c[1] * h / dense, 0)
      end
      end_shape()
      translate(step, 0, 0)
      end_list()
      tx = tx + w + 2
    end
  end
  gl_ii("glPixelStorei", 3314, 0)
  return f
end

fn text_width(f, text) then
  var w = 0.0
  for c in text then
    var b = char_at(c, 0)
    if b < 0 then
      b = b + 256
    end
    w = w + f.adv[b]
  end
  return w
end
var calllists_f = glf("glCallLists")
var SIG_LISTS = [V, I, I, S]
# Draws text with its baseline at y.
fn text(f, words, x, y) then
  if words == "" then
    return 0
  end
  gl_i("glEnable", 3553)
  gl_ii("glBindTexture", 3553, f.tex)
  gl_i("glListBase", f.base)
  push()
  translate(x, y, 0)
  c_run(calllists_f, SIG_LISTS, [len_of(words), 5121, words])
  pop()
  gl_i("glDisable", 3553)
end

# ---- the flat layer: x to the right, y down, starting at the top left corner ----
var color4_f = glf("glColor4f")
fn ink(c, a) then
  c_run(color4_f, SIG_FFFF, [c[0], c[1], c[2], a])
end
fn begin_2d() then
  gl_i("glUseProgram", 0)
  gl_i("glActiveTexture", 33984)
  gl_i("glDisable", 2929)
  gl_i("glDisable", 2884)
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 770, 771)
  call(gl, "glViewport", [V, I, I, I, I], [0, 0, win_w, win_h])
  matrix_mode(5889)
  call(gl, "glOrtho", [V, D, D, D, D, D, D], [0, ui_w, ui_h, 0, -1, 1])
  matrix_mode(5888)
end
fn rect(x, y, w, h) then
  begin_shape(QUADS)
  vertex(x, y, 0)
  vertex(x + w, y, 0)
  vertex(x + w, y + h, 0)
  vertex(x, y + h, 0)
  end_shape()
end
fn line_2d(x0, y0, x1, y1, thick) then
  call(gl, "glLineWidth", SIG_F, [thick * win_w / (ui_w + 0.0)])
  begin_shape(LINES)
  vertex(x0, y0, 0)
  vertex(x1, y1, 0)
  end_shape()
end
# Only draw inside this rectangle, until unclip().
fn clip(x, y, w, h) then
  var k = win_w / (ui_w + 0.0)
  gl_i("glEnable", 3089)
  call(gl, "glScissor", [V, I, I, I, I], [to_int(x * k), to_int((ui_h - y - h) * k), to_int(clamp(w, 0, 9999) * k), to_int(clamp(h, 0, 9999) * k)])
end
fn unclip() then
  gl_i("glDisable", 3089)
end

# Saves the current picture as a .ppm file, for testing.
fn screenshot(path) then
  var buf = alloc(win_w * win_h * 3)
  gl_ii("glPixelStorei", 3333, 1)
  call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [0, 0, win_w, win_h, 6407, 5121, buf])
  var f = call(libc, "fopen", [P, S, S], [path, "wb"])
  call(libc, "fputs", [I, S, P], ["P6\n" + to_string(win_w) + " " + to_string(win_h) + "\n255\n", f])
  call(libc, "fwrite", [I, P, I, I, P], [buf, 1, win_w * win_h * 3, f])
  call(libc, "fclose", [I, P], [f])
  call(libc, "free", [V, P], [buf])
end

# ---- small pictures of projects: 480 x 270 pixels, 3 bytes each, bottom row first, nothing else in the file ----
var PICTURE_BYTES = 480 * 270 * 3
fn save_picture(path) then      # takes it from the lower left corner of the window
  var buf = alloc(PICTURE_BYTES)
  gl_ii("glPixelStorei", 3333, 1)
  call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [0, 0, 480, 270, 6407, 5121, buf])
  var f = call(libc, "fopen", [P, S, S], [path, "wb"])
  if f != null then
    call(libc, "fwrite", [I, P, I, I, P], [buf, 1, PICTURE_BYTES, f])
    call(libc, "fclose", [I, P], [f])
  end
  call(libc, "free", [V, P], [buf])
end
fn load_picture(path) then      # gives a texture, or 0 when there is no such picture
  var f = call(libc, "fopen", [P, S, S], [path, "rb"])
  if f == null then
    return 0
  end
  var buf = alloc(PICTURE_BYTES)
  var got = call(libc, "fread", [I, P, I, I, P], [buf, 1, PICTURE_BYTES, f])
  call(libc, "fclose", [I, P], [f])
  var tex = 0
  if got == PICTURE_BYTES then
    tex = gen("glGenTextures")
    gl_ii("glBindTexture", 3553, tex)
    gl_ii("glPixelStorei", 3317, 1)
    call(gl, "glTexImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 32849, 480, 270, 0, 6407, 5121, buf])
    call(gl, "glGenerateMipmap", [V, I], [3553])
    tex_filter(9987, 9729)
  end
  call(libc, "free", [V, P], [buf])
  return tex
end
fn picture_2d(tex, x, y, w, h) then
  gl_i("glEnable", 3553)
  gl_ii("glBindTexture", 3553, tex)
  ink([1, 1, 1], 1)
  begin_shape(QUADS)
  for c in [[0, 1], [1, 1], [1, 0], [0, 0]] then
    c_run(texcoord_f, SIG_FF, [c[0], c[1]])
    vertex(x + c[0] * w, y + (1 - c[1]) * h, 0)
  end
  end_shape()
  gl_i("glDisable", 3553)
end
