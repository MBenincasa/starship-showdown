local AI = require("src.config.ai") -- Base tuning values of the AI driving (for skill 1)
local Arena = require("src.config.arena")
local TWO_PI = 2 * math.pi
local QUARTER_TURN = math.rad(90) -- Ship rotation 0 points up, while atan2 angle 0 points right
local ARENA_MARGIN = 30 -- Detour points closer than this to the edge of the arena are not used

-- Returns the distance between two points
local function distanceBetween(x1, y1, x2, y2)
    return math.sqrt((x2 - x1)^2 + (y2 - y1)^2)
end

-- Wraps an angle into the range [-pi, pi), so its sign tells which way is the shortest turn
local function wrapAngle(angle)
    return (angle + math.pi) % TWO_PI - math.pi
end

-- Returns true if the point is inside the rectangle expanded by the given margin
local function isInsideExpanded(px, py, rect, margin)
    return px > rect.x - margin and px < rect.x + rect.width + margin
        and py > rect.y - margin and py < rect.y + rect.height + margin
end

-- Returns true if the segment crosses the rectangle expanded by the given margin
local function segmentHitsRect(x1, y1, x2, y2, rect, margin)
    local left, top = rect.x - margin, rect.y - margin
    local right, bottom = rect.x + rect.width + margin, rect.y + rect.height + margin
    local tMin, tMax = 0, 1

    -- The segment must be inside both the horizontal and the vertical slab at the same time
    local dx = x2 - x1
    if dx == 0 then
        if x1 <= left or x1 >= right then
            return false
        end
    else
        local t1, t2 = (left - x1) / dx, (right - x1) / dx
        if t1 > t2 then
            t1, t2 = t2, t1
        end
        tMin, tMax = math.max(tMin, t1), math.min(tMax, t2)
        if tMin >= tMax then
            return false
        end
    end

    local dy = y2 - y1
    if dy == 0 then
        if y1 <= top or y1 >= bottom then
            return false
        end
    else
        local t1, t2 = (top - y1) / dy, (bottom - y1) / dy
        if t1 > t2 then
            t1, t2 = t2, t1
        end
        tMin, tMax = math.max(tMin, t1), math.min(tMax, t2)
        if tMin >= tMax then
            return false
        end
    end

    return true
end

-- Returns true if a ship can go in a straight line from one point to the other without touching obstacles.
-- When fromShip is true the segment starts at the ship: for the obstacles it is already hugging, a smaller
-- margin is used, otherwise every path would look blocked and the ship would steer straight into them.
local function isPathClear(x1, y1, x2, y2, obstacles, fromShip)
    for _, rect in ipairs(obstacles) do
        local margin = AI.OBSTACLE_MARGIN
        if fromShip and isInsideExpanded(x1, y1, rect, margin) then
            margin = AI.OBSTACLE_INNER_MARGIN
        end
        if segmentHitsRect(x1, y1, x2, y2, rect, margin) then
            return false
        end
    end
    return true
end

local AIController = {} -- Declaration of an empty table named "AIController"
AIController.__index = AIController

-- Constructor for creating a new AIController instance.
-- skill goes from 0 to 1 and scales the pace: its top speed and the speed it takes through checkpoints.
-- obstacles is the list of rectangles of the track that the ship has to avoid.
function AIController.new(ship, checkpoints, progress, skill, obstacles)
    local self = setmetatable({}, AIController)
    self.ship = ship -- The ship driven by the AI
    self.checkpoints = checkpoints -- List of checkpoints to follow
    self.progress = progress -- Race progress of the ship (holds the current checkpoint index)
    self.skill = skill or 1
    self.obstacles = obstacles or {}
    self.waypoint = nil -- Detour point around an obstacle: { x, y, targetIndex }
    return self
end

