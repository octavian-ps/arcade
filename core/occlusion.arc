# Skipping what is hidden behind something else. The graphics card answers whether anything of a box can be seen:
# First everything is drawn that was seen lately. Then, against that, the boxes of what was hidden, and the card draws
# such a thing only when its box shows. All of this happens in the same picture, so nothing can appear too late.
# Things that are seen are asked now and then whether they still are.
var OCCLUSION = 0
var drawn_not = 0                # how many things the last picture skipped
var occ_asked = [[], [], []]     # the questions of the last pictures: [thing, query]. Answers are read when they are old
var occ_spare = []               # queries that are free
var occ_turn = 0
var occ_every = 8                # every so many pictures a seen thing is asked; rarely when hiding is rare
var occ_start_f = glf("glBeginQuery")
var occ_end_f = glf("glEndQuery")
var occ_if_f = glf("glBeginConditionalRender")
var occ_fi_f = glf("glEndConditionalRender")
var occ_get_f = glf("glGetQueryObjectuiv")
var OCC_SIG = [V, I, I, P]
fn occ_query() then
  var n = len_of(occ_spare)
  if n > 0 then
    var q = occ_spare[n - 1]
    pop_list(occ_spare)
    return q
  end
  return gen("glGenQueries")
end
fn occ_read() then
  occ_turn = occ_turn + 1
  if occ_turn == 3 then
    occ_turn = 0
  end
  for a in occ_asked[occ_turn] then
    c_run(occ_get_f, OCC_SIG, [a[1], 34918, size_buf])
    a[0].hid = int_at(size_buf) == 0
    append_list(occ_spare, a[1])
  end
  occ_asked[occ_turn] = []
end
# Draws the box around a thing as a question.
fn occ_ask(t, box) then
  var q = occ_query()
  append_list(occ_asked[occ_turn], [t, q])
  c_run(occ_start_f, SIG_II, [35887, q])
  c_run(push_f, SIG_V, NONE)
  place_thing(t)
  c_run(scale_f, SIG_FFF, [t.sx * 1.02 + 0.02, t.sy * 1.02 + 0.02, t.sz * 1.02 + 0.02])
  c_run(calllist_f, SIG_I, [box])
  c_run(pop_f, SIG_V, NONE)
  c_run(occ_end_f, SIG_I, [35887])
  return q
end
# Too near: the box would be cut open by the picture and seem to be hidden.
fn occ_near(t, cam) then
  var r = (t.sx * t.sx + t.sy * t.sy + t.sz * t.sz) ^ 0.5 * 0.5 + 0.3
  return (t.x - cam.x) ^ 2 + (t.y - cam.y) ^ 2 + (t.z - cam.z) ^ 2 < r * r
end
fn draw_unhidden(list, cam) then
  occ_read()
  var first = []
  var maybe = []
  for t in list then
    if t.hid then
      if occ_near(t, cam) then
        t.hid = false
        append_list(first, t)
      else
        append_list(maybe, t)
      end
    else
      append_list(first, t)
    end
  end
  draw_seen(first)
  var box = mesh_for("box")
  use_program(0)
  call(gl, "glColorMask", [V, I, I, I, I], [0, 0, 0, 0])
  gl_i("glDepthMask", 0)
  var asked = []
  for t in maybe then
    append_list(asked, occ_ask(t, box))
  end
  var i = draw_turn - to_int(draw_turn / occ_every) * occ_every
  while i < len_of(first) then
    var t = first[i]
    if t.model.land == null and not occ_near(t, cam) then
      occ_ask(t, box)
    end
    i = i + occ_every
  end
  gl_i("glDepthMask", 1)
  call(gl, "glColorMask", [V, I, I, I, I], [1, 1, 1, 1])
  use_program(scene_prog)
  var tris = drawn_tris
  for k in range(0, len_of(maybe)) then
    c_run(occ_if_f, SIG_II, [asked[k], 36371])
    draw_seen([maybe[k]])
    c_run(occ_fi_f, SIG_V, NONE)
  end
  drawn_tris = tris
  drawn = drawn - len_of(maybe)
  drawn_not = len_of(maybe) + crowd_not
  occ_every = [40, 8][len_of(maybe) * 20 > len_of(list)]
end
