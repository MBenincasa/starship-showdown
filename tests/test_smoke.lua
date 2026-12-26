-- Smoke test: plays through the game and checks that nothing fails: the scenes, the views, the menus and the
-- whole path of the events. It uses the drawing functions it finds: the real ones inside LÖVE (so the drawing
-- code is checked against the real API) and the fake ones of the test stub with a plain Lua interpreter.
local Helpers = require("tests.helpers")
local App = require("src.app")

local function frames(count)
    for _ = 1, count do
        App.update(1 / 60)
        App.draw()
    end
end

local function press(...)
    for _, key in ipairs({ ... }) do
        App.keypressed(key)
    end
end

return {
    {
        name = "a whole session: title, setup, race, pause menu, back to the title and the simulation scene",
        run = function()
            Helpers.silenced(function()
                Helpers.withKeys(function(keys)
                    local Settings = require("src.settings")
                    Settings.isMenuOpen = false
                    Settings.isMusicEnabled = true
                    Settings.rivalCount = 3
                    Settings.trackIndex = 1

                    App.setup()
                    frames(3) -- Title
                    press("down", "up", "down", "up")

                    press("return") -- Race setup
                    frames(3)
                    press("down", "right", "left", "up", "right", "left") -- Change track and laps
                    Helpers.truthy(Settings.trackIndex >= 1)
                    press("down", "right", "right", "left") -- Change the laps and the rivals
                    press("down", "right", "left", "up", "up") -- Change the rivals
                    press("down", "down", "down", "right", "right", "left", "up") -- Change the rocket
                    Helpers.truthy(Settings.rocketIndex >= 1)
                    frames(3)

                    press("return") -- The race: countdown and then racing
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
                end)
            end)
        end,
    },
    {
        name = "every track can be raced from the setup scene with any number of rivals",
        run = function()
            local Settings = require("src.settings")
            local Tracks = require("src.data.tracks")
            local Drivers = require("src.data.drivers")
            local Scenes = require("src.scenes.manager")

            Helpers.withKeys(function()
                App.setup()
                for trackIndex = 1, #Tracks do
                    for rivals = 0, #Drivers, 3 do
                        Settings.trackIndex = trackIndex
                        Settings.rivalCount = rivals
                        Scenes.switch("race")
                        frames(240)
                    end
                end
            end)
        end,
    },
    {
        name = "the race views draw every phase, including the results with a finished race",
        run = function()
            local Game = require("src.sim.game")
            local AIController = require("src.controllers.ai")
            local Tracks = require("src.data.tracks")
            local Rockets = require("src.data.rockets")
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
            for _, heat in ipairs({ 0, 30, 60, 100 }) do
                game.player.ship.heat = heat
                RaceView.draw(game) -- The heat gauge: cool, warming up, hot, at the maximum
            end
            game.player.ship.heat = 80
            game.player.ship.boostActive = true
            game.player.ship.boostEnergy = 60
            RaceView.draw(game) -- Boosting
            game.player.ship.boostActive = false
            game.player.ship.boostLocked = true
            game.player.ship.boostEnergy = 5
            RaceView.draw(game) -- The bar went empty and is locked
            game.player.ship.boostLocked = false
            game.player.ship.fuel = 0
            RaceView.draw(game) -- Boost energy left but no fuel
            game.player.ship.fuel = game.player.ship.tank
            game.player.ship.boostEnergy = game.player.ship.boostCapacity
            for _, rocket in ipairs(Rockets) do
                game.player.ship:setRocket(rocket)
                game.player.ship.flame = 1
                RaceView.draw(game) -- Every rocket with its full flame
                game.player.ship.flame = 0.4
                RaceView.draw(game) -- ...and with a small one
            end
            game.player.ship:setRocket(Rockets.find("balanced"))

            -- A stop in the pits with a plan: refuel and change rocket
            local racer = game.player
            racer.ship.x = game.pit.x + game.pit.width / 2
            racer.ship.y = game.pit.y + game.pit.height / 2
            racer.ship.velocity.x, racer.ship.velocity.y = 0, 0
            racer.ship.fuel = 20
            racer.ship.heat = 90
            local plan = require("src.controllers.commands").new()
            plan.pitFuel, plan.pitRocket = 0.75, "cruiser"
            racer.commands = plan
            RaceView.draw(game) -- The plan for the pits on the gauges
            Helpers.truthy(racer.pitStop:tryStart(game.pit, racer.ship, plan))
            RaceView.draw(game) -- The stop going on
            racer.pitStop.active = false
            racer.pitStop.newRocket = nil
            for _ = 1, 6000 do
                game:update(1 / 60)
            end
            Helpers.equal(game.phase, "finished")
            RaceView.draw(game) -- Results
            Screen.finish()
        end,
    },
    {
        name = "an official race can be raced from the setup scene",
        run = function()
            local Settings = require("src.settings")
            local Scenes = require("src.scenes.manager")
            Helpers.withKeys(function(keys)
                App.setup()
                Settings.trackIndex = 1
                Settings.lapsIndex = 1 -- Official
                Settings.rivalCount = 3
                Scenes.switch("race")
                frames(60 * 60) -- A minute of race: the first stops are about to happen
                Settings.lapsIndex = 2
            end)
        end,
    },
    {
        name = "the version number is drawn on the title screen and under the pause menu",
        run = function()
            local printed = {}
            local realPrintf = love.graphics.printf
            love.graphics.printf = function(text, ...)
                printed[#printed + 1] = tostring(text)
                return realPrintf(text, ...)
            end
            local ok, err = pcall(function()
                local Version = require("src.version")
                local Settings = require("src.settings")
                App.setup()
                frames(2)
                local onTitle = false
                for _, text in ipairs(printed) do
                    if text == "v" .. Version then onTitle = true end
                end
                Helpers.truthy(onTitle, "on the title screen")

                printed = {}
                Settings.isMenuOpen = true
                Settings:drawSettingsMenu()
                Settings.isMenuOpen = false
                local underMenu = false
                for _, text in ipairs(printed) do
                    if text:find(Version, 1, true) then underMenu = true end
                end
                Helpers.truthy(underMenu, "under the pause menu")
            end)
            love.graphics.printf = realPrintf
            if not ok then error(err, 0) end
        end,
    },
}