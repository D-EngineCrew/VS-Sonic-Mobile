--test by snow

local finish = false
local deaths = 1

local victoryActive = false

local STOPFUCKINGLOOPINGDUMBASS = false

local highestCombo = 0

local bgUpdate = false
local bfUpdate = false

local jumpyBoi = false

local badEnding = false
local badPhase = 'none'
local badCount = 10
local badLastShown = 11
local badTime = 0
local badTimer = 21.7
local badDrownTime = 0
local badDefeat = false
local badUnlockedShown = false
local BAD_START = 12.0 -- (seconds into the victory screen; "press space" shows at 6, so ~6s of it)
local BAD_MUSIC_FADE = 2.0
local BAD_UNLOCK_TIME = 2.0
local BAD_UNLOCK_AT = 4 -- the press works the whole time the countdown shows 02 (badTimer 6 down to 4)

local PICO_VICTORY_SONGS = { ['thriller-gen'] = true }
local PICO_GOOD_ENDING_SONGS = { ['trinity'] = true }
local goodEndingSong = false
local showCharVictory = false
local BF_VICTORY_PLAYERS = { bfTGE = true }
local PICO_VICTORY_SCALE = 820 / 380
local PICO_VICTORY_X = 230
local PICO_VICTORY_Y = 720 - 380 * PICO_VICTORY_SCALE
local PICO_VICTORY_BG = '070727'
local PICO_VICTORY_FPS = 30
local victoryCharX = 230

local PICO_BUILDUP_SOUND = 'victoryBuildUp'
local PICO_MUSIC_SOUND = 'VictoryPico'
local PICO_LYRICS_Y = 70
local isPicoVictory = false
local picoRevealed = false
local picoMusicOn = false
local picoLyricShown = ''

local PICO_VERSE_1 = {
    {1.39, 2.27, 'Too easy!'},
    {3.31, 4.96, 'This "Sonic" ain\'t TUFF!'},
    {5.45, 7.24, 'Nothing can go against me!'},
    {7.75, 8.68, 'Go Pico, Pico'},
    {8.89, 9.62, 'YEAH!'},
}
local PICO_VERSE_2 = {
    {10.28, 11.06, 'Too easy!'},
    {12.20, 13.86, 'This "Sonic" ain\'t TUFF!'},
    {14.33, 16.03, 'Nothing can go against me!'},
    {16.65, 17.58, 'Go Pico, Pico'},
}
local PICO_VERSE_3 = {
    {17.79, 18.22, 'Watch'},
    {18.32, 18.82, 'Watch My'},
    {18.88, 20.48, 'Watch My Paradise'},
    {20.50, 20.99, 'Fall'},
    {21.10, 21.76, 'Fall Into'},
    {21.84, 22.21, 'Fall Into Your'},
    {22.24, 22.71, 'Fall Into Your Hands'},
    {22.78, 24.10, 'Can you feel the pride'},
    {24.20, 25.24, 'that lies?'},
    {25.28, 27.18, 'As we enjoy in our lands!'},
}

