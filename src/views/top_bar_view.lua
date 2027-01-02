-- The bar at the top center: the position of the player, the lap, the time of the lap in progress and the delta
-- against the best lap, green when faster and red when slower.
local Fonts = require("src.fonts")
local Parts = require("src.views.hud_parts")
local formatTime = require("src.util.time")

local TopBar = {} -- Declaration of an empty table named "TopBar"

TopBar.RECT = { x = 650, y = 12, width = 620, height = 104 }

local DARK_TEXT = { 0.05, 0.06, 0.1 } -- On the light box of the position
local DELTA_BOX_ALPHA = 0.18 -- Of the color behind the delta

-- Returns the delta as the bar writes it and its color. From 100 s (a long stop, many respawns) one decimal is enough.
local function deltaText(delta)
    if not delta then
        return "-", Parts.DIM
    end
    local text = string.format(math.abs(delta) < 100 and "%+.3f" or "%+.1f", delta)
    return text, delta < 0 and Parts.FUEL or Parts.ALERT
end

-- Returns what the bar shows: the position of the player among the racers sorted by position, the lap, the laps of
-- the race, the time of the lap and the delta with its color.
function TopBar.get(player, standings)
    local position = 1
    for index, racer in ipairs(standings) do
        if racer == player then
            position = index
        end
    end
    local progress = player.progress
    local delta, deltaColor = deltaText(progress:getDelta())
    return {
        position = "P" .. position, lap = progress.lap, maxLaps = progress.maxLaps,
        time = formatTime(progress:getCurrentLapTime()),
        delta = delta, deltaColor = deltaColor,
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
    if data.deltaColor ~= Parts.DIM then
        Parts.color(data.deltaColor, DELTA_BOX_ALPHA)
        love.graphics.rectangle("fill", x + 472, y + 40, 136, 44, 6, 6)
    end
    Parts.text(data.delta, x + 472, y + 45, 30, data.deltaColor, "center", 136)
    Parts.endPanel()
end

return TopBar -- Return the TopBar table to make the module available for import and use in other files.
