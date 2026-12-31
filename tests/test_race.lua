local Rockets = require("src.data.rockets")
local Drivers = require("src.data.drivers")
local Plan = require("src.sim.plan")
local Helpers = require("tests.helpers")
local Game = require("src.sim.game")
local AIController = require("src.controllers.ai")
local Commands = require("src.controllers.commands")
local Tracks = require("src.data.tracks")
local Race = require("src.config.race")
local Arena = require("src.config.arena")

local DT = 1 / 60

-- A race where an AI drives the "player's" ship too, so it can run without a keyboard
local function newGame(trackIndex, rivalCount)
    return Game.new({
        track = Tracks[trackIndex],
        rivalCount = rivalCount,
        playerController = AIController.new(0.9),
    })
end

-- Runs the race until everybody has finished (or the time is up) and returns the seconds it took
local function runUntilAllFinished(game, maxSeconds)
    local elapsed = 0
    local function allFinished()
        for _, racer in ipairs(game.racers) do
            if not racer.progress.isFinished then
                return false
            end
        end
        return true
    end
    while not allFinished() and elapsed < maxSeconds do
        game:update(DT)
        elapsed = elapsed + DT
    end
    return elapsed
end

return {
    {
        name = "a race has the player plus the chosen number of rivals, the player first",
        run = function()
            for rivals = 0, 7 do
                local game = newGame(1, rivals)
                Helpers.equal(#game.racers, rivals + 1, rivals .. " rivals")
                Helpers.equal(game.racers[1], game.player)
            end
        end,
    },
    {
        name = "on every track the grid has no overlapping ships and everybody starts inside the arena",
        run = function()
            for trackIndex, track in ipairs(Tracks) do
                local game = newGame(trackIndex, 7)
                for i, a in ipairs(game.racers) do
                    Helpers.truthy(a.ship.x > 0 and a.ship.x < Arena.WIDTH and a.ship.y > 0 and a.ship.y < Arena.HEIGHT, track.name .. ": inside the arena")
                    for j = i + 1, #game.racers do
                        local b = game.racers[j]
                        local distance = math.sqrt((a.ship.x - b.ship.x) ^ 2 + (a.ship.y - b.ship.y) ^ 2)
                        Helpers.truthy(distance >= 50, track.name .. ": ships " .. i .. " and " .. j .. " are " .. distance .. " px apart")
                    end
                end
            end
        end,
    },
    {
        name = "ships stay still during the countdown and the race starts after it",
        run = function()
            local game = newGame(1, 3)
            local x, y = game.player.ship.x, game.player.ship.y
            for _ = 1, math.floor((Race.COUNTDOWN_SECONDS - 0.2) / DT) do
                game:update(DT)
            end
            Helpers.equal(game.phase, "countdown")
            Helpers.equal(game.player.ship.x, x)
            Helpers.equal(game.player.ship.y, y)
            Helpers.equal(game.player.progress:getElapsedTime(), 0, "the timers do not run")

            for _ = 1, math.floor(0.5 / DT) do
                game:update(DT)
            end
            Helpers.equal(game.phase, "racing")
        end,
    },
    {
        name = "everybody finishes on every track, with the right number of laps",
        run = function()
            for trackIndex, track in ipairs(Tracks) do
                local game = newGame(trackIndex, 3)
                runUntilAllFinished(game, 600)
                for _, racer in ipairs(game.racers) do
                    Helpers.truthy(racer.progress.isFinished, track.name .. ": " .. racer.name .. " finished")
                    Helpers.equal(#racer.progress.lapTimes, track.laps, track.name .. ": laps of " .. racer.name)
                end
                Helpers.equal(game.phase, "finished")
            end
        end,
    },
    {
        name = "at the end the standings are ordered by total time",
        run = function()
            local game = newGame(2, 7)
            runUntilAllFinished(game, 600)
            local standings = game.standings
            Helpers.equal(#standings, 8)
            for position = 2, #standings do
                local before = standings[position - 1].progress:getTotalTime()
                local after = standings[position].progress:getTotalTime()
                Helpers.truthy(before <= after, "position " .. position .. " is not slower than the one behind")
            end
        end,
    },
    {
        name = "the same race always gives the same result",
        run = function()
            local first = newGame(1, 3)
            local second = newGame(1, 3)
            runUntilAllFinished(first, 600)
            runUntilAllFinished(second, 600)
            for index, racer in ipairs(first.racers) do
                Helpers.equal(racer.progress:getTotalTime(), second.racers[index].progress:getTotalTime(), racer.name)
            end
        end,
    },
    {
        name = "a respawn adds the penalty to the player's time",
        run = function()
            local game = newGame(1, 0)
            for _ = 1, math.floor((Race.COUNTDOWN_SECONDS + 0.1) / DT) do
                game:update(DT)
            end
            local before = game.player.progress:getElapsedTime()
            game.player.ship:respawn() -- The same thing the "R" key does
            game:update(DT)
            local after = game.player.progress:getElapsedTime()
            Helpers.near(after - before, DT + Race.RESPAWN_PENALTY_SECONDS, 1e-6)
        end,
    },
    {
        name = "in the default races nobody runs out of fuel, rivals included",
        run = function()
            for trackIndex, track in ipairs(Tracks) do
                local game = newGame(trackIndex, 7)
                runUntilAllFinished(game, 600)
                for _, racer in ipairs(game.racers) do
                    Helpers.falsy(racer.ship.hasRunDry, track.name .. ": " .. racer.name .. " ran out of fuel")
                end
            end
        end,
    },
    {
        name = "the chosen rocket is fitted to the player and every driver gets the rocket of its data",
        run = function()
            local game = Game.new({ track = Tracks[1], rivalCount = 3, playerRocket = "sprint", playerController = AIController.new(0.9) })
            Helpers.equal(game.player.ship.rocket.id, "sprint")
            local default = Game.new({ track = Tracks[1], rivalCount = 0, playerController = AIController.new(0.9) })
            Helpers.equal(default.player.ship.rocket.id, "balanced")
            for index = 2, #game.racers do
                Helpers.equal(game.racers[index].ship.rocket.id, require("src.data.drivers")[index - 1].rocket)
            end
            local ok = pcall(Game.new, { track = Tracks[1], rivalCount = 0, playerRocket = "nothing", playerController = AIController.new(0.9) })
            Helpers.falsy(ok, "an unknown rocket is an error")
        end,
    },
    {
        name = "an official race with rivals: everybody finishes with 1 to 3 stops and nobody runs dry",
        run = function()
            for trackIndex, track in ipairs(Tracks) do
                local game = Game.new({ track = track, laps = Race.officialLaps(track), rivalCount = 7, playerController = AIController.new(0.9) })
                runUntilAllFinished(game, 900)
                for _, racer in ipairs(game.racers) do
                    local label = track.name .. ": " .. racer.name
                    Helpers.truthy(racer.progress.isFinished, label .. " finished")
                    Helpers.equal(#racer.progress.lapTimes, Race.officialLaps(track), label .. " laps")
                    Helpers.truthy(racer.pitStop.stops >= 1 and racer.pitStop.stops <= 3, label .. " stopped " .. racer.pitStop.stops .. " times")
                    Helpers.falsy(racer.ship.hasRunDry, label .. " ran out of fuel")
                end
            end
        end,
    },
    {
        name = "the respawn puts the ship at the last checkpoint reached, facing the next one, with the penalty of 3 seconds",
        run = function()
            local track = Tracks[1]
            local controller = { commands = Commands.new(), respawn = false }
            function controller:decide()
                local commands = Commands.clear(self.commands)
                commands.respawn = self.respawn
                self.respawn = false
                return commands
            end
            local game = Game.new({ track = track, rivalCount = 0, playerController = controller })
            for _ = 1, math.floor((Race.COUNTDOWN_SECONDS + 0.1) / DT) do
                game:update(DT)
            end
            local racer = game.player
            local ship, progress = racer.ship, racer.progress

            -- Before the first checkpoint: back to the grid
            ship.x, ship.y = 1500, 900
            ship.velocity.x = 200
            controller.respawn = true
            game:update(DT)
            Helpers.equal(ship.x, ship.spawnX)
            Helpers.equal(ship.y, ship.spawnY)

            -- After the first checkpoint: back to it, facing the second
            progress.currentCheckpointIndex = 2
            ship.x, ship.y = 1500, 900
            ship.velocity.x = 200
            local before = progress:getElapsedTime()
            controller.respawn = true
            game:update(DT)
            local first, second = track.checkpoints[1], track.checkpoints[2]
            Helpers.equal(ship.x, first.x)
            Helpers.equal(ship.y, first.y)
            Helpers.near(ship.rotation, math.atan2(second.x - first.x, -(second.y - first.y)), 1e-9)
            Helpers.equal(ship:getSpeed(), 0)
            Helpers.near(progress:getElapsedTime() - before, DT + Race.RESPAWN_PENALTY_SECONDS, 1e-6)
            Helpers.equal(Race.RESPAWN_PENALTY_SECONDS, 3)
        end,
    },
    {
        name = "using the respawn on purpose never pays: the penalty costs more than the distance it can save",
        run = function()
            -- The most that a respawn can save is to skip going back to the target from far away. In the arena the
            -- farthest point from a checkpoint is its diagonal: even there, flying it takes less than the penalty plus
            -- the start from standstill.
            local Arena = require("src.config.arena")
            local diagonal = math.sqrt(Arena.WIDTH ^ 2 + Arena.HEIGHT ^ 2)
            local ship = require("src.sim.ship").new(0, 0, 0)
            local cruise = ship.maxSpeed * 0.9
            local flyingTime = diagonal / cruise
            Helpers.truthy(flyingTime > Race.RESPAWN_PENALTY_SECONDS, "the longest flight takes " .. flyingTime .. " s")
            -- On a leg of the tracks (the normal case) the respawn always loses time
            for _, track in ipairs(Tracks) do
                for index, checkpoint in ipairs(track.checkpoints) do
                    local following = track.checkpoints[index % #track.checkpoints + 1]
                    local leg = math.sqrt((following.x - checkpoint.x) ^ 2 + (following.y - checkpoint.y) ^ 2)
                    Helpers.truthy(leg / cruise < flyingTime, track.name .. ": a leg is shorter than the arena")
                end
            end
        end,
    },
    {
        name = "the boost bar recharges by itself during a race",
        run = function()
            -- A driver that does nothing, so that nobody uses the boost
            local idle = { decide = function() return Commands.new() end }
            local game = Game.new({ track = Tracks[1], rivalCount = 0, playerController = idle })
            for _ = 1, math.floor((Race.COUNTDOWN_SECONDS + 0.1) / DT) do
                game:update(DT)
            end
            local ship = game.player.ship
            Helpers.equal(ship.boostEnergy, ship.boostCapacity, "a full bar at the start")
            ship.boostEnergy = 10
            for _ = 1, math.floor(5 / DT) do
                game:update(DT)
            end
            Helpers.near(ship.boostEnergy, 10 + 5 * ship.boostRecharge, 1)
        end,
    },
    {
        name = "a plan becomes a strategy with the stops spread evenly and the changes of rocket",
        run = function()
            local strategy = Plan.strategy({ "sprint", "sprint", "cruiser", fill = 0.6 }, 9)
            Helpers.equal(strategy.rocket, "sprint")
            Helpers.truthy(strategy.boost)
            Helpers.equal(#strategy.stops, 2)
            Helpers.equal(strategy.stops[1].lap, 4)
            Helpers.equal(strategy.stops[2].lap, 7)
            Helpers.equal(strategy.stops[1].rocket, nil)
            Helpers.equal(strategy.stops[2].rocket, "cruiser")
            Helpers.equal(strategy.stops[2].fuel, 0.6)
        end,
    },
    {
        name = "every track has a valid and varied plan for every driver",
        run = function()
            for _, track in ipairs(Tracks) do
                Helpers.equal(#track.rivalPlans, #Drivers, track.name)
                local rockets, stops, changes = {}, {}, 0
                for _, plan in ipairs(track.rivalPlans) do
                    Helpers.truthy(#plan >= 2 and #plan <= 4, track.name .. ": 1 to 3 stops")
                    local changed = false
                    for index, id in ipairs(plan) do
                        Helpers.truthy(Rockets.find(id), track.name .. ": unknown rocket " .. tostring(id))
                        changed = changed or (index > 1 and id ~= plan[index - 1])
                    end
                    rockets[plan[1]], stops[#plan - 1] = true, true
                    changes = changes + (changed and 1 or 0)
                end
                Helpers.truthy(rockets.sprint or rockets.cruiser, track.name .. ": more than one rocket")
                Helpers.truthy(stops[2] and stops[3], track.name .. ": different numbers of stops")
                Helpers.truthy(changes >= 2, track.name .. ": some change rocket")
            end
        end,
    },
    {
        name = "the rivals follow their plan in the official race only",
        run = function()
            for trackIndex, track in ipairs(Tracks) do
                local idle = { decide = function() return Commands.new() end }
                local function rockets(laps)
                    local game = Game.new({ track = track, laps = laps, rivalCount = #Drivers, playerController = idle })
                    local list = {}
                    for _, racer in ipairs(game.racers) do
                        if racer ~= game.player then
                            list[#list + 1] = racer.ship.rocket.id
                        end
                    end
                    return list
                end
                local official, short = rockets(Race.officialLaps(track)), rockets(track.laps)
                for index, driver in ipairs(Drivers) do
                    Helpers.equal(official[index], track.rivalPlans[index][1], trackIndex .. ": " .. driver.name)
                    Helpers.equal(short[index], driver.rocket, trackIndex .. ": " .. driver.name)
                end
            end
        end,
    },
    {
        name = "a racing line has an entry for every checkpoint of its track",
        run = function()
            for _, track in ipairs(Tracks) do
                Helpers.equal(#track.racingLine, #track.checkpoints, track.name)
            end
        end,
    },
}
