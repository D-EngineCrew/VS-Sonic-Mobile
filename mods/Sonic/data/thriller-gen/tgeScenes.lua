local FIRST_PERSON = 'sonicFirstPerson'
local NOBODY       = 'nobody'
local MIDARETA     = 'sonicMidareta'

local PATH_STEP   = 244
local TRIPPY_STEP = 612

local pathDone = false
local trippyDone = false

local PAN_START_STEP = 16
local PAN_END_STEP   = 32
local PAN_HEIGHT     = 600

local PLAYER_FADED_ALPHA = 0
local PLAYER_FADE_TIME   = 0.4

local OPPONENT_ZOOM = 1.15
local ZOOM_TIME     = 0.6
local baseZoom = 1

local SEGA_START_STEP = 735
local SEGA_END_STEP   = 740
local SEGA_SHAKE      = 8
local segaShown = false
local segaHidden = false
local segaX = 0
local segaY = 0

local GLITCH_START_STEP = 224
local GLITCH_END_STEP   = 244
local DARK_BRIGHTNESS   = -0.45
local DARK_SATURATION   = 0.3
local glitchStarted = false
local glitchEnded = false

local GLITCH2_START_STEP = 612
local GLITCH2_END_STEP   = 867
local glitch2Started = false
local glitch2Ended = false

local COUNTDOWN = {
    [260] = 'three',
    [264] = 'two',
    [268] = 'one',
    [272] = 'go',
}
local COUNTDOWN_END_STEP = 276
local COUNTDOWN_SCALE = 1.5
local countdownShown = {}
local countdownDone = false

local LYRIC_STEPS = {
    {388, 'youareflawed', 'you'},
    {390, 'youareflawed', 'are'},
    {392, 'youareflawed', 'flawed'},
    {396, 'youareflawed', false},
    {396, 'iamgod', 'i'},
    {398, 'iamgod', 'am'},
    {400, 'iamgod', 'god'},
    {404, 'iamgod', false},
}
local LYRIC_SCALE  = 2.5
local LYRIC_Y      = 560
local LYRIC_MARGIN = 40
local lyricDone = {}

local NOTE_CAM_END_STEP = 404
local NOTE_CAM_AMOUNT = 25
local NOTE_CAM_SPEED  = 8
local NOTE_CAM_HOLD   = 0.5
local NOTE_CAM_LAYERS = {
    {'trees', 0.8},
    {'floor', 1},
    {'dad', 1},
}
local NOTE_DIRS = { [0] = {-1, 0}, [1] = {0, 1}, [2] = {0, -1}, [3] = {1, 0} }
local noteCamOn = false
local noteCamX, noteCamY = 0, 0
local noteCamTargetX, noteCamTargetY = 0, 0
local noteCamTimer = 0
local layerBase = {}

local HUD2_HIDE_STEP = 160
local HUD2_SHOW_STEP = 276
local HUD2_FADE_OUT  = 0.5
local HUD2_FADE_IN   = 0.3
local hud2Hidden = false
local hud2Shown = false

local HUD_HIDE_STEP = 404
local HUD_SHOW_STEP = 532
local HUD_FADE_IN   = 0.3
local hudHidden = false
local hudShown = false

local LA_STEPS = {32, 34, 40, 42, 48, 50, 56, 58, 64, 66, 72, 74}
local LA_OFFSET_X = 100
local LA_OFFSET_Y = -30
local LA_SCALE    = 2
local LA_TIME     = 1
local laDone = {}

local BLACK_HOLD = 1
local BLACK_FADE = 1
local START_HUD_FADE = 0.25
local startHudHidden = true

local panTargetX = 0
local panTargetY = 0
local panStarted = false
local panDone = false

