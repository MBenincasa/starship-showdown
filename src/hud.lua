-- Draws the on-screen information of the race: lap times, lap counter, countdown and results.
local Fonts = require("src.fonts")

local Hud = {} -- Declaration of an empty table named "Hud"

local MARGIN_X = 10 -- Horizontal margin from the screen edges
local TOP_Y = 10 -- Vertical position of the first line
local LINE_HEIGHT = 20 -- Height of each line
local BANNER_FONT_SIZE = 96 -- Size of the countdown numbers and of "GO!"
local RESULTS_FONT_SIZE = 28 -- Size of the results text
local RESULTS_PADDING = 30 -- Space between the results text and the edge of its panel

-- Builds the text of a completed lap: checkpoint times followed by the total lap time.
local function formatLap(label, lapIndex, checkpointTimes)
    local text = label .. lapIndex .. " - "
    local total = 0
    for checkpointIndex, time in ipairs(checkpointTimes) do
        text = text .. "T" .. checkpointIndex .. ": " .. string.format("%.3f", time) .. "s "
        total = total + time
    end
    return text .. "- TOTAL: " .. string.format("%.3f", total) .. "s"
end

-- Draws one line per completed lap, aligned to the left or to the right of the screen.
local function drawLapTimes(lapTimes, label, alignRight)
    local font = love.graphics.getFont()
    for lapIndex, checkpointTimes in ipairs(lapTimes) do
        local text = formatLap(label, lapIndex, checkpointTimes)
        local x = MARGIN_X
        if alignRight then
            x = love.graphics.getWidth() - font:getWidth(text) - MARGIN_X
        end
        love.graphics.print(text, x, TOP_Y + (lapIndex - 1) * LINE_HEIGHT)
    end
end

-- Draws the HUD for the player and the rival.
function Hud.draw(playerProgress, rivalProgress)
    love.graphics.setColor(1, 1, 1)

    drawLapTimes(playerProgress.lapTimes, "LAP ", false) -- Player lap times on the left
    drawLapTimes(rivalProgress.lapTimes, "RIVAL LAP ", true) -- Rival lap times on the right

    if not playerProgress.isFinished then
        -- Display lap number in the top-center
        local lapNumberText = "Lap: " .. playerProgress.lap .. "/" .. playerProgress.maxLaps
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
function Hud.drawResults(playerProgress, rivalProgress)
    local playerTotal = playerProgress:getTotalTime()
    local lines = {
        "RACE FINISHED",
        "You: " .. string.format("%.3f", playerTotal) .. "s",
    }
    if rivalProgress.isFinished then
        local rivalTotal = rivalProgress:getTotalTime()
        table.insert(lines, "Rival: " .. string.format("%.3f", rivalTotal) .. "s")
        table.insert(lines, playerTotal <= rivalTotal and "You win!" or "Rival wins!")
    else
        table.insert(lines, "Rival: still racing...")
    end
    table.insert(lines, "")
    table.insert(lines, "Press Enter to race again, or Esc for the menu")

    local previousFont = love.graphics.getFont()
    local font = Fonts.get(RESULTS_FONT_SIZE)
    love.graphics.setFont(font)

    local lineHeight = font:getHeight()
    local textWidth = 0
    for _, line in ipairs(lines) do
        textWidth = math.max(textWidth, font:getWidth(line))
    end
    local panelWidth = textWidth + RESULTS_PADDING * 2
    local panelHeight = lineHeight * #lines + RESULTS_PADDING * 2
    local panelX = (love.graphics.getWidth() - panelWidth) / 2
    local panelY = (love.graphics.getHeight() - panelHeight) / 2

    love.graphics.setColor(0, 0, 0, 0.8)
    love.graphics.rectangle("fill", panelX, panelY, panelWidth, panelHeight)
    love.graphics.setColor(1, 1, 1)
    for index, line in ipairs(lines) do
        love.graphics.printf(line, panelX, panelY + RESULTS_PADDING + (index - 1) * lineHeight, panelWidth, "center")
    end

    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

return Hud -- Return the Hud table to make the module available for import and use in other files.