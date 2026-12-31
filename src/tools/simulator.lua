-- Simulation tool: runs races without graphics and measures them, to balance ships, drivers and tracks
-- without playing. It runs the real game (src/game.lua) with a fixed time step, so the numbers are the
-- ones the player would see.
--
-- Every driver of src/data/drivers.lua races alone on every track of src/data/tracks, driving its own ship. Then the
-- first driver runs the official race of every track with every strategy of src/data/strategies.lua, to compare them.
-- In the game: press F9 on the title screen. From a terminal: love . --simulate (see main.lua).
local Game = require("src.sim.game")
local AIController = require("src.controllers.ai")
local Plan = require("src.sim.plan")
local Drivers = require("src.data.drivers")
local Tracks = require("src.data.tracks")
local Strategies = require("src.data.strategies")
local Race = require("src.config.race")
local formatTime = require("src.util.time")
local Version = require("src.version")

local Simulator = {} -- Declaration of an empty table named "Simulator"

local DT = 1 / 60 -- Fixed time step, in seconds
local MAX_SECONDS = 600 -- A run that lasts longer than this is given up (the driver did not finish)

-- Returns the list of runs to do: one for every driver on every track, first in a short race (the laps of the
-- track) and then in the official race (Race.officialLaps, which needs pit stops). In the official race a driver follows
-- the plan the track has for it, as when it is a rival.
function Simulator.jobs()
    local jobs = {}
    for _, official in ipairs({ false, true }) do
        for driverIndex, driver in ipairs(Drivers) do
            for trackIndex, track in ipairs(Tracks) do
                local plan = official and track.rivalPlans and track.rivalPlans[driverIndex]
                jobs[#jobs + 1] = {
                    driverIndex = driverIndex, trackIndex = trackIndex, driver = driver, track = track, official = official,
                    strategy = plan and Plan.strategy(plan, Race.officialLaps(track)) or nil,
                }
            end
        end
    end
    return jobs
end

-- Returns the runs that compare the strategies: the first driver does the official race of every track with each one.
function Simulator.strategyJobs()
    local jobs = {}
    local driver = Drivers[1]
    for trackIndex, track in ipairs(Tracks) do
        for _, strategy in ipairs(Strategies) do
            local stops = {}
            for index, stop in ipairs(strategy.stops) do
                local lap = Plan.lapOfStop(stop.at, Race.officialLaps(track))
                stops[index] = { lap = lap, fuel = stop.fuel, rocket = stop.rocket }
            end
            jobs[#jobs + 1] = {
                driver = driver, track = track, trackIndex = trackIndex, official = true,
                strategy = { name = strategy.name, rocket = strategy.rocket, boost = strategy.boost, stops = stops },
            }
        end
    end
    return jobs
end

