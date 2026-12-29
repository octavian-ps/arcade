# Three times as much.
fn triple(number) then
  return number * 3
end

# Writes something down for later.
# @action
fn note_down(what) then
  share("noted", what)
  return true
end
