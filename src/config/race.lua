-- Rules and timing of a race.
local Race = {
    COUNTDOWN_SECONDS = 3, -- Seconds of "3-2-1" before the race starts.
    GO_BANNER_SECONDS = 1, -- Seconds the "GO!" text stays on screen.
    RESPAWN_PENALTY_SECONDS = 3, -- Seconds added to the race time each time a racer respawns: the only time penalty of the game.
    MAX_FRAME_TIME = 1 / 30, -- Longest frame time (seconds) the simulation accepts: a lag spike can't make ships skip checkpoints.

    FULL_THROTTLE = 100, -- The throttle goes from 0 to this value: it is the percentage of the thrust that is asked for.
    CHECKPOINT_RADIUS = 30, -- Radius of a checkpoint circle.
    FUEL_RANGE_LAPS = 3, -- Laps whose average fuel is used to tell the player how many more the tank lasts
    DEFAULT_RIVALS = 3, -- Rivals in a race, unless the player changes it in the race setup.
    OFFICIAL_SECONDS = 150, -- How long the official race lasts, about: its laps depend on the lap time of the track
    LAP_CHOICES = { "official", 3, 5, 8, 10, 15, 20 }, -- Numbers of laps offered in the race setup ("official" is officialLaps of the track)

    -- Starting grid: ships line up in two columns behind the start point.
    GRID = {
        COLUMN_OFFSET = 35, -- Distance of each column from the center
        ROW_SPACING = 60,   -- Distance between rows
        PLAYER_SLOT = 1,    -- Grid slot of the player: 1 is the front row on the left
    },
}

-- Returns the laps of the official race on a track: the ones that fit in OFFICIAL_SECONDS, to the nearest, given the
-- reference lap time of the track (lapSeconds, pit stops included).
function Race.officialLaps(track)
    return math.max(1, math.floor(Race.OFFICIAL_SECONDS / track.lapSeconds + 0.5))
end

return Race
