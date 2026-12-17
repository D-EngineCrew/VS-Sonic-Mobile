local originalWindowX = 0
local originalWindowY = 0

local middleScrollEnabled = false

local windowMoving = false
local windowShaking = false

local TARGET_WIDTH = 820
local TARGET_HEIGHT = 720

local ZOOM_AMOUNT = 0.95

local CAMERA_SHIFT_X = 230

local CAMERA_SHIFT_Y = 40

local previousWindowWidth = 0
local previousWindowHeight = 0
local previousWindowX = 0
local previousWindowY = 0
local squareActive = false

local DARTS = {
    { 612, -420, 0 },
    { 616, 420, 0 },
    { 620, 0, -180 },
    { 622, 0, 150 },
    { 624, -300, -150 },
    { 626, 300, 120 },
    { 644, 0, -180 },
    { 648, -420, 60 },
    { 650, 420, -60 },
    { 652, 0, 150 },
    { 654, 0, 0 },
}

local CIRCLE_START  = 627
local CIRCLE_END    = 644
local CIRCLE_LOOPS  = 2
local CIRCLE_RX     = 180
local CIRCLE_RY     = 120
local CIRCLE_WOBBLE = 0
local CIRCLE_SHAKE  = 4

local GLITCH_STEP       = 656
local GLITCH_SCALE_MIN  = 0.6
local GLITCH_SCALE_MAX  = 1.3
local GLITCH_SCALE_RATE = 0.06
local GLITCH_JUMP       = 40
local NOTE_GLITCH       = 18
local DASH_WINDUP     = 0.05
local DASH_PULLBACK   = 0.2
local DASH_THRUST     = 0.07
local DASH_OVERSHOOT  = 3.5
local DASH_GLITCH     = 80
local DASH_FLICKER    = true
local DASH_SETTLE     = 0.3
local DASH_SHUDDER    = 35
local DASH_IMPACT     = 0.025
local DASH_HUD_IMPACT = 0.012
local DASH_IMPACT_TIME = 0.25
local SWIRL_STEP = 660
local SWIRL_SHAKE = 8

local dartsDone = 0
local darting = false
local dartStart = 0
local dartBackX, dartBackY = 0, 0
local dartImpacted = false
local dartFromX, dartFromY, dartToX, dartToY = 0, 0, 0, 0
local windowX, windowY = 0, 0
local swirlStarted = false
local swirlStart = 0
local lastWinX, lastWinY = 0, 0
local circleStarted, circling = false, false
local circleStart, circleLength, circleAngle0, circleStartSize = 0, 1, 0, 1
local glitchStarted, glitching = false, false
local glitchTimer = 0
local strumOffsets = {}

local function setWindowVisible(visible)
    setPropertyFromClass('openfl.Lib', 'application.window.visible', visible)
    setPropertyFromClass('lime.app.Application', 'current.window.visible', visible)
end

local function setWindowOpacity(value)
    setPropertyFromClass('openfl.Lib', 'application.window.opacity', value)
    setPropertyFromClass('lime.app.Application', 'current.window.opacity', value)
end

function setWindowPos(x, y)
    lastWinX, lastWinY = x, y
    setPropertyFromClass('openfl.Lib', 'application.window.x', x)
    setPropertyFromClass('openfl.Lib', 'application.window.y', y)

    setPropertyFromClass('lime.app.Application', 'current.window.x', x)
    setPropertyFromClass('lime.app.Application', 'current.window.y', y)
end

function forceWindowSize()
    previousWindowWidth = getPropertyFromClass('lime.app.Application', 'current.window.width')
    previousWindowHeight = getPropertyFromClass('lime.app.Application', 'current.window.height')
    previousWindowX = getPropertyFromClass('lime.app.Application', 'current.window.x')
    previousWindowY = getPropertyFromClass('lime.app.Application', 'current.window.y')

    runHaxeCode([[
        setVar('oldScaleMode', FlxG.scaleMode);

        // a fullscreen or maximized window ignores resizing
        FlxG.fullscreen = false;
        FlxG.stage.window.maximized = false;
        FlxG.resizeWindow(]] .. TARGET_WIDTH .. [[, ]] .. TARGET_HEIGHT .. [[);
    ]])
    fitGameToWindow()

    runTimer('refitGame', 0.1)
    runTimer('refitGame2', 0.5)

    squareActive = true

    local screenX = getPropertyFromClass('lime.app.Application', 'current.window.display.bounds.x')
    local screenY = getPropertyFromClass('lime.app.Application', 'current.window.display.bounds.y')
    local screenW = getPropertyFromClass('lime.app.Application', 'current.window.display.bounds.width')
    local screenH = getPropertyFromClass('lime.app.Application', 'current.window.display.bounds.height')

    originalWindowX = math.floor(screenX + (screenW - TARGET_WIDTH) / 2)
    originalWindowY = math.floor(screenY + (screenH - TARGET_HEIGHT) / 2)

    setWindowPos(originalWindowX, originalWindowY)
