local ZOOM_STEP     = 184
local PUNCH_STEP    = 188
local END_STEP      = 192

local ZOOM_1        = 1.15
local ZOOM_2        = 1.4
local ZOOM_1_TIME   = 0.4
local ZOOM_2_TIME   = 0.12
local BACK_TIME     = 0.35

local SATURATION    = 2.2
local CONTRAST      = 1.6
local POP_TIME      = 0.12

local normalZoom = 1
local zoomDone, punchDone, endDone = false, false, false
local shaderOn = false

function onCreate()
    makeLuaSprite('mindPopVar', '', 0, 0)
    setProperty('mindPopVar.x', 0)
    if shadersEnabled then
        initLuaShader('contrast')
        makeLuaSprite('mindPopShader')
        setSpriteShader('mindPopShader', 'contrast')
        setShaderFloat('mindPopShader', 'brightness', 0)
        setShaderFloat('mindPopShader', 'contrast', 1)
        setShaderFloat('mindPopShader', 'saturation', 1)
    end
end

local function zoomTo(zoom, seconds, ease)
    cancelTween('opponentZoom')
    cancelTween('mindZoom')
    setProperty('defaultCamZoom', zoom)
    doTweenZoom('mindZoom', 'camGame', zoom, seconds / playbackRate, ease)
end

local function setShader(on)
    if not shadersEnabled or shaderOn == on then return end
    shaderOn = on
    if on then
        runHaxeCode([[
            game.camGame.setFilters([new ShaderFilter(game.getLuaObject('mindPopShader').shader)]);
        ]])
    else
        runHaxeCode('game.camGame.setFilters([]);')
    end
end

function onStepHit()
    if not zoomDone and curStep >= ZOOM_STEP and curStep < END_STEP then
        zoomDone = true
        normalZoom = getProperty('defaultCamZoom')
        zoomTo(normalZoom * ZOOM_1, ZOOM_1_TIME, 'sineOut')
    end

    if zoomDone and not punchDone and curStep >= PUNCH_STEP and curStep < END_STEP then
        punchDone = true
        zoomTo(normalZoom * ZOOM_2, ZOOM_2_TIME, 'quadOut')
        setShader(true)
        doTweenX('mindPopIn', 'mindPopVar', 1, POP_TIME / playbackRate, 'quadOut')
    end

    if zoomDone and not endDone and curStep >= END_STEP then
        endDone = true
        zoomTo(normalZoom, BACK_TIME, 'sineInOut')
        cancelTween('mindPopIn')
        doTweenX('mindPopOut', 'mindPopVar', 0, BACK_TIME / playbackRate, 'sineInOut')
    end
end

function onTweenCompleted(tag)
    if tag == 'mindPopOut' then setShader(false) end
end

function onUpdatePost(elapsed)
    if shaderOn then
        local k = getProperty('mindPopVar.x')
        setShaderFloat('mindPopShader', 'saturation', 1 + (SATURATION - 1) * k)
        setShaderFloat('mindPopShader', 'contrast', 1 + (CONTRAST - 1) * k)
    end
end

function onDestroy()
    if shaderOn then
        shaderOn = false
        runHaxeCode('game.camGame.setFilters([]);')
    end
end
