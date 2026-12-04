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

    -- Ship handling (distances in pixels, speeds in px/s).
    SHIP = {
        ACCELERATION = 400,     -- px/s^2 of thrust along the heading
        MAX_SPEED = 300,        -- hard speed limit
        DRAG = 1.2,             -- 1/s, how fast the ship slows down along its heading
        GRIP = 5,               -- 1/s, how fast sideways sliding fades: higher = more grip, lower = more drift
        BRAKE = 500,            -- px/s^2 removed from the speed while braking
        TURN_SPEED = 200,       -- degrees/s, maximum turn rate when slow
        TURN_SPEED_LOSS = 0.35, -- fraction of the turn rate lost at top speed
        TURN_RESPONSE = 12,     -- 1/s, how quickly the turn rate follows the steering (lower = more inertia)
    },

    -- Rival AI tuning.
    RIVAL = {
        SWITCH_DISTANCE = 43,   -- px: within this distance it starts aiming at the next checkpoint
        STEER_FULL_ANGLE = 0.5, -- radians: angle error at which it steers at full lock
        CORNER_SPEED = 100,     -- px/s: speed it can safely take through a checkpoint
        BRAKE_DECEL = 300,      -- px/s^2: braking power it counts on when planning to slow down
    },
}