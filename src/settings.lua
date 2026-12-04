-- Imports
local Fonts = require("src.fonts")
local C = require("src.constants")
local Screen = require("src.screen")

-- Create a table named "Settings" to hold settings-related functions and values.
local Settings = {}

-- Initialize settings variables.
Settings.isMenuOpen = false -- Flag to track if the settings menu is open.
Settings.isMusicEnabled = true -- Flag to track if background music is enabled.
Settings.rivalCount = C.DEFAULT_RIVALS -- Number of AI rivals in the next races.
Settings.trackIndex = 1 -- Track of the next races (index in src/tracks).

local MENU_FONT_SIZE = 24

-- Define a function to draw the settings menu on the screen.
function Settings:drawSettingsMenu()
    local windowWidth, windowHeight = Screen.WIDTH, Screen.HEIGHT

    -- Dim the race behind the menu
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", 0, 0, windowWidth, windowHeight)
    love.graphics.setColor(1, 1, 1) -- Set text color to white.

    local menuTitle = "Settings Menu"
    local options = {
        "1. Toggle Music: " .. (Settings.isMusicEnabled and "On" or "Off"),
        "2. Restart Game",
        "3. Main Menu",
        "4. Exit Game",
    }

    local previousFont = love.graphics.getFont()
    local font = Fonts.get(MENU_FONT_SIZE)
    love.graphics.setFont(font)

    -- Calculate text dimensions
    local textHeight = font:getHeight()
    local optionWidth = 0
    for _, option in ipairs(options) do
        optionWidth = math.max(optionWidth, font:getWidth(option))
    end

    -- Calculate positions for centering
    local titleX = (windowWidth - font:getWidth(menuTitle)) / 2
    local optionX = (windowWidth - optionWidth) / 2
    local startY = (windowHeight - textHeight * (#options + 1)) / 2 -- Center vertically

    love.graphics.print(menuTitle, titleX, startY) -- Draw the title of the settings menu.
    for index, option in ipairs(options) do
        love.graphics.print(option, optionX, startY + textHeight * index)
    end

    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

-- Define a function to handle key presses for settings.
-- Returns "restart" or "menu" when the player asks for it, so the caller can do it.
function Settings:keypressed(key)
    if key == "escape" then
        Settings.isMenuOpen = not Settings.isMenuOpen -- Toggle the settings menu open/close when "Esc" is pressed.
    elseif Settings.isMenuOpen then
        -- If the settings menu is open:
        if key == "1" then
            Settings.isMusicEnabled = not Settings.isMusicEnabled -- Toggle music on/off when "1" is pressed.
        elseif key == "2" then
            Settings.isMenuOpen = false
            return "restart" -- Ask the caller to restart the game when "2" is pressed.
        elseif key == "3" then
            Settings.isMenuOpen = false
            return "menu" -- Ask the caller to go back to the title screen when "3" is pressed.
        elseif key == "4" then
            love.event.quit() -- Exit the game when "4" is pressed.
        end
    end
end

-- Return the Settings table to make it accessible for use in other files.
return Settings