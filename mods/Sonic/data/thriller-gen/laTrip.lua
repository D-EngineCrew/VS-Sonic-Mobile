local START_STEP = 30
local END_STEP   = 80

local HOVER_X     = 18
local HOVER_Y     = 12
local HOVER_SPEED = 0.8
local HOVER_IN    = 2.0
local HOVER_OUT   = 1.5

local started, ended = false, false

local hovering = false
local homeX, homeY = 0, 0

function onCreate()
    makeLuaSprite('laHoverVar', '', 0, 0)
    setProperty('laHoverVar.x', 0)
end

local function setWindowPos(x, y)
    setPropertyFromClass('openfl.Lib', 'application.window.x', x)
    setPropertyFromClass('openfl.Lib', 'application.window.y', y)
end

function onStepHit()
    if not started and curStep >= START_STEP and curStep < END_STEP then
        started = true

        homeX = getPropertyFromClass('openfl.Lib', 'application.window.x')
        homeY = getPropertyFromClass('openfl.Lib', 'application.window.y')
        hovering = true
        doTweenX('laHoverIn', 'laHoverVar', 1, HOVER_IN / playbackRate, 'sineInOut')
    end

    if started and not ended and curStep >= END_STEP then
        ended = true
        cancelTween('laHoverIn')
        doTweenX('laHoverOut', 'laHoverVar', 0, HOVER_OUT / playbackRate, 'sineInOut')
    end
end

function onTweenCompleted(tag)
    if tag == 'laHoverOut' then
        hovering = false
        setWindowPos(homeX, homeY)
    end
end

function onUpdatePost(elapsed)
    if hovering then
        local t = getSongPosition() / 1000 * HOVER_SPEED
        local k = getProperty('laHoverVar.x')
        setWindowPos(
            math.floor(homeX + (math.sin(t * 1.3) * HOVER_X + math.sin(t * 0.7) * HOVER_X * 0.4) * k),
            math.floor(homeY + (math.cos(t * 1.1) * HOVER_Y + math.sin(t * 0.5) * HOVER_Y * 0.4) * k)
        )
    end
end

local function stopHover()
    if hovering then
        hovering = false
        setWindowPos(homeX, homeY)
    end
end
function onGameOver() stopHover() end
function onDestroy() stopHover() end
