-- Tracks a racer's progress through the track: current checkpoint, laps and times.
-- It is shared logic: the player and the rival each own one instance.
local Progress = {} -- Declaration of an empty table named "Progress"
Progress.__index = Progress

function Progress.new(checkpoints, maxLaps)
    local self = setmetatable({}, Progress)
    self.checkpoints = checkpoints -- Ordered list of checkpoints to cross
    self.maxLaps = maxLaps -- Laps needed to finish the race
    self.currentCheckpointIndex = 1 -- Next checkpoint to cross
    self.lap = 1 -- Current lap
    self.timer = 0 -- Time elapsed since the last checkpoint
    self.checkpointTimes = {} -- Checkpoint times of the lap in progress
    self.lapTimes = {} -- Checkpoint times of each completed lap
    self.passTimes = {} -- Seconds since the start at every checkpoint passed, in order: the gaps are measured on them
    self.isFinished = false -- True once maxLaps laps are completed
    return self
end

-- Adds elapsed time (or a time penalty) to the running timer.
function Progress:addTime(seconds)
    self.timer = self.timer + seconds
end

-- Checks whether the ship reached the current checkpoint and advances accordingly.
function Progress:update(ship)
    if self.isFinished then
        return
    end

    local checkpoint = self.checkpoints[self.currentCheckpointIndex]
    local distance = math.sqrt((ship.x - checkpoint.x)^2 + (ship.y - checkpoint.y)^2)

    if distance <= checkpoint.radius then
        table.insert(self.checkpointTimes, self.timer) -- Store the time taken to reach the checkpoint
        self.timer = 0 -- Reset the checkpoint timer
        table.insert(self.passTimes, self:getElapsedTime())
        self.currentCheckpointIndex = self.currentCheckpointIndex + 1

        if self.currentCheckpointIndex > #self.checkpoints then
            self.currentCheckpointIndex = 1 -- Wrap around to the first checkpoint
            self:completeLap()
        end
    end
end

-- Closes the current lap and finishes the race when the last lap is done.
function Progress:completeLap()
    table.insert(self.lapTimes, self.checkpointTimes) -- Store the checkpoint times for the completed lap
    self.checkpointTimes = {} -- Reset checkpoint times for the next lap
    self.lap = self.lap + 1
    self.timer = 0

    if self.lap > self.maxLaps then
        self.isFinished = true
    end
end

-- Returns the sum of a list of times.
local function sumTimes(times)
    local total = 0
    for _, time in ipairs(times) do
        total = total + time
    end
    return total
end

-- Returns the time spent on the lap in progress (penalties included).
function Progress:getCurrentLapTime()
    return sumTimes(self.checkpointTimes) + self.timer
end

-- Returns the laps left to drive up to the given lap included (up to the finish if omitted), the part of the lap in
-- progress counted by its checkpoints.
function Progress:getLapsLeft(endLap)
    local count = #self.checkpoints
    return math.max(0, (endLap or self.maxLaps) - self.lap + (count - (self.currentCheckpointIndex - 1)) / count)
end

-- Returns the time since the start of the race: completed laps plus the lap in progress.
function Progress:getElapsedTime()
    return self:getTotalTime() + self:getCurrentLapTime()
end

-- Returns the time of the last completed lap, or nil if there is none yet.
function Progress:getLastLapTime()
    local lastLap = self.lapTimes[#self.lapTimes]
    return lastLap and sumTimes(lastLap) or nil
end

-- Returns the time of the fastest completed lap, or nil if there is none yet.
function Progress:getBestLapTime()
    local best
    for _, checkpointTimes in ipairs(self.lapTimes) do
        local lapTime = sumTimes(checkpointTimes)
        if not best or lapTime < best then
            best = lapTime
        end
    end
    return best
end

-- Returns the seconds gained (negative) or lost against the best lap at the last checkpoint passed, or nil without a
-- lap to compare with. At the line, until the next checkpoint, it is the lap just completed against the best before it.
function Progress:getDelta()
    local lap, references = self.checkpointTimes, #self.lapTimes
    if #lap == 0 then
        references = references - 1
        lap = self.lapTimes[#self.lapTimes]
    end

    local best, bestTime
    for index = 1, references do
        local time = sumTimes(self.lapTimes[index])
        if not bestTime or time < bestTime then
            best, bestTime = self.lapTimes[index], time
        end
    end
    if not best then
        return nil
    end

    local delta = 0
    for index, time in ipairs(lap) do
        delta = delta + time - best[index]
    end
    return delta
end

-- Returns the indexes of the checkpoint to reach now and of the one after it (both nil once finished).
function Progress:getTargetCheckpoints()
    if self.isFinished then
        return nil, nil
    end
    return self.currentCheckpointIndex, self:getNextCheckpointIndex()
end

-- Returns the index of the checkpoint to reach after the current one,
-- or nil if the current one is the last of the race.
function Progress:getNextCheckpointIndex()
    local count = #self.checkpoints
    if self.lap >= self.maxLaps and self.currentCheckpointIndex >= count then
        return nil
    end
    return self.currentCheckpointIndex % count + 1
end

-- Returns how far the racer got in the race, as a number of checkpoints (with a fractional part
-- for the progress toward the next one). Used to order the racers that are still racing.
function Progress:getCompletion(ship)
    local count = #self.checkpoints
    local passed = (self.lap - 1) * count + (self.currentCheckpointIndex - 1)
    local nextCheckpoint = self.checkpoints[self.currentCheckpointIndex]
    local previousCheckpoint = self.checkpoints[(self.currentCheckpointIndex - 2) % count + 1]
    local legLength = math.sqrt((nextCheckpoint.x - previousCheckpoint.x)^2 + (nextCheckpoint.y - previousCheckpoint.y)^2)
    local distance = math.sqrt((ship.x - nextCheckpoint.x)^2 + (ship.y - nextCheckpoint.y)^2)
    local fraction = 1 - math.min(distance / legLength, 1)
    return passed + fraction
end

-- Returns where a racer comes back after a respawn: the last checkpoint it reached, facing the next one
-- (x, y, rotation). Before the first checkpoint of the race there is none, and it returns nil: the racer
-- goes back to its starting place.
function Progress:getRespawnPoint()
    local count = #self.checkpoints
    local lastIndex
    if self.currentCheckpointIndex > 1 then
        lastIndex = self.currentCheckpointIndex - 1
    elseif self.lap > 1 then
        lastIndex = count -- The last one of the lap before
    end
    if not lastIndex then
        return nil
    end

    local last = self.checkpoints[lastIndex]
    local following = self.checkpoints[self.currentCheckpointIndex]
    return last.x, last.y, math.atan2(following.x - last.x, -(following.y - last.y)) -- Rotation 0 faces up
end

-- Returns the total time of the completed laps (penalties included).
function Progress:getTotalTime()
    local total = 0
    for _, checkpointTimes in ipairs(self.lapTimes) do
        for _, time in ipairs(checkpointTimes) do
            total = total + time
        end
    end
    return total
end

return Progress