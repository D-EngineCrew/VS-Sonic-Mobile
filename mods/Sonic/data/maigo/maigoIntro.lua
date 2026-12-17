local CARD_IMAGE = 'titleCard/maigo'
local CARD_TIME = 2
local HUD_STEP = 92
local HUD_FADE_TIME = 1

local allowCountdown = false
local useImage = false
local hudShown = false

function onCreate()
    useImage = checkFileExists('images/' .. CARD_IMAGE .. '.png')

    makeLuaSprite('maigoCardBG', '', 0, 0)
    makeGraphic('maigoCardBG', 1, 1, '100410')
    setScrollFactor('maigoCardBG', 0, 0)
    setObjectCamera('maigoCardBG', 'other')
    scaleObject('maigoCardBG', 2000, 2000)
    setProperty('maigoCardBG.alpha', 0.001)
    addLuaSprite('maigoCardBG', false)

    if useImage then
        makeLuaSprite('maigoCard', CARD_IMAGE, 0, 0)
        setProperty('maigoCard.antialiasing', false)
        setObjectCamera('maigoCard', 'other')
        setProperty('maigoCard.alpha', 0)
        addLuaSprite('maigoCard', false)
    else
        makeLuaText('maigoCard', (songName:gsub('!', '')), 0, 0, 0)
        setTextSize('maigoCard', 50)
        setTextFont('maigoCard', '3dBlast.ttf')
        setObjectCamera('maigoCard', 'other')
        setProperty('maigoCard.alpha', 0)
        addLuaText('maigoCard')
    end

    setProperty('skipCountdown', true)
    setProperty('camHUD.alpha', 0.0001)
    setProperty('camGame.alpha', 0.0001)
end

function onStartCountdown()
    if not allowCountdown then
        allowCountdown = true
        runTimer('maigoShowCard', 0.5)
        return Function_Stop
    end
end

function onTimerCompleted(tag)
    if tag == 'maigoShowCard' then
        local W = getPropertyFromClass('flixel.FlxG', 'width')
        local H = getPropertyFromClass('flixel.FlxG', 'height')
        if useImage then
            local s = H / getProperty('maigoCard.frameHeight')
            scaleObject('maigoCard', s, s)
        end
        setProperty('maigoCard.x', (W - getProperty('maigoCard.width')) / 2)
        setProperty('maigoCard.y', (H - getProperty('maigoCard.height')) / 2)

        doTweenAlpha('maigoCardBGIn', 'maigoCardBG', 1, 0.25, 'quadInOut')
        doTweenAlpha('maigoCardIn', 'maigoCard', 1, 0.25, 'quadInOut')
        playSound('begin', 1)
        runTimer('maigoEndCard', CARD_TIME)
    end

    if tag == 'maigoEndCard' then
        doTweenAlpha('maigoCardBGIn', 'maigoCardBG', 0, 0.25, 'quadInOut')
        doTweenAlpha('maigoCardIn', 'maigoCard', 0, 0.25, 'quadInOut')
        runTimer('maigoStartSong', 0.5)
    end

    if tag == 'maigoStartSong' then
        startCountdown()
        setProperty('camGame.alpha', 1)
    end
end

function onStepHit()
    if curStep >= HUD_STEP and not hudShown then
        hudShown = true
        doTweenAlpha('maigoHUDIn', 'camHUD', 1, HUD_FADE_TIME, 'sineInOut')
    end
end
