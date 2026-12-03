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

-- Rotates the ship the shortest way, given the angle to cover in the range [0, 2π)
local function steer(ship, angleDifference, dt)
    if angleDifference > math.pi then
        ship:rotateToLeft(dt)
    else
        ship:rotateToRight(dt)
    end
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
    local speed = ship:getSpeed()

    if distance < AI.CORRECTION_MAX_DISTANCE and distance >= AI.CORRECTION_MIN_DISTANCE and speed > AI.CORRECTION_MIN_SPEED then
        -- Close and fast: steer by comparing the checkpoint with the direction the ship is actually moving
        local movingAngle = math.atan2(ship.velocity.y, ship.velocity.x) + QUARTER_TURN
        steer(ship, (angleToCheckpoint - movingAngle) % TWO_PI, dt)
    else
        if distance < AI.SWITCH_DISTANCE then
            -- Almost on the checkpoint: start aiming at the next one
            checkpointIndex = checkpointIndex % #self.checkpoints + 1
            distance, angleToCheckpoint = vectorToTarget(ship, self.checkpoints[checkpointIndex])
        end
        -- Steer by comparing the checkpoint with the direction the ship is facing
        steer(ship, (angleToCheckpoint - ship.rotation) % TWO_PI, dt)
    end

    -- Apply braking or acceleration based on distance and speed
    local isBrakingFar = distance < AI.BRAKE_FAR_MAX_DISTANCE and distance >= AI.BRAKE_NEAR_DISTANCE and speed > AI.BRAKE_FAR_SPEED
    local isBrakingNear = distance < AI.BRAKE_NEAR_DISTANCE and speed > AI.BRAKE_NEAR_SPEED
    if isBrakingFar or isBrakingNear then
        ship:brake(dt)
    else
        ship:accelerate(dt)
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