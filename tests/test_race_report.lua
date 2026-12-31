local Helpers = require("tests.helpers")
local Game = require("src.sim.game")
local AIController = require("src.controllers.ai")
local RaceReport = require("src.tools.race_report")
local Tracks = require("src.data.tracks")
local Race = require("src.config.race")

local DT = 1 / 60

-- An official race on the given track, with a driver that makes one stop fitting the Cruiser, run until it finishes
local function playedGame(trackIndex, rivalCount)
    local track = Tracks[trackIndex]
    local laps = Race.officialLaps(track)
    local game = Game.new({
        track = track, laps = laps, rivalCount = rivalCount,
        playerController = AIController.new(0.92, { boost = true, stops = { { lap = 4, rocket = "cruiser" } } }),
    })
    for _ = 1, math.floor(600 / DT) do
        if game.player.progress.isFinished then
            break
        end
        game:update(DT)
    end
    return game, laps
end

local function fakeFilesystem()
    local files = {}
    return {
        createDirectory = function() return true end,
        write = function(name, text)
            files[name] = text
            return true
        end,
    }, files
end

return {
    {
        name = "every lap and stop of a racer is recorded",
        run = function()
            local game, laps = playedGame(3, 0)
            local log, progress = game.player.log, game.player.progress
            Helpers.equal(#log.laps, laps)
            Helpers.equal(#log.stops, game.player.pitStop.stops)
            local total, boost = 0, 0
            for _, lap in ipairs(log.laps) do
                total, boost = total + lap.seconds, boost + lap.boostSeconds
                Helpers.truthy(lap.fuel >= 0 and lap.fuel <= 1 and lap.maxHeat >= lap.heat - 1e-9)
                Helpers.truthy(lap.throttleSeconds <= lap.seconds)
            end
            Helpers.near(total, progress:getTotalTime(), 1e-6)
            Helpers.truthy(boost > 0, "it boosted")
            local stop = log.stops[1]
            Helpers.equal(stop.lap, 4)
            Helpers.equal(log.laps[4].stop, stop)
            Helpers.equal(stop.rocketFrom, "balanced")
            Helpers.equal(stop.rocketTo, "cruiser")
            Helpers.truthy(stop.seconds > 0 and stop.fuelAfter > stop.fuelBefore)
        end,
    },
    {
        name = "the report is saved with everybody at the finish, the slower rivals too",
        run = function()
            local game = playedGame(3, 2)
            local filesystem, files = fakeFilesystem()
            local name = RaceReport.save(game, filesystem, "2026-01-31_18-05-09")
            Helpers.equal(name, "reports/2026-01-31_18-05-09_zigzag.txt")
            Helpers.truthy(game:allFinished())
            local text = files[name]
            for _, expected in ipairs({ "2026-01-31 18:05:09", "RESULTS", "LAP TIMES", "DETAILS", "You", "Nova",
                "Orion", "Balanced > Cruiser", "fitted Cruiser" }) do
                Helpers.truthy(text:find(expected, 1, true), expected)
            end
            Helpers.falsy(text:find("unfinished", 1, true))
        end,
    },
    {
        name = "there is no report of a race the player has not finished",
        run = function()
            local game = Game.new({ track = Tracks[1], rivalCount = 1, playerController = AIController.new(1) })
            local filesystem, files = fakeFilesystem()
            Helpers.equal(RaceReport.save(game, filesystem, "2026-01-31_18-05-09"), nil)
            Helpers.equal(next(files), nil)
        end,
    },
}
