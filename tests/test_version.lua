local Helpers = require("tests.helpers")
local Version = require("src.version")
local Config = require("config")

return {
    {
        name = "the version has the form 1.2.3, with an optional suffix such as -dev",
        run = function()
            Helpers.equal(type(Version), "string")
            Helpers.truthy(Version:match("^%d+%.%d+%.%d+$") or Version:match("^%d+%.%d+%.%d+%-%w+$"), "version " .. Version)
        end,
    },
    {
        name = "the version of the game is the same as the one in config.lua",
        run = function()
            Helpers.equal(Version, Config.version)
        end,
    },
}