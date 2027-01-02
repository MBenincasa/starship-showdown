-- The boost bar at the bottom center, where the eyes can find it while driving: the boost is the one thing of the ship
-- that is used on the spur of the moment. Gray while it is locked, almost white while it is on.
local Parts = require("src.views.hud_parts")

local BoostView = {} -- Declaration of an empty table named "BoostView"

BoostView.RECT = { x = 720, y = 1012, width = 480, height = 48 }

-- Layout, in px from the left of the panel and from its top
local ICON_X = 30
local BAR_X, BAR_WIDTH, BAR_Y, BAR_HEIGHT = 54, 330, 15, 18
local PERCENT_X, PERCENT_WIDTH = 390, 74 -- Room for "100%"
local SEGMENTS = 20
local SEGMENT_GAP = 3

-- Returns what the bar shows: the percentage, how many segments are lit and their color.
function BoostView.get(ship)
    local ratio = ship:getBoostRatio()
    return {
        percent = math.floor(ratio * 100 + 0.5) .. "%",
        lit = math.floor(ratio * SEGMENTS + 0.5),
        color = ship.boostLocked and Parts.LOCKED or (ship.boostActive and Parts.BOOST_ACTIVE or Parts.BOOST),
    }
end

-- Draws the bar of the player; racers are all the ships, which must stay visible through it.
function BoostView.draw(player, racers)
    local data = BoostView.get(player.ship)
    local rect = BoostView.RECT
    Parts.beginPanel(rect, racers)
    Parts.boostIcon(rect.x + ICON_X, rect.y + rect.height / 2, 14, data.color)

    local segmentWidth = (BAR_WIDTH - (SEGMENTS - 1) * SEGMENT_GAP) / SEGMENTS
    for i = 1, SEGMENTS do
        if i <= data.lit then
            Parts.color(data.color)
        else
            Parts.color(Parts.WHITE, 0.12)
        end
        love.graphics.rectangle("fill", rect.x + BAR_X + (i - 1) * (segmentWidth + SEGMENT_GAP), rect.y + BAR_Y,
            segmentWidth, BAR_HEIGHT, 2, 2)
    end
    Parts.text(data.percent, rect.x + PERCENT_X, rect.y + 11, 22, data.color, "right", PERCENT_WIDTH)
    Parts.endPanel()
end

return BoostView -- Return the BoostView table to make the module available for import and use in other files.
