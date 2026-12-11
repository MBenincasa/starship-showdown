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
        boostCharges = 2,     -- boosts available in every lap
        boostFuel = 6,        -- fuel burnt by one boost
        boostImpulse = 160,   -- speed added in the direction the ship faces, at once
        boostSpeedBonus = 120, -- how much the speed limit is raised right after a boost (it drops back during boostDuration)
        boostDuration = 1.5,  -- seconds the raised speed limit takes to drop back to normal
    },
}