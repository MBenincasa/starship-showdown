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
                press(keys, "up"); Helpers.equal(controller:decide({}).throttle, 1)
                press(keys, "w"); Helpers.equal(controller:decide({}).throttle, 1)
                press(keys, "down"); Helpers.equal(controller:decide({}).brake, 1)
                press(keys, "s"); Helpers.equal(controller:decide({}).brake, 1)
                press(keys, "up", "down")
                local commands = controller:decide({})
                Helpers.equal(commands.throttle, 1, "the accelerator wins over the brake")
                Helpers.equal(commands.brake, 0)
            end)
        end,
    },
    {
        name = "respawn and boost happen once per key press, not on every frame",
        run = function()
            Helpers.withKeys(function(keys)
                local controller = PlayerController.new()
                press(keys, "r", "space")
                local first = controller:decide({})
                Helpers.equal(first.respawn, true)
                Helpers.equal(first.boost, true)

                local held = controller:decide({})
                Helpers.equal(held.respawn, false, "still held")
                Helpers.equal(held.boost, false, "still held")

                press(keys)
                controller:decide({})
                press(keys, "space")
                Helpers.equal(controller:decide({}).boost, true, "pressed again")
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
}