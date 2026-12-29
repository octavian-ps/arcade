# Light Settings
# @group Look
# @icon light
# More for a Point Light or Spot Light: baking, soft shadows, warmth, patterns and shining panels.
class PartLightSettings
  var mode = "mixed"              # mixed shines live and its bounce is baked. baked costs nothing in the game but cannot change. realtime is left out when baking. (one of: mixed, baked, realtime)
  var shadows = true              # Needs free Lamp Maps, see the Lighting panel.
  var size = 0.08                 # Size of the bulb in metres. Larger makes softer shadows with Shadow Type: real. (0 to 2)
  var air = 1.0                   # How well its beam shows with Volumetric Light. (0 to 10)
  var bounce = 1.0                # Strength of its baked, bounced light. (0 to 5)
  var temperature = 0             # Kelvin: 1900 candle, 2700 bulb, 6500 daylight, 12000 blue. 0 uses only the colour.
  var pattern = "none"            # Something in front of a Spot Light. (one of: none, blinds, window, leaves, water, fan)
  var panel_width = 0.0           # Metres. With width and height a Spot Light becomes a shining panel, like a window or a neon ceiling.
  var panel_height = 0.0          # Metres.
end
