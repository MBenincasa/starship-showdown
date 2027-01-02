-- The times of the player at the top right: the last lap, the best one and the whole race.
local Parts = require("src.views.hud_parts")
local formatTime = require("src.util.time")

local LapTimes = {} -- Declaration of an empty table named "LapTimes"

LapTimes.RECT = { x = 1650, y = 20, width = 250, height = 106 }

-- Layout, in px
local PADDING = 20
local ROW_HEIGHT = 32
local LABEL_SIZE = 16
local VALUE_SIZE = 24

local NO_TIME = "-:--.---" -- Before the first lap is completed

-- Returns the rows of the panel, as { label, value, color }.
function LapTimes.get(player)
    local progress = player.progress
    local last = progress:getLastLapTime()
    local best = progress:getBestLapTime()
    return {
        { label = "LAST", value = last and formatTime(last) or NO_TIME, color = Parts.WHITE },
        { label = "BEST", value = best and formatTime(best) or NO_TIME, color = best and Parts.BEST or Parts.WHITE },
        { label = "TOTAL", value = formatTime(progress:getElapsedTime()), color = Parts.WHITE },
    }
end

-- Draws the panel; the racers are needed to keep any ship under it visible.
function LapTimes.draw(player, standings)
    local rect = LapTimes.RECT
    Parts.beginPanel(rect, standings)
    for index, row in ipairs(LapTimes.get(player)) do
        local y = rect.y + 8 + (index - 1) * ROW_HEIGHT
        Parts.text(row.label, rect.x + PADDING, y + 6, LABEL_SIZE, Parts.DIM)
        Parts.text(row.value, rect.x + PADDING, y, VALUE_SIZE, row.color, "right", rect.width - PADDING * 2)
    end
    Parts.endPanel()
end

return LapTimes -- Return the LapTimes table to make the module available for import and use in other files.
