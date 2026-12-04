-- Draws the on-screen information of the race: lap times, standings, lap counter, countdown and results.
local Fonts = require("src.fonts")

local Hud = {} -- Declaration of an empty table named "Hud"

local MARGIN_X = 10 -- Horizontal margin from the screen edges
local TOP_Y = 10 -- Vertical position of the first line
local LINE_HEIGHT = 20 -- Height of each line
local BANNER_FONT_SIZE = 96 -- Size of the countdown numbers and of "GO!"
local RESULTS_FONT_SIZE = 28 -- Size of the results text
local RESULTS_PADDING = 30 -- Space between the results text and the edge of its panel
local WHITE = { 1, 1, 1 }

-- Builds the text of a completed lap: checkpoint times followed by the total lap time.
local function formatLap(lapIndex, checkpointTimes)
    local text = "LAP " .. lapIndex .. " - "
    local total = 0
    for checkpointIndex, time in ipairs(checkpointTimes) do
        text = text .. "T" .. checkpointIndex .. ": " .. string.format("%.3f", time) .. "s "
        total = total + time
    end
    return text .. "- TOTAL: " .. string.format("%.3f", total) .. "s"
end

-- Draws one line per completed lap of the player, on the left of the screen.
local function drawLapTimes(lapTimes)
    for lapIndex, checkpointTimes in ipairs(lapTimes) do
        love.graphics.print(formatLap(lapIndex, checkpointTimes), MARGIN_X, TOP_Y + (lapIndex - 1) * LINE_HEIGHT)
    end
end

-- Draws the standings on the right of the screen, one line per racer in its own color.
local function drawStandings(standings)
    local font = love.graphics.getFont()
    for position, racer in ipairs(standings) do
        local progress = racer.progress
        local status = progress.isFinished and "finished" or ("lap " .. progress.lap .. "/" .. progress.maxLaps)
        local text = position .. ". " .. racer.name .. " - " .. status
        love.graphics.setColor(racer.color)
        love.graphics.print(text, love.graphics.getWidth() - font:getWidth(text) - MARGIN_X, TOP_Y + (position - 1) * LINE_HEIGHT)
    end
    love.graphics.setColor(1, 1, 1)
end

-- Draws the HUD for the player, given the racers sorted by position.
function Hud.draw(player, standings)
    love.graphics.setColor(1, 1, 1)

    drawLapTimes(player.progress.lapTimes)
    drawStandings(standings)

    if not player.progress.isFinished then
        -- Display lap number in the top-center
        local lapNumberText = "Lap: " .. player.progress.lap .. "/" .. player.progress.maxLaps
        local lapNumberWidth = love.graphics.getFont():getWidth(lapNumberText)
        love.graphics.print(lapNumberText, (love.graphics.getWidth() - lapNumberWidth) / 2, TOP_Y)
    end
end

-- Draws a big text at the center of the screen (countdown numbers and "GO!").
function Hud.drawBanner(text)
    local previousFont = love.graphics.getFont()
    local font = Fonts.get(BANNER_FONT_SIZE)
    love.graphics.setFont(font)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf(text, 0, (love.graphics.getHeight() - font:getHeight()) / 2, love.graphics.getWidth(), "center")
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
        local result = progress.isFinished and (string.format("%.3f", progress:getTotalTime()) .. "s") or "racing..."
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
    local panelX = (love.graphics.getWidth() - panelWidth) / 2
    local panelY = (love.graphics.getHeight() - panelHeight) / 2

    love.graphics.setColor(0, 0, 0, 0.8)
    love.graphics.rectangle("fill", panelX, panelY, panelWidth, panelHeight)
    for index, line in ipairs(lines) do
        love.graphics.setColor(line.color)
        love.graphics.printf(line.text, panelX, panelY + RESULTS_PADDING + (index - 1) * lineHeight, panelWidth, "center")
    end

    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

return Hud -- Return the Hud table to make the module available for import and use in other files.