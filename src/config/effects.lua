-- Visual effects of the ships. They are drawn by src/views/ship_view.lua and timed by the ship's own clock.
return {
    TRAIL_LIFETIME = 0.5, -- Seconds a trail point stays visible
    TRAIL_RADIUS = 3,     -- Radius of a fresh trail point
    FLAME_RESPONSE = 14,  -- How fast the flame grows and shrinks with the throttle (the size of each rocket's flame is in src/data/rockets.lua)
    HIT_FLASH = 0.15,     -- Seconds the ship flashes after hitting an obstacle
    BOOST_FLAME_FACTOR = 2.2, -- How much longer the flame is while a boost lasts
}