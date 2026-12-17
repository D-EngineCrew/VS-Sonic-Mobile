addHaxeLibrary("Lib", "openfl")

local GO_FPS = 60
local SQUISH_FPS = 45
local SQUISH_AT = 79 / GO_FPS
local FADE_AT = SQUISH_AT + 38 / SQUISH_FPS - 0.15

local GO_SCALE = 720 / 320
local GO_X = 640 - 160 * GO_SCALE

local hasRetried = false

-- dying after the "i'll make you a part of me" checkpoint (Trinity, step 4304): the retry starts in fullscreen,
-- so the window stretches out to fill the screen when the player retries
local CP3_TIME = 438000
function retryFillsScreen()
    return songName == "Trinity" and (getPropertyFromClass('states.PlayState', 'checkpointTime') or 0) >= CP3_TIME
end

function stretchToFullscreen(duration)
    local fw = getPropertyFromClass('openfl.Lib', 'application.window.stage.fullScreenWidth') + 1
    local fh = getPropertyFromClass('openfl.Lib', 'application.window.stage.fullScreenHeight') + 1
    setVar('retryFillsScreen', true)
    setPropertyFromClass('openfl.Lib', 'application.window.borderless', true)
    for _, t in ipairs({{'width', fw}, {'height', fh}, {'x', 0}, {'y', 0}}) do
        cancelTween('fillScreen_'..t[1])
        runHaxeCode([[
        game.modchartTweens.set('fillScreen_]]..t[1]..[[',
            FlxTween.tween(Lib.application.window, {]]..t[1]..[[: ]]..t[2]..[[}, ]]..duration..[[, {ease: FlxEase.quintIn})
        );
        ]])
    end
end
local centerScreen = false
local fullscreenGO = false -- (died after the "i'll make you a part of me" checkpoint: 1280x720 window, stretching to fullscreen on the retry)
local TRY_OFF = 230*4

function centerWindow()
    runHaxeCode([[
        var stage = Lib.current.stage;
        var resolutionX = 0;
        var resolutionY = 0;

        if (stage.window != null)
        {
            var display = stage.window.display;

            if (display != null)
            {
                resolutionX = Math.ceil(display.currentMode.width * stage.window.scale);
                resolutionY = Math.ceil(display.currentMode.height * stage.window.scale);
            }
        }

        if(resolutionX <= 0){
            resolutionX = stage.stageWidth;
            resolutionY = stage.stageHeight;
        }

    Lib.application.window.x = Std.int((resolutionX - Lib.application.window.width)/2);
    Lib.application.window.y = Std.int((resolutionY - Lib.application.window.height)/2);
    ]])
end

function onGameOverStart()
    setPropertyFromClass('openfl.Lib', 'application.window.title', "")
    setPropertyFromClass('openfl.Lib', 'application.window.opacity', 1)

    runHaxeCode([[FlxG.game.setFilters([]);]])
    fullscreenGO = retryFillsScreen()
    if fullscreenGO then
        TRY_OFF = 2000
        -- the usual 820x720 window for the game over itself
        setPropertyFromClass('openfl.Lib', 'application.window.borderless', false)
        runHaxeCode([[
            FlxG.scaleMode = PlayState.getRatioScaleMode();
            FlxG.resizeGame(820, 720);
            FlxG.resizeWindow(820, 720);
        ]])
        setProperty('camOther.x', -230)
    end
    centerWindow()
    runTimer('recenter', 0.05)
    runTimer('recenter2', 0.3)

    setProperty("isEnding", true)

    runTimer('tryAgain', 1.5)
    runTimer('wompwomp', 1.8)
    runTimer('deadTrack', 2.5)

    makeLuaSprite('bg', '', -500, -500)
    makeGraphic('bg', 1, 1, '100410')
    scaleObject('bg', 2500, 2000)
    setScrollFactor('bg', 0, 0)
    if fullscreenGO then setObjectCamera('bg', 'other') end
    addLuaSprite('bg', false)

    makeAnimatedLuaSprite("gameOverChar", "gameOver/picoKyokaiGO", GO_X, 0)
    addAnimationByPrefix('gameOverChar', 'loss', 'picoKyokaiGO Intro', 30, false)
    addAnimationByPrefix('gameOverChar', 'idle', 'picoKyokaiGO idle', 30, true)
    addAnimationByPrefix('gameOverChar', 'confirm', 'picoKyokaiGO GO', GO_FPS, false)
    addAnimationByPrefix('gameOverChar', 'squish', 'picoKyokaiGO squish', SQUISH_FPS, false)
    playAnim("gameOverChar", "loss", true, false, 0)
    setProperty("gameOverChar.antialiasing", false)
    scaleObject("gameOverChar", GO_SCALE, GO_SCALE)
    setObjectCamera("gameOverChar", 'other')
    addLuaSprite("gameOverChar", false)

    makeLuaSprite("try", "gameOver/try", -TRY_OFF, -100)
    setProperty("try.antialiasing", false)
    scaleObject("try", 3.25, 3.25)
    setObjectCamera("try", 'other')
    addLuaSprite("try", false)

    makeLuaSprite("again", "gameOver/again", TRY_OFF, -100)
    setProperty("again.antialiasing", false)
    scaleObject("again", 3.25, 3.25)
    setObjectCamera("again", 'other')
    addLuaSprite("again", false)

    playSound("FirstDeath", 1, "FirstDeath")
