-- Rules about how the code is organised, checked on the source files themselves:
--   * the simulation (src/sim), the configuration, the data and the tools never use the graphics or the
--     window of LÖVE, so a race can run without them;
--   * the simulation never depends on views, scenes or user interface modules.
local Helpers = require("tests.helpers")

-- Directories that must be free of the LÖVE API (the player's controller is allowed to read the keyboard)
local PURE_DIRECTORIES = { "src/sim", "src/config", "src/data", "src/data/tracks", "src/tools", "src/util" }
local FORBIDDEN_API = { "love.graphics", "love.timer", "love.window", "love.audio", "love.keyboard", "love.mouse", "love.event", "love.filesystem" }
local FORBIDDEN_REQUIRES = { "src.views", "src.scenes", "src.fonts", "src.screen", "src.settings" }

-- Files that still break a rule, with the reason. The list should only get shorter.
local EXCEPTIONS = {
    ["src/sim/ship.lua"] = "Ship:debug() reads the keyboard and draws text: the debug mode will be reworked",
}

local function stripCommentsAndStrings(source)
    return source:gsub('"[^"\n]*"', '""'):gsub("%-%-[^\n]*", "")
end

local function checkDirectories(directories, check)
    local checked = 0
    for _, directory in ipairs(directories) do
        local names = Helpers.listFiles(directory)
        if names then
            for _, name in ipairs(names) do
                if name:match("%.lua$") then
                    local path = directory .. "/" .. name
                    local source = Helpers.readFile(path)
                    if source then
                        checked = checked + 1
                        check(path, source)
                    end
                end
            end
        end
    end
    return checked
end

local function cannotListFiles()
    return Helpers.listFiles("src/sim") == nil
end

return {
    {
        name = "the simulation, configuration, data and tools do not use the LÖVE API",
        skip = cannotListFiles,
        run = function()
            local checked = checkDirectories(PURE_DIRECTORIES, function(path, source)
                if EXCEPTIONS[path] then
                    return
                end
                local code = stripCommentsAndStrings(source)
                for _, api in ipairs(FORBIDDEN_API) do
                    Helpers.falsy(code:find(api, 1, true), path .. " uses " .. api)
                end
            end)
            Helpers.truthy(checked >= 10, "the files were found (" .. checked .. ")")
        end,
    },
    {
        name = "the simulation does not depend on views, scenes or the user interface",
        skip = cannotListFiles,
        run = function()
            local checked = checkDirectories({ "src/sim", "src/tools", "src/config", "src/data", "src/data/tracks", "src/controllers" }, function(path, source)
                for _, module in ipairs(FORBIDDEN_REQUIRES) do
                    Helpers.falsy(source:find('require("' .. module, 1, true), path .. " requires " .. module)
                end
            end)
            Helpers.truthy(checked >= 10, "the files were found (" .. checked .. ")")
        end,
    },
    {
        name = "only the player's controller reads the keyboard among the controllers",
        skip = cannotListFiles,
        run = function()
            checkDirectories({ "src/controllers" }, function(path, source)
                local code = stripCommentsAndStrings(source)
                if path ~= "src/controllers/player.lua" then
                    Helpers.falsy(code:find("love.", 1, true), path .. " uses the LÖVE API")
                end
            end)
        end,
    },
}
