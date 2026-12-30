-- Race setup scene: explains the goal and the controls and lets the player choose the track, the laps, the rivals and the rocket.
local Race = require("src.config.race")
local Fonts = require("src.fonts")
local Screen = require("src.screen")
local Settings = require("src.settings")
local Rockets = require("src.data.rockets")
local Ship = require("src.sim.ship")
local ShipView = require("src.views.ship_view")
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
local OPTION_LAPS = 2
local OPTION_RIVALS = 3
local OPTION_ROCKET = 4
local OPTION_COUNT = 4
local DIM_COLOR = { 0.6, 0.63, 0.72 }
local PREVIEW_SCALE = 2.2 -- Size of the ship that shows the look of the rocket
local PREVIEW_OFFSET_X = 330 -- Where it is, to the right of the middle of the screen

local selectedOption = OPTION_TRACK -- Option changed by Left / Right

-- Builds the lines that explain the controls.
local function controlLines()
    return {
        "Up / W - accelerate",
        "Down / S - brake",
        "Left / A and Right / D - steer",
        "R - respawn at the last checkpoint (+" .. Race.RESPAWN_PENALTY_SECONDS .. " seconds)",
        "Space (hold) - boost: drains the boost bar and burns more fuel",
        "Q - start the pit stop (slow, inside the PIT area) and leave it: refuel, cool down, change rocket",
        "F - fuel to take at the pits, E - rocket to fit at the pits",
        "Esc - pause menu",
    }
end

local previews = {} -- A ship for every rocket, drawn to show how the rocket looks

-- Draws a ship with the given rocket and its flame at full throttle.
local function drawRocketPreview(rocket, x, y)
    local ship = previews[rocket.id]
    if not ship then
        ship = Ship.new(0, 0, 0, nil, rocket)
        previews[rocket.id] = ship
    end
    ship.flame = 1

    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.scale(PREVIEW_SCALE)
    love.graphics.setColor(WHITE)
    ShipView.draw(ship)
    love.graphics.pop()
end

-- Returns the text for the laps option: a number of laps, or the official race of the track.
local function lapsText()
    local track = Tracks[Settings.trackIndex]
    if Race.LAP_CHOICES[Settings.lapsIndex] == "official" then
        return "Official, " .. track.officialLaps
    end
    return tostring(Race.LAP_CHOICES[Settings.lapsIndex])
end

-- Builds the lines of the race setup, in the same order as the OPTION_ constants.
local function optionLines()
    return {
        "Track: < " .. Tracks[Settings.trackIndex].name .. " >",
        "Laps: < " .. lapsText() .. " >",
        "Rivals: < " .. Settings.rivalCount .. " >",
        "Rocket: < " .. Rockets[Settings.rocketIndex].name .. " >",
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
    love.graphics.printf("Cross the numbered checkpoints in order and finish " .. Settings.getLaps(Tracks[Settings.trackIndex]) .. " laps before your rivals.", 0, y, width, "center")
    y = y + lineHeight
    love.graphics.printf("Accelerating burns fuel: with an empty tank your thrust drops a lot.", 0, y, width, "center")
    y = y + lineHeight * 2

    for _, line in ipairs(controlLines()) do
        love.graphics.printf(line, 0, y, width, "center")
        y = y + lineHeight
    end
    y = y + lineHeight

    local rocketRowY = y
    for index, line in ipairs(optionLines()) do
        if index == OPTION_ROCKET then
            rocketRowY = y
        end
        love.graphics.setColor(index == selectedOption and SELECTED_COLOR or WHITE)
        love.graphics.printf(line, 0, y, width, "center")
        y = y + lineHeight
    end

    local rocket = Rockets[Settings.rocketIndex]
    love.graphics.setColor(DIM_COLOR)
    local preview = Ship.new(0, 0, 0, nil, rocket)
    local topSpeed = preview.maxSpeed
    local boostSeconds = (preview.boostCapacity - preview.boostKickCost) / preview.boostDrain -- A full bar, held down
    love.graphics.printf(string.format("Launch thrust %d, top speed %d, turning %d, grip %.1f, boost %.1f s, fuel use %d%%", rocket.launchThrust,
        math.floor(topSpeed + 0.5), rocket.turnSpeed, rocket.grip, boostSeconds, math.floor(rocket.fuelUse * 100 + 0.5)), 0, y, width, "center")
    y = y + lineHeight
    if Race.LAP_CHOICES[Settings.lapsIndex] == "official" then
        love.graphics.printf("The official race is long: plan your pit stops and the fuel you take", 0, y, width, "center")
        y = y + lineHeight
    end
    drawRocketPreview(rocket, width / 2 + PREVIEW_OFFSET_X, rocketRowY + lineHeight / 2)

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
        elseif selectedOption == OPTION_LAPS then
            Settings.lapsIndex = (Settings.lapsIndex - 1 + step) % #Race.LAP_CHOICES + 1
        elseif selectedOption == OPTION_RIVALS then
            Settings.rivalCount = math.max(0, math.min(#Drivers, Settings.rivalCount + step))
        elseif selectedOption == OPTION_ROCKET then
            Settings.rocketIndex = (Settings.rocketIndex - 1 + step) % #Rockets + 1
        end
    end
end

return SetupScene -- Return the SetupScene table to make the scene available for import and use in other files.