-- Simulation tool: runs races without graphics and measures them, to balance ships, drivers and tracks
-- without playing. It runs the real game (src/game.lua) with a fixed time step, so the numbers are the
-- ones the player would see.
--
-- Every driver of src/data/drivers.lua races alone on every track of src/data/tracks, driving its own ship.
-- In the game: press F9 on the title screen. From a terminal: love . --simulate (see main.lua).
local Game = require("src.sim.game")
local AIController = require("src.controllers.ai")
local Drivers = require("src.data.drivers")
local Tracks = require("src.data.tracks")
local formatTime = require("src.util.time")

local Simulator = {} -- Declaration of an empty table named "Simulator"

local DT = 1 / 60 -- Fixed time step, in seconds
local MAX_SECONDS = 300 -- A run that lasts longer than this is given up (the driver did not finish)

-- Returns the list of runs to do: one for every driver on every track.
function Simulator.jobs()
    local jobs = {}
    for driverIndex, driver in ipairs(Drivers) do
        for trackIndex, track in ipairs(Tracks) do
            jobs[#jobs + 1] = { driverIndex = driverIndex, trackIndex = trackIndex, driver = driver, track = track }
        end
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
-- completed), hits, fuelLeft (fraction of the tank), ranDry and the job itself.
function Simulator.run(job)
    local game = Game.new({
        track = job.track,
        rivalCount = 0,
        playerShip = job.driver.ship,
        playerRocket = job.driver.rocket,
        playerController = AIController.new(job.driver.skill), -- The AI drives the "player's" ship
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
    }
end

-- Returns the text of the report for a list of results (a summary table, then the details of every run).
function Simulator.report(results)
    local lines = {}
    local function add(text)
        lines[#lines + 1] = text
    end

    add("Starship Showdown - simulation report")
    add(string.format("Every driver races alone on every track, fixed step of 1/%d s.", math.floor(1 / DT + 0.5)))
    add("The table shows the best lap after the first one (which starts from the grid) and the hits against obstacles.")
    add("")

    local cells = {}
    for _, result in ipairs(results) do
        cells[result.job.driverIndex .. ":" .. result.job.trackIndex] = result
    end

    local header = string.format("%-40s", "Driver (ship, rocket, skill)")
    for _, track in ipairs(Tracks) do
        header = header .. string.format("%-26s", track.name)
    end
    add(header)

    for driverIndex, driver in ipairs(Drivers) do
        local row = string.format("%-40s", string.format("%s (%s, %s, %.2f)", driver.name, driver.ship, driver.rocket, driver.skill))
        for trackIndex = 1, #Tracks do
            local result = cells[driverIndex .. ":" .. trackIndex]
            local cell = "-"
            if result then
                cell = result.finished and string.format("%s (%d hits)", formatTime(result.bestLap), result.hits) or "DNF"
            end
            row = row .. string.format("%-26s", cell)
        end
        add(row)
    end

    add("")
    add("Details: lap times, total time and hits of every run (the first lap starts from the grid)")
    for _, result in ipairs(results) do
        local laps = {}
        for _, lapTime in ipairs(result.lapTimes) do
            laps[#laps + 1] = formatTime(lapTime)
        end
        add(string.format("%s on %s: %s | total %s | %d hits | fuel left %d%%%s%s",
            result.job.driver.name, result.job.track.name, table.concat(laps, " "),
            formatTime(result.totalTime), result.hits, math.floor(result.fuelLeft * 100 + 0.5),
            result.ranDry and " (ran dry)" or "", result.finished and "" or " | DID NOT FINISH"))
    end

    return table.concat(lines, "\n")
end

return Simulator -- Return the Simulator table to make the module available for import and use in other files.