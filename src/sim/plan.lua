-- A race plan: the rockets of the stints in order and how much to fill up at the stops between them, the stops spread
-- evenly over the race. It is the short way to write the strategy of a rival (see src/data/tracks):
--   { "balanced", "balanced", "cruiser", fill = 0.6 }  -- two stops, the Cruiser fitted at the second
-- fill is the level of the tank, as a fraction (full if omitted). boost = false forbids the boost.
local Plan = {} -- Declaration of an empty table named "Plan"

-- Returns the lap on which to stop to do it at that fraction of a race of the given laps (0.5 is halfway).
function Plan.lapOfStop(at, laps)
    return math.floor(laps * at + 1e-9) + 1 -- The small number makes up for rounding
end

-- Returns the strategy of a plan for a race of the given laps (see AIController.new), with the rocket to start with.
function Plan.strategy(plan, laps)
    local stops = {}
    for index = 2, #plan do
        stops[index - 1] = {
            lap = Plan.lapOfStop((index - 1) / #plan, laps),
            fuel = plan.fill,
            rocket = plan[index] ~= plan[index - 1] and plan[index] or nil,
        }
    end
    return { rocket = plan[1], boost = plan.boost ~= false, stops = stops }
end

return Plan -- Return the Plan table to make the module available for import and use in other files.
