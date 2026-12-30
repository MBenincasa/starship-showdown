-- The race strategies the simulation tool compares on every track (see src/tools/simulator.lua). Each one has a
-- name, the rocket it starts with and its stops in order. For every stop:
--   at      when to stop, as a fraction of the race (0.5 is halfway), so it works with any number of laps
--   fuel    level to fill up to, as a fraction of the tank (full if omitted)
--   rocket  rocket to fit (none to keep the current one)
-- Every rocket with 1, 2 and 3 stops (the player must be free to choose any of them), then a change of rocket.
local Strategies = {
    { name = "Sprint, 1 stop", rocket = "sprint", stops = { { at = 1 / 2 } } },
    { name = "Sprint, 2 stops", rocket = "sprint", stops = { { at = 1 / 3 }, { at = 2 / 3 } } },
    { name = "Sprint, 3 stops", rocket = "sprint", stops = { { at = 1 / 4 }, { at = 1 / 2 }, { at = 3 / 4 } } },
    { name = "Balanced, 1 stop", rocket = "balanced", stops = { { at = 1 / 2 } } },
    { name = "Balanced, 2 stops", rocket = "balanced", stops = { { at = 1 / 3 }, { at = 2 / 3 } } },
    { name = "Balanced, 3 stops", rocket = "balanced", stops = { { at = 1 / 4 }, { at = 1 / 2 }, { at = 3 / 4 } } },
    { name = "Cruiser, 1 stop", rocket = "cruiser", stops = { { at = 1 / 2 } } },
    { name = "Cruiser, 2 stops", rocket = "cruiser", stops = { { at = 1 / 3 }, { at = 2 / 3 } } },
    { name = "Cruiser, 3 stops", rocket = "cruiser", stops = { { at = 1 / 4 }, { at = 1 / 2 }, { at = 3 / 4 } } },
    { name = "Balanced, then Sprint", rocket = "balanced", stops = { { at = 1 / 3 }, { at = 2 / 3, rocket = "sprint" } } },
    { name = "Balanced, then Cruiser", rocket = "balanced", stops = { { at = 1 / 3 }, { at = 2 / 3, rocket = "cruiser" } } },
}

return Strategies
