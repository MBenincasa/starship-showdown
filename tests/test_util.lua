local Helpers = require("tests.helpers")
local formatTime = require("src.util.time")

return {
    {
        name = "formatTime shows minutes, seconds and milliseconds",
        run = function()
            Helpers.equal(formatTime(0), "0:00.000")
            Helpers.equal(formatTime(7.412), "0:07.412")
            Helpers.equal(formatTime(65.25), "1:05.250")
            Helpers.equal(formatTime(600), "10:00.000")
        end,
    },
    {
        name = "formatTime rounds to the millisecond without showing 60 seconds",
        run = function()
            Helpers.equal(formatTime(59.9996), "1:00.000")
            Helpers.equal(formatTime(125.0004), "2:05.000")
        end,
    },
}
