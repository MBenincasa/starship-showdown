-- The AI drivers, in the order they join a race: the first N take part when N rivals are chosen.
-- ship is the id of the ship they drive (see src/data/ships.lua) and rocket the id of the rocket they fit
-- (see src/data/rockets.lua).
-- skill (0 to 1) scales a driver's top speed and the speed it takes through checkpoints.
return {
    { name = "Nova",   color = { 1.0, 0.35, 0.35 }, ship = "standard", rocket = "balanced", skill = 0.92 },
    { name = "Orion",  color = { 0.4, 0.65, 1.0 },  ship = "standard", rocket = "balanced", skill = 0.88 },
    { name = "Vega",   color = { 0.4, 1.0, 0.5 },   ship = "standard", rocket = "balanced", skill = 0.84 },
    { name = "Lyra",   color = { 1.0, 0.9, 0.3 },   ship = "standard", rocket = "balanced", skill = 0.80 },
    { name = "Atlas",  color = { 0.8, 0.5, 1.0 },   ship = "standard", rocket = "balanced", skill = 0.76 },
    { name = "Rigel",  color = { 1.0, 0.6, 0.2 },   ship = "standard", rocket = "balanced", skill = 0.72 },
    { name = "Cygnus", color = { 0.3, 1.0, 1.0 },   ship = "standard", rocket = "balanced", skill = 0.68 },
}