function onCreate()
    addCharacterToList(FIRST_PERSON, 'dad')
    addCharacterToList(MIDARETA, 'dad')
    addCharacterToList(NOBODY, 'boyfriend')

    makeScene('sky',        'tgeBG/sky',        100, -120, 0.2, 3)
    makeScene('mountains',  'tgeBG/mountains',  -20,    0, 0.5, 3.8)
    makeScene('farLayer',   'tgeBG/farLayer',   100,  270, 0.6, 3.22)
    makeScene('backLayer',  'tgeBG/backLayer',   65,  350, 0.8, 3.22)
    makeScene('frontLayer', 'tgeBG/frontLayer',  80,  440, 1,   3.22)

    makeLuaSprite('bg', '', 0, 0)
    makeGraphic('bg', 1, 1, '070727')
    setScrollFactor('bg', 0, 0)
    scaleObject('bg', 2000, 2000)
    setProperty('bg.antialiasing', false)
    setProperty('bg.alpha', 0.001)
    addLuaSprite('bg', false)

    makeScene('trees', 'tgeBG/trees', 250, 440, 0.8, 2)
    setProperty('trees.alpha', 0.001)

    makeScene('floor', 'tgeBG/floor', 230, 525, 1, 2)
    setProperty('floor.alpha', 0.001)

    makeAnimatedLuaSprite('trippyBG', 'trippyBG', 0, 0)
    addAnimationByPrefix('trippyBG', 'trippyBG', 'trippyBG', 15, true)
    setProperty('trippyBG.antialiasing', false)
    setProperty('trippyBG.alpha', 0.001)
    setScrollFactor('trippyBG', 0, 0)
    scaleObject('trippyBG', 6, 6)
    addLuaSprite('trippyBG', false)

    if not flashingLights then
        setProperty('trippyBG.visible', false)
    end

    makeLuaSprite('tgeDarkVar', '', 0, 0)
    setProperty('tgeDarkVar.x', 0)
    setProperty('tgeDarkVar.y', 1)

    if shadersEnabled then
        initLuaShader('glitch')
        initLuaShader('contrast')

        makeLuaSprite('tgeGlitchShader')
        setSpriteShader('tgeGlitchShader', 'glitch')

        makeLuaSprite('tgeDarkShader')
        setSpriteShader('tgeDarkShader', 'contrast')
        setShaderFloat('tgeDarkShader', 'brightness', 0)
        setShaderFloat('tgeDarkShader', 'contrast', 1)
        setShaderFloat('tgeDarkShader', 'saturation', 1)
    else
        makeLuaSprite('tgeDarkOverlay', '', 0, 0)
        makeGraphic('tgeDarkOverlay', 1, 1, '000000')
        scaleObject('tgeDarkOverlay', 3000, 2000)
        screenCenter('tgeDarkOverlay')
        setScrollFactor('tgeDarkOverlay', 0, 0)
        setProperty('tgeDarkOverlay.alpha', 0)
        addLuaSprite('tgeDarkOverlay', true)
    end

    makeLuaSprite('tgeStartBlack', '', 0, 0)
    makeGraphic('tgeStartBlack', 1, 1, '000000')
    scaleObject('tgeStartBlack', 3000, 2000)
    screenCenter('tgeStartBlack')
    setScrollFactor('tgeStartBlack', 0, 0)
    addLuaSprite('tgeStartBlack', true)

    makeAnimatedLuaSprite('tgeCountdown', 'countdown', 0, 0)
    addAnimationByPrefix('tgeCountdown', 'three', 'three', 10, false)
    addAnimationByPrefix('tgeCountdown', 'two', 'two', 10, false)
    addAnimationByPrefix('tgeCountdown', 'one', 'one', 10, false)
    addAnimationByPrefix('tgeCountdown', 'go', 'go', 15, false)
    playAnim('tgeCountdown', 'three', true)
    setProperty('tgeCountdown.antialiasing', false)
    scaleObject('tgeCountdown', COUNTDOWN_SCALE, COUNTDOWN_SCALE)
    setObjectCamera('tgeCountdown', 'other')
    setProperty('tgeCountdown.alpha', 0.001)
    addLuaSprite('tgeCountdown', true)

    makeLyric('youareflawed', {you = '1you2', are = '2are2', flawed = '3flawed'})
    makeLyric('iamgod', {i = '1i0', am = '2am0', god = '3god0'})

    makeLuaSprite('spookySega', 'spookySega', 0, 0)
    setProperty('spookySega.antialiasing', false)
    setObjectCamera('spookySega', 'other')
    setProperty('spookySega.alpha', 0.001)
    addLuaSprite('spookySega', true)
end

