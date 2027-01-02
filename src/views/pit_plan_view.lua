-- The pits panel, at the bottom right. Out of a stop it is the plan for the next one: how much fuel to take and how long
-- it would last, the rocket, and the seconds the stop would take if it started now. During a stop the same panel grows
-- and shows what is being done and how much is left, so that nothing covers the track.
local Parts = require("src.views.hud_parts")
local FuelRange = require("src.views.fuel_range")
local PitStop = require("src.sim.pit_stop")
local Rockets = require("src.data.rockets")

local PitPlan = {} -- Declaration of an empty table named "PitPlan"

PitPlan.RECT = { x = 1650, y = 900, width = 250, height = 160 }
PitPlan.STOP_RECT = { x = 1650, y = 860, width = 250, height = 200 } -- Taller, with the same bottom edge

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

-- Returns what the panel shows while a racer is being serviced, nil otherwise: the seconds left, the progress of the
-- stop (0 to 1), the work on the tank (fuel, nil if none), on the engine (heat, nil if none, or rocket, the new one)
-- and whether the driver can leave.
function PitPlan.getStop(racer)
    local stop, tank = racer.pitStop, racer.ship.tank
    if not stop.active then
        return nil
    end

    local function percent(value)
        return math.floor(value + 0.5) .. "%"
    end
    local state = {
        seconds = math.max(0, stop.duration - stop.elapsed),
        progress = math.min(stop.elapsed / stop.duration, 1),
        rocket = stop.newRocket, canLeave = stop:canLeave(),
    }
    if stop.fuelToAdd > 0 then
        state.fuel = percent(stop.startFuel / tank * 100) .. " > " .. percent((stop.startFuel + stop.fuelToAdd) / tank * 100)
    end
    if stop.startHeat > 0.5 and not stop.newRocket then -- A replaced engine is not cooled
        state.heat = percent(stop.startHeat) .. " > 0%"
    end
    return state
end

local function drawStop(stop, racers)
    local x, y, width = PitPlan.STOP_RECT.x, PitPlan.STOP_RECT.y, PitPlan.STOP_RECT.width

    Parts.beginPanel(PitPlan.STOP_RECT, racers, Parts.WARNING)
    Parts.pitIcon(x + 32, y + 28, 11, Parts.WARNING)
    Parts.text("PIT STOP", x + 54, y + 18, 18, Parts.WARNING)
    Parts.text(string.format("%.1f s", stop.seconds), x + 140, y + 10, 30, Parts.WHITE, "right", width - 158)

    Parts.fuelIcon(x + 36, y + 70, 14, Parts.FUEL)
    Parts.text(stop.fuel or "no fuel", x + 62, y + 58, 24, stop.fuel and Parts.WHITE or Parts.DIM)

    if stop.rocket then
        Parts.badge(x + 36, y + 110, 15, stop.rocket)
        Parts.text("fit " .. stop.rocket.name, x + 62, y + 96, 24, stop.rocket.color)
    else
        Parts.heatIcon(x + 36, y + 110, 14, Parts.HEAT)
        Parts.text(stop.heat or "engine ok", x + 62, y + 98, 24, stop.heat and Parts.WHITE or Parts.DIM)
    end

    local barWidth = width - 36
    Parts.color(Parts.WHITE, 0.12)
    love.graphics.rectangle("fill", x + 18, y + 138, barWidth, 14, 4, 4)
    local filled = barWidth * stop.progress
    if filled >= 1 then -- A rounded rectangle thinner than a pixel comes out as a stray triangle
        Parts.color(Parts.WARNING)
        love.graphics.rectangle("fill", x + 18, y + 138, filled, 14, 4, 4)
    end

    Parts.text(stop.canLeave and "Q - leave now" or "wait for the new rocket", x, y + 164, 18,
        stop.canLeave and Parts.DIM or Parts.WARNING, "center", width)
    Parts.endPanel()
end

function PitPlan.draw(player, racers)
    local stop = PitPlan.getStop(player)
    if stop then
        drawStop(stop, racers)
        return
    end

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
