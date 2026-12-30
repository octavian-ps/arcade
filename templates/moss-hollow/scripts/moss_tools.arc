# What several scripts of this game need.
fn puff(x, y, many) then                   # a little dust
  for i in range(0, many) then
    bit(x + random(-0.3, 0.3), y + random(0, 0.15), 0.2, random(-1.6, 1.6), random(0.3, 1.4), 0, random(0.25, 0.5), random(0.08, 0.2), 0.62, 0.72, 0.6, -0.1, 0)
  end
end
fn sparkle(x, y, many, r, g, b) then
  for i in range(0, many) then
    var a = random(0, 6.28)
    var v = random(1, 4.5)
    bit(x, y, 0.3, cos(a) * v, sin(a) * v + 1, 0, random(0.3, 0.8), random(0.05, 0.13), r, g, b, 0.3, 1)
  end
end
# Does Pip meet this creature? half: half its width, high: its height, both in metres. "stomp": from above, "hit": from the side, or "".
fn meets(me, half, high) then
  var p = find("Player")
  if p == null then
    return ""
  end
  if abs(p.x - me.x) > half + 0.28 or p.y > me.y + high or p.y + 1.2 < me.y then
    return ""
  end
  if part(p, "hero").gone then
    return ""
  end
  if p.speed_y < -0.5 and p.y > me.y + high * 0.4 then
    part(p, "hero").leap(part(p, "hero"), p, [10.5, 14.0][key("space")])
    return "stomp"
  end
  return "hit"
end
fn hurt_pip(from_x) then
  var p = find("Player")
  return part(p, "hero").ouch(part(p, "hero"), p, from_x)
end
