-- Draws a ship: exhaust trail, engine flame and body. The ship itself only holds the data.
local Effects = require("src.config.effects")

local ShipView = {} -- Declaration of an empty table named "ShipView"

-- Draws the ship in the current color (the caller chooses it).
function ShipView.draw(ship)
    local r, g, b, a = love.graphics.getColor()
    local now = ship.clock

    -- Exhaust trail, in world coordinates, fading out with time
    for _, point in ipairs(ship.trail) do
        local life = 1 - (now - point.born) / Effects.TRAIL_LIFETIME
        if life > 0 then
            love.graphics.setColor(r, g, b, 0.4 * life)
            love.graphics.circle("fill", point.x, point.y, Effects.TRAIL_RADIUS * life)
        end
    end

    love.graphics.push() -- Save the current graphics transformation so the next ones only affect the ship
    love.graphics.translate(ship.x, ship.y) -- Move the origin to the ship's position
    love.graphics.rotate(ship.rotation) -- Rotate the coordinate system by the ship's rotation (in radians)

    -- Engine flame behind the ship, only while it is thrusting or boosting
    local isBoosting = ship.boostTimeLeft > 0
    if isBoosting or now - ship.lastThrustTime < Effects.FLAME_LINGER then
        local length = Effects.FLAME_LENGTH * (0.7 + 0.3 * love.math.random()) -- Flickers a little
        if isBoosting then
            length = length * Effects.BOOST_FLAME_FACTOR -- Longer and bluer during a boost
            love.graphics.setColor(0.35, 0.65, 1)
        else
            love.graphics.setColor(1, 0.55, 0.1)
        end
        love.graphics.polygon("fill", -8, 25, 8, 25, 0, 25 + length)
        love.graphics.setColor(isBoosting and 0.9 or 1, isBoosting and 0.95 or 0.9, isBoosting and 1 or 0.3)
        love.graphics.polygon("fill", -4, 25, 4, 25, 0, 25 + length * 0.55)
    end

    if now - ship.lastHitTime < Effects.HIT_FLASH then
        love.graphics.setColor(1, 1, 0.6, a) -- Flash after a hit
    else
        love.graphics.setColor(r, g, b, a)
    end
    love.graphics.polygon("fill", 0, -25, -15, 25, 15, 25) -- A filled polygon that represents the ship
    love.graphics.pop() -- Restore the previous graphics transformation
end

return ShipView -- Return the ShipView table to make the module available for import and use in other files.