function makeLyric(tag, words)
    makeAnimatedLuaSprite(tag, 'tgeBG/tgeLyrics', 0, 0)
    for anim, prefix in pairs(words) do
        addAnimationByPrefix(tag, anim, prefix, 1, false)
    end
    setProperty(tag .. '.antialiasing', false)
    scaleObject(tag, LYRIC_SCALE, LYRIC_SCALE)
    setObjectCamera(tag, 'hud')
    setProperty(tag .. '.alpha', 0.001)
    addLuaSprite(tag, true)
end

function floatLa(i)
    local tag = 'tgeLa' .. i
    makeAnimatedLuaSprite(tag, 'tgeBG/tgeLyrics', getProperty('dad.x') + LA_OFFSET_X, getProperty('dad.y') + LA_OFFSET_Y)
    addAnimationByPrefix(tag, 'la', getRandomInt(1, 7) .. 'la', 1, false)
    scaleObject(tag, LA_SCALE, LA_SCALE)
    setProperty(tag .. '.antialiasing', false)
    addLuaSprite(tag, false)

    local t = LA_TIME / playbackRate
    doTweenX('tgeLaX' .. i, tag, getProperty(tag .. '.x') + getRandomInt(200, 300), t, 'linear')
    doTweenY('tgeLaY' .. i, tag, getProperty(tag .. '.y') + getRandomInt(-200, -100), t, 'linear')
    doTweenAlpha('tgeLaAlpha' .. i, tag, 0, t, 'quadIn')
end

function showLyric(tag, anim)
    playAnim(tag, anim, true)
    local W = getPropertyFromClass('flixel.FlxG', 'width')
    if tag == 'iamgod' then
        setProperty(tag .. '.x', W - LYRIC_MARGIN - getProperty(tag .. '.width'))
    else
        setProperty(tag .. '.x', LYRIC_MARGIN)
    end
    setProperty(tag .. '.y', LYRIC_Y)
    setProperty(tag .. '.alpha', 1)
end

function fitSega()
    local W = getPropertyFromClass('flixel.FlxG', 'width')
    local H = getPropertyFromClass('flixel.FlxG', 'height')
    local s = H / getProperty('spookySega.frameHeight')
    setProperty('spookySega.scale.x', s)
    setProperty('spookySega.scale.y', s)
    updateHitbox('spookySega')
    segaX = (W - getProperty('spookySega.width')) / 2
    segaY = (H - getProperty('spookySega.height')) / 2
    setProperty('spookySega.x', segaX)
    setProperty('spookySega.y', segaY)
end

function onUpdatePost(elapsed)
    updateNoteCam(elapsed)

    if startHudHidden then
        setProperty('camHUD.alpha', 0)
    end
    if glitchStarted and not glitchEnded and shadersEnabled then
        setShaderFloat('tgeGlitchShader', 'iTime', os.clock())
        setShaderFloat('tgeDarkShader', 'brightness', getProperty('tgeDarkVar.x'))
        setShaderFloat('tgeDarkShader', 'saturation', getProperty('tgeDarkVar.y'))
    end

    if glitch2Started and not glitch2Ended and shadersEnabled then
        setShaderFloat('tgeGlitchShader', 'iTime', os.clock())
    end
    if segaShown and not segaHidden and SEGA_SHAKE > 0 then
        setProperty('spookySega.x', segaX + getRandomInt(-SEGA_SHAKE, SEGA_SHAKE))
        setProperty('spookySega.y', segaY + getRandomInt(-SEGA_SHAKE, SEGA_SHAKE))
    end
end

function makeScene(tag, image, x, y, scroll, scale)
    makeLuaSprite(tag, image, x, y)
    setScrollFactor(tag, scroll, scroll)
    scaleObject(tag, scale, scale)
    setProperty(tag .. '.antialiasing', false)
    addLuaSprite(tag, false)
end

function onCreatePost()
    baseZoom = getProperty('defaultCamZoom')
    runHaxeCode('game.moveCameraSection(' .. math.floor(PAN_END_STEP / 16) .. ');')
    panTargetX = getProperty('camFollow.x')
    panTargetY = getProperty('camFollow.y')

    setProperty('isCameraOnForcedPos', true)
    setProperty('camFollow.x', panTargetX)
    setProperty('camFollow.y', panTargetY - PAN_HEIGHT)
    runHaxeCode('game.camGame.snapToTarget();')
