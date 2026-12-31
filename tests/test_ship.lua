local Helpers = require("tests.helpers")
local Ship = require("src.sim.ship")
local Ships = require("src.data.ships")
local Effects = require("src.config.effects")
local Rockets = require("src.data.rockets")
local Race = require("src.config.race")

local DT = 1 / 60
local stats = Ships.standard
local CAPACITY = Rockets.find("balanced").boostCapacity
local TOP_SPEED = Ship.new(0, 0, 0).maxSpeed -- Of the balanced engine, cold and with no fuel on board

-- Advances a ship for the given seconds with a fixed set of commands
local function drive(ship, seconds, throttle, steer, brake, dt, boost)
    dt = dt or DT
    for _ = 1, math.floor(seconds / dt + 0.5) do
        if steer then ship:steer(steer) end
        if throttle then ship:accelerate(throttle * Race.FULL_THROTTLE) end -- throttle is a fraction here
        if brake then ship:brake(brake) end
        if boost then ship:boost() end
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
            Helpers.truthy(ship:getSpeed() > TOP_SPEED * 0.85, "almost at the top speed after 10 s, less the weight of the fuel")
            Helpers.truthy(fastest <= TOP_SPEED + 1e-9, "never above the top speed")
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
            Helpers.truthy(math.abs(ship.velocity.x) < 200 * 0.1, "the sideways speed is almost gone after 1 s")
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
            local required = { "drag", "referenceSpeed", "speedCeiling", "brake", "turnSpeedLoss", "turnResponse",
                "radius", "hitRadius", "bounce", "tank", "fuelUse", "emptyThrust", "heatRise", "heatFall", "boostHeat", "heatWarningLoss", "fuelMass" }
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
            Helpers.truthy(empty:getSpeed() < TOP_SPEED * 0.4, "and the top speed is much lower")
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
    {
        name = "a boost starts with a small leap that costs a little energy",
        run = function()
            local ship = Ship.new(0, 0, 0) -- Facing up
            ship:boost()
            ship:update(DT)
            Helpers.truthy(ship.boostActive)
            Helpers.equal(ship.boostCount, 1)
            Helpers.truthy(-ship.velocity.y >= stats.boostKick, "the leap: " .. -ship.velocity.y)
            Helpers.near(ship.boostEnergy, CAPACITY - stats.boostKickCost - stats.boostDrain * DT, 1e-9)
        end,
    },
    {
        name = "the boost follows the heading of the ship",
        run = function()
            local ship = Ship.new(0, 0, math.pi / 2) -- Facing right
            ship:boost()
            ship:update(DT)
            Helpers.truthy(ship.velocity.x >= stats.boostKick)
            Helpers.near(ship.velocity.y, 0, 1e-9)
        end,
    },
    {
        name = "holding the boost drains the bar at its own rate until it is empty, and then it stops",
        run = function()
            local ship = Ship.new(0, 0, 0)
            drive(ship, 1, nil, nil, nil, nil, true)
            Helpers.near(ship.boostEnergy, CAPACITY - stats.boostKickCost - stats.boostDrain, 1, "after a second")
            drive(ship, 2, nil, nil, nil, nil, true)
            Helpers.falsy(ship.boostActive, "no more boost")
            Helpers.truthy(ship.boostLocked)
            Helpers.truthy(ship.boostEnergy < stats.boostMinEnergy)
        end,
    },
    {
        name = "after the bar goes empty the boost stays locked until it has recharged a little",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.boostEnergy = 0
            ship:boost()
            ship:update(DT)
            Helpers.falsy(ship.boostActive, "locked")
            drive(ship, stats.boostMinEnergy / stats.boostRecharge + 0.5)
            ship:boost()
            ship:update(DT)
            Helpers.truthy(ship.boostActive, "it can boost again")
        end,
    },
    {
        name = "the bar recharges by itself when the boost is not used, and never above its size",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.boostEnergy = 0
            drive(ship, 5)
            Helpers.near(ship.boostEnergy, 5 * stats.boostRecharge, 0.5)
            drive(ship, 30)
            Helpers.equal(ship.boostEnergy, CAPACITY)
        end,
    },
    {
        name = "a boost gives more thrust, and the engine runs at full throttle even if the throttle is off",
        run = function()
            local plain, boosted, withoutThrottle = Ship.new(0, 0, 0), Ship.new(0, 0, 0), Ship.new(0, 0, 0)
            drive(plain, 1.5, 1)
            drive(boosted, 1.5, 1, nil, nil, nil, true)
            drive(withoutThrottle, 1.5, nil, nil, nil, nil, true)
            Helpers.truthy(boosted:getSpeed() > plain:getSpeed() + 30, "faster with the boost")
            Helpers.near(withoutThrottle:getSpeed(), boosted:getSpeed(), 1e-6, "the boost does not need the throttle")
        end,
    },
    {
        name = "while boosting the ship goes beyond its top speed, within a margin, and falls back after the boost",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.velocity.y = -TOP_SPEED
            drive(ship, 1, 1, nil, nil, nil, true)
            Helpers.truthy(ship:getSpeed() > TOP_SPEED + 30, "above the top speed (" .. ship:getSpeed() .. ")")
            Helpers.truthy(ship:getSpeed() <= TOP_SPEED + stats.boostSpeedBonus + 1e-9, "within the margin")
            drive(ship, stats.boostDecay + 1, 1)
            Helpers.truthy(ship:getSpeed() <= TOP_SPEED + 1e-6, "back below the top speed")
        end,
    },
    {
        name = "the boost burns the fuel faster, always by the same factor and at any speed",
        run = function()
            local plain, boosted, fast = Ship.new(0, 0, 0), Ship.new(0, 0, 0), Ship.new(0, 0, 0)
            fast.velocity.y = -250
            drive(plain, 1, 1)
            drive(boosted, 1, 1, nil, nil, nil, true)
            drive(fast, 1, 1, nil, nil, nil, true)
            Helpers.near(stats.tank - boosted.fuel, (stats.tank - plain.fuel) * stats.boostFuelFactor, 1e-6)
            Helpers.near(boosted.fuel, fast.fuel, 1e-9, "the speed does not matter")
        end,
    },
    {
        name = "without fuel there is no boost",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.fuel = 0
            ship:boost()
            ship:update(DT)
            Helpers.falsy(ship.boostActive)
        end,
    },
    {
        name = "a respawn does not refill the boost bar",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.boostEnergy = 30
            ship:respawn()
            Helpers.equal(ship.boostEnergy, 30)
        end,
    },
    {
        name = "a boost gets the ship further in the same time",
        run = function()
            local plain, boosted = Ship.new(0, 0, 0), Ship.new(0, 0, 0)
            drive(plain, 4, 1)
            drive(boosted, 2, 1, nil, nil, nil, true)
            drive(boosted, 2, 1)
            Helpers.truthy(boosted.y < plain.y - 20, "the boosted ship is more than 20 px ahead (" .. (plain.y - boosted.y) .. ")")
        end,
    },
    {
        name = "tapping the boost key leaps only once, unless the boost rested in between",
        run = function()
            local ship = Ship.new(0, 0, 0)
            for _ = 1, 3 do
                ship:boost()
                ship:update(DT)
                ship:update(DT) -- A frame without boost between two taps
            end
            Helpers.equal(ship.boostCount, 3)
            Helpers.near(ship.boostEnergy, CAPACITY - stats.boostKickCost - 3 * stats.boostDrain * DT, 1)

            drive(ship, stats.boostKickRest)
            local speed, energy = ship:getSpeed(), ship.boostEnergy
            ship:boost()
            ship:update(DT)
            Helpers.truthy(ship:getSpeed() >= speed + stats.boostKick * 0.9, "the leap is back")
            Helpers.near(ship.boostEnergy, energy - stats.boostKickCost - stats.boostDrain * DT, 1e-9)
        end,
    },
    {
        name = "tapping the boost key does not get the ship further than holding it for the same fuel",
        run = function()
            -- Metres per unit of fuel, over 3 seconds of boost on and off every given number of frames
            local function run(period)
                local ship = Ship.new(0, 0, 0)
                for frame = 0, 179 do
                    ship:accelerate(100)
                    if not period or frame % period < period / 2 then
                        ship:boost()
                    end
                    ship:update(DT)
                end
                return -ship.y, stats.tank - ship.fuel, ship.heat
            end
            local held, heldFuel, heldHeat = run()
            for _, period in ipairs({ 2, 12, 30 }) do
                local tapped, fuel, heat = run(period)
                Helpers.truthy(tapped <= held, "tapping every " .. period .. " frames: " .. tapped .. " px, " .. held .. " held")
                Helpers.truthy(fuel <= heldFuel and heat <= heldHeat)
            end
        end,
    },
    {
        name = "the exhaust trail and the flame go on while boosting, even without throttle",
        run = function()
            local ship = Ship.new(0, 0, 0)
            for _ = 1, 20 do
                ship:updateEffects(DT)
                ship:boost()
                ship:update(DT)
            end
            Helpers.truthy(#ship.trail >= 1)
            Helpers.truthy(ship.flame > 0.9)
        end,
    },
    {
        name = "the engine starts cold",
        run = function()
            local ship = Ship.new(0, 0, 0)
            Helpers.equal(ship.heat, 0)
            Helpers.equal(ship:getHeatRatio(), 0)
            Helpers.equal(ship:getHeatFactor(), 1)
        end,
    },
    {
        name = "the engine heats up at full throttle at the rate of the ship and of the rocket",
        run = function()
            local ship = Ship.new(0, 0, 0)
            drive(ship, 1, 1)
            Helpers.near(ship.heat, stats.heatRise * Rockets.find("balanced").heatRate, 0.05)
        end,
    },
    {
        name = "the heat rises faster the closer the throttle is to 100",
        run = function()
            local function heatAfter(throttle)
                local ship = Ship.new(0, 0, 0)
                drive(ship, 5, throttle)
                return ship.heat
            end
            local h60, h80, h100 = heatAfter(0.6), heatAfter(0.8), heatAfter(1)
            Helpers.truthy(h60 > 0 and h80 > h60 and h100 > h80, h60 .. " < " .. h80 .. " < " .. h100)
            Helpers.truthy(h100 - h80 > h80 - h60, "the curve is not linear: it gets steeper")
        end,
    },
    {
        name = "at the threshold of the rocket the heat does not change, below it falls, and faster the closer to 0",
        run = function()
            local threshold = Rockets.find("balanced").heatThreshold
            local function heatAfter(throttle)
                local ship = Ship.new(0, 0, 0)
                ship.heat = 50
                drive(ship, 2, throttle)
                return ship.heat
            end
            Helpers.near(heatAfter(threshold), 50, 1e-9, "no change")
            local slight, medium, off = heatAfter(threshold * 0.8), heatAfter(threshold * 0.4), heatAfter(0)
            Helpers.truthy(slight < 50 and medium < slight and off < medium, slight .. ", " .. medium .. ", " .. off)
            Helpers.truthy(50 - off > 3 * (50 - medium) * 0.5, "falls much more with the throttle off")
        end,
    },
    {
        name = "the boost heats the engine much more",
        run = function()
            local plain, boosted = Ship.new(0, 0, 0), Ship.new(0, 0, 0)
            drive(plain, 1, 1)
            drive(boosted, 1, 1, nil, nil, nil, true)
            Helpers.near(boosted.heat - plain.heat, stats.boostHeat * Rockets.find("balanced").heatRate, 0.2)
        end,
    },
    {
        name = "the heat stays between 0 and 100 and the ship remembers the most it got",
        run = function()
            local ship = Ship.new(0, 0, 0)
            drive(ship, 200, 1, nil, nil, nil, true)
            Helpers.equal(ship.heat, Ship.MAX_HEAT)
            Helpers.equal(ship.maxHeat, Ship.MAX_HEAT)
            ship.fuel = ship.tank
            drive(ship, 100, 0)
            Helpers.equal(ship.heat, 0)
            Helpers.equal(ship.maxHeat, Ship.MAX_HEAT, "the record stays")
        end,
    },
    {
        name = "a hot engine gives less thrust: little up to half heat, more up to three quarters, then it plunges",
        run = function()
            for _, rocket in ipairs(Rockets) do
                local ship = Ship.new(0, 0, 0, nil, rocket)
                local function loss(heat)
                    ship.heat = heat
                    return 1 - ship:getHeatFactor()
                end
                local half, threeQuarters, full = loss(50), loss(75), loss(Ship.MAX_HEAT)
                Helpers.equal(loss(0), 0, rocket.id)
                Helpers.near(full, rocket.heatMaxLoss, 1e-9, rocket.id)
                Helpers.truthy(half > 0 and half < 0.1, rocket.id .. ": little up to half, " .. half)
                Helpers.truthy(threeQuarters - half > 1.5 * half, rocket.id .. ": harsher up to three quarters")
                Helpers.truthy(full - threeQuarters > threeQuarters, rocket.id .. ": the last quarter is the worst")
                for heat = 1, Ship.MAX_HEAT do
                    local step = loss(heat) - loss(heat - 1)
                    Helpers.truthy(step > 0 and step < 0.03, rocket.id .. ": no flat part and no jump at " .. heat)
                end
            end

            local cold, hot = Ship.new(0, 0, 0), Ship.new(0, 0, 0)
            hot.heat = Ship.MAX_HEAT
            cold:accelerate(100)
            hot:accelerate(100)
            cold:update(DT)
            hot:update(DT)
            Helpers.near(hot:getSpeed() / cold:getSpeed(), 1 - hot.rocket.heatMaxLoss, 0.01)
        end,
    },
    {
        name = "at the same heat the Sprint loses the most and the Cruiser the least, and their marks come in that order",
        run = function()
            local sprint, balanced, cruiser = Ship.new(0, 0, 0, nil, Rockets.find("sprint")), Ship.new(0, 0, 0),
                Ship.new(0, 0, 0, nil, Rockets.find("cruiser"))
            for heat = 10, 100, 10 do
                sprint.heat, balanced.heat, cruiser.heat = heat, heat, heat
                Helpers.truthy(sprint:getHeatFactor() < balanced:getHeatFactor()
                    and balanced:getHeatFactor() < cruiser:getHeatFactor(), "at " .. heat)
            end
            Helpers.truthy(sprint:getWarningHeat() < balanced:getWarningHeat()
                and balanced:getWarningHeat() < cruiser:getWarningHeat())
            balanced.heat = balanced:getWarningHeat()
            Helpers.near(1 - balanced:getHeatFactor(), stats.heatWarningLoss, 1e-9)
        end,
    },
    {
        name = "the rockets heat up at different speeds: Sprint the fastest, Cruiser the slowest",
        run = function()
            local function heatAfter(id)
                local ship = Ship.new(0, 0, 0, nil, Rockets.find(id))
                drive(ship, 10, 1)
                return ship.heat
            end
            Helpers.truthy(heatAfter("sprint") > heatAfter("balanced") and heatAfter("balanced") > heatAfter("cruiser"))
        end,
    },
    {
        name = "a respawn does not cool the engine",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.heat = 70
            ship:respawn()
            Helpers.equal(ship.heat, 70)
        end,
    },
    {
        name = "the weight of the fuel: nothing with an empty tank, less and less acceleration as the tank fills up",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.fuel = 0
            Helpers.equal(ship:getWeightFactor(), 1)
            ship.fuel = stats.tank
            Helpers.near(ship:getWeightFactor(), 1 / (1 + stats.fuelMass), 1e-9)
            local previous = 2
            for ratio = 0, 1, 0.25 do
                ship.fuel = stats.tank * ratio
                Helpers.truthy(ship:getWeightFactor() < previous, "it keeps falling")
                previous = ship:getWeightFactor()
            end
        end,
    },
    {
        name = "a full tank also lowers the top speed: the same thrust moves a heavier ship",
        run = function()
            local function topSpeed(fuelRatio)
                local ship = Ship.new(0, 0, 0)
                for _ = 1, 900 do
                    ship.fuel, ship.heat = stats.tank * fuelRatio, 0
                    ship:accelerate()
                    ship:update(DT)
                end
                return ship:getSpeed()
            end
            Helpers.truthy(topSpeed(1) < topSpeed(0.5) and topSpeed(0.5) < topSpeed(0.001))
        end,
    },
    {
        name = "a ship with a full tank accelerates less than a light one, as much as its weight says",
        run = function()
            local function speedAfterHalfASecond(fuelRatio)
                local ship = Ship.new(0, 0, 0)
                ship.fuel = stats.tank * fuelRatio
                drive(ship, 0.5, 1)
                return ship:getSpeed(), ship
            end
            local full = speedAfterHalfASecond(1)
            local light = speedAfterHalfASecond(0.1)
            local expected = (1 / (1 + stats.fuelMass)) / (1 / (1 + stats.fuelMass * 0.1))
            Helpers.truthy(full < light, "slower")
            Helpers.near(full / light, expected, 0.03)
        end,
    },
    {
        name = "the thrust of the ship is the product of heat, weight and an empty tank",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.heat = Ship.MAX_HEAT
            Helpers.near(ship:getThrustFactor(), (1 - ship.rocket.heatMaxLoss) / (1 + stats.fuelMass), 1e-9)
            ship.fuel = 0
            Helpers.equal(ship:getThrustFactor(), stats.emptyThrust)
        end,
    },
    {
        name = "burning fuel makes the ship lighter: the same throttle gives more acceleration later",
        run = function()
            local ship = Ship.new(0, 0, 0)
            local start = ship:getThrustFactor()
            ship.fuel = stats.tank * 0.3
            Helpers.truthy(ship:getThrustFactor() > start)
        end,
    },
    {
        name = "the maximum acceleration falls with the weight of the fuel, the heat and an empty tank",
        run = function()
            local ship = Ship.new(0, 0, 0)
            local full = ship:getMaxAccelerationRatio()
            Helpers.near(full, ship:getWeightFactor(), 1e-9, "full tank, cold engine")
            ship.heat = Ship.MAX_HEAT
            Helpers.truthy(ship:getMaxAccelerationRatio() < full, "a hot engine")
            ship.heat, ship.fuel = 0, ship.tank / 2
            Helpers.truthy(ship:getMaxAccelerationRatio() > full, "a lighter ship")
            ship.fuel = 0
            Helpers.near(ship:getMaxAccelerationRatio(), ship.emptyThrust, 1e-9, "empty tank")
        end,
    },
    {
        name = "the acceleration follows the throttle, from zero up to the maximum",
        run = function()
            local ship = Ship.new(0, 0, 0)
            Helpers.equal(ship:getAccelerationRatio(), 0, "not started")
            drive(ship, DT, 1)
            Helpers.near(ship:getAccelerationRatio(), ship:getMaxAccelerationRatio(), 1e-9, "full throttle")
            drive(ship, DT, 0.5)
            Helpers.near(ship:getAccelerationRatio(), 0.5 * ship:getMaxAccelerationRatio(), 1e-9, "half throttle")
            drive(ship, DT)
            Helpers.equal(ship:getAccelerationRatio(), 0, "throttle released")
            drive(ship, DT, 1)
            ship:updateEffects(DT) -- A frame without update(): in the pits or after the finish
            Helpers.equal(ship:getAccelerationRatio(), 0, "engine off")
        end,
    },
    {
        name = "the acceleration shown is the speed the engine adds in a second, in px/s²",
        run = function()
            local ship = Ship.new(0, 0, 0)
            drive(ship, DT, 1)
            -- One update from a standstill: the speed gained is the thrust for dt, less what drag took in that dt
            local expected = ship:getAcceleration() * DT * math.exp(-ship.frictionCoefficient * DT)
            -- The thrust shown is the one at the speed just reached, a hair different from the one at a standstill
            Helpers.near(ship:getSpeed(), expected, 0.05)
        end,
    },
    {
        name = "each engine has its own top speed, where its thrust and the common drag balance",
        run = function()
            for _, rocket in ipairs(Rockets) do
                local ship = Ship.new(0, 0, 0, nil, rocket)
                for _ = 1, 1800 do
                    ship.fuel, ship.heat = 0.001, 0
                    ship.emptyThrust = 1
                    ship:accelerate()
                    ship:update(DT)
                end
                -- The fixed step settles a little below the continuous balance of thrust and drag
                Helpers.near(ship:getSpeed(), ship:getTopSpeed(), ship:getTopSpeed() * 0.02, rocket.id)
            end
        end,
    },
    {
        name = "the sprint is the fastest engine and the hardest to handle, the cruiser the opposite",
        run = function()
            local sprint = Ship.new(0, 0, 0, nil, Rockets.find("sprint"))
            local balanced = Ship.new(0, 0, 0)
            local cruiser = Ship.new(0, 0, 0, nil, Rockets.find("cruiser"))
            Helpers.truthy(sprint:getFullThrust(100) > balanced:getFullThrust(100))
            Helpers.truthy(balanced:getFullThrust(100) > cruiser:getFullThrust(100))
            Helpers.truthy(sprint.maxSpeed > balanced.maxSpeed and balanced.maxSpeed > cruiser.maxSpeed, "top speed")
            Helpers.truthy(sprint.turnSpeed < balanced.turnSpeed and balanced.turnSpeed < cruiser.turnSpeed, "turning")
            Helpers.truthy(sprint.grip < balanced.grip and balanced.grip < cruiser.grip, "grip")
            Helpers.truthy(sprint.rocket.fuelUse > cruiser.rocket.fuelUse, "fuel")
        end,
    },
    {
        name = "the thrust and the handling belong to the engine, the drag is the same for all",
        run = function()
            local ship = Ship.new(0, 0, 0)
            for _, rocket in ipairs(Rockets) do
                ship:setRocket(rocket)
                Helpers.equal(ship.grip, rocket.grip, rocket.id)
                Helpers.equal(ship.turnSpeed, rocket.turnSpeed, rocket.id)
                Helpers.equal(ship.acceleration, rocket.launchThrust, rocket.id)
                Helpers.equal(ship.frictionCoefficient, stats.drag, rocket.id)
            end
        end,
    },
    {
        name = "every engine has its own boost bar: the sprint the smallest, the cruiser the biggest",
        run = function()
            local function boostSeconds(id)
                local ship = Ship.new(0, 0, 0, nil, Rockets.find(id))
                Helpers.equal(ship.boostEnergy, ship.rocket.boostCapacity, id .. ": full at the start")
                local seconds = 0
                repeat
                    ship:boost()
                    ship:update(DT)
                    seconds = seconds + DT
                until not ship:isBoosting() or seconds > 20
                return seconds
            end
            local sprint, balanced, cruiser = boostSeconds("sprint"), boostSeconds("balanced"), boostSeconds("cruiser")
            Helpers.truthy(sprint < balanced and balanced < cruiser, sprint .. " < " .. balanced .. " < " .. cruiser)
        end,
    },
    {
        name = "fitting an engine with a smaller boost bar loses the energy that does not fit",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship:setRocket(Rockets.find("sprint"))
            Helpers.equal(ship.boostEnergy, ship.boostCapacity)
            ship.boostEnergy = 10
            ship:setRocket(Rockets.find("cruiser"))
            Helpers.equal(ship.boostEnergy, 10, "a bigger bar does not fill by itself")
        end,
    },
    {
        name = "while boosting a light ship the acceleration goes above 1",
        run = function()
            local ship = Ship.new(0, 0, 0)
            ship.fuel = ship.tank * 0.1
            drive(ship, DT, nil, nil, nil, DT, true)
            Helpers.truthy(ship:getAccelerationRatio() > 1)
        end,
    },
}