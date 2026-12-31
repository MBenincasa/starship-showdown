local Helpers = require("tests.helpers")
local PitStop = require("src.sim.pit_stop")
local Pit = require("src.config.pit")
local Ship = require("src.sim.ship")
local Rockets = require("src.data.rockets")
local Commands = require("src.controllers.commands")
local Game = require("src.sim.game")
local AIController = require("src.controllers.ai")
local Tracks = require("src.data.tracks")
local Race = require("src.config.race")
local Arena = require("src.config.arena")

local DT = 1 / 60
local zone = { x = 100, y = 100, width = 200, height = 100 }

local function shipInZone(fuel)
    local ship = Ship.new(200, 150, 0)
    ship.fuel = fuel or ship.tank
    return ship
end

local function plan(fuel, rocketId)
    local commands = Commands.new()
    commands.pitFuel = fuel
    commands.pitRocket = rocketId
    return commands
end

-- Distance from a point to a rectangle (0 if the point is inside it)
local function distanceToRect(x, y, rect)
    local dx = math.max(rect.x - x, 0, x - (rect.x + rect.width))
    local dy = math.max(rect.y - y, 0, y - (rect.y + rect.height))
    return math.sqrt(dx * dx + dy * dy)
end

local function overlap(a, b, margin)
    return a.x < b.x + b.width + margin and b.x < a.x + a.width + margin
        and a.y < b.y + b.height + margin and b.y < a.y + a.height + margin
end

-- A driver that always holds the throttle down, to check that the pit stop holds the ship still
local function throttleDriver()
    return {
        commands = Commands.new(),
        decide = function(self, situation)
            local commands = Commands.clear(self.commands)
            commands.throttle = 100
            commands.pitKey = not situation.isBeingServiced -- Asks for a stop, and never ends it early
            return commands
        end,
    }
end

