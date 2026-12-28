-- The available ships, by id. Every ship has the same set of stats, so new ones are just new entries.
-- Speeds are in px/s, accelerations in px/s^2, turn rates in degrees/s, rates in 1/s, sizes in px.
return {
    standard = {
        name = "Standard",
        acceleration = 400,   -- thrust along the heading
        maxSpeed = 300,       -- hard speed limit
        drag = 1.2,           -- how fast the ship slows down along its heading
        grip = 5,             -- how fast sideways sliding fades: higher = more grip, lower = more drift
        brake = 500,          -- speed removed per second while braking
        turnSpeed = 200,      -- maximum turn rate when slow
        turnSpeedLoss = 0.35, -- fraction of the turn rate lost at top speed
        turnResponse = 12,    -- how quickly the turn rate follows the steering (lower = more inertia)
        radius = 25,          -- half the length of the ship: used to keep it inside the arena
        hitRadius = 18,       -- radius of the circle used for collisions with obstacles
        bounce = 0.4,         -- fraction of the speed kept when bouncing off the edge of the arena or an obstacle
        tank = 100,           -- fuel capacity
        fuelUse = 1.8,        -- fuel burnt per second at full throttle (less throttle burns proportionally less)
        emptyThrust = 0.25,   -- fraction of the thrust left when the tank is empty
        boostCapacity = 100,  -- size of the boost bar
        boostDrain = 35,      -- boost energy used per second while boosting
        boostRecharge = 8,    -- boost energy that comes back per second when the boost is not used
        boostMinEnergy = 15,  -- energy the bar needs to boost again after it went empty
        boostThrust = 0.6,    -- extra thrust while boosting, as a fraction of the normal one
        boostSpeedBonus = 100, -- how much the speed limit is raised while boosting
        boostDecay = 1.2,     -- seconds the raised speed limit takes to drop back to normal after the boost
        boostFuelFactor = 2,  -- how many times faster the fuel burns while boosting
        boostKick = 50,       -- speed added at once in the direction the ship faces when a boost starts
        boostKickCost = 8,    -- boost energy used by that leap
        heatRise = 2,         -- heat that builds up per second at full throttle (the rocket changes it)
        heatFall = 3,         -- heat that goes away per second with the throttle off (the rocket changes it)
        boostHeat = 6,        -- extra heat per second while boosting
        heatPenaltyMax = 0.35, -- fraction of the thrust that is lost when the engine is at the maximum heat
        fuelMass = 0.15,      -- weight of a full tank as a fraction of the weight of the ship: the more fuel, the less acceleration
        weightSpeedLoss = 0.05, -- fraction of the top speed that a full tank takes away
    },
}