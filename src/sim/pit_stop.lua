-- A pit stop: a racer that stops inside the pit zone is serviced. The ship is held still until the work is done,
-- and the services go one after the other:
--   1. the engine is cooled, or the rocket is changed if the driver asked for another one. Cooling takes a short
--      time that depends on the heat, the change of rocket a little longer: the heat goes down to zero.
--   2. the tank is filled up to the level the driver asked for.
-- The boost bar fills up during the whole stop. Refuelling is not compulsory: a ship can stop only to cool.
local Pit = require("src.config.pit")
local Rockets = require("src.data.rockets")

local PitStop = {} -- Declaration of an empty table named "PitStop"
PitStop.__index = PitStop

function PitStop.new()
    local self = setmetatable({}, PitStop)
    self.active = false -- True while the ship is being serviced
    self.elapsed = 0 -- Seconds of the current stop done so far
    self.duration = 0 -- Seconds the current stop takes
    self.coolingDuration = 0 -- Seconds of the first phase (cooling or change of rocket)
    self.startHeat = 0 -- Heat of the engine when the stop started
    self.startFuel = 0 -- Fuel in the tank when the stop started
    self.fuelToAdd = 0 -- Fuel that will be put in the tank during the stop
    self.newRocket = nil -- Rocket that will be fitted at the end of the stop, if any
    self.stops = 0 -- Stops completed in the race
    self.totalSeconds = 0 -- Seconds spent in the pits in the race
    return self
end

-- Returns true if the ship is inside the pit zone ({ x, y, width, height }, nil if the track has none).
function PitStop.isInside(zone, ship)
    return zone ~= nil
        and ship.x >= zone.x and ship.x <= zone.x + zone.width
        and ship.y >= zone.y and ship.y <= zone.y + zone.height
end

-- Starts a stop if the ship is almost stopped inside the pit zone and there is something to do: fuel to take up
-- to the level the driver asked for (commands.pitFuel, a fraction of the tank) or a different rocket
-- (commands.pitRocket, an id). Returns true if a stop started.
function PitStop:tryStart(zone, ship, commands)
    if self.active or not PitStop.isInside(zone, ship) or ship:getSpeed() >= Pit.MAX_SPEED then
        return false
    end

    local target = ship.tank * math.max(0, math.min(commands.pitFuel or 1, 1))
    local fuelToAdd = math.max(0, target - ship.fuel)
    if fuelToAdd < Pit.MIN_FUEL then
        fuelToAdd = 0
    end

    local newRocket = commands.pitRocket and Rockets.find(commands.pitRocket) or nil
    if newRocket == ship.rocket then
        newRocket = nil
    end

    local coolTime = ship.heat >= Pit.MIN_HEAT and ship.heat / Pit.COOL_RATE or 0
    if fuelToAdd == 0 and not newRocket and coolTime == 0 then
        return false -- Nothing to do: the ship goes on
    end

    self.active = true
    self.elapsed = 0
    self.startFuel = ship.fuel
    self.fuelToAdd = fuelToAdd
    self.newRocket = newRocket
    self.startHeat = ship.heat
    self.coolingDuration = Pit.FIXED_SECONDS + (newRocket and Pit.ROCKET_CHANGE_SECONDS or coolTime)
    self.duration = self.coolingDuration + fuelToAdd / Pit.REFUEL_RATE
    ship.velocity.x, ship.velocity.y = 0, 0
    return true
end

-- Advances the stop by dt. Returns true while the ship is being serviced (including the frame in which the
-- stop ends), false if there is no stop going on.
function PitStop:update(ship, dt)
    if not self.active then
        return false
    end

    ship.velocity.x, ship.velocity.y = 0, 0
    self.elapsed = math.min(self.elapsed + dt, self.duration)
    if self.elapsed < self.coolingDuration then
        -- First phase: the heat goes down to zero (the engine is cooled, or replaced)
        ship.heat = self.startHeat * (1 - self.elapsed / self.coolingDuration)
    else
        -- Second phase: the tank fills up
        ship.heat = 0
        local fuelSeconds = self.elapsed - self.coolingDuration
        ship.fuel = math.min(ship.tank, self.startFuel + math.min(self.fuelToAdd, fuelSeconds * Pit.REFUEL_RATE))
    end
    ship.boostEnergy = math.min(ship.boostCapacity, ship.boostEnergy + Pit.BOOST_RECHARGE_RATE * dt) -- The boost bar fills up too

    if self.elapsed >= self.duration then
        ship.heat = 0
        ship.fuel = math.min(ship.tank, self.startFuel + self.fuelToAdd)
        if self.newRocket then
            ship:setRocket(self.newRocket)
        end
        self.active = false
        self.newRocket = nil
        self.stops = self.stops + 1
        self.totalSeconds = self.totalSeconds + self.duration
    end
    return true
end

return PitStop -- Return the PitStop table to make the class available for import and use in other files.