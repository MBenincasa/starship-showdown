-- Font cache: each font size is created once and then reused.
local Fonts = {} -- Declaration of an empty table named "Fonts"

local cache = {}

-- Returns the default LÖVE font at the given size.
function Fonts.get(size)
    if not cache[size] then
        cache[size] = love.graphics.newFont(size)
    end
    return cache[size]
end

return Fonts -- Return the Fonts table to make the module available for import and use in other files.
