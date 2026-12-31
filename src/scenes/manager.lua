-- Scene manager: the game is a set of scenes (title, race setup, race...) and only one is active at a time.
-- A scene is a table that can have these functions: enter(params), leave(), update(dt), draw(), keypressed(key).
local Scenes = {} -- Declaration of an empty table named "Scenes"

local registry = {} -- Scenes by name
local current = nil -- The active scene

-- Makes a scene available under a name.
function Scenes.register(name, scene)
    registry[name] = scene
end

-- Leaves the active scene (if any) and enters another one. params is passed to the new scene's enter().
function Scenes.switch(name, params)
    local scene = registry[name]
    assert(scene, "Unknown scene: " .. tostring(name))

    if current and current.leave then
        current.leave()
    end
    current = scene
    if current.enter then
        current.enter(params)
    end
end

-- To call when the game is closed: the active scene gets the chance to save what it has to.
function Scenes.quit()
    if current and current.leave then
        current.leave()
    end
end

-- Forwards love.update to the active scene.
function Scenes.update(dt)
    if current and current.update then
        current.update(dt)
    end
end

-- Forwards love.draw to the active scene.
function Scenes.draw()
    if current and current.draw then
        current.draw()
    end
end

-- Forwards love.keypressed to the active scene.
function Scenes.keypressed(key)
    if current and current.keypressed then
        current.keypressed(key)
    end
end

return Scenes -- Return the Scenes table to make the module available for import and use in other files.
