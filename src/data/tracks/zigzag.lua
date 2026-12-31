-- Zigzag: three diagonal legs across the arena, then a long straight back to the start.
-- Three obstacles sit in a row where the legs cross.
return {
    name = "Zigzag",
    laps = 2,
    lapSeconds = 18.8, -- Reference lap time of the official race, pit stops included: it gives the number of laps
    fuelFactor = 0.66, -- Multiplies the fuel burnt on this track, so that the official race needs pit stops (provisional)
    start = { x = 300, y = 700, rotation = 0.197 }, -- Front row of the grid, facing the first checkpoint
    checkpoints = {
        { x = 400, y = 200 },
        { x = 800, y = 880 },
        { x = 1200, y = 200 },
        { x = 1600, y = 880 },
    },
    -- Pit zone: along the eastern leg, from checkpoint 3 down to checkpoint 4
    pit = { x = 1480, y = 500, width = 140, height = 300 },
    obstacles = {
        { x = 555, y = 490, width = 90, height = 100 },
        { x = 950, y = 490, width = 100, height = 100 },
        { x = 1360, y = 490, width = 90, height = 100 },
    },
    -- How the AI takes every checkpoint (see orbit.lua)
    racingLine = {
        { dx = 4, dy = 12, switch = 99, speed = 60 },
        { dx = 18, dy = -11, switch = 79, speed = 253 },
        { dx = 0, dy = 36, switch = 98, speed = 60 },
        { dx = -17, dy = -8, switch = 85, speed = 60 },
    },
    -- What the rivals do in the official race, one plan per driver in the order of src/data/drivers.lua (see src/sim/plan.lua)
    rivalPlans = {
        { "sprint", "sprint", "sprint", "sprint", fill = 0.6 }, -- Nova
        { "cruiser", "sprint", "sprint", "sprint", fill = 0.6 }, -- Orion
        { "cruiser", "cruiser", "sprint", "sprint", fill = 0.6 }, -- Vega
        { "sprint", "sprint", "sprint", fill = 0.75 }, -- Lyra
        { "sprint", "sprint", "sprint", "balanced", fill = 0.6 }, -- Atlas
        { "cruiser", "cruiser", "cruiser", fill = 0.6 }, -- Rigel
        { "balanced", "sprint", "sprint", "sprint", fill = 0.6 }, -- Cygnus
    },
}
