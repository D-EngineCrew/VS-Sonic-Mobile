local FADE_STEP = 240
local FADE_TIME = 1

local faded = false

function onCreatePost()
    setProperty('gf.alpha', 0)
end

function onStepHit()
    if curStep >= FADE_STEP and not faded then
        faded = true
        doTweenAlpha('maigoSonicFadeIn', 'gf', 1, FADE_TIME, 'sineInOut')
    end
end
