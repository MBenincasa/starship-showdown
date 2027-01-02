-- Draws the on-screen information of the race: timers, standings, speed, minimap, countdown and results.
local Fonts = require("src.fonts")
local Screen = require("src.screen")
local Rockets = require("src.data.rockets")
local PitStop = require("src.sim.pit_stop")
local Pit = require("src.config.pit")

local Hud = {} -- Declaration of an empty table named "Hud"

-- Layout and colors
local MARGIN = 20 -- Distance of the panels from the edges of the screen
local PANEL_PADDING = 14 -- Space between a panel's edge and its content
local LINE_SPACING = 6 -- Extra space between lines of text
local TEXT_FONT_SIZE = 20
local LAP_FONT_SIZE = 34 -- Size of the lap counter
local BANNER_FONT_SIZE = 96 -- Size of the countdown numbers and of "GO!"
local RESULTS_FONT_SIZE = 28 -- Size of the results text
local RESULTS_PADDING = 30 -- Space between the results text and the edge of its panel
local TIMING_WIDTH = 300
local STANDINGS_WIDTH = 340
local GAUGES_WIDTH = 360
local GAUGE_LABEL_WIDTH = 78 -- Space for the name of a gauge, on the left of its bar
local GAUGE_VALUE_WIDTH = 66 -- Space for its value, on the right
local GAUGE_BAR_HEIGHT = 12
local GAUGE_SPACING = 8 -- Space between the rows of the gauges panel
local MINIMAP_WIDTH = 256 -- The minimap keeps the proportions of the arena
local RIVAL_DOT_RADIUS = 22 -- In arena units, inside the minimap
local PLAYER_DOT_RADIUS = 30

local WHITE = { 1, 1, 1 }
local PANEL_COLOR = { 0.05, 0.06, 0.1, 0.7 }
local BORDER_COLOR = { 0.35, 0.4, 0.6, 0.8 }
local LABEL_COLOR = { 0.6, 0.63, 0.72 }
local BEST_COLOR = { 0.5, 1, 0.6 }
local HIGHLIGHT_COLOR = { 1, 1, 1, 0.14 }
local SPEED_BAR_COLOR = { 0.3, 0.85, 1 }
local FUEL_OK_COLOR = { 0.4, 0.9, 0.5 }
local FUEL_LOW_COLOR = { 1, 0.85, 0.3 }
local FUEL_CRITICAL_COLOR = { 1, 0.35, 0.3 }
local BOOST_READY_COLOR = { 0.4, 0.7, 1 }
local BOOST_ACTIVE_COLOR = { 0.9, 0.95, 1 }
local BOOST_DISABLED_COLOR = { 0.5, 0.52, 0.58 }
local OBSTACLE_COLOR = { 0.45, 0.5, 0.7 }
local CURRENT_COLOR = { 0.5, 0.5, 1 }
local NEXT_COLOR = { 1, 0.85, 0.3 }
local OTHER_COLOR = { 0.5, 0.5, 0.55 }
local PIT_COLOR = { 0.85, 0.65, 0.15 }
local PIT_FONT_SIZE = 26
local PIT_PANEL_WIDTH = 460
local PIT_PANEL_TOP = 110

local formatTime = require("src.util.time") -- Formats a time in seconds, for example 1:05.250

-- Draws the translucent background of a group of information.
local function drawPanel(x, y, width, height)
    love.graphics.setColor(PANEL_COLOR)
    love.graphics.rectangle("fill", x, y, width, height, 8, 8)
    love.graphics.setColor(BORDER_COLOR)
    love.graphics.rectangle("line", x, y, width, height, 8, 8)
end

-- Draws a label on the left and a value on the right of the same line.
local function drawRow(label, value, x, y, width, valueColor)
    love.graphics.setColor(LABEL_COLOR)
    love.graphics.printf(label, x, y, width, "left")
    love.graphics.setColor(valueColor or WHITE)
    love.graphics.printf(value, x, y, width, "right")
end