end

function onGameOverConfirm(retry)
    if retry then
        hasRetried = true
        playAnim("gameOverChar", "confirm", true, false, 0)
        playSound("bfConfirm", 1)
        soundFadeOut("tryAgain", 0.3)

        doTweenX("try", "try", -TRY_OFF, 0.3, "linear")
        doTweenX("again", "again", TRY_OFF, 0.3, "linear")

        runTimer("squish", SQUISH_AT)
        runTimer("fadeOut", FADE_AT)
    else
        stopSound("tryAgain")
    end
end

function onUpdate(elapsed)
    if getProperty("gameOverChar.animation.curAnim.name") == "loss" and getProperty("gameOverChar.animation.curAnim.finished") then
        playAnim("gameOverChar", "idle", true, false, 0)
    end

    if centerScreen then
        centerWindow()
    end
end

function onTimerCompleted(tag, loops, loopsLeft)
    if tag == 'recenter' or tag == 'recenter2' then
        centerWindow()
    end

    if tag == 'tryAgain' then
        doTweenX("try", "try", 230, 1.0, "bounceOut")
        doTweenX("again", "again", 230, 1.0, "bounceOut")
    end

    if tag == 'wompwomp' then
        setPropertyFromClass('openfl.Lib', 'application.window.title', "TRY AGAIN")
    end

    if tag == 'deadTrack' then
        if not hasRetried then
            playSound("MusicGO", 1, "tryAgain")
        end
        setProperty("isEnding", false)
    end

    if tag == 'squish' then
        playAnim("gameOverChar", "squish", true, false, 0)
        playSound('HandGrab', 1, 'HandGrab')
        if fullscreenGO then
            -- stretch the (square, full-height) sprite out to the 16:9 screen with the grab
            doTweenX('goStretch', 'gameOverChar.scale', 1280 / 320, 0.2, 'quadOut')
            stretchToFullscreen(0.3)
        else
            centerScreen = true
            doTweenWindow('16:9', 'width', 1280, 0.2, 'quadOut', 1)
            doTweenWindow('16:9 (2)', 'height', 720, 0.2, 'quadOut', 1)
        end
    end

    if tag == 'fadeOut' then
        makeLuaSprite("blue", 0, 0)
        makeGraphic('blue', 1280, 720, '0000FF')
        setScrollFactor('blue', 0, 0)
        setObjectCamera('blue', 'other')
        setProperty('blue.antialiasing', false)
        addLuaSprite('blue', true)
        setBlendMode("blue", 'multiply')
        setProperty('blue.alpha', 0.0)

        centerScreen = false

        doTweenAlpha("blue", "blue", 1, 0.3, "sineOut")
        cameraFade("other", "000000", 0.5, 'linear')
    end
end

function onSoundFinished(tag)
    if tag == 'tryAgain' and not hasRetried then
        playSound("MusicGO", 1, "tryAgain")
    end
end

function doTweenWindow(tag, var, value, duration, ease, types)
    cancelTween(tag)

    runHaxeCode([[
    game.modchartTweens.set(']]..tag..[[',
        FlxTween.tween(Lib.application.window,
            {]]..var..[[: ]]..value..[[},
            ]]..duration..[[,
            {ease: FlxEase.]]..ease..[[,
            type: ]]..types..[[
        })
    );
    ]])
end
