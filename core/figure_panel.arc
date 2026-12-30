# What the editor shows of models with bones: the list of bones, their movements in the Inspector and in the Viewer.
fn bone_words() then             # for a field that wants a bone: those of the model the chosen object belongs to
  var out = [["(none)", "None"], ["-", ""]]
  var t = thing_by_id(sel)
  while t != null then
    for b in branch(t) then
      if ends_with(b.shape, ".mesh") and len_of(out) == 2 then
        var k = model_of(b.shape).kit
        if k != null then
          var deep = []
          for o in k.bones then
            var n = 0
            if o[1] >= 0 then
              n = deep[o[1]] + 1
            end
            append_list(deep, n)
            var words = ""
            for i in range(0, clamp(n, 0, 12)) then
              words = words + "  "
            end
            append_list(out, [o[0], words + o[0]])
          end
        end
      end
    end
    if len_of(out) > 2 then
      return out
    end
    t = thing_by_id(t.parent)
  end
  append_list(out, ["", "The usual ones"])
  for w in ["head", "neck", "chest", "spine", "hips", "hand.R", "hand.L", "fore.R", "fore.L", "arm.R", "arm.L", "foot.R", "foot.L"] then
    append_list(out, [w, w])
  end
  return out
end
fn figure_moves(a, m) then       # more rows under Movements
  for one in m.moves then
    var usual = ["false", "true"][one[4] != 0]
    var id = "again " + one[0]
    var now = ["false", "true"][one[7]]
    var new = value_row("file " + id, one[0] + " Again", "bool", now, usual, "Starts again when it is over. Otherwise it stays at its end.", null)
    if new != now then
      one[7] = new == "true"
      set_mark(a, id, ["no", "yes"][one[7]], ["no", "yes"][one[4] != 0])
    end
    id = "signals " + one[0]
    now = mark_of(mark_key(a), id, "")
    new = value_row("file " + id, one[0] + " Signals", "text", now, "", "Sends a signal at a moment of the movement, 0 is its beginning and 1 its end: step 0.25, step 0.75", null)
    if new != now then
      one[6] = move_signals(new)
      set_mark(a, id, new, "")
    end
  end
end
fn figure_show(t, one, at) then  # stands still at a moment of a movement
  var f = fig_for(t)
  f.plays = []
  f.over = []
  f.sets = []
  var p = fig_begin(f, f.plays, one[0], [[one, 1.0]], 0.0)
  p.at = at
  fig_mix(f)
end
fn figure_bones(t) then          # lines over the picture, from every bone to the ones that hang on it
  var f = fig_for(t)
  var k = f.kit
  use_program(0)
  gl_i("glDisable", 2929)
  var spots = []
  for i in range(0, len_of(k.bones)) then
    append_list(spots, fig_out(t, k, bone_now(f, i)[1]))
  end
  var lines3 = []
  for i in range(0, len_of(k.bones)) then
    var up = k.bones[i][1]
    if up >= 0 then
      append_list(lines3, [spots[up][0], spots[up][1], spots[up][2], spots[i][0], spots[i][1], spots[i][2]])
    end
  end
  ink([0.1, 0.1, 0.1], 0.8)
  call(gl, "glLineWidth", SIG_F, [4.0])
  lines_3d(lines3)
  ink([1.0, 0.75, 0.25], 1)
  call(gl, "glLineWidth", SIG_F, [2.0])
  lines_3d(lines3)
  call(gl, "glPointSize", SIG_F, [6.0])
  begin_shape(0)
  for p in spots then
    vertex(p[0], p[1], p[2])
  end
  end_shape()
  call(gl, "glLineWidth", SIG_F, [1.0])
  gl_i("glEnable", 2929)
end
fn first_move(m) then            # what it does when it comes into a scene
  for word in ["stand", "idle"] then
    for one in m.moves then
      if find_in(lower(one[0]), word) >= 0 and m.kit != null then
        return one[0]
      end
    end
  end
  return m.moves[0][0]
end
fn figure_collider(t, p) then    # slim enough for a body, not for its outstretched arms
  var wide = t.sx
  if t.sz > wide then
    wide = t.sz
  end
  set_val(p, "radius", num(round_to(clamp(0.16 * t.sy / (wide + 0.001), 0.02, 0.5), 0.001)))
end
