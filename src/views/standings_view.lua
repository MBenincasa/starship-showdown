-- The standings at the top left, as a tower of racing games: position, color, short name and rocket of every racer.
-- The middle column is the gap from the leader, updated at every checkpoint, or else says who leads, who is in the pits
-- and who has finished.
local Parts = require("src.views.hud_parts")
local Standings = require("src.sim.standings")

local StandingsView = {} -- Declaration of an empty table named "StandingsView"

-- Layout, in px
local X, Y, WIDTH = 20, 20, 250
local PADDING = 8 -- Above the first row and below the last one
local ROW_HEIGHT = 30
local FONT_SIZE = 20
local BADGE_RADIUS = 10
local NAME_LETTERS = 3 -- How much of a name the tower shows

local HIGHLIGHT_ALPHA = 0.14 -- Of the band behind the row of the player

-- Returns the place the tower takes with the given number of racers.
function StandingsView.getRect(count)
    return { x = X, y = Y, width = WIDTH, height = PADDING * 2 + ROW_HEIGHT * count }
end

-- Returns the gap of a racer from the leader as the tower writes it, empty if there is none yet.
local function gapText(leader, racer)
    local seconds, laps = Standings.getGap(leader, racer)
    if laps then
        return "+" .. laps .. (laps == 1 and " LAP" or " LAPS")
    end
    return seconds and string.format("+%.1f", seconds) or ""
end

-- Returns one row for every racer, given the racers sorted by position.
function StandingsView.getRows(player, standings)
    local rows = {}
    for position, racer in ipairs(standings) do
        local note = position == 1 and "Leader" or gapText(standings[1], racer)
        if racer.progress.isFinished then
            note = "FIN"
        elseif racer.pitStop.active then
            note = "PIT"
        end
        rows[position] = {
            position = position, name = racer.name:sub(1, NAME_LETTERS):upper(), color = racer.color,
            rocket = racer.ship.rocket, note = note, isPlayer = racer == player,
        }
    end
    return rows
end

function StandingsView.draw(player, standings)
    local rect = StandingsView.getRect(#standings)
    Parts.beginPanel(rect, standings)

    for index, row in ipairs(StandingsView.getRows(player, standings)) do
        local y = rect.y + PADDING + (index - 1) * ROW_HEIGHT
        if row.isPlayer then
            Parts.color(Parts.WHITE, HIGHLIGHT_ALPHA)
            love.graphics.rectangle("fill", rect.x + 5, y + 1, rect.width - 10, ROW_HEIGHT - 2, 5, 5)
        end

        Parts.text(tostring(row.position), rect.x + 8, y + 3, FONT_SIZE, Parts.DIM, "center", 24)
        Parts.color(row.color)
        love.graphics.rectangle("fill", rect.x + 38, y + 6, 5, ROW_HEIGHT - 12)
        Parts.text(row.name, rect.x + 52, y + 3, FONT_SIZE, row.color)
        local noteColor = row.note == "PIT" and Parts.WARNING or (row.note:sub(1, 1) == "+" and Parts.WHITE or Parts.DIM)
        Parts.text(row.note, rect.x + 100, y + 3, FONT_SIZE, noteColor, "right", 106)
        Parts.badge(rect.x + rect.width - 28, y + ROW_HEIGHT / 2, BADGE_RADIUS, row.rocket)
    end
    Parts.endPanel()
end

return StandingsView -- Return the StandingsView table to make the module available for import and use in other files.
