-- The rockets (engines) a ship can fit, in the order they are offered. Every rocket has stats and a look,
-- and they must be easy to tell apart on the track: different nozzles at the back of the ship and a different flame.
--   thrust     multiplies the thrust of the ship
--   fuelUse    multiplies the fuel burnt at a given throttle
--   color      color of the nozzles and of the name of the rocket in the HUD
--   look       nozzles: x position of every nozzle, in px from the center of the ship; nozzleWidth: width of a nozzle;
--              flameWidth: width of the flame at every nozzle; flameLength: length at full throttle;
--              flicker: how much the length of the flame jumps (0 = steady, 1 = a lot);
--              flameOuter and flameInner: colors of the flame
local Rockets = {
    {
        id = "sprint",
        name = "Sprint",
        thrust = 1.2,
        fuelUse = 1.4,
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
        thrust = 1,
        fuelUse = 1,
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
        thrust = 0.85,
        fuelUse = 0.7,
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