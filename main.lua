-- Imports
local Game = require("src.game")
local Title = require("src.title")
local Settings = require("src.settings")
local Fonts = require("src.fonts")
local Screen = require("src.screen")
local C = require("src.constants")

-- Variables
local game -- Current game; nil while the title screen is shown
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
end

-- This method is called during every game cycle. It receives the parameter dt (delta time), which represents the time interval elapsed between the previous frame and the current one.
function love.update(dt)
    if game and not Settings.isMenuOpen then
        game:update(math.min(dt, C.MAX_FRAME_TIME)) -- Update only if a game is running and the settings menu is not open (long frames are capped)
    end
    backgroundMusic:setVolume(Settings.isMusicEnabled and 1 or 0)
end

-- This method is called immediately after love.update() within the game cycle. This is where objects, images, and any visual elements on the screen are drawn.
function love.draw()
    Screen.begin() -- Draw in game units, scaled to fit the window
    if game then
        game:draw()
    else
        Title.draw()
    end
    Screen.finish()
end

-- This function is called whenever a key is pressed.
function love.keypressed(key)
    if not game then
        -- Title screen
        local titleAction = Title.keypressed(key)
        if titleAction == "start" then
            game = Game.new()
        elseif titleAction == "quit" then
            love.event.quit()
        end
        return
    end

    local wasMenuOpen = Settings.isMenuOpen
    local action = Settings:keypressed(key) -- Delegate the key press handling to the Settings module.
    if action == nil and not wasMenuOpen and not Settings.isMenuOpen then
        action = game:keypressed(key) -- Otherwise let the game handle it (never a key the menu has just used).
    end

    if action == "restart" then
        game = Game.new() -- Start a fresh race: window, font and music are left untouched.
    elseif action == "menu" then
        game = nil -- Back to the title screen.
    end
end