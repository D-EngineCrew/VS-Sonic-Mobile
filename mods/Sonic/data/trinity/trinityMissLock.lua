local LOCK_STEP = 4432
local GOOD_ENDING_MAX_MISSES = 5

local locked = nil

local function lockNow()
    if locked ~= nil or curStep < LOCK_STEP then return end
    locked = getProperty('songMisses')
    setVar('picoGoodEnding', locked <= GOOD_ENDING_MAX_MISSES)
end

local function hold()
    if locked ~= nil and getProperty('songMisses') ~= locked then
        setProperty('songMisses', locked)
    end
end

function onStepHit()
    lockNow()
end

function noteMiss()
    hold()
end

function noteMissPress()
    hold()
end

function onUpdatePost(elapsed)
    lockNow()
    hold()
end
