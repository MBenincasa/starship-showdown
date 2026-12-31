-- Every strategy a player could choose, to check that the balance leaves more than one of them worth it: every rocket
-- to start with, 1 to 3 stops spread evenly over the race, any rocket at each stop (the same one means no change),
-- with and without the boost, filling the tank up or only in part. From a terminal: love . --combinations (it takes a few minutes), writes combinations.txt.
local Simulator = require("src.tools.simulator")
local Plan = require("src.sim.plan")
local Rockets = require("src.data.rockets")
local Tracks = require("src.data.tracks")
local Drivers = require("src.data.drivers")
local Race = require("src.config.race")
local formatTime = require("src.util.time")

local Combinations = {} -- Declaration of an empty table named "Combinations"

Combinations.MAX_STOPS = 3 -- Stops of the longest strategy tried
Combinations.FILLS = { 1, 0.6 } -- Levels the tank is filled to at the stops, the same at all of them
local BEST_LISTED = 8 -- How many of the fastest strategies of a track the report lists

-- Returns every strategy: { name, rocket, boost, fill, stopCount, changes, stops = { { at, fuel, rocket }, ... } }.
-- The name is the rockets of the stints in order, by their initial, then "+B" when it boosts and the level it fills
-- the tank to when it is not full.
function Combinations.list()
    local list = {}
    local function extend(stints, stopCount, boost, fill)
        if #stints == stopCount + 1 then
            local stops, initials, changes = {}, {}, 0
            for index, rocket in ipairs(stints) do
                initials[index] = rocket.name:sub(1, 1)
                if index > 1 then
                    local changed = rocket ~= stints[index - 1]
                    changes = changes + (changed and 1 or 0)
                    stops[index - 1] = {
                        at = (index - 1) / (stopCount + 1), fuel = fill, rocket = changed and rocket.id or nil,
                    }
                end
            end
            list[#list + 1] = {
                name = table.concat(initials, "-") .. (boost and " +B" or "")
                    .. (fill < 1 and string.format(" %d%%", math.floor(fill * 100 + 0.5)) or ""),
                rocket = stints[1].id, boost = boost, fill = fill, stopCount = stopCount, changes = changes, stops = stops,
            }
            return
        end
        for _, rocket in ipairs(Rockets) do
            stints[#stints + 1] = rocket
            extend(stints, stopCount, boost, fill)
            stints[#stints] = nil
        end
    end
    for _, boost in ipairs({ false, true }) do
        for _, fill in ipairs(Combinations.FILLS) do
            for stopCount = 1, Combinations.MAX_STOPS do
                extend({}, stopCount, boost, fill)
            end
        end
    end
    return list
end

-- Returns the run of a strategy of Combinations.list() on a track, done by the first driver (see Simulator.run).
function Combinations.job(track, strategy)
    local laps = Race.officialLaps(track)
    local stops = {}
    for index, stop in ipairs(strategy.stops) do
        stops[index] = { lap = Plan.lapOfStop(stop.at, laps), fuel = stop.fuel, rocket = stop.rocket }
    end
    return {
        driver = Drivers[1], track = track, official = true,
        strategy = { name = strategy.name, rocket = strategy.rocket, boost = strategy.boost, stops = stops },
    }
end

-- Returns the text of the report. results has a list for every track (in the order of src/data/tracks) with a
-- { strategy, totalTime, ok } for every strategy run on it; ok is false if it ran dry or did not finish.
function Combinations.report(results)
    local lines = {}
    local function add(text)
        lines[#lines + 1] = text
    end
    add("Every strategy, " .. Drivers[1].name .. " alone. S, B, C are the rockets of the stints in order; +B boosts; a % is the level filled at the stops.")

    for trackIndex, track in ipairs(Tracks) do
        local ranked = {}
        for _, result in ipairs(results[trackIndex] or {}) do
            if result.ok then
                ranked[#ranked + 1] = result
            end
        end
        table.sort(ranked, function(a, b)
            if a.totalTime ~= b.totalTime then
                return a.totalTime < b.totalTime
            end
            return a.strategy.name < b.strategy.name
        end)

        add("")
        add(string.format("%s (%d laps): %d of %d strategies never run dry", track.name, Race.officialLaps(track),
            #ranked, #(results[trackIndex] or {})))
        if ranked[1] then
            local best = ranked[1].totalTime
            local function line(label, result)
                add(string.format("  %-22s %-14s %s  +%.1f s", label, result.strategy.name, formatTime(result.totalTime),
                    result.totalTime - best))
            end
            for index = 1, math.min(BEST_LISTED, #ranked) do
                line(index == 1 and "fastest" or "", ranked[index])
            end
            -- The best one with each choice, to see what each of them is worth
            local function bestWith(label, matches)
                for _, result in ipairs(ranked) do
                    if matches(result.strategy) then
                        return line(label, result)
                    end
                end
                add(string.format("  %-22s none", label))
            end
            for _, rocket in ipairs(Rockets) do
                bestWith(rocket.name .. " only", function(strategy)
                    return strategy.rocket == rocket.id and strategy.changes == 0
                end)
            end
            for stopCount = 1, Combinations.MAX_STOPS do
                bestWith(stopCount .. (stopCount == 1 and " stop" or " stops"), function(strategy)
                    return strategy.stopCount == stopCount
                end)
            end
            bestWith("without boost", function(strategy) return not strategy.boost end)
            bestWith("with boost", function(strategy) return strategy.boost end)
            bestWith("with a change", function(strategy) return strategy.changes > 0 end)
        end
    end
    return table.concat(lines, "\n")
end

-- Runs every strategy on every track and returns what Combinations.report() needs.
function Combinations.runAll()
    local results = {}
    for trackIndex, track in ipairs(Tracks) do
        results[trackIndex] = {}
        for index, strategy in ipairs(Combinations.list()) do
            local result = Simulator.run(Combinations.job(track, strategy))
            results[trackIndex][index] = {
                strategy = strategy, totalTime = result.totalTime, ok = result.finished and not result.ranDry,
            }
        end
    end
    return results
end

return Combinations -- Return the Combinations table to make the module available for import and use in other files.
