-- The application: the scenes of the game and the way the events of LÖVE reach them.
-- main.lua only deals with what is specific to LÖVE (window, audio, command line options): everything else
-- goes through here, so the tests can drive the whole game without a window.
local Scenes = require("src.scenes.manager")
local TitleScene = require("src.scenes.title")
local SetupScene = require("src.scenes.setup")
local RaceScene = require("src.scenes.race")
local SimulationScene = require("src.scenes.simulation")
local Screen = require("src.screen")
local Race = require("src.config.race")

local App = {} -- Declaration of an empty table named "App"

-- Registers the scenes and starts from the title.
function App.setup()
    Scenes.register("title", TitleScene)
    Scenes.register("setup", SetupScene)
    Scenes.register("race", RaceScene)
    Scenes.register("simulation", SimulationScene)
    Scenes.switch("title")
end

-- To call from love.update.
function App.update(dt)
    Scenes.update(math.min(dt, Race.MAX_FRAME_TIME)) -- Long frames are capped
end

-- To call from love.draw.
function App.draw()
    Screen.begin() -- Draw in game units, scaled to fit the window
    Scenes.draw()
    Screen.finish()
end

-- To call from love.quit.
function App.quit()
    Scenes.quit()
end

-- To call from love.keypressed.
function App.keypressed(key)
    Scenes.keypressed(key)
end

return App -- Return the App table to make the module available for import and use in other files.