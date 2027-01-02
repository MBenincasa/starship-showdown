-- How many laps the player's fuel lasts, now and with the fill planned at the pits. It is what the HUD shows, not a
-- rule of the race: the simulation does not use it.
local Rockets = require("src.data.rockets")

local FuelRange = {} -- Declaration of an empty table named "FuelRange"

local ALERT_LAPS = 1.5 -- Laps left in the tank under which it is time to pit: one lap, and half of margin
local ALERT_RATIO = 0.2 -- The same as a share of the tank, used until a lap has been measured

-- Returns what to tell the player about the fuel: tank, how many laps what is in it lasts, against the laps left in
-- the race; fill, the same for the level planned at the pits, with the planned rocket (nil without a plan). tankIsEnough
-- and fillIsEnough tell if that gets to the finish. tankLaps, fillLaps and lapsLeft are the numbers behind the texts.
-- Before a lap has been completed there is nothing to go by.
function FuelRange.get(racer)
    local ship, plan = racer.ship, racer.commands
    local perLap = racer.log:getFuelPerLap(ship.rocket)
    if not perLap or perLap <= 0 then
        return { tank = "-" }
    end

    local lapsLeft = racer.progress:getLapsLeft()
    local laps = ship.fuel / perLap
    local range = {
        tank = string.format("%.1f of %.1f laps", laps, lapsLeft), tankLaps = laps, tankIsEnough = laps >= lapsLeft,
        lapsLeft = lapsLeft,
    }
    if plan and plan.pitFuel and plan.pitFuel > 0 then
        local rocket = plan.pitRocket and Rockets.find(plan.pitRocket) or ship.rocket
        -- A stop fills up to the level: it takes nothing away from a tank that has more
        local fillLaps = math.max(ship.fuel, ship.tank * plan.pitFuel) / racer.log:getFuelPerLap(rocket)
        range.fill = string.format("%d%% = %.1f laps", math.floor(plan.pitFuel * 100 + 0.5), fillLaps)
        range.fillLaps, range.fillIsEnough = fillLaps, fillLaps >= lapsLeft
    end
    return range
end

-- Returns true if the fuel does not get to the finish and there is little more than a lap of it left.
function FuelRange.isLow(racer)
    local range = FuelRange.get(racer)
    if range.tankLaps then
        return not range.tankIsEnough and range.tankLaps < ALERT_LAPS
    end
    return racer.ship:getFuelRatio() <= ALERT_RATIO
end

return FuelRange -- Return the FuelRange table to make the module available for import and use in other files.