end

function onSongStart()
    playAnim('dad', 'idle', false, false, 0)

    runTimer('tgeStartBlackFade', BLACK_HOLD / playbackRate)
end

function onTimerCompleted(tag)
    if tag == 'tgeStartBlackFade' then
        doTweenAlpha('tgeStartBlackFade', 'tgeStartBlack', 0, BLACK_FADE / playbackRate, 'linear')

        startHudHidden = false
        cancelTween('holy shit2')
        doTweenAlpha('tgeStartHud', 'camHUD', 1, START_HUD_FADE / playbackRate, 'linear')
    end
end

function onTweenCompleted(tag)
    if tag == 'tgeStartBlackFade' then
        removeLuaSprite('tgeStartBlack', true)
    end

    local laNum = string.match(tag, '^tgeLaAlpha(%d+)$')
    if laNum then
        removeLuaSprite('tgeLa' .. laNum, true)
    end
end

function onSectionHit()
    local target = 1
    if not mustHitSection then
        target = PLAYER_FADED_ALPHA
    end

    if getProperty('boyfriend.alpha') ~= target then
        doTweenAlpha('playerFade', 'boyfriend', target, PLAYER_FADE_TIME / playbackRate, 'sineInOut')
    end

    local zoom = baseZoom
    if not mustHitSection and not getProperty('isCameraOnForcedPos') then
        zoom = baseZoom * OPPONENT_ZOOM
    end

    if getProperty('defaultCamZoom') ~= zoom then
        setProperty('defaultCamZoom', zoom)
        doTweenZoom('opponentZoom', 'camGame', zoom, ZOOM_TIME / playbackRate, 'sineInOut')
    end
end

