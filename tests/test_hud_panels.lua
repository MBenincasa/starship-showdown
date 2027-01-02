-- The panels of the HUD: where they are and what they say
local Helpers = require("tests.helpers")
local Game = require("src.sim.game")
local PitStop = require("src.sim.pit_stop")
local Tracks = require("src.data.tracks")
local Parts = require("src.views.hud_parts")
local Instrument = require("src.views.instrument_view")
local PitPlan = require("src.views.pit_plan_view")
local TopBar = require("src.views.top_bar_view")
local Messages = require("src.views.message_view")
local StandingsView = require("src.views.standings_view")
local LapTimes = require("src.views.lap_times_view")
local BoostView = require("src.views.boost_view")
local Hud = require("src.views.hud")

local PANELS = { instrument = Instrument.RECT, ["pit plan"] = PitPlan.RECT, ["pit stop"] = PitPlan.STOP_RECT,
    ["top bar"] = TopBar.RECT, ["message"] = Messages.RECT,
    standings = StandingsView.getRect(8), ["lap times"] = LapTimes.RECT,
    ["boost bar"] = BoostView.RECT }

-- Returns true if a circle touches a rectangle
local function touches(rect, x, y, radius)
    local dx = x - math.max(rect.x, math.min(x, rect.x + rect.width))
    local dy = y - math.max(rect.y, math.min(y, rect.y + rect.height))
    return dx * dx + dy * dy < radius * radius
end

local function overlaps(a, b)
    return a.x < b.x + b.width and b.x < a.x + a.width and a.y < b.y + b.height and b.y < a.y + a.height
end

local function newGame(track)
    return Game.new({ track = track, laps = 10, rivalCount = 7 })
end

