-- Small helpers shared by the tests.
local Helpers = {} -- Declaration of an empty table named "Helpers"

local function describe(message)
    return message and (message .. ": ") or ""
end

-- Fails unless the two values are equal.
function Helpers.equal(actual, expected, message)
    if actual ~= expected then
        error(string.format("%sexpected %s but got %s", describe(message), tostring(expected), tostring(actual)), 2)
    end
end

-- Fails unless the two numbers differ by at most tolerance.
function Helpers.near(actual, expected, tolerance, message)
    if type(actual) ~= "number" or math.abs(actual - expected) > tolerance then
        error(string.format("%sexpected %s (+/- %s) but got %s", describe(message), tostring(expected), tostring(tolerance), tostring(actual)), 2)
    end
end

-- Fails unless the value is true (anything but nil and false).
function Helpers.truthy(value, message)
    if not value then
        error(describe(message) .. "expected a true value but got " .. tostring(value), 2)
    end
end

-- Fails unless the value is nil or false.
function Helpers.falsy(value, message)
    if value then
        error(describe(message) .. "expected nil or false but got " .. tostring(value), 2)
    end
end

-- Runs fn with a fake keyboard, and puts the real one back afterwards.
-- fn receives a table where keys can be set: keys.up = true makes the "up" key look pressed.
function Helpers.withKeys(fn)
    local keys = {}
    local original = love.keyboard.isDown
    love.keyboard.isDown = function(key) return keys[key] == true end
    local ok, err = pcall(fn, keys)
    love.keyboard.isDown = original
    if not ok then
        error(err, 0)
    end
end

-- Runs fn without letting it print anything (the simulation scene prints its report).
function Helpers.silenced(fn)
    local original = print
    print = function() end
    local ok, err = pcall(fn)
    print = original
    if not ok then
        error(err, 0)
    end
end

-- Returns the names of the files in a directory of the project, or nil if it can't be listed.
function Helpers.listFiles(directory)
    if love and love.filesystem and love.filesystem.getDirectoryItems then
        return love.filesystem.getDirectoryItems(directory)
    end

    local pipe = io.popen and io.popen('ls "' .. directory .. '" 2>/dev/null')
    if not pipe then
        return nil
    end
    local names = {}
    for name in pipe:lines() do
        names[#names + 1] = name
    end
    pipe:close()
    return #names > 0 and names or nil
end

-- Returns the content of a file of the project, or nil if it can't be read.
function Helpers.readFile(path)
    if love and love.filesystem and love.filesystem.read then
        return (love.filesystem.read(path))
    end
    local file = io.open(path, "rb")
    if not file then
        return nil
    end
    local content = file:read("*a")
    file:close()
    return content
end

return Helpers -- Return the Helpers table to make the module available for import and use in other files.