-- Draws the on-screen information of the race: standings, top bar, lap times, instrument, boost bar, pit plan,
-- countdown and results.
local Fonts = require("src.fonts")
local Screen = require("src.screen")
local Instrument = require("src.views.instrument_view")
local PitPlan = require("src.views.pit_plan_view")
local TopBar = require("src.views.top_bar_view")
local StandingsView = require("src.views.standings_view")
local LapTimes = require("src.views.lap_times_view")
local BoostView = require("src.views.boost_view")
local PitStop = require("src.sim.pit_stop")
local Pit = require("src.config.pit")

local Hud = {} -- Declaration of an empty table named "Hud"

-- Layout and colors
local BANNER_FONT_SIZE = 96 -- Size of the countdown numbers and of "GO!"
local RESULTS_FONT_SIZE = 28 -- Size of the results text
local RESULTS_PADDING = 30 -- Space between the results text and the edge of its panel

local WHITE = { 1, 1, 1 }

local formatTime = require("src.util.time") -- Formats a time in seconds, for example 1:05.250

-- Draws the HUD for the player, given the racers sorted by position.
function Hud.draw(player, standings)
    local previousFont = love.graphics.getFont()

    StandingsView.draw(player, standings)
    LapTimes.draw(player, standings)
    Instrument.draw(player, standings)
    BoostView.draw(player, standings)
    PitPlan.draw(player, standings)
    TopBar.draw(player, standings)

    love.graphics.setColor(WHITE)
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

-- Returns what to tell a racer that is inside the pit zone and is not being serviced, or nil outside of it.
function Hud.getPitHint(racer, zone)
    local ship = racer.ship
    if racer.pitStop.active or racer.progress.isFinished or not PitStop.isInside(zone, ship) then
        return nil
    end
    if ship:getSpeed() >= Pit.MAX_SPEED then
        return "PIT - slow down to stop"
    end
    if racer.commands and PitStop.hasWork(ship, racer.commands) then
        return "PIT - press Q to start the stop"
    end
    return "PIT - nothing to do"
end

-- Draws a big text at the center of the screen (countdown numbers and "GO!").
function Hud.drawBanner(text)
    local previousFont = love.graphics.getFont()
    local font = Fonts.get(BANNER_FONT_SIZE)
    love.graphics.setFont(font)
    love.graphics.setColor(WHITE)
    love.graphics.printf(text, 0, (Screen.HEIGHT - font:getHeight()) / 2, Screen.WIDTH, "center")
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

-- Draws the results panel shown when the player has finished the race.
function Hud.drawResults(standings)
    local allFinished = true
    for _, racer in ipairs(standings) do
        if not racer.progress.isFinished then
            allFinished = false
        end
    end

    local lines = {
        { text = allFinished and "RACE FINISHED" or "YOU FINISHED", color = WHITE },
    }
    for position, racer in ipairs(standings) do
        local progress = racer.progress
        local result = progress.isFinished and formatTime(progress:getTotalTime()) or "racing..."
        table.insert(lines, { text = position .. ". " .. racer.name .. " - " .. result, color = racer.color })
    end
    table.insert(lines, { text = "", color = WHITE })
    table.insert(lines, { text = "Press Enter to race again, or Esc for the menu", color = WHITE })

    local previousFont = love.graphics.getFont()
    local font = Fonts.get(RESULTS_FONT_SIZE)
    love.graphics.setFont(font)

    local lineHeight = font:getHeight()
    local textWidth = 0
    for _, line in ipairs(lines) do
        textWidth = math.max(textWidth, font:getWidth(line.text))
    end
    local panelWidth = textWidth + RESULTS_PADDING * 2
    local panelHeight = lineHeight * #lines + RESULTS_PADDING * 2
    local panelX = (Screen.WIDTH - panelWidth) / 2
    local panelY = (Screen.HEIGHT - panelHeight) / 2

    love.graphics.setColor(0, 0, 0, 0.8)
    love.graphics.rectangle("fill", panelX, panelY, panelWidth, panelHeight, 8, 8)
    for index, line in ipairs(lines) do
        love.graphics.setColor(line.color)
        love.graphics.printf(line.text, panelX, panelY + RESULTS_PADDING + (index - 1) * lineHeight, panelWidth, "center")
    end

    love.graphics.setColor(WHITE)
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

return Hud -- Return the Hud table to make the module available for import and use in other files.