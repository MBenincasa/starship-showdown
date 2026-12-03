-- Draws the on-screen information of the race: lap times and lap counter.
local Hud = {} -- Declaration of an empty table named "Hud"

local MARGIN_X = 10 -- Horizontal margin from the screen edges
local TOP_Y = 10 -- Vertical position of the first line
local LINE_HEIGHT = 20 -- Height of each line
local FINISHED_BOTTOM_OFFSET = 60 -- Distance of the "Race Finished" text from the bottom edge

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

    if playerProgress.isFinished then
        love.graphics.print("Race Finished", MARGIN_X, love.graphics.getHeight() - FINISHED_BOTTOM_OFFSET)
    else
        -- Display lap number in the top-center
        local lapNumberText = "Lap: " .. playerProgress.lap .. "/" .. playerProgress.maxLaps
        local lapNumberWidth = love.graphics.getFont():getWidth(lapNumberText)
        love.graphics.print(lapNumberText, (love.graphics.getWidth() - lapNumberWidth) / 2, TOP_Y)
    end
end

return Hud -- Return the Hud table to make the module available for import and use in other files.