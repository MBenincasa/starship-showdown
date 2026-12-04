-- Title screen: shown at startup, explains the goal and the controls.
local C = require("src.constants")
local Fonts = require("src.fonts")
local Settings = require("src.settings")

local Title = {} -- Declaration of an empty table named "Title"

local TITLE_FONT_SIZE = 64
local TEXT_FONT_SIZE = 24
local LINE_SPACING = 6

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

-- Draws the title screen.
function Title.draw()
    local width, height = love.graphics.getWidth(), love.graphics.getHeight()
    local previousFont = love.graphics.getFont()
    love.graphics.setColor(1, 1, 1)

    local y = height * 0.15
    local titleFont = Fonts.get(TITLE_FONT_SIZE)
    love.graphics.setFont(titleFont)
    love.graphics.printf("STARSHIP SHOWDOWN", 0, y, width, "center")
    y = y + titleFont:getHeight() + 30

    local font = Fonts.get(TEXT_FONT_SIZE)
    local lineHeight = font:getHeight() + LINE_SPACING
    love.graphics.setFont(font)
    love.graphics.printf("Cross the numbered checkpoints in order and finish " .. C.MAX_LAPS .. " laps before your rivals.", 0, y, width, "center")
    y = y + lineHeight * 2

    for _, line in ipairs(controlLines()) do
        love.graphics.printf(line, 0, y, width, "center")
        y = y + lineHeight
    end
    y = y + lineHeight

    love.graphics.printf("Rivals: < " .. Settings.rivalCount .. " >  (Left / Right to change)", 0, y, width, "center")
    y = y + lineHeight * 2

    love.graphics.printf("Press Enter to start", 0, y, width, "center")
    love.graphics.printf("Esc to quit", 0, y + lineHeight, width, "center")

    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

-- Handles key presses on the title screen. Returns "start" or "quit" when the player asks for it.
function Title.keypressed(key)
    if key == "return" or key == "kpenter" or key == "space" then
        return "start"
    elseif key == "left" then
        Settings.rivalCount = math.max(0, Settings.rivalCount - 1)
    elseif key == "right" then
        Settings.rivalCount = math.min(#C.RIVALS, Settings.rivalCount + 1)
    elseif key == "escape" then
        return "quit"
    end
end

return Title -- Return the Title table to make the module available for import and use in other files.