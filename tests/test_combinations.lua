local Helpers = require("tests.helpers")
local Combinations = require("src.tools.combinations")
local Simulator = require("src.tools.simulator")
local Tracks = require("src.data.tracks")
local Race = require("src.config.race")

-- Returns the strategy of Combinations.list() with the given name.
local function named(name)
    for _, strategy in ipairs(Combinations.list()) do
        if strategy.name == name then
            return strategy
        end
    end
    error("no strategy called " .. name)
end

return {
    {
        name = "the combinations are every rocket at every stint, 1 to 3 stops, with and without boost, two fill levels",
        run = function()
            local list, names = Combinations.list(), {}
            Helpers.equal(#list, (3^2 + 3^3 + 3^4) * 2 * 2)
            for _, strategy in ipairs(list) do
                Helpers.falsy(names[strategy.name], "the name is used once: " .. strategy.name)
                names[strategy.name] = true
                Helpers.equal(#strategy.stops, strategy.stopCount, strategy.name)
            end
            Helpers.equal(named("C-C-S +B 60%").changes, 1)
        end,
    },
    {
        name = "the stops of a combination fall on laps of the official race, in order",
        run = function()
            for _, track in ipairs(Tracks) do
                local previous = 1
                for _, stop in ipairs(Combinations.job(track, named("B-B-B-B")).strategy.stops) do
                    Helpers.truthy(stop.lap > previous and stop.lap <= Race.officialLaps(track), track.name)
                    previous = stop.lap
                end
            end
        end,
    },
    {
        name = "the AI boosts only when its strategy asks for it, and is faster for it",
        run = function()
            local plain = Simulator.run(Combinations.job(Tracks[1], named("B-B")))
            local boosted = Simulator.run(Combinations.job(Tracks[1], named("B-B +B")))
            Helpers.equal(plain.boosts, 0)
            Helpers.truthy(boosted.boosts > 0, "boosts")
            Helpers.truthy(boosted.totalTime < plain.totalTime, boosted.totalTime .. " vs " .. plain.totalTime)
        end,
    },
    {
        name = "with long stints a boosting AI is not slower, on any track",
        run = function()
            for _, track in ipairs(Tracks) do
                local plain = Simulator.run(Combinations.job(track, named("B-B")))
                local boosted = Simulator.run(Combinations.job(track, named("B-B +B")))
                Helpers.truthy(boosted.totalTime < plain.totalTime,
                    track.name .. ": " .. boosted.totalTime .. " vs " .. plain.totalTime)
            end
        end,
    },
    {
        name = "no rocket gets stuck circling around a detour point",
        run = function()
            for _, track in ipairs(Tracks) do
                -- The Sprint turns the widest: after its pit stops on Classic it used to circle for 25 seconds
                local result = Simulator.run(Combinations.job(track, named("S-S-S-S")))
                local laps = {}
                for index, seconds in ipairs(result.lapTimes) do
                    laps[index] = seconds
                end
                table.sort(laps)
                local median = laps[math.ceil(#laps / 2)]
                Helpers.truthy(laps[#laps] < median + 15,
                    track.name .. ": a lap of " .. laps[#laps] .. " s against " .. median)
            end
        end,
    },
    {
        name = "the official race lasts about 150 seconds on every track",
        run = function()
            for _, track in ipairs(Tracks) do
                local best
                for _, name in ipairs({ "C-C-C +B 60%", "B-B-B-B +B 60%", "S-S-S +B 60%" }) do
                    local result = Simulator.run(Combinations.job(track, named(name)))
                    Helpers.truthy(result.finished, track.name .. ", " .. name)
                    best = math.min(best or result.totalTime, result.totalTime)
                end
                Helpers.near(best, Race.OFFICIAL_SECONDS, 20, track.name)
            end
        end,
    },
    {
        name = "the report of the combinations leaves out the ones that ran dry and shows the best of every choice",
        run = function()
            local rows = {
                { strategy = named("S-S"), totalTime = 100, ok = false },
                { strategy = named("B-B +B"), totalTime = 150, ok = true },
                { strategy = named("B-C"), totalTime = 151, ok = true },
            }
            local report = Combinations.report({ rows, {}, {} })
            Helpers.truthy(report:find("2 of 3 strategies never run dry", 1, true))
            Helpers.falsy(report:find("S%-S "), "the one that ran dry")
            Helpers.truthy(report:find("with a change          B%-C"))
            Helpers.truthy(report:find("Sprint only            none", 1, true))
        end,
    },
}
