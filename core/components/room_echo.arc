# Room Echo
# @group Sound
# @icon sound
# Makes every sound with a place echo, like in a hall or a tunnel.
class PartRoomEcho
  var strength = 0.35               # (0 to 1)
  var seconds = 2.2                 # How long it rings. A bathroom 1, a hall 3, a cave 6. (0.1 to 10)

  fn start(self, me) then
    echo(self.strength, self.seconds)
  end
end
