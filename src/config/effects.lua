-- Visual effects of the ships. They are drawn by src/views/ship_view.lua and timed by the ship's own clock.
return {
    TRAIL_LIFETIME = 0.5, -- Seconds a trail point stays visible
    TRAIL_RADIUS = 3,     -- Radius of a fresh trail point
    FLAME_LENGTH = 18,    -- Length of the engine flame
    FLAME_LINGER = 0.1,   -- Seconds the flame stays on after the last thrust
    HIT_FLASH = 0.15,     -- Seconds the ship flashes after hitting an obstacle
    BOOST_FLAME_FACTOR = 2.2, -- How much longer the flame is while a boost lasts
}