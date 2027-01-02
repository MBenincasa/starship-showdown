-- Orbit: a clockwise loop of five checkpoints around the arena, with an obstacle in the middle and one on most legs.
return {
    name = "Orbit",
    laps = 3,
    lapSeconds = 14.8, -- Reference lap time of the official race, pit stops included: it gives the number of laps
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
    -- How the AI takes every checkpoint, in the order of the checkpoints: dx, dy of the point it aims at from the centre
    -- (px), switch = distance from the checkpoint at which it turns to the next one (px), speed = corner speed at skill 1
    -- (px/s). Found by racing many drivers and rockets and keeping what made them faster: it is not meant to be read
    racingLine = {
        { dx = 8, dy = 12, switch = 91, speed = 166 },
        { dx = -27, dy = -11, switch = 114, speed = 228 },
        { dx = 127, dy = -39, switch = 175, speed = 204 },
        { dx = -150, dy = -15, switch = 30, speed = 60 },
        { dx = 30, dy = -101, switch = 30, speed = 151 },
    },
    -- How the AI leaves the grid (see classic.lua)
    startLine = { via = { x = 815, y = 368, radius = 77 }, dx = 27, dy = 12, switch = 33, speed = 263 },
    -- What the rivals do in the official race, one plan per driver in the order of src/data/drivers.lua (see src/sim/plan.lua)
    rivalPlans = {
        { "balanced", "balanced", "balanced", "balanced", fill = 0.75 }, -- Nova
        { "cruiser", "sprint", "sprint", "sprint", fill = 0.6 }, -- Orion
        { "cruiser", "balanced", "balanced", "balanced", fill = 0.6 }, -- Vega
        { "balanced", "sprint", "sprint", "sprint", fill = 0.6 }, -- Lyra
        { "balanced", "balanced", "balanced", "balanced", fill = 0.6 }, -- Atlas
        { "sprint", "sprint", "sprint", "sprint", fill = 0.6 }, -- Rigel
        { "sprint", "sprint", "sprint", fill = 0.6 }, -- Cygnus
    },
}
