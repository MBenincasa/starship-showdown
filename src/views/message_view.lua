-- The notifications under the top bar, side by side when there is more than one: what the player has just chosen for the pits, what to do in the
-- pit zone, and the alerts for low fuel and for an engine too hot.
local Fonts = require("src.fonts")
local Parts = require("src.views.hud_parts")
local Hud = require("src.views.hud")
local FuelRange = require("src.views.fuel_range")
local Rockets = require("src.data.rockets")

local Messages = {} -- Declaration of an empty table named "Messages"

-- The band the messages are in: under the top bar, between the standings and the times, above the highest checkpoint
Messages.RECT = { x = 288, y = 124, width = 1344, height = 44 }
Messages.CHOICE_SECONDS = 2 -- How long the notification of a choice stays

local FONT_SIZE = 24
local PADDING = 24 -- px between the text of a message and its sides
local GAP = 12 -- px between two messages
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

-- Returns what to tell a racer now, as a list from left to right of { text, color, isAlert }: the alert of the fuel,
-- then a choice just made or else what to do in the pit zone, then the alert of the heat (the same sides as on the
-- instrument). zone is the pit zone of the track.
function Messages.list(racer, zone)
    local ship = racer.ship
    local choice = choiceMessage(racer)
    local list = {}
    if racer.progress.isFinished then
        return list
    end
    if racer.pitStop.active then
        list[1] = choice -- The pit panel shows the stop, and the alerts have nothing to ask
        return list
    end

    if ship.fuel <= 0 then
        table.insert(list, message("OUT OF FUEL", Parts.ALERT, true))
    elseif FuelRange.isLow(racer) then
        table.insert(list, message("LOW FUEL  -  box this lap", Parts.ALERT, true))
    end
    local hint = not choice and Hud.getPitHint(racer, zone)
    if hint then
        choice = message(hint, Parts.WARNING)
    end
    if choice then
        table.insert(list, choice)
    end
    if ship.heat >= ship:getWarningHeat() then
        table.insert(list, message("ENGINE HOT  -  losing thrust", Parts.HEAT, true))
    end
    return list
end

-- Returns the place of every message of a list: as wide as its text, side by side, centered under the top bar.
function Messages.layout(list)
    local font = Fonts.get(FONT_SIZE)
    local widths, total = {}, GAP * math.max(0, #list - 1)
    for index, current in ipairs(list) do
        widths[index] = font:getWidth(current.text) + PADDING * 2
        total = total + widths[index]
    end

    local band = Messages.RECT
    local x = math.floor(band.x + (band.width - total) / 2)
    local rects = {}
    for index, width in ipairs(widths) do
        rects[index] = { x = x, y = band.y, width = width, height = band.height }
        x = x + width + GAP
    end
    return rects
end

-- Draws the messages of the player. An alert blinks between a panel filled with its color and a dark one.
function Messages.draw(player, zone)
    local list = Messages.list(player, zone)
    if #list == 0 then
        return
    end

    local previousFont = love.graphics.getFont()
    local isBlinkOn = math.floor(player.ship.clock * BLINKS_PER_SECOND * 2) % 2 == 0
    local textY = (Messages.RECT.height - Fonts.get(FONT_SIZE):getHeight()) / 2
    for index, rect in ipairs(Messages.layout(list)) do
        local current = list[index]
        local isFilled = current.isAlert and isBlinkOn
        Parts.beginPanel(rect, { player }, current.color)
        if isFilled then
            Parts.color(current.color)
            love.graphics.rectangle("fill", rect.x, rect.y, rect.width, rect.height, 10, 10)
        end
        Parts.text(current.text, rect.x, rect.y + textY, FONT_SIZE, isFilled and DARK_TEXT or current.color, "center",
            rect.width)
        Parts.endPanel()
    end
    love.graphics.setFont(previousFont) -- Restore the font used by the rest of the game
end

return Messages -- Return the Messages table to make the module available for import and use in other files.
