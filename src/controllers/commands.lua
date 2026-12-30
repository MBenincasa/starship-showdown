-- The commands a driver sends to its ship, and the contract that every driver follows.
--
-- A driver (the player's keyboard, an AI...) is a table with a function decide(situation) that returns
-- the commands for the next update. It doesn't touch the ship: the racer applies the commands.
--
-- situation (read only) has:
--   ship        the ship being driven (position, velocity, rotation, stats...)
--   progress    the racer's progress (current checkpoint, lap...)
--   checkpoints all the checkpoints of the track
--   obstacles   all the obstacles of the track
--   racers      all the racers of the race
--   pit         the pit zone ({ x, y, width, height }), nil if the track has none
--   isBeingServiced  true while the ship is held in the pits
--   dt          the duration of the update, in seconds
--
-- commands has:
--   steer       from -1 (full left) to 1 (full right)
--   throttle    from 0 (off) to 100 (full thrust): the percentage of the thrust that is asked for
--   brake       from 0 (off) to 1 (full braking)
--   respawn     true to put the ship back at its starting point
--   boost       true to use a boost, if the ship has one left
--   pitKey      true in the update in which the pit key is pressed: it starts a stop in the pits, or ends it
--   pitFuel     fraction of the tank to fill up to if the ship stops in the pits (from 0 to 1)
--   pitRocket   id of the rocket to fit if the ship stops in the pits (nil to keep the current one)
local Commands = {} -- Declaration of an empty table named "Commands"

-- Returns a new commands table with everything off.
function Commands.new()
    return { steer = 0, throttle = 0, brake = 0, respawn = false, boost = false, pitKey = false, pitFuel = 1, pitRocket = nil }
end

-- Switches everything off in an existing commands table (so drivers can reuse one table) and returns it.
function Commands.clear(commands)
    commands.steer = 0
    commands.throttle = 0
    commands.brake = 0
    commands.respawn = false
    commands.boost = false
    commands.pitKey = false
    commands.pitFuel = 1
    commands.pitRocket = nil
    return commands
end

return Commands -- Return the Commands table to make the module available for import and use in other files.