end

function fitGameToWindow()
    addHaxeLibrary('StageSizeScaleMode', 'flixel.system.scaleModes')
    runHaxeCode([[
        var win = FlxG.stage.window;

        // the game doesn't notice when a script resizes the window,
        // so send it the same "window was resized" signal a mouse drag would
        win.onResize.dispatch(win.width, win.height);

        // the game screen becomes exactly the window size, so it fills the window
        // with no black bars, no stretching and nothing cut off - the extra width shows more stage
        FlxG.scaleMode = new StageSizeScaleMode();

        // make every camera (stage, HUD, pause menu) exactly the size of the game screen,
        // so they all line up and none of them leaves a black strip
        for (cam in FlxG.cameras.list) cam.setSize(FlxG.width, FlxG.height);
        FlxG.cameras.resize();
    ]])
end

function restoreGameScaling()
    runHaxeCode([[
        var old = getVar('oldScaleMode');
        if (old != null) FlxG.scaleMode = old;
    ]])
end

function onTimerCompleted(tag)
    if tag == 'refitGame' or tag == 'refitGame2' then
        fitGameToWindow()
    end
end

function restoreWindowSize()
    if not squareActive then return end
    squareActive = false

    runHaxeCode([[
        FlxG.resizeWindow(]] .. previousWindowWidth .. [[, ]] .. previousWindowHeight .. [[);
        FlxG.stage.window.onResize.dispatch(]] .. previousWindowWidth .. [[, ]] .. previousWindowHeight .. [[);
    ]])
    restoreGameScaling()

    setWindowPos(previousWindowX, previousWindowY)
end

function restoreWindow()
    windowMoving = false
    darting = false
    windowShaking = false
    circling = false
    if glitching then stopGlitch() end

    setWindowVisible(true)
    setWindowOpacity(1)
    setWindowPos(originalWindowX, originalWindowY)
end

function onCreate()
    local fixedZoom = getProperty('defaultCamZoom') * ZOOM_AMOUNT
    setProperty('defaultCamZoom', fixedZoom)
    setProperty('camGame.zoom', fixedZoom)

    forceWindowSize()
end

function onCreatePost()
    enableMiddleScroll()
end

function onBeatHit()

    if curBeat == 152 then
        restoreWindow()
    end

    if curBeat == 200 then
        windowMoving = false
        darting = false
        windowShaking = true

        setWindowPos(originalWindowX, originalWindowY)
    end

    if curBeat == 217 then
        windowMoving = false
        darting = false
        windowShaking = false

        setWindowPos(-10000, -10000)
    end
end

function startGlitch()
    glitchStarted = true
    glitching = true
    darting = false
    circling = false
    glitchTimer = 0

    for i = 0, getProperty('playerStrums.length') - 1 do
        strumOffsets[i] = {
            getPropertyFromGroup('playerStrums', i, 'offset.x'),
            getPropertyFromGroup('playerStrums', i, 'offset.y'),
        }
    end

    addHaxeLibrary('RatioScaleMode', 'flixel.system.scaleModes')
    runHaxeCode('FlxG.scaleMode = new RatioScaleMode();')
end

function stopGlitch()
    glitching = false

    runHaxeCode([[
        FlxG.stage.window.resize(]] .. TARGET_WIDTH .. [[, ]] .. TARGET_HEIGHT .. [[);
    ]])
    fitGameToWindow()
    runTimer('refitGame', 0.1)
    setWindowOpacity(1)
    setWindowPos(originalWindowX, originalWindowY)

    for i, off in pairs(strumOffsets) do
        setPropertyFromGroup('playerStrums', i, 'offset.x', off[1])
        setPropertyFromGroup('playerStrums', i, 'offset.y', off[2])
        setPropertyFromGroup('playerStrums', i, 'visible', true)
    end
