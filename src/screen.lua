-- Virtual screen: the game is drawn on a fixed-size arena that is scaled to fit the player's screen,
-- so the whole arena is always visible and every ship stays inside what the player sees.
local Arena = require("src.config.arena")

local Screen = {} -- Declaration of an empty table named "Screen"

Screen.WIDTH = Arena.WIDTH -- Width of the arena, in game units
Screen.HEIGHT = Arena.HEIGHT -- Height of the arena, in game units

local ARENA_COLOR = { 0.04, 0.04, 0.07 } -- Background of the arena (the bars around it stay black)

-- Returns the scale and the offset (in real pixels) that center the arena in the window.
local function getTransform()
    local windowWidth, windowHeight = love.graphics.getDimensions()
    local scale = math.min(windowWidth / Screen.WIDTH, windowHeight / Screen.HEIGHT)
    local offsetX = (windowWidth - Screen.WIDTH * scale) / 2
    local offsetY = (windowHeight - Screen.HEIGHT * scale) / 2
    return scale, offsetX, offsetY
end

-- Starts drawing in game units: call it at the beginning of love.draw().
function Screen.begin()
    local scale, offsetX, offsetY = getTransform()
    love.graphics.setScissor(
        math.floor(offsetX), math.floor(offsetY),
        math.floor(Screen.WIDTH * scale + 0.5), math.floor(Screen.HEIGHT * scale + 0.5)
    )
    love.graphics.push()
    love.graphics.translate(offsetX, offsetY)
    love.graphics.scale(scale)

    love.graphics.setColor(ARENA_COLOR)
    love.graphics.rectangle("fill", 0, 0, Screen.WIDTH, Screen.HEIGHT)
    love.graphics.setColor(1, 1, 1)
end

-- Ends drawing in game units: call it at the end of love.draw().
function Screen.finish()
    love.graphics.pop()
    love.graphics.setScissor()
end

return Screen -- Return the Screen table to make the module available for import and use in other files.