-- Top-left panel: current lap time, total time, last lap and best lap of the player.
local function drawTiming(progress, font)
    local lineHeight = font:getHeight() + LINE_SPACING
    local lastLap = progress:getLastLapTime()
    local bestLap = progress:getBestLapTime()
    local rows = {
        { "LAP TIME", formatTime(progress:getCurrentLapTime()), WHITE },
        { "TOTAL", formatTime(progress:getElapsedTime()), WHITE },
        { "LAST", lastLap and formatTime(lastLap) or "-:--.---", WHITE },
        { "BEST", bestLap and formatTime(bestLap) or "-:--.---", bestLap and BEST_COLOR or WHITE },
    }

    local height = PANEL_PADDING * 2 + lineHeight * #rows - LINE_SPACING
    drawPanel(MARGIN, MARGIN, TIMING_WIDTH, height)
    for index, row in ipairs(rows) do
        drawRow(row[1], row[2], MARGIN + PANEL_PADDING, MARGIN + PANEL_PADDING + (index - 1) * lineHeight, TIMING_WIDTH - PANEL_PADDING * 2, row[3])
    end
end

-- Top-right panel: the racers by position, each in its own color, with the player's row highlighted.
local function drawStandings(standings, player, font)
    local lineHeight = font:getHeight() + LINE_SPACING
    local x = Screen.WIDTH - MARGIN - STANDINGS_WIDTH
    local height = PANEL_PADDING * 2 + lineHeight * #standings - LINE_SPACING
    drawPanel(x, MARGIN, STANDINGS_WIDTH, height)

    for position, racer in ipairs(standings) do
        local y = MARGIN + PANEL_PADDING + (position - 1) * lineHeight
        if racer == player then
            love.graphics.setColor(HIGHLIGHT_COLOR)
            love.graphics.rectangle("fill", x + 4, y - LINE_SPACING / 2, STANDINGS_WIDTH - 8, lineHeight, 4, 4)
        end

        local progress = racer.progress
        local status = progress.isFinished and "finished" or (racer.pitStop.active and "in the pits" or ("lap " .. progress.lap .. "/" .. progress.maxLaps))
        love.graphics.setColor(racer.color)
        love.graphics.printf(position .. ". " .. racer.name, x + PANEL_PADDING, y, STANDINGS_WIDTH - PANEL_PADDING * 2, "left")
        love.graphics.printf(status, x + PANEL_PADDING, y, STANDINGS_WIDTH - PANEL_PADDING * 2, "right")
    end
end

-- Draws a gauge in one row: the label on the left, a bar in the middle that is filled up to a fraction (from 0
-- to 1) and the value on the right. The marker, if there is one, is a tick on the bar at a fraction of it.
local function drawGauge(label, value, fraction, barColor, valueColor, x, y, width, lineHeight, marker)
    love.graphics.setColor(LABEL_COLOR)
    love.graphics.printf(label, x, y, GAUGE_LABEL_WIDTH, "left")
    love.graphics.setColor(valueColor or WHITE)
    love.graphics.printf(value, x + width - GAUGE_VALUE_WIDTH, y, GAUGE_VALUE_WIDTH, "right")

    local barX = x + GAUGE_LABEL_WIDTH
    local barWidth = width - GAUGE_LABEL_WIDTH - GAUGE_VALUE_WIDTH - 8
    local barY = y + (lineHeight - GAUGE_BAR_HEIGHT) / 2
    love.graphics.setColor(1, 1, 1, 0.15)
    love.graphics.rectangle("fill", barX, barY, barWidth, GAUGE_BAR_HEIGHT, 4, 4)
    local filled = barWidth * math.max(0, math.min(fraction, 1))
    if filled >= 1 then -- A rounded rectangle thinner than a pixel comes out as a stray triangle
        love.graphics.setColor(barColor)
        love.graphics.rectangle("fill", barX, barY, filled, GAUGE_BAR_HEIGHT, 4, 4)
    end

    if marker then
        love.graphics.setColor(WHITE)
        love.graphics.setLineWidth(2)
        love.graphics.line(barX + barWidth * marker, barY - 3, barX + barWidth * marker, barY + GAUGE_BAR_HEIGHT + 3)
        love.graphics.setLineWidth(1)
    end
