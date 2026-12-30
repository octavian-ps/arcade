# Key Menu
# @group Screen
# @icon keyboard
# Lets the player choose other keys and gamepad buttons while the game runs. They are kept for next time. The signals on, off and toggle open it as well.
class PartKeyMenu
  var open_key = "f1"               # Opens and closes it. (key)
  var title = "Keys"
  var keys = "w=Forwards, s=Backwards, a=Left, d=Right, space=Jump, shift=Run, e=Use"      # Usual keys the player may change, with the words for them. The actions of the project come after them.
  var with_actions = true           # Also lists the actions of Project Settings > Input.
  var open = false
  var row = 0
  var catches = false
  var was_scale = 1.0

  fn rows(self) then                     # [action or key, words, the usual keys it stands for]
    var out = []
    var hidden = []
    for one in split_string(self.keys, ",") then
      var p = split_string(trim(one), "=")
      if len_of(p) == 2 then
        if is_key(p[0]) then
          var taken = false                # an action of the project stands for this key
          for a in split_string(setting("actions"), ";") then
            taken = taken or contains(split_string(cut(a, find_in(a, "=") + 1, len_of(a)), " "), p[0])
          end
          if not taken or not self.with_actions then
            append_list(out, [p[0], p[1], []])
          else
            append_list(hidden, p[0])
          end
        end
      end
    end
    if self.with_actions then
      for a in ACTIONS then
        var usual = []
        for one in split_string(setting("actions"), ";") then
          var p = split_string(one, "=")
          if p[0] == a[0] then
            for k in hidden then
              if contains(split_string(p[1], " "), k) then
                append_list(usual, k)
              end
            end
          end
        end
        append_list(out, [a[0], pretty_name(a[0]), usual])
      end
    end
    return out
  end
  fn turn(self, on) then
    if on == self.open then
      return 0
    end
    self.open = on
    self.catches = false
    if on then
      self.was_scale = time_scale
      time_scale = 0.0
    else
      time_scale = self.was_scale
    end
    sound("click")
  end
  fn signal(self, me, name, value) then
    if name == "on" or name == "off" or name == "toggle" then
      self.turn(self, switched(self.open, name))
    end
  end
  fn update(self, me, dt) then
    keys_waiting = self.open
    if self.catches then
      for k in fresh then
        if k == 27 or bind_word(k) != "" then
          if k != 27 then
            var r = self.rows(self)[self.row]
            rebind(r[0], k)
            for usual in r[2] then       # ready components ask for the key, not for the action
              rebind(usual, k)
            end
            sound("click")
          end
          self.catches = false
          fresh = []                     # nobody else hears of this key
          break
        end
      end
    elif key_hit(self.open_key) or (self.open and (was_hit(fresh, "esc") or was_hit(fresh, "pad_b"))) then
      self.turn(self, not self.open)
    elif self.open then
      self.choose(self)
    end
    if self.open then
      self.draw(self)
    end
  end
  fn choose(self) then
    var n = len_of(self.rows(self))
    var way = (was_hit(fresh, "down") or was_hit(fresh, "s")) - (was_hit(fresh, "up") or was_hit(fresh, "w"))
    self.row = clamp(self.row + way, 0, n)
    if was_hit(fresh, "enter") or was_hit(fresh, "space") then
      if self.row < n then
        self.catches = true
      else
        forget_keys()
        sound("click")
      end
    end
  end
  fn draw(self) then
    var rows = self.rows(self)
    var first = clamp(self.row - 5, 0, clamp(len_of(rows) - 9, 0, 1000))
    show_shade(0, 0, 0, 0.8)
    show_color(1, 1, 1)
    show(self.title, 50, 16, 8)
    show_color(0.6, 0.6, 0.6)
    show_left("Keyboard and mouse", 45, 25, 2.6)
    show_left("Gamepad", 72, 25, 2.6)
    for i in range(first, clamp(first + 9, 0, len_of(rows))) then
      var y = 32 + (i - first) * 6
      var r = rows[i]
      show_color(0.62, 0.62, 0.62)
      if i == self.row then
        show_color(1, 1, 1)
        show_left(">", 13, y, 4)
      end
      show_left(r[1], 16, y, 4)
      if i == self.row and self.catches then
        show_color(1, 0.8, 0.3)
        show_left("Press the new key or button...", 45, y, 4)
      else
        for d in [0, 1] then
          var words = binding_on(r[0], d == 1)
          show_color([0.62, 1][i == self.row], [0.62, 1][i == self.row], [0.62, 1][i == self.row])
          for o in rows then              # two things on one key: orange
            if o[0] != r[0] and words != "-" and binding_on(o[0], d == 1) == words then
              show_color(1, 0.55, 0.2)
            end
          end
          if d == 1 and not contains(PAD_TITLES, words) then
            words = "-"
          end
          show_left(words, [45, 72][d], y, 4)
        end
      end
    end
    show_color(0.62, 0.62, 0.62)
    if self.row == len_of(rows) then
      show_color(1, 1, 1)
    end
    show("Back to the usual keys", 50, 88, 3.6)
    show_color(0.6, 0.6, 0.6)
    show("Up and down choose, Enter changes, Esc goes back", 50, 95, 2.6)
    show_color(1, 1, 1)
  end
end
