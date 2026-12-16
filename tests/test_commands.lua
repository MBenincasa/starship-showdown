local Helpers = require("tests.helpers")
local Commands = require("src.controllers.commands")

return {
    {
        name = "new commands have everything off",
        run = function()
            local commands = Commands.new()
            Helpers.equal(commands.steer, 0)
            Helpers.equal(commands.throttle, 0)
            Helpers.equal(commands.brake, 0)
            Helpers.equal(commands.respawn, false)
        end,
    },
    {
        name = "clear switches everything off and reuses the same table",
        run = function()
            local commands = Commands.new()
            commands.steer, commands.throttle, commands.brake, commands.respawn = 1, 100, 1, true
            Helpers.equal(Commands.clear(commands), commands)
            Helpers.equal(commands.steer, 0)
            Helpers.equal(commands.throttle, 0)
            Helpers.equal(commands.brake, 0)
            Helpers.equal(commands.respawn, false)
        end,
    },
    {
        name = "the boost command starts off and is cleared like the others",
        run = function()
            local commands = Commands.new()
            Helpers.equal(commands.boost, false)
            commands.boost = true
            Commands.clear(commands)
            Helpers.equal(commands.boost, false)
        end,
    },
    {
        name = "the plan for the pits is to fill up and keep the rocket, and is restored by clear",
        run = function()
            local commands = Commands.new()
            Helpers.equal(commands.pitFuel, 1)
            Helpers.equal(commands.pitRocket, nil)
            commands.pitFuel, commands.pitRocket = 0.5, "sprint"
            Commands.clear(commands)
            Helpers.equal(commands.pitFuel, 1)
            Helpers.equal(commands.pitRocket, nil)
        end,
    },
}