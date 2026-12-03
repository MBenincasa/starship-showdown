-- Translates keyboard input into commands for a ship.
-- The ship itself knows nothing about the keyboard: it only exposes its commands.
local KEYS = {
    left = { "left", "a" },
    right = { "right", "d" },
    accelerate = { "up", "w" },
    brake = { "down", "s" },
    respawn = { "r" },
}

-- Returns true if at least one of the given keys is currently pressed.
local function isDown(keys)
    for _, key in ipairs(keys) do
        if love.keyboard.isDown(key) then
            return true
        end
    end
    return false
end

local PlayerController = {} -- Declaration of an empty table named "PlayerController"
PlayerController.__index = PlayerController

function PlayerController.new(ship)
    local self = setmetatable({}, PlayerController)
    self.ship = ship -- The ship controlled by the player
    self.wasRespawnDown = false -- Respawn triggers once per key press, not on every frame
    return self
end

-- Reads the keyboard and sends the matching commands to the ship.
function PlayerController:update(dt)
    if isDown(KEYS.left) then
        self.ship:rotateToLeft(dt)
    elseif isDown(KEYS.right) then
        self.ship:rotateToRight(dt)
    end

    if isDown(KEYS.accelerate) then
        self.ship:accelerate(dt)
    elseif isDown(KEYS.brake) then
        self.ship:brake(dt)
    end

    local isRespawnDown = isDown(KEYS.respawn)
    if isRespawnDown and not self.wasRespawnDown then
        self.ship:respawn()
    end
    self.wasRespawnDown = isRespawnDown
end

return PlayerController