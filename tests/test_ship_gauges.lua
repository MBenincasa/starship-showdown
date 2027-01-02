-- The gauges that follow the player's ship
local Helpers = require("tests.helpers")
local Game = require("src.sim.game")
local Tracks = require("src.data.tracks")
local ShipGauges = require("src.views.ship_gauges_view")

-- A racer at the start of a race, and its bars by name
local function newRacer()
    return Game.new({ track = Tracks[1], laps = 10, rivalCount = 0 }).player
end

local function barsOf(racer)
    local bars = {}
    for _, bar in ipairs(ShipGauges.getBars(racer)) do
        bars[bar.name] = bar
    end
    return bars
end

return {
    {
        name = "next to the ship there are fuel, heat and boost, quiet at the start",
        run = function()
            local bars = barsOf(newRacer())
            Helpers.equal(bars.fuel.ratio, 1)
            Helpers.equal(bars.heat.ratio, 0)
            Helpers.equal(bars.boost.ratio, 1)
            Helpers.falsy(bars.fuel.alert)
            Helpers.falsy(bars.heat.alert)
            Helpers.falsy(bars.boost.alert)
        end,
    },
    {
        name = "the fuel bar warns under a lap and a half, unless that is enough to finish",
        run = function()
            local racer = newRacer()
            racer.log.laps = { { burnt = 10 } }
            local perLap = racer.log:getFuelPerLap(racer.ship.rocket)

            racer.ship.fuel = 1.6 * perLap
            Helpers.falsy(barsOf(racer).fuel.alert)
            racer.ship.fuel = 1.4 * perLap
            Helpers.truthy(barsOf(racer).fuel.alert)

            racer.progress.lap = 10 -- Last lap: 1.4 laps are enough
            Helpers.falsy(barsOf(racer).fuel.alert)
        end,
    },
    {
        name = "before a lap is measured the fuel bar warns on a fifth of the tank",
        run = function()
            local racer = newRacer()
            racer.ship.fuel = racer.ship.tank * 0.25
            Helpers.falsy(barsOf(racer).fuel.alert)
            racer.ship.fuel = racer.ship.tank * 0.15
            Helpers.truthy(barsOf(racer).fuel.alert)
        end,
    },
    {
        name = "the heat bar warns from the heat at which the engine loses thrust",
        run = function()
            local racer = newRacer()
            local warning = racer.ship:getWarningHeat()
            racer.ship.heat = warning - 1
            Helpers.falsy(barsOf(racer).heat.alert)
            racer.ship.heat = warning
            Helpers.truthy(barsOf(racer).heat.alert)
            Helpers.near(barsOf(racer).heat.tick, warning / racer.ship.MAX_HEAT, 1e-9)
        end,
    },
}
