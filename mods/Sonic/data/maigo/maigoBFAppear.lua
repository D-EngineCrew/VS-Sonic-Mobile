local APPEAR_STEP = 92
local APPEAR_TIME = 0.1

local appeared = false

function onCreatePost()
    setProperty('boyfriend.alpha', 0)
end

function onStepHit()
    if curStep >= APPEAR_STEP and not appeared then
        appeared = true
        doTweenAlpha('maigoBFAppear', 'boyfriend', 1, APPEAR_TIME, 'linear')
    end
end
