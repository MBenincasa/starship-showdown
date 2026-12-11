-- Translates keyboard input into commands for a ship.
-- The ship itself knows nothing about the keyboard: it only receives commands (see commands.lua).
local Commands = require("src.controllers.commands")

local KEYS = {
    left = { "left", "a" },
    right = { "right", "d" },
    accelerate = { "up", "w" },
    brake = { "down", "s" },
    respawn = { "r" },
    boost = { "space" },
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

function PlayerController.new()
    local self = setmetatable({}, PlayerController)
    self.wasRespawnDown = false -- Respawn triggers once per key press, not on every frame
    self.wasBoostDown = false -- And so does the boost
    self.commands = Commands.new()
    return self
end

-- Reads the keyboard and returns the commands for the ship.
function PlayerController:decide(situation)
    local commands = Commands.clear(self.commands)

    if isDown(KEYS.left) then
        commands.steer = -1
    elseif isDown(KEYS.right) then
        commands.steer = 1
    end

    if isDown(KEYS.accelerate) then
        commands.throttle = 1
    elseif isDown(KEYS.brake) then
        commands.brake = 1
    end

    local isRespawnDown = isDown(KEYS.respawn)
    commands.respawn = isRespawnDown and not self.wasRespawnDown
    self.wasRespawnDown = isRespawnDown

    local isBoostDown = isDown(KEYS.boost)
    commands.boost = isBoostDown and not self.wasBoostDown
    self.wasBoostDown = isBoostDown

    return commands
end

return PlayerController