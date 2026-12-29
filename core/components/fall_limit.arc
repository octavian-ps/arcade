# Fall Limit
# @group Game
# @icon arrow
# What happens to an object that falls out of the world.
class PartFallLimit
  var below = -12.0                 # Height at which it counts as fallen.
  var then_do = "go back"           # (one of: go back, remove, restart scene, get hurt)
  var damage = 1000.0               # For get hurt.
  var home = null

  fn start(self, me) then
    self.home = [me.x, me.y, me.z]
  end
  fn signal(self, me, name, value) then
    if name == "checkpoint" then
      self.home = value
    end
  end
  fn update(self, me, dt) then
    if me.y < self.below then
      if self.then_do == "remove" then
        remove(me)
      elif self.then_do == "restart scene" then
        load_scene(scene_name)
      else
        me.x = self.home[0]
        me.y = self.home[1]
        me.z = self.home[2]
        me.speed_x = 0.0
        me.speed_y = 0.0
        me.speed_z = 0.0
        if self.then_do == "get hurt" then
          send(me, "hurt", self.damage)
        end
      end
    end
  end
end
