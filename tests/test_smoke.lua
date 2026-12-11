-- Smoke test: plays through the game with a fake LÖVE (every drawing function does nothing) and checks that
-- nothing fails: the scenes, the views, the menus and main.lua itself. It only runs with a plain Lua interpreter.
local Helpers = require("tests.helpers")

local function noRealLove()
    return not (love and love._isStub)
end

local function frames(count)
    for _ = 1, count do
        love.update(1 / 60)
        love.draw()
    end
end

local function press(...)
    for _, key in ipairs({ ... }) do
        love.keypressed(key)
    end
end

return {
    {
        name = "a whole session: title, setup, race, pause menu, back to the title and the simulation scene",
        skip = noRealLove,
        run = function()
            local Settings = require("src.settings")
            Settings.isMenuOpen = false
            Settings.isMusicEnabled = true
            Settings.rivalCount = 3
            Settings.trackIndex = 1

            dofile("main.lua") -- Defines love.load, love.update, love.draw and love.keypressed
            love.load({})
            frames(3) -- Title
            press("down", "up", "down", "up")

            press("return") -- Race setup
            frames(3)
            press("down", "right", "left", "up", "right", "left") -- Change track and rivals
            Helpers.equal(Settings.trackIndex >= 1, true)

            press("return") -- The race: countdown and then racing
            local keys = require("tests.love_stub").keysDown
            frames(240) -- Countdown and the first seconds, hands off the keyboard
            keys.up, keys.right, keys.space = true, true, true -- Accelerate, steer and boost
            frames(180)
            keys.up, keys.right, keys.space = nil, nil, nil
            frames(180)

            press("escape") -- Pause menu
            frames(3)
            press("down", "return") -- Music off
            Helpers.equal(Settings.isMusicEnabled, false)
            frames(2)
            press("1") -- ... and on again with the shortcut
            Helpers.equal(Settings.isMusicEnabled, true)
            press("escape") -- Resume
            Helpers.equal(Settings.isMenuOpen, false)
            frames(30)

            press("escape", "2") -- Restart from the menu
            frames(60)
            press("escape", "3") -- Main menu
            frames(3)

            press("f9") -- Simulation tool: 21 runs, one per frame
            frames(30)
            press("r")
            frames(30)
            press("escape")
            frames(2)
            Helpers.equal(love._isStub, true)
        end,
    },
    {
        name = "every track can be raced from the setup scene with any number of rivals",
        skip = noRealLove,
        run = function()
            local Settings = require("src.settings")
            local Tracks = require("src.data.tracks")
            local Drivers = require("src.data.drivers")
            local Scenes = require("src.scenes.manager")

            dofile("main.lua")
            love.load({})
            for trackIndex = 1, #Tracks do
                for rivals = 0, #Drivers, 3 do
                    Settings.trackIndex = trackIndex
                    Settings.rivalCount = rivals
                    Scenes.switch("race")
                    frames(240)
                end
            end
        end,
    },
    {
        name = "the race views draw every phase, including the results with a finished race",
        skip = noRealLove,
        run = function()
            local Game = require("src.sim.game")
            local AIController = require("src.controllers.ai")
            local Tracks = require("src.data.tracks")
            local RaceView = require("src.views.race_view")
            local Screen = require("src.screen")

            local game = Game.new({ track = Tracks[2], rivalCount = 7, playerController = AIController.new(0.9) })
            Screen.begin()
            RaceView.draw(game) -- Countdown
            for _ = 1, 300 do
                game:update(1 / 60)
            end
            RaceView.draw(game) -- Racing ("GO!" banner)
            game.player.ship.fuel = game.player.ship.tank * 0.4
            RaceView.draw(game) -- Low fuel
            game.player.ship.fuel = 0
            RaceView.draw(game) -- Empty tank
            game.player.ship.fuel = game.player.ship.tank
            game.player.ship:boost()
            RaceView.draw(game) -- Boosting, one boost used
            game.player.ship.fuel = 1
            RaceView.draw(game) -- Boost left but not enough fuel for it
            game.player.ship.fuel = game.player.ship.tank
            for _ = 1, 6000 do
                game:update(1 / 60)
            end
            Helpers.equal(game.phase, "finished")
            RaceView.draw(game) -- Results
            Screen.finish()
        end,
    },
}