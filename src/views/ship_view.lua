-- Draws a ship: exhaust trail, engine flame, body and the nozzles of its rocket. The ship itself only holds the data.
local Effects = require("src.config.effects")

local ShipView = {} -- Declaration of an empty table named "ShipView"

local NOZZLE_TOP = 20 -- Where the nozzles start, in the ship's coordinates (the back of the hull is at 25)
local NOZZLE_BOTTOM = 29 -- Where they end, and where the flame starts
local BOOST_OUTER = { 0.35, 0.65, 1 } -- Colors of the flame during a boost, whatever the rocket
local BOOST_INNER = { 0.9, 0.95, 1 }

-- Draws the flame of every nozzle of the rocket. Its length follows the throttle and flickers; during a boost it is
-- longer and bluer.
local function drawFlames(ship)
    local isBoosting = ship.boostTimeLeft > 0
    if not isBoosting and ship.flame < 0.03 then
        return -- The engine is off
    end

    local look = ship.rocket.look
    local length = look.flameLength * (0.3 + 0.7 * ship.flame) * (1 - look.flicker * love.math.random())
    local width = look.flameWidth
    if isBoosting then
        length = length * Effects.BOOST_FLAME_FACTOR
        width = width * 1.15
    end

    for _, x in ipairs(look.nozzles) do
        love.graphics.setColor(isBoosting and BOOST_OUTER or look.flameOuter)
        love.graphics.polygon("fill", x - width / 2, NOZZLE_BOTTOM, x + width / 2, NOZZLE_BOTTOM, x, NOZZLE_BOTTOM + length)
        love.graphics.setColor(isBoosting and BOOST_INNER or look.flameInner)
        love.graphics.polygon("fill", x - width / 4, NOZZLE_BOTTOM, x + width / 4, NOZZLE_BOTTOM, x, NOZZLE_BOTTOM + length * 0.55)
    end
end

-- Draws the nozzles of the rocket at the back of the hull, in the color of the rocket.
local function drawNozzles(ship)
    local look = ship.rocket.look
    love.graphics.setColor(ship.rocket.color)
    for _, x in ipairs(look.nozzles) do
        love.graphics.rectangle("fill", x - look.nozzleWidth / 2, NOZZLE_TOP, look.nozzleWidth, NOZZLE_BOTTOM - NOZZLE_TOP)
    end
end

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

    drawFlames(ship)

    if now - ship.lastHitTime < Effects.HIT_FLASH then
        love.graphics.setColor(1, 1, 0.6, a) -- Flash after a hit
    else
        love.graphics.setColor(r, g, b, a)
    end
    love.graphics.polygon("fill", 0, -25, -15, 25, 15, 25) -- A filled polygon that represents the ship

    drawNozzles(ship)
    love.graphics.pop() -- Restore the previous graphics transformation
end

return ShipView -- Return the ShipView table to make the module available for import and use in other files.