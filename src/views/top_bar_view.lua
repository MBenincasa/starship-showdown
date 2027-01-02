-- The bar at the top center: the position of the player, the lap and the time of the lap in progress. The last column
-- is for the delta, which needs data that the race does not collect yet.
local Fonts = require("src.fonts")
local Parts = require("src.views.hud_parts")
local formatTime = require("src.util.time")

local TopBar = {} -- Declaration of an empty table named "TopBar"

TopBar.RECT = { x = 650, y = 12, width = 620, height = 104 }

local DARK_TEXT = { 0.05, 0.06, 0.1 } -- On the light box of the position

-- Returns what the bar shows: the position of the player among the racers sorted by position, the lap, the laps of
-- the race and the time of the lap.
function TopBar.get(player, standings)
    local position = 1
    for index, racer in ipairs(standings) do
        if racer == player then
            position = index
        end
    end
    local progress = player.progress
    return {
        position = "P" .. position, lap = progress.lap, maxLaps = progress.maxLaps,
        time = formatTime(progress:getCurrentLapTime()),
    }
end

-- Draws the bar; the racers are needed also to keep any ship under it visible.
function TopBar.draw(player, standings)
    if player.progress.isFinished then
        return
    end

    local data = TopBar.get(player, standings)
    local x, y = TopBar.RECT.x, TopBar.RECT.y
    Parts.beginPanel(TopBar.RECT, standings)

    Parts.color(Parts.WHITE, 0.95)
    love.graphics.rectangle("fill", x + 12, y + 10, 112, 84, 8, 8)
    Parts.text(data.position, x + 12, y + 18, 58, DARK_TEXT, "center", 112)

    Parts.text("LAP", x + 150, y + 12, 16, Parts.DIM)
    local lap = tostring(data.lap)
    Parts.text(lap, x + 150, y + 34, 46)
    Parts.text("/" .. data.maxLaps, x + 152 + Fonts.get(46):getWidth(lap), y + 50, 26, Parts.DIM)

    Parts.color(Parts.EDGE)
    love.graphics.line(x + 248, y + 16, x + 248, y + 88)
    love.graphics.line(x + 458, y + 16, x + 458, y + 88)

    Parts.text("CURRENT", x + 266, y + 12, 16, Parts.DIM)
    Parts.text(data.time, x + 266, y + 36, 42)
    Parts.text("DELTA", x + 482, y + 12, 16, Parts.DIM)
    Parts.text("-", x + 474, y + 42, 30, Parts.DIM, "center", 130)
    Parts.endPanel()
end

return TopBar -- Return the TopBar table to make the module available for import and use in other files.
