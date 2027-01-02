local Helpers = require("tests.helpers")
local AIController = require("src.controllers.ai")
local Progress = require("src.sim.progress")
local Checkpoint = require("src.sim.checkpoint")
local Ship = require("src.sim.ship")
local AI = require("src.config.ai")
local Game = require("src.sim.game")
local Commands = require("src.controllers.commands")
local Race = require("src.config.race")

-- Gives the ship of a situation a rocket with the given grip (a copy: the one of the game is not touched)
local function setGrip(scene, grip)
    local rocket = {}
    for stat, value in pairs(scene.ship.rocket) do
        rocket[stat] = value
    end
    rocket.grip = grip
    scene.ship.grip, scene.ship.rocket = grip, rocket
end

-- The situation seen by an AI whose ship is at (x, y) facing up, with the given checkpoints and obstacles
local function situation(x, y, checkpointPositions, obstacles)
    local checkpoints = {}
    for index, position in ipairs(checkpointPositions) do
        checkpoints[index] = Checkpoint.new(position[1], position[2], index)
    end
    local ship = Ship.new(x, y, 0)
    local scene = {
        ship = ship,
        progress = Progress.new(checkpoints, 3),
        checkpoints = checkpoints,
        obstacles = obstacles or {},
        racers = {},
        dt = 1 / 60,
    }
    setGrip(scene, AI.SWITCH_GRIP) -- The distances the tests turn at do not depend on the tuning of the rockets
    return scene
end

-- Runs the official race with the rivals alone, until they have finished, and returns the times one of them has got
-- close to a checkpoint and gone away without going through it, and the times one has not finished
local function raceMisses(track)
    local idle = { decide = function() return Commands.new() end }
    local game = Game.new({ track = track, laps = Race.officialLaps(track), rivalCount = 7, playerController = idle })
    local nearest, misses = {}, 0
    for _ = 1, 60 * 320 do
        game:update(1 / 60)
        local racing = 0
        for index = 2, #game.racers do
            local racer = game.racers[index]
            local progress, ship = racer.progress, racer.ship
            if not progress.isFinished then
                racing = racing + 1
                local key = progress.lap * 100 + progress.currentCheckpointIndex
                local seen = nearest[index]
                if not seen or seen.key ~= key then
                    seen = { key = key, distance = math.huge }
                    nearest[index] = seen
                end
                local checkpoint = game.checkpoints[progress.currentCheckpointIndex]
                local distance = math.sqrt((ship.x - checkpoint.x)^2 + (ship.y - checkpoint.y)^2)
                seen.distance = math.min(seen.distance, distance)
                if not seen.missed and seen.distance < 220 and distance > seen.distance + 90 then
                    seen.missed, misses = true, misses + 1
                end
            end
        end
        if racing == 0 then
            return misses, 0
        end
    end
    local unfinished = 0
    for index = 2, #game.racers do
        unfinished = unfinished + (game.racers[index].progress.isFinished and 0 or 1)
    end
    return misses, unfinished
end

