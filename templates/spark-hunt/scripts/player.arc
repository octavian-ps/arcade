# The player: walk, jump, count sparks.
class Player
  var speed = 5.0
  var jump_power = 8.5
  var sparks = 0
  var needed = 0
  var lives = 3
  var safe = 0.0        # seconds in which nothing hurts
  var won = false
  var home = []

  fn start(self, me) then
    self.home = [me.x, me.y, me.z]
    self.needed = len_of(find_all("Spark"))
    grab_mouse(true)
  end

  fn update(self, me, dt) then
    self.safe = self.safe - dt
    show("Sparks " + to_string(self.sparks) + "/" + to_string(self.needed), 12, 9, 5)
    show("Lives " + to_string(self.lives), 90, 9, 5)
    if self.won then
      show("You made it!", 50, 45, 14)
      show("Enter: play again", 50, 56, 5)
    elif self.lives <= 0 then
      show("Game over", 50, 45, 14)
      show("Enter: play again", 50, 56, 5)
    elif game_time < 7 then
      show("WASD to walk, mouse to turn, space to jump", 50, 88, 4.5)
    end
    if self.won or self.lives <= 0 then
      if key_hit("enter") then
        load_scene("main")
      end
      return 0
    end

    me.ry = me.ry - look_x * 0.15
    walk(me, (key("w") - key("s")) * self.speed * dt, (key("d") - key("a")) * self.speed * dt)
    if key("space") and me.on_ground then
      jump(me, self.jump_power)
      tone(260, 520, 0.18, 0.4)
    end
    if me.y < -12 then
      self.safe = 0
      self.hurt(self, me)
    end
    # blink while nothing can hurt
    me.visible = 1
    if self.safe > 0 then
      me.visible = to_int(self.safe * 10) / 2 == to_int(to_int(self.safe * 10) / 2)
    end
  end

  fn hurt(self, me) then
    if self.safe <= 0 and not self.won then
      self.lives = self.lives - 1
      self.safe = 2.0
      me.x = self.home[0]
      me.y = self.home[1]
      me.z = self.home[2]
      me.speed_y = 0.0
      tone(300, 60, 0.5, 0.7)
    end
  end
end
