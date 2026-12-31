-- Imports
local App = require("src.app")
local Simulator = require("src.tools.simulator")
local Combinations = require("src.tools.combinations")
local Settings = require("src.settings")
local Fonts = require("src.fonts")

-- Variables
local backgroundMusic

-- Runs the whole simulation without showing anything, prints the report and saves it in a file.
-- Start it with: love . --simulate   (on Windows use lovec.exe to see the output in the console)
local function runSimulationFromCommandLine()
    local results = {}
    for index, job in ipairs(Simulator.allJobs()) do
        results[index] = Simulator.run(job)
    end

    local report = Simulator.report(results)
    print(report)
    if love.filesystem.write("simulation.txt", report) then
        print("Report saved to " .. love.filesystem.getSaveDirectory() .. "/simulation.txt")
    end
    love.event.quit()
end

-- Runs every strategy on every track (see src/tools/combinations.lua), prints the report and saves it in a file.
-- Start it with: love . --combinations
local function runCombinationsFromCommandLine()
    local report = Combinations.report(Combinations.runAll())
    print(report)
    if love.filesystem.write("combinations.txt", report) then
        print("Report saved to " .. love.filesystem.getSaveDirectory() .. "/combinations.txt")
    end
    love.event.quit()
end

-- This method is called only once at the beginning of the game's execution.
function love.load(args)
    for _, argument in ipairs(args or {}) do
        if argument == "--simulate" then
            runSimulationFromCommandLine()
            return
        elseif argument == "--combinations" then
            runCombinationsFromCommandLine()
            return
        elseif argument == "--test" then
            -- Runs the automatic tests and exits with an error code if any of them fails
            local failures = require("tests.runner").run()
            love.event.quit(failures == 0 and 0 or 1)
            return
        end
    end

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

    -- The game is a set of scenes (see src/app.lua): it starts from the title
    App.setup()
end

-- This method is called during every game cycle. It receives the parameter dt (delta time), which represents the time interval elapsed between the previous frame and the current one.
function love.update(dt)
    App.update(dt)
    if backgroundMusic then
        backgroundMusic:setVolume(Settings.isMusicEnabled and 1 or 0)
    end
end

-- This method is called immediately after love.update() within the game cycle. This is where objects, images, and any visual elements on the screen are drawn.
function love.draw()
    App.draw()
end

-- This function is called when the game is being closed.
function love.quit()
    App.quit()
end

-- This function is called whenever a key is pressed.
function love.keypressed(key)
    App.keypressed(key)
end