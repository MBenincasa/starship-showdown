local Ships = require("src.data.ships")
local Effects = require("src.config.effects")
local Rockets = require("src.data.rockets")
local Race = require("src.config.race")

-- Returns value limited to the range [min, max]
local function clamp(value, min, max)
    return math.max(min, math.min(max, value))
end

local Ship = {} -- Declaration of an empty table named "Ship"
Ship.__index = Ship

Ship.MAX_HEAT = 100 -- The heat of the engine goes from 0 to this value

-- stats is one of the entries of src/data/ships.lua (the standard ship if omitted) and rocket one of src/data/rockets.lua
-- (the balanced one if omitted)
function Ship.new(x, y, rotation, stats, rocket)
    local self = setmetatable({}, Ship) -- Create a new instance (object) of the Ship class
    local handling = stats or Ships.standard
    self.x = x or 0
    self.y = y or 0
    self.spawnX = self.x -- Where the ship starts and respawns
    self.spawnY = self.y
    self.spawnRotation = rotation or 0 -- Direction the ship faces at the start and after a respawn
    self.velocity = { x = 0, y = 0 } -- Velocity vector
    self.referenceSpeed = handling.referenceSpeed -- Speed at which an engine gives its topThrust
    self.speedCeiling = handling.speedCeiling -- Safety limit of the speed
    self.frictionCoefficient = handling.drag -- Slows the ship down along its heading
    self.brakePower = handling.brake -- Speed removed per second while braking
    self.turnSpeedLoss = handling.turnSpeedLoss -- Fraction of the turn rate lost at top speed
    self.turnResponse = handling.turnResponse -- How quickly the turn rate follows the steering
    self.radius = handling.radius -- Half the length of the ship: used to keep it inside the arena
    self.hitRadius = handling.hitRadius -- Radius of the circle used for collisions with obstacles
    self.bounce = handling.bounce -- Fraction of the speed kept when bouncing off the arena edge or an obstacle
    self.tank = handling.tank -- Fuel capacity
    self.fuelUse = handling.fuelUse -- Fuel burnt per second at full throttle
    self.emptyThrust = handling.emptyThrust -- Fraction of the thrust left when the tank is empty
    self.fuel = self.tank -- Fuel left: the tank starts full
    self.hasRunDry = false -- Whether the tank has ever been empty
    self.heatRise = handling.heatRise -- Heat that builds up per second at full throttle
    self.heatFall = handling.heatFall -- Heat that goes away per second with the throttle off
    self.boostHeat = handling.boostHeat -- Extra heat per second while boosting
    self.heatWarningLoss = handling.heatWarningLoss -- Fraction of thrust lost at which the heat starts to matter
    self.fuelMass = handling.fuelMass -- Weight of a full tank, as a fraction of the weight of the ship
    self.heat = 0 -- Heat of the engine, from 0 to Ship.MAX_HEAT
    self.maxHeat = 0 -- The most the engine has been heated
    self.boostDrain = handling.boostDrain -- Boost energy used per second while boosting
    self.boostRecharge = handling.boostRecharge -- Boost energy that comes back per second when it is not used
    self.boostMinEnergy = handling.boostMinEnergy -- Energy the bar needs to boost again after it went empty
    self.boostThrust = handling.boostThrust -- Extra thrust while boosting, as a fraction of the normal one
    self.boostSpeedBonus = handling.boostSpeedBonus -- Speed allowed above the top speed of the engine while boosting
    self.boostDecay = handling.boostDecay -- Seconds that extra speed takes to run out after the boost
    self.boostFuelFactor = handling.boostFuelFactor -- How many times faster the fuel burns while boosting
    self.boostKick = handling.boostKick -- Speed added at once when a boost starts
    self.boostKickCost = handling.boostKickCost -- Boost energy used by that leap
    self.boostKickRest = handling.boostKickRest -- Seconds without boost before a new one gives the leap again
    self.boostIdle = self.boostKickRest -- Seconds since the boost was last on: the first one gives the leap
    self.boostLocked = false -- True after the bar went empty, until it has recharged a little
    self.boostActive = false -- True while the ship is boosting
    self.boostInput = false -- Whether the boost is asked for at the next update
    self.speedBonus = 0 -- Speed allowed above the top speed of the engine at this moment (boost)
    self.boostCount = 0 -- How many times a boost has started
    self.rotation = self.spawnRotation -- Rotation angle of the ship in radians
    self.angularVelocity = 0 -- Current turn rate in radians per second
    self.steerInput = 0 -- Steering command for the next update, from -1 (left) to 1 (right)
    self.throttleInput = 0 -- Throttle command for the next update, from 0 to Race.FULL_THROTTLE (100)
    self.brakeInput = 0 -- Brake command for the next update, from 0 to 1
    self.appliedThrottle = 0 -- Throttle the engine ran at in the last update, from 0 to 1 (the boost counts as 1)
    self.clock = 0 -- The ship's own time, in seconds: it drives the visual effects and stops when the ship is not updated
    self:setRocket(rocket or Rockets.find("balanced")) -- The engine: thrust, handling, fuel use, heat, boost and looks
    self.boostEnergy = self.boostCapacity -- Boost energy left in the bar: it starts full
    self.flame = 0 -- Size of the flame, from 0 to 1: it follows the throttle smoothly
    self.flameTarget = 0 -- Where the flame is heading to (the throttle of the last update)
    self.lastHitTime = -math.huge -- When the ship last hit an obstacle (drives the flash)
    self.trail = {} -- Recent exhaust positions
    self.hitCount = 0 -- How many times the ship has hit an obstacle (a contact that goes on counts once)
    self.isTouching = false -- Whether the ship touched an obstacle during the last update
    self.wasTouching = false -- Whether it was touching during the update before
    self.isRespawned = false
    return self
