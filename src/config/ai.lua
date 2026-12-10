-- Rival AI tuning (base values, for a rival with skill 1). Distances in pixels, speeds in px/s.
return {
    SWITCH_DISTANCE = 43,   -- px: within this distance it starts aiming at the next checkpoint
    STEER_FULL_ANGLE = 0.5, -- radians: angle error at which it steers at full lock
    CORNER_SPEED = 100,     -- px/s: speed it can safely take through a checkpoint
    BRAKE_DECEL = 300,      -- px/s^2: braking power it counts on when planning to slow down
    OBSTACLE_MARGIN = 44,       -- px: clearance it keeps from obstacles when checking if a path is free
    OBSTACLE_INNER_MARGIN = 12, -- px: smaller clearance used for the obstacle it is already hugging
    WAYPOINT_OFFSET = 54,       -- px: how far from an obstacle corner the detour point is placed
    WAYPOINT_RADIUS = 60,       -- px: a detour point closer than this counts as reached
    WAYPOINT_SPEED = 100,       -- px/s: speed it can safely take through a detour point
}
