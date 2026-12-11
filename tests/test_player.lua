-- The player's controller, with the fake keyboard of the test stub (it doesn't apply inside LÖVE).
local Helpers = require("tests.helpers")
local PlayerController = require("src.controllers.player")

local function usesStubKeyboard()
    return love and love._isStub
end

local function keyboard()
    return require("tests.love_stub")
end

local function press(...)
    local keys = keyboard().keysDown
    for key in pairs(keys) do keys[key] = nil end
    for _, key in ipairs({ ... }) do keys[key] = true end
end

return {
    {
        name = "no keys, no commands",
        skip = function() return not usesStubKeyboard() end,
        run = function()
            press()
            local commands = PlayerController.new():decide({})
            Helpers.equal(commands.steer, 0)
            Helpers.equal(commands.throttle, 0)
            Helpers.equal(commands.brake, 0)
            Helpers.equal(commands.respawn, false)
            Helpers.equal(commands.boost, false)
        end,
    },
    {
        name = "arrows and letters steer, accelerate and brake",
        skip = function() return not usesStubKeyboard() end,
        run = function()
            local controller = PlayerController.new()
            press("left"); Helpers.equal(controller:decide({}).steer, -1)
            press("a"); Helpers.equal(controller:decide({}).steer, -1)
            press("right"); Helpers.equal(controller:decide({}).steer, 1)
            press("d"); Helpers.equal(controller:decide({}).steer, 1)
            press("up"); Helpers.equal(controller:decide({}).throttle, 1)
            press("w"); Helpers.equal(controller:decide({}).throttle, 1)
            press("down"); Helpers.equal(controller:decide({}).brake, 1)
            press("s"); Helpers.equal(controller:decide({}).brake, 1)
            press("up", "down")
            local commands = controller:decide({})
            Helpers.equal(commands.throttle, 1, "the accelerator wins over the brake")
            Helpers.equal(commands.brake, 0)
            press()
        end,
    },
    {
        name = "respawn and boost happen once per key press, not on every frame",
        skip = function() return not usesStubKeyboard() end,
        run = function()
            local controller = PlayerController.new()
            press("r", "space")
            local first = controller:decide({})
            Helpers.equal(first.respawn, true)
            Helpers.equal(first.boost, true)

            local held = controller:decide({})
            Helpers.equal(held.respawn, false, "still held")
            Helpers.equal(held.boost, false, "still held")

            press()
            controller:decide({})
            press("space")
            Helpers.equal(controller:decide({}).boost, true, "pressed again")
            press()
        end,
    },
}