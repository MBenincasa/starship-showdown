-- Global game constants. No logic here: only values shared across modules.
return {
    -- Playable area, in game units. It is scaled to fit the player's screen (see src/screen.lua),
    -- so the whole arena is always visible and ships can never leave the screen.
    ARENA = { WIDTH = 1920, HEIGHT = 1080 },

    -- Race rules (laps and checkpoints come from the tracks).
    COUNTDOWN_SECONDS = 3, -- Seconds of "3-2-1" before the race starts.
    GO_BANNER_SECONDS = 1, -- Seconds the "GO!" text stays on screen.
    -- Seconds added to the current split time each time the player respawns.
    RESPAWN_PENALTY_SECONDS = 5,

    -- Longest frame time (seconds) the simulation accepts: a lag spike can't make ships skip checkpoints.
    MAX_FRAME_TIME = 1 / 30,

    -- Radius of a checkpoint circle.
    CHECKPOINT_RADIUS = 30,

    -- Starting grid: ships line up in two columns behind the start point.
    GRID = {
        COLUMN_OFFSET = 35, -- Distance of each column from the center
        ROW_SPACING = 60,   -- Distance between rows
        PLAYER_SLOT = 1,    -- Grid slot of the player: 1 is the front row on the left
    },

    -- Rivals: how many take part by default, and the roster they are picked from, in order.
    -- skill (0 to 1) scales a rival's top speed and the speed it takes through checkpoints.
    DEFAULT_RIVALS = 3,
    RIVALS = {
        { name = "Nova",   color = { 1.0, 0.35, 0.35 }, skill = 0.92 },
        { name = "Orion",  color = { 0.4, 0.65, 1.0 },  skill = 0.88 },
        { name = "Vega",   color = { 0.4, 1.0, 0.5 },   skill = 0.84 },
        { name = "Lyra",   color = { 1.0, 0.9, 0.3 },   skill = 0.80 },
        { name = "Atlas",  color = { 0.8, 0.5, 1.0 },   skill = 0.76 },
        { name = "Rigel",  color = { 1.0, 0.6, 0.2 },   skill = 0.72 },
        { name = "Cygnus", color = { 0.3, 1.0, 1.0 },   skill = 0.68 },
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
        RADIUS = 25,            -- px, half the length of the ship: used to keep it inside the arena
        BOUNCE = 0.4,           -- fraction of the speed kept when bouncing off the edge of the arena or an obstacle
        HIT_RADIUS = 18,        -- px, radius of the circle used for collisions with obstacles
    },

    -- Rival AI tuning (base values, for a rival with skill 1).
    RIVAL = {
        SWITCH_DISTANCE = 43,   -- px: within this distance it starts aiming at the next checkpoint
        STEER_FULL_ANGLE = 0.5, -- radians: angle error at which it steers at full lock
        CORNER_SPEED = 100,     -- px/s: speed it can safely take through a checkpoint
        BRAKE_DECEL = 300,      -- px/s^2: braking power it counts on when planning to slow down
        OBSTACLE_MARGIN = 44,       -- px: clearance it keeps from obstacles when checking if a path is free
        OBSTACLE_INNER_MARGIN = 12, -- px: smaller clearance used for the obstacle it is already hugging
        WAYPOINT_OFFSET = 54,       -- px: how far from an obstacle corner the detour point is placed
        WAYPOINT_RADIUS = 60,       -- px: a detour point closer than this counts as reached
        WAYPOINT_SPEED = 100,       -- px/s: speed it can safely take through a detour point
    },
}