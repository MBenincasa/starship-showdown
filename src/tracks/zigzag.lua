-- Zigzag: three diagonal legs across the arena, then a long straight back to the start.
return {
    name = "Zigzag",
    laps = 2,
    start = { x = 300, y = 700, rotation = 0.197 }, -- Front row of the grid, facing the first checkpoint
    checkpoints = {
        { x = 400, y = 200 },
        { x = 800, y = 880 },
        { x = 1200, y = 200 },
        { x = 1600, y = 880 },
    },
}