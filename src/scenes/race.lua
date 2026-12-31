-- Race scene: runs a race and handles the settings menu (pause) over it.
local Game = require("src.sim.game")
local RaceView = require("src.views.race_view")
local Settings = require("src.settings")
local Tracks = require("src.data.tracks")
local Rockets = require("src.data.rockets")
local Scenes = require("src.scenes.manager")

local RaceScene = {} -- Declaration of an empty table named "RaceScene"

local game -- The race in progress

-- Creates a race with the track, the laps, the number of rivals and the rocket chosen in the race setup.
local function newGame()
    local track = Tracks[Settings.trackIndex]
    return Game.new({
        track = track,
        laps = Settings.getLaps(track),
        rivalCount = Settings.rivalCount,
        playerRocket = Rockets[Settings.rocketIndex].id,
    })
end

function RaceScene.enter()
    Settings.isMenuOpen = false
    game = newGame()
end

function RaceScene.update(dt)
    if not Settings.isMenuOpen then
        game:update(dt) -- The race is frozen while the settings menu is open
    end
end

function RaceScene.draw()
    RaceView.draw(game)
    if Settings.isMenuOpen then
        Settings:drawSettingsMenu() -- The settings menu is drawn over the frozen race
    end
end

function RaceScene.keypressed(key)
    local wasMenuOpen = Settings.isMenuOpen
    local action = Settings:keypressed(key) -- The settings menu gets the key first
    if action == nil and not wasMenuOpen and not Settings.isMenuOpen then
        action = game:keypressed(key) -- Otherwise the race handles it (never a key the menu has just used)
    end

    if action == "restart" then
        game = newGame() -- Start a fresh race: window, font and music are left untouched
    elseif action == "menu" then
        Scenes.switch("title")
    end
end

return RaceScene -- Return the RaceScene table to make the scene available for import and use in other files.