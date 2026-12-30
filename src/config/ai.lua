-- Rival AI tuning (base values, for a rival with skill 1). Distances in pixels, speeds in px/s.
return {
    SWITCH_DISTANCE = 60,   -- px: within this distance it starts aiming at the next checkpoint
    STEER_FULL_ANGLE = 0.5, -- radians: angle error at which it steers at full lock
    CORNER_SPEED = 100,     -- px/s: speed it can safely take through a checkpoint
    BRAKE_DECEL = 225,      -- px/s^2: braking power it counts on when planning to slow down
    DRIFT_CORRECTION = 0.35, -- fraction of the angle of the slide it steers against, to make up for the drift
    DRIFT_MIN_SPEED = 30,    -- px/s: below this speed the direction of the movement does not matter
    OBSTACLE_MARGIN = 44,       -- px: clearance it keeps from obstacles when checking if a path is free
    OBSTACLE_INNER_MARGIN = 12, -- px: smaller clearance used for the obstacle it is already hugging
    WAYPOINT_OFFSET = 54,       -- px: how far from an obstacle corner the detour point is placed
    WAYPOINT_RADIUS = 60,       -- px: a detour point closer than this counts as reached
    WAYPOINT_SPEED = 100,       -- px/s: speed it can safely take through a detour point
    DEFAULT_FUEL_PER_LAP = 0.3, -- fraction of the tank it expects to burn in a lap, until it has measured it
    FINISH_MARGIN = 1.1,        -- it wants this much more fuel than it thinks it needs to finish the race
    PIT_NEAR_DISTANCE = 500,    -- px: it takes the chance to stop when it is closer to the pits than this and the fuel is getting low...
    PIT_OPPORTUNITY = 1.2,      -- ...which means less than this many laps of fuel (plus the reserve)
    PIT_TRIP_SPEED = 100,       -- px/s: average speed it counts on to get to the pits, to know how much fuel the trip takes
    HEAT_START = -20,           -- it starts to ease off this far from the warning mark of the heat gauge (negative: before it)...
    HEAT_RANGE = 30,            -- ...heat over which it eases off more and more...
    HEAT_THROTTLE = 0.8,        -- ...down to this point between the throttle that does not heat the engine (0) and full throttle (1)
    LOST_SECONDS = 15,          -- seconds after the same target after which it thinks it is going round in circles
    LOST_WAYPOINT_RADIUS = 20,  -- px: WAYPOINT_RADIUS when it is lost
    PIT_PATIENCE = 6,           -- seconds it waits stopped in the pit zone for nobody to service it, before giving up...
    PIT_COOLDOWN = 5,           -- ...and the seconds it then waits before trying again
    PIT_RESERVE = 5,            -- fuel it wants to have left when it gets to the pits...
    PIT_LAP_MARGIN = 0.25,      -- ...plus this fraction of the fuel of a lap: below that it has to go whatever the distance
    PIT_DECEL = 250,            -- px/s^2: braking power it counts on when it goes to the pits
    PIT_SPEED = 20,             -- px/s: speed it can keep close to the center of the pit zone
    TURN_AROUND_RANGE = 150,    -- px: close to its aim, with the aim not in front of it, it slows down to be able to turn toward it...
    TURN_AROUND_ANGLE = 0.8,    -- radians: ...when the aim is this far from the direction it faces
    TURN_AROUND_SPEED = 70,     -- px/s: ...down to this speed (otherwise it can end up circling around the aim)
}