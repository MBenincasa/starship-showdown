-- Draws the pit zone of a track: an area marked "PIT" where ships can stop to refuel and change rocket.
local Fonts = require("src.fonts")

local PitView = {} -- Declaration of an empty table named "PitView"

local FONT_SIZE = 30
local FILL_COLOR = { 0.3, 0.24, 0.05, 0.55 }
local LINE_COLOR = { 1, 0.8, 0.2 }
local DASH = 14

-- Draws a dashed line between two points of a horizontal or vertical side.
local function dashedLine(x1, y1, x2, y2)
    local length = math.max(math.abs(x2 - x1), math.abs(y2 - y1))
    local dx, dy = (x2 - x1) / length, (y2 - y1) / length
    for position = 0, length - 1, DASH * 2 do
        local stop = math.min(position + DASH, length)
        love.graphics.line(x1 + dx * position, y1 + dy * position, x1 + dx * stop, y1 + dy * stop)
    end
end

-- Draws the zone ({ x, y, width, height }); does nothing if the track has no pit.
function PitView.draw(zone)
    if not zone then
        return
    end

    love.graphics.setColor(FILL_COLOR)
    love.graphics.rectangle("fill", zone.x, zone.y, zone.width, zone.height)

    love.graphics.setColor(LINE_COLOR)
    love.graphics.setLineWidth(3)
    dashedLine(zone.x, zone.y, zone.x + zone.width, zone.y)
    dashedLine(zone.x + zone.width, zone.y, zone.x + zone.width, zone.y + zone.height)
    dashedLine(zone.x + zone.width, zone.y + zone.height, zone.x, zone.y + zone.height)
    dashedLine(zone.x, zone.y + zone.height, zone.x, zone.y)
    love.graphics.setLineWidth(1)

    local previousFont = love.graphics.getFont()
    local font = Fonts.get(FONT_SIZE)
    love.graphics.setFont(font)
    love.graphics.printf("PIT", zone.x, zone.y + (zone.height - font:getHeight()) / 2, zone.width, "center")
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
    love.graphics.setColor(1, 1, 1)
end

return PitView -- Return the PitView table to make the module available for import and use in other files.