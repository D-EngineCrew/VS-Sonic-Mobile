local START_STEP = 1176
local END_STEP   = 1447
local EASE_IN    = 2.0
local EASE_OUT   = 1.0

local SAT_BASE     = 1.25
local SAT_BEAT     = 1.9
local CON_BEAT     = 1.25
local ZOOM_BASE    = 1.06
local ZOOM_BEAT    = 0.03
local SWAY_ANGLE   = 1.5
local TINT         = 0.22
local TINT_SPEED   = 0.08

local FLOAT_Y      = 12
local TILT         = 9
local FLOAT_SPEED  = 1.4

local CIRCLE_X     = 22
local CIRCLE_Y     = 22
local CIRCLE_TIME  = 4

local started, ended, finished = false, false, false
local homeX, homeY = 0, 0
local strumBase = {}
local beatPop = 0
local shaderOn = false

function onCreate()
    makeLuaSprite('fusionTripVar', '', 0, 0)
    setProperty('fusionTripVar.x', 0)
    if shadersEnabled then
        initLuaShader('contrast')
        makeLuaSprite('fusionTripShader')
        setSpriteShader('fusionTripShader', 'contrast')
        setShaderFloat('fusionTripShader', 'brightness', 0)
        setShaderFloat('fusionTripShader', 'contrast', 1)
        setShaderFloat('fusionTripShader', 'saturation', 1)
    end
end

local function setWindowPos(x, y)
    setPropertyFromClass('openfl.Lib', 'application.window.x', x)
    setPropertyFromClass('openfl.Lib', 'application.window.y', y)
end

local function setShader(on)
    if not shadersEnabled or shaderOn == on then return end
    shaderOn = on
    if on then
        runHaxeCode("game.camVideo.setFilters([new ShaderFilter(game.getLuaObject('fusionTripShader').shader)]);")
    else
        runHaxeCode('game.camVideo.setFilters([]);')
    end
end

local function tintColour(hue, k)
    local h = (hue % 1) * 6
    local i = math.floor(h)
    local f = h - i
    local r, g, b
    if i == 0 then r, g, b = 1, f, 0
    elseif i == 1 then r, g, b = 1 - f, 1, 0
    elseif i == 2 then r, g, b = 0, 1, f
    elseif i == 3 then r, g, b = 0, 1 - f, 1
    elseif i == 4 then r, g, b = f, 0, 1
    else r, g, b = 1, 0, 1 - f end
    local mix = TINT * k
    r = math.floor(255 * (1 - mix + mix * r))
    g = math.floor(255 * (1 - mix + mix * g))
    b = math.floor(255 * (1 - mix + mix * b))
    return r * 65536 + g * 256 + b
end

function onStepHit()
    if not started and curStep >= START_STEP and curStep < END_STEP then
        started = true
        homeX = getPropertyFromClass('openfl.Lib', 'application.window.x')
        homeY = getPropertyFromClass('openfl.Lib', 'application.window.y')
        for i = 0, getProperty('playerStrums.length') - 1 do
            strumBase[i] = {
                getPropertyFromGroup('playerStrums', i, 'y'),
                getPropertyFromGroup('playerStrums', i, 'angle'),
            }
        end
        setShader(true)
        setVar('fusionWindowSway', true)
        doTweenX('fusionTripIn', 'fusionTripVar', 1, EASE_IN / playbackRate, 'sineInOut')
    end

    if started and not ended and curStep >= END_STEP then
        ended = true
        cancelTween('fusionTripIn')
        doTweenX('fusionTripOut', 'fusionTripVar', 0, EASE_OUT / playbackRate, 'sineInOut')
    end
end

function onBeatHit()
    if started and not ended then beatPop = 1 end
end

local function restoreAll()
    finished = true
    setVar('fusionWindowSway', false)
    setWindowPos(homeX, homeY)
    for i, base in pairs(strumBase) do
        setPropertyFromGroup('playerStrums', i, 'y', base[1])
        setPropertyFromGroup('playerStrums', i, 'angle', base[2])
    end
    setProperty('camVideo.zoom', 1)
    setProperty('camVideo.angle', 0)
    setProperty('camVideo.color', 0xFFFFFF)
    setShader(false)
end

function onTweenCompleted(tag)
    if tag == 'fusionTripOut' then restoreAll() end
end

function onUpdatePost(elapsed)
    if not started or finished then return end
    local k = getProperty('fusionTripVar.x')
    local t = getSongPosition() / 1000

    beatPop = beatPop * math.exp(-elapsed * 6)

    setProperty('camVideo.zoom', 1 + (ZOOM_BASE - 1 + ZOOM_BEAT * beatPop) * k)
    setProperty('camVideo.angle', math.sin(t * 0.6) * SWAY_ANGLE * k)
    setProperty('camVideo.color', tintColour(t * TINT_SPEED, k))
    if shaderOn then
        setShaderFloat('fusionTripShader', 'saturation', 1 + ((SAT_BASE - 1) + (SAT_BEAT - SAT_BASE) * beatPop) * k)
        setShaderFloat('fusionTripShader', 'contrast', 1 + (CON_BEAT - 1) * beatPop * k)
    end

    local ft = t * FLOAT_SPEED
    for i, base in pairs(strumBase) do
        setPropertyFromGroup('playerStrums', i, 'y', base[1] + math.sin(ft * 1.1 + i * 0.9) * FLOAT_Y * k)
        setPropertyFromGroup('playerStrums', i, 'angle', base[2] + math.sin(ft * 0.8 + i * 1.7) * TILT * k)
    end

    local phase = t / CIRCLE_TIME * 2 * math.pi
    setWindowPos(
        math.floor(homeX + math.sin(phase) * CIRCLE_X * k),
        math.floor(homeY - math.cos(phase) * CIRCLE_Y * k)
    )
end

function onGameOver()
    if started and not finished then restoreAll() end
end
function onDestroy()
    if started and not finished then restoreAll() end
    if shaderOn then setShader(false) end
end
