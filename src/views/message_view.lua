-- The notifications under the top bar, one at a time: what the player has just chosen for the pits, what to do in the
-- pit zone, and the alerts for low fuel and for an engine too hot.
local Fonts = require("src.fonts")
local Parts = require("src.views.hud_parts")
local Hud = require("src.views.hud")
local FuelRange = require("src.views.fuel_range")
local Rockets = require("src.data.rockets")

local Messages = {} -- Declaration of an empty table named "Messages"

Messages.RECT = { x = 680, y = 124, width = 560, height = 44 } -- Under the top bar, above the highest checkpoint
Messages.CHOICE_SECONDS = 2 -- How long the notification of a choice stays

local FONT_SIZE = 24
local BLINKS_PER_SECOND = 2
local DARK_TEXT = { 0.05, 0.06, 0.1 } -- On a panel filled with the color of the message

-- What has been seen of every racer: its choices for the pits and the notification of the last change. It is forgotten
-- with the racer.
local memory = setmetatable({}, { __mode = "k" })

local function message(text, color, isAlert)
    return { text = text, color = color, isAlert = isAlert }
end

-- Returns the notification of a choice for the pits made a moment ago, or nil. The time is the clock of the ship.
local function choiceMessage(racer)
    local ship, commands = racer.ship, racer.commands
    if not commands then
        return nil
    end

    local seen = memory[racer]
    if not seen then -- The first choices are the starting ones, not a change
        memory[racer] = { fill = commands.pitFuel, rocket = commands.pitRocket }
        return nil
    end

    if commands.pitFuel ~= seen.fill then
        seen.fill, seen.changed, seen.since = commands.pitFuel, "fill", ship.clock
    elseif commands.pitRocket ~= seen.rocket then
        seen.rocket, seen.changed, seen.since = commands.pitRocket, "rocket", ship.clock
    end
    if not seen.changed or ship.clock - seen.since >= Messages.CHOICE_SECONDS then
        return nil
    end

    if seen.changed == "fill" then
        local laps = FuelRange.get(racer).fillLaps
        local text = "FUEL AT THE STOP: " .. math.floor((seen.fill or 0) * 100 + 0.5) .. "%"
        return message(laps and text .. string.format("  -  %.1f laps", laps) or text, Parts.FUEL)
    end
    local rocket = seen.rocket and Rockets.find(seen.rocket) or ship.rocket
    local text = rocket == ship.rocket and "ROCKET AT THE STOP: keep " or "ROCKET AT THE STOP: "
    return message(text .. rocket.name, rocket.color)
end

-- Returns what to tell a racer now ({ text, color, isAlert }), or nil. A choice just made comes first, then the pit
-- zone, then the fuel and then the heat. zone is the pit zone of the track.
function Messages.get(racer, zone)
    local ship = racer.ship
    local choice = choiceMessage(racer)
    if racer.progress.isFinished then
        return nil
    end
    if choice then
        return choice
    end
    if racer.pitStop.active then
        return nil -- The pit panel shows the stop
    end

    local hint = Hud.getPitHint(racer, zone)
    if hint then
        return message(hint, Parts.WARNING)
    end
    if ship.fuel <= 0 then
        return message("OUT OF FUEL", Parts.ALERT, true)
    end
    if FuelRange.isLow(racer) then
        return message("LOW FUEL  -  box this lap", Parts.ALERT, true)
    end
    if ship.heat >= ship:getWarningHeat() then
        return message("ENGINE HOT  -  losing thrust", Parts.HEAT, true)
    end
    return nil
end

-- Draws the message of the player. An alert blinks between a panel filled with its color and a dark one.
function Messages.draw(player, zone)
    local current = Messages.get(player, zone)
    if not current then
        return
    end

    local previousFont = love.graphics.getFont()
    local rect = Messages.RECT
    local isFilled = current.isAlert and math.floor(player.ship.clock * BLINKS_PER_SECOND * 2) % 2 == 0
    Parts.beginPanel(rect, { player }, current.color)
    if isFilled then
        Parts.color(current.color)
        love.graphics.rectangle("fill", rect.x, rect.y, rect.width, rect.height, 10, 10)
    end
    Parts.text(current.text, rect.x, rect.y + (rect.height - Fonts.get(FONT_SIZE):getHeight()) / 2, FONT_SIZE,
        isFilled and DARK_TEXT or current.color, "center", rect.width)
    Parts.endPanel()
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

return Messages -- Return the Messages table to make the module available for import and use in other files.
