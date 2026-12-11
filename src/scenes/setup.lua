-- Race setup scene: explains the goal and the controls and lets the player choose the track and the rivals.
local Race = require("src.config.race")
local Fonts = require("src.fonts")
local Screen = require("src.screen")
local Settings = require("src.settings")
local Ships = require("src.data.ships")
local Tracks = require("src.data.tracks")
local Drivers = require("src.data.drivers")
local Scenes = require("src.scenes.manager")

local SetupScene = {} -- Declaration of an empty table named "SetupScene"

local HEADING_FONT_SIZE = 56
local TEXT_FONT_SIZE = 24
local LINE_SPACING = 6
local WHITE = { 1, 1, 1 }
local SELECTED_COLOR = { 1, 0.9, 0.3 } -- Color of the option being edited
local OPTION_TRACK = 1
local OPTION_RIVALS = 2
local OPTION_COUNT = 2

local selectedOption = OPTION_TRACK -- Option changed by Left / Right

-- Builds the lines that explain the controls.
local function controlLines()
    return {
        "Up / W - accelerate",
        "Down / S - brake",
        "Left / A and Right / D - steer",
        "R - respawn (+" .. Race.RESPAWN_PENALTY_SECONDS .. " seconds penalty)",
        "Space - boost (" .. Ships.standard.boostCharges .. " per lap, burns fuel)",
        "Esc - pause menu",
    }
end

-- Builds the lines of the race setup, in the same order as the OPTION_ constants.
local function optionLines()
    return {
        "Track: < " .. Tracks[Settings.trackIndex].name .. " >",
        "Rivals: < " .. Settings.rivalCount .. " >",
    }
end

function SetupScene.enter()
    selectedOption = OPTION_TRACK
end

function SetupScene.draw()
    local width, height = Screen.WIDTH, Screen.HEIGHT
    local previousFont = love.graphics.getFont()
    love.graphics.setColor(WHITE)

    local y = height * 0.12
    local headingFont = Fonts.get(HEADING_FONT_SIZE)
    love.graphics.setFont(headingFont)
    love.graphics.printf("RACE SETUP", 0, y, width, "center")
    y = y + headingFont:getHeight() + 30

    local font = Fonts.get(TEXT_FONT_SIZE)
    local lineHeight = font:getHeight() + LINE_SPACING
    love.graphics.setFont(font)
    love.graphics.printf("Cross the numbered checkpoints in order and finish " .. Tracks[Settings.trackIndex].laps .. " laps before your rivals.", 0, y, width, "center")
    y = y + lineHeight
    love.graphics.printf("Accelerating burns fuel: with an empty tank your thrust drops a lot.", 0, y, width, "center")
    y = y + lineHeight * 2

    for _, line in ipairs(controlLines()) do
        love.graphics.printf(line, 0, y, width, "center")
        y = y + lineHeight
    end
    y = y + lineHeight

    for index, line in ipairs(optionLines()) do
        love.graphics.setColor(index == selectedOption and SELECTED_COLOR or WHITE)
        love.graphics.printf(line, 0, y, width, "center")
        y = y + lineHeight
    end
    love.graphics.setColor(WHITE)
    y = y + lineHeight

    love.graphics.printf("Up / Down to select, Left / Right to change", 0, y, width, "center")
    love.graphics.printf("Enter to start, Esc to go back", 0, y + lineHeight, width, "center")

    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

function SetupScene.keypressed(key)
    if key == "return" or key == "kpenter" or key == "space" then
        Scenes.switch("race")
    elseif key == "escape" then
        Scenes.switch("title")
    elseif key == "up" then
        selectedOption = (selectedOption - 2) % OPTION_COUNT + 1
    elseif key == "down" then
        selectedOption = selectedOption % OPTION_COUNT + 1
    elseif key == "left" or key == "right" then
        local step = key == "left" and -1 or 1
        if selectedOption == OPTION_TRACK then
            Settings.trackIndex = (Settings.trackIndex - 1 + step) % #Tracks + 1
        elseif selectedOption == OPTION_RIVALS then
            Settings.rivalCount = math.max(0, math.min(#Drivers, Settings.rivalCount + step))
        end
    end
end

return SetupScene -- Return the SetupScene table to make the scene available for import and use in other files.