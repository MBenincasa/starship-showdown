-- The notifications under the top bar
local Helpers = require("tests.helpers")
local Game = require("src.sim.game")
local Tracks = require("src.data.tracks")
local Messages = require("src.views.message_view")

-- A racer at the start of a race, away from the pits, and the pit zone
local function newRacer()
    local game = Game.new({ track = Tracks[1], laps = 10, rivalCount = 0 })
    return game.player, game.pit
end

local function textOf(racer, zone)
    local current = Messages.get(racer, zone)
    return current and current.text
end

return {
    {
        name = "at the start there is no message",
        run = function()
            local racer, zone = newRacer()
            Helpers.equal(textOf(racer, zone), nil)
        end,
    },
    {
        name = "a new choice for the pits is notified for a moment",
        run = function()
            local racer, zone = newRacer()
            local commands = { pitFuel = 1 }
            racer.commands = commands
            Helpers.equal(textOf(racer, zone), nil, "the starting choices are not a change")

            commands.pitFuel = 0.75
            Helpers.equal(textOf(racer, zone), "FUEL AT THE STOP: 75%")
            racer.ship.clock = racer.ship.clock + Messages.CHOICE_SECONDS - 0.1
            Helpers.equal(textOf(racer, zone), "FUEL AT THE STOP: 75%")
            racer.ship.clock = racer.ship.clock + 0.2
            Helpers.equal(textOf(racer, zone), nil)

            commands.pitRocket = "sprint"
            Helpers.equal(textOf(racer, zone), "ROCKET AT THE STOP: Sprint")
            commands.pitRocket = nil
            Helpers.equal(textOf(racer, zone), "ROCKET AT THE STOP: keep Balanced")

            racer.log.laps = { { burnt = 10 } } -- With a lap measured the fill is told also in laps
            commands.pitFuel = 1
            local laps = racer.ship.tank / racer.log:getFuelPerLap(racer.ship.rocket)
            Helpers.equal(textOf(racer, zone), string.format("FUEL AT THE STOP: 100%%  -  %.1f laps", laps))
        end,
    },
    {
        name = "low fuel is an alert under a lap and a half, unless that is enough to finish",
        run = function()
            local racer, zone = newRacer()
            racer.log.laps = { { burnt = 10 } }
            local perLap = racer.log:getFuelPerLap(racer.ship.rocket)

            racer.ship.fuel = 1.6 * perLap
            Helpers.equal(textOf(racer, zone), nil)
            racer.ship.fuel = 1.4 * perLap
            Helpers.equal(textOf(racer, zone), "LOW FUEL  -  box this lap")
            Helpers.truthy(Messages.get(racer, zone).isAlert)

            racer.progress.lap = 10 -- Last lap: 1.4 laps are enough
            Helpers.equal(textOf(racer, zone), nil)
            racer.ship.fuel = 0
            Helpers.equal(textOf(racer, zone), "OUT OF FUEL")
        end,
    },
    {
        name = "before a lap is measured low fuel is a fifth of the tank",
        run = function()
            local racer, zone = newRacer()
            racer.ship.fuel = racer.ship.tank * 0.25
            Helpers.equal(textOf(racer, zone), nil)
            racer.ship.fuel = racer.ship.tank * 0.15
            Helpers.equal(textOf(racer, zone), "LOW FUEL  -  box this lap")
        end,
    },
    {
        name = "a hot engine is an alert, after the fuel, and the pit zone comes before both",
        run = function()
            local racer, zone = newRacer()
            racer.ship.heat = racer.ship:getWarningHeat() - 1
            Helpers.equal(textOf(racer, zone), nil)
            racer.ship.heat = racer.ship:getWarningHeat()
            Helpers.equal(textOf(racer, zone), "ENGINE HOT  -  losing thrust")

            racer.ship.fuel = racer.ship.tank * 0.1
            Helpers.equal(textOf(racer, zone), "LOW FUEL  -  box this lap")

            racer.ship.x, racer.ship.y = zone.x + 10, zone.y + 10
            racer.commands = { pitFuel = 1 }
            Helpers.equal(textOf(racer, zone), "PIT - press Q to start the stop")
        end,
    },
}
