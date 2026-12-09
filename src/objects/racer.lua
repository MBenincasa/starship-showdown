local Race = require("src.config.race")
local Arena = require("src.config.arena")

-- A racer is anyone taking part in the race: a ship, its progress on the track and
-- whoever drives it (the player's keyboard or an AI). The game treats all racers the same way.
local Racer = {} -- Declaration of an empty table named "Racer"
Racer.__index = Racer

function Racer.new(name, color, ship, progress, controller)
    local self = setmetatable({}, Racer)
    self.name = name -- Name shown in the standings
    self.color = color -- Color of the ship and of its entries in the HUD
    self.ship = ship
    self.progress = progress -- Checkpoints, laps and times
    self.controller = controller -- Sends commands to the ship every update
    return self
end

-- Update method for the Racer class. obstacles is the list of rectangles the ship can bump into.
function Racer:update(dt, obstacles)
    if self.progress.isFinished then
        return -- A racer that finished the race stops moving
    end

    self.controller:update(dt) -- Let the driver command the ship
    self.ship:update(dt) -- Update the ship's physics based on the delta time (dt)
    self.ship:keepInside(0, 0, Arena.WIDTH, Arena.HEIGHT) -- Ships bounce off the edges of the arena
    for _, obstacle in ipairs(obstacles or {}) do
        self.ship:collideWithRect(obstacle) -- ...and off the obstacles
    end
    self.progress:update(self.ship) -- Check for collisions with checkpoints
    self.progress:addTime(dt) -- Increment the timer by the delta time

    if self.ship.isRespawned then
        self.progress:addTime(Race.RESPAWN_PENALTY_SECONDS)
        self.ship.isRespawned = false
    end
end

-- Draw method for the Racer class
function Racer:draw()
    love.graphics.setColor(self.color) -- Set the drawing color to the racer's color
    self.ship:draw()
    love.graphics.setColor(1, 1, 1) -- Reset the drawing color to white
end

return Racer -- Return the Racer table to make the class available for import and use in other files.