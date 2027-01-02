-- The rockets (engines) a ship can fit, in the order they are offered. Every rocket has stats and a look,
-- and they must be easy to tell apart on the track: different nozzles at the back of the ship and a different flame.
--   launchThrust   thrust at a standstill, in px/s^2
--   topThrust      thrust at the reference speed of the ship and above, in px/s^2; in between it changes linearly.
--                  The top speed is where this thrust and the drag of the ship balance: there is no fixed limit
--   grip           how fast sideways sliding fades: higher = more grip, lower = more drift
--   turnSpeed      maximum turn rate when slow, in degrees/s
--   fuelUse    multiplies the fuel burnt at a given throttle
--   heatRate   multiplies how fast the engine heats up when the throttle is above heatThreshold
--   coolRate   multiplies how fast it cools down when the throttle is below it
--   heatThreshold  the throttle (from 0 to 1) above which the engine heats up and below which it cools down
--   heatMaxLoss    fraction of the thrust that is lost when the engine is at the maximum heat
--   heatCurve      how the loss grows on the way there: loss = heatMaxLoss * (heat / 100) ^ heatCurve. The higher,
--                  the less is lost while the engine is warm and the steeper the fall at the end
--   boostCapacity  size of the boost bar: how long a boost can last
--   color      color of the nozzles and of the name of the rocket in the HUD
--   look       nozzles: x position of every nozzle, in px from the center of the ship; nozzleWidth: width of a nozzle;
--              flameWidth: width of the flame at every nozzle; flameLength: length at full throttle;
--              flicker: how much the length of the flame jumps (0 = steady, 1 = a lot);
--              flameOuter and flameInner: colors of the flame
local Rockets = {
    {
        id = "sprint",
        name = "Sprint",
        launchThrust = 400,
        topThrust = 260,
        grip = 3.5,
        turnSpeed = 165,
        fuelUse = 1.35,
        heatRate = 1.5,
        coolRate = 0.9,
        heatThreshold = 0.45,
        heatMaxLoss = 0.65,
        heatCurve = 3,
        boostCapacity = 70,
        color = { 1, 0.35, 0.3 },
        look = {
            nozzles = { -8, 8 },
            nozzleWidth = 7,
            flameWidth = 8,
            flameLength = 30,
            flicker = 0.35,
            flameOuter = { 1, 0.3, 0.15 },
            flameInner = { 1, 0.9, 0.45 },
        },
    },
    {
        id = "balanced",
        name = "Balanced",
        launchThrust = 350,
        topThrust = 211,
        grip = 3.95,
        turnSpeed = 187,
        fuelUse = 1,
        heatRate = 1.15,
        coolRate = 1,
        heatThreshold = 0.5,
        heatMaxLoss = 0.5,
        heatCurve = 3.5,
        boostCapacity = 108,
        color = { 0.85, 0.85, 0.9 },
        look = {
            nozzles = { 0 },
            nozzleWidth = 12,
            flameWidth = 16,
            flameLength = 20,
            flicker = 0.3,
            flameOuter = { 1, 0.55, 0.1 },
            flameInner = { 1, 0.9, 0.3 },
        },
    },
    {
        id = "cruiser",
        name = "Cruiser",
        launchThrust = 318,
        topThrust = 178,
        grip = 4.1,
        turnSpeed = 220,
        fuelUse = 0.8,
        heatRate = 0.61,
        coolRate = 1.1,
        heatThreshold = 0.55,
        heatMaxLoss = 0.47,
        heatCurve = 4,
        boostCapacity = 123,
        color = { 0.3, 0.9, 0.85 },
        look = {
            nozzles = { 0 },
            nozzleWidth = 20,
            flameWidth = 22,
            flameLength = 14,
            flicker = 0.1,
            flameOuter = { 0.2, 0.8, 0.9 },
            flameInner = { 0.9, 1, 1 },
        },
    },
}

-- Returns the rocket with the given id, or nil.
function Rockets.find(id)
    for _, rocket in ipairs(Rockets) do
        if rocket.id == id then
            return rocket
        end
    end
end

return Rockets