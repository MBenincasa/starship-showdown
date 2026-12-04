-- Orbit: a clockwise loop of five checkpoints around the arena.
return {
    name = "Orbit",
    laps = 3,
    start = { x = 960, y = 760, rotation = 0 }, -- Front row of the grid; rotation 0 faces up
    checkpoints = {
        { x = 960, y = 200 },
        { x = 1500, y = 420 },
        { x = 1300, y = 880 },
        { x = 620, y = 880 },
        { x = 420, y = 420 },
    },
}