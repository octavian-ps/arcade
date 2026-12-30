# Sprite States
# @group 2D
# @icon states
# @needs sprite_animation
# Plays the movements that fit what a 2D Platformer or 2D Top Down does, and mirrors the picture. A movement that is missing is replaced by stand.
class PartSpriteStates
  var stand = "stand"
  var run = "run"                 # Also for walking in a Top Down game.
  var jump = "jump"
  var fall = "fall"
  var wall = "wall"               # Sliding down a wall.
  var dash = "dash"
  var mirror = true               # The picture is painted looking to the right and turns to the left by itself.
  var busy = 0.0                  # A script plays something else for so many seconds. (hidden)

  fn late(self, me, dt) then
    var b = part(me, "platformer_2d")
    var way = 0
    if b == null then
      b = part(me, "top_down_2d")
      if b == null then
        return 0
      end
      way = b.face_x
    else
      way = b.face
    end
    if self.mirror and abs(way) > 0.1 then
      face_to(me, way)
    end
    self.busy = self.busy - dt
    if self.busy > 0 then
      return 0
    end
    var name = [self.stand, self.run, self.run, self.jump, self.fall, self.wall, self.dash][clamp(index_in(["stand", "run", "walk", "jump", "fall", "wall", "dash"], b.state), 0, 6)]
    if move_named(flat_pic(part(me, "sprite").picture), name) == null then
      name = self.stand
    end
    if move_named(flat_pic(part(me, "sprite").picture), name) != null and part(me, "sprite_animation").name != name then
      play_sprite(me, name)      # only when it changes: a jump that plays once stays on its last picture
    end
  end
end
