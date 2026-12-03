-- Imports
local Ship = require("src.objects.ship")
local Rival = require("src.objects.rival")
local Checkpoint = require("src.objects.checkpoint")
local PlayerController = require("src.controllers.player")
local Progress = require("src.progress")
local Hud = require("src.hud")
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
    self.phase = "countdown" -- Current phase of the game: "countdown", "racing" or "finished"
    self.countdownRemaining = C.COUNTDOWN_SECONDS -- Seconds left before the race starts
    self.goBannerRemaining = 0 -- Seconds left to show the "GO!" text
    return self -- Return the newly created Game instance
end

-- Update method for the Game class
function Game:update(dt)
    if self.phase == "countdown" then
        -- Ships stay still and timers don't run until the countdown ends
        self.countdownRemaining = self.countdownRemaining - dt
        if self.countdownRemaining <= 0 then
            self.phase = "racing"
            self.goBannerRemaining = C.GO_BANNER_SECONDS
        end
        return
    end

    self.goBannerRemaining = math.max(0, self.goBannerRemaining - dt)

    if not self.playerProgress.isFinished then
        self.playerController:update(dt) -- Read the keyboard and command the ship
        self.ship:update(dt) -- Update the ship's physics based on the delta time (dt)
        self.playerProgress:update(self.ship) -- Check for collisions with checkpoints
        self.playerProgress:addTime(dt) -- Increment the timer by the delta time

        if self.ship.isRespawned then
            self.playerProgress:addTime(C.RESPAWN_PENALTY_SECONDS)
            self.ship.isRespawned = false
        end
    end

    if not self.rivalProgress.isFinished then
        self.rival:update(dt) -- Update the rival's ship
        self.rivalProgress:update(self.rival.ship) -- Check for rival's collisions with checkpoints
        self.rivalProgress:addTime(dt) -- Increment the rival's timer by the delta time
    end

    if self.playerProgress.isFinished then
        self.phase = "finished" -- The rival keeps racing until it finishes too
    end
end

-- Handles key presses during the game. Returns "restart" when the player asks for a new race.
function Game:keypressed(key)
    if self.phase == "finished" and (key == "return" or key == "kpenter") then
        return "restart"
    end
end

-- Draw method for the Game class
function Game:draw()
    Checkpoint.draw(self.checkpoints, self.playerProgress.currentCheckpointIndex) -- Draw checkpoints with currentCheckpointIndex indicating the next checkpoint
    self.ship:draw() -- Draw the ship
    self.rival:draw() -- Draw the rival's ship

    Hud.draw(self.playerProgress, self.rivalProgress) -- Draw lap times and lap counter

    if self.phase == "countdown" then
        Hud.drawBanner(tostring(math.ceil(self.countdownRemaining)))
    elseif self.phase == "finished" then
        Hud.drawResults(self.playerProgress, self.rivalProgress)
    elseif self.goBannerRemaining > 0 then
        Hud.drawBanner("GO!")
    end

    -- The settings menu is drawn over the frozen race
    if Settings.isMenuOpen then
        Settings:drawSettingsMenu()
    end
end

return Game -- Return the Game table to make the class available for import and use in other files.