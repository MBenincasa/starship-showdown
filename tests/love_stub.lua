-- A fake "love" table, enough to run scenes, views and main.lua with a plain Lua interpreter:
-- every drawing function does nothing. It is used by the smoke test; inside LÖVE the real API is used.
local Stub = {} -- Declaration of an empty table named "Stub"

Stub.keysDown = {} -- Keys the fake keyboard reports as pressed, for example { up = true }
Stub.quitRequested = false

local function newFont(size)
    return {
        size = size,
        getHeight = function() return size + 4 end,
        getWidth = function(_, text) return #tostring(text) * size * 0.5 end,
    }
end

function Stub.install()
    local currentFont = newFont(12)

    local graphics = setmetatable({
        newFont = function(size) return newFont(size) end,
        getFont = function() return currentFont end,
        setFont = function(font) currentFont = font end,
        getColor = function() return 1, 1, 1, 1 end,
        getWidth = function() return 1920 end,
        getHeight = function() return 1080 end,
        getDimensions = function() return 1920, 1080 end,
    }, {
        -- Any other drawing function (print, rectangle, circle...) exists and does nothing
        __index = function() return function() end end,
    })

    love = {
        _isStub = true,
        graphics = graphics,
        math = { random = function() return 0.5 end },
        timer = { getTime = function() return 0 end },
        keyboard = { isDown = function(key) return Stub.keysDown[key] == true end },
        event = { quit = function() Stub.quitRequested = true end },
        filesystem = {
            write = function() return true end,
            getSaveDirectory = function() return "/tmp/starship-showdown" end,
        },
        window = {
            setTitle = function() end,
            getDesktopDimensions = function() return 1920, 1080 end,
            setMode = function() end,
        },
        audio = {
            newSource = function()
                return { setLooping = function() end, setVolume = function(self, volume) self.volume = volume end }
            end,
            play = function() end,
        },
    }
    return love
end

return Stub -- Return the Stub table to make the module available for import and use in other files.
