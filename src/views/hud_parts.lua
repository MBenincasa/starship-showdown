-- What the panels of the HUD share: their look, the icons, the badge of a rocket and the way a panel turns
-- see-through when a ship goes under it.
local Fonts = require("src.fonts")

local Parts = {} -- Declaration of an empty table named "Parts"

Parts.WHITE = { 1, 1, 1 }
Parts.DIM = { 0.55, 0.59, 0.7 }
Parts.EDGE = { 0.22, 0.25, 0.38 }
Parts.FUEL = { 0.35, 0.9, 0.45 }
Parts.HEAT = { 1, 0.58, 0.12 }
Parts.ALERT = { 1, 0.27, 0.22 }
Parts.WARNING = { 1, 0.83, 0.25 }
Parts.BOOST = { 0.35, 0.68, 1 }
Parts.BOOST_ACTIVE = { 0.9, 0.95, 1 }
Parts.LOCKED = { 0.5, 0.52, 0.58 }
Parts.BEST = { 0.76, 0.5, 1 } -- The best lap, purple as in racing games

local PANEL = { 0.055, 0.065, 0.11 }
local PANEL_OPACITY = 0.94
local SEE_THROUGH = 0.35 -- Opacity of a panel, and of what is on it, while a ship is under it
local SHIP_REACH = 25 -- px from the center of a ship to its farthest point

local opacity = 1 -- Of the panel being drawn

-- Returns how opaque a panel ({ x, y, width, height }) is: less while any ship is under it, so that no ship is hidden.
function Parts.getOpacity(rect, racers)
    for _, racer in ipairs(racers) do
        local ship = racer.ship
        if ship.x > rect.x - SHIP_REACH and ship.x < rect.x + rect.width + SHIP_REACH
            and ship.y > rect.y - SHIP_REACH and ship.y < rect.y + rect.height + SHIP_REACH then
            return SEE_THROUGH
        end
    end
    return 1
end

-- Sets a color of the panel being drawn, with an optional alpha.
function Parts.color(color, alpha)
    love.graphics.setColor(color[1], color[2], color[3], (alpha or 1) * opacity)
end

-- Draws the background of a panel, with an optional stripe of color on its left. What is drawn next with
-- Parts.color belongs to it, until Parts.endPanel.
function Parts.beginPanel(rect, racers, accent)
    opacity = Parts.getOpacity(rect, racers)
    Parts.color(PANEL, PANEL_OPACITY)
    love.graphics.rectangle("fill", rect.x, rect.y, rect.width, rect.height, 10, 10)
    love.graphics.setLineWidth(1)
    Parts.color(Parts.EDGE)
    love.graphics.rectangle("line", rect.x, rect.y, rect.width, rect.height, 10, 10)
    if accent then
        Parts.color(accent)
        love.graphics.rectangle("fill", rect.x, rect.y + 10, 4, rect.height - 20)
    end
end

function Parts.endPanel()
    opacity = 1
    love.graphics.setColor(1, 1, 1)
end

-- Writes a text at (x, y). With a width it is aligned inside it: "left", "center" or "right".
function Parts.text(value, x, y, size, color, align, width)
    love.graphics.setFont(Fonts.get(size))
    Parts.color(color or Parts.WHITE)
    if align then
        love.graphics.printf(value, x, y, width, align)
    else
        love.graphics.print(value, x, y)
    end
end

-- The icons are made of primitives, about twice the size s wide and tall around (x, y).
function Parts.fuelIcon(x, y, s, color)
    Parts.color(color)
    love.graphics.circle("fill", x, y + s * 0.3, s * 0.65)
    love.graphics.polygon("fill", x - s * 0.6, y + s * 0.05, x, y - s, x + s * 0.6, y + s * 0.05)
end

function Parts.heatIcon(x, y, s, color)
    Parts.color(color)
    love.graphics.rectangle("fill", x - s * 0.22, y - s, s * 0.44, s * 1.4, s * 0.22, s * 0.22)
    love.graphics.circle("fill", x, y + s * 0.5, s * 0.45)
    love.graphics.setLineWidth(2)
    for i = 0, 2 do
        local tickY = y - s * 0.75 + i * s * 0.35
        love.graphics.line(x + s * 0.35, tickY, x + s * 0.7, tickY)
    end
    love.graphics.setLineWidth(1)
end

function Parts.boostIcon(x, y, s, color)
    Parts.color(color)
    love.graphics.polygon("fill", x + s * 0.25, y - s, x - s * 0.55, y + s * 0.15, x + s * 0.05, y + s * 0.15)
    love.graphics.polygon("fill", x - s * 0.25, y + s, x + s * 0.55, y - s * 0.15, x - s * 0.05, y - s * 0.15)
end

function Parts.pitIcon(x, y, s, color) -- A wrench
    Parts.color(color)
    love.graphics.setLineWidth(s * 0.35)
    love.graphics.line(x - s * 0.6, y + s * 0.6, x + s * 0.25, y - s * 0.25)
    love.graphics.setLineWidth(s * 0.25)
    love.graphics.arc("line", "open", x + s * 0.45, y - s * 0.45, s * 0.42, -0.1, math.pi * 1.6)
    love.graphics.setLineWidth(1)
end

-- A rocket as racing games show a tyre compound: a ring in its color with its initial.
function Parts.badge(x, y, radius, rocket)
    Parts.color(rocket.color)
    love.graphics.setLineWidth(math.max(3, radius * 0.2))
    love.graphics.circle("line", x, y, radius)
    love.graphics.setLineWidth(1)
    local size = math.floor(radius * 1.1)
    Parts.text(rocket.name:sub(1, 1), x - radius, y - Fonts.get(size):getHeight() / 2, size, Parts.WHITE, "center", radius * 2)
end

return Parts -- Return the Parts table to make the module available for import and use in other files.
