-- Obstacles are axis-aligned rectangles ({ x, y, width, height }) that ships must avoid.
-- They come from the track data; the collision with ships is handled by Ship:collideWithRect.
local Obstacle = {} -- Declaration of an empty table named "Obstacle"

local FILL_COLOR = { 0.22, 0.24, 0.34 }
local LINE_COLOR = { 0.55, 0.6, 0.8 }

-- Draws all the obstacles of a track.
function Obstacle.draw(obstacles)
    for _, obstacle in ipairs(obstacles) do
        love.graphics.setColor(FILL_COLOR)
        love.graphics.rectangle("fill", obstacle.x, obstacle.y, obstacle.width, obstacle.height)
        love.graphics.setColor(LINE_COLOR)
        love.graphics.rectangle("line", obstacle.x, obstacle.y, obstacle.width, obstacle.height)
    end

    love.graphics.setColor(1, 1, 1) -- Reset the color
end

return Obstacle -- Return the Obstacle table to make the module available for import and use in other files.