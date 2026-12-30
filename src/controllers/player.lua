-- Translates keyboard input into commands for a ship.
-- The ship itself knows nothing about the keyboard: it only receives commands (see commands.lua).
local Commands = require("src.controllers.commands")
local Rockets = require("src.data.rockets")
local Race = require("src.config.race")

local KEYS = {
    left = { "left", "a" },
    right = { "right", "d" },
    accelerate = { "up", "w" },
    brake = { "down", "s" },
    respawn = { "r" },
    boost = { "space" },
    pit = { "q" },
    pitFuel = { "f" },
    pitRocket = { "e" },
}

-- Levels the player can choose to fill the tank up to at the pits
local FUEL_LEVELS = { 1, 0.75, 0.5, 0.25 }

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
    self.fuelLevel = 1 -- Position in FUEL_LEVELS of the fuel to take at the pits
    self.rocketChoice = 0 -- 0 keeps the rocket, 1 and above are positions in the list of rockets
    self.wasPitDown = false
    self.wasPitFuelDown = false
    self.wasPitRocketDown = false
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
        commands.throttle = Race.FULL_THROTTLE -- With the keyboard the throttle is all or nothing
    elseif isDown(KEYS.brake) then
        commands.brake = 1
    end

    local isRespawnDown = isDown(KEYS.respawn)
    commands.respawn = isRespawnDown and not self.wasRespawnDown
    self.wasRespawnDown = isRespawnDown

    commands.boost = isDown(KEYS.boost) -- The boost lasts as long as the key is held

    local isPitDown = isDown(KEYS.pit)
    commands.pitKey = isPitDown and not self.wasPitDown
    self.wasPitDown = isPitDown

    -- The plan for the pits: one key chooses how much to fill the tank, the other the rocket to fit
    local isPitFuelDown = isDown(KEYS.pitFuel)
    if isPitFuelDown and not self.wasPitFuelDown then
        self.fuelLevel = self.fuelLevel % #FUEL_LEVELS + 1
    end
    self.wasPitFuelDown = isPitFuelDown

    local isPitRocketDown = isDown(KEYS.pitRocket)
    if isPitRocketDown and not self.wasPitRocketDown then
        self.rocketChoice = (self.rocketChoice + 1) % (#Rockets + 1)
    end
    self.wasPitRocketDown = isPitRocketDown

    commands.pitFuel = FUEL_LEVELS[self.fuelLevel]
    commands.pitRocket = self.rocketChoice > 0 and Rockets[self.rocketChoice].id or nil

    return commands
end

return PlayerController