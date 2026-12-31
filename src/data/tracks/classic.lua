-- Classic: the original circuit with three checkpoints, now with three obstacles.
return {
    name = "Classic",
    laps = 3,
    lapSeconds = 10.2, -- Reference lap time of the official race, pit stops included: it gives the number of laps
    fuelFactor = 0.6, -- Multiplies the fuel burnt on this track, so that the official race needs pit stops (provisional)
    start = { x = 1140, y = 750, rotation = 0 }, -- Front row of the grid; rotation 0 faces up
    checkpoints = {
        { x = 700, y = 350 },
        { x = 900, y = 890 },
        { x = 1240, y = 450 },
    },
    -- Pit zone: after checkpoint 1, along the way to checkpoint 2 that goes above the middle obstacle
    pit = { x = 600, y = 425, width = 300, height = 120 },
    obstacles = {
        { x = 920, y = 340, width = 100, height = 120 },
        { x = 740, y = 570, width = 120, height = 100 },
        { x = 1090, y = 520, width = 80, height = 90 },
    },
    -- How the AI takes every checkpoint (see orbit.lua)
    racingLine = {
        { dx = 4, dy = 13, switch = 91, speed = 63 },
        { dx = -13, dy = -21, switch = 85, speed = 204 },
        { dx = 11, dy = 150, switch = 217, speed = 218 },
    },
    -- How the AI leaves the grid: from a standstill the racing line is not the fastest way to the first checkpoint. It goes
    -- through the via point (absolute, radius px) and takes the checkpoint as said here instead
    startLine = { via = { x = 894, y = 462, radius = 81 }, dx = 77, dy = 17, switch = 155, speed = 91 },
    -- What the rivals do in the official race, one plan per driver in the order of src/data/drivers.lua (see src/sim/plan.lua)
    rivalPlans = {
        { "cruiser", "cruiser", "cruiser", "cruiser", fill = 0.6 }, -- Nova
        { "cruiser", "balanced", "balanced", fill = 0.6 }, -- Orion
        { "cruiser", "cruiser", "cruiser", fill = 0.6 }, -- Vega
        { "balanced", "balanced", "balanced", fill = 0.6 }, -- Lyra
        { "balanced", "balanced", "balanced", "balanced", fill = 0.6 }, -- Atlas
        { "sprint", "sprint", "balanced", "balanced", fill = 0.6 }, -- Rigel
        { "sprint", "balanced", "balanced", "balanced", fill = 0.6 }, -- Cygnus
    },
}
