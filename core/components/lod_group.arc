# LOD Group
# @group Look
# @icon eye
# Draws the object with fewer triangles when it is small on the screen, and not at all when it is tiny. The coarser models are made by themselves, or you choose your own.
class PartLodGroup
  var step_1 = 30.0                 # Below this height on the screen, in percent, the first coarser model is used. 0 leaves the step out. (0 to 100)
  var step_2 = 12.0                 # The second one, still coarser. (0 to 100)
  var step_3 = 4.0                  # The coarsest one. (0 to 100)
  var gone = 0.0                    # Below this height it is not drawn at all, and has no shadow. 0 means never. (0 to 20)
  var children = true               # Its children change together with it.
  var model_1 = ""                  # Another model for step 1. Empty: made from its own. (model)
  var model_2 = ""                  # Another model for step 2. (model)
  var model_3 = ""                  # Another model for step 3. (model)
end
