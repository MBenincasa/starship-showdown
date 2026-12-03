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