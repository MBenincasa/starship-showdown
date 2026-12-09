local Race = require("src.config.race")

local Checkpoint = {} -- Declaration of an empty table named "Checkpoint"
Checkpoint.__index = Checkpoint -- Set the index of the "Checkpoint" table to itself

local CURRENT_COLOR = { 0.5, 0.5, 1 } -- The checkpoint to reach now
local NEXT_COLOR = { 1, 0.85, 0.3 } -- The checkpoint to reach after the current one
local OTHER_COLOR = { 0.5, 0.5, 0.55 } -- All the others
local ARROW_SIZE = 14 -- Length of the arrow head that points to the next checkpoint

function Checkpoint.new(x, y, order)
    local self = setmetatable({}, Checkpoint)
    self.x = x
    self.y = y
    self.order = order -- Order/index of the checkpoint
    self.radius = Race.CHECKPOINT_RADIUS -- Radius of the checkpoint circle
    return self
end

-- Draws a thin line with an arrow head from one checkpoint to another, showing where to go next
local function drawConnection(from, to)
    local dx, dy = to.x - from.x, to.y - from.y
    local length = math.sqrt(dx * dx + dy * dy)
    if length <= from.radius + to.radius then
        return -- Too close to draw anything useful
    end

    local dirX, dirY = dx / length, dy / length
    local startX, startY = from.x + dirX * from.radius, from.y + dirY * from.radius
    local endX, endY = to.x - dirX * to.radius, to.y - dirY * to.radius
    local perpX, perpY = -dirY, dirX

    love.graphics.setColor(NEXT_COLOR[1], NEXT_COLOR[2], NEXT_COLOR[3], 0.45)
    love.graphics.setLineWidth(2)
    love.graphics.line(startX, startY, endX, endY)
    love.graphics.polygon("fill",
        endX, endY,
        endX - dirX * ARROW_SIZE + perpX * ARROW_SIZE * 0.5, endY - dirY * ARROW_SIZE + perpY * ARROW_SIZE * 0.5,
        endX - dirX * ARROW_SIZE - perpX * ARROW_SIZE * 0.5, endY - dirY * ARROW_SIZE - perpY * ARROW_SIZE * 0.5
    )
end

-- Draws all the checkpoints. currentIndex is the one to reach now and nextIndex the one after it;
-- either can be nil (for example when there is nothing left to reach).
function Checkpoint.draw(checkpoints, currentIndex, nextIndex)
    local font = love.graphics.getFont()
    local textHeight = font:getHeight()

    -- A line from the current checkpoint to the next one shows the direction to leave the current one
    local current = currentIndex and checkpoints[currentIndex]
    local following = nextIndex and nextIndex ~= currentIndex and checkpoints[nextIndex]
    if current and following then
        drawConnection(current, following)
    end

    for _, checkpoint in ipairs(checkpoints) do
        local text = tostring(checkpoint.order)
        local textWidth = font:getWidth(text)
        local labelColor

        if checkpoint.order == currentIndex then
            -- Draw the current checkpoint as a filled circle with a different color and a pulsing ring
            love.graphics.setColor(CURRENT_COLOR)
            love.graphics.circle("fill", checkpoint.x, checkpoint.y, checkpoint.radius)

            local pulse = 6 + 3 * math.sin(love.timer.getTime() * 5)
            love.graphics.setColor(CURRENT_COLOR[1], CURRENT_COLOR[2], CURRENT_COLOR[3], 0.5)
            love.graphics.setLineWidth(2)
            love.graphics.circle("line", checkpoint.x, checkpoint.y, checkpoint.radius + pulse)
            labelColor = { 1, 1, 1 }
        elseif checkpoint.order == nextIndex then
            -- Draw the next checkpoint with a thick ring in a different color
            love.graphics.setColor(NEXT_COLOR)
            love.graphics.setLineWidth(3)
            love.graphics.circle("line", checkpoint.x, checkpoint.y, checkpoint.radius)
            labelColor = NEXT_COLOR
        else
            -- Draw the other checkpoints as dim outlined circles
            love.graphics.setColor(OTHER_COLOR)
            love.graphics.setLineWidth(1)
            love.graphics.circle("line", checkpoint.x, checkpoint.y, checkpoint.radius)
            labelColor = OTHER_COLOR
        end

        -- Draw the text label at the center of the circle
        love.graphics.setColor(labelColor)
        love.graphics.print(text, checkpoint.x - textWidth / 2, checkpoint.y - textHeight / 2)
    end

    love.graphics.setLineWidth(1) -- Reset the line width
    love.graphics.setColor(1, 1, 1) -- Reset the color
end

return Checkpoint