local AI = require("src.config.ai") -- Base tuning values of the AI driving (for skill 1)
local Arena = require("src.config.arena")
local Race = require("src.config.race")
local Commands = require("src.controllers.commands")
local PitStop = require("src.sim.pit_stop")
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

-- Returns what it costs to have to turn after the target, when arriving at it from (x, y), as extra px of way: after is
-- the point it will head for once there (nil if none). Without it two ways of the same length look alike, even if
-- one of them gets to the target facing the wrong way.
local function turnCost(x, y, target, after)
    if not after then
        return 0
    end
    local arriving = math.atan2(target.y - y, target.x - x)
    local leaving = math.atan2(after.y - target.y, after.x - target.x)
    return AI.TURN_COST * math.abs(wrapAngle(leaving - arriving))
end

-- Returns what it costs to leave for the point (x, y) instead of keeping on where the ship is going, as extra px of way:
-- the ship slides, so a way that starts far from its movement is slower than its length says.
local function headingCost(ship, x, y)
    if ship:getSpeed() <= AI.DRIFT_MIN_SPEED then
        return 0 -- Almost still: any way out is as good
    end
    local going = math.atan2(ship.velocity.y, ship.velocity.x)
    return AI.HEADING_COST * math.abs(wrapAngle(math.atan2(y - ship.y, x - ship.x) - going))
end

-- Returns true if from where the ship is it can already head for a point further along the way than the detour point.
local function canPass(ship, obstacles, waypoint, points)
    for _, point in ipairs(points) do
        if point.toGo and point.toGo < waypoint.toGo
            and distanceBetween(ship.x, ship.y, point.x, point.y) > AI.WAYPOINT_RADIUS and isPathClear(ship.x, ship.y, point.x, point.y, obstacles, true) then
            return true
        end
    end
    return false
end

