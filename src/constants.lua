-- Global game constants. No logic here: only values shared across modules.
return {
    -- Where ships spawn at the start and after a respawn.
    SPAWN = { x = 640, y = 600 },

    -- Race rules.
    MAX_LAPS = 3,
    -- Multiplier applied to a single frame's dt when the player respawns.
    RESPAWN_PENALTY_FACTOR = 50,

    -- Checkpoints, in the order they must be crossed.
    CHECKPOINT_RADIUS = 30,
    CHECKPOINTS = {
        { x = 200, y = 200 },
        { x = 400, y = 740 },
        { x = 740, y = 300 },
    },

    -- Ship physics.
    SHIP = {
        ACCELERATION = 160,
        MAX_SPEED = 240,
        FRICTION = 0.5,
        TURN_SPEED = 90, -- degrees per second
    },
}