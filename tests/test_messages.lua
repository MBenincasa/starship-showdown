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
    local texts = {}
    for index, current in ipairs(Messages.list(racer, zone)) do
        texts[index] = current.text
    end
    return #texts > 0 and table.concat(texts, " | ") or nil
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
            Helpers.truthy(Messages.list(racer, zone)[1].isAlert)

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
        name = "low fuel, the pit zone and a hot engine are all told together, from left to right",
        run = function()
            local racer, zone = newRacer()
            racer.ship.heat = racer.ship:getWarningHeat() - 1
            Helpers.equal(textOf(racer, zone), nil)
            racer.ship.heat = racer.ship:getWarningHeat()
            Helpers.equal(textOf(racer, zone), "ENGINE HOT  -  losing thrust")

            racer.ship.fuel = racer.ship.tank * 0.1
            Helpers.equal(textOf(racer, zone), "LOW FUEL  -  box this lap | ENGINE HOT  -  losing thrust")

            racer.ship.x, racer.ship.y = zone.x + 10, zone.y + 10
            racer.commands = { pitFuel = 1 }
            Helpers.equal(textOf(racer, zone),
                "LOW FUEL  -  box this lap | PIT - press Q to start the stop | ENGINE HOT  -  losing thrust")
        end,
    },
    {
        name = "the longest messages fit side by side in their band without covering each other",
        run = function()
            local rects = Messages.layout({ { text = "LOW FUEL  -  box this lap" },
                { text = "FUEL AT THE STOP: 100%  -  10.2 laps" }, { text = "ENGINE HOT  -  losing thrust" } })
            local band = Messages.RECT
            Helpers.truthy(rects[1].x >= band.x)
            Helpers.truthy(rects[3].x + rects[3].width <= band.x + band.width)
            for index = 2, #rects do
                Helpers.truthy(rects[index].x > rects[index - 1].x + rects[index - 1].width)
            end
        end,
    },
}
