# Hurts, and sends Pip back to firm ground. As large as the Scale of the object.
class Thorns
  fn update(self, me, dt) then
    var p = find("Player")
    if abs(p.x - me.x) < me.sx / 2 + 0.2 and p.y < me.y + me.sy / 2 and p.y + 1 > me.y - me.sy / 2 then
      part(p, "hero").pricked(part(p, "hero"), p)
    end
  end
end