-- Draws the HUD and returns the texts that are wider than the room given to them, which would go to a second line.
local function wrappedTexts(game)
    local wrapped = {}
    local printf = love.graphics.printf
    love.graphics.printf = function(text, x, y, limit, ...)
        if love.graphics.getFont():getWidth(text) > limit then
            wrapped[#wrapped + 1] = text
        end
        return printf(text, x, y, limit, ...)
    end
    local ok, err = pcall(function()
        Hud.draw(game.player, game.racers)
        Messages.draw(game.player, game.pit)
    end)
    love.graphics.printf = printf
    if not ok then
        error(err, 0)
    end
    return table.concat(wrapped, ", ")
end

return {
    {
        name = "no text of the HUD goes to a second line, with the widest numbers it can show",
        skip = function() return love._isStub end, -- Widths need the real fonts
        run = function()
            local game = Game.new({ track = Tracks[1], laps = 20, rivalCount = 7 })
            local player = game.player
            local ship = player.ship
            ship.vx, ship.vy, ship.heat = 999, 0, 100
            player.commands = { pitFuel = 1, pitRocket = "balanced" }
            Helpers.equal(wrappedTexts(game), "", "full tank and boost at the start")

            -- A long race: a lap of ten minutes, a rival a dozen laps behind and one far behind on the same lap
            player.progress.lapTimes = { { 599.999, 1, 1 } }
            player.progress.checkpointTimes = { 500.001 } -- A delta of -99.998
            local count = #game.checkpoints
            for index = 1, count * 13 do
                game.racers[1].progress.passTimes[index] = index
            end
            game.racers[2].progress.passTimes = { 1 }
            game.racers[3].progress.passTimes = { 100.9 }
            game.racers[4].pitStop.active = true
            player.log.laps = { { burnt = 10 } }
            ship.fuel = ship.tank
            Helpers.equal(wrappedTexts(game), "", "late in a long race")

            ship.x, ship.y, ship.vx = game.pit.x + 10, game.pit.y + 10, 0
            ship.fuel = 0
            player.commands.pitRocket = "sprint"
            Helpers.equal(wrappedTexts(game), "", "empty, in the pit zone")
            ship.fuel = ship.tank * 0.5
            Helpers.truthy(player.pitStop:tryStart(game.pit, ship, player.commands))
            Helpers.equal(wrappedTexts(game), "", "during a stop")
        end,
    },
    {
        name = "no panel covers a pit zone, a checkpoint or an obstacle of any track",
        run = function()
            for _, track in ipairs(Tracks) do
                local game = newGame(track)
                for panel, rect in pairs(PANELS) do
                    local where = panel .. " on " .. track.name
                    Helpers.falsy(track.pit and overlaps(rect, track.pit), where .. ": pit")
                    for _, checkpoint in ipairs(game.checkpoints) do
                        Helpers.falsy(touches(rect, checkpoint.x, checkpoint.y, checkpoint.radius), where .. ": checkpoint")
                    end
                    for _, obstacle in ipairs(game.obstacles) do
                        Helpers.falsy(overlaps(rect, obstacle), where .. ": obstacle")
                    end
                end
            end
        end,
    },
    {
        name = "a panel turns see-through while a ship is under it, as on the grid of Zigzag",
        run = function()
            local covered = {}
            for _, track in ipairs(Tracks) do
                covered[track.name] = Parts.getOpacity(Instrument.RECT, newGame(track).racers) < 1
            end
            Helpers.truthy(covered.Zigzag)
            Helpers.falsy(covered.Classic)
            Helpers.falsy(covered.Orbit)

            local ship = { x = PitPlan.RECT.x - 10, y = PitPlan.RECT.y + 10 } -- Its wing is under the panel
            Helpers.truthy(Parts.getOpacity(PitPlan.RECT, { { ship = ship } }) < 1)
            ship.x = PitPlan.RECT.x - 40
            Helpers.equal(Parts.getOpacity(PitPlan.RECT, { { ship = ship } }), 1)
        end,
    },
    {
        name = "the instrument shows the fuel as a share of the tank until a lap is measured, then as laps",
        run = function()
            local player = newGame(Tracks[1]).player
            local readout = Instrument.getReadout(player)
            Helpers.equal(readout.fuel, "100%")
            Helpers.equal(readout.fuelCaption, "fuel")
            local full = player.ship.fuel
            player.ship.fuel = player.ship.tank * 0.1 -- Low already in the first lap: red as the message
            Helpers.equal(Instrument.getReadout(player).fuelColor, Parts.ALERT)
            player.ship.fuel = full

            player.log.laps = { { burnt = 10 } }
            player.ship.fuel = 10 * player.ship.rocket.fuelUse * 3
            readout = Instrument.getReadout(player)
            Helpers.equal(readout.fuel, "3.0")
            Helpers.equal(readout.fuelCaption, "laps  /  10.0 to go")

            player.ship.fuel = 0
            Helpers.equal(Instrument.getReadout(player).fuelCaption, "EMPTY")
        end,
    },
    {
        name = "the instrument says when the engine is losing thrust",
        run = function()
            local player = newGame(Tracks[1]).player
            Helpers.equal(Instrument.getReadout(player).heatCaption, "engine heat")
            player.ship.heat = player.ship:getWarningHeat()
            Helpers.equal(Instrument.getReadout(player).heatCaption, "losing thrust")
        end,
    },
    {
        name = "the pit plan shows the fill, the rocket and the seconds the stop would take",
        run = function()
            local game = newGame(Tracks[1])
            local player = game.player
            Helpers.equal(PitPlan.getPlan(player).fill, "-", "nothing chosen before the start")
            player.commands = { pitFuel = 1 }
            local plan = PitPlan.getPlan(player)
            Helpers.equal(plan.fill, "100%")
            Helpers.equal(plan.rocket, player.ship.rocket)
            Helpers.equal(plan.seconds, nil, "full tank and cold engine: nothing to do")

            player.commands = { pitFuel = 0.5, pitRocket = "sprint" }
            plan = PitPlan.getPlan(player)
            Helpers.truthy(plan.isChange)
            local ship = player.ship
            ship.x, ship.y = game.pit.x + 10, game.pit.y + 10
            local stop = PitStop.new()
            Helpers.truthy(stop:tryStart(game.pit, ship, player.commands))
            Helpers.near(plan.seconds, stop.duration, 1e-9)
        end,
    },
    {
        name = "the top bar shows the position, the lap and the time of the lap",
        run = function()
            local game = newGame(Tracks[1])
            local player = game.player
            player.progress.lap = 6
            local data = TopBar.get(player, { game.racers[2], player, game.racers[3] })
            Helpers.equal(data.position, "P2")
            Helpers.equal(data.lap, 6)
            Helpers.equal(data.maxLaps, 10)
            Helpers.equal(data.time, "0:00.000")
            Helpers.equal(data.delta, "-")

            player.progress.lapTimes = { { 3, 3, 3 } }
            player.progress.checkpointTimes = { 2.786 }
            data = TopBar.get(player, { player })
            Helpers.equal(data.delta, "-0.214")
            Helpers.equal(data.deltaColor, Parts.FUEL)
            player.progress.checkpointTimes = { 203 }
            data = TopBar.get(player, { player })
            Helpers.equal(data.delta, "+200.0")
            Helpers.equal(data.deltaColor, Parts.ALERT)
        end,
    },
    {
        name = "the standings show short names, rockets and who leads, is in the pits or has finished",
        run = function()
            local game = newGame(Tracks[1])
            local player = game.player
            local first, third = game.racers[2], game.racers[3]
            third.pitStop.active = true
            local rows = StandingsView.getRows(player, { first, player, third })
            Helpers.equal(rows[1].name, "NOV")
            Helpers.equal(rows[1].note, "Leader")
            Helpers.truthy(rows[2].isPlayer)
            Helpers.equal(rows[2].name, "YOU")
            Helpers.equal(rows[2].note, "")
            Helpers.equal(rows[2].rocket, player.ship.rocket)
            Helpers.equal(rows[3].note, "PIT")

            first.progress.passTimes, player.progress.passTimes = { 3, 6 }, { 3.84 }
            Helpers.equal(StandingsView.getRows(player, { first, player, third })[2].note, "+0.8")

            first.progress.isFinished = true
            Helpers.equal(StandingsView.getRows(player, { first })[1].note, "FIN")
        end,
    },
    {
        name = "the lap times show the last lap, the best one in purple and the total",
        run = function()
            local player = newGame(Tracks[1]).player
            local rows = LapTimes.get(player)
            Helpers.equal(rows[1].value, "-:--.---")
            Helpers.equal(rows[2].color, Parts.WHITE, "no best lap yet")

            player.progress.lapTimes = { { 9 }, { 8, 0.5 }, { 10 } }
            rows = LapTimes.get(player)
            Helpers.equal(rows[1].value, "0:10.000")
            Helpers.equal(rows[2].value, "0:08.500")
            Helpers.equal(rows[2].color, Parts.BEST)
            Helpers.equal(rows[3].value, "0:27.500")
        end,
    },
    {
        name = "the boost bar shows how much is left, almost white while on and gray while locked",
        run = function()
            local ship = newGame(Tracks[1]).player.ship
            local data = BoostView.get(ship)
            Helpers.equal(data.percent, "100%")
            Helpers.equal(data.lit, 20)
            Helpers.equal(data.color, Parts.BOOST)

            ship.boostEnergy, ship.boostActive = ship.boostCapacity / 2, true
            data = BoostView.get(ship)
            Helpers.equal(data.percent, "50%")
            Helpers.equal(data.lit, 10)
            Helpers.equal(data.color, Parts.BOOST_ACTIVE)

            ship.boostActive, ship.boostLocked = false, true
            Helpers.equal(BoostView.get(ship).color, Parts.LOCKED)
        end,
    },
    {
        name = "during a stop the panel shows what is being done and how long is left",
        run = function()
            local game = newGame(Tracks[1])
            local player = game.player
            local ship = player.ship
            Helpers.equal(PitPlan.getStop(player), nil, "no stop going on")

            ship.x, ship.y = game.pit.x + 10, game.pit.y + 10
            ship.fuel, ship.heat = ship.tank * 0.4, 70
            local commands = { pitFuel = 1 }
            Helpers.truthy(player.pitStop:tryStart(game.pit, ship, commands))
            local stop = PitPlan.getStop(player)
            Helpers.equal(stop.fuel, "40% > 100%")
            Helpers.equal(stop.heat, "70% > 0%")
            Helpers.truthy(stop.canLeave)
            Helpers.equal(stop.progress, 0)
            Helpers.near(stop.seconds, player.pitStop.duration, 1e-9)

            commands.pitRocket = "sprint" -- Chosen during the stop: the old engine is not cooled any more
            player.pitStop:update(ship, 0.5, commands)
            stop = PitPlan.getStop(player)
            Helpers.equal(stop.rocket.name, "Sprint")
            Helpers.equal(stop.heat, nil)
            Helpers.falsy(stop.canLeave)
            Helpers.truthy(stop.progress > 0 and stop.progress < 1)
        end,
    },
}