end

function onStepHit()
    if swirlStarted or curStep >= 800 then return end

    if curStep >= SWIRL_STEP then
        if glitching then stopGlitch() end
        swirlStarted = true
        darting = false
        circling = false
        setWindowOpacity(1)
        windowShaking = false
        swirlStart = getSongPosition() / 1000
        windowMoving = true
        return
    end

    if glitchStarted then return end
    if curStep >= GLITCH_STEP then
        startGlitch()
        return
    end

    while dartsDone < #DARTS and curStep >= DARTS[dartsDone + 1][1] do
        dartsDone = dartsDone + 1
        local dart = DARTS[dartsDone]
        circling = false
        if dartsDone == 1 then lastWinX, lastWinY = originalWindowX, originalWindowY end
        dartFromX, dartFromY = lastWinX, lastWinY
        dartToX, dartToY = originalWindowX + dart[2], originalWindowY + dart[3]
        windowX, windowY = dartToX, dartToY
        dartBackX = dartFromX + (dartFromX - dartToX) * DASH_PULLBACK
        dartBackY = dartFromY + (dartFromY - dartToY) * DASH_PULLBACK
        dartStart = getSongPosition() / 1000
        dartImpacted = false
        darting = true
    end

    if not circleStarted and curStep >= CIRCLE_START and curStep < CIRCLE_END then
        circleStarted = true
        circling = true
        darting = false
        setWindowOpacity(1)
        circleStart = getSongPosition() / 1000
        circleLength = (CIRCLE_END - curStep) * stepCrochet / 1000
        local dx = (lastWinX - originalWindowX) / CIRCLE_RX
        local dy = (lastWinY - originalWindowY) / CIRCLE_RY
        circleAngle0 = math.atan2(dy, dx)
        circleStartSize = math.sqrt(dx * dx + dy * dy)
    end
end

