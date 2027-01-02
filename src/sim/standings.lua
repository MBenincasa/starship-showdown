-- Orders the racers by race position.
local Standings = {} -- Declaration of an empty table named "Standings"

-- Returns the racers sorted from first to last place.
-- Racers that finished come first, ordered by total time; the others follow, ordered by how far they got.
function Standings.compute(racers)
    local entries = {}
    for index, racer in ipairs(racers) do
        local progress = racer.progress
        entries[index] = {
            racer = racer,
            index = index, -- Original order, used to break ties
            finished = progress.isFinished,
            time = progress.isFinished and progress:getTotalTime() or 0,
            completion = progress:getCompletion(racer.ship),
        }
    end

    table.sort(entries, function(a, b)
        if a.finished ~= b.finished then
            return a.finished -- Finished racers come first
        end
        if a.finished then
            if a.time ~= b.time then
                return a.time < b.time -- Shorter total time wins
            end
        elseif a.completion ~= b.completion then
            return a.completion > b.completion -- Further along the track wins
        end
        return a.index < b.index
    end)

    local sorted = {}
    for position, entry in ipairs(entries) do
        sorted[position] = entry.racer
    end
    return sorted
end

-- Returns how far a racer is behind the leader, measured at the last checkpoint it passed: the seconds between the two
-- passages or, when the leader is more than a lap ahead, nil and the number of laps. Returns nil before the first
-- checkpoint of the racer. A racer overtaken since that checkpoint is 0 seconds behind.
function Standings.getGap(leader, racer)
    local progress, ahead = racer.progress, leader.progress
    local passed = #progress.passTimes
    if passed == 0 or #ahead.passTimes < passed then
        return nil
    end

    local count = #progress.checkpoints
    local passesAhead = #ahead.passTimes - passed
    if passesAhead > count then -- The leader has done a whole lap more, and this racer has not reached its next checkpoint
        return nil, math.floor((passesAhead - 1) / count)
    end
    return math.max(0, progress.passTimes[passed] - ahead.passTimes[passed])
end

return Standings -- Return the Standings table to make the module available for import and use in other files.