end

-- Returns the color of the acceleration gauge: green near the full thrust, yellow when something takes part of it
-- away, red when much of it is gone.
local function accelerationColor(ratio)
    if ratio >= 0.8 then
        return FUEL_OK_COLOR
    elseif ratio >= 0.65 then
        return FUEL_LOW_COLOR
    end
    return FUEL_CRITICAL_COLOR
end

-- Returns the color of the fuel gauge: green while there is plenty, yellow when it gets low, red when it is almost gone.
local function fuelColor(ratio)
    if ratio > 0.5 then
        return FUEL_OK_COLOR
    elseif ratio > 0.25 then
        return FUEL_LOW_COLOR
    end
    return FUEL_CRITICAL_COLOR
end

-- Returns the color of the heat gauge: green while the engine is cool, yellow when it is getting hot, red when it is hot.
local function heatColor(ratio)
    if ratio < 0.4 then
        return FUEL_OK_COLOR
    elseif ratio < 0.7 then
        return FUEL_LOW_COLOR
    end
    return FUEL_CRITICAL_COLOR
end

-- The boost bar: the energy left, bright while boosting and grey when it cannot be used (the bar went empty and is
-- locked, or there is no fuel).
local function drawBoostGauge(ship, x, y, width, lineHeight)
    local isUsable = not ship.boostLocked and ship.fuel > 0
    local color = ship.boostActive and BOOST_ACTIVE_COLOR or (isUsable and BOOST_READY_COLOR or BOOST_DISABLED_COLOR)
    local ratio = ship:getBoostRatio()
    drawGauge("BOOST", math.floor(ratio * 100 + 0.5) .. "%", ratio, color, color, x, y, width, lineHeight)
end

-- Returns what to tell the player about the fuel: tank, how many laps what is in it lasts, against the laps left in
-- the race; fill, the same for the level planned at the pits, with the planned rocket (nil without a plan). tankIsEnough
-- and fillIsEnough tell if that gets to the finish. tankLaps, fillLaps and lapsLeft are the numbers behind the texts. Before a lap has been completed there is nothing to go by.
function Hud.getFuelRange(racer)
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

-- Returns the color of the laps in the tank: green if they get to the finish, red on the last one, yellow on the one before.
local function rangeColor(range)
    if range.tankIsEnough then
        return FUEL_OK_COLOR
    elseif range.tankLaps and range.tankLaps < 1 then
        return FUEL_CRITICAL_COLOR
    elseif range.tankLaps and range.tankLaps < 2 then
        return FUEL_LOW_COLOR
    end
    return WHITE
end

