-- List of the available tracks, in the order they appear in the menu.
-- Each track is a table with: name, laps (of a short race), lapSeconds (reference lap
-- time of the official race), fuelFactor (how many times faster than normal the
-- fuel burns there), start (x, y, rotation), checkpoints (x, y), pit (x, y, width, height)
-- and, optionally, obstacles (x, y, width, height) and rivalPlans (see src/sim/plan.lua),
-- all in the coordinates of the arena (see src/config/arena.lua).
return {
    require("src.data.tracks.classic"),
    require("src.data.tracks.orbit"),
    require("src.data.tracks.zigzag"),
}