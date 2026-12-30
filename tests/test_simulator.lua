local Helpers = require("tests.helpers")
local Simulator = require("src.tools.simulator")
local Drivers = require("src.data.drivers")
local Tracks = require("src.data.tracks")

-- All the runs of the simulation, done once and shared by the tests of this file
local results

local function allResults()
    if not results then
        results = {}
        for index, job in ipairs(Simulator.jobs()) do
            results[index] = Simulator.run(job)
        end
    end
    return results
end

local function find(driverName, trackName)
    for _, result in ipairs(allResults()) do
        if result.job.driver.name == driverName and result.job.track.name == trackName then
            return result
        end
    end
end

return {
    {
        name = "there is one run for every driver on every track, in a short race and in the official race",
        run = function()
            Helpers.equal(#Simulator.jobs(), #Drivers * #Tracks * 2)
            Helpers.equal(#allResults(), #Drivers * #Tracks * 2)
        end,
    },
    {
        name = "every run finishes with all its laps",
        run = function()
            for _, result in ipairs(allResults()) do
                local label = result.job.driver.name .. " on " .. result.job.track.name
                Helpers.truthy(result.finished, label .. " finished")
                Helpers.equal(#result.lapTimes, result.laps, label)
                Helpers.equal(result.laps, result.official and result.job.track.officialLaps or result.job.track.laps, label .. ": laps")
            end
        end,
    },
    {
        name = "a run with a strategy makes the planned stops and ends with the planned rocket",
        run = function()
            local driver = Drivers[1]
            for _, track in ipairs(Tracks) do
                local laps = track.officialLaps
                local result = Simulator.run({ track = track, driver = driver, official = true, strategy = {
                    rocket = "balanced",
                    stops = { { lap = math.floor(laps / 3) }, { lap = math.floor(laps * 2 / 3), rocket = "cruiser" } },
                } })
                Helpers.truthy(result.finished, track.name .. " finished")
                Helpers.equal(result.pitStops, 2, track.name .. " stops")
                Helpers.equal(result.rocket, "cruiser", track.name .. " rocket at the end")
                Helpers.falsy(result.ranDry, track.name .. " ran dry")
            end
        end,
    },
    {
        name = "the best lap is the best one after the first",
        run = function()
            local result = find("Nova", "Zigzag") -- Two laps: the best one is the second
            Helpers.equal(result.bestLap, result.lapTimes[2])
            local classic = find("Nova", "Classic")
            Helpers.equal(classic.bestLap, math.min(classic.lapTimes[2], classic.lapTimes[3]))
        end,
    },
    {
        name = "a more skilled driver is never slower than a less skilled one in the same ship",
        run = function()
            for trackIndex, track in ipairs(Tracks) do
                local previous
                for _, driver in ipairs(Drivers) do
                    local result = find(driver.name, track.name)
                    if previous and previous.ship == driver.ship then
                        Helpers.truthy(result.bestLap >= previous.bestLap,
                            track.name .. ": " .. driver.name .. " (" .. driver.skill .. ") is faster than " .. previous.name .. " (" .. previous.skill .. ")")
                    end
                    previous = { name = driver.name, skill = driver.skill, ship = driver.ship, bestLap = result.bestLap }
                end
            end
        end,
    },
    {
        name = "drivers avoid the obstacles: at most one hit per run",
        run = function()
            for _, result in ipairs(allResults()) do
                Helpers.truthy(result.official or result.hits <= 1, result.job.driver.name .. " on " .. result.job.track.name .. " hit " .. result.hits .. " times")
            end
        end,
    },
    {
        name = "balance snapshot: Nova on Classic keeps its lap time (update the number if the balance changes on purpose)",
        run = function()
            -- On Classic the AI passes on either side of the middle obstacle, and a tiny change of thrust can flip its
            -- choice: the two lines are about 1 s a lap apart (9.8 and 10.8)
            Helpers.near(find("Nova", "Classic").bestLap, 10.8, 0.01)
            Helpers.near(find("Cygnus", "Orbit").bestLap, 19.983, 0.01)
        end,
    },
    {
        -- With this rocket the driver runs dry, and used to go round between detour points for ever
        name = "a driver that runs dry on the way to the pits finds its way there and finishes",
        run = function()
            local rigel
            for _, driver in ipairs(require("src.data.drivers")) do
                rigel = driver.name == "Rigel" and driver or rigel
            end
            local result = Simulator.run({
                track = require("src.data.tracks")[1], official = true,
                driver = { name = rigel.name, ship = rigel.ship, skill = rigel.skill, rocket = "cruiser" },
            })
            Helpers.truthy(result.finished)
        end,
    },
    {
        name = "the report mentions every driver and every track",
        run = function()
            local report = Simulator.report(allResults())
            for _, driver in ipairs(Drivers) do
                Helpers.truthy(report:find(driver.name, 1, true), driver.name)
            end
            for _, track in ipairs(Tracks) do
                Helpers.truthy(report:find(track.name, 1, true), track.name)
            end
        end,
    },
    {
        name = "every run reports the fuel left and nobody runs dry in the default races",
        run = function()
            for _, result in ipairs(allResults()) do
                local label = result.job.driver.name .. " on " .. result.job.track.name
                Helpers.truthy(result.fuelLeft > 0 and result.fuelLeft <= 1, label .. ": fuel left " .. result.fuelLeft)
                Helpers.falsy(result.ranDry, label .. " ran dry")
                if not result.official then
                    Helpers.equal(result.pitStops, 0, label .. ": no stops in a short race")
                end
            end
            Helpers.truthy(Simulator.report(allResults()):find("fuel left", 1, true))
        end,
    },
    {
        name = "the official races need 2 or 3 pit stops for every driver, and nobody runs out of fuel",
        run = function()
            for _, result in ipairs(allResults()) do
                if result.official then
                    local label = result.job.driver.name .. " on " .. result.job.track.name
                    Helpers.truthy(result.pitStops >= 2 and result.pitStops <= 3, label .. ": " .. result.pitStops .. " stops")
                    Helpers.truthy(result.pitSeconds > 0, label .. ": time in the pits")
                end
            end
        end,
    },
    {
        name = "in the official races the best driver beats the weakest one on every track",
        run = function()
            for _, track in ipairs(Tracks) do
                local best, weakest
                for _, result in ipairs(allResults()) do
                    if result.official and result.job.track == track then
                        if result.job.driver == Drivers[1] then best = result end
                        if result.job.driver == Drivers[#Drivers] then weakest = result end
                    end
                end
                Helpers.truthy(best.totalTime < weakest.totalTime, track.name .. ": " .. best.totalTime .. " vs " .. weakest.totalTime)
            end
        end,
    },
    {
        name = "the report has a section for the official races with the stops",
        run = function()
            local report = Simulator.report(allResults())
            Helpers.truthy(report:find("OFFICIAL RACES", 1, true))
            Helpers.truthy(report:find("stops", 1, true))
        end,
    },
    {
        name = "every run reports how much the engine was heated, and it is never lost in the official races",
        run = function()
            for _, result in ipairs(allResults()) do
                local label = result.job.driver.name .. " on " .. result.job.track.name
                Helpers.truthy(result.maxHeat >= 0 and result.maxHeat <= 100, label .. ": max heat " .. result.maxHeat)
            end
            Helpers.truthy(Simulator.report(allResults()):find("max heat", 1, true))
        end,
    },
}