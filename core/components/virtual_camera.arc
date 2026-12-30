# Virtual Camera
# @group Camera
# @icon camera
# A view for the real camera. Put it on empty objects, as many as you like: the one with the highest priority is seen, and the real camera flies softly from one to the next. The signals on, off and toggle switch it.
class PartVirtualCamera
  var priority = 10.0               # The highest one is seen. With equal ones it is the one switched on last.
  var at_start = true               # Off waits for the signal on, for a Camera Zone or for use_camera in a script.
  var body = "stay"                 # Stay: does not move. Behind: turns with the object. Orbit: the mouse or the right stick turns it. Rail: slides along points. Frame: keeps its direction, for side and top views. (one of: stay, behind, orbit, rail, frame)
  var follow = "Player"             # (object)
  var offset = [0.0, 1.5, 6.0]      # Place seen from the object it follows: right, up, back. Not for Stay and Rail.
  var rail = ""                     # The children of this object are the points of the rail. (object)
  var look_at = ""                  # Always turns to this object. Empty: Behind looks at the object it follows, the others keep their direction. (object)
  var look_offset = [0.0, 0.5, 0.0]     # Looks this much beside its middle.
  var damping = 0.3                 # Seconds it needs to catch up. 0 is stiff. (0 to 3)
  var turn_damping = 0.2            # The same for turning to what it looks at. (0 to 3)
  var dead_zone = 0.0               # So much of the picture the object may move in before the camera does. (0 to 0.9)
  var avoid_walls = true            # Comes closer when a wall is in between. For Behind and Orbit.
  var view = 0.0                    # Angle of view in degrees, up and down. 0 is the usual one. (0 to 120)
  var hand_noise = 0.0              # Moves a little, as if somebody held it. 1 is much. (0 to 3)
  var noise_speed = 1.0             # How fast that goes. (0 to 5)
  var mouse_speed = 0.13            # Orbit: degrees per step of the mouse.
  var blend_time = -1.0             # Seconds the flight to this camera takes, 0 cuts. Under 0 takes those of the Camera Brain.
  var on = true
  var since = 0
  var frame = -10
  var turn = [0.0, 0.0]
  var at = [0.0, 0.0, 0.0]

  fn start(self, me) then
    self.on = self.at_start
    append_list(vcams, [self, me])
    if self.body == "orbit" then
      grab_mouse(true)
    end
  end
  fn signal(self, me, name, value) then
    if name == "on" or name == "off" or name == "toggle" then
      self.on = switched(self.on, name)
      vcam_count = vcam_count + 1
      self.since = vcam_count
    end
  end
end
