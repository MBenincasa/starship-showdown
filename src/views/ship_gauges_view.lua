-- Draws the three gauges that follow the player's ship: fuel, heat and boost. In a race the eyes are on the ship, so
-- what has to be read at a glance is here, as three small bars without numbers: the color says which is which, and a
-- bar blinking red says there is a problem.
local FuelRange = require("src.views.fuel_range")
local Screen = require("src.screen")

local ShipGauges = {} -- Declaration of an empty table named "ShipGauges"

local BAR_WIDTH = 56 -- px
local BAR_HEIGHT = 6 -- px
local BAR_GAP = 3 -- px between two bars
local OFFSET = 34 -- px from the center of the ship to the first bar: just clear of the hull, whatever its rotation
local BLINKS_PER_SECOND = 3
local FUEL_ALERT_LAPS = 1.5 -- Laps left in the tank under which it is time to pit: one lap, and half of margin
local FUEL_ALERT_RATIO = 0.2 -- The same as a share of the tank, used until a lap has been measured

local BACK_COLOR = { 0, 0, 0, 0.65 } -- Dark, to stand out on the pit zone and on the obstacles too
local ALERT_COLOR = { 1, 0.15, 0.1 }
local FUEL_COLOR = { 0.4, 0.9, 0.5 }
local HEAT_COLOR = { 1, 0.6, 0.15 }
local BOOST_COLOR = { 0.4, 0.7, 1 }
local BOOST_LOCKED_COLOR = { 0.5, 0.52, 0.58 }
local TICK_COLOR = { 1, 1, 1, 0.8 }

-- Returns true if the fuel does not get to the finish and there is little more than a lap of it left.
local function isFuelLow(racer)
    local range = FuelRange.get(racer)
    if range.tankLaps then
        return not range.tankIsEnough and range.tankLaps < FUEL_ALERT_LAPS
    end
    return racer.ship:getFuelRatio() <= FUEL_ALERT_RATIO
end

-- Returns the bars of a racer from the top: how full each one is (0 to 1), its color, whether it is in trouble and,
-- for the heat, where the engine starts to lose thrust (0 to 1).
function ShipGauges.getBars(racer)
    local ship = racer.ship
    return {
        { name = "fuel", ratio = ship:getFuelRatio(), color = FUEL_COLOR, alert = isFuelLow(racer) },
        {
            name = "heat", ratio = ship:getHeatRatio(), color = HEAT_COLOR,
            alert = ship.heat >= ship:getWarningHeat(), tick = ship:getWarningHeat() / ship.MAX_HEAT,
        },
        { name = "boost", ratio = ship:getBoostRatio(), color = ship.boostLocked and BOOST_LOCKED_COLOR or BOOST_COLOR, alert = false },
    }
end

-- Draws the bars under the ship, or above it when it is too close to the bottom of the arena.
function ShipGauges.draw(racer)
    if racer.progress.isFinished then
        return
    end

    local ship = racer.ship
    local bars = ShipGauges.getBars(racer)
    local height = #bars * BAR_HEIGHT + (#bars - 1) * BAR_GAP
    local x = math.max(0, math.min(ship.x - BAR_WIDTH / 2, Screen.WIDTH - BAR_WIDTH))
    local y = ship.y + OFFSET
    if y + height > Screen.HEIGHT then
        y = ship.y - OFFSET - height
    end

    local isLit = math.floor(ship.clock * BLINKS_PER_SECOND * 2) % 2 == 0 -- The clock of the ship: it stops on pause
    for index, bar in ipairs(bars) do
        local barY = y + (index - 1) * (BAR_HEIGHT + BAR_GAP)
        -- The whole bar blinks, not only its filled part: an empty tank has nothing filled
        love.graphics.setColor(bar.alert and isLit and ALERT_COLOR or BACK_COLOR)
        love.graphics.rectangle("fill", x - 1, barY - 1, BAR_WIDTH + 2, BAR_HEIGHT + 2)
        local filled = BAR_WIDTH * math.max(0, math.min(bar.ratio, 1))
        if filled > 0 then
            love.graphics.setColor(bar.alert and not isLit and ALERT_COLOR or bar.color)
            love.graphics.rectangle("fill", x, barY, filled, BAR_HEIGHT)
        end
        if bar.tick then
            love.graphics.setColor(TICK_COLOR)
            love.graphics.rectangle("fill", x + BAR_WIDTH * bar.tick - 1, barY - 1, 2, BAR_HEIGHT + 2)
        end
    end
    love.graphics.setColor(1, 1, 1)
end

return ShipGauges -- Return the ShipGauges table to make the module available for import and use in other files.