local PICO_LYRICS = {}
local function addLyrics(verse, offset, count)
    for i = 1, (count or #verse) do
        local l = verse[i]
        PICO_LYRICS[#PICO_LYRICS + 1] = {l[1] + offset, l[2] + offset, l[3]}
    end
end
addLyrics(PICO_VERSE_1, 0)
addLyrics(PICO_VERSE_2, 0)
addLyrics(PICO_VERSE_3, 0.4)
PICO_LYRICS[#PICO_LYRICS][2] = 26.20
addLyrics(PICO_VERSE_3, 26.20 - 17.79)
PICO_LYRICS[#PICO_LYRICS][2] = 35.82
addLyrics(PICO_VERSE_1, 36.94 - 1.39, 4)

local LYRIC_FADE_IN = 0.2
local LYRIC_FADE_OUT = 0.15
local lyricAlpha = 0

local function picoLyricAt(t)
    for _, l in ipairs(PICO_LYRICS) do
        if t >= l[1] and t < l[2] then return l[3] end
    end
    return ''
end

local function indexList(from, to)
    local t = {}
    for i = from, to do t[#t + 1] = i end
    return table.concat(t, ',')
end

local offsetX = 0

local function getCenterOffset()
    local gameW = getPropertyFromClass('flixel.FlxG', 'width')
    local camX = getProperty('camOther.x')
    local camW = getProperty('camOther.width')
    local scrollX = getProperty('camOther.scroll.x')
    local zoom = getProperty('camOther.zoom')
    if zoom == nil or zoom == 0 then zoom = 1 end

    local mid = (gameW / 2 - camX - camW / 2) / zoom + camW / 2 + scrollX
    return mid - 640
end

function onCreate()
    --debugPrint(getPropertyFromClass("states.PlayState", "deathCounter")+1)
    deaths = getPropertyFromClass("states.PlayState", "deathCounter") + 1

    makeLuaSprite("black", '', 0, 0)
    makeGraphic('black', 2000, 1000, '000000')
    setScrollFactor('black', 0, 0)
    setObjectCamera('black', 'other')
    setProperty('black.antialiasing', false)
    addLuaSprite('black',false)
    setProperty('black.alpha', 0.0001)
    
    goodEndingSong = PICO_GOOD_ENDING_SONGS[songPath] == true
    showCharVictory = songName ~= 'Trinity'

    if songName ~= 'Trinity' or goodEndingSong then
        makeAnimatedLuaSprite("victoryBG", "victoryScreen", 230, 0)
        addAnimationByPrefix('victoryBG', 'temp', 'STARTBG', 30, false)
        addAnimationByPrefix('victoryBG', 'startAnim', 'STARTBG', 30, false)
        addAnimationByPrefix('victoryBG', 'bg', 'BG0', 30, false)
        playAnim("victoryBG", "temp", false, false, 0)
        setProperty("victoryBG.antialiasing", false)
        setProperty('victoryBG.alpha', 0.001)
        scaleObject("victoryBG", 3.22, 3.22)
        setObjectCamera("victoryBG", 'other')
        addLuaSprite("victoryBG", false)

        if not goodEndingSong and (not PICO_VICTORY_SONGS[songPath] or BF_VICTORY_PLAYERS[boyfriendName]) then
            victoryCharX = 230
            makeAnimatedLuaSprite("victoryBF", "victoryScreen", 230, 0)

            addAnimationByPrefix('victoryBF', 'temp', 'bfSTART', 30, false)
            addAnimationByPrefix('victoryBF', 'startAnimation', 'bfSTART', 30, false)
            addAnimationByPrefix('victoryBF', 'loopAnim', 'LOOP0', 30, true)
            addAnimationByPrefix('victoryBF', 'jump', 'JUMP0', 30, false)
            scaleObject("victoryBF", 3.22, 3.22)
        else
            victoryCharX = PICO_VICTORY_X
            isPicoVictory = true

            setProperty('victoryBG.visible', false)
            makeLuaSprite("picoVictoryBG", '', 0, 0)
            makeGraphic('picoVictoryBG', 2000, 1000, PICO_VICTORY_BG)
            setScrollFactor('picoVictoryBG', 0, 0)
            setObjectCamera('picoVictoryBG', 'other')
            setProperty('picoVictoryBG.alpha', 0.001)
            addLuaSprite('picoVictoryBG', false)

            makeAnimatedLuaSprite("victoryBF", "PicoVictory", PICO_VICTORY_X, PICO_VICTORY_Y)

            addAnimationByIndices('victoryBF', 'temp', 'PicoVictory victory', '0', PICO_VICTORY_FPS)
            addAnimationByIndices('victoryBF', 'startAnimation', 'PicoVictory victory', indexList(0, 125), PICO_VICTORY_FPS)
            addAnimationByPrefix('victoryBF', 'loopAnim', 'PicoVictory victoryloop', PICO_VICTORY_FPS, true)
            scaleObject("victoryBF", PICO_VICTORY_SCALE, PICO_VICTORY_SCALE)

            if goodEndingSong then isPicoVictory = false end
        end

        playAnim("victoryBF", "temp", false, false, 0)
        setProperty("victoryBF.antialiasing", false)
        setProperty('victoryBF.alpha', 0.001)
        setObjectCamera("victoryBF", 'other')
        addLuaSprite("victoryBF", false)
    end

    makeLuaSprite("white", '', 0, 0)
    makeGraphic('white', 2000, 1000, 'FFFFFF')
    setScrollFactor('white', 0, 0)
    setObjectCamera('white', 'other')
    setProperty('white.antialiasing', false)
    addLuaSprite('white',false)
    setProperty('white.alpha', 0.0001)

    makeLuaSprite("whiteGame", '', -1000, -1000)
    makeGraphic('whiteGame', 3000, 2000, 'FFFFFF')
    setScrollFactor('whiteGame', 0, 0)
    setProperty('whiteGame.antialiasing', false)
    addLuaSprite('whiteGame',true)
    setProperty('whiteGame.alpha', 0.0001)

    -- figured i'd move these on create so it wouldn't lag
end

function onUpdate(elapsed)
    if badEnding then badUpdate(elapsed) end
    if victoryActive then
        setPropertyFromClass('backend.Conductor', 'songPosition', 0)
    elseif keyJustPressed("accept") then
        --endSong() -- stupid debug thing im keeping in for now in case i need to test around with it more
    end

    if finish then
        if keyJustPressed("accept") then
            if not STOPFUCKINGLOOPINGDUMBASS then
                playSound("confirmMenu", 1, "confirmMenu")

                cancelTimer("flash1")
                runTimer('flash2', 0.05, 99)
                runTimer('fadeBlack', 0.25)
                STOPFUCKINGLOOPINGDUMBASS = true
            end
        end
    end

    if showCharVictory then
        if getProperty('victoryBG.animation.curAnim.finished') then
            if getProperty('victoryBG.animation.curAnim.name') == 'startAnim' and not bgUpdate then
                playAnim("victoryBG", "bg", false, false, 0)
                bgUpdate = true
            end
        end
        
        if getProperty('victoryBF.animation.curAnim.finished') then
            if getProperty('victoryBF.animation.curAnim.name') == 'startAnimation' and not bfUpdate then
                playAnim("victoryBF", "loopAnim", false, false, 0)
                if not isPicoVictory then runTimer('jumpyBoi', getRandomFloat(3, 7)) end
                bfUpdate = true
            end
        end

        if getProperty('victoryBF.animation.curAnim.finished') then
            if getProperty('victoryBF.animation.curAnim.name') == 'jump' and not jumpyBoi then
                playAnim("victoryBF", "loopAnim", false, false, 0)
                runTimer('jumpyBoi', getRandomFloat(3, 6))
                jumpyBoi = true
            end
        end
    end
end

function onUpdatePost(elapsed)
    if picoMusicOn and luaSoundExists('picoVictoryMusic') then
        local line = picoLyricAt(getSoundTime('picoVictoryMusic') / 1000)
        if line ~= picoLyricShown then
            lyricAlpha = lyricAlpha - elapsed / LYRIC_FADE_OUT
            if lyricAlpha <= 0 or picoLyricShown == '' then
                lyricAlpha = 0
                picoLyricShown = line
                setTextString('picoLyrics', line)
            end
        elseif line ~= '' then
            lyricAlpha = math.min(1, lyricAlpha + elapsed / LYRIC_FADE_IN)
        end
        setProperty('picoLyrics.alpha', lyricAlpha)
        setProperty('picoLyrics.visible', lyricAlpha > 0)
    end

    if combo > highestCombo then
        highestCombo = combo
    end
end

function onEndSong()
    if getVar('lockEnd') ~= true then
        if not finish then
            runTimer("flashbang", 0.1, 10)

            runTimer("fadeWhite", 1.5)
            playSound("victoryRing", 1, "victoryRing")
            victoryActive = true

            if songPath == 'thriller-gen' or songName == 'Thriller Gen' then
                runHaxeCode([[
                    FlxG.save.data.beatenTG = true;
                    FlxG.save.flush();
                ]])
            end

            badEnding = songName == 'Trinity' and getVar('picoGoodEnding') ~= true
            if songName == 'Trinity' then
                if not badEnding then saveBeatenTrinity() end
                runHaxeCode([[ FlxG.save.data.skipPostCredits = true; ]])
            end

            return Function_Stop;
        else
            return Function_Continue;
        end
    end
end

function revealVictory()
    if picoRevealed then return end
    picoRevealed = true

    if showCharVictory then
        playAnim("victoryBG", "startAnim", false, false, 0)
        playAnim("victoryBF", "startAnimation", false, false, 0)
    end

    makeAnimatedLuaSprite("Victory", 'victory', -768 + offsetX, 0)
    addAnimationByPrefix("Victory", "victory", "victory", 12, true)
    addLuaSprite("Victory")
    setProperty('Victory.antialiasing', false)
    scaleObject("Victory", 3.0, 3.0)
    screenCenter("Victory", 'Y')
    setObjectCamera('Victory', 'other')

    makeAnimatedLuaSprite("Sparkle", 'sparkle', -768 + 120 + offsetX, 0)
    addAnimationByPrefix("Sparkle", "sparkle", "sparkle", 24, true)
    addLuaSprite("Sparkle")
    setProperty('Sparkle.antialiasing', false)
    screenCenter("Sparkle", 'Y')
    setObjectCamera('Sparkle', 'other')

    doTweenAlpha("white", "white", 0, 0.5, "quadOut")     

    doTweenX("Victory", "Victory", 256 + offsetX, 0.5, "linear")
    doTweenX("Sparkle", "Sparkle", 256 + 120 + offsetX, 0.5, "linear")

    runTimer("enable", 6)
    runTimer("byeVictory", 5.2)

    if isPicoVictory then
        cancelTimer('picoRevealBackup')
        makeLuaText('picoLyrics', '', 820, 230 + offsetX, PICO_LYRICS_Y)
        setTextSize('picoLyrics', 6*7)
        setTextColor('picoLyrics', 'FFFFFF')
        setTextFont('picoLyrics', 'sonic2HUD.ttf')
        setTextBorder('picoLyrics', 1.7, '000000', 'outline')
        setTextAlignment('picoLyrics', 'center')
        setProperty('picoLyrics.antialiasing', false)
        setObjectCamera('picoLyrics', 'other')
        setProperty('picoLyrics.visible', false)
        addLuaText('picoLyrics')

        playSound(PICO_MUSIC_SOUND, 1, 'picoVictoryMusic')
        picoMusicOn = true
    elseif goodEndingSong and getVar('picoGoodEnding') ~= true then
        playSound('VictoryBad', 1, 'Victory')
    else
        playSound('Victory', 1, 'Victory')
    end
end

function onSoundFinished(tag)
    if badEnding then badSoundFinished(tag) end
    if tag == 'picoBuildUp' then
        revealVictory()
    end

    if tag == 'picoVictoryMusic' and picoMusicOn then
        playSound(PICO_MUSIC_SOUND, 1, 'picoVictoryMusic')
    end
end

function onTimerCompleted(tag, loops, loopsLeft)
    if badEnding and badTimerCompleted(tag, loops, loopsLeft) then return end

    if tag == 'jumpyBoi' then
        playAnim("victoryBF", "jump", false, false, 0)
        jumpyBoi = false
    end

    if tag == 'flashbang' then
        setProperty("whiteGame.alpha", getProperty("whiteGame.alpha") + 0.1)
    end

    if tag == 'fadeWhite' then
        doTweenAlpha("white", "white", 1, 0.25, "quadOut")
        runTimer("startScreen", 0.75)
    end

    if tag == 'startScreen' then
        offsetX = getCenterOffset()

        if goodEndingSong and getVar('picoGoodEnding') == true then
            isPicoVictory = true
            showCharVictory = true
        end

        if showCharVictory then
            setProperty('victoryBG.x', 230 + offsetX)
            setProperty('victoryBF.x', victoryCharX + offsetX)
            setProperty('victoryBG.alpha', 1)
            setProperty('victoryBF.alpha', 1)
            if luaSpriteExists('picoVictoryBG') then setProperty('picoVictoryBG.alpha', 1) end
        end

        setProperty("camHUD.visible", false)
        for i = 4,7 do
            setPropertyFromGroup('strumLineNotes', i, 'alpha', 0)
        end
        setProperty("whiteGame.alpha", 0)
        setProperty("black.alpha", 0.75)

        if isPicoVictory then
            setProperty('white.alpha', 1)
            playSound(PICO_BUILDUP_SOUND, 1, 'picoBuildUp')
            runTimer('picoRevealBackup', 3)
        else
            revealVictory()
        end
    end

    if tag == 'picoRevealBackup' then
        revealVictory()
    end

    if tag == 'byeVictory' then
        doTweenX("Victory", "Victory", -768 + offsetX, 0.5, "linear")
        doTweenX("Sparkle", "Sparkle", -768 + 120 + offsetX, 0.5, "linear")
    end

    if tag == 'enable' and badEnding then
        badPhase = 'waiting'
        badTime = 6
        makeLuaSprite("pressSpace", "pressSpace", 256 + offsetX, 0)
        scaleObject("pressSpace", 3.0, 3.0)
        addLuaSprite("pressSpace")
        setProperty('pressSpace.antialiasing', false)
        setObjectCamera('pressSpace', 'other')
        runTimer('flash1', 0.5, 99)

        makeLuaText("badNotYet", "", 1280, offsetX, 560)
        setTextSize("badNotYet", 6*5)
        setTextFont("badNotYet", "sonic-1-hud-font.ttf")
        setTextColor("badNotYet", "E80000")
        setTextAlignment("badNotYet", 'center')
        setObjectCamera("badNotYet", 'other')
        setProperty("badNotYet.alpha", 0)
        setProperty("badNotYet.antialiasing", false)
        addLuaText("badNotYet")
        makeLuaText("Accuracy", "Tries:"..deaths.."\nMisses:"..misses.."\nHighest Combo:"..highestCombo, 1280, 250 + offsetX, 300)
        setTextAlignment('Accuracy','left')
        setTextSize('Accuracy', 6*5, 6*5)
        setTextFont("Accuracy", "sonic-1-hud-font.ttf")
        addLuaText("Accuracy", false)
        setObjectCamera('Accuracy', 'other')
    elseif tag == 'enable' then
        finish = true
        makeLuaSprite("pressSpace", "pressSpace", 256 + offsetX, 0)
        scaleObject("pressSpace", 3.0, 3.0)
        addLuaSprite("pressSpace")
        setProperty('pressSpace.antialiasing', false)
        setObjectCamera('pressSpace', 'other')

        --makeLuaText("Accuracy", "Accuracy:"..callMethodFromClass('backend.CoolUtil', 'floorDecimal', {getProperty('ratingPercent')*100, 2}).."%\nTries:"..deaths.."\nMisses:"..misses.."\nHighest Combo:"..highestCombo.."\nPress ENTER to Continue", 1280, 0, 400)
        makeLuaText("Accuracy", "Tries:"..deaths.."\nMisses:"..misses.."\nHighest Combo:"..highestCombo, 1280, 250 + offsetX, 300)
        setTextAlignment('Accuracy','left')
        setTextSize('Accuracy', 6*5, 6*5)
        setTextFont("Accuracy", "sonic-1-hud-font.ttf")
        addLuaText("Accuracy", false)
        setObjectCamera('Accuracy', 'other')

        runTimer('flash1', 0.5, 99)

        if not isPicoVictory then playSound("End", 1, 'End') end
    end
    if tag == 'flash1' then
        if loopsLeft % 2 == 0 then
            setProperty("pressSpace.visible", false)
        else
            setProperty("pressSpace.visible", true)
        end

        if loopsLeft == 1 then
            runTimer('flash1', 0.5, 98)
        end
    end
    
    if tag == 'flash2' then
        if loopsLeft % 2 == 0 then
            setProperty("pressSpace.visible", false)
        else
            setProperty("pressSpace.visible", true)
        end
    end

    if tag == 'fadeBlack' then
        if picoMusicOn then
            picoMusicOn = false
            soundFadeOut('picoVictoryMusic', 0.5, 0)
            setProperty('picoLyrics.visible', false)
        end
        if luaSoundExists('Victory') then soundFadeOut('Victory', 0.5, 0) end

        makeLuaSprite("blue", 0, 0)
        makeGraphic('blue', 2000, 2000, '0000FF')
        setScrollFactor('blue', 0, 0)
        setObjectCamera('blue', 'other')
        setProperty('blue.antialiasing', false)
        addLuaSprite('blue',true)
        setBlendMode("blue", 'multiply')
        setProperty('blue.alpha', 0.0)

        doTweenAlpha("blue", "blue", 1, 0.3, "sineOut")
        cameraFade("other", "000000", 0.5, 'linear')

        runTimer("end", 1)
    end

    if tag == 'end' then
        if luaSoundExists('picoVictoryMusic') then stopSound('picoVictoryMusic') end
        if luaSoundExists('Victory') then stopSound('Victory') end
        endSong()
    end
end

function saveBeatenTrinity()
    runHaxeCode([[
        FlxG.save.data.beatenTrinity = true;
        FlxG.save.flush();
    ]])
end

function badStart()
    if badPhase ~= 'waiting' then return end
    badPhase = 'drowning'
    badDrownTime = 0

    if luaSoundExists('Victory') then soundFadeOut('Victory', BAD_MUSIC_FADE, 0) end
    playSound("drowning", 0, "badDrowning")
    soundFadeIn("badDrowning", BAD_MUSIC_FADE, 0, 1)

    cancelTimer('flash1')
    setProperty('pressSpace.visible', false)

    doTweenAlpha('black', 'black', 1, 1, 'linear')
    if luaTextExists('Accuracy') then doTweenAlpha('accuracyBye', 'Accuracy', 0, 0.5, 'linear') end

    makeLuaSprite("badTry", "gameOver/try", -230*3.25 + offsetX, -100)
    setProperty("badTry.antialiasing", false)
    scaleObject("badTry", 3.25, 3.25)
    setObjectCamera("badTry", 'other')
    addLuaSprite("badTry", true)

    makeLuaSprite("badAgain", "gameOver/again", 230*3.25 + offsetX, -100)
    setProperty("badAgain.antialiasing", false)
    scaleObject("badAgain", 3.25, 3.25)
    setObjectCamera("badAgain", 'other')
    addLuaSprite("badAgain", true)

    makeLuaSprite("badEyes", "gameOver/eyes", 230 + offsetX, 0)
    setProperty("badEyes.antialiasing", false)
    scaleObject("badEyes", 3.25, 3.25)
    setObjectCamera("badEyes", 'other')
    setProperty("badEyes.alpha", 0.001)
    addLuaSprite("badEyes", true)

    makeLuaText("badCountdown", "10", 150, 565 + offsetX, 220)
    setTextSize("badCountdown", 6*8)
    setObjectCamera('badCountdown', 'other')
    setTextColor("badCountdown", "FF0000")
    setTextAlignment("badCountdown", 'center')
    setTextFont("badCountdown", "sonicCD.ttf")
    setTextBorder("badCountdown", 0)
    setProperty('badCountdown.alpha', 0)
    setProperty('badCountdown.antialiasing', false)
    addLuaText("badCountdown")

    makeAnimatedLuaSprite("badJumpscare", "gameOver/PicoJumpscare", 230 + offsetX, -52)
    addAnimationByPrefix('badJumpscare', 'jumpscare', 'PicoJumpscare jumpscare', 30, false)
    setProperty("badJumpscare.antialiasing", false)
    scaleObject("badJumpscare", 2.6, 2.6)
    setObjectCamera("badJumpscare", 'other')
    setProperty("badJumpscare.alpha", 0.001)
    addLuaSprite("badJumpscare", true)

    makeLuaSprite("badDefeat", "gameOver/defeat", -230*3.25 + offsetX, 0)
    setProperty("badDefeat.antialiasing", false)
    scaleObject("badDefeat", 3.25, 3.25)
    setObjectCamera("badDefeat", 'other')
    addLuaSprite("badDefeat", true)

    doTweenX("badTryIn", "badTry", 230 + offsetX, 1.0, "bounceOut")
    doTweenX("badAgainIn", "badAgain", 230 + offsetX, 1.0, "bounceOut")
    doTweenColor("badTryColor", "badTry", "FF0000", 6.0, "linear")
    doTweenColor("badAgainColor", "badAgain", "FF0000", 6.0, "linear")
    runTimer('badTryBye', 6.0)
    runTimer('badShowCount', 6.4)

    doTweenAlpha("badEyesIn", "badEyes", 0.3, 25.75, "quintIn")
    setPropertyFromClass('openfl.Lib', 'application.window.title', "TRY AGAIN")
end

local function nope(text)
    playSound("cancelMenu", 1, "badNope")
    setProperty("pressSpace.x", 256 + offsetX + 12)
    doTweenX("badNopeShake", "pressSpace", 256 + offsetX, 0.25, "elasticOut")
end

function badUpdate(elapsed)
    if badPhase == 'none' or badPhase == 'survived' then return end

    if badPhase == 'waiting' or badPhase == 'counting' then
        if luaSoundExists('Victory') and getSoundTime('Victory') > 0 then
            badTime = getSoundTime('Victory') / 1000
        else
            badTime = badTime + elapsed
        end
    end

    if badPhase == 'waiting' then
        if badTime >= BAD_START then
            badStart()
        elseif keyJustPressed('accept') then
            nope("NOT YET!")
        end
    end

    if badPhase == 'drowning' or badPhase == 'counting' then
        badDrownTime = badDrownTime + elapsed
        local shake = math.min(15, badDrownTime / 25 * 15)
        setProperty('badEyes.x', 230 + offsetX + getRandomFloat(-shake, shake))
    end

    if badPhase == 'drowning' and keyJustPressed('accept') then
        nope("NOT YET!")
    end

    if badPhase == 'counting' then
        badTimer = badTimer - elapsed
        badCount = math.max(0, math.min(10, math.floor(badTimer / 2)))

        if badCount ~= badLastShown then
            badLastShown = badCount
            setTextString("badCountdown", badCount >= 10 and '10' or ('0' .. badCount))
            if badCount < 10 then
                scaleObject("badCountdown", 1.25, 1.25)
                setProperty("badCountdown.x", 550 + offsetX)
                setProperty("badCountdown.y", 210)
                doTweenX("badCountScale1", "badCountdown.scale", 1, 0.5, "quadOut")
                doTweenY("badCountScale2", "badCountdown.scale", 1, 0.5, "quadOut")
                setPropertyFromClass('openfl.Lib', 'application.window.title', tostring(badCount))
            end

        end

        local unlocked = badTimer > BAD_UNLOCK_AT and badTimer <= BAD_UNLOCK_AT + BAD_UNLOCK_TIME
        if unlocked and not badUnlockedShown then
            badUnlockedShown = true
            setProperty('pressSpace.visible', true)
            runTimer('badFastFlash', 0.1, 0)
        end

        if keyJustPressed('accept') then
            if unlocked then
                badSurvive()
                return
            else
                nope("NOT YET!")
            end
        end

        if badTimer <= -1.5 then badKill() end
    end

    if badDefeat and keyJustPressed('accept') then
        badDefeat = false
        playSound("confirmMenu", 1, "confirmMenu")
        soundFadeOut("badDefeatSound", 0.3)
        cancelTimer("badFlash1")
        runTimer('badFlash2', 0.05, 99)
        runTimer('badFadeOut', 0.25)
        runTimer("badExit", 1)
    end
end

function badSurvive()
    badPhase = 'survived'
    cancelTimer('badFastFlash')
    if luaSoundExists('badDrowning') then soundFadeOut('badDrowning', 0.5, 0) end
    if luaSoundExists('Victory') then soundFadeOut('Victory', 0.5, 0) end
    for _, t in ipairs({'badEyes', 'badCountdown', 'badTry', 'badAgain', 'badNotYet'}) do
        doTweenAlpha(t .. 'Out', t, 0, 0.3, 'quadOut')
    end
    setPropertyFromClass('openfl.Lib', 'application.window.title', "VS Sonic (Pico-Mix)")
    playSound("confirmMenu", 1, "confirmMenu")
    finish = true
    STOPFUCKINGLOOPINGDUMBASS = true
    -- fade out and go back to the main menu (same way out as after the defeat screen)
    runTimer('badFadeOut', 0.4)
    runTimer('badExit', 1.4)
end

function badKill()
    if badPhase == 'dead' then return end
    badPhase = 'dead'
    cancelTimer('badFastFlash')
    removeLuaSprite('pressSpace')
    if luaTextExists('badNotYet') then removeLuaText('badNotYet') end
    removeLuaSprite('badEyes')
    if luaSoundExists('Victory') then stopSound('Victory') end
    if luaSoundExists('badDrowning') then stopSound('badDrowning') end
    playSound("jumpSound", 1, "badJumpSound")
    runTimer('badTimesUp', 1)
    setPropertyFromClass('openfl.Lib', 'application.window.title', "Got You~!")
end

function badSoundFinished(tag)
    if tag == 'badDrowning' and (badPhase == 'drowning' or badPhase == 'counting') then badKill() end
    if tag == 'badDeath' then
        removeLuaSprite('badJumpscare')
        runTimer('badDefeatIn', 1)
    end
end

function badTimerCompleted(tag, loops, loopsLeft)
    if tag == 'badNotYetFade' then
        doTweenAlpha('badNotYetFade', 'badNotYet', 0, 0.4, 'linear')
        return true
    end
    if tag == 'badFastFlash' then
        setProperty('pressSpace.visible', not getProperty('pressSpace.visible'))
        return true
    end
    if tag == 'badShowCount' then
        if badPhase ~= 'drowning' then return true end
        doTweenAlpha("badCountdownIn", "badCountdown", 1, 0.75, "linear")
        setPropertyFromClass('openfl.Lib', 'application.window.title', "10")
        runTimer('badCounting', 0.75)
        return true
    end
    if tag == 'badCounting' then
        if badPhase == 'drowning' then badPhase = 'counting' end
        return true
    end
    if tag == 'badTryBye' then
        doTweenAlpha("badTryBye", "badTry", 0, 0.3, "sineOut")
        doTweenAlpha("badAgainBye", "badAgain", 0, 0.3, "sineOut")
        return true
    end
    if tag == 'badTimesUp' then
        playSound("death", 1, "badDeath")
        runTimer('badJumpscareNow', 0.85 + 0.25)
        return true
    end
    if tag == 'badJumpscareNow' then
        setPropertyFromClass('openfl.Lib', 'application.window.title', "")
        removeLuaText("badCountdown")
        playAnim("badJumpscare", "jumpscare", true, false, 0)
        setProperty("badJumpscare.alpha", 1)
        return true
    end
    if tag == 'badDefeatIn' then
        playSound("defeat", 1, "badDefeatSound")
        doTweenX("badDefeatIn", "badDefeat", 230 + offsetX, 0.5, "linear")
        runTimer('badAllowInput', 5)
        return true
    end
    if tag == 'badAllowInput' then
        makeLuaSprite("badPressSpace", "pressSpace", 256 + offsetX, 0)
        scaleObject("badPressSpace", 3.0, 3.0)
        setProperty('badPressSpace.antialiasing', false)
        setObjectCamera('badPressSpace', 'other')
        addLuaSprite("badPressSpace", true)
        badDefeat = true
        runTimer('badFlash1', 0.5, 99)
        return true
    end
    if tag == 'badFlash1' or tag == 'badFlash2' then
        setProperty("badPressSpace.visible", loopsLeft % 2 ~= 0)
        if tag == 'badFlash1' and loopsLeft == 1 then runTimer('badFlash1', 0.5, 98) end
        return true
    end
    if tag == 'badFadeOut' then
        makeLuaSprite("badBlue", '', 0, 0)
        makeGraphic('badBlue', 2000, 2000, '0000FF')
        setScrollFactor('badBlue', 0, 0)
        setObjectCamera('badBlue', 'other')
        addLuaSprite('badBlue', true)
        setBlendMode("badBlue", 'multiply')
        setProperty('badBlue.alpha', 0.0)
        doTweenAlpha("badBlue", "badBlue", 1, 0.3, "sineOut")
        cameraFade("other", "000000", 0.5, 'linear')
        return true
    end
    if tag == 'badExit' then
        runHaxeCode([[
            PlayState.checkpointTime = 0;
            PlayState.campaignMisses = 0;
            FlxG.save.data.skipPostCredits = false; // (not going through the end credits this time)
        ]])
        setPropertyFromClass('openfl.Lib', 'application.window.title', "VS Sonic (Pico-Mix)")
        setPropertyFromClass('openfl.Lib', 'application.window.borderless', false)
        exitSong(false)
        return true
    end
    return false
end
