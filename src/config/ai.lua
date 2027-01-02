-- Rival AI tuning (base values, for a rival with skill 1). Distances in pixels, speeds in px/s.
return {
    SWITCH_DISTANCE = 80,   -- px: within this distance it starts aiming at the next checkpoint
    SWITCH_GRIP = 3.1,      -- 1/s: a ship with more grip than this turns away later (distance * SWITCH_GRIP / grip): it slides less, so it would miss it
    STEER_FULL_ANGLE = 0.5, -- radians: angle error at which it steers at full lock
    CORNER_SPEED = 100,     -- px/s: speed it can safely take through a checkpoint
    -- px/s^2: braking power it counts on when planning to slow down, by the rocket fitted (the higher, the later it brakes)
    BRAKE_DECEL = { sprint = 340, balanced = 550, cruiser = 500 },
    DRIFT_CORRECTION = 0.35, -- fraction of the angle of the slide it steers against, to make up for the drift
    DRIFT_MIN_SPEED = 30,    -- px/s: below this speed the direction of the movement does not matter
    OBSTACLE_MARGIN = 44,       -- px: clearance it keeps from obstacles when checking if a path is free
    OBSTACLE_INNER_MARGIN = 12, -- px: smaller clearance used for the obstacle it is already hugging
    WAYPOINT_OFFSET = 64,       -- px: how far from an obstacle corner the detour point is placed
    WAYPOINT_RADIUS = 20,       -- px: a detour point closer than this counts as reached
    WAYPOINT_PASS = 50,         -- px: it goes on from this far already, if it can see a point further along the way
    TURN_COST = 40,             -- px of way that a radian of turn after the target is worth, to choose the way around
    HEADING_COST = 125,         -- px of way that a radian between where it is going and a detour point is worth: turning away from its own momentum is slow
    WAYPOINT_SPEED = 100,       -- px/s: speed it can safely take through a detour point
    STUCK_RANGE = 160,          -- px: staying this close to a detour point without reaching it...
    STUCK_SECONDS = 3,          -- seconds: ...for this long means it is circling around it, so it takes it as reached
    DEFAULT_FUEL_PER_LAP = 0.3, -- fraction of the tank it expects to burn in a lap, until it has measured it
    FINISH_MARGIN = 1.1,        -- it wants this much more fuel than it thinks it needs to finish the race
    PIT_OPPORTUNITY = 2,        -- with the pits just ahead, it stops if it has less than this many laps of fuel (plus the reserve)
    PIT_TRIP_SPEED = 100,       -- px/s: average speed it counts on to get to the pits, to know how much fuel the trip takes
    HEAT_START = -20,           -- it starts to ease off this far from the warning mark of the heat gauge (negative: before it)...
    HEAT_RANGE = 30,            -- ...heat over which it eases off more and more...
    HEAT_THROTTLE = 0.5,        -- ...down to this point between the throttle that does not heat the engine (0) and full throttle (1)
    BOOST_ANGLE = 0.25,         -- radians: with a strategy that boosts, it does when it faces its aim within this angle...
    BOOST_DISTANCE = 200,       -- px: ...and the aim is at least this far
    BOOST_HEAT_LIMIT = 85,      -- heat: it boosts only if the engine would not be expected to go past this before the next stop (or the finish)...
    BOOST_HEAT_PER_SECOND = 1.6, -- heat per second: ...counting that it heats this much for every second left until then
    BOOST_LAP_SECONDS = 15,     -- seconds: the lap it counts on until it has completed one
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