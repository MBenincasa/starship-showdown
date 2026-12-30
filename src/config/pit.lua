-- Pit stops: how long they take. All the values are provisional and will be tuned with the strategy simulation.
return {
    MAX_SPEED = 60,              -- px/s: inside the pit zone a ship slower than this can start a stop
    FIXED_SECONDS = 2,           -- Seconds every stop takes, whatever is done in it
    REFUEL_RATE = 20,            -- Fuel put in the tank per second
    ROCKET_CHANGE_SECONDS = 6.5, -- Extra seconds to fit another rocket: well above a full refuel, so it is never hidden by it
    MIN_FUEL = 0.5,              -- Less fuel than this to take is not worth a stop
    BOOST_RECHARGE_RATE = 50,    -- Boost energy put back in the bar per second while the ship is stopped in the pits
    COOL_RATE = 50,              -- Heat taken away per second while the engine is cooled in the pits
    MIN_HEAT = 5,                -- A ship that is this hot is worth a stop for cooling alone
}