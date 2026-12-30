# 2D Lamp
# @group 2D
# @icon light
# Lights sprites and tiles. Needs a 2D Mood that makes the rest darker. The signals on, off and toggle switch it.
class PartLamp2d
  var color = [1.0, 0.85, 0.6]
  var strength = 1.0              # (0 to 4)
  var reach = 6.0                 # Metres.
  var soft = 1.0                  # 1 fades slowly from the middle, 0 is a bright disc with a hard edge. (0 to 1)
  var angle = 360.0               # Under 360 it is a cone that points down. Rotation Z turns it. (5 to 360)
  var edge = 20.0                 # Degrees in which the side of a cone fades. (0 to 90)
  var shadows = true              # Objects with a Light Blocker throw shadows.
  var shadow_soft = 0.5           # (0 to 1)
  var soak = 0.6                  # So many metres its light gets into the things it falls on.
  var haze = 0.0                  # How much of it is seen in the air. (0 to 1)
  var flicker = 0.0               # Like a flame. (0 to 1)
  var front = 1.5                 # So many metres before the picture it hangs. Only seen with normal maps.
  var at_start = true             # Off waits for the signal on.
  var on = true

  fn start(self, me) then
    self.on = self.at_start
    flat_add(me, self, "lamp")
  end
  fn signal(self, me, name, value) then
    self.on = switched(self.on, name)
  end
end
