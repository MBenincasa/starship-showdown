-- The report of a race the player has finished: the final order, the lap times of everybody side by side and, for
-- every racer, what it did in each lap and in each stop. It is saved to be read after playing, to judge the balance.
local Rockets = require("src.data.rockets")
local Standings = require("src.sim.standings")
local formatTime = require("src.util.time")
local Version = require("src.version")

local RaceReport = {} -- Declaration of an empty table named "RaceReport"

RaceReport.DIRECTORY = "reports" -- Folder of the reports, inside the save directory of the game
local FINISH_SECONDS = 600 -- Seconds the slower racers are given to finish before the report is written

local function percent(ratio)
    return math.floor(ratio * 100 + 0.5)
end

local function rocketName(id)
    return Rockets.find(id).name
end

local function bestLap(laps)
    local best
    for _, lap in ipairs(laps) do
        best = math.min(best or lap.seconds, lap.seconds)
    end
    return best
end

local function addStandings(add, racers, player)
    add("RESULTS")
    add(string.format("%-4s%-9s%-11s%-10s%-10s%-7s%s", "Pos", "Name", "Total", "Gap", "Best lap", "Stops", "Rockets"))
    local playerTime = player.progress:getTotalTime()
    for position, racer in ipairs(racers) do
        local laps, stops = racer.log.laps, racer.log.stops
        local rockets = { rocketName(laps[1] and laps[1].startRocket or racer.ship.rocket.id) }
        for _, stop in ipairs(stops) do
            if stop.rocketTo ~= stop.rocketFrom then
                rockets[#rockets + 1] = rocketName(stop.rocketTo)
            end
        end
        local finished = racer.progress.isFinished
        local total = finished and formatTime(racer.progress:getTotalTime()) or "unfinished"
        local gap = (finished and racer ~= player) and string.format("%+.1f s", racer.progress:getTotalTime() - playerTime) or ""
        local best = bestLap(laps)
        add(string.format("%-4d%-9s%-11s%-10s%-10s%-7d%s", position, racer.name, total, gap,
            best and formatTime(best) or "-", #stops, table.concat(rockets, " > ")))
    end
end

local function addLapTimes(add, racers, laps)
    add("")
    add("LAP TIMES (* = lap with a stop)")
    local header = "Lap "
    for _, racer in ipairs(racers) do
        header = header .. string.format("%-11s", racer.name)
    end
    add(header)
    for index = 1, laps do
        local line = string.format("%-4d", index)
        for _, racer in ipairs(racers) do
            local lap = racer.log.laps[index]
            line = line .. string.format("%-11s", lap and (formatTime(lap.seconds) .. (lap.stop and "*" or "")) or "-")
        end
        add(line)
    end
end

local function addDetails(add, racer)
    add("")
    add(racer.name)
    add(string.format("  %-4s%-11s%-18s%-6s%-10s%-8s%-9s%s", "Lap", "Time", "Rocket", "Fuel", "Heat/max", "Boost",
        "Throttle", "Notes"))
    for index, lap in ipairs(racer.log.laps) do
        local rocket = rocketName(lap.rocket)
        if lap.startRocket ~= lap.rocket then
            rocket = rocketName(lap.startRocket) .. ">" .. rocket
        end
        local notes = {}
        if lap.hits > 0 then
            notes[#notes + 1] = lap.hits .. " hit" .. (lap.hits > 1 and "s" or "")
        end
        if lap.respawns > 0 then
            notes[#notes + 1] = lap.respawns .. " respawn" .. (lap.respawns > 1 and "s" or "")
        end
        local stop = lap.stop
        if stop then
            notes[#notes + 1] = string.format("stop %.1f s: fuel %d>%d%%, heat %d%s", stop.seconds,
                percent(stop.fuelBefore), percent(stop.fuelAfter), math.floor(stop.heatBefore + 0.5),
                stop.rocketTo ~= stop.rocketFrom and (", fitted " .. rocketName(stop.rocketTo)) or "")
        end
        add(string.format("  %-4d%-11s%-18s%-6s%-10s%-8s%-9s%s", index, formatTime(lap.seconds), rocket,
            percent(lap.fuel) .. "%", string.format("%d/%d", math.floor(lap.heat + 0.5), math.floor(lap.maxHeat + 0.5)),
            string.format("%.1f s", lap.boostSeconds), string.format("%d%%", percent(lap.throttleSeconds / lap.seconds)),
            table.concat(notes, "; ")))
    end
end

-- Returns the text of the report of a game. date is a text with the day and time of the race.
function RaceReport.build(game, date)
    local lines = {}
    local function add(text)
        lines[#lines + 1] = (text:gsub("%s+$", ""))
    end
    local player = game.player
    local racers = Standings.compute(game.racers)
    local laps = player.progress.maxLaps

    add("Starship Showdown v" .. Version .. " - race report")
    add(string.format("%s, %s, %d laps, %d rivals", date, game.track.name, laps, #game.racers - 1))
    add("Fuel is the tank at the end of the lap; heat goes from 0 to 100; throttle is the share of the lap with the engine pushing.")
    add("")
    addStandings(add, racers, player)
    addLapTimes(add, racers, laps)
    add("")
    add("DETAILS")
    for _, racer in ipairs(racers) do
        addDetails(add, racer)
    end
    return table.concat(lines, "\n") .. "\n"
end

-- Writes the report of the game, if the player has finished it, and returns the name of the file (nil otherwise).
-- The rivals still racing are run to the finish first. filesystem is love.filesystem; stamp is the date and time as
-- "2026-01-31_18-05-09", used in the name of the file.
function RaceReport.save(game, filesystem, stamp)
    if not game.player.progress.isFinished then
        return nil
    end
    game:finishRace(FINISH_SECONDS)

    local day, time = stamp:match("^(.-)_(.*)$")
    local text = RaceReport.build(game, day .. " " .. time:gsub("-", ":"))
    local name = RaceReport.DIRECTORY .. "/" .. stamp .. "_" .. game.track.name:lower():gsub("%W", "-") .. ".txt"
    filesystem.createDirectory(RaceReport.DIRECTORY)
    if not filesystem.write(name, text) then
        return nil
    end
    return name
end

return RaceReport -- Return the RaceReport table to make the module available for import and use in other files.