function onStepHit()
    if curStep >= PAN_START_STEP and not panStarted then
        panStarted = true

        local fromY = getProperty('camFollow.y')
        runHaxeCode('game.moveCameraSection(' .. math.floor(PAN_END_STEP / 16) .. ');')
        panTargetX = getProperty('camFollow.x')
        panTargetY = getProperty('camFollow.y')
        setProperty('camFollow.x', panTargetX)
        setProperty('camFollow.y', fromY)

        local steps = PAN_END_STEP - math.max(curStep, PAN_START_STEP)
        local seconds = steps * stepCrochet / 1000 / playbackRate
        doTweenY('introPan', 'camFollow', panTargetY, seconds, 'sineInOut')
    end

    if curStep >= PAN_END_STEP and not panDone then
        panDone = true
        cancelTween('introPan')
        setProperty('camFollow.y', panTargetY)
        setProperty('isCameraOnForcedPos', false)
    end

    if curStep >= GLITCH_START_STEP and curStep < GLITCH_END_STEP and not glitchStarted then
        glitchStarted = true
        local seconds = (GLITCH_END_STEP - curStep) * stepCrochet / 1000 / playbackRate

        if shadersEnabled then
            runHaxeCode([[
                game.camGame.setFilters([
                    new ShaderFilter(game.getLuaObject('tgeDarkShader').shader),
                    new ShaderFilter(game.getLuaObject('tgeGlitchShader').shader)
                ]);
            ]])
            doTweenX('tgeDarken', 'tgeDarkVar', DARK_BRIGHTNESS, seconds, 'quadIn')
            doTweenY('tgeDesaturate', 'tgeDarkVar', DARK_SATURATION, seconds, 'quadIn')
        else
            doTweenAlpha('tgeDarken', 'tgeDarkOverlay', -DARK_BRIGHTNESS * 1.5, seconds, 'quadIn')
        end
    end

    if curStep >= GLITCH_END_STEP and not glitchEnded then
        glitchEnded = true
        cancelTween('tgeDarken')
        cancelTween('tgeDesaturate')
        if shadersEnabled then
            runHaxeCode('game.camGame.setFilters([]);')
        else
            removeLuaSprite('tgeDarkOverlay', true)
        end
    end

    if curStep >= GLITCH2_START_STEP and curStep < GLITCH2_END_STEP and not glitch2Started then
        glitch2Started = true
        if shadersEnabled then
            runHaxeCode([[
                game.camGame.setFilters([new ShaderFilter(game.getLuaObject('tgeGlitchShader').shader)]);
            ]])
        end
    end

    if curStep >= GLITCH2_END_STEP and not glitch2Ended then
        glitch2Ended = true
        if shadersEnabled then
            runHaxeCode('game.camGame.setFilters([]);')
        end
    end

    if not countdownDone then
        local latest = nil
        for step, _ in pairs(COUNTDOWN) do
            if curStep >= step and (latest == nil or step > latest) then latest = step end
        end

        if latest ~= nil and not countdownShown[latest] and curStep < COUNTDOWN_END_STEP then
            countdownShown[latest] = true
            do
                playAnim('tgeCountdown', COUNTDOWN[latest], true)
                local W = getPropertyFromClass('flixel.FlxG', 'width')
                local H = getPropertyFromClass('flixel.FlxG', 'height')
                setProperty('tgeCountdown.x', (W - getProperty('tgeCountdown.width')) / 2)
                setProperty('tgeCountdown.y', (H - getProperty('tgeCountdown.height')) / 2)
                setProperty('tgeCountdown.alpha', 1)
            end
        end

        if curStep >= COUNTDOWN_END_STEP then
            countdownDone = true
            removeLuaSprite('tgeCountdown', true)
        end
    end

    if curStep >= NOTE_CAM_END_STEP and noteCamOn then
        stopNoteCam()
    end

    for i, step in ipairs(LA_STEPS) do
        if curStep >= step and not laDone[i] then
            laDone[i] = true
            floatLa(i)
        end
    end

    for i, entry in ipairs(LYRIC_STEPS) do
        if curStep >= entry[1] and not lyricDone[i] then
            lyricDone[i] = true
            if entry[3] then
                showLyric(entry[2], entry[3])
            else
                removeLuaSprite(entry[2], true)
            end
        end
    end

    if curStep >= HUD2_HIDE_STEP and curStep < HUD2_SHOW_STEP and not hud2Hidden then
        hud2Hidden = true
        doTweenAlpha('tgeHud2', 'camHUD', 0, HUD2_FADE_OUT / playbackRate, 'linear')
    end

    if curStep >= HUD2_SHOW_STEP and not hud2Shown then
        hud2Shown = true
        doTweenAlpha('tgeHud2', 'camHUD', 1, HUD2_FADE_IN / playbackRate, 'linear')
    end

    if curStep >= HUD_HIDE_STEP and curStep < HUD_SHOW_STEP and not hudHidden then
        hudHidden = true
        cancelTween('tgeHudBack')
        setProperty('camHUD.alpha', 0)
    end

    if curStep >= HUD_SHOW_STEP and not hudShown then
        hudShown = true
        doTweenAlpha('tgeHudBack', 'camHUD', 1, HUD_FADE_IN / playbackRate, 'linear')
    end

    if curStep >= SEGA_START_STEP and curStep < SEGA_END_STEP and not segaShown then
        segaShown = true
        fitSega()
        setProperty('spookySega.alpha', 1)
    end

    if curStep >= SEGA_END_STEP and not segaHidden then
        segaHidden = true
        removeLuaSprite('spookySega', true)
    end

    if curStep >= PATH_STEP and not pathDone then
        pathDone = true
        goPathChooser()
    end

    if curStep >= TRIPPY_STEP and not trippyDone then
        trippyDone = true
        goTrippy()
    end
end

function goPathChooser()
    for _, tag in ipairs({'sky', 'mountains', 'farLayer', 'backLayer', 'frontLayer'}) do
        setProperty(tag .. '.visible', false)
    end
    setProperty('bg.alpha', 1)
    setProperty('trees.alpha', 1)
    setProperty('floor.alpha', 1)

    triggerEvent('Change Character', 'dad', FIRST_PERSON)
    triggerEvent('Change Character', 'bf', NOBODY)

    setProperty('dad.y', getProperty('dad.y') + 15)
    setProperty('dad.scale.x', 1.7)
    setProperty('dad.scale.y', 1.7)
    updateHitbox('dad')

    setProperty('isCameraOnForcedPos', true)
    cancelTween('opponentZoom')
    setProperty('defaultCamZoom', baseZoom)
    setProperty('camGame.zoom', baseZoom)
    setProperty('camFollow.x', screenWidth / 2)
    setProperty('camFollow.y', screenHeight / 2 + 350)

    pinToScreenCentre('trees')
    pinToScreenCentre('floor')
    pinToScreenCentre('dad')

    growFromFeet('dad', DAD_SIZE)

    for _, layer in ipairs(NOTE_CAM_LAYERS) do
        layerBase[layer[1]] = {getProperty(layer[1] .. '.x'), getProperty(layer[1] .. '.y')}
    end
    noteCamOn = true
