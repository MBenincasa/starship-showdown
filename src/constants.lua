-- Global game constants. No logic here: only values shared across modules.
return {
    -- Where ships spawn at the start and after a respawn.
    SPAWN = { x = 640, y = 600 },

    -- Race rules.
    MAX_LAPS = 3,
    COUNTDOWN_SECONDS = 3, -- Seconds of "3-2-1" before the race starts.
    GO_BANNER_SECONDS = 1, -- Seconds the "GO!" text stays on screen.
    -- Seconds added to the current split time each time the player respawns.
    RESPAWN_PENALTY_SECONDS = 5,

    -- Longest frame time (seconds) the simulation accepts: a lag spike can't make ships skip checkpoints.
    MAX_FRAME_TIME = 1 / 30,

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

    -- Rival AI tuning (distances in pixels, speeds in px/s).
    RIVAL = {
        CORRECTION_MAX_DISTANCE = 310, -- within this distance it steers by its actual moving direction...
        CORRECTION_MIN_DISTANCE = 40,  -- ...down to this distance...
        CORRECTION_MIN_SPEED = 90,     -- ...but only when faster than this
        SWITCH_DISTANCE = 43,          -- within this distance it starts aiming at the next checkpoint
        BRAKE_FAR_MAX_DISTANCE = 170,  -- brakes from this distance...
        BRAKE_NEAR_DISTANCE = 70,      -- ...down to this one if faster than BRAKE_FAR_SPEED
        BRAKE_FAR_SPEED = 110,
        BRAKE_NEAR_SPEED = 60,         -- below BRAKE_NEAR_DISTANCE it brakes if faster than this
    },
}