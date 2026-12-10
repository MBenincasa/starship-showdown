-- List of the available tracks, in the order they appear in the menu.
-- Each track is a table with: name, laps, start (x, y, rotation) and checkpoints (x, y),
-- all in the coordinates of the arena (see src/config/arena.lua).
return {
    require("src.data.tracks.classic"),
    require("src.data.tracks.orbit"),
    require("src.data.tracks.zigzag"),
}
