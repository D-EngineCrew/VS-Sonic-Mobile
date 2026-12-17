
-- reset.lua
-- Psych Engine 0.7.3
-- Restore original EXE window position

local originalX = 0
local originalY = 0
local saved = false

local function setWindowPos(x, y)
    setPropertyFromClass('openfl.Lib', 'application.window.x', x)
    setPropertyFromClass('openfl.Lib', 'application.window.y', y)

    setPropertyFromClass('lime.app.Application', 'current.window.x', x)
    setPropertyFromClass('lime.app.Application', 'current.window.y', y)
end

local function restoreWindow()
    if not saved then return end

    setWindowPos(originalX, originalY)

    setPropertyFromClass('openfl.Lib', 'application.window.opacity', 1)
    setPropertyFromClass('lime.app.Application', 'current.window.opacity', 1)

    setPropertyFromClass('openfl.Lib', 'application.window.visible', true)
    setPropertyFromClass('lime.app.Application', 'current.window.visible', true)
end

function onCreate()
    if not saved then
        originalX = getPropertyFromClass(
            'openfl.Lib',
            'application.window.x'
        )

        originalY = getPropertyFromClass(
            'openfl.Lib',
            'application.window.y'
        )

        saved = true
    end

    restoreWindow()
end

function onGameOver()
    restoreWindow()
end

function onEndSong()
    restoreWindow()
end

function onDestroy()
    restoreWindow()
end
