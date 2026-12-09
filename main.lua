-- Imports
local Scenes = require("src.scenes.manager")
local TitleScene = require("src.scenes.title")
local SetupScene = require("src.scenes.setup")
local RaceScene = require("src.scenes.race")
local Settings = require("src.settings")
local Fonts = require("src.fonts")
local Screen = require("src.screen")
local Race = require("src.config.race")

-- Variables
local backgroundMusic

-- This method is called only once at the beginning of the game's execution.
function love.load()
    -- love._openConsole()
    love.window.setTitle("Starship Showdown")

    -- Get the width and height of the current desktop resolution
    local desktopWidth, desktopHeight = love.window.getDesktopDimensions()

    -- Set the window mode to match the desktop resolution
    love.window.setMode(desktopWidth, desktopHeight, {
        fullscreen = true,  -- Set fullscreen mode
        resizable = true,   -- Allow window resizing
        vsync = true        -- Enable vertical synchronization
    })

    -- Set a larger font size
    love.graphics.setFont(Fonts.get(14))

    -- Loads the audio file
    backgroundMusic = love.audio.newSource("resources/background.mp3", "stream")
    backgroundMusic:setLooping(true)
    -- Start audio playback
    love.audio.play(backgroundMusic)

    -- The game is a set of scenes: it starts from the title
    Scenes.register("title", TitleScene)
    Scenes.register("setup", SetupScene)
    Scenes.register("race", RaceScene)
    Scenes.switch("title")
end

-- This method is called during every game cycle. It receives the parameter dt (delta time), which represents the time interval elapsed between the previous frame and the current one.
function love.update(dt)
    Scenes.update(math.min(dt, Race.MAX_FRAME_TIME)) -- Long frames are capped
    backgroundMusic:setVolume(Settings.isMusicEnabled and 1 or 0)
end

-- This method is called immediately after love.update() within the game cycle. This is where objects, images, and any visual elements on the screen are drawn.
function love.draw()
    Screen.begin() -- Draw in game units, scaled to fit the window
    Scenes.draw()
    Screen.finish()
end

-- This function is called whenever a key is pressed.
function love.keypressed(key)
    Scenes.keypressed(key)
end