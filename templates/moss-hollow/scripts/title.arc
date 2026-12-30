# Pip and the camera wander through the wood.
class Title
  fn update(self, me, dt) then
    me.x = me.x + dt * 0.8
    camera.x = me.x
  end
end
