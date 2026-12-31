-- Imports
local Ship = require("src.sim.ship")
local Racer = require("src.sim.racer")
local Checkpoint = require("src.sim.checkpoint")
local PlayerController = require("src.controllers.player")
local AIController = require("src.controllers.ai")
local Plan = require("src.sim.plan")
local Progress = require("src.sim.progress")
local Standings = require("src.sim.standings")
local Race = require("src.config.race")
local Ships = require("src.data.ships")
local Rockets = require("src.data.rockets")
local Drivers = require("src.data.drivers")

local Game = {} -- Declaration of an empty table named "Game"
Game.__index = Game -- Set the index of the "Game" table to itself

-- Returns the stats of a ship by its id.
local function shipStats(id)
    return assert(Ships[id], "Unknown ship: " .. tostring(id))
end

-- Returns a rocket by its id.
local function rocketById(id)
    return assert(Rockets.find(id), "Unknown rocket: " .. tostring(id))
end

-- Returns a new ship on the given track: how fast it burns fuel depends on the track too.
local function newShip(track, x, y, stats, rocket)
    local ship = Ship.new(x, y, track.start.rotation, stats, rocket)
    ship.fuelUse = ship.fuelUse * (track.fuelFactor or 1)
    return ship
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
-- options: { track = the track to race on, laps = number of laps (optional, the laps of the track if omitted),
--            rivalCount = number of AI rivals,
--            playerShip = id of the player's ship (optional), playerRocket = id of its rocket (optional),
--            playerController = who drives the player's ship (optional, the keyboard if omitted) }
function Game.new(options)
    local self = setmetatable({}, Game) -- Create a new instance of the Game class
    local track = options.track
    local laps = options.laps or track.laps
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
    local playerShip = newShip(track, playerX, playerY, shipStats(options.playerShip or "standard"), rocketById(options.playerRocket or "balanced"))
    local playerProgress = Progress.new(self.checkpoints, laps)
    local playerController = options.playerController or PlayerController.new() -- By default, the keyboard
    self.player = Racer.new("You", { 1, 1, 1 }, playerShip, playerProgress, playerController)
    self.racers = { self.player }

    -- What every driver can see of the race (the list of racers fills up below)
    self.pit = track.pit -- The pit zone, if the track has one
    local racingLine -- How the AI takes every checkpoint, if the track says: the aim points, in arena coordinates
    if track.racingLine then
        racingLine = {}
        for index, checkpoint in ipairs(self.checkpoints) do
            local take = track.racingLine[index]
            racingLine[index] = { x = checkpoint.x + take.dx, y = checkpoint.y + take.dy, switch = take.switch, speed = take.speed }
        end
    end
    local startLine -- The same for the first checkpoint of the race, leaving the grid
    local start = track.startLine
    if start then
        local first = self.checkpoints[1]
        startLine = { x = first.x + start.dx, y = first.y + start.dy, switch = start.switch, speed = start.speed, via = start.via }
    end
    self.race = { checkpoints = self.checkpoints, obstacles = self.obstacles, racers = self.racers, pit = self.pit,
        racingLine = racingLine, startLine = startLine }

    -- The rivals, from the roster in order, take the remaining grid slots. In the official race each of them follows
    -- the plan of the track for it; in the other ones they decide the stops from the fuel they have left
    local plans = laps == Race.officialLaps(track) and track.rivalPlans or {}
    local slot = 1
    for rivalIndex = 1, rivalCount do
        if slot == playerSlot then
            slot = slot + 1
        end
        local driver = Drivers[rivalIndex]
        local x, y = gridPosition(track.start, slot)
        local strategy = plans[rivalIndex] and Plan.strategy(plans[rivalIndex], laps)
        local ship = newShip(track, x, y, shipStats(driver.ship), rocketById(strategy and strategy.rocket or driver.rocket))
        local progress = Progress.new(self.checkpoints, laps)
        local controller = AIController.new(driver.skill, strategy)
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

-- Returns true once every racer has finished.
function Game:allFinished()
    for _, racer in ipairs(self.racers) do
        if not racer.progress.isFinished then
            return false
        end
    end
    return true
end

-- Runs on, at once, until the racers still going have finished, or for the given seconds at most. Only to call when
-- the player has finished: it is how the report of the race gets the times of the slower ones.
function Game:finishRace(maxSeconds)
    local dt = 1 / 60 -- Fixed time step, in seconds
    for _ = 1, math.ceil(maxSeconds / dt) do
        if self:allFinished() then
            return
        end
        self:update(dt)
    end
end

-- Handles key presses during the game. Returns "restart" when the player asks for a new race.
function Game:keypressed(key)
    if self.phase == "finished" and (key == "return" or key == "kpenter") then
        return "restart"
    end
end

return Game -- Return the Game table to make the class available for import and use in other files.