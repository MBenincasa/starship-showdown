-- Orbit: a clockwise loop of five checkpoints around the arena, with an obstacle in the middle and one on most legs.
return {
    name = "Orbit",
    laps = 3,
    fuelFactor = 0.65, -- Multiplies the fuel burnt on this track, so that the official race needs pit stops (provisional)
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
}