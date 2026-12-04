-- List of the available tracks, in the order they appear in the menu.
-- Each track is a table with: name, laps, start (x, y, rotation) and checkpoints (x, y),
-- all in the coordinates of the arena (see ARENA in src/constants.lua).
return {
    require("src.tracks.classic"),
    require("src.tracks.orbit"),
    require("src.tracks.zigzag"),
}