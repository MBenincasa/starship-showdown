-- Title scene: the game's name and the main menu.
local Fonts = require("src.fonts")
local Screen = require("src.screen")
local Scenes = require("src.scenes.manager")
local Version = require("src.version")

local TitleScene = {} -- Declaration of an empty table named "TitleScene"

local TITLE_FONT_SIZE = 72
local ITEM_FONT_SIZE = 32
local HINT_FONT_SIZE = 20
local ITEM_SPACING = 14
local WHITE = { 1, 1, 1 }
local SELECTED_COLOR = { 1, 0.9, 0.3 }
local DIM_COLOR = { 0.6, 0.63, 0.72 }

local ITEMS = { "Play", "Quit" }
local selectedIndex = 1

function TitleScene.enter()
    selectedIndex = 1
end

function TitleScene.draw()
    local previousFont = love.graphics.getFont()
    local titleFont = Fonts.get(TITLE_FONT_SIZE)
    local itemFont = Fonts.get(ITEM_FONT_SIZE)
    local hintFont = Fonts.get(HINT_FONT_SIZE)

    local y = Screen.HEIGHT * 0.28
    love.graphics.setFont(titleFont)
    love.graphics.setColor(WHITE)
    love.graphics.printf("STARSHIP SHOWDOWN", 0, y, Screen.WIDTH, "center")
    y = y + titleFont:getHeight() + 80

    love.graphics.setFont(itemFont)
    for index, item in ipairs(ITEMS) do
        love.graphics.setColor(index == selectedIndex and SELECTED_COLOR or WHITE)
        love.graphics.printf(item, 0, y, Screen.WIDTH, "center")
        y = y + itemFont:getHeight() + ITEM_SPACING
    end

    love.graphics.setFont(hintFont)
    love.graphics.setColor(DIM_COLOR)
    love.graphics.printf("Up / Down to select, Enter to confirm", 0, Screen.HEIGHT - 60, Screen.WIDTH, "center")
    love.graphics.printf("F9 - simulation tool", 0, Screen.HEIGHT - 60, Screen.WIDTH - 30, "right")
    love.graphics.printf("v" .. Version, 30, Screen.HEIGHT - 60, 400, "left")

    love.graphics.setColor(WHITE)
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

function TitleScene.keypressed(key)
    if key == "up" then
        selectedIndex = (selectedIndex - 2) % #ITEMS + 1
    elseif key == "down" then
        selectedIndex = selectedIndex % #ITEMS + 1
    elseif key == "return" or key == "kpenter" or key == "space" then
        if ITEMS[selectedIndex] == "Play" then
            Scenes.switch("setup")
        else
            love.event.quit()
        end
    elseif key == "f9" then
        Scenes.switch("simulation")
    elseif key == "escape" then
        love.event.quit()
    end
end

return TitleScene -- Return the TitleScene table to make the scene available for import and use in other files.