end

-- Asks for the boost at the next update. While it is asked for, and there is energy in the bar and fuel in the
-- tank, the engine runs at full throttle with extra thrust, the fuel burns faster and the ship can go faster.
-- Controllers ask for it at every frame while the boost key is held.
function Ship:boost(active)
    self.boostInput = active ~= false
end

-- Fits a different rocket to the ship (see src/data/rockets.lua).
function Ship:setRocket(rocket)
    self.rocket = rocket
    self.acceleration = rocket.launchThrust -- Thrust from a standstill, with a cold engine and no fuel on board
    self.grip = rocket.grip -- Cancels the sideways sliding
    self.turnSpeed = rocket.turnSpeed -- Maximum turn rate when slow (in degrees per second)
    self.maxSpeed = self:getTopSpeed() -- Top speed of this engine, with a cold engine and no fuel on board
    self.boostCapacity = rocket.boostCapacity -- Size of the boost bar
    if self.boostEnergy then
        self.boostEnergy = math.min(self.boostEnergy, self.boostCapacity) -- A smaller bar cannot hold it all
    end
end

-- Returns the full thrust of the engine at the given speed, in px/s² (cold engine, no weight): it goes linearly from
-- launchThrust at a standstill to topThrust at the reference speed, and stays there above it.
function Ship:getFullThrust(speed)
    local rocket = self.rocket
    local ratio = math.min(speed / self.referenceSpeed, 1)
    return rocket.launchThrust + (rocket.topThrust - rocket.launchThrust) * ratio
end

-- Returns the speed at which the full thrust of the engine and the drag balance, in px/s (cold engine, no weight).
function Ship:getTopSpeed()
    local rocket, drag, reference = self.rocket, self.frictionCoefficient, self.referenceSpeed
    if rocket.topThrust >= drag * reference then
        return rocket.topThrust / drag -- Above the reference speed the thrust no longer changes
    end
    -- Below it: solve launchThrust + (topThrust - launchThrust) * v / reference = drag * v
    return rocket.launchThrust / (drag + (rocket.launchThrust - rocket.topThrust) / reference)
end

-- Returns true while the ship is boosting.
function Ship:isBoosting()
    return self.boostActive
end

-- Returns how much of its thrust the engine gives with the heat it has, from 1 (cold) down to 1 - heatMaxLoss of the
-- rocket. The loss grows along a curve: hardly anything at first, then faster and faster.
function Ship:getHeatFactor()
    local rocket = self.rocket
    return 1 - rocket.heatMaxLoss * (self.heat / Ship.MAX_HEAT) ^ rocket.heatCurve
