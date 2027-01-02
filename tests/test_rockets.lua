local Helpers = require("tests.helpers")
local Rockets = require("src.data.rockets")
local Ships = require("src.data.ships")
local Drivers = require("src.data.drivers")

local function isColor(color)
    if type(color) ~= "table" or #color ~= 3 then
        return false
    end
    for _, component in ipairs(color) do
        if type(component) ~= "number" or component < 0 or component > 1 then
            return false
        end
    end
    return true
end

local function key(color)
    return table.concat(color, ",")
end

return {
    {
        name = "there are at least three rockets with different ids, and they can be found by id",
        run = function()
            Helpers.truthy(#Rockets >= 3)
            local seen = {}
            for _, rocket in ipairs(Rockets) do
                Helpers.falsy(seen[rocket.id], "duplicated id " .. rocket.id)
                seen[rocket.id] = true
                Helpers.equal(Rockets.find(rocket.id), rocket)
            end
            Helpers.equal(Rockets.find("nothing"), nil)
        end,
    },
    {
        name = "the balanced rocket is the reference for the fuel, and the Sprint is the one that heats up the fastest",
        run = function()
            local balanced = Rockets.find("balanced")
            Helpers.equal(balanced.fuelUse, 1)
            Helpers.truthy(Rockets.find("sprint").heatRate > balanced.heatRate)
            Helpers.truthy(balanced.heatRate > Rockets.find("cruiser").heatRate)
        end,
    },
    {
        name = "every rocket has valid stats and a complete look",
        run = function()
            for _, rocket in ipairs(Rockets) do
                local label = rocket.id
                Helpers.equal(type(rocket.name), "string", label .. " name")
                Helpers.truthy(rocket.launchThrust > 0 and rocket.topThrust > 0 and rocket.fuelUse > 0, label .. ": thrust and fuel use above zero")
                Helpers.truthy(rocket.grip > 0 and rocket.turnSpeed > 0, label .. ": grip and turning")
                Helpers.truthy(isColor(rocket.color), label .. ": color")

                local look = rocket.look
                Helpers.truthy(#look.nozzles >= 1, label .. ": at least one nozzle")
                for _, x in ipairs(look.nozzles) do
                    Helpers.equal(type(x), "number", label .. ": nozzle position")
                end
                Helpers.truthy(look.nozzleWidth > 0 and look.flameWidth > 0 and look.flameLength > 0, label .. ": sizes")
                Helpers.truthy(look.flicker >= 0 and look.flicker <= 1, label .. ": flicker")
                Helpers.truthy(rocket.heatRate > 0 and rocket.coolRate > 0, label .. ": how fast it heats up and cools down")
                Helpers.truthy(rocket.heatThreshold > 0 and rocket.heatThreshold < 1, label .. ": the throttle where the heat changes direction")
                Helpers.truthy(rocket.heatMaxLoss > 0 and rocket.heatMaxLoss < 1, label .. ": the thrust lost at the maximum heat")
                Helpers.truthy(rocket.heatCurve > 1, label .. ": the loss grows faster and faster")
                Helpers.truthy(isColor(look.flameOuter) and isColor(look.flameInner), label .. ": flame colors")
            end
        end,
    },
    {
        name = "the rockets are easy to tell apart: different nozzles, colors and flames",
        run = function()
            local colors, flames, shapes = {}, {}, {}
            for _, rocket in ipairs(Rockets) do
                local look = rocket.look
                Helpers.falsy(colors[key(rocket.color)], rocket.id .. " shares its color")
                colors[key(rocket.color)] = true
                Helpers.falsy(flames[key(look.flameOuter)], rocket.id .. " shares its flame color")
                flames[key(look.flameOuter)] = true
                local shape = #look.nozzles .. "/" .. look.nozzleWidth .. "/" .. look.flameWidth .. "/" .. look.flameLength
                Helpers.falsy(shapes[shape], rocket.id .. " shares its nozzles and flame size")
                shapes[shape] = true
            end
        end,
    },
    {
        name = "the ships and rockets that the drivers use exist",
        run = function()
            for _, driver in ipairs(Drivers) do
                Helpers.truthy(Ships[driver.ship], driver.name .. ": ship " .. tostring(driver.ship))
                Helpers.truthy(Rockets.find(driver.rocket), driver.name .. ": rocket " .. tostring(driver.rocket))
            end
        end,
    },
}