-- Classic: the original circuit with three checkpoints, now with three obstacles.
return {
    name = "Classic",
    laps = 3,
    officialLaps = 15, -- Laps of the official race (provisional)
    start = { x = 1140, y = 750, rotation = 0 }, -- Front row of the grid; rotation 0 faces up
    checkpoints = {
        { x = 700, y = 350 },
        { x = 900, y = 890 },
        { x = 1240, y = 450 },
    },
    -- Pit zone: west of the leg to checkpoint 2, near it
    pit = { x = 560, y = 770, width = 220, height = 90 },
    obstacles = {
        { x = 920, y = 340, width = 100, height = 120 },
        { x = 740, y = 570, width = 120, height = 100 },
        { x = 1090, y = 520, width = 80, height = 90 },
    },
}