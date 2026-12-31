-- Imports
local Fonts = require("src.fonts")
local Race = require("src.config.race")
local Screen = require("src.screen")
local Version = require("src.version")

-- Create a table named "Settings" to hold settings-related functions and values.
local Settings = {}

-- Initialize settings variables.
Settings.isMenuOpen = false -- Flag to track if the settings menu is open.
Settings.isMusicEnabled = true -- Flag to track if background music is enabled.
Settings.rivalCount = Race.DEFAULT_RIVALS -- Number of AI rivals in the next races.
Settings.trackIndex = 1 -- Track of the next races (index in src/data/tracks).
Settings.rocketIndex = 2 -- Rocket of the player in the next races (index in src/data/rockets, the balanced one).
Settings.lapsIndex = 2 -- Laps of the next races (index in Race.LAP_CHOICES: 3 laps).
Settings.selectedIndex = 1 -- Menu entry that is currently highlighted.

-- Menu entries, from top to bottom. hint is the key shown on the right: pressing it activates the entry.
local ITEMS = {
    { id = "resume", hint = "Esc" },
    { id = "music", hint = "1" },
    { id = "restart", hint = "2" },
    { id = "menu", hint = "3" },
    { id = "exit", hint = "4" },
}

-- Number keys that activate an entry directly: key -> position in ITEMS.
local SHORTCUTS = { ["1"] = 2, ["2"] = 3, ["3"] = 4, ["4"] = 5 }

-- Layout and colors of the menu panel
local TITLE_FONT_SIZE = 40
local ITEM_FONT_SIZE = 26
local HINT_FONT_SIZE = 18
local PANEL_WIDTH = 460
local PANEL_PADDING = 28
local ROW_PADDING = 12
local ROW_TEXT_MARGIN = 18
local CORNER_RADIUS = 12
local PANEL_COLOR = { 0.08, 0.09, 0.14, 0.96 }
local BORDER_COLOR = { 0.5, 0.55, 0.8 }
local SELECTED_COLOR = { 0.25, 0.3, 0.55, 0.9 }
local TEXT_COLOR = { 0.85, 0.85, 0.9 }
local DIM_COLOR = { 0.55, 0.57, 0.65 }
local SELECTED_TEXT_COLOR = { 1, 1, 1 }

-- Returns the text shown for a menu entry.
local function itemLabel(item)
    if item.id == "resume" then
        return "Resume"
    elseif item.id == "music" then
        return "Music: " .. (Settings.isMusicEnabled and "On" or "Off")
    elseif item.id == "restart" then
        return "Restart Game"
    elseif item.id == "menu" then
        return "Main Menu"
    end
    return "Exit Game"
end

-- Runs the action of a menu entry. Returns "restart" or "menu" when the caller has to do something.
local function activate(item)
    if item.id == "resume" then
        Settings.isMenuOpen = false
    elseif item.id == "music" then
        Settings.isMusicEnabled = not Settings.isMusicEnabled -- Toggle music on/off.
    elseif item.id == "restart" then
        Settings.isMenuOpen = false
        return "restart" -- Ask the caller to restart the game.
    elseif item.id == "menu" then
        Settings.isMenuOpen = false
        return "menu" -- Ask the caller to go back to the title screen.
    elseif item.id == "exit" then
        love.event.quit() -- Exit the game.
    end
end

-- Returns the number of laps of the next race on a track: the official ones or the number chosen in the setup.
function Settings.getLaps(track)
    local choice = Race.LAP_CHOICES[Settings.lapsIndex]
    return choice == "official" and Race.officialLaps(track) or choice
end

