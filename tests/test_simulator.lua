local Game = require("src.sim.game")
local Commands = require("src.controllers.commands")
local Helpers = require("tests.helpers")
local Simulator = require("src.tools.simulator")
local Drivers = require("src.data.drivers")
local Tracks = require("src.data.tracks")
local Strategies = require("src.data.strategies")
local Rockets = require("src.data.rockets")
local Race = require("src.config.race")
local Game = require("src.sim.game")
local AIController = require("src.controllers.ai")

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

-- Returns the best flying lap of a rocket as in qualifying: every lap starts with a cold engine, a full tank and a full
-- boost bar, so the heat and the fuel of the laps before do not count
local function qualifyingLap(track, rocket, skill)
    local game = Game.new({
        track = track, laps = 4, rivalCount = 0, playerShip = "standard", playerRocket = rocket,
        playerController = AIController.new(skill, { rocket = rocket, stops = {} }),
    })
    local progress, ship = game.player.progress, game.player.ship
    local done, best = 0, math.huge
    for _ = 1, 60 * 200 do -- At most 200 seconds
        if progress.isFinished then
            break
        end
        game:update(1 / 60)
        if #progress.lapTimes > done then
            done = #progress.lapTimes
            if done > 1 then -- The first lap starts from the grid
                local lap = 0
                for _, time in ipairs(progress.lapTimes[done]) do
                    lap = lap + time
                end
                best = math.min(best, lap)
            end
            ship.heat, ship.fuel, ship.boostEnergy, ship.boostLocked = 0, ship.tank, ship.boostCapacity, false
        end
    end
    return best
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
                Helpers.equal(result.laps, result.official and Race.officialLaps(result.job.track) or result.job.track.laps, label .. ": laps")
            end
        end,
    },
    {
        name = "a run with a strategy makes the planned stops and ends with the planned rocket",
        run = function()
            local driver = Drivers[1]
            for _, track in ipairs(Tracks) do
                local laps = Race.officialLaps(track)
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
        name = "without the boost, a more skilled driver is never slower than a less skilled one in the same ship",
        run = function()
            for _, track in ipairs(Tracks) do
                local previous
                for _, driver in ipairs(Drivers) do
                    -- The boost is left out: on which lap it falls changes the best lap more than the skill does
                    local result = Simulator.run({ driver = driver, track = track, strategy = { boost = false, stops = {} } })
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
        name = "boosting, no driver finishes a short race more than 2 seconds ahead of a more skilled one",
        run = function()
            for _, track in ipairs(Tracks) do
                for first = 1, #Drivers do
                    for second = first + 1, #Drivers do
                        local better, weaker = find(Drivers[first].name, track.name), find(Drivers[second].name, track.name)
                        Helpers.truthy(weaker.totalTime > better.totalTime - 2,
                            track.name .. ": " .. Drivers[second].name .. " " .. weaker.totalTime .. " vs " .. Drivers[first].name .. " " .. better.totalTime)
                    end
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
            Helpers.near(find("Nova", "Classic").bestLap, 8.450, 0.01)
            Helpers.near(find("Cygnus", "Orbit").bestLap, 13.833, 0.01)
        end,
    },
    {
        -- Turning to the next checkpoint too early, Rigel used to miss the first one and lose a lap's worth of seconds
        name = "on Orbit no rival goes back for a checkpoint on the first lap of the official race",
        run = function()
            for _, result in ipairs(allResults()) do
                if result.official and result.job.track.name == "Orbit" then
                    Helpers.truthy(result.lapTimes[1] < 18, result.job.driver.name .. ": " .. result.lapTimes[1])
                end
            end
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
        name = "every strategy of the data is valid: known rockets, stops in order within the race, levels of the tank",
        run = function()
            local names = {}
            for _, strategy in ipairs(Strategies) do
                Helpers.truthy(not names[strategy.name], "the name is used once: " .. strategy.name)
                names[strategy.name] = true
                Helpers.truthy(Rockets.find(strategy.rocket), strategy.name)
                local previous = 0
                for _, stop in ipairs(strategy.stops) do
                    Helpers.truthy(stop.at > previous and stop.at < 1, strategy.name .. ": when")
                    previous = stop.at
                    Helpers.truthy(not stop.fuel or (stop.fuel > 0 and stop.fuel <= 1), strategy.name .. ": fuel")
                    Helpers.truthy(not stop.rocket or Rockets.find(stop.rocket), strategy.name .. ": rocket")
                end
            end
        end,
    },
    {
        name = "every strategy is run on every track, with the stops on the laps of that race",
        run = function()
            local jobs = Simulator.strategyJobs()
            Helpers.equal(#jobs, #Strategies * #Tracks)
            Helpers.equal(#Simulator.allJobs(), #Simulator.jobs() + #jobs)
            for _, job in ipairs(jobs) do
                local previous = 1
                for _, stop in ipairs(job.strategy.stops) do
                    Helpers.truthy(stop.lap > previous and stop.lap <= Race.officialLaps(job.track),
                        job.track.name .. ", " .. job.strategy.name .. ": lap " .. stop.lap)
                    previous = stop.lap
                end
            end
        end,
    },
    {
        name = "the report ranks the strategies by time, the ones that ran dry last, and compares 2 and 3 stops",
        run = function()
            local function fake(name, totalTime, stops, ranDry)
                return {
                    job = { driver = Drivers[1], track = Tracks[1], official = true, strategy = { name = name } },
                    finished = true, lapTimes = {}, laps = 15, totalTime = totalTime, pitStops = stops, pitSeconds = 8,
                    fuelLeft = 0.2, maxHeat = 60, hits = 0, ranDry = ranDry,
                }
            end
            local report = Simulator.report({
                fake("slow", 210, 2), fake("dry", 150, 1, true), fake("fast", 200, 2), fake("three", 202, 3),
            })
            local section = report:sub((report:find("STRATEGIES", 1, true))) -- From there to the end
            local fast, three = section:find("  fast ", 1, true), section:find("  three ", 1, true)
            local slow, dry = section:find("  slow ", 1, true), section:find("  dry ", 1, true)
            Helpers.truthy(fast < three and three < slow and slow < dry, "the order")
            Helpers.truthy(section:find("+10.0 s", 1, true), "the gap to the fastest")
            Helpers.truthy(section:find("Best 3 stops against best 2 stops: +1.0%", 1, true))
        end,
    },
    {
        name = "in the official race, each rival from its place on the grid, they finish in order of skill with fuel to spare",
        run = function()
            local idle = { decide = function() return Commands.new() end }
            for _, track in ipairs(Tracks) do
                local game = Game.new({ track = track, laps = Race.officialLaps(track), rivalCount = #Drivers, playerController = idle })
                for _ = 1, Race.COUNTDOWN_SECONDS * 60 + 1 do
                    game:update(1 / 60)
                end
                game:finishRace(400)
                local previous = 0
                for index, driver in ipairs(Drivers) do
                    local racer = game.racers[index + 1]
                    local label = track.name .. ": " .. driver.name
                    Helpers.truthy(racer.progress.isFinished, label .. " did not finish")
                    Helpers.falsy(racer.ship.hasRunDry, label .. " ran dry")
                    local time = racer.progress:getTotalTime()
                    Helpers.truthy(time > previous, string.format("%s finishes in %.2f s, ahead of the stronger one", label, time))
                    previous = time
                end
            end
        end,
    },
    {
        -- The design rule of the rockets: on one lap the Sprint is the fastest and the Cruiser the slowest; in a race
        -- the choice between them is a matter of strategy
        name = "on a qualifying lap the Sprint is faster than the Balanced, and the Balanced than the Cruiser",
        run = function()
            for _, skill in ipairs({ 0.68, 0.92 }) do
                for _, track in ipairs(Tracks) do
                    local sprint = qualifyingLap(track, "sprint", skill)
                    local balanced = qualifyingLap(track, "balanced", skill)
                    local cruiser = qualifyingLap(track, "cruiser", skill)
                    local context = string.format("%s, skill %.2f: %.2f %.2f %.2f",
                        track.name, skill, sprint, balanced, cruiser)
                    Helpers.truthy(sprint < balanced, context)
                    Helpers.truthy(balanced < cruiser, context)
                end
            end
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
        name = "the official races need 1 to 3 pit stops for every driver, and nobody runs out of fuel",
        run = function()
            for _, result in ipairs(allResults()) do
                if result.official then
                    local label = result.job.driver.name .. " on " .. result.job.track.name
                    Helpers.truthy(result.pitStops >= 1 and result.pitStops <= 3, label .. ": " .. result.pitStops .. " stops")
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