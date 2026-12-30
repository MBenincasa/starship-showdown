-- The race strategies the simulation tool compares on every track (see src/tools/simulator.lua). Each one has a
-- name, the rocket it starts with and its stops in order. For every stop:
--   at      when to stop, as a fraction of the race (0.5 is halfway), so it works with any number of laps
--   fuel    level to fill up to, as a fraction of the tank (full if omitted)
--   rocket  rocket to fit (none to keep the current one)
local Strategies = {
    { name = "1 stop", rocket = "balanced", stops = { { at = 1 / 2 } } },
    { name = "2 stops", rocket = "balanced", stops = { { at = 1 / 3 }, { at = 2 / 3 } } },
    { name = "2 stops, 80% fuel", rocket = "balanced", stops = { { at = 1 / 3, fuel = 0.8 }, { at = 2 / 3, fuel = 0.8 } } },
    { name = "3 stops", rocket = "balanced", stops = { { at = 1 / 4 }, { at = 1 / 2 }, { at = 3 / 4 } } },
    { name = "3 stops, 60% fuel", rocket = "balanced",
        stops = { { at = 1 / 4, fuel = 0.6 }, { at = 1 / 2, fuel = 0.6 }, { at = 3 / 4, fuel = 0.6 } } },
    { name = "2 stops, Sprint at the end", rocket = "balanced",
        stops = { { at = 1 / 3 }, { at = 2 / 3, rocket = "sprint" } } },
    { name = "2 stops, Cruiser at the end", rocket = "balanced",
        stops = { { at = 1 / 3 }, { at = 2 / 3, rocket = "cruiser" } } },
    { name = "Sprint, 3 stops", rocket = "sprint", stops = { { at = 1 / 4 }, { at = 1 / 2 }, { at = 3 / 4 } } },
    { name = "Cruiser, 1 stop", rocket = "cruiser", stops = { { at = 1 / 2 } } },
    { name = "Cruiser, 2 stops", rocket = "cruiser", stops = { { at = 1 / 3 }, { at = 2 / 3 } } },
}

return Strategies
