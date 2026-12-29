# Physics Body
# @group Physics
# @icon body
# Makes the object fall, roll, tip over and get pushed. Needs a collider to bump into things.
class PartPhysicsBody
  var mass = 1.0              # Heavy bodies push light ones away.
  var gravity = 1.0           # 1 falls normally, 0 floats, -1 falls upwards.
  var drag = 0.02             # Slows down movement, like air.
  var spin_drag = 0.4         # Slows down spinning.
  var stay_upright = false    # Never tips over. Right for characters.
  var hold_x = false          # Physics may not move it sideways.
  var hold_y = false          # Physics may not move it up or down.
  var hold_z = false          # Physics may not move it forwards or back.
  var start_asleep = false    # Rests until something hits it. Saves time for big piles.
end