-- Returns the points a detour can go through (the corners of the obstacles, a bit away from them), each with toGo:
-- the cost of the best way from it to the target going from corner to corner (nil if there is none). The cost is the
-- length of the way plus the one of the turn after the target.
local function detourPoints(obstacles, target, after)
    local points = {}
    local offset = AI.WAYPOINT_OFFSET
    for _, rect in ipairs(obstacles) do
        for _, x in ipairs({ rect.x - offset, rect.x + rect.width + offset }) do
            for _, y in ipairs({ rect.y - offset, rect.y + rect.height + offset }) do
                if x >= ARENA_MARGIN and x <= Arena.WIDTH - ARENA_MARGIN
                    and y >= ARENA_MARGIN and y <= Arena.HEIGHT - ARENA_MARGIN then
                    local point = { x = x, y = y }
                    if isPathClear(x, y, target.x, target.y, obstacles, false) then
                        point.toGo = distanceBetween(x, y, target.x, target.y) + turnCost(x, y, target, after)
                    end
                    points[#points + 1] = point
                end
            end
        end
    end

    -- Spread the costs from the points that see the target to the others, the cheapest first (Dijkstra)
    local done = {}
    while true do
        local nearest
        for _, point in ipairs(points) do
            if point.toGo and not done[point] and (not nearest or point.toGo < nearest.toGo) then
                nearest = point
            end
        end
        if not nearest then
            return points
        end
        done[nearest] = true
        for _, point in ipairs(points) do
            if not done[point] and isPathClear(point.x, point.y, nearest.x, nearest.y, obstacles, false) then
                local toGo = nearest.toGo + distanceBetween(point.x, point.y, nearest.x, nearest.y)
                if not point.toGo or toGo < point.toGo then
                    point.toGo = toGo
                end
            end
        end
    end
end

-- Returns the laps left to drive up to the given lap included, from where it is now.
local function lapsUpTo(endLap, progress, checkpointCount)
    return math.max(0, endLap - progress.lap + (checkpointCount - (progress.currentCheckpointIndex - 1)) / checkpointCount)
end

local AIController = {} -- Declaration of an empty table named "AIController"
AIController.__index = AIController

-- Constructor for creating a new AIController instance.
-- skill goes from 0 to 1 and scales the pace: its top speed and the speed it takes through checkpoints.
-- strategy (optional) fixes the pit stops in advance, instead of deciding them from the fuel left:
--   { boost = true, stops = { { lap = 5, fuel = 1, rocket = "sprint" }, ... } }. With boost it uses the boost bar on
--   the straights, when the engine can afford the heat (see canAffordBoost). The stops are in order of lap: fuel is the level to fill up to
--   (a fraction of the tank, full if omitted) and rocket the one to fit (none to keep the current one).
function AIController.new(skill, strategy)
    local self = setmetatable({}, AIController)
    self.skill = skill or 1
    self.strategy = strategy
    self.nextStop = 1 -- The stop of the strategy that comes next
    self.wasBeingServiced = false -- Whether the ship was held in the pits at the last decision
    self.pitRocket = nil -- Rocket it asks for at the pits (nil to keep the current one)
    self.waypoint = nil -- Detour point around an obstacle: { x, y, targetIndex }
    self.previousWaypoint = nil -- The detour point it left for the current one
    self.turningAt = nil -- Checkpoint it has turned away from early, expecting to go through it on the way
    self.missedAt = nil -- Checkpoint it did not go through that way: it aims right at it until it gets there
    self.passedStart = false -- Whether it has gone through the via point of the start
    self.route = nil -- The detour points worked out for the last target (see routeTo)
    self.commands = Commands.new()
    self.fuelPerLap = nil -- Fuel burnt in a lap, the average of the laps it has measured (nil until it has measured one)
    self.measuredLaps = 0 -- How many laps it has measured
    self.lastLap = nil -- The lap it was on at the last decision
    self.fuelAtLapStart = nil
    self.lastFuel = nil
    self.pittedThisLap = false -- Whether it filled the tank during this lap, which makes the measure useless
    self.pitFuel = 1 -- Level it wants to fill the tank up to at the pits
    self.goingToPit = false -- Whether it has decided to go to the pits and has not been serviced yet
    self.wasRefuelling = false -- Whether the tank was filling up at the last decision
    self.serviceDone = false -- Whether the tank has been filled since it decided to go to the pits
    self.waitedInPit = 0 -- Seconds it has been stopped in the pit zone without being serviced
    self.pitCooldown = 0 -- Seconds left before it can try to go to the pits again after giving up
    return self
end

-- Keeps the measure of the fuel it burns in a lap, to know when it has to go to the pits.
function AIController:measureFuel(ship, progress)
    -- The fuel going up means a stop in the pits: it is being refuelled, until the fuel stops going up
    local isGoingUp = self.lastFuel ~= nil and ship.fuel > self.lastFuel + 0.01
    if isGoingUp then
        self.pittedThisLap = true
    end
    if self.wasRefuelling and not isGoingUp then
        self.serviceDone = true -- The fuel stopped going up: the stop is over
    end
    self.wasRefuelling = isGoingUp
    self.lastFuel = ship.fuel

    if progress.lap ~= self.lastLap then
        -- The first lap is not measured (it starts from the grid) and neither is a lap with a stop in it
        if self.lastLap and self.lastLap > 1 and not self.pittedThisLap then
            local used = self.fuelAtLapStart - ship.fuel
            if used > 0 then
                self.fuelPerLap = ((self.fuelPerLap or 0) * self.measuredLaps + used) / (self.measuredLaps + 1)
                self.measuredLaps = self.measuredLaps + 1
            end
        end
        self.lastLap = progress.lap
        self.fuelAtLapStart = ship.fuel
        self.pittedThisLap = false
    end
end

-- Returns the leg of the track that the pit zone is on, as the number of the checkpoint it leads to: the one where
-- going through the pits adds the least distance.
local function pitLeg(zone, checkpoints)
    local x, y = zone.x + zone.width / 2, zone.y + zone.height / 2
    local bestIndex, bestDetour
    for index, checkpoint in ipairs(checkpoints) do
        local previous = checkpoints[(index - 2) % #checkpoints + 1]
        local detour = distanceBetween(previous.x, previous.y, x, y) + distanceBetween(x, y, checkpoint.x, checkpoint.y)
            - distanceBetween(previous.x, previous.y, checkpoint.x, checkpoint.y)
        if not bestDetour or detour < bestDetour then
            bestIndex, bestDetour = index, detour
        end
    end
    return bestIndex
end

-- Returns true if the pits are ahead: the ship is on the leg of the pit zone and has not got as far as it yet.
local function isApproachingPit(zone, ship, checkpoints, checkpointIndex)
    if checkpointIndex ~= pitLeg(zone, checkpoints) then
        return false
    end
    local previous = checkpoints[(checkpointIndex - 2) % #checkpoints + 1]
    local toZone = distanceBetween(previous.x, previous.y, zone.x + zone.width / 2, zone.y + zone.height / 2)
    return distanceBetween(previous.x, previous.y, ship.x, ship.y) < toZone
end

-- Decides if it has to go to the pits now. It never goes if it has the fuel to finish the race. Otherwise it goes
-- when the pits are just ahead and the fuel would hardly last another lap: turning back to the pits from
-- anywhere else costs a large part of a lap, so it does that only when the fuel is just enough to get there. Once it has decided it keeps going until the tank has been filled. It also decides how much to fill
-- up: what it needs to finish the race.
function AIController:needsPit(situation)
    local zone, ship, progress = situation.pit, situation.ship, situation.progress
    if not zone then
        return false
    end

    self.pitCooldown = math.max(0, self.pitCooldown - situation.dt)

    local perLap = self:expectedFuelPerLap(ship)
    local lapsLeft = lapsUpTo(progress.maxLaps, progress, #situation.checkpoints)
    local needed = lapsLeft * perLap * AI.FINISH_MARGIN

    if self.goingToPit then
        -- Stopped in the pit zone and nobody is doing anything to the ship: it gives up (it has nothing to take)
        if PitStop.isInside(zone, ship) and ship:getSpeed() < 5 and not self.wasRefuelling then
            self.waitedInPit = self.waitedInPit + situation.dt
        else
            self.waitedInPit = 0
        end

        if not self.serviceDone and self.waitedInPit < AI.PIT_PATIENCE then
            return true -- It is on its way, or being serviced
        end
        if not self.serviceDone then
            self.pitCooldown = AI.PIT_COOLDOWN -- It gave up: it will not try again at once
        end
        self.goingToPit, self.serviceDone, self.waitedInPit = false, false, 0 -- It is done
    end

    if self.pitCooldown > 0 then
        return false
    end

    if ship.fuel >= needed then
        return false -- Enough to finish
    end

    local toPit = distanceBetween(ship.x, ship.y, zone.x + zone.width / 2, zone.y + zone.height / 2)
    local tripFuel = toPit / AI.PIT_TRIP_SPEED * ship.fuelUse * ship.rocket.fuelUse
    local mustGo = ship.fuel <= tripFuel + AI.PIT_RESERVE + perLap * AI.PIT_LAP_MARGIN
    local takesTheChance = isApproachingPit(zone, ship, situation.checkpoints, progress.currentCheckpointIndex)
        and ship.fuel < perLap * AI.PIT_OPPORTUNITY + AI.PIT_RESERVE
    if not (mustGo or takesTheChance) then
        return false -- It is not time yet
    end

    self.goingToPit = true
    self.pitFuel = math.min(1, math.max(0.3, (needed + 10) / ship.tank)) -- A little extra, so there is always something to take
    return true
end

-- Decides if it has to go to the pits now, following the strategy: it goes on the lap of the next stop, when it gets
-- to the leg that the pit zone is on. A stop is over when the ship has been serviced, or when it gives up.
function AIController:followsStrategy(situation)
    local zone, ship, progress = situation.pit, situation.ship, situation.progress
    local serviced = self.wasBeingServiced and not situation.isBeingServiced
    self.wasBeingServiced = situation.isBeingServiced
    if serviced then
        self.nextStop, self.goingToPit, self.waitedInPit = self.nextStop + 1, false, 0
    end

    local stop = self.strategy.stops[self.nextStop]
    if not zone or not stop then
        return false
    end

    if not self.goingToPit then
        -- A lap later than planned still counts: a missed stop is made as soon as possible
        if progress.lap < stop.lap or progress.currentCheckpointIndex ~= pitLeg(zone, situation.checkpoints) then
            return false
        end
        self.goingToPit = true
    end

    -- Stopped in the pit zone and nobody is doing anything to the ship: there is nothing to do in this stop
    if not situation.isBeingServiced and PitStop.isInside(zone, ship) and ship:getSpeed() < 5 then
        self.waitedInPit = self.waitedInPit + situation.dt
        if self.waitedInPit >= AI.PIT_PATIENCE then
            self.nextStop, self.goingToPit, self.waitedInPit = self.nextStop + 1, false, 0
            return false
        end
    end

    self.pitFuel, self.pitRocket = stop.fuel or 1, stop.rocket
    return true
end

-- Returns the fuel it expects to burn in a lap: what it has measured, or a guess until it has.
function AIController:expectedFuelPerLap(ship)
    return self.fuelPerLap or AI.DEFAULT_FUEL_PER_LAP * ship.tank
end

-- Returns the seconds it expects to drive before the engine gets a rest, which a stop gives by bringing the heat
-- down: up to the next stop of the strategy, or without one up to when the fuel runs out, and never past the finish.
-- It counts on laps as long as the last one.
function AIController:secondsToService(situation)
    local progress, count = situation.progress, #situation.checkpoints
    local laps
    if self.strategy then
        local stop = self.strategy.stops[self.nextStop]
        laps = lapsUpTo(stop and stop.lap or progress.maxLaps, progress, count)
    else
        laps = math.min(lapsUpTo(progress.maxLaps, progress, count),
            situation.ship.fuel / self:expectedFuelPerLap(situation.ship))
    end

    local lastLap = progress.lapTimes[#progress.lapTimes]
    local lapSeconds = AI.BOOST_LAP_SECONDS
    if lastLap then
        lapSeconds = 0
        for _, seconds in ipairs(lastLap) do
            lapSeconds = lapSeconds + seconds
        end
    end
    return laps * lapSeconds
end

-- Returns true if the heat of the boost can be afforded. The heat stays in the engine for the rest of the stint, where
-- it takes thrust away: early in a long stint it does not boost, close to the next stop it does.
function AIController:canAffordBoost(situation)
    local expected = situation.ship.heat + AI.BOOST_HEAT_PER_SECOND * self:secondsToService(situation)
    return expected < AI.BOOST_HEAT_LIMIT
end

-- Returns the throttle it wants to accelerate with, from 0 to 1: the pace of the driver, eased off when the engine is
-- hot. It does not lift off completely: the heat rises much more slowly just below full throttle than at it.
function AIController:paceThrottle(ship)
    local rocket = ship.rocket
    local cool = rocket.heatThreshold + AI.HEAT_THROTTLE * (1 - rocket.heatThreshold)
    local over = math.max(0, math.min((ship.heat - ship:getWarningHeat() - AI.HEAT_START) / AI.HEAT_RANGE, 1))
    return self.skill - math.max(0, self.skill - cool) * over
end

-- Returns the detour points towards a target (see detourPoints). They only change with the target, so they are worked
-- out once and kept until it changes.
function AIController:routeTo(obstacles, target, after)
    local route = self.route
    local afterX, afterY = after and after.x, after and after.y
    if not route or route.obstacles ~= obstacles or route.x ~= target.x or route.y ~= target.y
        or route.afterX ~= afterX or route.afterY ~= afterY then
        route = {
            obstacles = obstacles, x = target.x, y = target.y, afterX = afterX, afterY = afterY,
            points = detourPoints(obstacles, target, after),
        }
        self.route = route
    end
    return route.points
end

-- Returns the point to aim at (x, y) and whether it is a detour point around an obstacle.
-- If the way to the target is free it aims straight at it; otherwise it aims at the corner of an
-- obstacle that starts the best way around, and keeps that choice until it is no longer useful.
-- after is the point it will head for after the target, to choose from which side to get there.
-- dt is the time since the last decision, in seconds, to notice when it cannot get to a detour point.
function AIController:chooseAim(ship, obstacles, target, targetIndex, after, dt)
    if isPathClear(ship.x, ship.y, target.x, target.y, obstacles, true) then
        self.waypoint, self.previousWaypoint = nil, nil
        return target.x, target.y, false
    end

    -- A ship that turns too wide for its speed can circle around a detour point for ever without getting to it: after
    -- a while close to it, it takes it as reached and goes on to the next one
    local waypoint = self.waypoint
    if waypoint and waypoint.targetIndex == targetIndex
        and distanceBetween(ship.x, ship.y, waypoint.x, waypoint.y) < AI.STUCK_RANGE then
        waypoint.secondsNear = (waypoint.secondsNear or 0) + (dt or 0)
        if waypoint.secondsNear >= AI.STUCK_SECONDS then
            self.previousWaypoint, self.waypoint, waypoint = waypoint, nil, nil
        end
    end

    -- It does not have to get right to the detour point to go on: cutting it short is faster, as long as the way after
    -- it is already in sight
    local furthest = math.huge -- Only detour points with less way to go than this can be chosen
    if waypoint and waypoint.targetIndex == targetIndex
        and distanceBetween(ship.x, ship.y, waypoint.x, waypoint.y) < AI.WAYPOINT_PASS
        and canPass(ship, obstacles, waypoint, self:routeTo(obstacles, target, after)) then
        furthest = waypoint.toGo -- Having cut it short, it cannot go back along the way
        self.previousWaypoint, self.waypoint, waypoint = waypoint, nil, nil
    end

    -- Keep going to the current detour point while it is still ahead and reachable
    if waypoint and waypoint.targetIndex == targetIndex
        and distanceBetween(ship.x, ship.y, waypoint.x, waypoint.y) > AI.WAYPOINT_RADIUS
        and isPathClear(ship.x, ship.y, waypoint.x, waypoint.y, obstacles, true) then
        return waypoint.x, waypoint.y, true
    end

    -- Otherwise choose a new detour point among the corners of the obstacles. It does not go back to the one it left
    -- for this one on the way to the same target: with two obstacles in a row it would go back and forth for ever
    local previous = self.previousWaypoint
    if waypoint and waypoint.targetIndex ~= targetIndex then
        waypoint = nil
    end
    if previous and previous.targetIndex ~= targetIndex then
        previous = nil
    end
    local bestX, bestY, bestCost, bestToGo
    for _, point in ipairs(self:routeTo(obstacles, target, after)) do
        local cx, cy = point.x, point.y
        local toCorner = distanceBetween(ship.x, ship.y, cx, cy)
        -- Corners too close to the ship count as already reached
        if point.toGo and point.toGo < furthest and toCorner > AI.WAYPOINT_RADIUS and not (previous and previous.x == cx and previous.y == cy)
            and isPathClear(ship.x, ship.y, cx, cy, obstacles, true) then
            local cost = toCorner + point.toGo + headingCost(ship, cx, cy)
            if not bestCost or cost < bestCost then
                bestX, bestY, bestCost, bestToGo = cx, cy, cost, point.toGo
            end
        end
    end

    if not bestCost then
        self.waypoint = nil
        return target.x, target.y, false -- No way around found: go straight, collisions will deflect the ship
    end

    if waypoint and (waypoint.x ~= bestX or waypoint.y ~= bestY) then
        self.previousWaypoint = waypoint
    end
    -- Choosing the same point again does not start its time over
    if not waypoint or waypoint.x ~= bestX or waypoint.y ~= bestY then
        self.waypoint = { x = bestX, y = bestY, toGo = bestToGo, targetIndex = targetIndex }
    else
        waypoint.targetIndex, waypoint.toGo = targetIndex, bestToGo
    end
    return bestX, bestY, true
end

-- Returns the way to leave the grid, or nil once past the first checkpoint of the race (or if the track has none).
local function startOf(situation)
    local progress = situation.progress
    if progress.lap == 1 and progress.currentCheckpointIndex == 1 then
        return situation.startLine
    end
end

-- Returns how to take a checkpoint: { x, y } to aim at, switch (px from the checkpoint at which it can turn to the next
-- one) and speed (px/s through it). It comes from the racing line of the track; without one, or once the checkpoint has
-- been missed, it aims right at it.
function AIController:lineAt(situation, index)
    local point = index == 1 and startOf(situation) or situation.racingLine and situation.racingLine[index]
    if point and self.missedAt ~= index then
        return point
    end
    local checkpoint = situation.checkpoints[index]
    local switch = self.missedAt ~= index and AI.SWITCH_DISTANCE or 0 -- Once missed, it does not turn away early again
    return { x = checkpoint.x, y = checkpoint.y, switch = switch, speed = AI.CORNER_SPEED }
end

-- Decides the commands for the ship: steer toward the point to aim at, then accelerate or brake
function AIController:decide(situation)
    local ship = situation.ship
    local checkpoints = situation.checkpoints
    local checkpointIndex = situation.progress.currentCheckpointIndex
    local checkpoint = checkpoints[checkpointIndex]

    self:measureFuel(ship, situation.progress)
    local goesToPit
    if self.strategy then
        goesToPit = self:followsStrategy(situation)
    else
        goesToPit = self:needsPit(situation)
    end
    local zone = situation.pit
    if self.turningAt ~= checkpointIndex then
        self.turningAt = nil -- It went through it
    end
    if self.missedAt ~= checkpointIndex then
        self.missedAt = nil
    end
    local line = self:lineAt(situation, checkpointIndex)
    local target, targetKey, cornerAt = line, checkpointIndex, line.speed
    -- Turning away early counts on the slide to carry the ship through the checkpoint: the more grip, the less of it
    local switch = line.switch * math.min(1, AI.SWITCH_GRIP / ship.rocket.grip)
    if goesToPit then
        -- The aim is the middle of the pit zone, instead of the checkpoint
        target = { x = zone.x + zone.width / 2, y = zone.y + zone.height / 2 }
        targetKey = "pit"
    elseif distanceBetween(ship.x, ship.y, checkpoint.x, checkpoint.y) < switch then
        -- Almost on the checkpoint: start aiming at the next one
        self.turningAt = checkpointIndex
        targetKey = checkpointIndex % #checkpoints + 1
        target = self:lineAt(situation, targetKey)
        cornerAt = target.speed
    elseif self.turningAt then
        -- It is getting away again without having gone through it: it goes back for it, and does not cut it again
        self.turningAt, self.missedAt = nil, checkpointIndex
        target = self:lineAt(situation, checkpointIndex)
        cornerAt = target.speed
    end

    -- Past the pit zone it goes on to the checkpoint it was heading for
    local after = goesToPit and line or self:lineAt(situation, targetKey % #checkpoints + 1)
    -- Leaving the grid it first goes through the via point of the start, if there is one
    local start = startOf(situation)
    if start and start.via and not goesToPit and not self.passedStart then
        if distanceBetween(ship.x, ship.y, start.via.x, start.via.y) < start.via.radius then
            self.passedStart = true
        else
            target, targetKey, after = start.via, "start", line
        end
    end
    local aimX, aimY, isDetour = self:chooseAim(ship, situation.obstacles, target, targetKey, after, situation.dt)
    local distance = distanceBetween(ship.x, ship.y, aimX, aimY)
    local aimAngle = math.atan2(aimY - ship.y, aimX - ship.x) + QUARTER_TURN

    local commands = Commands.clear(self.commands)

    -- Steer proportionally to the angle error: gentle when nearly aligned, full lock when far off
    local angleError = wrapAngle(aimAngle - ship.rotation)
    -- A ship with little grip keeps sliding where it was going: it steers a bit past the aim to make up for that
    local steerError = angleError
    if ship:getSpeed() > AI.DRIFT_MIN_SPEED then
        local drift = wrapAngle(math.atan2(ship.velocity.y, ship.velocity.x) + QUARTER_TURN - ship.rotation)
        if math.abs(drift) < QUARTER_TURN then -- Moving backwards is a bounce, not a slide
            steerError = angleError - AI.DRIFT_CORRECTION * drift
        end
    end
    commands.steer = math.max(-1, math.min(1, steerError / AI.STEER_FULL_ANGLE))
    local mustTurnAround = not isDetour and distance < AI.TURN_AROUND_RANGE and math.abs(angleError) > AI.TURN_AROUND_ANGLE

    -- Brake only if the ship is too fast to slow down to the corner speed before the aim point,
    -- accelerate while below the cruise speed, otherwise just coast
    local speed = ship:getSpeed()
    local cornerSpeed = (isDetour and AI.WAYPOINT_SPEED or cornerAt or AI.CORNER_SPEED) * self.skill
    local cruiseSpeed = ship.maxSpeed * self.skill -- The top speed of its engine, at the pace of the driver
    local allowedSpeed = math.sqrt(cornerSpeed^2 + 2 * AI.BRAKE_DECEL * distance)
    if mustTurnAround then
        allowedSpeed = math.min(allowedSpeed, AI.TURN_AROUND_SPEED * self.skill)
    end

    -- It asks for fuel at the pits only when it has gone there for it: otherwise it would be filled up
    -- again after a stop
    commands.pitFuel = goesToPit and self.pitFuel or 0
    commands.pitRocket = goesToPit and self.pitRocket or nil
    if goesToPit then
        if PitStop.isInside(zone, ship) then
            commands.brake = 1 -- Inside the pit zone: stop
            -- and ask for the stop, which starts as soon as the ship is slow enough. Once it has started it does not
            -- press the key again, which would end it early
            commands.pitKey = not situation.isBeingServiced
            return commands
        end
        allowedSpeed = math.sqrt(AI.PIT_SPEED^2 + 2 * AI.PIT_DECEL * distance)
    end

    if speed > allowedSpeed then
        commands.brake = 1
        return commands
    end
    if speed < cruiseSpeed then
        commands.throttle = self:paceThrottle(ship) * Race.FULL_THROTTLE
    end
    -- On a straight, with room to slow down again, it boosts if the engine can take it. A strategy can forbid it
    commands.boost = (self.strategy == nil or self.strategy.boost == true) and math.abs(angleError) < AI.BOOST_ANGLE
        and distance > AI.BOOST_DISTANCE and speed < allowedSpeed - ship.boostSpeedBonus
        and self:canAffordBoost(situation)

    return commands
end

return AIController -- Return the AIController table to make the class available for import and use in other files.