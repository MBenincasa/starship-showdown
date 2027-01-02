-- The round instrument of the player's ship, bottom left: speed, acceleration and rocket in the middle, the fuel
-- (left), the heat (right) and the boost (inside) as arcs around them, and under it the laps the fuel lasts, the heat
-- and the boost bar with their numbers.
local Parts = require("src.views.hud_parts")
local FuelRange = require("src.views.fuel_range")

local Instrument = {} -- Declaration of an empty table named "Instrument"

Instrument.RECT = { x = 20, y = 690, width = 250, height = 370 }

local CENTER_X, CENTER_Y = 145, 825 -- Of the dial
local OUTER_RADIUS = 110
local OUTER_WIDTH = 16
local INNER_RADIUS = 86
local INNER_WIDTH = 8
local BOOST_SEGMENTS = 14

-- The size of a number under the dial: smaller when it has four characters ("100%"), which would not fit otherwise.
local function numberSize(value)
    return #value > 3 and 28 or 36
end

-- Returns what the instrument writes about the fuel and the heat, and in which colors.
function Instrument.getReadout(racer)
    local ship = racer.ship
    local range = FuelRange.get(racer)
    local readout = { fuelColor = Parts.FUEL, heatColor = Parts.HEAT, heatCaption = "engine heat", heatCaptionColor = Parts.DIM }

    if ship.fuel <= 0 then
        readout.fuel, readout.fuelCaption, readout.fuelColor = "0", "EMPTY", Parts.ALERT
    elseif not range.tankLaps then -- No lap measured yet
        readout.fuel, readout.fuelCaption = math.floor(ship:getFuelRatio() * 100 + 0.5) .. "%", "fuel"
        if FuelRange.isLow(racer) then
            readout.fuelColor = Parts.ALERT
        end
    else
        readout.fuel = string.format("%.1f", range.tankLaps)
        readout.fuelCaption = string.format("laps  /  %.1f to go", range.lapsLeft)
        if not range.tankIsEnough and range.tankLaps < 2 then
            readout.fuelColor = range.tankLaps < 1 and Parts.ALERT or Parts.WARNING
        end
    end

    readout.heat = math.floor(ship:getHeatRatio() * 100 + 0.5) .. "%"
    if ship.heat >= ship:getWarningHeat() then
        readout.heatColor, readout.heatCaption, readout.heatCaptionColor = Parts.ALERT, "losing thrust", Parts.ALERT
    end
    return readout
end

-- Returns the color of the acceleration: plain near the full thrust, yellow when something takes part of it away, red
-- when much of it is gone.
local function accelerationColor(ship)
    if ship.boostActive then
        return Parts.BOOST_ACTIVE
    end
    local ratio = ship:getMaxAccelerationRatio()
    if ratio >= 0.8 then
        return Parts.DIM
    end
    return ratio >= 0.65 and Parts.WARNING or Parts.ALERT
end

-- Draws an arc of the dial from one angle to another, filled up to a ratio (0 to 1) starting from the first angle.
local function drawArc(radius, width, from, to, ratio, color)
    love.graphics.setLineWidth(width)
    Parts.color(Parts.WHITE, 0.1)
    love.graphics.arc("line", "open", CENTER_X, CENTER_Y, radius, from, to, 64)
    ratio = math.max(0, math.min(ratio, 1))
    if ratio > 0.01 then
        Parts.color(color)
        love.graphics.arc("line", "open", CENTER_X, CENTER_Y, radius, from, from + (to - from) * ratio, 64)
    end
    love.graphics.setLineWidth(1)
end

local function drawDial(ship, readout)
    local leftFrom, leftTo = math.pi * 0.75, math.pi * 1.25 + 0.5
    local rightFrom, rightTo = math.pi * 2.25, math.pi * 1.75 - 0.5
    local boostColor = ship.boostLocked and Parts.LOCKED or (ship.boostActive and Parts.BOOST_ACTIVE or Parts.BOOST)

    drawArc(OUTER_RADIUS, OUTER_WIDTH, leftFrom, leftTo, ship:getFuelRatio(), readout.fuelColor)
    drawArc(OUTER_RADIUS, OUTER_WIDTH, rightFrom, rightTo, ship:getHeatRatio(), readout.heatColor)
    drawArc(INNER_RADIUS, INNER_WIDTH, leftFrom, rightFrom, ship:getBoostRatio(), boostColor)

    -- A tick on the heat arc where the engine starts to lose thrust
    local angle = rightFrom + (rightTo - rightFrom) * ship:getWarningHeat() / ship.MAX_HEAT
    local inner, outer = OUTER_RADIUS - OUTER_WIDTH / 2, OUTER_RADIUS + OUTER_WIDTH / 2
    Parts.color(Parts.WHITE)
    love.graphics.setLineWidth(3)
    love.graphics.line(CENTER_X + math.cos(angle) * inner, CENTER_Y + math.sin(angle) * inner,
        CENTER_X + math.cos(angle) * outer, CENTER_Y + math.sin(angle) * outer)
    love.graphics.setLineWidth(1)

    Parts.text(tostring(math.floor(ship:getSpeed() + 0.5)), CENTER_X - 80, CENTER_Y - 46, 58, Parts.WHITE, "center", 160)
    Parts.text("SPEED", CENTER_X - 80, CENTER_Y + 18, 14, Parts.DIM, "center", 160)
    Parts.text("acc " .. math.floor(ship:getAcceleration() + 0.5), CENTER_X - 80, CENTER_Y + 38, 16, accelerationColor(ship),
        "center", 160)
    Parts.badge(CENTER_X, CENTER_Y + 82, 22, ship.rocket)
    return boostColor
end

-- Draws the instrument of the player; racers are all the ships, which must stay visible through it.
function Instrument.draw(player, racers)
    local ship = player.ship
    local readout = Instrument.getReadout(player)

    Parts.beginPanel(Instrument.RECT, racers)
    local boostColor = drawDial(ship, readout)

    Parts.color(Parts.EDGE)
    love.graphics.line(36, 945, 254, 945)
    love.graphics.line(145, 954, 145, 1012)
    love.graphics.line(36, 1020, 254, 1020)

    Parts.fuelIcon(50, 978, 14, readout.fuelColor)
    Parts.text(readout.fuel, 68, 954 + (36 - numberSize(readout.fuel)) / 2, numberSize(readout.fuel), readout.fuelColor)
    Parts.text(readout.fuelCaption, 28, 997, 14, Parts.DIM, "center", 116)
    Parts.heatIcon(167, 978, 14, readout.heatColor)
    Parts.text(readout.heat, 184, 954 + (36 - numberSize(readout.heat)) / 2, numberSize(readout.heat), readout.heatColor)
    Parts.text(readout.heatCaption, 148, 997, 14, readout.heatCaptionColor, "center", 120)

    Parts.boostIcon(52, 1039, 12, boostColor)
    local segmentWidth = (136 - (BOOST_SEGMENTS - 1) * 3) / BOOST_SEGMENTS
    local lit = math.floor(ship:getBoostRatio() * BOOST_SEGMENTS + 0.5)
    for i = 1, BOOST_SEGMENTS do
        if i <= lit then
            Parts.color(boostColor)
        else
            Parts.color(Parts.WHITE, 0.12)
        end
        love.graphics.rectangle("fill", 72 + (i - 1) * (segmentWidth + 3), 1033, segmentWidth, 13, 2, 2)
    end
    Parts.text(math.floor(ship:getBoostRatio() * 100 + 0.5) .. "%", 214, 1029, 18, boostColor)
    Parts.endPanel()
end

return Instrument -- Return the Instrument table to make the module available for import and use in other files.