end

function noteCamPush(dir)
    if not noteCamOn then return end
    local d = NOTE_DIRS[dir % 4]
    noteCamTargetX = d[1] * NOTE_CAM_AMOUNT
    noteCamTargetY = d[2] * NOTE_CAM_AMOUNT
    noteCamTimer = NOTE_CAM_HOLD
end

function goodNoteHit(id, dir, noteType, isSustain)
    noteCamPush(dir)
end

function opponentNoteHit(id, dir, noteType, isSustain)
    noteCamPush(dir)
end

function updateNoteCam(elapsed)
    if not noteCamOn then return end

    noteCamTimer = noteCamTimer - elapsed
    if noteCamTimer <= 0 then
        noteCamTargetX, noteCamTargetY = 0, 0
    end

    local t = math.min(1, elapsed * NOTE_CAM_SPEED)
    noteCamX = noteCamX + (noteCamTargetX - noteCamX) * t
    noteCamY = noteCamY + (noteCamTargetY - noteCamY) * t

    for _, layer in ipairs(NOTE_CAM_LAYERS) do
        local base = layerBase[layer[1]]
        if base then
            setProperty(layer[1] .. '.x', base[1] - noteCamX * layer[2])
            setProperty(layer[1] .. '.y', base[2] - noteCamY * layer[2])
        end
    end
end

DAD_SIZE = 2.0

function growFromFeet(tag, size)
    local midX   = getProperty(tag .. '.x') + getProperty(tag .. '.width') / 2
    local bottom = getProperty(tag .. '.y') + getProperty(tag .. '.height')

    setProperty(tag .. '.scale.x', size)
    setProperty(tag .. '.scale.y', size)
    updateHitbox(tag)

    setProperty(tag .. '.x', midX - getProperty(tag .. '.width') / 2)
    setProperty(tag .. '.y', bottom - getProperty(tag .. '.height'))
end

local PIN_NUDGE = {
    trees = {0, 0},
    floor = {0, 0},
    dad   = {120, 45},
    midareta = {0, 0},
}

function pinToScreenCentre(tag, nudgeKey, centreY)
    nudgeKey = nudgeKey or tag
    local camW = getProperty('camGame.width')
    local camH = getProperty('camGame.height')

    local scrollY = getProperty('camFollow.y') + getProperty('camGame.targetOffset.y') - camH / 2

    local sfY = getProperty(tag .. '.scrollFactor.y')
    local screenY = getProperty(tag .. '.y') - scrollY * sfY

    if centreY then
        screenY = (camH - getProperty(tag .. '.height')) / 2
    end

    setScrollFactor(tag, 0, 0)
    setProperty(tag .. '.x', (camW - getProperty(tag .. '.width')) / 2 + PIN_NUDGE[nudgeKey][1])
    setProperty(tag .. '.y', screenY + PIN_NUDGE[nudgeKey][2])
end

function stopNoteCam()
    noteCamOn = false
    for _, layer in ipairs(NOTE_CAM_LAYERS) do
        local base = layerBase[layer[1]]
        if base then
            setProperty(layer[1] .. '.x', base[1])
            setProperty(layer[1] .. '.y', base[2])
        end
    end
    layerBase = {}
end

function goTrippy()
    stopNoteCam()

    setProperty('trees.alpha', 0)
    setProperty('floor.alpha', 0)
    setProperty('trippyBG.alpha', 1)

    triggerEvent('Change Character', 'dad', MIDARETA)

    setProperty('isCameraOnForcedPos', true)
    cancelTween('opponentZoom')
    setProperty('defaultCamZoom', baseZoom)
    setProperty('camGame.zoom', baseZoom)
    pinToScreenCentre('dad', 'midareta', true)
end
