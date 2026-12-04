local Ship = require("src.objects.ship")
local C = require("src.constants")

local AI = C.RIVAL -- Tuning values of the rival's driving
local TWO_PI = 2 * math.pi
local QUARTER_TURN = math.rad(90) -- Ship rotation 0 points up, while atan2 angle 0 points right

local Rival = {} -- Declare an empty table named "Rival"
Rival.__index = Rival -- Set the index of the "Rival" table to itself

-- Returns the distance and the angle (in the ship's rotation convention) from a ship to a target
local function vectorToTarget(ship, target)
    local dx = target.x - ship.x
    local dy = target.y - ship.y
    local distance = math.sqrt(dx^2 + dy^2)
    local angle = math.atan2(dy, dx) + QUARTER_TURN
    return distance, angle
end

-- Wraps an angle into the range [-pi, pi), so its sign tells which way is the shortest turn
local function wrapAngle(angle)
    return (angle + math.pi) % TWO_PI - math.pi
end

-- Constructor for creating a new Rival instance
function Rival.new(checkpoints, progress)
    local self = setmetatable({}, Rival)
    self.checkpoints = checkpoints -- List of checkpoints to follow
    self.progress = progress -- Race progress of the rival (holds the current checkpoint index)
    self.ship = Ship.new() -- Create a new ship instance for the rival
    self.color = {1, 0, 0} -- Set the color of the rival's ship
    return self
end

-- Update method for the Rival class
function Rival:update(dt)
    local ship = self.ship
    local checkpointIndex = self.progress.currentCheckpointIndex
    local distance, angleToCheckpoint = vectorToTarget(ship, self.checkpoints[checkpointIndex])

    if distance < AI.SWITCH_DISTANCE then
        -- Almost on the checkpoint: start aiming at the next one
        checkpointIndex = checkpointIndex % #self.checkpoints + 1
        distance, angleToCheckpoint = vectorToTarget(ship, self.checkpoints[checkpointIndex])
    end

    -- Steer proportionally to the angle error: gentle when nearly aligned, full lock when far off
    local angleError = wrapAngle(angleToCheckpoint - ship.rotation)
    ship:steer(math.max(-1, math.min(1, angleError / AI.STEER_FULL_ANGLE)))

    -- Brake only if the ship is too fast to slow down to the corner speed before the checkpoint
    local allowedSpeed = math.sqrt(AI.CORNER_SPEED^2 + 2 * AI.BRAKE_DECEL * distance)
    if ship:getSpeed() > allowedSpeed then
        ship:brake()
    else
        ship:accelerate()
    end

    ship:update(dt)
end

-- Draw method for the Rival class
function Rival:draw()
    love.graphics.setColor(self.color) -- Set the drawing color to the rival's color
    self.ship:draw() -- Draw the rival's ship using the Ship's draw method
    love.graphics.setColor(1, 1, 1) -- Reset the drawing color to white
end

return Rival -- Return the Rival table to make the class available for import and use in other files.