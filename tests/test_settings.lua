local Helpers = require("tests.helpers")
local Settings = require("src.settings")
local Race = require("src.config.race")
local Tracks = require("src.data.tracks")
local Game = require("src.sim.game")
local AIController = require("src.controllers.ai")

return {
    {
        name = "the choices for the laps are the official race and some numbers of laps",
        run = function()
            Helpers.equal(Race.LAP_CHOICES[1], "official")
            for index = 2, #Race.LAP_CHOICES do
                Helpers.truthy(Race.LAP_CHOICES[index] >= 1 and Race.LAP_CHOICES[index] % 1 == 0, "choice " .. index)
            end
        end,
    },
    {
        name = "every track has a short race shorter than the official one and a fuel factor",
        run = function()
            for _, track in ipairs(Tracks) do
                Helpers.truthy(track.laps >= 1 and Race.officialLaps(track) > track.laps and track.fuelFactor > 0, track.name)
            end
        end,
    },
    {
        name = "getLaps gives the official laps or the number chosen",
        run = function()
            local saved = Settings.lapsIndex
            local track = Tracks[1]
            Settings.lapsIndex = 1
            Helpers.equal(Settings.getLaps(track), Race.officialLaps(track))
            Settings.lapsIndex = 3
            Helpers.equal(Settings.getLaps(track), Race.LAP_CHOICES[3])
            Settings.lapsIndex = saved
        end,
    },
    {
        name = "a race has the laps it is asked for, or the ones of the track",
        run = function()
            local custom = Game.new({ track = Tracks[1], laps = 5, rivalCount = 2, playerController = AIController.new(0.9) })
            for _, racer in ipairs(custom.racers) do
                Helpers.equal(racer.progress.maxLaps, 5)
            end
            local default = Game.new({ track = Tracks[1], rivalCount = 0, playerController = AIController.new(0.9) })
            Helpers.equal(default.player.progress.maxLaps, Tracks[1].laps)
        end,
    },
}