local Helpers = require("tests.helpers")
local Progress = require("src.sim.progress")
local Checkpoint = require("src.sim.checkpoint")

-- Three checkpoints in a row, 100 px apart, and a ship that can be put anywhere
local function newProgress(maxLaps)
    local checkpoints = {
        Checkpoint.new(100, 100, 1),
        Checkpoint.new(300, 100, 2),
        Checkpoint.new(500, 100, 3),
    }
    return Progress.new(checkpoints, maxLaps or 2), checkpoints
end

local function at(checkpoint)
    return { x = checkpoint.x, y = checkpoint.y }
end

-- Crosses all the checkpoints of a lap, spending the given time before each one
local function driveLap(progress, checkpoints, times)
    for index, checkpoint in ipairs(checkpoints) do
        progress:addTime(times[index])
        progress:update(at(checkpoint))
    end
end

return {
    {
        name = "crossing a checkpoint advances to the next and stores the time",
        run = function()
            local progress, checkpoints = newProgress()
            progress:addTime(2.5)
            progress:update(at(checkpoints[1]))
            Helpers.equal(progress.currentCheckpointIndex, 2)
            Helpers.equal(progress.checkpointTimes[1], 2.5)
            Helpers.equal(progress.timer, 0, "the split timer restarts")
        end,
    },
    {
        name = "a checkpoint counts only when the ship is inside its radius",
        run = function()
            local progress, checkpoints = newProgress()
            local radius = checkpoints[1].radius
            progress:update({ x = 100 + radius + 1, y = 100 })
            Helpers.equal(progress.currentCheckpointIndex, 1, "just outside")
            progress:update({ x = 100 + radius, y = 100 })
            Helpers.equal(progress.currentCheckpointIndex, 2, "exactly on the edge")
        end,
    },
    {
        name = "checkpoints must be crossed in order",
        run = function()
            local progress, checkpoints = newProgress()
            progress:update(at(checkpoints[3]))
            Helpers.equal(progress.currentCheckpointIndex, 1)
            Helpers.equal(#progress.checkpointTimes, 0)
        end,
    },
    {
        name = "completing the last checkpoint closes the lap",
        run = function()
            local progress, checkpoints = newProgress()
            driveLap(progress, checkpoints, { 1, 2, 3 })
            Helpers.equal(progress.lap, 2)
            Helpers.equal(progress.currentCheckpointIndex, 1)
            Helpers.equal(#progress.lapTimes, 1)
            Helpers.equal(#progress.lapTimes[1], 3)
            Helpers.equal(#progress.checkpointTimes, 0)
            Helpers.falsy(progress.isFinished)
        end,
    },
    {
        name = "the race finishes after the last lap and then nothing changes",
        run = function()
            local progress, checkpoints = newProgress(2)
            driveLap(progress, checkpoints, { 1, 1, 1 })
            driveLap(progress, checkpoints, { 1, 1, 1 })
            Helpers.truthy(progress.isFinished)
            Helpers.equal(#progress.lapTimes, 2)

            progress:update(at(checkpoints[1]))
            Helpers.equal(#progress.checkpointTimes, 0, "no more checkpoints after the end")
            Helpers.equal(progress.lap, 3)
        end,
    },
    {
        name = "times: current lap, total, last and best lap, penalties included",
        run = function()
            local progress, checkpoints = newProgress(3)
            driveLap(progress, checkpoints, { 4, 3, 3 }) -- 10
            driveLap(progress, checkpoints, { 3, 3, 2.5 }) -- 8.5
            progress:addTime(2) -- Part of the third lap
            progress:update(at(checkpoints[1]))
            progress:addTime(1.5)
            Helpers.near(progress:getCurrentLapTime(), 3.5, 1e-9)
            Helpers.near(progress:getTotalTime(), 18.5, 1e-9)
            Helpers.near(progress:getElapsedTime(), 22, 1e-9)
            Helpers.near(progress:getLastLapTime(), 8.5, 1e-9)
            Helpers.near(progress:getBestLapTime(), 8.5, 1e-9)

            progress:addTime(5) -- A respawn penalty counts in the current lap
            Helpers.near(progress:getCurrentLapTime(), 8.5, 1e-9)
        end,
    },
    {
        name = "the delta compares the lap with the best one at the same checkpoint",
        run = function()
            local progress, checkpoints = newProgress(5)
            driveLap(progress, checkpoints, { 4, 3, 3 }) -- 10
            Helpers.equal(progress:getDelta(), nil, "nothing to compare the only lap with")

            progress:addTime(3.5)
            progress:update(at(checkpoints[1]))
            Helpers.near(progress:getDelta(), -0.5, 1e-9)
            progress:addTime(3.5)
            progress:update(at(checkpoints[2]))
            Helpers.near(progress:getDelta(), 0, 1e-9)

            progress:addTime(2)
            progress:update(at(checkpoints[3])) -- 9: a new best lap
            Helpers.near(progress:getDelta(), -1, 1e-9, "at the line, against the best before it")

            progress:addTime(4)
            progress:update(at(checkpoints[1]))
            Helpers.near(progress:getDelta(), 0.5, 1e-9, "against the new best lap")
        end,
    },
    {
        name = "with no completed lap there is no last or best lap",
        run = function()
            local progress = newProgress()
            Helpers.equal(progress:getLastLapTime(), nil)
            Helpers.equal(progress:getBestLapTime(), nil)
            Helpers.equal(progress:getTotalTime(), 0)
        end,
    },
    {
        name = "the next checkpoint wraps around and does not exist after the last one of the race",
        run = function()
            local progress, checkpoints = newProgress(2)
            Helpers.equal(progress:getNextCheckpointIndex(), 2)
            driveLap(progress, { checkpoints[1], checkpoints[2] }, { 1, 1 }) -- Now on the last checkpoint of lap 1
            Helpers.equal(progress.currentCheckpointIndex, 3)
            Helpers.equal(progress:getNextCheckpointIndex(), 1, "wraps to the first one")

            progress:addTime(1)
            progress:update(at(checkpoints[3]))
            driveLap(progress, { checkpoints[1], checkpoints[2] }, { 1, 1 }) -- Last lap, last checkpoint
            Helpers.equal(progress.currentCheckpointIndex, 3)
            Helpers.equal(progress:getNextCheckpointIndex(), nil, "nothing after the end of the race")
        end,
    },
    {
        name = "no target checkpoints once the race is finished",
        run = function()
            local progress, checkpoints = newProgress(1)
            local current, following = progress:getTargetCheckpoints()
            Helpers.equal(current, 1)
            Helpers.equal(following, 2)
            driveLap(progress, checkpoints, { 1, 1, 1 })
            current, following = progress:getTargetCheckpoints()
            Helpers.equal(current, nil)
            Helpers.equal(following, nil)
        end,
    },
    {
        name = "completion grows while approaching a checkpoint and after crossing it",
        run = function()
            local progress, checkpoints = newProgress()
            local far = progress:getCompletion({ x = 0, y = 100 })
            local near = progress:getCompletion({ x = 90, y = 100 })
            Helpers.truthy(near > far, "closer to the checkpoint")
            progress:update(at(checkpoints[1]))
            Helpers.truthy(progress:getCompletion({ x = 100, y = 100 }) >= near, "after crossing the first checkpoint")
            Helpers.truthy(progress:getCompletion({ x = 150, y = 100 }) > progress:getCompletion({ x = 100, y = 100 }), "halfway to the second")
        end,
    },
    {
        name = "before the first checkpoint there is no respawn point: the racer goes back to the start",
        run = function()
            local progress = newProgress()
            Helpers.equal(progress:getRespawnPoint(), nil)
        end,
    },
    {
        name = "after a checkpoint the respawn point is that checkpoint, facing the next one",
        run = function()
            local progress, checkpoints = newProgress()
            progress:update(at(checkpoints[1]))
            local x, y, rotation = progress:getRespawnPoint()
            Helpers.equal(x, checkpoints[1].x)
            Helpers.equal(y, checkpoints[1].y)
            Helpers.near(rotation, math.pi / 2, 1e-9, "the next checkpoint is on the right, and rotation 0 faces up")

            progress:update(at(checkpoints[2]))
            x, y = progress:getRespawnPoint()
            Helpers.equal(x, checkpoints[2].x)
        end,
    },
    {
        name = "at the start of a new lap the respawn point is the last checkpoint of the lap before",
        run = function()
            local progress, checkpoints = newProgress(3)
            driveLap(progress, checkpoints, { 1, 1, 1 })
            Helpers.equal(progress.currentCheckpointIndex, 1)
            local x, y, rotation = progress:getRespawnPoint()
            Helpers.equal(x, checkpoints[3].x)
            Helpers.near(rotation, -math.pi / 2, 1e-9, "the first checkpoint is on the left")
        end,
    },
}