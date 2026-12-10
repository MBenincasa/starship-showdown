local Race = require("src.config.race")

local Checkpoint = {} -- Declaration of an empty table named "Checkpoint"
Checkpoint.__index = Checkpoint -- Set the index of the "Checkpoint" table to itself

function Checkpoint.new(x, y, order)
    local self = setmetatable({}, Checkpoint)
    self.x = x
    self.y = y
    self.order = order -- Order/index of the checkpoint
    self.radius = Race.CHECKPOINT_RADIUS -- Radius of the checkpoint circle
    return self
end

return Checkpoint
