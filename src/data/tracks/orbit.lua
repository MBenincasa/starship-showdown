-- Orbit: a clockwise loop of five checkpoints around the arena, with an obstacle in the middle and one on most legs.
return {
    name = "Orbit",
    laps = 3,
    lapSeconds = 16.2, -- Reference lap time of the official race, pit stops included: it gives the number of laps
    fuelFactor = 0.58, -- Multiplies the fuel burnt on this track, so that the official race needs pit stops (provisional)
    start = { x = 960, y = 760, rotation = 0 }, -- Front row of the grid; rotation 0 faces up
    checkpoints = {
        { x = 960, y = 200 },
        { x = 1500, y = 420 },
        { x = 1300, y = 880 },
        { x = 620, y = 880 },
        { x = 420, y = 420 },
    },
    -- Pit zone: along the western leg, from checkpoint 4 up to checkpoint 5
    pit = { x = 330, y = 500, width = 120, height = 300 },
    obstacles = {
        { x = 900, y = 330, width = 120, height = 150 },
        { x = 1350, y = 600, width = 90, height = 100 },
        { x = 470, y = 600, width = 90, height = 100 },
        { x = 700, y = 250, width = 80, height = 80 },
        { x = 1140, y = 250, width = 80, height = 80 },
    },
    -- What the rivals do in the official race, one plan per driver in the order of src/data/drivers.lua (see src/sim/plan.lua)
    rivalPlans = {
        { "balanced", "balanced", "balanced", "balanced", fill = 0.6 }, -- Nova
        { "balanced", "sprint", "balanced", "balanced", fill = 0.6 }, -- Orion
        { "balanced", "sprint", "sprint", "sprint", fill = 0.6 }, -- Vega
        { "balanced", "balanced", "balanced", "balanced" }, -- Lyra
        { "sprint", "sprint", "balanced", "balanced", fill = 0.6 }, -- Atlas
        { "sprint", "sprint", "balanced", fill = 0.6 }, -- Rigel
        { "cruiser", "balanced", "sprint", "sprint", fill = 0.6 }, -- Cygnus
    },
}
