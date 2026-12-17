local START_STEP = 3424
local FULL_STEP = 3551
local END_STEP = 3552
local MAX_ALPHA = 0.3
local SCALE = 6

local state = 'waiting'
local saved = nil

function onStepHit()
    if state == 'waiting' and curStep >= START_STEP and curStep < END_STEP then
        state = 'showing'
        saved = {
            x = getProperty('trippyBG.x'), y = getProperty('trippyBG.y'),
            scale = getProperty('trippyBG.scale.x'),
            sfx = getProperty('trippyBG.scrollFactor.x'), sfy = getProperty('trippyBG.scrollFactor.y'),
        }
        setScrollFactor('trippyBG', 0, 0)
        scaleObject('trippyBG', SCALE, SCALE)
        setProperty('trippyBG.x', (getProperty('camGame.width') - getProperty('trippyBG.width')) / 2)
        setProperty('trippyBG.y', (getProperty('camGame.height') - getProperty('trippyBG.height')) / 2)
        setProperty('trippyBG.alpha', 0)
        playAnim('trippyBG', 'trippyBG', true)

        local secs = (FULL_STEP - curStep) * stepCrochet / 1000
        doTweenAlpha('trippyBuild', 'trippyBG', MAX_ALPHA, secs, 'linear')
    end

    if state == 'showing' and curStep >= END_STEP then
        state = 'done'
        restore()
    end
end

function restore()
    cancelTween('trippyBuild')
    setProperty('trippyBG.alpha', 0.001)
    if saved then
        scaleObject('trippyBG', saved.scale, saved.scale)
        setProperty('trippyBG.x', saved.x)
        setProperty('trippyBG.y', saved.y)
        setScrollFactor('trippyBG', saved.sfx, saved.sfy)
        saved = nil
    end
end

function onGameOver()
    if state == 'showing' then restore() end
end
