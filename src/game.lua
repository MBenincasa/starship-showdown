-- Imports
local Ship = require("src.objects.ship")
local Racer = require("src.objects.racer")
local Checkpoint = require("src.objects.checkpoint")
local Obstacle = require("src.objects.obstacle")
local PlayerController = require("src.controllers.player")
local AIController = require("src.controllers.ai")
local Progress = require("src.progress")
local Standings = require("src.standings")
local Hud = require("src.hud")
local Race = require("src.config.race")
local Ships = require("src.data.ships")
local Drivers = require("src.data.drivers")

local Game = {} -- Declaration of an empty table named "Game"
Game.__index = Game -- Set the index of the "Game" table to itself

-- Returns the stats of a ship by its id.
local function shipStats(id)
    return assert(Ships[id], "Unknown ship: " .. tostring(id))
end

-- Returns the position of a starting grid slot: two columns behind the start point, front row first.
-- "Behind" and "sideways" follow the direction the start point faces.
local function gridPosition(start, slot)
    local column = (slot - 1) % 2
    local row = math.floor((slot - 1) / 2)
    local sideways = column == 0 and -Race.GRID.COLUMN_OFFSET or Race.GRID.COLUMN_OFFSET
    local back = row * Race.GRID.ROW_SPACING
    local forwardX, forwardY = math.sin(start.rotation), -math.cos(start.rotation)
    local rightX, rightY = math.cos(start.rotation), math.sin(start.rotation)
    return start.x + rightX * sideways - forwardX * back, start.y + rightY * sideways - forwardY * back
end

-- Constructor for creating a new Game instance.
-- options: { track = the track to race on, rivalCount = number of AI rivals, playerShip = id of the player's ship (optional) }
function Game.new(options)
    local self = setmetatable({}, Game) -- Create a new instance of the Game class
    local track = options.track
    self.track = track
    self.obstacles = track.obstacles or {} -- Rectangles that ships must avoid
    self.checkpoints = {} -- Initialize the list of checkpoints
    for order, position in ipairs(track.checkpoints) do
        self.checkpoints[order] = Checkpoint.new(position.x, position.y, order)
    end

    local rivalCount = options.rivalCount
    local playerSlot = math.min(Race.GRID.PLAYER_SLOT, rivalCount + 1)

    -- The player
    local playerX, playerY = gridPosition(track.start, playerSlot)
    local playerShip = Ship.new(playerX, playerY, track.start.rotation, shipStats(options.playerShip or "standard"))
    local playerProgress = Progress.new(self.checkpoints, track.laps)
    local playerController = PlayerController.new() -- Translates keyboard input into ship commands
    self.player = Racer.new("You", { 1, 1, 1 }, playerShip, playerProgress, playerController)
    self.racers = { self.player }

    -- What every driver can see of the race (the list of racers fills up below)
    self.race = { checkpoints = self.checkpoints, obstacles = self.obstacles, racers = self.racers }

    -- The rivals, from the roster in order, take the remaining grid slots
    local slot = 1
    for rivalIndex = 1, rivalCount do
        if slot == playerSlot then
            slot = slot + 1
        end
        local driver = Drivers[rivalIndex]
        local x, y = gridPosition(track.start, slot)
        local ship = Ship.new(x, y, track.start.rotation, shipStats(driver.ship))
        local progress = Progress.new(self.checkpoints, track.laps)
        local controller = AIController.new(driver.skill)
        table.insert(self.racers, Racer.new(driver.name, driver.color, ship, progress, controller))
        slot = slot + 1
    end

    self.standings = Standings.compute(self.racers) -- Racers sorted by race position
    self.phase = "countdown" -- Current phase of the game: "countdown", "racing" or "finished"
    self.countdownRemaining = Race.COUNTDOWN_SECONDS -- Seconds left before the race starts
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
            self.goBannerRemaining = Race.GO_BANNER_SECONDS
        end
        return
    end

    self.goBannerRemaining = math.max(0, self.goBannerRemaining - dt)

    for _, racer in ipairs(self.racers) do
        racer:update(dt, self.race)
    end
    self.standings = Standings.compute(self.racers)

    if self.player.progress.isFinished then
        self.phase = "finished" -- The other racers keep racing until they finish too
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
    -- Draw checkpoints, highlighting the player's current one and the one after it
    Checkpoint.draw(self.checkpoints, self.player.progress:getTargetCheckpoints())
    Obstacle.draw(self.obstacles)

    -- Draw the racers from last to first in the list, so the player (the first one) ends up on top
    for index = #self.racers, 1, -1 do
        self.racers[index]:draw()
    end

    Hud.draw(self.player, self.standings, self.checkpoints, self.obstacles) -- Draw timers, standings, speed, minimap and lap counter

    if self.phase == "countdown" then
        Hud.drawBanner(tostring(math.ceil(self.countdownRemaining)))
    elseif self.phase == "finished" then
        Hud.drawResults(self.standings)
    elseif self.goBannerRemaining > 0 then
        Hud.drawBanner("GO!")
    end
end

return Game -- Return the Game table to make the class available for import and use in other files.