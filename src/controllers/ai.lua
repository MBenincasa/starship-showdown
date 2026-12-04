local C = require("src.constants")

local AI = C.RIVAL -- Base tuning values of the AI driving (for skill 1)
local TWO_PI = 2 * math.pi
local QUARTER_TURN = math.rad(90) -- Ship rotation 0 points up, while atan2 angle 0 points right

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

local AIController = {} -- Declaration of an empty table named "AIController"
AIController.__index = AIController

-- Constructor for creating a new AIController instance.
-- skill goes from 0 to 1 and scales the pace: its top speed and the speed it takes through checkpoints.
function AIController.new(ship, checkpoints, progress, skill)
    local self = setmetatable({}, AIController)
    self.ship = ship -- The ship driven by the AI
    self.checkpoints = checkpoints -- List of checkpoints to follow
    self.progress = progress -- Race progress of the ship (holds the current checkpoint index)
    self.skill = skill or 1
    return self
end

-- Sends the commands to the ship: steer toward the next checkpoint, then accelerate or brake
function AIController:update(dt)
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

    -- Brake only if the ship is too fast to slow down to the corner speed before the checkpoint,
    -- accelerate while below the cruise speed, otherwise just coast
    local speed = ship:getSpeed()
    local cornerSpeed = AI.CORNER_SPEED * self.skill
    local cruiseSpeed = ship.maxSpeed * self.skill
    local allowedSpeed = math.sqrt(cornerSpeed^2 + 2 * AI.BRAKE_DECEL * distance)
    if speed > allowedSpeed then
        ship:brake()
    elseif speed < cruiseSpeed then
        ship:accelerate(self.skill)
    end
end

return AIController -- Return the AIController table to make the class available for import and use in other files.