-- Draws the on-screen information of the race: timers, standings, instrument, pit plan, minimap, countdown and results.
local Fonts = require("src.fonts")
local Screen = require("src.screen")
local Instrument = require("src.views.instrument_view")
local PitPlan = require("src.views.pit_plan_view")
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
local MINIMAP_WIDTH = 256 -- The minimap keeps the proportions of the arena
local RIVAL_DOT_RADIUS = 22 -- In arena units, inside the minimap
local PLAYER_DOT_RADIUS = 30

local WHITE = { 1, 1, 1 }
local PANEL_COLOR = { 0.05, 0.06, 0.1, 0.7 }
local BORDER_COLOR = { 0.35, 0.4, 0.6, 0.8 }
local LABEL_COLOR = { 0.6, 0.63, 0.72 }
local BEST_COLOR = { 0.5, 1, 0.6 }
local HIGHLIGHT_COLOR = { 1, 1, 1, 0.14 }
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
    Instrument.draw(player, standings)
    PitPlan.draw(player, standings)
    love.graphics.setFont(font)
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