return {
    {
        name = "with every rocket the rivals go through every checkpoint of every track",
        run = function()
            for _, track in ipairs(require("src.data.tracks")) do
                local official = track.rivalPlans
                for _, rocket in ipairs({ "official", "sprint", "balanced", "cruiser" }) do
                    if rocket ~= "official" then
                        local plans = {}
                        for index = 1, 7 do
                            plans[index] = { rocket, rocket, rocket, rocket, fill = 0.75 }
                        end
                        track.rivalPlans = plans
                    end
                    local misses, unfinished = raceMisses(track)
                    track.rivalPlans = official
                    local race = track.name .. ", " .. rocket
                    Helpers.equal(misses, 0, race .. ": checkpoints missed")
                    Helpers.equal(unfinished, 0, race .. ": rivals not finished")
                end
            end
        end,
    },
    {
        name = "a ship with more grip turns away from a checkpoint later",
        run = function()
            -- 70 px from the checkpoint, with the next one to the right: within the switch distance only for little grip
            local function steerWith(grip)
                local scene = situation(500, 570, { { 500, 500 }, { 900, 500 } })
                setGrip(scene, grip)
                return AIController.new(1):decide(scene).steer
            end
            Helpers.truthy(steerWith(AI.SWITCH_GRIP) > 0.9, "little grip: it is already turning")
            Helpers.near(steerWith(2 * AI.SWITCH_GRIP), 0, 1e-6) -- Still straight for the checkpoint
        end,
    },
    {
        name = "with the checkpoint straight ahead it accelerates without steering",
        run = function()
            local commands = AIController.new(1):decide(situation(500, 800, { { 500, 100 } }))
            Helpers.near(commands.steer, 0, 1e-6)
            Helpers.equal(commands.throttle, 100)
            Helpers.equal(commands.brake, 0)
        end,
    },
    {
        name = "it steers toward a checkpoint on the right or on the left",
        run = function()
            local right = AIController.new(1):decide(situation(500, 500, { { 900, 500 } }))
            Helpers.truthy(right.steer > 0.9, "right")
            local left = AIController.new(1):decide(situation(500, 500, { { 100, 500 } }))
            Helpers.truthy(left.steer < -0.9, "left")
        end,
    },
    {
        name = "it brakes when it is too fast to slow down before the checkpoint",
        run = function()
            local seen = situation(500, 300, { { 500, 250 } })
            seen.ship.velocity.y = -300
            local commands = AIController.new(1):decide(seen)
            Helpers.equal(commands.brake, 1)
            Helpers.equal(commands.throttle, 0)
        end,
    },
    {
        name = "every rocket has its braking value, and a higher one makes it brake later",
        run = function()
            for _, rocket in ipairs(require("src.data.rockets")) do
                Helpers.truthy(AI.BRAKE_DECEL[rocket.id], rocket.name .. " has no braking value")
            end
            local function brakeWith(value)
                local seen = situation(500, 600, { { 500, 300 } })
                seen.ship.velocity.y = -420 -- Toward the checkpoint, 300 px away
                local values = AI.BRAKE_DECEL
                local saved = values[seen.ship.rocket.id]
                values[seen.ship.rocket.id] = value
                local brake = AIController.new(1):decide(seen).brake
                values[seen.ship.rocket.id] = saved
                return brake
            end
            local early, late = brakeWith(200), brakeWith(600)
            Helpers.equal(early, 1)
            Helpers.equal(late, 0)
        end,
    },
    {
        name = "a less skilled driver uses less throttle and cruises slower",
        run = function()
            local slow = AIController.new(0.5):decide(situation(500, 800, { { 500, 100 } }))
            Helpers.equal(slow.throttle, 50)

            local seen = situation(500, 800, { { 500, 100 } })
            seen.ship.velocity.y = -200 -- Above half of the top speed: it just coasts
            local coasting = AIController.new(0.5):decide(seen)
            Helpers.equal(coasting.throttle, 0)
            Helpers.equal(coasting.brake, 0)
        end,
    },
    {
        name = "with a hot engine it eases off the throttle, but does not lift off",
        run = function()
            local function throttleWithHeat(heat)
                local seen = situation(500, 800, { { 500, 100 } })
                seen.ship.heat = heat
                return AIController.new(1):decide(seen).throttle
            end
            local start = Ship.new(0, 0, 0):getWarningHeat() + AI.HEAT_START
            Helpers.equal(throttleWithHeat(start), 100, "while the engine is cool enough")
            local warm, hot = throttleWithHeat(start + 10), throttleWithHeat(Ship.MAX_HEAT)
            Helpers.truthy(warm < 100 and hot < warm, "the hotter, the less throttle")
            Helpers.truthy(hot > 100 * Ship.new(0, 0, 0).rocket.heatThreshold, "still pushing")
        end,
    },
    {
        name = "with an obstacle in the way it aims at a point around it",
        run = function()
            local blocked = situation(500, 800, { { 500, 100 } }, { { x = 450, y = 400, width = 100, height = 100 } })
            local commands = AIController.new(1):decide(blocked)
            Helpers.truthy(math.abs(commands.steer) > 0.2, "it turns away from the straight line")
            Helpers.truthy(blocked.ship ~= nil)
        end,
    },
    {
        -- A driver that chooses badly between detour points can go round in circles for ever. Here a point moves where
        -- the driver aims, from all over every track, towards every checkpoint and the pits: it must always get there
        name = "following its detour points it gets to every checkpoint and to the pits from anywhere",
        run = function()
            local step = 10 -- px moved between two choices
            local function isInObstacle(x, y, obstacles)
                for _, rect in ipairs(obstacles) do
                    if x > rect.x - 30 and x < rect.x + rect.width + 30 and y > rect.y - 30 and y < rect.y + rect.height + 30 then
                        return true
                    end
                end
                return false
            end
            for _, track in ipairs(require("src.data.tracks")) do
                local goals = { { x = track.pit.x + track.pit.width / 2, y = track.pit.y + track.pit.height / 2 } }
                for _, checkpoint in ipairs(track.checkpoints) do
                    goals[#goals + 1] = checkpoint
                end
                for index, goal in ipairs(goals) do
                    local after = track.checkpoints[index % #track.checkpoints + 1]
                    for startX = 100, 1800, 170 do
                        for startY = 100, 1000, 150 do
                            if not isInObstacle(startX, startY, track.obstacles) then
                                local driver, ship, moves = AIController.new(1), { x = startX, y = startY }, 0
                                ship.getSpeed = function() return 0 end -- It only moves from point to point, with no momentum
                                while moves < 600 and (ship.x - goal.x)^2 + (ship.y - goal.y)^2 > 60^2 do
                                    local x, y = driver:chooseAim(ship, track.obstacles, goal, index, after)
                                    local length = math.max(step, math.sqrt((x - ship.x)^2 + (y - ship.y)^2))
                                    ship.x = ship.x + (x - ship.x) / length * step
                                    ship.y = ship.y + (y - ship.y) / length * step
                                    moves = moves + 1
                                end
                                Helpers.truthy(moves < 600, string.format("%s, goal %d, from %d,%d: it ends at %d,%d",
                                    track.name, index, startX, startY, ship.x, ship.y))
                            end
                        end
                    end
                end
            end
        end,
    },
    {
        name = "around an obstacle it keeps to the side it is already going towards",
        run = function()
            local obstacle = { { x = 460, y = 400, width = 80, height = 80 } }
            local goal = { x = 500, y = 100 }
            for _, side in ipairs({ -1, 1 }) do
                local ship = Ship.new(500, 700, 0)
                ship.velocity.x, ship.velocity.y = 60 * side, -100
                local x, _, isDetour = AIController.new(1):chooseAim(ship, obstacle, goal, 1)
                Helpers.truthy(isDetour, "the obstacle is in the way")
                Helpers.truthy((x - 500) * side > 0, "going to side " .. side .. ", it aims at x = " .. x)
            end
        end,
    },
    {
        name = "with a racing line it aims at its point, and turns to the next one at its distance",
        run = function()
            local seen = situation(500, 800, { { 500, 300 }, { 900, 300 } })
            seen.racingLine = { { x = 400, y = 300, switch = 60, speed = 100 }, { x = 900, y = 300, switch = 60, speed = 100 } }
            Helpers.truthy(AIController.new(1):decide(seen).steer < 0, "toward the point, left of the checkpoint")
            seen.ship.y = 380 -- Closer than 100 px, not than 60
            seen.racingLine[1].switch = 100
            Helpers.truthy(AIController.new(1):decide(seen).steer > 0, "toward the next one")
        end,
    },
    {
        name = "a checkpoint it turned away from without going through it is taken right at its centre",
        run = function()
            local seen = situation(500, 380, { { 500, 300 }, { 900, 300 } })
            seen.racingLine = { { x = 300, y = 300, switch = 100, speed = 100 }, { x = 900, y = 300, switch = 60, speed = 100 } }
            local driver = AIController.new(1)
            Helpers.truthy(driver:decide(seen).steer > 0, "it turns to the next one")
            seen.ship.y = 450 -- It is getting away
            Helpers.near(driver:decide(seen).steer, 0, 1e-6, "straight at the centre, not at the point of the line")
            seen.ship.y = 340 -- Close again, well within the distance it turns at: it does not cut it a second time
            Helpers.near(driver:decide(seen).steer, 0, 1e-6)
        end,
    },
    {
        name = "leaving the grid it goes through the via point of the start, and only then to the first checkpoint",
        run = function()
            local seen = situation(500, 800, { { 500, 200 }, { 900, 200 } })
            seen.startLine = { x = 500, y = 200, switch = 60, speed = 100, via = { x = 300, y = 600, radius = 50 } }
            local driver = AIController.new(1)
            Helpers.truthy(driver:decide(seen).steer < 0, "toward the via point, on the left")
            seen.ship.x, seen.ship.y = 300, 620
            Helpers.truthy(driver:decide(seen).steer > 0, "past it, toward the checkpoint up on the right")
            seen.ship.x, seen.ship.y = 300, 800
            Helpers.truthy(driver:decide(seen).steer > 0, "it does not go back to it")
        end,
    },
    {
        name = "with a strategy it goes to the pits on the planned lap, on the leg of the pit zone, and not before",
        run = function()
            -- The pit zone is on the leg from the first checkpoint to the second
            local seen = situation(500, 300, { { 500, 200 }, { 500, 900 }, { 900, 900 } })
            seen.pit = { x = 440, y = 500, width = 140, height = 120 }
            seen.progress.maxLaps = 15
            seen.ship.fuel = 2 -- Without a strategy it would go at once
            local driver = AIController.new(1, { stops = { { lap = 3, fuel = 0.6, rocket = "sprint" } } })
            local function commandsAt(lap, checkpointIndex)
                seen.progress.lap, seen.progress.currentCheckpointIndex = lap, checkpointIndex
                return driver:decide(seen)
            end
            Helpers.equal(commandsAt(2, 2).pitFuel, 0, "too early")
            Helpers.equal(commandsAt(3, 1).pitFuel, 0, "not on the leg of the pits")
            local commands = commandsAt(3, 2)
            Helpers.equal(commands.pitFuel, 0.6)
            Helpers.equal(commands.pitRocket, "sprint")

            seen.isBeingServiced = true
            Helpers.equal(commandsAt(3, 2).pitRocket, "sprint", "it keeps asking while it is serviced")
            seen.isBeingServiced = false
            Helpers.equal(commandsAt(3, 2).pitFuel, 0, "done: it goes on")
        end,
    },
    {
        name = "the commands table can be reused between decisions",
        run = function()
            local driver = AIController.new(1)
            local first = driver:decide(situation(500, 800, { { 500, 100 } }))
            local second = driver:decide(situation(500, 500, { { 900, 500 } }))
            Helpers.equal(first, second, "the same table is returned and refreshed")
            Helpers.truthy(second.steer > 0.9)
        end,
    },
    {
        name = "with the fuel to finish the race it never goes to the pits",
        run = function()
            local seen = situation(500, 800, { { 500, 100 } })
            seen.pit = { x = 100, y = 800, width = 200, height = 100 }
            seen.progress.maxLaps = 1 -- A short race: the tank is more than enough
            local driver = AIController.new(1)
            local commands = driver:decide(seen)
            Helpers.near(commands.steer, 0, 1e-6, "straight to the checkpoint")
            Helpers.equal(commands.pitFuel, 0, "it asks for nothing at the pits")
        end,
    },
    {
        name = "low on fuel and close to the pits it goes there and asks to be filled up",
        run = function()
            local seen = situation(500, 800, { { 500, 100 } })
            seen.pit = { x = 100, y = 800, width = 200, height = 100 }
            seen.progress.maxLaps = 15
            seen.ship.fuel = 15
            local driver = AIController.new(1)
            driver.fuelPerLap = 30
            local commands = driver:decide(seen)
            Helpers.truthy(commands.steer < -0.5, "it turns toward the pits, on the left (" .. commands.steer .. ")")
            Helpers.truthy(commands.pitFuel > 0.3, "and asks for fuel (" .. commands.pitFuel .. ")")
        end,
    },
    {
        name = "very low on fuel it goes to the pits even if they are far",
        run = function()
            local seen = situation(1500, 200, { { 1500, 100 } })
            seen.pit = { x = 100, y = 800, width = 200, height = 100 }
            seen.progress.maxLaps = 15
            seen.ship.fuel = 4
            local driver = AIController.new(1)
            driver.fuelPerLap = 30
            local commands = driver:decide(seen)
            Helpers.truthy(commands.pitFuel > 0.3 and driver.goingToPit)
        end,
    },
    {
        name = "inside the pit zone it brakes to stop",
        run = function()
            local seen = situation(200, 850, { { 500, 100 } })
            seen.pit = { x = 100, y = 800, width = 200, height = 100 }
            seen.progress.maxLaps = 15
            seen.ship.fuel = 10
            seen.ship.velocity.y = -100
            local driver = AIController.new(1)
            driver.fuelPerLap = 30
            local commands = driver:decide(seen)
            Helpers.equal(commands.brake, 1)
            Helpers.equal(commands.throttle, 0)
        end,
    },
    {
        name = "after being serviced it goes on with the race and does not ask for more",
        run = function()
            local seen = situation(200, 850, { { 500, 100 } })
            seen.pit = { x = 100, y = 800, width = 200, height = 100 }
            seen.progress.maxLaps = 15
            seen.ship.fuel = 10
            local driver = AIController.new(1)
            driver.fuelPerLap = 30
            driver:decide(seen) -- It decides to stop here
            Helpers.truthy(driver.goingToPit)

            for _ = 1, 30 do -- The tank fills up
                seen.ship.fuel = seen.ship.fuel + 2
                driver:decide(seen)
            end
            local commands = driver:decide(seen) -- The fuel is not going up any more
            Helpers.falsy(driver.goingToPit, "the stop is over")
            Helpers.equal(commands.pitFuel, 0)
        end,
    },
    {
        name = "stopped in the pit zone with nothing to take, it gives up after a while",
        run = function()
            local seen = situation(200, 850, { { 500, 100 } })
            seen.pit = { x = 100, y = 800, width = 200, height = 100 }
            seen.progress.maxLaps = 15
            seen.ship.fuel = 10
            local driver = AIController.new(1)
            driver.fuelPerLap = 30
            driver:decide(seen)
            for _ = 1, 60 * 8 do
                driver:decide(seen) -- The ship stays still, nobody services it
            end
            Helpers.falsy(driver.goingToPit)
        end,
    },
    {
        name = "it measures the fuel of a lap from the second lap on, and not on a lap with a stop",
        run = function()
            local seen = situation(500, 800, { { 500, 100 } })
            local driver = AIController.new(1)
            driver:decide(seen) -- Lap 1 starts: full tank
            seen.ship.fuel = 60
            seen.progress.lap = 2
            driver:decide(seen)
            Helpers.equal(driver.fuelPerLap, nil, "the first lap is not measured")
            seen.ship.fuel = 40
            seen.progress.lap = 3
            driver:decide(seen)
            Helpers.near(driver.fuelPerLap, 20, 1e-9, "second lap: 60 -> 40")
            seen.ship.fuel = 90 -- A stop in the pits during lap 3
            driver:decide(seen)
            seen.ship.fuel = 80
            seen.progress.lap = 4
            driver:decide(seen)
            Helpers.near(driver.fuelPerLap, 20, 1e-9, "a lap with a stop does not count")
        end,
    },
    {
        name = "low on fuel it goes to the pits when they are just ahead, not when it has just passed them",
        run = function()
            local track = require("src.data.tracks")[1] -- Classic: the pits are at the start of the leg to checkpoint 2
            local function progressAt(checkpointIndex) -- Lap 5 of 10
                local progress = Progress.new(track.checkpoints, 10)
                progress.lap, progress.currentCheckpointIndex = 5, checkpointIndex
                return progress
            end
            local function goes(x, y, checkpointIndex)
                local controller = AIController.new(1)
                controller.fuelPerLap = 16
                return controller:needsPit({
                    pit = track.pit, checkpoints = track.checkpoints, dt = 1 / 60,
                    ship = { x = x, y = y, fuel = 30, tank = 100, fuelUse = 1.8, rocket = { fuelUse = 1 }, getSpeed = function() return 200 end },
                    progress = progressAt(checkpointIndex),
                })
            end
            Helpers.truthy(goes(710, 380, 2), "the pits are just ahead")
            Helpers.falsy(goes(860, 800, 2), "it has passed them")
            Helpers.falsy(goes(1000, 400, 1), "they are on another leg")
        end,
    },
    {
        name = "it boosts close to the next stop or with a cold engine at the end, not early in a long stint",
        run = function()
            local function boosts(stopLap, heat, strategyBoost)
                local controller = AIController.new(1, { boost = strategyBoost, stops = { { lap = stopLap } } })
                local scene = situation(500, 900, { { 500, 100 } })
                scene.progress = Progress.new(scene.checkpoints, 20)
                scene.ship.heat = heat
                return controller:decide(scene).boost
            end
            Helpers.truthy(boosts(2, 20, true), "two laps before the stop")
            Helpers.falsy(boosts(10, 20, true), "nine laps before the stop")
            Helpers.falsy(boosts(2, AI.BOOST_HEAT_LIMIT, true), "the engine is too hot")
            Helpers.falsy(boosts(2, 20, false), "its strategy does not boost")
        end,
    },
    {
        name = "it counts on laps as long as the last one it has completed",
        run = function()
            local controller = AIController.new(1, { boost = true, stops = { { lap = 4 } } })
            local scene = situation(500, 900, { { 500, 100 } })
            scene.progress.lap = 2
            Helpers.near(controller:secondsToService(scene), 3 * AI.BOOST_LAP_SECONDS, 1e-9) -- Laps 2 and 3, and 4 to the stop
            scene.progress.lapTimes = { { 4, 6 } }
            Helpers.near(controller:secondsToService(scene), 30, 1e-9)
        end,
    },
    {
        name = "without a strategy, as the rivals, it boosts unless the engine cannot take it until the fuel runs out",
        run = function()
            local function boosts(fuel, heat)
                local controller = AIController.new(1)
                controller.fuelPerLap = 25
                local scene = situation(500, 900, { { 500, 100 } })
                scene.progress = Progress.new(scene.checkpoints, 20)
                scene.ship.fuel, scene.ship.heat = fuel, heat
                return controller:decide(scene).boost
            end
            Helpers.truthy(boosts(30, 20), "little fuel: a stop is close")
            Helpers.falsy(boosts(100, 20), "a full tank: a long stint ahead")
            Helpers.falsy(boosts(30, AI.BOOST_HEAT_LIMIT), "the engine is too hot")
        end,
    },
}
