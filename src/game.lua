-- Imports
local Ship = require("src.objects.ship")
local Rival = require("src.objects.rival")
local Checkpoint = require("src.objects.checkpoint")
local PlayerController = require("src.controllers.player")
local Progress = require("src.progress")
local Settings = require("src.settings")
local C = require("src.constants")

local Game = {} -- Declaration of an empty table named "Game"
Game.__index = Game -- Set the index of the "Game" table to itself

-- Constructor for creating a new Game instance
function Game.new()
    local self = setmetatable({}, Game) -- Create a new instance of the Game class
    self.ship = Ship.new() -- Initialize the ship object using the Ship class
    self.playerController = PlayerController.new(self.ship) -- Translates keyboard input into ship commands
    self.checkpoints = {} -- Initialize the list of checkpoints
    for order, position in ipairs(C.CHECKPOINTS) do
        self.checkpoints[order] = Checkpoint.new(position.x, position.y, order)
    end
    self.playerProgress = Progress.new(self.checkpoints, C.MAX_LAPS) -- Laps, timers and checkpoints of the player
    self.rivalProgress = Progress.new(self.checkpoints, C.MAX_LAPS) -- Laps, timers and checkpoints of the rival
    self.rival = Rival.new(self.checkpoints, self.rivalProgress) -- Initialize the rival's ship object using the Rival class
    return self -- Return the newly created Game instance
end

-- Update method for the Game class
function Game:update(dt)
    if not self.playerProgress.isFinished then
        self.playerController:update(dt) -- Read the keyboard and command the ship
        self.ship:update(dt) -- Update the ship's physics based on the delta time (dt)
        self.playerProgress:update(self.ship) -- Check for collisions with checkpoints
        self.playerProgress:addTime(dt) -- Increment the timer by the delta time

        if self.ship.isRespawned then
            self.playerProgress:addTime(C.RESPAWN_PENALTY_FACTOR * dt)
            self.ship.isRespawned = false
        end
    end

    if not self.rivalProgress.isFinished then
        self.rival:update(dt) -- Update the rival's ship
        self.rivalProgress:update(self.rival.ship) -- Check for rival's collisions with checkpoints
        self.rivalProgress:addTime(dt) -- Increment the rival's timer by the delta time
    end
end

-- Draw method for the Game class
function Game:draw()
    -- Check if the settings menu is open
    if Settings.isMenuOpen then
        Settings:drawSettingsMenu() -- If open, draw the settings menu.
    else
        Checkpoint.draw(self.checkpoints, self.playerProgress.currentCheckpointIndex) -- Draw checkpoints with currentCheckpointIndex indicating the next checkpoint
        self.ship:draw() -- Draw the ship
        self.rival:draw() -- Draw the rival's ship

        love.graphics.setColor(1, 1, 1)

        local yOffset = 60 -- Vertical offset for lap time display
        local lineHeight = 20 -- Height of each line
        local xOffset = 10 -- Horizontal offset for lap time display

        -- Display lap times and total lap time for Ship in descending order
        local playerLapTimes = self.playerProgress.lapTimes
        for lapIndex = #playerLapTimes, 1, -1 do
            local lapTimes = playerLapTimes[lapIndex]
            local lapTimeText = "LAP " .. lapIndex .. " - "
            for checkpointIndex, time in ipairs(lapTimes) do
                lapTimeText = lapTimeText .. "T" .. checkpointIndex .. ": " .. string.format("%.3f", time) .. "s "
            end
            lapTimeText = lapTimeText .. "- TOTAL: " .. self:getTotalLapTime(lapTimes) .. "s"
            local lapTimeX = xOffset
            local lapTimeY = 10 + (lapIndex - 1) * lineHeight
            love.graphics.print(lapTimeText, lapTimeX, lapTimeY)
        end

        -- Display lap times and total lap time for Rival in descending order
        local rivalLapTimes = self.rivalProgress.lapTimes
        for lapIndex = #rivalLapTimes, 1, -1 do
            local lapTimes = rivalLapTimes[lapIndex]
            local lapTimeText = "RIVAL LAP " .. lapIndex .. " - "
            for checkpointIndex, time in ipairs(lapTimes) do
                lapTimeText = lapTimeText .. "T" .. checkpointIndex .. ": " .. string.format("%.3f", time) .. "s "
            end
            lapTimeText = lapTimeText .. "- TOTAL: " .. self:getTotalLapTime(lapTimes) .. "s"
            local lapTimeWidth = love.graphics.getFont():getWidth(lapTimeText)
            local rivalLapTimeX = love.graphics.getWidth() - lapTimeWidth - xOffset
            local rivalLapTimeY = 10 + (lapIndex - 1) * lineHeight
            love.graphics.print(lapTimeText, rivalLapTimeX, rivalLapTimeY)
        end

        -- Display "Race Finished" if the race is finished
        if self.playerProgress.isFinished then
            love.graphics.print("Race Finished", xOffset, love.graphics.getHeight() - yOffset)
        end

        -- Display lap number in the top-center
        if not self.playerProgress.isFinished then
            local lapNumberText = "Lap: " .. self.playerProgress.lap .. "/" .. self.playerProgress.maxLaps
            local lapNumberWidth = love.graphics.getFont():getWidth(lapNumberText)
            local lapNumberX = (love.graphics.getWidth() - lapNumberWidth) / 2
            love.graphics.print(lapNumberText, lapNumberX, 10)
        end
    end
end

-- Method to calculate the total lap time
function Game:getTotalLapTime(lapTimes)
    local totalLapTime = 0
    for _, time in ipairs(lapTimes) do
        totalLapTime = totalLapTime + time
    end
    return string.format("%.3f", totalLapTime) -- Return the total lap time formatted to three decimal places
end

return Game -- Return the Game table to make the class available for import and use in other files.