-- Draws the on-screen information of the race: timers, standings, speed, minimap, countdown and results.
local Fonts = require("src.fonts")
local Screen = require("src.screen")
local Rockets = require("src.data.rockets")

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
local GAUGES_WIDTH = 300
local GAUGE_BAR_HEIGHT = 12
local GAUGE_SPACING = 12 -- Space between the rows of the gauges panel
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
local BOOST_PIP_RADIUS = 8
local BOOST_PIP_SPACING = 24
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

-- Draws a gauge: a label on the left and a value on the right of the same line, and a bar under them
-- that is filled up to a fraction (from 0 to 1).
local function drawGauge(label, value, fraction, barColor, valueColor, x, y, width, lineHeight, marker)
    drawRow(label, value, x, y, width, valueColor)
    local barY = y + lineHeight + 8
    love.graphics.setColor(1, 1, 1, 0.15)
    love.graphics.rectangle("fill", x, barY, width, GAUGE_BAR_HEIGHT, 4, 4)
    love.graphics.setColor(barColor)
    love.graphics.rectangle("fill", x, barY, width * math.max(0, math.min(fraction, 1)), GAUGE_BAR_HEIGHT, 4, 4)

    if marker then
        -- A tick on the bar: the level the player plans to fill the tank up to at the pits
        love.graphics.setColor(WHITE)
        love.graphics.setLineWidth(2)
        love.graphics.line(x + width * marker, barY - 3, x + width * marker, barY + GAUGE_BAR_HEIGHT + 3)
        love.graphics.setLineWidth(1)
    end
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

-- Draws the boosts of the player: a label on the left and a dot for every boost of the lap on the right.
-- Dots are filled for the boosts left and empty for the ones already used, and grey if there is not enough fuel.
local function drawBoost(ship, x, y, width, lineHeight)
    local isBoosting = ship:isBoosting()
    love.graphics.setColor(isBoosting and BOOST_ACTIVE_COLOR or LABEL_COLOR)
    love.graphics.printf("BOOST", x, y, width, "left")

    local canBoost = ship.fuel >= ship.boostFuel
    for index = 1, ship.boostCharges do
        local centerX = x + width - BOOST_PIP_RADIUS - (ship.boostCharges - index) * BOOST_PIP_SPACING
        local centerY = y + lineHeight / 2
        if index <= ship.boostsLeft then
            love.graphics.setColor(isBoosting and BOOST_ACTIVE_COLOR or (canBoost and BOOST_READY_COLOR or BOOST_DISABLED_COLOR))
            love.graphics.circle("fill", centerX, centerY, BOOST_PIP_RADIUS)
        else
            love.graphics.setColor(LABEL_COLOR)
            love.graphics.circle("line", centerX, centerY, BOOST_PIP_RADIUS)
        end
    end
end

-- Bottom-left panel: the speed and the fuel of the player, each as a number and a bar, the rocket and the boosts left.
local function drawGauges(player, font)
    local ship = player.ship
    local plan = player.commands -- What the player decided at the last update, including the plan for the pits
    local lineHeight = font:getHeight()
    local gaugeHeight = lineHeight + 8 + GAUGE_BAR_HEIGHT
    local height = PANEL_PADDING * 2 + gaugeHeight * 2 + lineHeight * 2 + GAUGE_SPACING * 3
    local x, y = MARGIN, Screen.HEIGHT - MARGIN - height
    local innerWidth = GAUGES_WIDTH - PANEL_PADDING * 2
    drawPanel(x, y, GAUGES_WIDTH, height)

    local speed = ship:getSpeed()
    drawGauge("SPEED", tostring(math.floor(speed + 0.5)), speed / ship.maxSpeed, SPEED_BAR_COLOR, WHITE,
        x + PANEL_PADDING, y + PANEL_PADDING, innerWidth, lineHeight)

    local fuelRatio = ship:getFuelRatio()
    local color = fuelColor(fuelRatio)
    local text = ship.fuel > 0 and (math.floor(fuelRatio * 100 + 0.5) .. "%") or "EMPTY"
    drawGauge("FUEL", text, fuelRatio, color, color,
        x + PANEL_PADDING, y + PANEL_PADDING + gaugeHeight + GAUGE_SPACING, innerWidth, lineHeight, plan and plan.pitFuel or nil)

    local rocketY = y + PANEL_PADDING + (gaugeHeight + GAUGE_SPACING) * 2
    local plannedRocket = plan and plan.pitRocket and Rockets.find(plan.pitRocket)
    if plannedRocket and plannedRocket ~= ship.rocket then
        drawRow("ROCKET", ship.rocket.name .. " > " .. plannedRocket.name, x + PANEL_PADDING, rocketY, innerWidth, plannedRocket.color)
    else
        drawRow("ROCKET", ship.rocket.name, x + PANEL_PADDING, rocketY, innerWidth, ship.rocket.color)
    end

    drawBoost(ship, x + PANEL_PADDING, rocketY + lineHeight + GAUGE_SPACING, innerWidth, lineHeight)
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
    if stop.fuelToAdd > 0 then
        table.insert(lines, string.format("Fuel %d%% > %d%%", math.floor(stop.startFuel / ship.tank * 100 + 0.5),
            math.floor((stop.startFuel + stop.fuelToAdd) / ship.tank * 100 + 0.5)))
    end
    if stop.newRocket then
        table.insert(lines, "Fitting the " .. stop.newRocket.name .. " rocket")
    end
    table.insert(lines, string.format("%.1f s", math.max(0, stop.duration - stop.elapsed)))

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
    love.graphics.setColor(NEXT_COLOR)
    love.graphics.rectangle("fill", x + PANEL_PADDING, barY, (PIT_PANEL_WIDTH - PANEL_PADDING * 2) * math.min(stop.elapsed / stop.duration, 1), barHeight, 4, 4)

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