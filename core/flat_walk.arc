# Commands and helpers of 2D games: movements of sprites, and the feet of the 2D Platformer and the 2D Top Down.

# ---- sprites ----
fn play_sprite(t, name) then     # goes on when it is playing already
  var a = part(t, "sprite_animation")
  if a != null then
    if a.name != name or a.done then
      a.begin(a, t, name)
    end
  end
end
fn sprite_state(t, state) then   # an Animator enters [name, movement, speed]. Returns how many seconds the movement takes
  var a = part_of(t, "sprite_animation")
  if a == null then
    return 0.0
  end
  var m = move_named(flat_pic(flat_text(part_of(t, "sprite"), "picture", "")), state[1])
  if m == null then
    return 0.0
  end
  if a.brain != null then
    a.brain.speed = state[2]
    a.brain.begin(a.brain, t, state[1])
  end
  return len_of(m.frames) / clamp(m.speed * abs(state[2]), 0.001, 1000)
end
fn sprite_done(t) then           # a movement that plays once has reached its end
  var a = part(t, "sprite_animation")
  if a == null then
    return true
  end
  return a.done
end
fn add_sprite(picture, x, y, layer) then       # a new thing with a sprite
  var t = new_thing("Sprite", "empty")
  t.x = x
  t.y = y
  add_part(t, "sprite")
  append_list(t.parts[0].vals, ["picture", picture])
  append_list(t.parts[0].vals, ["layer", layer])
  wake_things([t])
  return t
end
fn show_sprite(picture, part, x, y, high) then           # on the screen, like show_picture, but with its clear parts
  append_list(notes, [picture, x, y, high, note_color, "sprite", part, 1])
end
fn face_to(t, way) then          # mirrors a sprite that was painted looking to the right
  var s = part(t, "sprite")
  if s != null and way != 0 then
    s.flip_x = way < 0
  end
end
fn inside_of(x, middle, room) then             # shortest way into a room around the middle, or its middle when it is too narrow
  if room <= 0 then
    return middle
  end
  return clamp(x, middle - room, middle + room)
end

# ---- walking ----
class Walker                     # what a figure feels around it
  var ground = false
  var side = 0                   # a wall: -1 left, 1 right
  var way = false                # it stands on a one-way platform
  var nx = 0.0                   # which way the ground looks
  var ny = 1.0
  var gap = 0.0                  # metres to the ground
  var lift_x = 0.0               # how fast the ground moves
  var lift_y = 0.0
  var sent = 0.0                 # the speed it was given last
  var off = 0.0                  # so many seconds after a jump there is no ground
  var pull = 1.0                 # its share of gravity
  var ex = 0.3                   # half sizes, and its middle seen from the thing
  var ey = 0.5
  var cx = 0.0
  var cy = 0.0
  var round = false
end
fn walker_2d(t) then             # null when it cannot walk
  if t.rig == null or t.hulls == null then
    print(t.name + " needs a Physics Body and a Collider 2D to walk.")
    return null
  end
  part_upright(t)
  t.rig.flat = 1
  t.rig.hold_z = 1
  t.rig.drag = 0.0
  var w = Walker()
  w.pull = t.rig.pull
  for h in t.hulls then
    if h.trigger == 0 then
      h.grip = 0.0               # or it would stick to walls
      w.ex = h.ex
      w.ey = h.ey
      w.cx = h.cx
      w.cy = h.cy
      w.round = h.kind == "capsule_collider" or h.kind == "ball_collider"
      break
    end
  end
  return w
end
fn walker_feel(w, t, dt, steep) then           # looks down and to both sides
  var x = t.x + w.cx
  var y = t.y + w.cy
  var was = w.ground
  w.ground = false
  w.way = false
  w.side = 0
  w.off = clamp(w.off - dt, 0, 10)
  var far = [0.06, 0.3][was]     # who walks stays on the ground, also downhill
  var best = far
  var least = cos(steep * PI / 180)
  if w.off <= 0 then
    for a in [0.0, -0.85, 0.85] then
      var foot = w.ey
      if w.round then
        foot = w.ey - w.ex + (w.ex * w.ex * (1 - a * a)) ^ 0.5
      end
      var hit = ray_from(x + a * w.ex, y, t.z, 0, -1, 0, foot + far, t)
      if hit != null then
        var gap = hit.far - foot
        var h = hit.hull
        var fine = hit.ny > least and gap < best
        if h.one_way and (gap < -0.15 or t.rig.drops > scene_time) then
          fine = false
        end
        if fine then
          var vx = 0.0
          var vy = 0.0
          if h.rig != null then
            vx = h.rig.t.speed_x
            vy = h.rig.t.speed_y
          elif h.moving == 1 then
            vx = h.vx
            vy = h.vy
          end
          # moving away from it: thrown up by something, or still rising
          var away = (t.speed_x - vx) * hit.nx + (t.speed_y - vy) * hit.ny
          if was then
            away = (t.speed_x ^ 2 + t.speed_y ^ 2) ^ 0.5 - w.sent      # the ground may turn its speed, but not make it larger
          end
          if away < 0.6 then
            best = gap
            w.ground = true
            w.way = h.one_way
            w.gap = gap
            w.nx = hit.nx
            w.ny = hit.ny
            w.lift_x = vx
            w.lift_y = vy
          end
        end
      end
    end
  end
  if not w.ground then
    w.nx = 0.0
    w.ny = 1.0
    w.lift_x = 0.0
    w.lift_y = 0.0
  end
  for s in [-1, 1] then
    for b in [-0.6, 0.0, 0.7] then
      var hit = ray_from(x, y + b * w.ey, t.z, s, 0, 0, w.ex + 0.05, t)
      if hit != null and w.side == 0 then
        if abs(hit.nx) > 0.85 and hit.hull.rig == null then
          w.side = s
        end
      end
    end
  end
  t.on_ground = w.ground
end
# On the ground vx follows the slope and the platform. In the air vy and the pull of gravity (metres per second, each second) count.
fn walker_go(w, t, vx, vy, pull) then
  var g = t.rig
  wake_rig(g)
  if w.ground and vy == 0 and pull == 0 then
    t.speed_x = vx * w.ny + w.lift_x
    t.speed_y = 0 - vx * w.nx + w.lift_y
    if w.gap > 0.012 then
      t.speed_y = t.speed_y - clamp(w.gap * 14, 0, 4)
    end
    g.pull = 0.0
    w.sent = (t.speed_x ^ 2 + t.speed_y ^ 2) ^ 0.5
    return 0
  end
  t.speed_x = vx
  t.speed_y = vy
  g.pull = pull / [world.gravity, 1.0][world.gravity == 0]
end
