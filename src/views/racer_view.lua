-- Draws a racer: its ship in the racer's color.
local ShipView = require("src.views.ship_view")

local RacerView = {} -- Declaration of an empty table named "RacerView"

function RacerView.draw(racer)
    love.graphics.setColor(racer.color) -- Set the drawing color to the racer's color
    ShipView.draw(racer.ship)
    love.graphics.setColor(1, 1, 1) -- Reset the drawing color to white
end

return RacerView -- Return the RacerView table to make the module available for import and use in other files.
