-- Simulation scene: runs the simulation tool (src/tools/simulator.lua) and shows the results as a table.
-- It does one run per frame, so the screen keeps updating while the table fills up.
local Fonts = require("src.fonts")
local Screen = require("src.screen")
local Scenes = require("src.scenes.manager")
local Simulator = require("src.tools.simulator")
local Drivers = require("src.data.drivers")
local Tracks = require("src.data.tracks")
local formatTime = require("src.util.time")

local SimulationScene = {} -- Declaration of an empty table named "SimulationScene"

local HEADING_FONT_SIZE = 48
local TEXT_FONT_SIZE = 22
local ROW_SPACING = 10
local MARGIN_X = 120
local NAME_WIDTH = 480
local WHITE = { 1, 1, 1 }
local DIM_COLOR = { 0.6, 0.63, 0.72 }

local jobs -- The runs to do
local results -- The runs done so far
local nextJob -- Index of the next run to do
local saveMessage -- Where the report was saved, once the simulation is complete

function SimulationScene.enter()
    jobs = Simulator.allJobs()
    results = {}
    nextJob = 1
    saveMessage = nil
end

function SimulationScene.update(dt)
    if nextJob > #jobs then
        return
    end

    results[nextJob] = Simulator.run(jobs[nextJob])
    nextJob = nextJob + 1

    if nextJob > #jobs then
        -- Done: print the report (visible when started from a terminal) and save it in a file
        local report = Simulator.report(results)
        print(report)
        if love.filesystem.write("simulation.txt", report) then
            saveMessage = "Report saved to " .. love.filesystem.getSaveDirectory() .. "/simulation.txt"
        else
            saveMessage = "The report could not be saved"
        end
    end
end

function SimulationScene.draw()
    local previousFont = love.graphics.getFont()
    local headingFont = Fonts.get(HEADING_FONT_SIZE)
    local font = Fonts.get(TEXT_FONT_SIZE)

    love.graphics.setColor(WHITE)
    love.graphics.setFont(headingFont)
    love.graphics.printf("SIMULATION", 0, 50, Screen.WIDTH, "center")

    love.graphics.setFont(font)
    local lineHeight = font:getHeight() + ROW_SPACING
    local y = 50 + headingFont:getHeight() + 20
    love.graphics.setColor(DIM_COLOR)
    love.graphics.printf("Every driver races alone on every track: best lap after the first one, and hits against obstacles (the report has the official races and the strategies too).", 0, y, Screen.WIDTH, "center")
    y = y + lineHeight * 2

    local columnWidth = (Screen.WIDTH - MARGIN_X * 2 - NAME_WIDTH) / #Tracks
    love.graphics.print("Driver (ship, rocket, skill)", MARGIN_X, y)
    for trackIndex, track in ipairs(Tracks) do
        love.graphics.print(track.name, MARGIN_X + NAME_WIDTH + (trackIndex - 1) * columnWidth, y)
    end
    y = y + lineHeight

    local cells = {}
    for _, result in ipairs(results) do
        if not result.job.official then
            cells[result.job.driverIndex .. ":" .. result.job.trackIndex] = result
        end
    end

    for driverIndex, driver in ipairs(Drivers) do
        love.graphics.setColor(driver.color)
        love.graphics.print(string.format("%s (%s, %s, %.2f)", driver.name, driver.ship, driver.rocket, driver.skill), MARGIN_X, y)

        love.graphics.setColor(WHITE)
        for trackIndex = 1, #Tracks do
            local result = cells[driverIndex .. ":" .. trackIndex]
            local text = "..."
            if result then
                text = result.finished and string.format("%s  (%d hits)", formatTime(result.bestLap), result.hits) or "DNF"
            end
            love.graphics.print(text, MARGIN_X + NAME_WIDTH + (trackIndex - 1) * columnWidth, y)
        end
        y = y + lineHeight
    end

    y = y + lineHeight
    love.graphics.setColor(DIM_COLOR)
    if nextJob <= #jobs then
        love.graphics.printf(string.format("Running... %d / %d", nextJob - 1, #jobs), 0, y, Screen.WIDTH, "center")
    else
        love.graphics.printf(saveMessage, 0, y, Screen.WIDTH, "center")
        love.graphics.printf("R - run again, Esc - back to the title", 0, y + lineHeight, Screen.WIDTH, "center")
    end

    love.graphics.setColor(WHITE)
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

function SimulationScene.keypressed(key)
    if key == "escape" then
        Scenes.switch("title")
    elseif key == "r" and nextJob > #jobs then
        SimulationScene.enter() -- Run again
    end
end

return SimulationScene -- Return the SimulationScene table to make the scene available for import and use in other files.