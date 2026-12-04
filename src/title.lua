-- Title screen: shown at startup, explains the goal and the controls and lets the player set up the race.
local C = require("src.constants")
local Fonts = require("src.fonts")
local Screen = require("src.screen")
local Settings = require("src.settings")
local Tracks = require("src.tracks")

local Title = {} -- Declaration of an empty table named "Title"

local TITLE_FONT_SIZE = 64
local TEXT_FONT_SIZE = 24
local LINE_SPACING = 6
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
        "R - respawn (+" .. C.RESPAWN_PENALTY_SECONDS .. " seconds penalty)",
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

-- Draws the title screen.
function Title.draw()
    local width, height = Screen.WIDTH, Screen.HEIGHT
    local previousFont = love.graphics.getFont()
    love.graphics.setColor(1, 1, 1)

    local y = height * 0.12
    local titleFont = Fonts.get(TITLE_FONT_SIZE)
    love.graphics.setFont(titleFont)
    love.graphics.printf("STARSHIP SHOWDOWN", 0, y, width, "center")
    y = y + titleFont:getHeight() + 30

    local font = Fonts.get(TEXT_FONT_SIZE)
    local lineHeight = font:getHeight() + LINE_SPACING
    love.graphics.setFont(font)
    love.graphics.printf("Cross the numbered checkpoints in order and finish " .. Tracks[Settings.trackIndex].laps .. " laps before your rivals.", 0, y, width, "center")
    y = y + lineHeight * 2

    for _, line in ipairs(controlLines()) do
        love.graphics.printf(line, 0, y, width, "center")
        y = y + lineHeight
    end
    y = y + lineHeight

    for index, line in ipairs(optionLines()) do
        if index == selectedOption then
            love.graphics.setColor(SELECTED_COLOR)
        else
            love.graphics.setColor(1, 1, 1)
        end
        love.graphics.printf(line, 0, y, width, "center")
        y = y + lineHeight
    end
    love.graphics.setColor(1, 1, 1)
    y = y + lineHeight

    love.graphics.printf("Up / Down to select, Left / Right to change", 0, y, width, "center")
    love.graphics.printf("Enter to start, Esc to quit", 0, y + lineHeight, width, "center")

    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

-- Handles key presses on the title screen. Returns "start" or "quit" when the player asks for it.
function Title.keypressed(key)
    if key == "return" or key == "kpenter" or key == "space" then
        return "start"
    elseif key == "escape" then
        return "quit"
    elseif key == "up" then
        selectedOption = (selectedOption - 2) % OPTION_COUNT + 1
    elseif key == "down" then
        selectedOption = selectedOption % OPTION_COUNT + 1
    elseif key == "left" or key == "right" then
        local step = key == "left" and -1 or 1
        if selectedOption == OPTION_TRACK then
            Settings.trackIndex = (Settings.trackIndex - 1 + step) % #Tracks + 1
        elseif selectedOption == OPTION_RIVALS then
            Settings.rivalCount = math.max(0, math.min(#C.RIVALS, Settings.rivalCount + step))
        end
    end
end

return Title -- Return the Title table to make the module available for import and use in other files.