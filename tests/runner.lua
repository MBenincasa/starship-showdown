-- Runs the automatic tests. Every test module returns a list of tests: { name = "...", run = function() end }.
-- A test can also have skip = function() return true end to say it doesn't apply here.
--   Plain Lua, from the project root:   lua tests/run.lua
--   Inside LÖVE:                        love . --test
local Runner = {} -- Declaration of an empty table named "Runner"

local MODULES = {
    "tests.test_util",
    "tests.test_version",
    "tests.test_commands",
    "tests.test_player",
    "tests.test_progress",
    "tests.test_standings",
    "tests.test_rockets",
    "tests.test_pit",
    "tests.test_fuel_range",
    "tests.test_ship_gauges",
    "tests.test_hud_panels",
    "tests.test_ship",
    "tests.test_ai",
    "tests.test_settings",
    "tests.test_race",
    "tests.test_simulator",
    "tests.test_combinations",
    "tests.test_race_report",
    "tests.test_architecture",
    "tests.test_smoke",
}

-- Runs every test, reports the results with output() and returns the number of failures.
function Runner.run(output)
    output = output or print
    local passed, failed, skipped = 0, 0, 0

    for _, moduleName in ipairs(MODULES) do
        output(moduleName)
        for _, test in ipairs(require(moduleName)) do
            if test.skip and test.skip() then
                skipped = skipped + 1
                output("  skipped  " .. test.name)
            else
                local ok, err = xpcall(test.run, debug.traceback)
                if ok then
                    passed = passed + 1
                    output("  ok       " .. test.name)
                else
                    failed = failed + 1
                    output("  FAILED   " .. test.name)
                    output("           " .. tostring(err):gsub("\n", "\n           "))
                end
            end
        end
    end

    output(string.format("\n%d passed, %d failed, %d skipped", passed, failed, skipped))
    return failed
end

return Runner -- Return the Runner table to make the module available for import and use in other files.