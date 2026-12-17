local PARTS = {
    { 30, 80 },
    { 612, 868 },
}

local FLOAT_Y      = 10
local FLOAT_ANGLE  = 5
local FLOAT_SPEED  = 1.5
local TREMBLE      = 1
local TIMID_ALPHA  = 0.75
local EASE_IN      = 2.0
local EASE_OUT     = 1.5

local floating = false
local current = 0
local partsDone = {}
local strumBase = {}

function onCreate()
    makeLuaSprite('floatyNoteVar', '', 0, 0)
    setProperty('floatyNoteVar.x', 0)
end

local function restoreStrums()
    floating = false
    for i, base in pairs(strumBase) do
        setPropertyFromGroup('playerStrums', i, 'y', base[1])
        setPropertyFromGroup('playerStrums', i, 'angle', base[2])
        setPropertyFromGroup('playerStrums', i, 'alpha', base[3])
    end
    strumBase = {}
end

function onStepHit()
    if current > 0 and curStep >= PARTS[current][2] then
        cancelTween('floatyNotesIn')
        doTweenX('floatyNotesOut', 'floatyNoteVar', 0, EASE_OUT / playbackRate, 'sineInOut')
        current = 0
    end

    if current == 0 then
        for n, part in ipairs(PARTS) do
            if not partsDone[n] and curStep >= part[1] and curStep < part[2] then
                partsDone[n] = true
                current = n
                cancelTween('floatyNotesOut')
                if not floating then
                    for i = 0, getProperty('playerStrums.length') - 1 do
                        strumBase[i] = {
                            getPropertyFromGroup('playerStrums', i, 'y'),
                            getPropertyFromGroup('playerStrums', i, 'angle'),
                            getPropertyFromGroup('playerStrums', i, 'alpha'),
                        }
                    end
                    floating = true
                end
                doTweenX('floatyNotesIn', 'floatyNoteVar', 1, EASE_IN / playbackRate, 'sineInOut')
                break
            end
        end
    end
end

function onTweenCompleted(tag)
    if tag == 'floatyNotesOut' then restoreStrums() end
end

function onUpdatePost(elapsed)
    if not floating then return end
    local t = getSongPosition() / 1000 * FLOAT_SPEED
    local k = getProperty('floatyNoteVar.x')
    for i, base in pairs(strumBase) do
        local tremble = 0
        if TREMBLE > 0 then tremble = getRandomFloat(-TREMBLE, TREMBLE) end
        setPropertyFromGroup('playerStrums', i, 'y',
            base[1] + (math.sin(t * 1.1 + i * 0.9) * FLOAT_Y + tremble) * k)
        setPropertyFromGroup('playerStrums', i, 'angle',
            base[2] + math.sin(t * 0.8 + i * 1.7) * FLOAT_ANGLE * k)
        setPropertyFromGroup('playerStrums', i, 'alpha',
            base[3] * (1 - (1 - TIMID_ALPHA) * k))
    end
end

function onGameOver()
    if floating then restoreStrums() end
end
