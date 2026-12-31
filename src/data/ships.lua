-- The available ships, by id. Every ship has the same set of stats, so new ones are just new entries.
-- Speeds are in px/s, accelerations in px/s^2, turn rates in degrees/s, rates in 1/s, sizes in px.
return {
    standard = {
        name = "Standard",
        drag = 0.6,           -- how fast the ship slows down along its heading: the same for every engine
        referenceSpeed = 300, -- speed at which an engine gives its topThrust and the turn rate has lost the most
        speedCeiling = 600,   -- safety limit: no ship ever goes faster than this
        brake = 500,          -- speed removed per second while braking
        turnSpeedLoss = 0.35, -- fraction of the turn rate lost at top speed
        turnResponse = 12,    -- how quickly the turn rate follows the steering (lower = more inertia)
        radius = 25,          -- half the length of the ship: used to keep it inside the arena
        hitRadius = 18,       -- radius of the circle used for collisions with obstacles
        bounce = 0.4,         -- fraction of the speed kept when bouncing off the edge of the arena or an obstacle
        tank = 100,           -- fuel capacity
        fuelUse = 1.55,       -- fuel burnt per second at full throttle (less throttle burns proportionally less)
        emptyThrust = 0.25,   -- fraction of the thrust left when the tank is empty
        boostDrain = 35,      -- boost energy used per second while boosting
        boostRecharge = 8,    -- boost energy that comes back per second when the boost is not used
        boostMinEnergy = 15,  -- energy the bar needs to boost again after it went empty
        boostThrust = 0.46,   -- extra thrust while boosting, as a fraction of the normal one
        boostSpeedBonus = 70, -- while boosting the ship can go this much faster than its engine's own top speed
        boostDecay = 1.2,     -- seconds that extra speed takes to run out after the boost
        boostFuelFactor = 2.05,-- how many times faster the fuel burns while boosting
        boostKick = 50,       -- speed added at once in the direction the ship faces when a boost starts
        boostKickCost = 8,    -- boost energy used by that leap
        boostKickRest = 2,    -- seconds without boost before a new one leaps again (or tapping would beat holding the key)
        heatRise = 2,         -- heat that builds up per second at full throttle (the rocket changes it)
        heatFall = 3,         -- heat that goes away per second with the throttle off (the rocket changes it)
        boostHeat = 5.6,      -- extra heat per second while boosting
        heatWarningLoss = 0.1, -- fraction of thrust lost at which the heat starts to matter: the mark on the heat gauge
        fuelMass = 0.15,      -- weight of a full tank as a fraction of the weight of the ship: the more fuel, the less acceleration and top speed
    },
}