end

-- Returns the heat at which the loss of thrust reaches the warning level, from 0 to Ship.MAX_HEAT.
function Ship:getWarningHeat()
    local rocket = self.rocket
    return Ship.MAX_HEAT * math.min(1, self.heatWarningLoss / rocket.heatMaxLoss) ^ (1 / rocket.heatCurve)
end

-- Returns how the weight of the fuel changes the acceleration: 1 with an empty tank, less and less as the tank
-- fills up (the same thrust moves a heavier ship).
function Ship:getWeightFactor()
    return 1 / (1 + self.fuelMass * self:getFuelRatio())
end

-- Returns how much of its thrust the ship gives now, from 0 to 1: it falls with the heat of the engine and with the
-- weight of the fuel, and with an empty tank only a fraction is left.
function Ship:getThrustFactor()
    if self.fuel <= 0 then
        return self.emptyThrust
    end
    return self:getHeatFactor() * self:getWeightFactor()
end

-- Returns the most acceleration the ship can give now against the full one of its engine (cold, no weight):
-- 1 is all of it, and while boosting it can go above 1.
function Ship:getMaxAccelerationRatio()
    local boost = self.boostActive and 1 + self.boostThrust or 1
    return self:getThrustFactor() * boost
end

-- Returns the acceleration the engine gave at the last update: from 0 with the throttle off up to the maximum of
-- getMaxAccelerationRatio() at full throttle.
function Ship:getAccelerationRatio()
    return self.appliedThrottle * self:getMaxAccelerationRatio()
end

-- Returns the acceleration the engine gave at the last update, in px/s² (the thrust alone, without drag and brakes).
function Ship:getAcceleration()
    return self:getFullThrust(self:getSpeed()) * self:getAccelerationRatio()
end

-- Returns the heat of the engine as a fraction of the maximum, from 0 to 1.
function Ship:getHeatRatio()
    return self.heat / Ship.MAX_HEAT
end

-- Returns the energy left in the boost bar as a fraction of the bar, from 0 to 1.
function Ship:getBoostRatio()
    return self.boostEnergy / self.boostCapacity
end

-- Returns the fuel left as a fraction of the tank, from 0 (empty) to 1 (full).
function Ship:getFuelRatio()
    return self.fuel / self.tank
end

-- Puts the ship back, stopped, at the given place and rotation. Without them it is its starting point, facing the
-- starting direction.
function Ship:respawn(x, y, rotation)
    self.x = x or self.spawnX
    self.y = y or self.spawnY
    self.rotation = rotation or self.spawnRotation
    self.angularVelocity = 0
    self.velocity = { x = 0, y = 0 }
    self.speedBonus = 0
    self.trail = {}
    self.isRespawned = true
end

