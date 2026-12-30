-- The player's controller, with a fake keyboard (it works the same inside LÖVE and with a plain Lua interpreter).
local Helpers = require("tests.helpers")
local PlayerController = require("src.controllers.player")

-- Makes exactly the given keys look pressed
local function press(keys, ...)
    for key in pairs(keys) do
        keys[key] = nil
    end
    for _, key in ipairs({ ... }) do
        keys[key] = true
    end
end

return {
    {
        name = "no keys, no commands",
        run = function()
            Helpers.withKeys(function(keys)
                press(keys)
                local commands = PlayerController.new():decide({})
                Helpers.equal(commands.steer, 0)
                Helpers.equal(commands.throttle, 0)
                Helpers.equal(commands.brake, 0)
                Helpers.equal(commands.respawn, false)
                Helpers.equal(commands.boost, false)
            end)
        end,
    },
    {
        name = "arrows and letters steer, accelerate and brake",
        run = function()
            Helpers.withKeys(function(keys)
                local controller = PlayerController.new()
                press(keys, "left"); Helpers.equal(controller:decide({}).steer, -1)
                press(keys, "a"); Helpers.equal(controller:decide({}).steer, -1)
                press(keys, "right"); Helpers.equal(controller:decide({}).steer, 1)
                press(keys, "d"); Helpers.equal(controller:decide({}).steer, 1)
                press(keys, "up"); Helpers.equal(controller:decide({}).throttle, 100)
                press(keys, "w"); Helpers.equal(controller:decide({}).throttle, 100)
                press(keys, "down"); Helpers.equal(controller:decide({}).brake, 1)
                press(keys, "s"); Helpers.equal(controller:decide({}).brake, 1)
                press(keys, "up", "down")
                local commands = controller:decide({})
                Helpers.equal(commands.throttle, 100, "the accelerator wins over the brake")
                Helpers.equal(commands.brake, 0)
            end)
        end,
    },
    {
        name = "the fake keyboard is removed when the test is over",
        run = function()
            local before = love.keyboard.isDown
            Helpers.withKeys(function() end)
            Helpers.equal(love.keyboard.isDown, before)
        end,
    },
    {
        name = "F chooses how much fuel to take at the pits and E which rocket to fit, one step per key press",
        run = function()
            Helpers.withKeys(function(keys)
                local controller = PlayerController.new()
                local commands = controller:decide({})
                Helpers.equal(commands.pitFuel, 1, "starts by filling up")
                Helpers.equal(commands.pitRocket, nil, "and keeping the rocket")

                local expected = { 0.75, 0.5, 0.25, 1 }
                for _, level in ipairs(expected) do
                    press(keys, "f")
                    Helpers.equal(controller:decide({}).pitFuel, level)
                    Helpers.equal(controller:decide({}).pitFuel, level, "holding the key does not go on")
                    press(keys)
                    controller:decide({})
                end

                local rockets = { "sprint", "balanced", "cruiser", nil }
                for step = 1, 4 do
                    press(keys, "e")
                    Helpers.equal(controller:decide({}).pitRocket, rockets[step])
                    press(keys)
                    controller:decide({})
                end
            end)
        end,
    },
    {
        name = "the respawn happens once per key press, not on every frame",
        run = function()
            Helpers.withKeys(function(keys)
                local controller = PlayerController.new()
                press(keys, "r")
                Helpers.equal(controller:decide({}).respawn, true)
                Helpers.equal(controller:decide({}).respawn, false, "still held")
                press(keys)
                controller:decide({})
                press(keys, "r")
                Helpers.equal(controller:decide({}).respawn, true, "pressed again")
            end)
        end,
    },
    {
        name = "Q is the pit key, once per key press",
        run = function()
            Helpers.withKeys(function(keys)
                local controller = PlayerController.new()
                Helpers.equal(controller:decide({}).pitKey, false)
                press(keys, "q")
                Helpers.equal(controller:decide({}).pitKey, true)
                Helpers.equal(controller:decide({}).pitKey, false, "still held")
                press(keys)
                controller:decide({})
                press(keys, "q")
                Helpers.equal(controller:decide({}).pitKey, true, "pressed again")
            end)
        end,
    },
    {
        name = "the boost lasts as long as the key is held",
        run = function()
            Helpers.withKeys(function(keys)
                local controller = PlayerController.new()
                Helpers.equal(controller:decide({}).boost, false)
                press(keys, "space")
                Helpers.equal(controller:decide({}).boost, true)
                Helpers.equal(controller:decide({}).boost, true, "still held")
                press(keys)
                Helpers.equal(controller:decide({}).boost, false, "released")
            end)
        end,
    },
}