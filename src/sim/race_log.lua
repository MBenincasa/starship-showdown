-- What a racer did in the race, lap by lap and stop by stop, for the report written at the end (see
-- src/tools/race_report.lua). It only looks at the racer: it changes nothing.
local Race = require("src.config.race")

local RaceLog = {} -- Declaration of an empty table named "RaceLog"
RaceLog.__index = RaceLog

function RaceLog.new()
    local self = setmetatable({}, RaceLog)
    self.laps = {} -- One entry per completed lap (see closeLap)
    self.stops = {} -- One entry per stop in the pits
    self.current = nil -- What is being measured of the lap in progress
    self.openStop = nil -- The stop going on
    self.lastHits = 0 -- Hits of the ship when the last lap was closed
    self.lastFuel = nil -- Fuel in the tank at the last update
    return self
end

-- Adds the lap just completed to the list.
function RaceLog:closeLap(ship, checkpointTimes)
    local current = self.current
    local seconds = 0
    for _, time in ipairs(checkpointTimes) do
        seconds = seconds + time
    end
    self.laps[#self.laps + 1] = {
        seconds = seconds, -- Stops and penalties included
        startRocket = current.startRocket, rocket = ship.rocket.id, -- Different if it was changed in this lap
        fuel = ship:getFuelRatio(), -- At the end of the lap, from 0 to 1
        burnt = current.burnt, -- Fuel burnt in the lap, as a rocket with fuelUse 1 would have
        heat = ship.heat, maxHeat = current.maxHeat, -- At the end of the lap and the highest, from 0 to 100
        boostSeconds = current.boostSeconds,
        throttleSeconds = current.throttleSeconds, -- Time with the engine pushing
        respawns = current.respawns,
        hits = ship.hitCount - self.lastHits,
        stop = current.stop, -- The stop made in this lap, if any
    }
    self.lastHits = ship.hitCount
    self.current = nil
end

-- To call after every update of the racer, with the time it took.
function RaceLog:update(racer, dt)
    local ship, pitStop, progress = racer.ship, racer.pitStop, racer.progress
    self.current = self.current
        or { startRocket = ship.rocket.id, maxHeat = 0, boostSeconds = 0, throttleSeconds = 0, respawns = 0, burnt = 0 }
    local current = self.current

    -- What is gone from the tank since the last update; the refuelling only adds to it, so it does not count
    local gone = (self.lastFuel or ship.fuel) - ship.fuel
    if gone > 0 then
        current.burnt = current.burnt + gone / ship.rocket.fuelUse
    end
    self.lastFuel = ship.fuel

    if pitStop.active then
        if not self.openStop then
            self.openStop = {
                lap = progress.lap, rocketFrom = ship.rocket.id,
                fuelBefore = pitStop.startFuel / ship.tank, heatBefore = pitStop.startHeat,
            }
        end
    else
        if self.openStop then
            local stop = self.openStop
            stop.seconds, stop.rocketTo = pitStop.elapsed, ship.rocket.id
            stop.fuelAfter = ship:getFuelRatio()
            self.stops[#self.stops + 1] = stop
            current.stop, self.openStop = stop, nil
        end
        if ship.boostActive then
            current.boostSeconds = current.boostSeconds + dt
        end
        if ship.appliedThrottle > 0 then
            current.throttleSeconds = current.throttleSeconds + dt
        end
        if racer.commands and racer.commands.respawn then
            current.respawns = current.respawns + 1
        end
    end
    current.maxHeat = math.max(current.maxHeat, ship.heat)

    if #progress.lapTimes > #self.laps then
        self:closeLap(ship, progress.lapTimes[#progress.lapTimes])
    end
end

-- Returns the fuel a lap is expected to take with the given rocket: the average of the last laps completed, leaving
-- out the first, which starts from the grid, once there are others. Returns nil before the first lap is completed.
function RaceLog:getFuelPerLap(rocket)
    local count = #self.laps
    if count == 0 then
        return nil
    end
    local first = math.max(math.min(2, count), count - Race.FUEL_RANGE_LAPS + 1)
    local burnt = 0
    for index = first, count do
        burnt = burnt + self.laps[index].burnt
    end
    return burnt / (count - first + 1) * rocket.fuelUse
end

return RaceLog -- Return the RaceLog table to make the module available for import and use in other files.
