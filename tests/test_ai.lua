local Helpers = require("tests.helpers")
local AIController = require("src.controllers.ai")
local Progress = require("src.sim.progress")
local Checkpoint = require("src.sim.checkpoint")
local Ship = require("src.sim.ship")

-- The situation seen by an AI whose ship is at (x, y) facing up, with the given checkpoints and obstacles
local function situation(x, y, checkpointPositions, obstacles)
    local checkpoints = {}
    for index, position in ipairs(checkpointPositions) do
        checkpoints[index] = Checkpoint.new(position[1], position[2], index)
    end
    local ship = Ship.new(x, y, 0)
    return {
        ship = ship,
        progress = Progress.new(checkpoints, 3),
        checkpoints = checkpoints,
        obstacles = obstacles or {},
        racers = {},
        dt = 1 / 60,
    }
end

return {
    {
        name = "with the checkpoint straight ahead it accelerates without steering",
        run = function()
            local commands = AIController.new(1):decide(situation(500, 800, { { 500, 100 } }))
            Helpers.near(commands.steer, 0, 1e-6)
            Helpers.equal(commands.throttle, 1)
            Helpers.equal(commands.brake, 0)
        end,
    },
    {
        name = "it steers toward a checkpoint on the right or on the left",
        run = function()
            local right = AIController.new(1):decide(situation(500, 500, { { 900, 500 } }))
            Helpers.truthy(right.steer > 0.9, "right")
            local left = AIController.new(1):decide(situation(500, 500, { { 100, 500 } }))
            Helpers.truthy(left.steer < -0.9, "left")
        end,
    },
    {
        name = "it brakes when it is too fast to slow down before the checkpoint",
        run = function()
            local seen = situation(500, 300, { { 500, 250 } })
            seen.ship.velocity.y = -300
            local commands = AIController.new(1):decide(seen)
            Helpers.equal(commands.brake, 1)
            Helpers.equal(commands.throttle, 0)
        end,
    },
    {
        name = "a less skilled driver uses less throttle and cruises slower",
        run = function()
            local slow = AIController.new(0.5):decide(situation(500, 800, { { 500, 100 } }))
            Helpers.equal(slow.throttle, 0.5)

            local seen = situation(500, 800, { { 500, 100 } })
            seen.ship.velocity.y = -200 -- Above half of the top speed: it just coasts
            local coasting = AIController.new(0.5):decide(seen)
            Helpers.equal(coasting.throttle, 0)
            Helpers.equal(coasting.brake, 0)
        end,
    },
    {
        name = "with an obstacle in the way it aims at a point around it",
        run = function()
            local blocked = situation(500, 800, { { 500, 100 } }, { { x = 450, y = 400, width = 100, height = 100 } })
            local commands = AIController.new(1):decide(blocked)
            Helpers.truthy(math.abs(commands.steer) > 0.2, "it turns away from the straight line")
            Helpers.truthy(blocked.ship ~= nil)
        end,
    },
    {
        name = "the commands table can be reused between decisions",
        run = function()
            local driver = AIController.new(1)
            local first = driver:decide(situation(500, 800, { { 500, 100 } }))
            local second = driver:decide(situation(500, 500, { { 900, 500 } }))
            Helpers.equal(first, second, "the same table is returned and refreshed")
            Helpers.truthy(second.steer > 0.9)
        end,
    },
}
