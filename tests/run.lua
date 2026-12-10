-- Runs the automatic tests with a plain Lua interpreter. From the project root:   lua tests/run.lua
package.path = "./?.lua;./?/init.lua;" .. package.path
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end -- Newer Lua versions have no atan2

if love == nil then
    require("tests.love_stub").install() -- No LÖVE here: use a fake one
end

local failures = require("tests.runner").run()
os.exit(failures == 0 and 0 or 1)
