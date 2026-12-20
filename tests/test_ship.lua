local Helpers = require("tests.helpers")
local Ship = require("src.sim.ship")
local Ships = require("src.data.ships")
local Effects = require("src.config.effects")
local Rockets = require("src.data.rockets")
local Race = require("src.config.race")

local DT = 1 / 60
local stats = Ships.standard

-- Advances a ship for the given seconds with a fixed set of commands
local function drive(ship, seconds, throttle, steer, brake, dt)
    dt = dt or DT
    for _ = 1, math.floor(seconds / dt + 0.5) do
        if steer then ship:steer(steer) end
        if throttle then ship:accelerate(throttle * Race.FULL_THROTTLE) end -- throttle is a fraction here
        if brake then ship:brake(brake) end
        ship:update(dt)
    end
end

local wall = { x = 100, y = 100, width = 100, height = 100 }

return {
    {
        name = "full throttle reaches almost the top speed and never exceeds it",
        run = function()
            local ship = Ship.new(0, 0, 0)
            local fastest = 0
            for _ = 1, 600 do
                ship:accelerate()
                ship:update(DT)
                fastest = math.max(fastest, ship:getSpeed())
            end
            Helpers.truthy(ship:getSpeed() > stats.maxSpeed * 0.9, "almost at the top speed after 10 s")
            Helpers.truthy(fastest <= stats.maxSpeed + 1e-9, "never above the top speed")
        end,
    },
    {
        name = "without throttle the ship slows down on its own",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.velocity.y = -200
            drive(ship, 3)
            Helpers.truthy(ship:getSpeed() < 200 * 0.3, "drag takes most of the speed in 3 s")
        end,
    },
    {
        name = "braking removes speed and never reverses the ship",
        run = function()
            local ship = Ship.new(0, 0, 0) -- Facing up
            ship.velocity.y = -250
            drive(ship, 3, nil, nil, 1)
            Helpers.truthy(ship:getSpeed() < 1, "stopped")
            Helpers.truthy(ship.velocity.y <= 1e-9, "never moving backwards")
        end,
    },
    {
        name = "steering turns the ship to the right for a positive value and to the left for a negative one",
        run = function()
            local right = Ship.new(0, 0, 0)
            drive(right, 0.5, nil, 1)
            Helpers.truthy(right.rotation > 0.3)
            local left = Ship.new(0, 0, 0)
            drive(left, 0.5, nil, -1)
            Helpers.truthy(left.rotation < -0.3)
        end,
    },
    {
        name = "sideways sliding fades quickly (grip)",
        run = function()
            local ship = Ship.new(0, 0, 0) -- Facing up, moving to the right
            ship.velocity.x = 200
            drive(ship, 1)
            Helpers.truthy(math.abs(ship.velocity.x) < 200 * 0.05, "the sideways speed is almost gone after 1 s")
        end,
    },
    {
        name = "the motion converges as the frame rate grows: 60 fps is close to 240 fps and 30 fps is not better than 60",
        run = function()
            -- Two seconds of full throttle and half steering at different frame rates
            local function run(fps)
                local ship = Ship.new(0, 0, 0)
                drive(ship, 2, 1, 0.5, nil, 1 / fps)
                return ship
            end
            local reference = run(240)
            local function error(ship)
                return math.sqrt((ship.x - reference.x) ^ 2 + (ship.y - reference.y) ^ 2)
            end

            local at60, at30, at120 = run(60), run(30), run(120)
            Helpers.truthy(error(at60) < 12, "60 fps is within 12 px of 240 fps (it is " .. error(at60) .. ")")
            Helpers.truthy(error(at120) < error(at60) and error(at60) < error(at30), "the error shrinks as the frame rate grows")
            Helpers.near(at60:getSpeed(), reference:getSpeed(), reference:getSpeed() * 0.015, "speed at 60 fps")
            Helpers.near(at60.rotation, reference.rotation, 0.03, "rotation at 60 fps")
        end,
    },
    {
        name = "respawn puts the ship back at its starting point, stopped",
        run = function()
            local ship = Ship.new(500, 600, 0.5)
            drive(ship, 1, 1, 1)
            ship:respawn()
            Helpers.equal(ship.x, 500)
            Helpers.equal(ship.y, 600)
            Helpers.equal(ship.rotation, 0.5)
            Helpers.equal(ship:getSpeed(), 0)
            Helpers.equal(ship.angularVelocity, 0)
            Helpers.truthy(ship.isRespawned)
            Helpers.equal(#ship.trail, 0)
        end,
    },
    {
        name = "the edges of the arena keep the ship inside and make it bounce",
        run = function()
            local ship = Ship.new(-10, 500, 0)
            ship.velocity.x = -100
            ship:keepInside(0, 0, 1920, 1080)
            Helpers.equal(ship.x, stats.radius)
            Helpers.near(ship.velocity.x, 100 * stats.bounce, 1e-9)

            local corner = Ship.new(2000, 2000, 0)
            corner.velocity.x, corner.velocity.y = 100, 100
            corner:keepInside(0, 0, 1920, 1080)
            Helpers.equal(corner.x, 1920 - stats.radius)
            Helpers.equal(corner.y, 1080 - stats.radius)
            Helpers.truthy(corner.velocity.x < 0 and corner.velocity.y < 0)
        end,
    },
    {
        name = "an obstacle pushes the ship out and reflects its speed",
        run = function()
            local ship = Ship.new(95, 150, 0) -- 5 px from the left side of the wall
            ship.velocity.x = 200
            Helpers.truthy(ship:collideWithRect(wall))
            Helpers.equal(ship.x, 100 - stats.hitRadius)
            Helpers.near(ship.velocity.x, -200 * stats.bounce, 1e-9)
        end,
    },
    {
        name = "a ship far from an obstacle is not affected",
        run = function()
            local ship = Ship.new(50, 50, 0)
            Helpers.falsy(ship:collideWithRect(wall))
            Helpers.equal(ship.x, 50)
            Helpers.equal(ship.y, 50)
        end,
    },
    {
        name = "a ship whose center is inside an obstacle leaves through the nearest side",
        run = function()
            local ship = Ship.new(110, 150, 0) -- 10 px from the left side
            Helpers.truthy(ship:collideWithRect(wall))
            Helpers.equal(ship.x, 100 - stats.hitRadius)
            Helpers.equal(ship.y, 150)
        end,
    },
    {
        name = "sliding along an obstacle keeps the speed along its surface",
        run = function()
            local ship = Ship.new(95, 150, 0)
            ship.velocity.x, ship.velocity.y = 200, -100
            ship:collideWithRect(wall)
            Helpers.equal(ship.velocity.y, -100)
        end,
    },
    {
        name = "an impact is counted once, even if the contact goes on",
        run = function()
            local ship = Ship.new(95, 150, 0)
            ship:update(DT)
            ship:collideWithRect(wall)
            Helpers.equal(ship.hitCount, 1)

            ship.x, ship.y = 95, 150
            ship:update(DT)
            ship:collideWithRect(wall) -- Still touching: the same impact
            Helpers.equal(ship.hitCount, 1)

            ship:update(DT) -- A frame without contact...
            ship:update(DT)
            ship.x, ship.y = 95, 150
            ship:collideWithRect(wall) -- ...and then a new impact
            Helpers.equal(ship.hitCount, 2)
        end,
    },
    {
        name = "touching two obstacles at once counts as one impact",
        run = function()
            local ship = Ship.new(95, 150, 0)
            ship:update(DT)
            ship:collideWithRect(wall)
            ship.x, ship.y = 95, 150
            ship:collideWithRect({ x = 90, y = 140, width = 5, height = 20 })
            Helpers.equal(ship.hitCount, 1)
        end,
    },
    {
        name = "the exhaust trail fades with the ship's own clock",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship:accelerate()
            ship:update(DT)
            Helpers.equal(#ship.trail, 1)
            ship:updateEffects(Effects.TRAIL_LIFETIME + 0.1)
            Helpers.equal(#ship.trail, 0)
        end,
    },
    {
        name = "every ship of the data has all the stats the game needs",
        run = function()
            local required = { "acceleration", "maxSpeed", "drag", "grip", "brake", "turnSpeed", "turnSpeedLoss", "turnResponse",
                "radius", "hitRadius", "bounce", "tank", "fuelUse", "emptyThrust" }
            for id, shipStats in pairs(Ships) do
                for _, key in ipairs(required) do
                    Helpers.equal(type(shipStats[key]), "number", id .. "." .. key)
                end
                Helpers.truthy(shipStats.tank > 0 and shipStats.fuelUse > 0, id .. ": a tank that can be used")
                Helpers.truthy(shipStats.emptyThrust >= 0 and shipStats.emptyThrust <= 1, id .. ": emptyThrust is a fraction")
            end
        end,
    },
    {
        name = "the tank starts full",
        run = function()
            local ship = Ship.new(0, 0, 0)
            Helpers.equal(ship.fuel, stats.tank)
            Helpers.equal(ship:getFuelRatio(), 1)
            Helpers.falsy(ship.hasRunDry)
        end,
    },
    {
        name = "full throttle burns fuel at the rate of the ship",
        run = function()
            local ship = Ship.new(0, 0, 0)
            drive(ship, 2, 1)
            Helpers.near(ship.fuel, stats.tank - stats.fuelUse * 2, 1e-6)
        end,
    },
    {
        name = "half throttle burns half the fuel",
        run = function()
            local ship = Ship.new(0, 0, 0)
            drive(ship, 2, 0.5)
            Helpers.near(ship.fuel, stats.tank - stats.fuelUse * 2 * 0.5, 1e-6)
        end,
    },
    {
        name = "coasting, braking and steering burn no fuel",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.velocity.y = -200
            drive(ship, 1)
            drive(ship, 1, nil, 1, 1)
            Helpers.equal(ship.fuel, stats.tank)
        end,
    },
    {
        name = "the fuel never goes below zero and the ship remembers that it ran dry",
        run = function()
            local ship = Ship.new(0, 0, 0)
            drive(ship, stats.tank / stats.fuelUse + 5, 1)
            Helpers.equal(ship.fuel, 0)
            Helpers.equal(ship:getFuelRatio(), 0)
            Helpers.truthy(ship.hasRunDry)
        end,
    },
    {
        name = "with an empty tank the thrust drops to a fraction",
        run = function()
            local full = Ship.new(0, 0, 0)
            local empty = Ship.new(0, 0, 0)
            empty.fuel = 0
            drive(full, 1, 1)
            drive(empty, 1, 1)
            Helpers.truthy(empty:getSpeed() > 0, "it can still move")
            Helpers.truthy(empty:getSpeed() < full:getSpeed() * 0.4, "but much slower")
            drive(empty, 15, 1)
            Helpers.truthy(empty:getSpeed() < stats.maxSpeed * 0.4, "and the top speed is much lower")
            Helpers.equal(empty.fuel, 0)
        end,
    },
    {
        name = "a respawn does not refill the tank",
        run = function()
            local ship = Ship.new(0, 0, 0)
            drive(ship, 5, 1)
            local fuel = ship.fuel
            ship:respawn()
            Helpers.equal(ship.fuel, fuel)
        end,
    },
    {
        name = "a boost adds speed in the direction the ship faces, uses a charge and burns fuel",
        run = function()
            local ship = Ship.new(0, 0, 0) -- Facing up
            Helpers.truthy(ship:boost())
            Helpers.near(ship.velocity.y, -stats.boostImpulse, 1e-9)
            Helpers.near(ship.velocity.x, 0, 1e-9)
            Helpers.equal(ship.boostsLeft, stats.boostCharges - 1)
            Helpers.equal(ship.boostCount, 1)
            Helpers.near(ship.fuel, stats.tank - stats.boostFuel, 1e-9)
            Helpers.truthy(ship:isBoosting())
        end,
    },
    {
        name = "a boost follows the heading when the ship faces another way",
        run = function()
            local ship = Ship.new(0, 0, math.pi / 2) -- Facing right
            ship:boost()
            Helpers.near(ship.velocity.x, stats.boostImpulse, 1e-9)
            Helpers.near(ship.velocity.y, 0, 1e-9)
        end,
    },
    {
        name = "a boost needs a charge: when they are over, nothing happens",
        run = function()
            local ship = Ship.new(0, 0, 0)
            for _ = 1, stats.boostCharges do
                Helpers.truthy(ship:boost())
            end
            local speed, fuel = ship:getSpeed(), ship.fuel
            Helpers.falsy(ship:boost())
            Helpers.equal(ship:getSpeed(), speed)
            Helpers.equal(ship.fuel, fuel)
        end,
    },
    {
        name = "a boost needs enough fuel",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.fuel = stats.boostFuel - 1
            Helpers.falsy(ship:boost())
            Helpers.equal(ship.fuel, stats.boostFuel - 1)
            Helpers.equal(ship.boostsLeft, stats.boostCharges)
        end,
    },
    {
        name = "refillBoost gives all the boosts back, and a respawn does not",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship:boost()
            ship:respawn()
            Helpers.equal(ship.boostsLeft, stats.boostCharges - 1)
            ship:refillBoost()
            Helpers.equal(ship.boostsLeft, stats.boostCharges)
        end,
    },
    {
        name = "right after a boost the speed limit is higher, then it drops back to the normal one",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.velocity.y = -stats.maxSpeed
            ship:boost()
            ship:accelerate()
            ship:update(DT)
            Helpers.truthy(ship:getSpeed() > stats.maxSpeed + 50, "faster than the normal top speed (" .. ship:getSpeed() .. ")")
            Helpers.truthy(ship:getSpeed() <= stats.maxSpeed + stats.boostSpeedBonus + 1e-9, "but within the raised limit")

            drive(ship, stats.boostDuration + 1, 1)
            Helpers.truthy(ship:getSpeed() <= stats.maxSpeed + 1e-6, "back to the normal limit")
            Helpers.falsy(ship:isBoosting())
        end,
    },
    {
        name = "a boost gets the ship further in the same time",
        run = function()
            local plain, boosted = Ship.new(0, 0, 0), Ship.new(0, 0, 0)
            drive(plain, 2, 1)
            drive(boosted, 2, 1)
            boosted:boost()
            drive(plain, 2, 1)
            drive(boosted, 2, 1)
            Helpers.truthy(boosted.y < plain.y - 20, "the boosted ship is more than 20 px ahead (" .. (plain.y - boosted.y) .. ")")
        end,
    },
    {
        name = "fuel is burnt by the throttle and the boost, never by the speed",
        run = function()
            local slow, fast = Ship.new(0, 0, 0), Ship.new(0, 0, 0)
            fast.velocity.y = -250
            drive(slow, 1, 1)
            drive(fast, 1, 1)
            Helpers.near(slow.fuel, fast.fuel, 1e-9, "the same throttle burns the same at any speed")

            local slowBoost, fastBoost = Ship.new(0, 0, 0), Ship.new(0, 0, 0)
            fastBoost.velocity.y = -250
            slowBoost:boost()
            fastBoost:boost()
            Helpers.near(slowBoost.fuel, fastBoost.fuel, 1e-9, "the same boost costs the same at any speed")

            local coasting = Ship.new(0, 0, 0)
            coasting.velocity.y = -250
            drive(coasting, 1)
            Helpers.equal(coasting.fuel, stats.tank, "a ship that is fast but not accelerating burns nothing")
        end,
    },
    {
        name = "the exhaust trail goes on while a boost lasts, even without throttle",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship:boost()
            ship:update(DT)
            Helpers.truthy(#ship.trail >= 1)
        end,
    },
    {
        name = "the default rocket is the balanced one",
        run = function()
            Helpers.equal(Ship.new(0, 0, 0).rocket, Rockets.find("balanced"))
        end,
    },
    {
        name = "a stronger rocket accelerates faster and a weaker one slower",
        run = function()
            local function speedAfterHalfASecond(id)
                local ship = Ship.new(0, 0, 0, nil, Rockets.find(id))
                drive(ship, 0.5, 1)
                return ship:getSpeed()
            end
            local sprint, balanced, cruiser = speedAfterHalfASecond("sprint"), speedAfterHalfASecond("balanced"), speedAfterHalfASecond("cruiser")
            Helpers.truthy(sprint > balanced and balanced > cruiser, sprint .. " > " .. balanced .. " > " .. cruiser)
        end,
    },
    {
        name = "every rocket burns the fuel of the ship times its own consumption",
        run = function()
            for _, rocket in ipairs(Rockets) do
                local ship = Ship.new(0, 0, 0, nil, rocket)
                drive(ship, 2, 1)
                Helpers.near(ship.fuel, stats.tank - stats.fuelUse * rocket.fuelUse * 2, 1e-6, rocket.id)
            end
        end,
    },
    {
        name = "fitting another rocket changes the ship, and a respawn keeps it",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship:setRocket(Rockets.find("sprint"))
            ship:respawn()
            Helpers.equal(ship.rocket, Rockets.find("sprint"))
            drive(ship, 1, 1)
            Helpers.near(ship.fuel, stats.tank - stats.fuelUse * Rockets.find("sprint").fuelUse, 1e-6)
        end,
    },
    {
        name = "the flame follows the throttle smoothly and fades out when the ship stops being updated",
        run = function()
            local ship = Ship.new(0, 0, 0)
            Helpers.equal(ship.flame, 0)
            for _ = 1, 30 do
                ship:updateEffects(DT)
                ship:accelerate(100)
                ship:update(DT)
            end
            Helpers.truthy(ship.flame > 0.9, "full flame at full throttle (" .. ship.flame .. ")")

            for _ = 1, 30 do
                ship:updateEffects(DT)
                ship:accelerate(40)
                ship:update(DT)
            end
            Helpers.near(ship.flame, 0.4, 0.05, "smaller with less throttle")

            for _ = 1, 60 do
                ship:updateEffects(DT) -- No more updates: the racer finished
            end
            Helpers.truthy(ship.flame < 0.03, "the flame is gone (" .. ship.flame .. ")")
        end,
    },
    {
        name = "a boost gives a full flame even without throttle",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship:boost()
            for _ = 1, 20 do
                ship:updateEffects(DT)
                ship:update(DT)
            end
            Helpers.truthy(ship.flame > 0.9)
        end,
    },
    {
        name = "the throttle goes from 0 to 100 and is limited to that range",
        run = function()
            Helpers.equal(Race.FULL_THROTTLE, 100)
            local ship = Ship.new(0, 0, 0)
            ship:accelerate()
            Helpers.equal(ship.throttleInput, 100, "full throttle by default")
            ship:accelerate(250)
            Helpers.equal(ship.throttleInput, 100, "never above 100")
            ship:accelerate(-20)
            Helpers.equal(ship.throttleInput, 0, "never below 0")
            ship:accelerate(35)
            Helpers.equal(ship.throttleInput, 35)
        end,
    },
    {
        name = "the thrust and the fuel use follow the throttle in proportion",
        run = function()
            local half, full = Ship.new(0, 0, 0), Ship.new(0, 0, 0)
            half:accelerate(50)
            full:accelerate(100)
            half:update(DT)
            full:update(DT)
            Helpers.near(half:getSpeed(), full:getSpeed() / 2, 1e-9, "half the thrust")
            Helpers.near(stats.tank - half.fuel, (stats.tank - full.fuel) / 2, 1e-9, "half the fuel")
        end,
    },
    {
        name = "a respawn can put the ship at any place and rotation, stopped",
        run = function()
            local ship = Ship.new(100, 100, 0)
            drive(ship, 1, 1, 1)
            ship:respawn(700, 400, 1.5)
            Helpers.equal(ship.x, 700)
            Helpers.equal(ship.y, 400)
            Helpers.equal(ship.rotation, 1.5)
            Helpers.equal(ship:getSpeed(), 0)
            Helpers.equal(ship.angularVelocity, 0)
            Helpers.truthy(ship.isRespawned)
        end,
    },
}