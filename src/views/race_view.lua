-- Draws a race: checkpoints, obstacles, racers, HUD and the countdown and results overlays.
-- The race itself (src/game.lua) only holds the data and knows nothing about drawing.
local CheckpointView = require("src.views.checkpoint_view")
local ObstacleView = require("src.views.obstacle_view")
local PitView = require("src.views.pit_view")
local RacerView = require("src.views.racer_view")
local Hud = require("src.views.hud")
local ShipGauges = require("src.views.ship_gauges_view")

local RaceView = {} -- Declaration of an empty table named "RaceView"

function RaceView.draw(game)
    -- Draw checkpoints, highlighting the player's current one and the one after it
    CheckpointView.draw(game.checkpoints, game.player.progress:getTargetCheckpoints())
    PitView.draw(game.pit)
    ObstacleView.draw(game.obstacles)

    -- Draw the racers from last to first in the list, so the player (the first one) ends up on top
    for index = #game.racers, 1, -1 do
        RacerView.draw(game.racers[index])
    end

    Hud.draw(game.player, game.standings, game.checkpoints, game.obstacles, game.pit) -- Draw timers, standings, speed, minimap and lap counter
    ShipGauges.draw(game.player) -- Fuel, heat and boost, where the eyes are: over the panels, never hidden by them
    Hud.drawPitHint(game.player, game.pit) -- What to do when inside the pit zone
    Hud.drawPitStop(game.player) -- The stop of the player, if there is one going on

    if game.phase == "countdown" then
        Hud.drawBanner(tostring(math.ceil(game.countdownRemaining)))
    elseif game.phase == "finished" then
        Hud.drawResults(game.standings)
    elseif game.goBannerRemaining > 0 then
        Hud.drawBanner("GO!")
    end
end

return RaceView -- Return the RaceView table to make the module available for import and use in other files.