function onUpdatePost(elapsed)
    setProperty('camGame.targetOffset.x', CAMERA_SHIFT_X)
    setProperty('camGame.targetOffset.y', CAMERA_SHIFT_Y)

    if middleScrollEnabled then placeNotesInMiddle() end

    if darting then
        local e = (getSongPosition() / 1000 - dartStart) * playbackRate
        local x, y = dartToX, dartToY
        local opacity = 1

        if e < 0 then
            x, y = dartFromX, dartFromY
        elseif e < DASH_WINDUP then
            local t = e / DASH_WINDUP
            local ease = t * t
            x = dartFromX + (dartBackX - dartFromX) * ease
            y = dartFromY + (dartBackY - dartFromY) * ease
        elseif e < DASH_WINDUP + DASH_THRUST then
            local t = (e - DASH_WINDUP) / DASH_THRUST
            local c1 = DASH_OVERSHOOT
            local c3 = c1 + 1
            local ease = 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
            x = dartBackX + (dartToX - dartBackX) * ease
            y = dartBackY + (dartToY - dartBackY) * ease
            if getRandomBool(70) then
                local jump = DASH_GLITCH * (1 - t * 0.5)
                x = x + getRandomFloat(-jump, jump)
                y = y + getRandomFloat(-jump, jump)
            end
            if DASH_FLICKER and getRandomBool(55) then opacity = getRandomFloat(0.25, 0.8) end
        elseif e < DASH_WINDUP + DASH_THRUST + DASH_SETTLE then
            if not dartImpacted then
                dartImpacted = true
                if DASH_IMPACT > 0 then cameraShake('camGame', DASH_IMPACT, DASH_IMPACT_TIME / playbackRate) end
                if DASH_HUD_IMPACT > 0 then cameraShake('camHUD', DASH_HUD_IMPACT, DASH_IMPACT_TIME / playbackRate) end
            end
            local t = (e - DASH_WINDUP - DASH_THRUST) / DASH_SETTLE
            local shudder = DASH_SHUDDER * (1 - t) * (1 - t)
            x = dartToX + getRandomFloat(-shudder, shudder)
            y = dartToY + getRandomFloat(-shudder, shudder)
        else
            darting = false
        end

        setWindowPos(math.floor(x), math.floor(y))
        setWindowOpacity(opacity)
    end

    if circling then
        local t = getSongPosition() / 1000 - circleStart
        local p = t / circleLength
        if p > 1 then p = 1 end
        local ease = (1 - math.cos(math.pi * p)) / 2
        local angle = circleAngle0 + ease * CIRCLE_LOOPS * 2 * math.pi
        local settle = math.min(1, p / 0.3)
        settle = settle * settle * (3 - 2 * settle)
        local r = circleStartSize + (1 - circleStartSize) * settle + math.sin(t * 20) * CIRCLE_WOBBLE
        setWindowPos(
            math.floor(originalWindowX + math.cos(angle) * CIRCLE_RX * r + getRandomInt(-CIRCLE_SHAKE, CIRCLE_SHAKE)),
            math.floor(originalWindowY + math.sin(angle) * CIRCLE_RY * r + getRandomInt(-CIRCLE_SHAKE, CIRCLE_SHAKE))
        )
    end

    if glitching then
        glitchTimer = glitchTimer - elapsed
        if glitchTimer <= 0 then
            glitchTimer = GLITCH_SCALE_RATE
            local w = math.floor(TARGET_WIDTH * getRandomFloat(GLITCH_SCALE_MIN, GLITCH_SCALE_MAX))
            local h = math.floor(TARGET_HEIGHT * getRandomFloat(GLITCH_SCALE_MIN, GLITCH_SCALE_MAX))
            runHaxeCode('FlxG.stage.window.resize(' .. w .. ', ' .. h .. ');')
            setWindowPos(
                math.floor(originalWindowX + (TARGET_WIDTH - w) / 2 + getRandomInt(-GLITCH_JUMP, GLITCH_JUMP)),
                math.floor(originalWindowY + (TARGET_HEIGHT - h) / 2 + getRandomInt(-GLITCH_JUMP, GLITCH_JUMP))
            )
            setWindowOpacity(getRandomBool(25) and getRandomFloat(0.4, 0.9) or 1)
        end
        for i, off in pairs(strumOffsets) do
            setPropertyFromGroup('playerStrums', i, 'offset.x', off[1] + getRandomInt(-NOTE_GLITCH, NOTE_GLITCH))
            setPropertyFromGroup('playerStrums', i, 'offset.y', off[2] + getRandomInt(-NOTE_GLITCH, NOTE_GLITCH))
            setPropertyFromGroup('playerStrums', i, 'visible', getRandomBool(80))
        end
    end

    if windowMoving then
        local time = getSongPosition() / 1000 - swirlStart

        local offsetX = math.sin(time * 3) * 220
        local offsetY = math.sin(time * 4) * 150

        setWindowPos(
            math.floor(originalWindowX + offsetX + getRandomInt(-SWIRL_SHAKE, SWIRL_SHAKE)),
            math.floor(originalWindowY + offsetY + getRandomInt(-SWIRL_SHAKE, SWIRL_SHAKE))
        )
    end

    if windowShaking then
        setWindowPos(
            originalWindowX + getRandomInt(-5, 5),
            originalWindowY + getRandomInt(-5, 5)
        )
    end
end

function fixGameOverCamera()
    windowMoving = false
    windowShaking = false
    runHaxeCode([[
        game.camOther.setSize(1280, 720);
        game.camOther.x = -230; // gameOver.lua tweens this, but tweens are paused on the game over screen
    ]])
end

function onGameOver()
    if glitching then stopGlitch() end
    fixGameOverCamera()
end

function onGameOverStart()
    fixGameOverCamera()
end

function onDestroy()
    restoreWindow()
    restoreWindowSize()
end

function enableMiddleScroll()
    if middleScrollEnabled then return end
    middleScrollEnabled = true
    placeNotesInMiddle()
end

function placeNotesInMiddle()
    local middle = getPropertyFromClass('flixel.FlxG', 'width') / 2

    for i = 0, 3 do
        setPropertyFromGroup('opponentStrums', i, 'x', -500)
        setPropertyFromGroup('playerStrums', i, 'x', middle - 224 + (i * 112))
    end
end