-- Define a function to draw the settings menu on the screen.
function Settings:drawSettingsMenu()
    local screenWidth, screenHeight = Screen.WIDTH, Screen.HEIGHT
    local previousFont = love.graphics.getFont()
    local titleFont = Fonts.get(TITLE_FONT_SIZE)
    local itemFont = Fonts.get(ITEM_FONT_SIZE)
    local hintFont = Fonts.get(HINT_FONT_SIZE)

    -- Dim the race behind the menu
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", 0, 0, screenWidth, screenHeight)

    -- Calculate the size of the panel and center it
    local rowHeight = itemFont:getHeight() + ROW_PADDING * 2
    local panelHeight = PANEL_PADDING * 2 + titleFont:getHeight() + 20 + rowHeight * #ITEMS + 20 + hintFont:getHeight()
    local panelX = (screenWidth - PANEL_WIDTH) / 2
    local panelY = (screenHeight - panelHeight) / 2

    love.graphics.setColor(PANEL_COLOR)
    love.graphics.rectangle("fill", panelX, panelY, PANEL_WIDTH, panelHeight, CORNER_RADIUS, CORNER_RADIUS)
    love.graphics.setColor(BORDER_COLOR)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", panelX, panelY, PANEL_WIDTH, panelHeight, CORNER_RADIUS, CORNER_RADIUS)
    love.graphics.setLineWidth(1)

    -- Title
    local y = panelY + PANEL_PADDING
    love.graphics.setFont(titleFont)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf("SETTINGS", panelX, y, PANEL_WIDTH, "center")
    y = y + titleFont:getHeight() + 20

    -- Entries: the selected one has a highlighted bar
    local rowX = panelX + PANEL_PADDING
    local rowWidth = PANEL_WIDTH - PANEL_PADDING * 2
    for index, item in ipairs(ITEMS) do
        local isSelected = index == Settings.selectedIndex
        if isSelected then
            love.graphics.setColor(SELECTED_COLOR)
            love.graphics.rectangle("fill", rowX, y, rowWidth, rowHeight, CORNER_RADIUS / 2, CORNER_RADIUS / 2)
        end

        love.graphics.setFont(itemFont)
        love.graphics.setColor(isSelected and SELECTED_TEXT_COLOR or TEXT_COLOR)
        love.graphics.printf(itemLabel(item), rowX + ROW_TEXT_MARGIN, y + ROW_PADDING, rowWidth - ROW_TEXT_MARGIN * 2, "left")

        love.graphics.setFont(hintFont)
        love.graphics.setColor(DIM_COLOR)
        love.graphics.printf(item.hint, rowX + ROW_TEXT_MARGIN, y + (rowHeight - hintFont:getHeight()) / 2, rowWidth - ROW_TEXT_MARGIN * 2, "right")

        y = y + rowHeight
    end

    -- Reminder of the keys
    y = y + 20
    love.graphics.setFont(hintFont)
    love.graphics.setColor(DIM_COLOR)
    love.graphics.printf("Up / Down to move, Enter to select", panelX, y, PANEL_WIDTH, "center")

    -- The version of the game, under the panel
    love.graphics.setColor(DIM_COLOR)
    love.graphics.printf("Starship Showdown v" .. Version, panelX, panelY + panelHeight + 12, PANEL_WIDTH, "center")

    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

-- Define a function to handle key presses for settings.
-- Returns "restart" or "menu" when the player asks for it, so the caller can do it.
function Settings:keypressed(key)
    if key == "escape" then
        Settings.isMenuOpen = not Settings.isMenuOpen -- Toggle the settings menu open/close when "Esc" is pressed.
        if Settings.isMenuOpen then
            Settings.selectedIndex = 1 -- Start from the first entry every time the menu opens.
        end
        return nil
    end

    if not Settings.isMenuOpen then
        return nil
    end

    -- If the settings menu is open:
    if key == "up" then
        Settings.selectedIndex = (Settings.selectedIndex - 2) % #ITEMS + 1
    elseif key == "down" then
        Settings.selectedIndex = Settings.selectedIndex % #ITEMS + 1
    elseif key == "return" or key == "kpenter" or key == "space" then
        return activate(ITEMS[Settings.selectedIndex])
    elseif key == "left" or key == "right" then
        if ITEMS[Settings.selectedIndex].id == "music" then
            Settings.isMusicEnabled = not Settings.isMusicEnabled -- Left / Right change the music setting too.
        end
    elseif SHORTCUTS[key] then
        Settings.selectedIndex = SHORTCUTS[key]
        return activate(ITEMS[Settings.selectedIndex])
    end
end

-- Return the Settings table to make it accessible for use in other files.
return Settings