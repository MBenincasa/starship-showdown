-- Formats a time in seconds as minutes:seconds.milliseconds, for example 1:05.250.
local function formatTime(seconds)
    local milliseconds = math.floor(seconds * 1000 + 0.5)
    local minutes = math.floor(milliseconds / 60000)
    return string.format("%d:%06.3f", minutes, (milliseconds - minutes * 60000) / 1000)
end

return formatTime -- The module is the function itself: local formatTime = require("src.util.time")