return {
    {
        name = "the pit zone contains the points inside it, edges included, and nothing if the track has none",
        run = function()
            Helpers.truthy(PitStop.isInside(zone, { x = 200, y = 150 }))
            Helpers.truthy(PitStop.isInside(zone, { x = 100, y = 100 }))
            Helpers.truthy(PitStop.isInside(zone, { x = 300, y = 200 }))
            Helpers.falsy(PitStop.isInside(zone, { x = 99, y = 150 }))
            Helpers.falsy(PitStop.isInside(zone, { x = 200, y = 201 }))
            Helpers.falsy(PitStop.isInside(nil, { x = 200, y = 150 }))
        end,
    },
    {
        name = "a stop starts only for a ship that is almost stopped inside the zone",
        run = function()
            local stop = PitStop.new()
            local moving = shipInZone(20)
            moving.velocity.y = -(Pit.MAX_SPEED + 5)
            Helpers.falsy(stop:tryStart(zone, moving, plan(1)), "too fast")

            local outside = Ship.new(500, 500, 0)
            outside.fuel = 20
            Helpers.falsy(stop:tryStart(zone, outside, plan(1)), "outside the zone")

            local slow = shipInZone(20)
            slow.velocity.y = -(Pit.MAX_SPEED - 5)
            Helpers.truthy(stop:tryStart(zone, slow, plan(1)), "slow enough")
            Helpers.truthy(stop.active)
            Helpers.equal(slow:getSpeed(), 0, "the ship is stopped")
        end,
    },
    {
        name = "there is no stop when there is nothing to do",
        run = function()
            local stop = PitStop.new()
            Helpers.falsy(stop:tryStart(zone, shipInZone(), plan(1)), "full tank, same rocket")
            Helpers.falsy(stop:tryStart(zone, shipInZone(60), plan(0.25)), "plan below the fuel it has")
            Helpers.falsy(stop:tryStart(zone, shipInZone(99.8), plan(1)), "too little fuel to take")
            Helpers.falsy(stop:tryStart(zone, shipInZone(), plan(1, "balanced")), "the rocket it already has")
            Helpers.falsy(stop:tryStart(zone, shipInZone(), plan(1, "nothing")), "an unknown rocket")
            Helpers.falsy(stop.active)
        end,
    },
    {
        name = "a refuel takes the longer of the fixed time and the time to put the fuel in",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone(20)
            stop:tryStart(zone, ship, plan(1))
            Helpers.near(stop.duration, math.max(Pit.FIXED_SECONDS, 80 / Pit.REFUEL_RATE), 1e-9)

            local half = PitStop.new()
            local other = shipInZone(10)
            half:tryStart(zone, other, plan(0.5))
            Helpers.near(half.duration, math.max(Pit.FIXED_SECONDS, 40 / Pit.REFUEL_RATE), 1e-9, "fill up to 50%")
        end,
    },
    {
        name = "the tank fills up while the ship is held still, and the ship goes on when it is done",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone(20)
            stop:tryStart(zone, ship, plan(1))
            local duration = stop.duration

            ship.velocity.y = -100 -- Whatever happens, the ship is held still during the stop
            Helpers.truthy(stop:update(ship, duration / 2))
            Helpers.equal(ship:getSpeed(), 0)
            Helpers.near(ship.fuel, 20 + (duration / 2) * Pit.REFUEL_RATE, 1e-6, "halfway there: the fuel goes in from the first second")

            Helpers.truthy(stop:update(ship, duration), "the frame in which the stop ends")
            Helpers.equal(ship.fuel, ship.tank)
            Helpers.falsy(stop.active)
            Helpers.equal(stop.stops, 1)
            Helpers.near(stop.totalSeconds, duration, 1e-9)
            Helpers.falsy(stop:update(ship, DT), "nothing going on any more")
        end,
    },
    {
        name = "changing the rocket costs extra time and the new rocket comes at the end of the stop",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone()
            Helpers.truthy(stop:tryStart(zone, ship, plan(1, "cruiser")))
            Helpers.near(stop.duration, Pit.FIXED_SECONDS + Pit.ROCKET_CHANGE_SECONDS, 1e-9, "only the change of rocket")

            stop:update(ship, stop.duration / 2)
            Helpers.equal(ship.rocket.id, "balanced", "still the old one")
            stop:update(ship, stop.duration)
            Helpers.equal(ship.rocket.id, "cruiser")
            Helpers.equal(ship.fuel, ship.tank)
        end,
    },
    {
        name = "fuel and rocket together take as long as the longest of the two, not the sum",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone(50)
            stop:tryStart(zone, ship, plan(1, "sprint"))
            Helpers.near(stop.duration, math.max(Pit.FIXED_SECONDS + Pit.ROCKET_CHANGE_SECONDS, 50 / Pit.REFUEL_RATE), 1e-9)
        end,
    },
    {
        name = "in a race a racer that stops in the pits is held still, refuelled, and then goes on",
        run = function()
            local track = Tracks[1]
            local game = Game.new({ track = track, rivalCount = 0, playerController = throttleDriver() })
            for _ = 1, math.floor((Race.COUNTDOWN_SECONDS + 0.1) / DT) do
                game:update(DT)
            end

            local racer = game.player
            local ship = racer.ship
            ship.x, ship.y = track.pit.x + track.pit.width / 2, track.pit.y + track.pit.height / 2
            ship.velocity.x, ship.velocity.y = 0, 0
            ship.fuel = 10

            local before = racer.progress:getElapsedTime()
            game:update(DT) -- The ship starts to move, is almost stopped and the stop starts
            Helpers.truthy(racer.pitStop.active, "the stop has started")
            local x, y = ship.x, ship.y
            local duration = racer.pitStop.duration

            local frames = 0
            while racer.pitStop.active and frames < 60 * 30 do
                game:update(DT)
                frames = frames + 1
                if racer.pitStop.active then
                    Helpers.equal(ship.x, x, "held still")
                    Helpers.equal(ship.y, y, "held still")
                end
            end
            Helpers.near(frames * DT, duration, 0.1, "the stop lasts as long as announced")
            Helpers.equal(ship.fuel, ship.tank)
            Helpers.equal(racer.pitStop.stops, 1)
            Helpers.near(racer.progress:getElapsedTime() - before, duration + DT, 0.1, "the race clock went on during the stop")

            for _ = 1, 60 * 3 do
                game:update(DT)
            end
            Helpers.truthy(math.abs(ship.x - x) + math.abs(ship.y - y) > 20, "the ship is on its way again")
            Helpers.equal(racer.pitStop.stops, 1, "and does not stop again")
        end,
    },
    {
        name = "the pit key ends the stop early: the fuel and the heat stay where they have got to",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone(20)
            ship.heat = 100
            stop:tryStart(zone, ship, plan(1))
            stop:update(ship, 1, plan(1))
            local fuel, heat = ship.fuel, ship.heat

            local leave = plan(1)
            leave.pitKey = true
            stop:update(ship, DT, leave)
            Helpers.falsy(stop.active)
            Helpers.equal(ship.fuel, fuel)
            Helpers.equal(ship.heat, heat)
            Helpers.truthy(ship.fuel < ship.tank and ship.heat > 0, "neither was finished")
            Helpers.equal(stop.stops, 1)
            Helpers.near(stop.totalSeconds, 1, 1e-9, "only the time really spent")
        end,
    },
    {
        name = "a change of rocket cannot be interrupted with the pit key",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone(20)
            stop:tryStart(zone, ship, plan(1, "cruiser"))
            local leave = plan(1, "cruiser")
            leave.pitKey = true
            stop:update(ship, 1, leave)
            Helpers.truthy(stop.active)
            Helpers.falsy(stop:canLeave())
            stop:update(ship, 100, leave)
            Helpers.falsy(stop.active)
            Helpers.equal(ship.rocket.id, "cruiser")
        end,
    },
    {
        name = "in a race the stop starts only when the pit key is pressed",
        run = function()
            local pressed = false
            local driver = { commands = Commands.new() }
            driver.decide = function(self)
                local commands = Commands.clear(self.commands)
                commands.pitKey = pressed
                return commands
            end
            local track = Tracks[1]
            local game = Game.new({ track = track, rivalCount = 0, playerController = driver })
            for _ = 1, math.floor((Race.COUNTDOWN_SECONDS + 0.1) / DT) do
                game:update(DT)
            end

            local racer = game.player
            racer.ship.x, racer.ship.y = track.pit.x + track.pit.width / 2, track.pit.y + track.pit.height / 2
            racer.ship.fuel = 10
            for _ = 1, 60 do
                game:update(DT)
            end
            Helpers.falsy(racer.pitStop.active, "stopped in the zone, but nobody asked")

            pressed = true
            game:update(DT)
            Helpers.truthy(racer.pitStop.active)
            pressed = false
            game:update(DT)

            pressed = true
            game:update(DT)
            Helpers.falsy(racer.pitStop.active, "the second press ends it")
            Helpers.truthy(racer.ship.fuel < racer.ship.tank)
        end,
    },
    {
        name = "the hint of the pit zone says what to do",
        run = function()
            local Hud = require("src.views.hud")
            local ship = shipInZone(20)
            local racer = { ship = ship, pitStop = PitStop.new(), progress = {}, commands = plan(1) }
            Helpers.equal(Hud.getPitHint(racer, zone), "PIT - press Q to start the stop")
            ship.velocity.y = -(Pit.MAX_SPEED + 5)
            Helpers.equal(Hud.getPitHint(racer, zone), "PIT - slow down to stop")
            ship.velocity.y, ship.fuel = 0, ship.tank
            Helpers.equal(Hud.getPitHint(racer, zone), "PIT - nothing to do")
            ship.x = 0
            Helpers.equal(Hud.getPitHint(racer, zone), nil, "outside the zone")
        end,
    },
    {
        name = "the drivers of the default races never stop in the pits",
        run = function()
            for trackIndex, track in ipairs(Tracks) do
                local game = Game.new({ track = track, rivalCount = 7, playerController = AIController.new(0.9) })
                local elapsed = 0
                while not game.player.progress.isFinished and elapsed < 300 do
                    game:update(DT)
                    elapsed = elapsed + DT
                end
                for _, racer in ipairs(game.racers) do
                    Helpers.equal(racer.pitStop.stops, 0, track.name .. ": " .. racer.name)
                end
            end
        end,
    },
    {
        name = "every track has a pit zone on free ground: inside the arena, away from obstacles, checkpoints and the grid",
        run = function()
            for _, track in ipairs(Tracks) do
                local pit = track.pit
                Helpers.truthy(pit, track.name .. " has a pit")
                Helpers.truthy(math.max(pit.width, pit.height) >= 300 and math.min(pit.width, pit.height) >= 100,
                    track.name .. ": long enough to slow down and stop in")
                Helpers.truthy(pit.x >= 40 and pit.y >= 40 and pit.x + pit.width <= Arena.WIDTH - 40 and pit.y + pit.height <= Arena.HEIGHT - 40,
                    track.name .. ": inside the arena")
                for index, obstacle in ipairs(track.obstacles or {}) do
                    Helpers.falsy(overlap(pit, obstacle, 20), track.name .. ": too close to obstacle " .. index)
                end
                for index, checkpoint in ipairs(track.checkpoints) do
                    Helpers.truthy(distanceToRect(checkpoint.x, checkpoint.y, pit) > 30 + 40, track.name .. ": too close to checkpoint " .. index)
                end

                local game = Game.new({ track = track, rivalCount = 7, playerController = AIController.new(0.9) })
                for _, racer in ipairs(game.racers) do
                    Helpers.truthy(distanceToRect(racer.ship.x, racer.ship.y, pit) > 30, track.name .. ": " .. racer.name .. " starts on the pit")
                end
            end
        end,
    },
    {
        name = "the pit zone of every track is on the racing line: a ship goes through it on a flying lap",
        run = function()
            for _, track in ipairs(Tracks) do
                local game = Game.new({ track = track, rivalCount = 0, playerController = AIController.new(1) })
                local distance, frames = {}, 0
                while not game.player.progress.isFinished and frames < 60 * 200 do
                    game:update(DT)
                    frames = frames + 1
                    local ship = game.player.ship
                    if PitStop.isInside(track.pit, ship) then
                        local lap = game.player.progress.lap
                        distance[lap] = (distance[lap] or 0) + ship:getSpeed() * DT
                    end
                end
                -- The second lap: the first one starts from the grid. Later the AI may take another route (on Classic it
                -- sometimes passes on the other side of the middle obstacle)
                -- Going through means covering at least the short side of the zone inside it, give or take one step of the
                -- simulation (a few px): the distance is added up frame by frame
                local across = math.min(track.pit.width, track.pit.height) - 5
                Helpers.truthy((distance[2] or 0) >= across, track.name .. ": " .. (distance[2] or 0))
            end
        end,
    },
    {
        name = "after a change of rocket the boost bar is full to the size of the new engine",
        run = function()
            local zone = { x = 100, y = 100, width = 200, height = 200 }
            for _, id in ipairs({ "cruiser", "sprint" }) do
                local ship = require("src.sim.ship").new(200, 200, 0)
                ship.boostEnergy = 0
                local stop = PitStop.new()
                local commands = require("src.controllers.commands").new()
                commands.pitFuel, commands.pitRocket = 1, id
                Helpers.truthy(stop:tryStart(zone, ship, commands))
                stop:update(ship, 100)
                Helpers.equal(ship.rocket.id, id)
                Helpers.equal(ship.boostEnergy, ship.boostCapacity, id)
            end
        end,
    },
    {
        name = "a stop in the pits fills the boost bar quickly",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone(20)
            ship.boostEnergy = 0
            stop:tryStart(zone, ship, plan(1))
            stop:update(ship, 1)
            Helpers.near(ship.boostEnergy, Pit.BOOST_RECHARGE_RATE * 1, 1e-9)
            stop:update(ship, 100)
            Helpers.equal(ship.boostEnergy, ship.boostCapacity)
        end,
    },
    {
        name = "a hot engine is worth a stop for cooling alone, and a cool one is not",
        run = function()
            local stop = PitStop.new()
            Helpers.falsy(stop:tryStart(zone, shipInZone(), plan(1)), "cold engine, full tank")
            local hot = shipInZone()
            hot.heat = 80
            Helpers.truthy(stop:tryStart(zone, hot, plan(1)))
            Helpers.near(stop.duration, Pit.FIXED_SECONDS + 80 / Pit.COOL_RATE, 1e-9, "no refuelling, only cooling")
            Helpers.equal(stop.fuelToAdd, 0)
        end,
    },
    {
        name = "cooling and refuelling go on at the same time, and the stop lasts as long as the longer one",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone(20)
            ship.heat = 100
            stop:tryStart(zone, ship, plan(1))
            local cooling = Pit.FIXED_SECONDS + 100 / Pit.COOL_RATE
            Helpers.near(stop.engineDuration, cooling, 1e-9)
            Helpers.near(stop.refuelDuration, 80 / Pit.REFUEL_RATE, 1e-9)
            Helpers.near(stop.duration, math.max(cooling, 80 / Pit.REFUEL_RATE), 1e-9)

            stop:update(ship, 1)
            Helpers.near(ship.heat, 100 * (1 - 1 / cooling), 1e-6, "the heat goes down from the first second")
            Helpers.near(ship.fuel, 20 + Pit.REFUEL_RATE, 1e-6, "and so does the fuel fill up")

            stop:update(ship, 100)
            Helpers.equal(ship.heat, 0)
            Helpers.equal(ship.fuel, ship.tank)
            Helpers.falsy(stop.active)
        end,
    },
    {
        name = "when the cooling is the longer service, the fuel is full before the stop ends and the ship still waits",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone(90)
            ship.heat = 100
            stop:tryStart(zone, ship, plan(1))
            Helpers.truthy(stop.engineDuration > stop.refuelDuration)
            stop:update(ship, stop.refuelDuration + 0.1)
            Helpers.equal(ship.fuel, ship.tank, "full already")
            Helpers.truthy(stop.active, "but the engine is not cool yet")
            Helpers.truthy(ship.heat > 0)
        end,
    },
    {
        name = "with a change of rocket the old engine is not cooled: the stop does not depend on its heat",
        run = function()
            local cold, hot = PitStop.new(), PitStop.new()
            local coldShip, hotShip = shipInZone(), shipInZone()
            hotShip.heat = 100
            cold:tryStart(zone, coldShip, plan(1, "cruiser"))
            hot:tryStart(zone, hotShip, plan(1, "cruiser"))
            Helpers.near(hot.duration, cold.duration, 1e-9, "a hot engine does not make the change longer")
            hot:update(hotShip, hot.duration / 2)
            Helpers.equal(hotShip.heat, 100, "the old engine is not cooled while it is being replaced")
            hot:update(hotShip, hot.duration)
            Helpers.equal(hotShip.heat, 0, "the new engine is cold")
            Helpers.near(hot.engineDuration, Pit.FIXED_SECONDS + Pit.ROCKET_CHANGE_SECONDS, 1e-9)
        end,
    },
    {
        name = "a change of rocket asked after the stop has started stops the cooling and takes a single stop",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone(90)
            ship.heat = 100
            stop:tryStart(zone, ship, plan(1))
            stop:update(ship, 0.5, plan(1))
            local heat = ship.heat

            stop:update(ship, DT, plan(1, "cruiser"))
            Helpers.equal(ship.heat, heat, "the old engine is not cooled any more")
            Helpers.near(stop.duration, Pit.FIXED_SECONDS + Pit.ROCKET_CHANGE_SECONDS, 1e-9, "as if asked from the start")

            stop:update(ship, 100, plan(1, "cruiser"))
            Helpers.equal(ship.rocket.id, "cruiser")
            Helpers.equal(ship.heat, 0)
            Helpers.equal(ship.fuel, ship.tank)
            Helpers.equal(stop.stops, 1)
        end,
    },
    {
        name = "a change of rocket asked late in the stop still takes the whole time of the change",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone(0)
            stop:tryStart(zone, ship, plan(1))
            stop:update(ship, 4, plan(1))
            stop:update(ship, DT, plan(1, "cruiser"))
            Helpers.near(stop.duration, 4 + Pit.ROCKET_CHANGE_SECONDS, 1e-9)
        end,
    },
    {
        name = "giving up the change of rocket during the stop cools the engine instead",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone()
            ship.heat = 100
            stop:tryStart(zone, ship, plan(1, "cruiser"))
            stop:update(ship, 1, plan(1, "cruiser"))
            stop:update(ship, 1, plan(1))
            Helpers.truthy(ship.heat < 100, "the engine is being cooled")
            Helpers.truthy(ship.heat > 0, "but not at once")
            stop:update(ship, 100, plan(1))
            Helpers.equal(ship.heat, 0)
            Helpers.equal(ship.rocket.id, "balanced")
        end,
    },
    {
        name = "in a race the rocket can be chosen while the ship is already being serviced",
        run = function()
            local driver = throttleDriver()
            local rocketId = nil
            local decide = driver.decide
            local game
            driver.decide = function(self, situation)
                local commands = decide(self, situation)
                commands.pitRocket = rocketId
                -- After the first stop it lets go of the key, or it could start another one while it pulls away
                commands.pitKey = commands.pitKey and game.player.pitStop.stops == 0
                return commands
            end
            local track = Tracks[1]
            game = Game.new({ track = track, rivalCount = 0, playerController = driver })
            for _ = 1, math.floor((Race.COUNTDOWN_SECONDS + 0.1) / DT) do
                game:update(DT)
            end

            local racer = game.player
            local ship = racer.ship
            ship.x, ship.y = track.pit.x + track.pit.width / 2, track.pit.y + track.pit.height / 2
            ship.velocity.x, ship.velocity.y = 0, 0
            ship.heat = 100
            game:update(DT)
            Helpers.truthy(racer.pitStop.active, "the stop has started")

            rocketId = "cruiser"
            for _ = 1, 60 * 10 do
                game:update(DT)
            end
            Helpers.equal(ship.rocket.id, "cruiser")
            Helpers.equal(racer.pitStop.stops, 1, "one stop, not a second one for the change")
        end,
    },
    {
        name = "with a change of rocket the refuelling goes on during the change",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone(20)
            stop:tryStart(zone, ship, plan(1, "cruiser"))
            stop:update(ship, 1)
            Helpers.near(ship.fuel, 20 + Pit.REFUEL_RATE, 1e-6, "fuel is filling up in the first second")
            Helpers.equal(ship.rocket.id, "balanced", "the new rocket comes at the end")
            stop:update(ship, 100)
            Helpers.equal(ship.rocket.id, "cruiser")
            Helpers.equal(ship.fuel, ship.tank)
        end,
    },
    {
        name = "changing the rocket takes much longer than cooling and brings the heat to zero",
        run = function()
            local cooling, changing = PitStop.new(), PitStop.new()
            local hotShip, otherShip = shipInZone(), shipInZone()
            hotShip.heat, otherShip.heat = 100, 100
            cooling:tryStart(zone, hotShip, plan(1))
            changing:tryStart(zone, otherShip, plan(1, "cruiser"))
            Helpers.truthy(changing.duration > cooling.duration, "the change takes longer")
            Helpers.equal(cooling.engineDuration, Pit.FIXED_SECONDS + 100 / Pit.COOL_RATE, "cooling: the fixed time plus the heat")
            changing:update(otherShip, changing.duration)
            Helpers.equal(otherShip.heat, 0)
            Helpers.equal(otherShip.rocket.id, "cruiser")
        end,
    },
    {
        -- Longer than a usual stop, but little enough to be worth choosing (decided by the author)
        name = "a change of rocket takes longer than filling 60% of the tank, by no more than 2 seconds",
        run = function()
            local refuel, change = PitStop.new(), PitStop.new()
            refuel:tryStart(zone, shipInZone(40), plan(1))
            change:tryStart(zone, shipInZone(40), plan(1, "cruiser"))
            local extra = change.duration - refuel.duration
            Helpers.truthy(extra > 0 and extra <= 2, "extra seconds: " .. extra)
        end,
    },
    {
        name = "refuelling makes the ship heavier again",
        run = function()
            local stop = PitStop.new()
            local ship = shipInZone(10)
            local light = ship:getWeightFactor()
            stop:tryStart(zone, ship, plan(1))
            stop:update(ship, 100)
            Helpers.truthy(ship:getWeightFactor() < light)
            Helpers.near(ship:getWeightFactor(), 1 / (1 + ship.fuelMass), 1e-9)
        end,
    },
}