-- Returns the point to aim at (x, y) and whether it is a detour point around an obstacle.
-- If the way to the target is free it aims straight at it; otherwise it aims at the corner of an
-- obstacle that gives the shortest way around, and keeps that choice until it is no longer useful.
function AIController:chooseAim(target, targetIndex)
    local ship = self.ship
    local obstacles = self.obstacles

    if isPathClear(ship.x, ship.y, target.x, target.y, obstacles, true) then
        self.waypoint = nil
        return target.x, target.y, false
    end

    -- Keep going to the current detour point while it is still ahead and reachable
    local waypoint = self.waypoint
    if waypoint and waypoint.targetIndex == targetIndex
        and distanceBetween(ship.x, ship.y, waypoint.x, waypoint.y) > AI.WAYPOINT_RADIUS
        and isPathClear(ship.x, ship.y, waypoint.x, waypoint.y, obstacles, true) then
        return waypoint.x, waypoint.y, true
    end

    -- Otherwise choose a new detour point among the corners of the obstacles
    local bestX, bestY, bestCost
    local offset = AI.WAYPOINT_OFFSET
    for _, rect in ipairs(obstacles) do
        local corners = {
            { rect.x - offset, rect.y - offset },
            { rect.x + rect.width + offset, rect.y - offset },
            { rect.x - offset, rect.y + rect.height + offset },
            { rect.x + rect.width + offset, rect.y + rect.height + offset },
        }
        for _, corner in ipairs(corners) do
            local cx, cy = corner[1], corner[2]
            local isInsideArena = cx >= ARENA_MARGIN and cx <= Arena.WIDTH - ARENA_MARGIN
                and cy >= ARENA_MARGIN and cy <= Arena.HEIGHT - ARENA_MARGIN
            local toCorner = distanceBetween(ship.x, ship.y, cx, cy)
            -- Corners too close to the ship count as already reached
            if isInsideArena and toCorner > AI.WAYPOINT_RADIUS
                and isPathClear(ship.x, ship.y, cx, cy, obstacles, true) then
                local cost = toCorner + distanceBetween(cx, cy, target.x, target.y)
                if not isPathClear(cx, cy, target.x, target.y, obstacles, false) then
                    cost = cost + 500 -- Another obstacle is in the way after this corner
                end
                if not bestCost or cost < bestCost then
                    bestX, bestY, bestCost = cx, cy, cost
                end
            end
        end
    end

    if not bestCost then
        self.waypoint = nil
        return target.x, target.y, false -- No way around found: go straight, collisions will deflect the ship
    end

    self.waypoint = { x = bestX, y = bestY, targetIndex = targetIndex }
    return bestX, bestY, true
end

-- Sends the commands to the ship: steer toward the point to aim at, then accelerate or brake
function AIController:update(dt)
    local ship = self.ship
    local checkpointIndex = self.progress.currentCheckpointIndex
    local checkpoint = self.checkpoints[checkpointIndex]

    if distanceBetween(ship.x, ship.y, checkpoint.x, checkpoint.y) < AI.SWITCH_DISTANCE then
        -- Almost on the checkpoint: start aiming at the next one
        checkpointIndex = checkpointIndex % #self.checkpoints + 1
        checkpoint = self.checkpoints[checkpointIndex]
    end

    local aimX, aimY, isDetour = self:chooseAim(checkpoint, checkpointIndex)
    local distance = distanceBetween(ship.x, ship.y, aimX, aimY)
    local aimAngle = math.atan2(aimY - ship.y, aimX - ship.x) + QUARTER_TURN

    -- Steer proportionally to the angle error: gentle when nearly aligned, full lock when far off
    local angleError = wrapAngle(aimAngle - ship.rotation)
    ship:steer(math.max(-1, math.min(1, angleError / AI.STEER_FULL_ANGLE)))

    -- Brake only if the ship is too fast to slow down to the corner speed before the aim point,
    -- accelerate while below the cruise speed, otherwise just coast
    local speed = ship:getSpeed()
    local cornerSpeed = (isDetour and AI.WAYPOINT_SPEED or AI.CORNER_SPEED) * self.skill
    local cruiseSpeed = ship.maxSpeed * self.skill
    local allowedSpeed = math.sqrt(cornerSpeed^2 + 2 * AI.BRAKE_DECEL * distance)
    if speed > allowedSpeed then
        ship:brake()
    elseif speed < cruiseSpeed then
        ship:accelerate(self.skill)
    end
end

return AIController -- Return the AIController table to make the class available for import and use in other files.