-- A pit stop: a racer that slows down inside the pit zone and presses the pit key is serviced. The ship is held still until the work is done,
-- and the services go on at the same time:
--   - the engine: either it is cooled (the heat goes down to zero) or, if the driver asked for another rocket, it is
--     replaced. A replaced engine is not cooled: the new one is fitted cold, so the change does not wait for the
--     old engine to cool down. Cooling takes a short time that depends on the heat, the change of rocket much longer.
--   - the tank, which is filled up to the level the driver asked for.
-- The stop lasts as long as the longest of the services, and the driver can end it earlier with the pit key, keeping
-- what has been done so far. A change of rocket cannot be interrupted: the ship waits for it. The boost bar fills up during the whole stop. Refuelling
-- is not compulsory: a ship can stop only to cool, or only to change the rocket.
-- The driver can still choose another rocket (or give up the change) while it goes on.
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
    self.startHeat = 0 -- Heat of the engine when the cooling started
    self.coolingStart = 0 -- Seconds of the stop already gone when the cooling started
    self.startFuel = 0 -- Fuel in the tank when the stop started
    self.startBoost = 0 -- Energy in the boost bar when the stop started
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

-- Returns the rocket the driver asks to fit, or nil if it is the one already on the ship (or none, or unknown).
local function requestedRocket(ship, commands)
    local rocket = commands.pitRocket and Rockets.find(commands.pitRocket) or nil
    return rocket ~= ship.rocket and rocket or nil
end

-- Returns the seconds it takes to cool an engine with the given heat.
local function coolingTime(heat)
    return heat >= Pit.MIN_HEAT and heat / Pit.COOL_RATE or 0
end

-- Returns what a stop would do now: the fuel to take up to the level the driver asked for (commands.pitFuel, a
-- fraction of the tank), the rocket to fit (commands.pitRocket, an id; nil to keep the current one) and the
-- seconds of cooling.
local function workToDo(ship, commands)
    local target = ship.tank * math.max(0, math.min(commands.pitFuel or 1, 1))
    local fuelToAdd = math.max(0, target - ship.fuel)
    if fuelToAdd < Pit.MIN_FUEL then
        fuelToAdd = 0
    end

    return fuelToAdd, requestedRocket(ship, commands), coolingTime(ship.heat)
end

-- Returns the seconds of the work on the engine and of the refuelling. The new engine is fitted cold, so with a change
-- of rocket there is no cooling to wait for.
local function serviceTimes(fuelToAdd, newRocket, coolTime)
    return Pit.FIXED_SECONDS + (newRocket and Pit.ROCKET_CHANGE_SECONDS or coolTime), fuelToAdd / Pit.REFUEL_RATE
end

-- Returns the seconds a stop would take if it started now, 0 if there is nothing to do.
function PitStop.getDuration(ship, commands)
    if not PitStop.hasWork(ship, commands) then
        return 0
    end
    return math.max(serviceTimes(workToDo(ship, commands)))
end

-- Returns true if there is something a stop would do.
function PitStop.hasWork(ship, commands)
    local fuelToAdd, newRocket, coolTime = workToDo(ship, commands)
    return fuelToAdd > 0 or newRocket ~= nil or coolTime > 0
end

-- Starts a stop if the ship is slow enough inside the pit zone and there is something to do. It is called when the
-- driver presses the pit key. Returns true if a stop started.
function PitStop:tryStart(zone, ship, commands)
    if self.active or not PitStop.isInside(zone, ship) or ship:getSpeed() >= Pit.MAX_SPEED
        or not PitStop.hasWork(ship, commands) then
        return false
    end
    local fuelToAdd, newRocket, coolTime = workToDo(ship, commands)

    self.active = true
    self.elapsed = 0
    self.startFuel = ship.fuel
    self.startBoost = ship.boostEnergy
    self.fuelToAdd = fuelToAdd
    self.newRocket = newRocket
    self.startHeat = ship.heat
    self.coolingStart = 0
    self.engineDuration, self.refuelDuration = serviceTimes(fuelToAdd, newRocket, coolTime)
    self.duration = math.max(self.engineDuration, self.refuelDuration) -- The services go on together
    ship.velocity.x, ship.velocity.y = 0, 0
    return true
end

-- The driver chose another rocket, or gave up the change, during the stop: the work on the engine starts again now.
function PitStop:replan(ship, newRocket)
    self.newRocket = newRocket
    if newRocket then
        -- Never shorter than a stop that had the change from the start
        self.engineDuration = math.max(Pit.FIXED_SECONDS + Pit.ROCKET_CHANGE_SECONDS, self.elapsed + Pit.ROCKET_CHANGE_SECONDS)
    else
        local coolTime = coolingTime(ship.heat)
        self.startHeat = ship.heat
        self.coolingStart = self.elapsed
        self.engineDuration = math.max(Pit.FIXED_SECONDS + coolTime, self.elapsed + coolTime)
    end
    self.duration = math.max(self.engineDuration, self.refuelDuration)
end

-- Returns true if the driver can leave now: not while the rocket is being changed.
function PitStop:canLeave()
    return self.active and not self.newRocket
end

-- Ends the stop and counts it: the ship is free to go.
function PitStop:finish()
    self.active = false
    self.newRocket = nil
    self.stops = self.stops + 1
    self.totalSeconds = self.totalSeconds + self.elapsed
end

-- Advances the stop by dt. commands is what the driver asks now (nil to keep the plan). Returns true while the ship
-- is being serviced (including the frame in which the stop ends), false if there is no stop going on.
function PitStop:update(ship, dt, commands)
    if not self.active then
        return false
    end

    if commands then
        local newRocket = requestedRocket(ship, commands)
        if newRocket ~= self.newRocket then
            self:replan(ship, newRocket)
        end
        if commands.pitKey and self:canLeave() then
            self:finish() -- The driver leaves early: fuel and heat stay where they are
            return true
        end
    end

    ship.velocity.x, ship.velocity.y = 0, 0
    self.elapsed = math.min(self.elapsed + dt, self.duration)
    -- The engine: it is cooled, and the heat goes down to zero. A replaced engine is not cooled, it stays as it is
    -- until the new one, which is cold, is fitted at the end of the stop.
    if not self.newRocket then
        local span = self.engineDuration - self.coolingStart
        local done = span > 0 and math.min((self.elapsed - self.coolingStart) / span, 1) or 1
        ship.heat = self.startHeat * (1 - done)
    end
    -- The tank fills up at the same time
    ship.fuel = math.min(ship.tank, self.startFuel + math.min(self.fuelToAdd, self.elapsed * Pit.REFUEL_RATE))
    ship.boostEnergy = math.min(ship.boostCapacity, ship.boostEnergy + Pit.BOOST_RECHARGE_RATE * dt) -- The boost bar fills up too

    if self.elapsed >= self.duration then
        ship.heat = 0
        ship.fuel = math.min(ship.tank, self.startFuel + self.fuelToAdd)
        if self.newRocket then
            ship:setRocket(self.newRocket)
            -- The new engine may have a bigger bar: it has been filling for the whole stop too
            ship.boostEnergy = math.min(ship.boostCapacity, self.startBoost + self.elapsed * Pit.BOOST_RECHARGE_RATE)
        end
        self:finish()
    end
    return true
end

return PitStop -- Return the PitStop table to make the class available for import and use in other files.