-- Returns every run of the report: the ones of Simulator.jobs() and then the ones of Simulator.strategyJobs().
function Simulator.allJobs()
    local jobs = Simulator.jobs()
    for _, job in ipairs(Simulator.strategyJobs()) do
        jobs[#jobs + 1] = job
    end
    return jobs
end

-- Returns the best lap among the ones after the first, which starts from the grid and is not comparable
-- (and is not a full lap on some tracks, where the start is close to the first checkpoint).
-- With a single lap there is nothing else to use, so that one is returned. Returns nil if there are no laps.
local function bestFlyingLap(lapTimes)
    local best = lapTimes[2]
    for index = 3, #lapTimes do
        best = math.min(best, lapTimes[index])
    end
    return best or lapTimes[1]
end

-- Does one run (an element of Simulator.jobs()) and returns its measurements:
-- finished, lapTimes (one per completed lap), totalTime, bestLap (best lap after the first, nil if no lap was
-- completed), hits, fuelLeft (fraction of the tank), ranDry, laps, pitStops, pitSeconds, official and the job itself.
-- A job can also have a strategy (see AIController.new), with the rocket to start with in strategy.rocket.
function Simulator.run(job)
    local laps = job.official and Race.officialLaps(job.track) or job.track.laps
    local game = Game.new({
        track = job.track,
        laps = laps,
        rivalCount = 0,
        playerShip = job.driver.ship,
        playerRocket = job.strategy and job.strategy.rocket or job.driver.rocket,
        playerController = AIController.new(job.driver.skill, job.strategy), -- The AI drives the "player's" ship
    })
    local progress = game.player.progress

    local elapsed = 0
    while not progress.isFinished and elapsed < MAX_SECONDS do
        game:update(DT)
        elapsed = elapsed + DT
    end

    local lapTimes = {}
    for index, checkpointTimes in ipairs(progress.lapTimes) do
        local lapTime = 0
        for _, time in ipairs(checkpointTimes) do
            lapTime = lapTime + time
        end
        lapTimes[index] = lapTime
    end

    return {
        job = job,
        finished = progress.isFinished,
        lapTimes = lapTimes,
        totalTime = progress:getTotalTime(),
        bestLap = bestFlyingLap(lapTimes),
        hits = game.player.ship.hitCount,
        fuelLeft = game.player.ship:getFuelRatio(), -- Fraction of the tank left at the end
        ranDry = game.player.ship.hasRunDry, -- Whether the tank was ever empty
        maxHeat = game.player.ship.maxHeat, -- The most the engine was heated, from 0 to 100
        laps = laps,
        rocket = game.player.ship.rocket.id, -- The one fitted at the end
        official = job.official,
        pitStops = game.player.pitStop.stops, -- Stops in the pits
        pitSeconds = game.player.pitStop.totalSeconds, -- Seconds spent in the pits
        boosts = game.player.ship.boostCount, -- How many times a boost started
    }
end

-- Returns true if a run got to the end without ever emptying the tank: only those count as strategies that work.
local function isClean(result)
    return result.finished and not result.ranDry
end

-- Adds to the report the comparison of the strategies: for every track they are ranked by total time, the ones that
-- ran dry or did not finish last. results are the runs of Simulator.strategyJobs().
local function addStrategies(add, results)
    add("")
    add("STRATEGIES (official race, " .. results[1].job.driver.name .. " alone)")
    add("Ranked by total time, with the gap to the fastest. The ones that ran dry or did not finish come last, without a gap.")

    for _, track in ipairs(Tracks) do
        local ranked = {}
        for _, result in ipairs(results) do
            if result.job.track == track then
                ranked[#ranked + 1] = result
            end
        end
        table.sort(ranked, function(a, b)
            if isClean(a) ~= isClean(b) then
                return isClean(a)
            end
            if a.totalTime ~= b.totalTime then
                return a.totalTime < b.totalTime
            end
            return a.job.strategy.name < b.job.strategy.name
        end)

        if #ranked > 0 then
            add("")
            add(string.format("%s (%d laps)", track.name, ranked[1].laps))
            local best = {} -- The fastest run that works with each number of stops
            for _, result in ipairs(ranked) do
                local gap = ""
                if isClean(result) then
                    gap = string.format("+%.1f s", result.totalTime - ranked[1].totalTime)
                    best[result.pitStops] = best[result.pitStops] or result.totalTime
                end
                add(string.format("  %-30s %-10s %-9s %d %s (%.1f s) | fuel left %d%% | max heat %d%%%s",
                    result.job.strategy.name, result.finished and formatTime(result.totalTime) or "DNF", gap,
                    result.pitStops, result.pitStops == 1 and "stop " or "stops", result.pitSeconds,
                    math.floor(result.fuelLeft * 100 + 0.5), math.floor(result.maxHeat + 0.5),
                    result.ranDry and " (ran dry)" or ""))
            end
            if best[2] and best[3] then
                -- The target of the balance is that these two are within about 2% of each other
                add(string.format("  Best 3 stops against best 2 stops: %+.1f%%", (best[3] / best[2] - 1) * 100))
            end
        end
    end
end

-- Returns the text of the report for a list of results: for the short races a summary table and the details of
-- every run, for the official races a summary table and the details, and the comparison of the strategies if there
-- are runs of Simulator.strategyJobs() among them.
function Simulator.report(results)
    local lines = {}
    local function add(text)
        lines[#lines + 1] = text
    end

    -- The runs that compare strategies have their own section: the others are the races of the drivers
    local races, strategies = {}, {}
    for _, result in ipairs(results) do
        local list = result.job.strategy and result.job.strategy.name and strategies or races
        list[#list + 1] = result
    end

    -- Results by kind of race, and by driver and track
    local cells = { [false] = {}, [true] = {} }
    for _, result in ipairs(races) do
        cells[result.job.official][result.job.driverIndex .. ":" .. result.job.trackIndex] = result
    end

    -- A table with a row for every driver and a column for every track; describe(result) gives the text of a cell
    local function addTable(official, describe)
        local header = string.format("%-40s", "Driver (ship, rocket, skill)")
        for _, track in ipairs(Tracks) do
            header = header .. string.format("%-28s", track.name .. (official and " (" .. Race.officialLaps(track) .. " laps)" or ""))
        end
        add(header)

        for driverIndex, driver in ipairs(Drivers) do
            local row = string.format("%-40s", string.format("%s (%s, %s, %.2f)", driver.name, driver.ship, driver.rocket, driver.skill))
            for trackIndex = 1, #Tracks do
                local result = cells[official][driverIndex .. ":" .. trackIndex]
                row = row .. string.format("%-28s", result and describe(result) or "-")
            end
            add(row)
        end
    end

    -- The details of every run of a kind of race
    local function addDetails(official)
        for _, result in ipairs(races) do
            if result.job.official == official then
                local laps = {}
                for _, lapTime in ipairs(result.lapTimes) do
                    laps[#laps + 1] = formatTime(lapTime)
                end
                add(string.format("%s on %s: %s | total %s | %d hits | %d stops (%.1f s) | fuel left %d%% | max heat %d%%%s%s",
                    result.job.driver.name, result.job.track.name, table.concat(laps, " "),
                    formatTime(result.totalTime), result.hits, result.pitStops, result.pitSeconds,
                    math.floor(result.fuelLeft * 100 + 0.5), math.floor(result.maxHeat + 0.5),
                    result.ranDry and " (ran dry)" or "", result.finished and "" or " | DID NOT FINISH"))
            end
        end
    end

    add("Starship Showdown v" .. Version .. " - simulation report")
    add(string.format("Every driver races alone on every track, fixed step of 1/%d s.", math.floor(1 / DT + 0.5)))
    add("")
    add("SHORT RACES (the laps of the track)")
    add("The table shows the best lap after the first one (which starts from the grid) and the hits against obstacles.")
    addTable(false, function(result)
        return result.finished and string.format("%s (%d hits)", formatTime(result.bestLap), result.hits) or "DNF"
    end)
    add("")
    add("Details: lap times, total time and hits of every run (the first lap starts from the grid)")
    addDetails(false)

    add("")
    add("OFFICIAL RACES (they need pit stops)")
    add("The table shows the total time and the number of stops, and a note if the tank ran dry.")
    addTable(true, function(result)
        if not result.finished then
            return "DNF"
        end
        return string.format("%s (%d stops)%s", formatTime(result.totalTime), result.pitStops, result.ranDry and " DRY" or "")
    end)
    add("")
    add("Details: lap times, total time, hits, stops and fuel of every official race")
    addDetails(true)

    if #strategies > 0 then
        addStrategies(add, strategies)
    end

    return table.concat(lines, "\n")
end

return Simulator -- Return the Simulator table to make the module available for import and use in other files.