function Ship:debug()
    local speed = self:getSpeed()
    local directionAngle = self:getDirectionAngle()
    local debugText = {
        "Debug Info:",
        "x: " .. string.format("%.2f", self.x),
        "y: " .. string.format("%.2f", self.y),
        "acceleration: " .. string.format("%.2f", love.keyboard.isDown("w", "up") and self.acceleration or 0) .. " px/s²",
        "brake: " .. (love.keyboard.isDown("s", "down") and "Pressed" or "Not pressed"),
        "rotation: " .. string.format("%.2f", self.rotation % 6.28) .. " rad",
        "velocity: x=" .. string.format("%.2f", self.velocity.x) .. ", y=" .. string.format("%.2f", self.velocity.y),
        "speed: " .. string.format("%.2f", speed) .. " px/s",
        "directionAngle: " .. string.format("%.2f", directionAngle) .. "°",
        "frictionCoefficient: " .. self.frictionCoefficient
    }

    local lineHeight = 20
    local windowWidth, windowHeight = love.graphics.getWidth(), love.graphics.getHeight()

    love.graphics.setColor(1, 1, 1)
    for i, textLine in ipairs(debugText) do
        local x = windowWidth - love.graphics.getFont():getWidth(textLine) - 10
        local y = windowHeight - 10 - (#debugText - i + 1) * lineHeight
        love.graphics.print(textLine, x, y)
    end
end

-- Calculate and return the magnitude of the velocity vector, representing the speed of the ship
function Ship:getSpeed()
    return math.sqrt(self.velocity.x^2 + self.velocity.y^2)
end

-- Calculate and return the direction of the ship in radians based on its velocity vector
function Ship:getShipDirection()
    return math.atan2(self.velocity.y, self.velocity.x)
end

-- Calculate and return the angle of direction (orientation) of the ship in degrees, considering its current rotation
function Ship:getDirectionAngle()
    -- Calculate the ship's direction angle based on its velocity direction and rotation
    local shipDirection = self:getShipDirection()
    local directionAngle = (math.deg(shipDirection - self.rotation) + 90) % 360
    -- Adjust the angle to be within the range [-180, 180]
    if directionAngle > 180 then
        directionAngle = directionAngle - 360
    end

    return directionAngle
end

-- Steering command for the next update: -1 is full left, 1 is full right
function Ship:steer(amount)
    self.steerInput = clamp(amount, -1, 1)
end

-- Throttle command for the next update, from 0 (off) to 100 (full thrust)
function Ship:accelerate(amount)
    self.throttleInput = clamp(amount or Race.FULL_THROTTLE, 0, Race.FULL_THROTTLE)
end

-- Brake command for the next update: 0 is off, 1 is full braking
function Ship:brake(amount)
    self.brakeInput = clamp(amount or 1, 0, 1)
end

-- Advances the ship's clock and fades its trail. It is separate from update() so it can keep going
-- (the trail fades out) even when the ship no longer moves, for example after the racer has finished.
function Ship:updateEffects(dt)
    self.clock = self.clock + dt
    self.appliedThrottle = 0 -- The engine is off unless update() runs after this (not in the pits, nor after the finish)

    -- The flame grows and shrinks smoothly toward the throttle of the last update; if the ship is no longer
    -- updated (the racer has finished) the target is gone and the flame fades out
    self.flame = self.flame + (self.flameTarget - self.flame) * (1 - math.exp(-Effects.FLAME_RESPONSE * dt))
    self.flameTarget = 0
    while self.trail[1] and self.clock - self.trail[1].born > Effects.TRAIL_LIFETIME do
        table.remove(self.trail, 1)
    end
end

-- This update method advances the ship's physics by dt, using the commands received since the last update
function Ship:update(dt)
    self.wasTouching = self.isTouching
    self.isTouching = false

    -- Rotation with inertia: the turn rate follows the steering smoothly, and drops a little at high speed
    local speedRatio = math.min(self:getSpeed() / self.referenceSpeed, 1)
    local maxTurnRate = math.rad(self.turnSpeed) * (1 - self.turnSpeedLoss * speedRatio)
    local turnBlend = 1 - math.exp(-self.turnResponse * dt)
    self.angularVelocity = self.angularVelocity + (self.steerInput * maxTurnRate - self.angularVelocity) * turnBlend
    self.rotation = self.rotation + self.angularVelocity * dt

    -- Unit vectors pointing where the ship faces and to its right
    local forwardX, forwardY = math.sin(self.rotation), -math.cos(self.rotation)
    local rightX, rightY = math.cos(self.rotation), math.sin(self.rotation)

    -- The boost needs energy in the bar and fuel in the tank. After the bar goes empty it stays locked until it
    -- has recharged a little, so that it does not flicker on and off.
    if self.boostEnergy <= 0 then
        self.boostLocked = true
    elseif self.boostLocked and self.boostEnergy >= self.boostMinEnergy then
        self.boostLocked = false
    end
    local wasBoosting = self.boostActive
    self.boostActive = self.boostInput and not self.boostLocked and self.boostEnergy > 0 and self.fuel > 0
    if self.boostActive and not wasBoosting then
        self.boostCount = self.boostCount + 1
        -- A small leap when the boost starts, only after a rest: the leap burns no fuel and makes no heat, so giving
        -- it at every press would make tapping the key better than holding it
        if self.boostIdle >= self.boostKickRest - 1e-9 then -- The margin makes up for the adding of the steps
            self.velocity.x = self.velocity.x + forwardX * self.boostKick
            self.velocity.y = self.velocity.y + forwardY * self.boostKick
            self.boostEnergy = math.max(0, self.boostEnergy - self.boostKickCost)
        end
    end

    -- Thrust along the heading: it burns fuel, and with an empty tank only a fraction of it is left.
    -- While boosting the engine is at full throttle, with more thrust and a faster fuel burn.
    local throttle = self.throttleInput / Race.FULL_THROTTLE -- From 0 to 1
    local thrustFactor, fuelFactor = 1, 1
    if self.boostActive then
        throttle = 1
        thrustFactor = 1 + self.boostThrust
        fuelFactor = self.boostFuelFactor
    end
    self.appliedThrottle = throttle
    if throttle > 0 then
        local thrust = self:getFullThrust(self:getSpeed()) * thrustFactor * throttle * self:getThrustFactor()
        self.velocity.x = self.velocity.x + forwardX * thrust * dt
        self.velocity.y = self.velocity.y + forwardY * thrust * dt

        self.fuel = math.max(0, self.fuel - self.fuelUse * self.rocket.fuelUse * fuelFactor * throttle * dt)
        if self.fuel <= 0 then
            self.hasRunDry = true
        end
    end

    -- The heat of the engine, like the wear of a tyre: it rises when the throttle is above the threshold of the rocket
    -- and falls when it is below, along a curve that is not linear (the further from the threshold, the faster).
    -- The boost heats much more.
    local rocket = self.rocket
    local heatChange
    if throttle > rocket.heatThreshold then
        local excess = (throttle - rocket.heatThreshold) / (1 - rocket.heatThreshold)
        heatChange = self.heatRise * rocket.heatRate * excess * excess
    else
        local deficit = (rocket.heatThreshold - throttle) / rocket.heatThreshold
        heatChange = -self.heatFall * rocket.coolRate * deficit * deficit
    end
    if self.boostActive then
        heatChange = heatChange + self.boostHeat * rocket.heatRate
    end
    self.heat = math.max(0, math.min(Ship.MAX_HEAT, self.heat + heatChange * dt))
    self.maxHeat = math.max(self.maxHeat, self.heat)

    -- The bar drains while boosting and recharges by itself when the boost is not used
    if self.boostActive then
        self.boostIdle = 0
        self.boostEnergy = math.max(0, self.boostEnergy - self.boostDrain * dt)
        self.speedBonus = self.boostSpeedBonus
    else
        self.boostIdle = self.boostIdle + dt
        self.boostEnergy = math.min(self.boostCapacity, self.boostEnergy + self.boostRecharge * dt)
        self.speedBonus = math.max(0, self.speedBonus - self.boostSpeedBonus / self.boostDecay * dt)
    end

    -- Braking removes speed without changing direction (it never reverses the ship)
    if self.brakeInput > 0 then
        local speed = self:getSpeed()
        if speed > 0 then
            local scale = math.max(0, speed - self.brakePower * self.brakeInput * dt) / speed
            self.velocity.x = self.velocity.x * scale
            self.velocity.y = self.velocity.y * scale
        end
    end

    -- Drag slows the ship along its heading; grip cancels the sideways sliding
    -- (both are exponential decays, so they don't depend on the frame rate)
    local forwardSpeed = self.velocity.x * forwardX + self.velocity.y * forwardY
    local sidewaysSpeed = self.velocity.x * rightX + self.velocity.y * rightY
    forwardSpeed = forwardSpeed * math.exp(-self.frictionCoefficient * dt)
    sidewaysSpeed = sidewaysSpeed * math.exp(-self.grip * dt)
    self.velocity.x = forwardX * forwardSpeed + rightX * sidewaysSpeed
    self.velocity.y = forwardY * forwardSpeed + rightY * sidewaysSpeed

    -- The top speed comes from thrust against drag. Only the boost, whose extra thrust would go much further, is held
    -- to a bit more than the top speed of the engine, a margin that runs out after it; and there is a safety ceiling.
    local speedLimit = self.speedCeiling
    if self.speedBonus > 0 then
        speedLimit = math.min(speedLimit, self.maxSpeed + self.speedBonus)
    end
    local speed = self:getSpeed()
    if speed > speedLimit then
        local scaleFactor = speedLimit / speed
        self.velocity.x = self.velocity.x * scaleFactor
        self.velocity.y = self.velocity.y * scaleFactor
    end

    -- Update ship's x and y position based on current velocity
    self.x = self.x + self.velocity.x * dt
    self.y = self.y + self.velocity.y * dt

    -- Exhaust trail and flame: only while thrusting or boosting
    self.flameTarget = self.boostActive and 1 or self.throttleInput / Race.FULL_THROTTLE
    if self.throttleInput > 0 or self.boostActive then
        table.insert(self.trail, { x = self.x, y = self.y, born = self.clock })
    end

    -- Commands last for one update: controllers send them again every frame
    self.steerInput = 0
    self.throttleInput = 0
    self.brakeInput = 0
    self.boostInput = false
end

-- Keeps the ship inside a rectangle: when it reaches an edge it bounces back, losing some speed
function Ship:keepInside(left, top, right, bottom)
    local radius = self.radius
    local bounce = self.bounce

    if self.x < left + radius then
        self.x = left + radius
        self.velocity.x = math.abs(self.velocity.x) * bounce
    elseif self.x > right - radius then
        self.x = right - radius
        self.velocity.x = -math.abs(self.velocity.x) * bounce
    end

    if self.y < top + radius then
        self.y = top + radius
        self.velocity.y = math.abs(self.velocity.y) * bounce
    elseif self.y > bottom - radius then
        self.y = bottom - radius
        self.velocity.y = -math.abs(self.velocity.y) * bounce
    end
end

-- Bounces the ship off a rectangle ({ x, y, width, height }) and returns true if they were touching.
-- The ship counts as a circle: it is pushed out of the rectangle and loses part of the speed it had against it.
function Ship:collideWithRect(rect)
    local radius = self.hitRadius
    local closestX = clamp(self.x, rect.x, rect.x + rect.width)
    local closestY = clamp(self.y, rect.y, rect.y + rect.height)
    local dx = self.x - closestX
    local dy = self.y - closestY
    local distanceSquared = dx * dx + dy * dy
    if distanceSquared >= radius * radius then
        return false
    end

    local normalX, normalY, push
    if distanceSquared > 0 then
        -- Touching from outside: push away along the line from the closest point to the ship's center
        local distance = math.sqrt(distanceSquared)
        normalX, normalY = dx / distance, dy / distance
        push = radius - distance
    else
        -- The center is inside the rectangle: leave through the nearest side
        local toLeft = self.x - rect.x
        local toRight = rect.x + rect.width - self.x
        local toTop = self.y - rect.y
        local toBottom = rect.y + rect.height - self.y
        local nearest = math.min(toLeft, toRight, toTop, toBottom)
        if nearest == toLeft then
            normalX, normalY = -1, 0
        elseif nearest == toRight then
            normalX, normalY = 1, 0
        elseif nearest == toTop then
            normalX, normalY = 0, -1
        else
            normalX, normalY = 0, 1
        end
        push = nearest + radius
    end

    self.x = self.x + normalX * push
    self.y = self.y + normalY * push

    -- If the ship was moving against the surface, reverse that part of its velocity, keeping a fraction of it
    local speedAgainst = self.velocity.x * normalX + self.velocity.y * normalY
    if speedAgainst < 0 then
        local change = (1 + self.bounce) * speedAgainst
        self.velocity.x = self.velocity.x - change * normalX
        self.velocity.y = self.velocity.y - change * normalY
    end

    if not self.wasTouching then
        self.hitCount = self.hitCount + 1 -- A new impact, not a contact that was already going on
        self.wasTouching = true -- (so touching two obstacles at once counts once)
    end
    self.isTouching = true
    self.lastHitTime = self.clock
    return true
end

-- This line returns the Ship table to make the class available for import and use in other files.
return Ship