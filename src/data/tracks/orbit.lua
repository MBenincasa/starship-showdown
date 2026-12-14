-- Orbit: a clockwise loop of five checkpoints around the arena, with an obstacle in the middle and one on most legs.
return {
    name = "Orbit",
    laps = 3,
    officialLaps = 9, -- Laps of the official race (provisional)
    start = { x = 960, y = 760, rotation = 0 }, -- Front row of the grid; rotation 0 faces up
    checkpoints = {
        { x = 960, y = 200 },
        { x = 1500, y = 420 },
        { x = 1300, y = 880 },
        { x = 620, y = 880 },
        { x = 420, y = 420 },
    },
    -- Pit zone: just under the bottom straight, east of the starting grid and after the third checkpoint
    pit = { x = 1040, y = 950, width = 210, height = 80 },
    obstacles = {
        { x = 900, y = 330, width = 120, height = 150 },
        { x = 1350, y = 600, width = 90, height = 100 },
        { x = 470, y = 600, width = 90, height = 100 },
        { x = 700, y = 250, width = 80, height = 80 },
        { x = 1140, y = 250, width = 80, height = 80 },
    },
}