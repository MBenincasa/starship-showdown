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

return Standings -- Return the Standings table to make the module available for import and use in other files.
