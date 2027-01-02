-- The plan for the next stop, above the minimap: how much fuel to take and how long it would last, the rocket, and the
-- seconds the stop would take if it started now.
local Parts = require("src.views.hud_parts")
local FuelRange = require("src.views.fuel_range")
local PitStop = require("src.sim.pit_stop")
local Rockets = require("src.data.rockets")

local PitPlan = {} -- Declaration of an empty table named "PitPlan"

PitPlan.RECT = { x = 1650, y = 722, width = 250, height = 160 }

-- Returns what the panel shows for a racer: fill (the level asked for), laps (how many the tank would last after the
-- stop, nil until a lap is measured) with lapsAreEnough, the rocket after the stop, isChange and seconds (nil if a
-- stop would do nothing).
function PitPlan.getPlan(racer)
    local ship, commands = racer.ship, racer.commands or {}
    local range = FuelRange.get(racer)
    local fill = commands.pitFuel
    local rocket = commands.pitRocket and Rockets.find(commands.pitRocket) or ship.rocket
    local seconds = PitStop.getDuration(ship, commands)
    return {
        fill = not fill and "-" or (fill > 0 and (math.floor(fill * 100 + 0.5) .. "%") or "no fuel"), -- Nothing chosen before the start
        laps = range.fillLaps, lapsAreEnough = range.fillIsEnough,
        rocket = rocket, isChange = rocket ~= ship.rocket,
        seconds = seconds > 0 and seconds or nil,
    }
end

function PitPlan.draw(player, racers)
    local plan = PitPlan.getPlan(player)
    local x, y, width = PitPlan.RECT.x, PitPlan.RECT.y, PitPlan.RECT.width

    Parts.beginPanel(PitPlan.RECT, racers, Parts.WARNING)
    Parts.pitIcon(x + 32, y + 28, 11, Parts.WARNING)
    Parts.text("PIT PLAN", x + 54, y + 18, 18, Parts.DIM)
    Parts.text("[F]  [E]", x + 130, y + 19, 16, Parts.DIM, "right", width - 148)

    Parts.fuelIcon(x + 36, y + 70, 14, Parts.FUEL)
    Parts.text(plan.fill, x + 62, y + 58, 26)
    if plan.laps then
        Parts.text(string.format("%.1f laps", plan.laps), x + 130, y + 64, 18,
            plan.lapsAreEnough and Parts.FUEL or Parts.WHITE, "right", width - 148)
    end

    Parts.badge(x + 36, y + 120, 15, plan.rocket)
    Parts.text(plan.rocket.name, x + 62, y + 106, 26, plan.isChange and plan.rocket.color or Parts.WHITE)
    if plan.seconds then
        Parts.text(string.format("%.1f s", plan.seconds), x + 160, y + 111, 18, Parts.DIM, "right", width - 178)
    end
    Parts.endPanel()
end

return PitPlan -- Return the PitPlan table to make the module available for import and use in other files.
