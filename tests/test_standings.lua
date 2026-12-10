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
