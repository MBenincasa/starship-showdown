local Helpers = require("tests.helpers")
local Progress = require("src.sim.progress")
local Checkpoint = require("src.sim.checkpoint")
local Standings = require("src.sim.standings")

local checkpoints = {
    Checkpoint.new(100, 100, 1),
    Checkpoint.new(300, 100, 2),
    Checkpoint.new(500, 100, 3),
}

-- A racer that is on lap `lap`, heading for checkpoint `index`, with its ship at (x, 100)
local function racing(name, lap, index, x)
    local progress = Progress.new(checkpoints, 3)
    progress.lap = lap
    progress.currentCheckpointIndex = index
    return { name = name, progress = progress, ship = { x = x, y = 100 } }
end

-- A racer that finished the race in the given total time
local function finished(name, totalTime)
    local progress = Progress.new(checkpoints, 3)
    progress.isFinished = true
    progress.lapTimes = { { totalTime } }
    return { name = name, progress = progress, ship = { x = 100, y = 100 } }
end

local function names(racers)
    local list = {}
    for _, racer in ipairs(racers) do
        list[#list + 1] = racer.name
    end
    return table.concat(list, ",")
end

return {
    {
        name = "racers further along the track come first",
        run = function()
            local a = racing("a", 1, 2, 150)
            local b = racing("b", 1, 3, 400)
            local c = racing("c", 2, 1, 120)
            Helpers.equal(names(Standings.compute({ a, b, c })), "c,b,a")
        end,
    },
    {
        name = "closer to the next checkpoint wins when everything else is equal",
        run = function()
            local a = racing("a", 1, 2, 150)
            local b = racing("b", 1, 2, 250)
            Helpers.equal(names(Standings.compute({ a, b })), "b,a")
        end,
    },
    {
        name = "racers that finished come first, the shortest total time first",
        run = function()
            local slow = finished("slow", 40)
            local fast = finished("fast", 30)
            local still = racing("still", 3, 3, 450)
            Helpers.equal(names(Standings.compute({ still, slow, fast })), "fast,slow,still")
        end,
    },
    {
        name = "equal racers keep their original order",
        run = function()
            local a = racing("a", 1, 1, 50)
            local b = racing("b", 1, 1, 50)
            Helpers.equal(names(Standings.compute({ a, b })), "a,b")
            Helpers.equal(names(Standings.compute({ b, a })), "b,a")
        end,
    },
    {
        name = "the time of every checkpoint passed is kept, counted from the start",
        run = function()
            local progress = Progress.new(checkpoints, 3)
            for _, step in ipairs({ { 100, 2 }, { 300, 1.5 }, { 500, 1 }, { 100, 3 } }) do
                progress:addTime(step[2])
                progress:update({ x = step[1], y = 100 })
            end
            Helpers.equal(#progress.passTimes, 4)
            for index, seconds in ipairs({ 2, 3.5, 4.5, 7.5 }) do -- The fourth one in the second lap
                Helpers.near(progress.passTimes[index], seconds, 1e-9)
            end
        end,
    },
    {
        name = "the gap is measured between the passages at the last checkpoint of the racer behind",
        run = function()
            local function passed(...)
                local progress = Progress.new(checkpoints, 3)
                progress.passTimes = { ... }
                return { progress = progress }
            end
            local leader = passed(2, 4, 6, 8, 10, 12, 14, 16)

            Helpers.equal(Standings.getGap(leader, passed()), nil, "no checkpoint yet")
            Helpers.near(Standings.getGap(leader, passed(2.5, 5, 7, 9, 11.2)), 1.2, 1e-9)
            Helpers.equal(Standings.getGap(leader, passed(1, 2, 3, 4, 5)), 0, "overtaken since then")

            local seconds, laps = Standings.getGap(leader, passed(3, 6, 9, 12))
            Helpers.equal(laps, 1, "four passages ahead with three checkpoints a lap")
            Helpers.equal(seconds, nil)
        end,
    },
    {
        name = "computing the standings does not change the list it receives",
        run = function()
            local a = racing("a", 1, 1, 10)
            local b = racing("b", 2, 1, 10)
            local list = { a, b }
            Standings.compute(list)
            Helpers.equal(names(list), "a,b")
        end,
    },
}
