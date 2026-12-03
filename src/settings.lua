-- Create a table named "Settings" to hold settings-related functions and values.
local Settings = {}

local MENU_FONT_SIZE = 24
local menuFont -- Created lazily on first draw, then reused

local function getMenuFont()
    menuFont = menuFont or love.graphics.newFont(MENU_FONT_SIZE)
    return menuFont
end

-- Initialize settings variables.
Settings.isMenuOpen = false -- Flag to track if the settings menu is open.
Settings.isMusicEnabled = true -- Flag to track if background music is enabled.

-- Define a function to draw the settings menu on the screen.
function Settings:drawSettingsMenu()
    love.graphics.setColor(1, 1, 1) -- Set text color to white.

    local windowWidth, windowHeight = love.graphics.getWidth(), love.graphics.getHeight()
    local menuTitle = "Settings Menu"
    local optionToggleMusic = "1. Toggle Music: " .. (Settings.isMusicEnabled and "On" or "Off")
    local optionRestartGame = "2. Restart Game"
    local optionExitGame = "3. Exit Game"

    -- Calculate text dimensions
    local previousFont = love.graphics.getFont()
    local font = getMenuFont()
    love.graphics.setFont(font)

    local textHeight = font:getHeight()
    local titleWidth = font:getWidth(menuTitle)
    local optionWidth = math.max(
        font:getWidth(optionToggleMusic),
        font:getWidth(optionRestartGame),
        font:getWidth(optionExitGame)
    )

    -- Calculate positions for centering
    local titleX = (windowWidth - titleWidth) / 2
    local startY = (windowHeight - textHeight * 3) / 2 -- Center vertically

    love.graphics.print(menuTitle, titleX, startY) -- Draw the title of the settings menu.
    love.graphics.print(optionToggleMusic, (windowWidth - optionWidth) / 2, startY + textHeight) -- Display the option to toggle music on/off.
    love.graphics.print(optionRestartGame, (windowWidth - optionWidth) / 2, startY + textHeight * 2) -- Display the option to restart the game.
    love.graphics.print(optionExitGame, (windowWidth - optionWidth) / 2, startY + textHeight * 3) -- Display the option to exit the game.

    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

-- Define a function to handle key presses for settings.
-- Returns "restart" when the player asks to restart the game, so the caller can do it.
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
            love.event.quit() -- Exit the game when "3" is pressed.
        end
    end
end

-- Return the Settings table to make it accessible for use in other files.
return Settings