-- Returns the laps in one line, each number in its own color (a colored text of LÖVE): what is in the tank, what the
-- planned fill would give and what is left to drive.
local function rangeText(range)
    if not range.tankLaps then
        return range.tank
    end
    local text = { rangeColor(range), string.format("%.1f", range.tankLaps) }
    local function add(color, part)
        text[#text + 1] = color
        text[#text + 1] = part
    end
    if range.fillLaps then
        add(LABEL_COLOR, "  pit ")
        add(range.fillIsEnough and FUEL_OK_COLOR or WHITE, string.format("%.1f", range.fillLaps))
    end
    add(LABEL_COLOR, "  to go ")
    add(WHITE, string.format("%.1f", range.lapsLeft))
    return text
end

-- Bottom-left panel: the speed, the acceleration, the fuel, the heat and the boost of the player, each as a bar with
-- its number, how many laps the fuel lasts (now and with the fill planned at the pits), and the rocket. The tick on the acceleration bar is the most the ship can give now, the one on the fuel bar is the level the player plans to fill up to at the pits, the one on the heat
-- bar is the heat above which the engine starts to lose thrust.
local function drawGauges(player, font)
    local ship = player.ship
    local plan = player.commands -- What the player decided at the last update, including the plan for the pits
    local lineHeight = font:getHeight()
    local rows = 7 -- One more and the panel covers the pit zone of Orbit
    local height = PANEL_PADDING * 2 + lineHeight * rows + GAUGE_SPACING * (rows - 1)
    local x, y = MARGIN, Screen.HEIGHT - MARGIN - height
    local rowX = x + PANEL_PADDING
    local innerWidth = GAUGES_WIDTH - PANEL_PADDING * 2
    local function rowY(index)
        return y + PANEL_PADDING + (index - 1) * (lineHeight + GAUGE_SPACING)
    end
    drawPanel(x, y, GAUGES_WIDTH, height)

    local speed = ship:getSpeed()
    drawGauge("SPEED", tostring(math.floor(speed + 0.5)), speed / ship.maxSpeed, SPEED_BAR_COLOR, WHITE,
        rowX, rowY(1), innerWidth, lineHeight)

    -- The bar is against the strongest thrust of the engine; the tick is as far as it can go now, at this speed
    local strongest = math.max(ship.rocket.launchThrust, ship.rocket.topThrust)
    local maxAccelRatio = ship:getMaxAccelerationRatio()
    local accelRatio = ship:getAcceleration() / strongest
    local tickRatio = ship:getFullThrust(speed) * maxAccelRatio / strongest
    local accelTint = ship.boostActive and BOOST_ACTIVE_COLOR or accelerationColor(maxAccelRatio)
    drawGauge("ACCEL", tostring(math.floor(ship:getAcceleration() + 0.5)), accelRatio, accelTint, accelTint,
        rowX, rowY(2), innerWidth, lineHeight, math.min(tickRatio, 1))

    local fuelRatio = ship:getFuelRatio()
    local fuelTint = fuelColor(fuelRatio)
    local fuelText = ship.fuel > 0 and (math.floor(fuelRatio * 100 + 0.5) .. "%") or "EMPTY"
    drawGauge("FUEL", fuelText, fuelRatio, fuelTint, fuelTint, rowX, rowY(3), innerWidth, lineHeight, plan and plan.pitFuel or nil)

    drawRow("LAPS", rangeText(Hud.getFuelRange(player)), rowX, rowY(4), innerWidth)

    local heatRatio = ship:getHeatRatio()
    local heatTint = heatColor(heatRatio)
    drawGauge("HEAT", math.floor(heatRatio * 100 + 0.5) .. "%", heatRatio, heatTint, heatTint,
        rowX, rowY(5), innerWidth, lineHeight, ship:getWarningHeat() / ship.MAX_HEAT)

    drawBoostGauge(ship, rowX, rowY(6), innerWidth, lineHeight)

    local plannedRocket = plan and plan.pitRocket and Rockets.find(plan.pitRocket)
    if plannedRocket and plannedRocket ~= ship.rocket then
        drawRow("ROCKET", ship.rocket.name .. " > " .. plannedRocket.name, rowX, rowY(7), innerWidth, plannedRocket.color)
    else
        drawRow("ROCKET", ship.rocket.name, rowX, rowY(7), innerWidth, ship.rocket.color)
    end
end

-- Bottom-right panel: the arena in miniature, with obstacles, checkpoints and a dot for every racer.
local function drawMinimap(player, standings, checkpoints, obstacles, pit)
    local scale = MINIMAP_WIDTH / Screen.WIDTH
    local height = Screen.HEIGHT * scale
    local x = Screen.WIDTH - MARGIN - MINIMAP_WIDTH
    local y = Screen.HEIGHT - MARGIN - height
    drawPanel(x, y, MINIMAP_WIDTH, height)

    -- From here on, coordinates are the ones of the arena
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.scale(scale)

    if pit then
        love.graphics.setColor(PIT_COLOR)
        love.graphics.rectangle("fill", pit.x, pit.y, pit.width, pit.height)
    end

    love.graphics.setColor(OBSTACLE_COLOR)
    for _, obstacle in ipairs(obstacles) do
        love.graphics.rectangle("fill", obstacle.x, obstacle.y, obstacle.width, obstacle.height)
    end

    local currentIndex, nextIndex = player.progress:getTargetCheckpoints()
    for order, checkpoint in ipairs(checkpoints) do
        if order == currentIndex then
            love.graphics.setColor(CURRENT_COLOR)
        elseif order == nextIndex then
            love.graphics.setColor(NEXT_COLOR)
        else
            love.graphics.setColor(OTHER_COLOR)
        end
        love.graphics.circle("fill", checkpoint.x, checkpoint.y, checkpoint.radius * 1.2)
    end

    for _, racer in ipairs(standings) do
        if racer ~= player then
            love.graphics.setColor(racer.color)
            love.graphics.circle("fill", racer.ship.x, racer.ship.y, RIVAL_DOT_RADIUS)
        end
    end
    love.graphics.setColor(WHITE)
    love.graphics.circle("fill", player.ship.x, player.ship.y, PLAYER_DOT_RADIUS) -- The player on top

    love.graphics.pop()
end

-- Top-center: the lap the player is on.
local function drawLapCounter(progress)
    if progress.isFinished then
        return
    end

    local font = Fonts.get(LAP_FONT_SIZE)
    love.graphics.setFont(font)
    love.graphics.setColor(WHITE)
    love.graphics.printf("LAP " .. progress.lap .. "/" .. progress.maxLaps, 0, MARGIN, Screen.WIDTH, "center")
end

-- Draws the HUD for the player, given the racers sorted by position and the track's checkpoints and obstacles.
function Hud.draw(player, standings, checkpoints, obstacles, pit)
    local previousFont = love.graphics.getFont()
    local font = Fonts.get(TEXT_FONT_SIZE)
    love.graphics.setFont(font)

    drawTiming(player.progress, font)
    drawStandings(standings, player, font)
    drawGauges(player, font)
    drawMinimap(player, standings, checkpoints, obstacles, pit)
    drawLapCounter(player.progress)

    love.graphics.setColor(WHITE)
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

-- Draws the stop of a racer while it is going on: what is being done and how much is left.
function Hud.drawPitStop(racer)
    local stop = racer.pitStop
    if not stop.active then
        return
    end

    local ship = racer.ship
    local previousFont = love.graphics.getFont()
    local font = Fonts.get(PIT_FONT_SIZE)
    love.graphics.setFont(font)

    local lines = { "PIT STOP" }
    if stop.startHeat > 0.5 and not stop.newRocket then -- A replaced engine is not cooled
        table.insert(lines, string.format("Heat %d%% > 0%%", math.floor(stop.startHeat + 0.5)))
    end
    if stop.fuelToAdd > 0 then
        table.insert(lines, string.format("Fuel %d%% > %d%%", math.floor(stop.startFuel / ship.tank * 100 + 0.5),
            math.floor((stop.startFuel + stop.fuelToAdd) / ship.tank * 100 + 0.5)))
    end
    if stop.newRocket then
        table.insert(lines, "Fitting the " .. stop.newRocket.name .. " rocket")
    end
    table.insert(lines, string.format("%.1f s", math.max(0, stop.duration - stop.elapsed)))
    table.insert(lines, stop:canLeave() and "Q - leave now" or "Wait for the new rocket")

    local lineHeight = font:getHeight() + LINE_SPACING
    local barHeight = 14
    local height = PANEL_PADDING * 2 + lineHeight * #lines + barHeight
    local x = (Screen.WIDTH - PIT_PANEL_WIDTH) / 2
    drawPanel(x, PIT_PANEL_TOP, PIT_PANEL_WIDTH, height)

    for index, line in ipairs(lines) do
        love.graphics.setColor(index == 1 and NEXT_COLOR or WHITE)
        love.graphics.printf(line, x, PIT_PANEL_TOP + PANEL_PADDING + (index - 1) * lineHeight, PIT_PANEL_WIDTH, "center")
    end

    local barY = PIT_PANEL_TOP + PANEL_PADDING + lineHeight * #lines
    love.graphics.setColor(1, 1, 1, 0.15)
    love.graphics.rectangle("fill", x + PANEL_PADDING, barY, PIT_PANEL_WIDTH - PANEL_PADDING * 2, barHeight, 4, 4)
    local filled = (PIT_PANEL_WIDTH - PANEL_PADDING * 2) * math.min(stop.elapsed / stop.duration, 1)
    if filled >= 1 then -- As in drawGauge: thinner than a pixel it comes out as a stray triangle
        love.graphics.setColor(NEXT_COLOR)
        love.graphics.rectangle("fill", x + PANEL_PADDING, barY, filled, barHeight, 4, 4)
    end

    love.graphics.setColor(WHITE)
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

-- Returns what to tell a racer that is inside the pit zone and is not being serviced, or nil outside of it.
function Hud.getPitHint(racer, zone)
    local ship = racer.ship
    if racer.pitStop.active or racer.progress.isFinished or not PitStop.isInside(zone, ship) then
        return nil
    end
    if ship:getSpeed() >= Pit.MAX_SPEED then
        return "PIT - slow down to stop"
    end
    if racer.commands and PitStop.hasWork(ship, racer.commands) then
        return "PIT - press Q to start the stop"
    end
    return "PIT - nothing to do"
end

-- Draws the hint of the pit zone where the panel of the stop appears.
function Hud.drawPitHint(racer, zone)
    local hint = Hud.getPitHint(racer, zone)
    if not hint then
        return
    end

    local previousFont = love.graphics.getFont()
    local font = Fonts.get(PIT_FONT_SIZE)
    love.graphics.setFont(font)
    local x = (Screen.WIDTH - PIT_PANEL_WIDTH) / 2
    drawPanel(x, PIT_PANEL_TOP, PIT_PANEL_WIDTH, PANEL_PADDING * 2 + font:getHeight())
    love.graphics.setColor(NEXT_COLOR)
    love.graphics.printf(hint, x, PIT_PANEL_TOP + PANEL_PADDING, PIT_PANEL_WIDTH, "center")
    love.graphics.setColor(WHITE)
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

-- Draws a big text at the center of the screen (countdown numbers and "GO!").
function Hud.drawBanner(text)
    local previousFont = love.graphics.getFont()
    local font = Fonts.get(BANNER_FONT_SIZE)
    love.graphics.setFont(font)
    love.graphics.setColor(WHITE)
    love.graphics.printf(text, 0, (Screen.HEIGHT - font:getHeight()) / 2, Screen.WIDTH, "center")
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

-- Draws the results panel shown when the player has finished the race.
function Hud.drawResults(standings)
    local allFinished = true
    for _, racer in ipairs(standings) do
        if not racer.progress.isFinished then
            allFinished = false
        end
    end

    local lines = {
        { text = allFinished and "RACE FINISHED" or "YOU FINISHED", color = WHITE },
    }
    for position, racer in ipairs(standings) do
        local progress = racer.progress
        local result = progress.isFinished and formatTime(progress:getTotalTime()) or "racing..."
        table.insert(lines, { text = position .. ". " .. racer.name .. " - " .. result, color = racer.color })
    end
    table.insert(lines, { text = "", color = WHITE })
    table.insert(lines, { text = "Press Enter to race again, or Esc for the menu", color = WHITE })

    local previousFont = love.graphics.getFont()
    local font = Fonts.get(RESULTS_FONT_SIZE)
    love.graphics.setFont(font)

    local lineHeight = font:getHeight()
    local textWidth = 0
    for _, line in ipairs(lines) do
        textWidth = math.max(textWidth, font:getWidth(line.text))
    end
    local panelWidth = textWidth + RESULTS_PADDING * 2
    local panelHeight = lineHeight * #lines + RESULTS_PADDING * 2
    local panelX = (Screen.WIDTH - panelWidth) / 2
    local panelY = (Screen.HEIGHT - panelHeight) / 2

    love.graphics.setColor(0, 0, 0, 0.8)
    love.graphics.rectangle("fill", panelX, panelY, panelWidth, panelHeight, 8, 8)
    for index, line in ipairs(lines) do
        love.graphics.setColor(line.color)
        love.graphics.printf(line.text, panelX, panelY + RESULTS_PADDING + (index - 1) * lineHeight, panelWidth, "center")
    end

    love.graphics.setColor(WHITE)
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

return Hud -- Return the Hud table to make the module available for import and use in other files.