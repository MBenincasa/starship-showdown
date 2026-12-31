-- Pit stops: how long they take. All the values are provisional and will be tuned with the strategy simulation.
return {
    MAX_SPEED = 60,              -- px/s: inside the pit zone a ship slower than this can start a stop
    FIXED_SECONDS = 1.35,        -- Seconds every stop takes, whatever is done in it
    REFUEL_RATE = 23,            -- Fuel put in the tank per second
    ROCKET_CHANGE_SECONDS = 2.35, -- Seconds to fit another rocket, on top of the fixed ones: a little longer than a usual stop
    MIN_FUEL = 0.5,              -- Less fuel than this to take is not worth a stop
    BOOST_RECHARGE_RATE = 50,    -- Boost energy put back in the bar per second while the ship is stopped in the pits
    COOL_RATE = 50,              -- Heat taken away per second while the engine is cooled in the pits
    MIN_HEAT = 5,                -- A ship that is this hot is worth a stop for cooling alone
}