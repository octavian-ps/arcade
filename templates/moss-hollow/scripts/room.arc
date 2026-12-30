# A room of the level: while Pip is in it, the camera stays inside.
class Room
  fn update(self, me, dt) then
    var p = find("Player")
    if abs(p.x - me.x) < me.sx / 2 and abs(p.y + 0.6 - me.y) < me.sy / 2 then
      if part(camera, "camera_2d").limits != me.name then
        send(camera, "limits", me.name)
      end
    end
  end
end
