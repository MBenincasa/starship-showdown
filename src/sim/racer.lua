local Race = require("src.config.race")
local Arena = require("src.config.arena")
local PitStop = require("src.sim.pit_stop")
local RaceLog = require("src.sim.race_log")

-- A racer is anyone taking part in the race: a ship, its progress on the track and
-- whoever drives it (the player's keyboard or an AI). The game treats all racers the same way.
local Racer = {} -- Declaration of an empty table named "Racer"
Racer.__index = Racer

function Racer.new(name, color, ship, progress, controller)
    local self = setmetatable({}, Racer)
    self.name = name -- Name shown in the standings
    self.color = color -- Color of the ship and of its entries in the HUD
    self.ship = ship
    self.progress = progress -- Checkpoints, laps and times
    self.controller = controller -- Decides the commands for the ship (see src/controllers/commands.lua)
    self.situation = { ship = ship, progress = progress } -- What the controller sees, refreshed on every update
    self.pitStop = PitStop.new() -- The racer's stops in the pits
    self.commands = nil -- What the driver decided at the last update
    self.log = RaceLog.new() -- What it did, lap by lap, for the report of the race
    return self
end

-- Sends the commands decided by a driver to the ship. progress tells where a respawn puts the ship back.
local function applyCommands(ship, commands, progress)
    ship:steer(commands.steer)
    if commands.throttle > 0 then
        ship:accelerate(commands.throttle)
    end
    if commands.brake > 0 then
        ship:brake(commands.brake)
    end
    if commands.respawn then
        ship:respawn(progress:getRespawnPoint()) -- The last checkpoint reached, or the start if there is none
    end
    if commands.boost then
        ship:boost()
    end
end

-- Update method for the Racer class.
-- race is what can be seen of the race: { checkpoints, obstacles, racers, pit, racingLine, startLine }.
function Racer:update(dt, race)
    self.ship:updateEffects(dt) -- Visual effects go on even after the racer has finished

    if self.progress.isFinished then
        return -- A racer that finished the race stops moving
    end

    -- Show the situation to the driver and do what it decides
    local situation = self.situation
    situation.checkpoints = race.checkpoints
    situation.obstacles = race.obstacles
    situation.racers = race.racers
    situation.pit = race.pit
    situation.racingLine = race.racingLine
    situation.startLine = race.startLine
    situation.isBeingServiced = self.pitStop.active
    situation.dt = dt
    local commands = self.controller:decide(situation)
    self.commands = commands

    -- Stopped in the pits: the ship is held still while it is serviced, and the race clock goes on
    if self.pitStop:update(self.ship, dt, commands) then
        self.progress:addTime(dt)
        self.log:update(self, dt)
        return
    end

    applyCommands(self.ship, commands, self.progress)

    self.ship:update(dt) -- Update the ship's physics based on the delta time (dt)
    self.ship:keepInside(0, 0, Arena.WIDTH, Arena.HEIGHT) -- Ships bounce off the edges of the arena
    for _, obstacle in ipairs(race.obstacles) do
        self.ship:collideWithRect(obstacle) -- ...and off the obstacles
    end
    self.progress:update(self.ship) -- Check for collisions with checkpoints
    self.progress:addTime(dt) -- Increment the timer by the delta time

    if self.ship.isRespawned then
        self.progress:addTime(Race.RESPAWN_PENALTY_SECONDS)
        self.ship.isRespawned = false
    end

    if commands.pitKey then
        self.pitStop:tryStart(race.pit, self.ship, commands) -- Slow enough inside the pit zone: the stop starts
    end
    self.log:update(self, dt)
end

return Racer -- Return the Racer table to make the class available for import and use in other files.