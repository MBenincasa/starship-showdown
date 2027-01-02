-- The estimate of how many laps the fuel lasts, shown to the player
local Helpers = require("tests.helpers")
local Game = require("src.sim.game")
local AIController = require("src.controllers.ai")
local Progress = require("src.sim.progress")
local RaceLog = require("src.sim.race_log")
local Rockets = require("src.data.rockets")
local Race = require("src.config.race")
local Hud = require("src.views.hud")

-- A race log with the given fuel burnt in every lap, for a rocket that burns 1
local function logOf(...)
    local log = RaceLog.new()
    for _, burnt in ipairs({ ... }) do
        log.laps[#log.laps + 1] = { burnt = burnt }
    end
    return log
end

return {
    {
        name = "before the first lap there is no estimate of the fuel of a lap",
        run = function()
            Helpers.equal(logOf():getFuelPerLap(Rockets.find("balanced")), nil)
        end,
    },
    {
        name = "the fuel of a lap is the average of the last ones, without the first from the grid",
        run = function()
            local balanced = Rockets.find("balanced")
            Helpers.near(logOf(12):getFuelPerLap(balanced), 12, 1e-9) -- The first one is all there is
            Helpers.near(logOf(12, 20):getFuelPerLap(balanced), 20, 1e-9)
            Helpers.near(logOf(12, 40, 20, 22, 24):getFuelPerLap(balanced), 22, 1e-9) -- Only the last three
        end,
    },
    {
        name = "the fuel of a lap follows the rocket: the one that burns more has fewer laps in the tank",
        run = function()
            local sprint = Rockets.find("sprint")
            Helpers.near(logOf(10, 20):getFuelPerLap(sprint), 20 * sprint.fuelUse, 1e-9)
        end,
    },
    {
        name = "the laps left count the part of the lap in progress",
        run = function()
            local progress = Progress.new({ {}, {}, {}, {} }, 5)
            Helpers.near(progress:getLapsLeft(), 5, 1e-9)
            progress.lap, progress.currentCheckpointIndex = 4, 3 -- Half of lap 4 done
            Helpers.near(progress:getLapsLeft(), 1.5, 1e-9)
        end,
    },
    {
        name = "what is measured in a race matches the fuel taken from the tank, stops included",
        run = function()
            local Tracks = require("src.data.tracks")
            local track = Tracks[1]
            local laps = Race.officialLaps(track)
            local strategy = { rocket = "balanced", stops = { { lap = 6, fuel = 1, rocket = "sprint" }, { lap = 11, fuel = 1 } } }
            local driver = AIController.new(1, strategy)
            local game = Game.new({ track = track, laps = laps, rivalCount = 0, playerController = driver })
            local player = game.player
            local taken, last = 0, player.ship.fuel
            for _ = 1, 60 * 300 do
                game:update(1 / 60)
                local burnt = last - player.ship.fuel
                if burnt > 0 then
                    taken = taken + burnt / player.ship.rocket.fuelUse
                end
                last = player.ship.fuel
                if player.progress.isFinished then
                    break
                end
            end
            local measured = 0
            for _, lap in ipairs(player.log.laps) do
                measured = measured + lap.burnt
            end
            Helpers.equal(#player.log.stops, 2)
            Helpers.near(measured, taken, 0.5)
        end,
    },
    {
        name = "the HUD says how many laps the tank lasts and how many the planned fill would last",
        run = function()
            local ship = { fuel = 30, tank = 100, rocket = Rockets.find("balanced") }
            local progress = Progress.new({ {}, {} }, 10)
            local racer = { ship = ship, progress = progress, log = logOf(), commands = { pitFuel = 0.5 } }
            local range = Hud.getFuelRange(racer)
            Helpers.equal(range.tank, "-", "nothing measured yet")

            racer.log = logOf(10, 10)
            range = Hud.getFuelRange(racer)
            Helpers.equal(range.tank, "3.0 of 10.0 laps")
            Helpers.equal(range.fill, "50% = 5.0 laps")
            Helpers.falsy(range.fillIsEnough)

            racer.commands = { pitFuel = 0.25 } -- Less than what is in the tank: the stop takes nothing away
            Helpers.equal(Hud.getFuelRange(racer).fill, "25% = 3.0 laps")

            racer.commands = { pitFuel = 1, pitRocket = "sprint" } -- The planned rocket burns more
            local sprintLaps = 100 / (10 * Rockets.find("sprint").fuelUse)
            Helpers.equal(Hud.getFuelRange(racer).fill, string.format("100%% = %.1f laps", sprintLaps))

            progress.lap = 8 -- Three laps left: the tank is just enough
            racer.commands = { pitFuel = 0.5 }
            range = Hud.getFuelRange(racer)
            Helpers.truthy(range.tankIsEnough)
            Helpers.truthy(range.fillIsEnough)
        end,
    },
}
