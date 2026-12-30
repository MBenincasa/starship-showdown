-- A pit stop: a racer that stops inside the pit zone is serviced. The ship is held still until the work is done,
-- and the services go on at the same time:
--   - the engine: either it is cooled (the heat goes down to zero) or, if the driver asked for another rocket, it is
--     replaced. A replaced engine is not cooled: the new one is fitted cold, so the change does not wait for the
--     old engine to cool down. Cooling takes a short time that depends on the heat, the change of rocket a little longer.
--   - the tank, which is filled up to the level the driver asked for.
-- The stop lasts as long as the longest of the services. The boost bar fills up during the whole stop. Refuelling
-- is not compulsory: a ship can stop only to cool, or only to change the rocket.
local Pit = require("src.config.pit")
local Rockets = require("src.data.rockets")

local PitStop = {} -- Declaration of an empty table named "PitStop"
PitStop.__index = PitStop

function PitStop.new()
    local self = setmetatable({}, PitStop)
    self.active = false -- True while the ship is being serviced
    self.elapsed = 0 -- Seconds of the current stop done so far
    self.duration = 0 -- Seconds the current stop takes
    self.engineDuration = 0 -- Seconds the work on the engine takes (cooling, or the change of rocket)
    self.refuelDuration = 0 -- Seconds the refuelling takes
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
    -- The new engine is fitted cold, so with a change of rocket there is no cooling to wait for
    self.engineDuration = Pit.FIXED_SECONDS + (newRocket and Pit.ROCKET_CHANGE_SECONDS or coolTime)
    self.refuelDuration = fuelToAdd / Pit.REFUEL_RATE
    self.duration = math.max(self.engineDuration, self.refuelDuration) -- The services go on together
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
    -- The engine: it is cooled, and the heat goes down to zero. A replaced engine is not cooled, it stays as it is
    -- until the new one, which is cold, is fitted at the end of the stop.
    if not self.newRocket then
        ship.heat = self.startHeat * (1 - math.min(self.elapsed / self.engineDuration, 1))
    end
    -- The tank fills up at the same time
    ship.fuel = math.min(ship.tank, self.startFuel + math.min(self.fuelToAdd, self.elapsed * Pit.REFUEL_RATE))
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